-- Les fichiers de media/lua/server tournent aussi chez chaque joueur en multijoueur (recherche 05 § 1.1) :
-- chez un joueur, ce fichier s'arrête ici. Il tourne sur le serveur, et en solo (où le joueur est son
-- propre serveur).
if isClient() then return end

-- Dragon Bloodline : le serveur.
--
-- Rôle (docs/multijoueur.md § 5) :
--   - fait vivre les dragons non montés (DBL_Sim.lua) et garde les vrais dragons (données de la partie) ;
--   - envoie leur état aux joueurs proches (« st » 4 fois par seconde, et tout de suite à chaque changement) ;
--   - reçoit les demandes des joueurs (OnClientCommand) et vérifie tout : appel, monter, descendre, monter
--     derrière (passager), état du dragon monté (« ride », relayé aux autres en « rs »), souffle ;
--   - tient les deux sièges de chaque dragon (d.r : cavalier, d.p : passager ; numéros en ligne) ;
--   - pose les blessures des attaques et allume les vrais feux du souffle (un joueur ne peut faire ni l'un
--     ni l'autre en multijoueur, recherche 07 § 1 et § 3) ;
--   - surveille les joueurs montés : chute remise à zéro, cavalier parti ou mort → le dragon se pose.
-- En solo, le même code tourne sur la machine du joueur : les « envois » sont des appels directs
-- (DBL_Net.lua) et les vérifications donnent les mêmes réponses qu'en 0.2.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Sim"

local DBL = DragonBloodline
DBL.Server = DBL.Server or {}
local Server = DBL.Server
local Sim = DBL.Sim
local Net = DBL.Net

local ST_PERIOD = 0.25          -- état des dragons envoyé 4 fois par seconde
local RIDE_MIN_MS = 80          -- en moyenne, au plus un message « ride » toutes les 80 ms par joueur...
local RIDE_BURST = 2            -- ... avec 2 d'avance permis (le réseau en rapproche parfois deux)
local RIDE_JUMP = 8             -- saut maximal (cases) d'un état « ride » au suivant...
local RIDE_SPEED_MAX = 15       -- ... ou ce qu'on parcourt à 15 cases/s depuis le dernier état accepté
local BREATH_MIN_MS = 2500      -- 3 s entre deux souffles chez le cavalier ; 0,5 s de marge pour le réseau
local BREATH_REACH_MAX = 16     -- portée maximale d'un souffle (8 + 0,8 par étage d'altitude, et une marge)
local BURN_MAX = 4              -- vrais feux au plus par souffle
local BURN_DELAY = 0.35         -- secondes : le temps que le jet arrive
local CALL_MIN_MS = 5000        -- au plus un appel toutes les 5 s par joueur (le jeu en impose 10)
local LOG_RIDE_MS = 5000        -- bilan des messages « ride » toutes les 5 s

-- ---------------------------------------------------------------- état du serveur (non sauvegardé)
-- Pour chaque dragon (clé : sa table) : vitesse, numéros de séquence, horloges des vérifications.
local RT = {}
local function rt(d)
    local r = RT[d]
    if not r then
        r = { n = 0, rq = 0, vx = 0, vy = 0, vz = 0, rideQ = -1, rideMs = 0, breathMs = -1e12, dirty = false,
              stat = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0 } }
        RT[d] = r
    end
    return r
end

-- Pour chaque joueur (clé : son numéro en ligne) : horloges anti-répétition.
local PL = {}
local function pl(player)
    local id = DBL.netId(player) or -1
    local p = PL[id]
    if not p then
        p = { rideMs = 0, rideBudget = RIDE_BURST, callMs = -1e12 }
        PL[id] = p
    end
    return p
end

local stQ = 0                   -- numéro de séquence des messages « st » et « snap »
local function nextQ()
    stQ = stQ + 1
    return stQ
end

Server.burnQueue = {}           -- vrais feux à allumer quand le jet arrive
Server.gone = {}                -- dragons disparus à annoncer

-- ---------------------------------------------------------------- petits outils
local function dragonOf(args)
    return DBL.getDragon(Net.id(args and args.i))
end

local function isRiderOf(d, player)
    if not d or d.r == nil or d.r ~= DBL.netId(player) then return false end
    return d.rn == nil or d.rn == DBL.userName(player)
end

local function isPassengerOf(d, player)
    if not d or d.p == nil or d.p ~= DBL.netId(player) then return false end
    return d.pn == nil or d.pn == DBL.userName(player)
end

-- En multijoueur, la copie du joueur sur le serveur a jusqu'à 200 ms de retard sur le joueur : une case
-- de marge sur les distances.
local function slack()
    if DBL.mode() == "server" then return 1.0 end
    return 0
end

-- Réponse à une demande : c = commande, ok = accepté, key = texte à afficher, neutral = texte neutre.
local function reply(player, c, ok, key, neutral)
    DBL.toClients("res", { c = c, k = ok, w = key, n = neutral }, player)
end

local function who(player)
    local name = DBL.userName(player)
    return (name or "player") .. "#" .. tostring(DBL.netId(player))
end

-- L'état d'un dragon tel qu'il est envoyé (docs/multijoueur.md § 4) : pas les minuteurs internes.
function Server.encode(d)
    local r = rt(d)
    return { i = d.id, s = d.state, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, u = r.vx, w = r.vy, v = r.vz,
             m = d.motion, f = d.flap, g = d.ground or 0, wd = d.wild, r = d.r, p = d.p, n = r.n }
end

-- Un siège a changé : numéro de siège + 1 (les joueurs ignorent un message de siège plus ancien), et tout le
-- monde est prévenu.
local function seatChanged(d)
    local r = rt(d)
    r.n = r.n + 1
    r.rideQ = -1                -- un nouveau cavalier recommence ses numéros
    r.rideMs = getTimestampMs()
    r.dirty = true
    DBL.toClients("seat", { i = d.id, r = d.r, p = d.p, n = r.n }, nil)
end

-- ---------------------------------------------------------------- ce que la simulation annonce
Sim.listener.event = function(d, e, x, y, z, target)
    local args = { i = d.id, e = e, x = x, y = y, z = z }
    if target then args.t = DBL.netId(target) end
    DBL.toNear("ev", args, x, y, Net.NEAR, nil)
end

Sim.listener.changed = function(d)
    rt(d).dirty = true
end

Sim.listener.removed = function(d)
    if DBL.mode() == "server" then table.insert(Server.gone, d.id) end   -- (en solo, personne à prévenir)
    RT[d] = nil
end

-- Le dragon vient de blesser ce joueur (blessures déjà posées par Sim.strike sur la copie du serveur).
Sim.listener.strike = function(d, player, kind, hits)
    if DBL.mode() == "server" then
        -- le serveur renvoie lui-même tout le corps du joueur à son jeu (sinon dans les 2 s)
        local ok, err = pcall(sendDamage, player)
        if not ok then DBL.log("sendDamage error: " .. tostring(err)) end
    end
    local victim = DBL.netId(player)
    -- chez la victime : renversement, texte, jet de flammes suivi
    DBL.toClients("struck", { i = d.id, k = kind, p = hits }, player)
    -- chez les autres : animation d'attaque, son des griffes ou jet de flammes sur la victime
    DBL.toNear("ev", { i = d.id, e = "attack", k = kind, x = player:getX(), y = player:getY(), z = player:getZ(),
                       t = victim }, d.x, d.y, Net.NEAR, player)
    DBL.log(string.format("dragon #%d struck %s (%s, %d part(s))", d.id, who(player), kind, #hits))
end

-- ---------------------------------------------------------------- sièges
-- Le passager descend (ou est libéré par le serveur).
function Server.releasePassenger(d, why)
    DBL.log(string.format("passenger %s released from dragon #%d (%s)", tostring(d.pn or d.p), d.id, why))
    d.p, d.pn = nil, nil
    d.soft = nil
    seatChanged(d)
end

-- Le cavalier n'est plus là (parti, mort, revenu en jeu, ou il a signalé un problème). Sans passager, le
-- dragon repart tout de suite, comme en 0.2 ; avec un passager, il se pose d'abord doucement (le serveur
-- libère le passager une fois posé, Server.releaseLanded).
function Server.riderLost(d, why)
    local passenger = d.p
    DBL.log(string.format("rider %s of dragon #%d gone (%s): %s", tostring(d.rn or d.r), d.id, why,
        passenger and "landing with the passenger" or "takeoff"))
    d.r, d.rn = nil, nil
    d.motion, d.flap = nil, nil
    if passenger ~= nil then
        Sim.landWithPassenger(d)
        local pp = DBL.playerByNetId(passenger)
        if pp then reply(pp, "seat", false, "IGUI_DBL_RiderGone", true) end
    else
        d.called = false
        Sim.setState(d, "takeoff")
    end
    seatChanged(d)
end

-- Un passager seul sur un dragon posé est libéré ; le dragon repartira (Sim : landed → takeoff).
function Server.releaseLanded()
    for _, d in ipairs(DBL.dragons()) do
        if d.p ~= nil and d.r == nil and d.state ~= "landing" and d.state ~= "mounted" then
            Server.releasePassenger(d, "landed without rider")
        end
    end
end

-- Le joueur (numéro id, compte name) est-il encore là et vivant ? ok, raison.
local function present(id, name)
    local p = DBL.playerByNetId(id)
    if not p then return false, "offline" end
    if name and p:getUsername() ~= name then return false, "offline (number reused)" end
    if p:isDead() then return false, "dead" end
    return true, nil
end

-- Toutes les secondes (multijoueur) : cavaliers et passagers encore en ligne et en vie ? Un cavalier dont
-- aucun message de vol n'est arrivé depuis RIDE_TIMEOUT_MS (client figé, « abort » perdu, erreur Lua répétée)
-- perd aussi son siège : sinon les autres le verraient sur la selle à jamais, le passager resterait en l'air.
local RIDE_TIMEOUT_MS = 8000
function Server.checkSeats()
    local now = getTimestampMs()
    for _, d in ipairs(DBL.dragons()) do
        if d.r ~= nil then
            local ok, why = present(d.r, d.rn)
            if not ok then
                Server.riderLost(d, why)
            elseif d.state == "mounted" and now - (rt(d).rideMs or now) > RIDE_TIMEOUT_MS then
                Server.riderLost(d, string.format("no ride message for %.0f s", (now - rt(d).rideMs) / 1000))
            end
        elseif d.state == "mounted" then
            Server.riderLost(d, "no rider")
        end
        if d.p ~= nil then
            local ok, why = present(d.p, d.pn)
            if not ok then Server.releasePassenger(d, why) end
        end
    end
end

-- À chaque tic (multijoueur) : la chute des joueurs montés est remise à zéro sur leur copie du serveur.
-- Près d'un bâtiment, le serveur peut sinon calculer une chute et des dégâts sur sa copie (recherche 06 § 3).
local function holdFall(p)
    if p and not p:isDead() then
        p:setFallTime(0)
        p:setLastFallSpeed(0)
        if p:isbFalling() then p:setbFalling(false) end
    end
end

function Server.holdSeated()
    for _, d in ipairs(DBL.dragons()) do
        if d.r ~= nil then holdFall(DBL.playerByNetId(d.r)) end
        if d.p ~= nil then holdFall(DBL.playerByNetId(d.p)) end
    end
end

-- Au démarrage du serveur : les numéros en ligne sauvegardés ne veulent plus rien dire (chacun en reçoit un
-- nouveau en se connectant). Personne n'est monté : un dragon resté « monté » dans la sauvegarde repart.
function Server.startCleanup()
    local n = 0
    for _, d in ipairs(DBL.dragons()) do
        if d.r ~= nil or d.p ~= nil or d.state == "mounted" then
            n = n + 1
            d.r, d.rn, d.p, d.pn = nil, nil, nil, nil
            d.soft = nil
            if d.state == "mounted" then
                d.called = false
                Sim.setState(d, "takeoff")
            end
        end
    end
    DBL.log("server start: " .. #DBL.dragons() .. " dragon(s), " .. n .. " seat(s) cleared")
end

-- ---------------------------------------------------------------- envoi de l'état aux joueurs
local stAcc = 0
function Server.sendStates(dt)
    stAcc = stAcc + dt
    local periodic = stAcc >= ST_PERIOD
    if periodic then stAcc = 0 end
    local all = DBL.dragons()
    local dirty = {}
    for _, d in ipairs(all) do
        local r = rt(d)
        if r.dirty then
            r.dirty = false
            dirty[d] = true
        end
    end
    -- dragons disparus : à tout le monde
    if #Server.gone > 0 then
        local list = {}
        for _, id in ipairs(Server.gone) do table.insert(list, { i = id, s = "gone" }) end
        Server.gone = {}
        DBL.toClients("st", { d = list, q = nextQ() }, nil)
    end
    for _, p in ipairs(DBL.onlinePlayers()) do
        local list = {}
        local px, py = p:getX(), p:getY()
        for _, d in ipairs(all) do
            local wanted = dirty[d] or (periodic and d.state ~= "away")
            if wanted and DBL.dist2(px, py, d.x, d.y) <= Net.NEAR then
                table.insert(list, Server.encode(d))
            end
        end
        if #list > 0 then DBL.toClients("st", { d = list, q = nextQ() }, p) end
    end
end

-- Bilan des messages « ride » (journal -debug) : combien acceptés, ignorés (et pourquoi), relayés.
local rideLogAt = 0
function Server.logRides()
    local now = getTimestampMs()
    if now < rideLogAt then return end
    rideLogAt = now + LOG_RIDE_MS
    for _, d in ipairs(DBL.dragons()) do
        local r = RT[d]
        local s = r and r.stat
        if s and (s.ok + s.stale + s.jump + s.rate + s.bad) > 0 then
            DBL.log(string.format("ride relay #%d (%s): %d accepted (%.1f/s), ignored %d stale / %d jump / %d rate / %d bad, %d rs sent",
                d.id, tostring(s.who or d.rn or d.r), s.ok, s.ok * 1000 / LOG_RIDE_MS, s.stale, s.jump, s.rate, s.bad, s.sent))
            r.stat = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0 }
        end
    end
end

-- ---------------------------------------------------------------- vrais feux du souffle
-- Allume les feux prévus quand le jet arrive. Seul le serveur peut allumer un feu en multijoueur
-- (IsoFireManager.StartFire ne fait rien chez un joueur, recherche 07 § 1.1) ; il l'envoie ensuite lui-même
-- aux joueurs proches. Sur le serveur, comme le jeu (outil de feu, feu de camp) : énergie 100, vie 500.
function Server.processBurns()
    local q = Server.burnQueue
    if #q == 0 then return end
    local now = getTimestampMs() / 1000
    local cell = getCell()
    local mp = DBL.mode() == "server"
    local lit = {}
    for i = #q, 1, -1 do
        local t = q[i]
        if now >= t.at then
            table.remove(q, i)
            local sq = cell and cell:getGridSquare(t.x, t.y, t.z)
            if sq and IsoFire.CanAddFire(sq, true) then
                if mp then
                    IsoFireManager.StartFire(cell, sq, true, 100, 500)
                else
                    IsoFireManager.StartFire(cell, sq, true, 100)
                end
                table.insert(lit, string.format("%s %d,%d,%d", t.kind, t.x, t.y, t.z))
            end
        end
    end
    if #lit > 0 then DBL.log("breath set real fires: " .. table.concat(lit, " ; ")) end
end

-- Après un souffle (multijoueur) : tout zombie en feu près de l'impact ne propage pas le feu, pendant 6 s.
Server.guards = Server.guards or {}
function Server.guardStep()
    local now = getTimestampMs()
    for i = #Server.guards, 1, -1 do
        if now > Server.guards[i].untilMs then table.remove(Server.guards, i) end
    end
    if #Server.guards == 0 then return end
    local cell = getCell()
    if not cell then return end
    local zl = cell:getZombieList()
    for i = 0, zl:size() - 1 do
        local z = zl:get(i)
        if z and z:isOnFire() and z:getFireSpreadProbability() > 0 then
            for _, g in ipairs(Server.guards) do
                if math.abs(z:getZ() - g.z) <= 1 and DBL.dist2(z:getX(), z:getY(), g.x, g.y) <= g.r then
                    z:setFireSpreadProbability(0)
                    break
                end
            end
        end
    end
end

-- Zombies du cône, côté serveur : un zombie en feu peut allumer des feux de broussailles, et c'est le
-- serveur qui en décide (IsoGameCharacter.SpreadFireMP) ; la valeur posée par les joueurs ne lui arrive pas
-- (recherche 07 § 2.4). Multijoueur seulement (en solo, DBL_Ride.lua s'en charge déjà).
local CONE = math.cos(math.rad(40))
local function noSpread(d, reach, hx, hy)
    local cell = getCell()
    if not cell then return 0 end
    local zl = cell:getZombieList()
    local n = 0
    for i = 0, zl:size() - 1 do
        local z = zl:get(i)
        if z and z:getZ() <= d.z + 0.5 then
            local dx, dy = z:getX() - d.x, z:getY() - d.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 0.3 and dist <= reach + 1 and (dx * hx + dy * hy) / dist >= CONE then
                z:setFireSpreadProbability(0)
                n = n + 1
            end
        end
    end
    return n
end

-- ---------------------------------------------------------------- demandes des joueurs
local H = {}

-- Un joueur arrive (ou revient) : il n'est sur aucun dragon. On lui libère tout siège encore à son nom, et
-- on lui envoie l'état de tous les dragons.
function H.hello(player, args)
    local id, name = DBL.netId(player), DBL.userName(player)
    for _, d in ipairs(DBL.dragons()) do
        if d.r ~= nil and (d.r == id or (name and d.rn == name)) then Server.riderLost(d, "player rejoined") end
        if d.p ~= nil and (d.p == id or (name and d.pn == name)) then Server.releasePassenger(d, "player rejoined") end
    end
    local list = {}
    for _, d in ipairs(DBL.dragons()) do
        if d.state ~= "away" then table.insert(list, Server.encode(d)) end
    end
    DBL.toClients("snap", { d = list, q = nextQ() }, player)
    DBL.log(string.format("hello from %s (mod %s): dragon rider = %s ; snap of %d dragon(s) sent",
        who(player), tostring(args.v), tostring(DBL.isRider(player)), #list))
end

-- Appel d'un dragon (touche « action » d'un dragonnier, dehors).
function H.call(player, args)
    if not DBL.isRider(player) then
        reply(player, "call", false, "IGUI_DBL_NotBloodline")
        DBL.log("call by " .. who(player) .. " refused: not a dragon rider")
        return
    end
    if not DBL.isExposed(player) then
        reply(player, "call", false, "IGUI_DBL_GoOutside")
        DBL.log("call by " .. who(player) .. " refused: not outside")
        return
    end
    local P = pl(player)
    local now = getTimestampMs()
    if now - P.callMs < CALL_MIN_MS then return end
    P.callMs = now
    -- le sifflet s'entend chez les voisins (le dragonnier l'a déjà joué chez lui)
    DBL.toNear("ev", { i = 0, e = "call", x = player:getX(), y = player:getY(), z = player:getZ() },
        player:getX(), player:getY(), Net.NEAR, player)
    if Sim.call(player) then
        reply(player, "call", true, "IGUI_DBL_Calling")
    else
        reply(player, "call", false, "IGUI_DBL_AlreadyHere", true)
    end
end

-- Monter sur un dragon posé (siège du dragonnier).
function H.mount(player, args)
    local d = dragonOf(args)
    local ok, why = Sim.canMount(player, d, slack())
    if ok and d.r ~= nil then ok, why = false, "IGUI_DBL_SeatTaken" end
    if ok and Sim.seatedOn(player) then ok, why = false, "IGUI_DBL_SeatTaken" end
    if not ok then
        reply(player, "mount", false, why)
        DBL.log(string.format("mount by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    d.r, d.rn = DBL.netId(player), DBL.userName(player)
    d.p, d.pn = nil, nil
    d.called = true
    d.motion, d.flap = "ground", 0
    Sim.setState(d, "mounted")
    rt(d).vx, rt(d).vy, rt(d).vz = 0, 0, 0
    rt(d).rideMs = getTimestampMs()          -- départ du délai sans message de vol (checkSeats)
    seatChanged(d)
    -- le grognement du dragon s'entend chez les voisins (le cavalier le joue chez lui en montant)
    DBL.toNear("ev", { i = d.id, e = "growl", x = d.x, y = d.y, z = d.ground or 0 }, d.x, d.y, Net.NEAR, player)
    DBL.log(string.format("mount by %s on dragon #%d accepted", who(player), d.id))
end

-- Le sol sous (x, y) jusqu'à l'étage z. Si le serveur n'a pas cette partie de la carte, il croit le joueur.
local function groundAt(x, y, z, claimed)
    local cell = getCell()
    if cell and cell:getGridSquare(math.floor(x), math.floor(y), 0) == nil and claimed ~= nil then
        return claimed
    end
    return DBL.floorZ(x, y, z)
end

-- Descendre du dragon (posé, pas au-dessus d'un toit). Le passager descend aussi.
function H.dismount(player, args)
    local d = dragonOf(args)
    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then
        reply(player, "dismount", false, "IGUI_DBL_NotLanded")
        DBL.log("dismount by " .. who(player) .. " refused: not the rider of dragon #" .. tostring(args.i))
        return
    end
    local x, y, z = Net.num(args.x), Net.num(args.y), Net.num(args.z)
    if not (x and y and z) or DBL.dist2(x, y, d.x, d.y) > RIDE_JUMP or math.abs(z - d.z) > 3 then
        x, y, z = d.x, d.y, d.z               -- position absente ou invraisemblable : la dernière connue
    end
    local claimed = Net.num(args.g)
    if claimed then claimed = math.floor(claimed) end
    local ground = groundAt(x, y, z, claimed)
    if z > ground + DBL.saddleLevels() + 0.1 then
        reply(player, "dismount", false, "IGUI_DBL_LandFirst")
        DBL.log(string.format("dismount by %s refused: dragon #%d not landed (z=%.2f, ground %d)", who(player), d.id, z, ground))
        return
    end
    d.x, d.y = x, y
    d.ground = ground
    d.z = ground + DBL.saddleLevels()
    d.restUntil = DBL.hours() + 2.0
    d.r, d.rn, d.p, d.pn = nil, nil, nil, nil
    d.motion, d.flap = nil, nil
    Sim.setState(d, "landed")
    rt(d).vx, rt(d).vy, rt(d).vz = 0, 0, 0
    seatChanged(d)
    DBL.log(string.format("dismount by %s from dragon #%d accepted", who(player), d.id))
end

-- État du dragon monté, envoyé par son cavalier (10 fois par seconde en vol, 2 fois posé).
local MOTIONS = { ground = true, takeoff = true, land = true, glide = true, fly = true }
function H.ride(player, args)
    local d = dragonOf(args)
    local r = d and rt(d)
    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then
        if r then r.stat.bad = r.stat.bad + 1 end
        DBL.logEvery("ridebad" .. tostring(DBL.netId(player)), 5000,
            "ride from " .. who(player) .. " ignored: not the rider of dragon #" .. tostring(args.i))
        return
    end
    local st = r.stat
    local q, x, y, z = Net.num(args.q), Net.num(args.x), Net.num(args.y), Net.num(args.z)
    if not (q and x and y and z) then st.bad = st.bad + 1; return end
    if q <= r.rideQ then st.stale = st.stale + 1; return end         -- arrivé après un plus récent
    local now = getTimestampMs()
    local P = pl(player)
    -- seau de jetons : un jeton toutes les 80 ms, 2 au plus ; un message en coûte un
    P.rideBudget = math.min(RIDE_BURST, P.rideBudget + (now - P.rideMs) / RIDE_MIN_MS)
    P.rideMs = now
    if P.rideBudget < 1 then st.rate = st.rate + 1; return end
    local jump = DBL.dist2(d.x, d.y, x, y)
    local allowed = math.max(RIDE_JUMP, RIDE_SPEED_MAX * (now - r.rideMs) / 1000 + 2)
    if jump > allowed then
        st.jump = st.jump + 1
        DBL.logEvery("ridejump" .. d.id, 5000, string.format("ride #%d ignored: jump of %.1f tiles (allowed %.1f)", d.id, jump, allowed))
        return
    end
    if z < -0.5 or z > DBL.SCAN_TOP + 3 then st.bad = st.bad + 1; return end
    P.rideBudget = P.rideBudget - 1
    r.rideQ, r.rideMs = q, now
    st.who = d.rn or d.r
    d.x, d.y, d.z = x, y, z
    local a, b = Net.num(args.a), Net.num(args.b)
    if a and b and a * a + b * b > 0.01 then
        local l = math.sqrt(a * a + b * b)
        d.hx, d.hy = a / l, b / l
    end
    local u, w = Net.num(args.u) or 0, Net.num(args.w) or 0
    r.vx, r.vy, r.vz = math.max(-30, math.min(30, u)), math.max(-30, math.min(30, w)), 0
    d.motion = (type(args.m) == "string" and MOTIONS[args.m]) and args.m or "fly"
    d.flap = math.max(0, math.min(3, Net.num(args.f) or 1))
    local g = Net.num(args.g)
    if g and g >= 0 and g <= DBL.SCAN_TOP then d.ground = math.floor(g) end
    d.t = 0
    r.rq = r.rq + 1
    st.ok = st.ok + 1
    local out = { i = d.id, q = r.rq, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, u = r.vx, w = r.vy,
                  m = d.motion, f = d.flap, g = d.ground or 0 }
    st.sent = st.sent + DBL.toNear("rs", out, d.x, d.y, Net.NEAR, player)
end

-- Monter derrière le dragonnier (siège du passager) : n'importe quel joueur, sans le trait.
function H.board(player, args)
    local d = dragonOf(args)
    local ok, why = Sim.canBoard(player, d, slack())
    if ok and Sim.seatedOn(player) then ok, why = false, "IGUI_DBL_SeatTaken" end
    if not ok then
        reply(player, "board", false, why)
        DBL.log(string.format("board by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    d.p, d.pn = DBL.netId(player), DBL.userName(player)
    seatChanged(d)
    DBL.log(string.format("board by %s on dragon #%d accepted (rider %s)", who(player), d.id, tostring(d.rn or d.r)))
end

-- Le passager descend (dragon posé).
function H.leave(player, args)
    local d = dragonOf(args)
    if not isPassengerOf(d, player) then
        DBL.log("leave by " .. who(player) .. " refused: not the passenger of dragon #" .. tostring(args.i))
        return
    end
    local landed = d.state == "landed" or (d.state == "mounted" and Sim.isGrounded(d, 0.1))
    if not landed then
        reply(player, "leave", false, "IGUI_DBL_LandFirst")
        DBL.log("leave by " .. who(player) .. " refused: dragon #" .. d.id .. " not landed")
        return
    end
    Server.releasePassenger(d, "leave accepted")
end

-- Le joueur signale qu'il n'est plus en selle (mort, dragon disparu chez lui) : cavalier ou passager.
function H.abort(player, args)
    local d = dragonOf(args)
    if isRiderOf(d, player) then
        Server.riderLost(d, "abort: " .. tostring(args.why))
    elseif isPassengerOf(d, player) then
        Server.releasePassenger(d, "abort: " .. tostring(args.why))
    end
end

-- Souffle du dragon monté : relayé aux joueurs proches (flammes, lumières, sons, leurs zombies), vrais feux.
local KINDS = { roof = true, building = true, tree = true, wall = true, flammable = true }
function H.breath(player, args)
    local d = dragonOf(args)
    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then
        DBL.log("breath from " .. who(player) .. " ignored: not the rider of dragon #" .. tostring(args.i))
        return
    end
    local r = rt(d)
    local now = getTimestampMs()
    if now - r.breathMs < BREATH_MIN_MS then
        DBL.log(string.format("breath #%d ignored: %.1f s after the previous one", d.id, (now - r.breathMs) / 1000))
        return
    end
    local x, y, z = Net.num(args.x), Net.num(args.y), Net.num(args.z)
    local reach = Net.num(args.r)
    if not (x and y and z and reach) then return end
    reach = math.max(1, math.min(BREATH_REACH_MAX, reach))
    if DBL.dist2(d.x, d.y, x, y) > reach + 2 + slack() then
        DBL.log(string.format("breath #%d ignored: aim point %.1f tiles away (reach %.1f)", d.id, DBL.dist2(d.x, d.y, x, y), reach))
        return
    end
    r.breathMs = now
    local hx, hy = Net.num(args.a), Net.num(args.b)
    if not (hx and hy) or hx * hx + hy * hy < 0.25 then hx, hy = d.hx, d.hy end
    local l = math.sqrt(hx * hx + hy * hy)
    hx, hy = hx / l, hy / l
    local fx = { i = d.id, x = x, y = y, z = math.floor(z), a = hx, b = hy, r = reach }
    local relayed = DBL.toNear("breathFx", fx, d.x, d.y, Net.NEAR, player)
    local guarded = 0
    if DBL.mode() == "server" then
        local ok, n = pcall(noSpread, d, reach, hx, hy)
        if ok then guarded = n end
        -- les zombies enflammés par les autres joueurs (leurs copies du dragon ont 2 à 3 cases de retard) et
        -- ceux qui arrivent en courant : gardés pendant 6 s dans un cercle autour de l'impact (Server.guardStep)
        table.insert(Server.guards, { x = d.x + hx * reach * 0.6, y = d.y + hy * reach * 0.6, z = math.floor(z),
                                      r = reach + 4, untilMs = now + 6000 })
    end
    local queued = 0
    if DBL.sandbox("BreathBurns", true) and type(args.t) == "table" then
        local nowS = now / 1000
        for k = 1, BURN_MAX do
            local t = args.t[k]
            if type(t) ~= "table" then break end
            local tx, ty, tz = Net.num(t.x), Net.num(t.y), Net.num(t.z)
            if tx and ty and tz then
                tx, ty, tz = math.floor(tx), math.floor(ty), math.floor(tz)
                local far = DBL.dist2(d.x, d.y, tx + 0.5, ty + 0.5)
                if far <= reach * 1.15 + 3 and tz >= 0 and tz <= math.floor(d.z) + 1 then
                    -- délai : distance le long du jet (donnée par le cavalier, sinon calculée ici)
                    local along = Net.num(t.d)
                    if along == nil then along = (tx + 0.5 - d.x) * hx + (ty + 0.5 - d.y) * hy end
                    along = math.max(0, math.min(reach + 3, along))
                    local kind = (type(t.k) == "string" and KINDS[t.k]) and t.k or "flammable"
                    table.insert(Server.burnQueue, { at = nowS + BURN_DELAY + along * 0.02, x = tx, y = ty, z = tz, kind = kind })
                    queued = queued + 1
                end
            end
        end
    end
    DBL.log(string.format("breath #%d from %s: relayed to %d player(s), %d real fire(s) queued, %d server zombie(s) guarded",
        d.id, who(player), relayed, queued, guarded))
end

-- Point d'entrée de toutes les demandes (multijoueur : OnClientCommand ; solo : appel direct, DBL_Net.lua).
function Server.handle(cmd, player, args)
    if player == nil or type(cmd) ~= "string" then return end
    local h = H[cmd]
    if not h then
        DBL.logEvery("unknown" .. cmd, 10000, "server: unknown command " .. cmd)
        return
    end
    if args ~= nil and type(args) ~= "table" then return end
    local ok, err = pcall(h, player, args or {})
    if not ok then DBL.log("server: error in " .. cmd .. ": " .. tostring(err)) end
end

-- ---------------------------------------------------------------- boucle principale
local lastMs = nil
local lastCheck = -1
local started = false
local seatAcc = 0

local function step(dt)
    local mp = DBL.mode() == "server"
    if mp and not started then
        started = true
        Server.startCleanup()
    end
    local players = DBL.onlinePlayers()
    if #players == 0 then return end
    local now = DBL.hours()
    if math.floor(now * 60) ~= lastCheck then          -- une fois par minute de jeu
        lastCheck = math.floor(now * 60)
        Sim.census()
    end
    for _, d in ipairs(DBL.dragons()) do
        if d.state ~= "mounted" then
            local player = Sim.focus(d, players)
            if player then
                local x0, y0, z0 = d.x, d.y, d.z
                Sim.update(d, dt, player, now)
                if DBL.getDragon(d.id) == d then
                    -- vitesse de ce tic, envoyée avec l'état : les joueurs prolongent le mouvement avec elle
                    local r = rt(d)
                    r.vx, r.vy, r.vz = (d.x - x0) / dt, (d.y - y0) / dt, (d.z - z0) / dt
                    if DBL.dist2(x0, y0, d.x, d.y) > 20 then r.vx, r.vy, r.vz = 0, 0, 0 end   -- saut (début d'un passage)
                end
            end
        end
    end
    Server.releaseLanded()
    if mp then
        Server.holdSeated()
        seatAcc = seatAcc + dt
        if seatAcc >= 1 then
            seatAcc = 0
            Server.checkSeats()
        end
        Server.sendStates(dt)
        Server.logRides()
    end
    if #Server.burnQueue > 0 then
        local ok, err = pcall(Server.processBurns)
        if not ok then Server.burnQueue = {}; DBL.log("burn error: " .. tostring(err)) end
    end
    if #Server.guards > 0 then
        local ok, err = pcall(Server.guardStep)
        if not ok then Server.guards = {}; DBL.log("guard error: " .. tostring(err)) end
    end
end

-- Un tic : 10 par seconde sur un serveur (recherche 05 § 1.4), à chaque image en solo.
function Server.onTick()
    local ms = getTimestampMs()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    lastMs = ms
    if dt <= 0 or isGamePaused() then return end
    step(math.min(dt, 0.25))
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= DBL.NET then return end
    Server.handle(command, player, args)
end)

-- Sur un serveur : Events.OnTick. En solo, c'est DBL_World.lua (World.onTick) qui appelle Server.onTick au
-- début de chaque image, AVANT d'animer les dragons et de faire voler le dragon monté : le même ordre
-- qu'en 0.2 (ce fichier est chargé après ceux du joueur, son OnTick passerait sinon en dernier).
if DBL.mode() == "server" then
    Events.OnTick.Add(Server.onTick)
end
