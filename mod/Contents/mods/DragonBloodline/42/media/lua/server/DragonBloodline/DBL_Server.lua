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
--   - surveille les joueurs montés : chute remise à zéro, cavalier parti ou mort → le dragon se pose ;
--   - 0.4 : tient « ton dragon » (un par compte, nom, nid), son endurance et ses charges de souffle, donne l'XP
--     de la compétence « Dressage de dragon » et fait respecter ses paliers (altitude, vitesse, souffle,
--     passager) avec le niveau qu'il connaît ; il en informe le propriétaire (message « dst ») ;
--   - 0.5 : tient ses besoins (lien, faim, santé, humeur, DBL_Needs.lua) une fois par minute de jeu avec le
--     rattrapage du temps passé au nid ou hors ligne, et chaque demi-seconde ce qui blesse un dragon posé
--     (zombies collés, feux sous lui) ; caresser et nourrir (« pet », « feed » : il retire lui-même la viande de
--     l'inventaire) ; la fuite au nid d'un dragon à bout de forces ; la défense du cavalier posé (lien 80) ;
--   - 0.9.0 (« Le souffle qui cuit », DBL_Crafts.lua) : souffle de cokerie (« coke »), écaille de mue à la caresse,
--     onguents (« heal »), sifflet du Creux (« whistle »), saut en parachute avec Knox Parachute (« jump »), traces des
--     sauvages qui se sont posés (reposoirs), tertre d'un dragon mort ; la petite API publique (DBL_API.lua) : signal
--     après chaque souffle, cases protégées des vrais feux, souffle « outil » pour les autres mods.
-- En solo, le même code tourne sur la machine du joueur : les « envois » sont des appels directs
-- (DBL_Net.lua) et les vérifications donnent les mêmes réponses qu'en 0.2.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Sim"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Robes"
require "DragonBloodline/DBL_Needs"
require "DragonBloodline/DBL_API"
require "DragonBloodline/DBL_Crafts"
require "DragonBloodline/DBL_Backup"

local DBL = DragonBloodline
DBL.Server = DBL.Server or {}
local Server = DBL.Server
local Sim = DBL.Sim
local Net = DBL.Net
local Skill = DBL.Skill
local Dragon = DBL.Dragon
local Robes = DBL.Robes
local Needs = DBL.Needs
local API = DBL.API
local Crafts = DBL.Crafts
local Backup = DBL.Backup

local ST_PERIOD = 0.25          -- état des dragons envoyé 4 fois par seconde
local RIDE_MIN_MS = 80          -- en moyenne, au plus un message « ride » toutes les 80 ms par joueur...
local RIDE_BURST = 2            -- ... avec 2 d'avance permis (le réseau en rapproche parfois deux)
local RIDE_JUMP = 8             -- saut maximal (cases) d'un état « ride » au suivant...
local RIDE_SPEED_MAX = 15       -- ... ou ce qu'on parcourt à 15 cases/s depuis le dernier état accepté
local BREATH_MARGIN_MS = 500    -- délai entre deux souffles : celui du palier (3 à 6 s), moins 0,5 s pour le réseau
local BREATH_REACH_MAX = 16     -- portée maximale d'un souffle (8 + 0,8 par étage d'altitude, et une marge), × robe
local BURN_MAX = 4              -- vrais feux au plus par souffle
local BURN_DELAY = 0.35         -- secondes : le temps que le jet arrive
local CALL_MIN_MS = 5000        -- au plus un appel toutes les 5 s par joueur (le jeu en impose 10)
local LOG_RIDE_MS = 5000        -- bilan des messages « ride » toutes les 5 s
local SPEED_MARGIN = 1.25       -- vitesse permise au palier × 1,25 (+ 1,5 case) entre deux messages « ride »
local ALT_MARGIN = 0.3          -- altitude permise au palier + 0,3 étage
local SINK_MIN = 0.9            -- au-dessus de l'altitude permise (le sol a baissé), il redescend à 0,9 étage/s au moins
local STATS_MS = 1000           -- description « dst » envoyée au propriétaire au plus une fois par seconde (sauf changement)
local STATS_CHECK_MS = 250      -- (0.6) on regarde si elle a changé au plus 4 fois par seconde, pas à chaque tic
local NEEDS_TICK = 0.5          -- 0.5 : blessures d'un dragon posé (zombies collés, feux sous lui), toutes les 0,5 s
local SELF_FIRE_MS = 60000      -- un nouvel épisode « blessé par ses propres feux » (-2 de lien) après 60 s sans feu

-- ---------------------------------------------------------------- état du serveur (non sauvegardé)
-- Pour chaque dragon (clé : sa table) : vitesse, numéros de séquence, horloges des vérifications.
local RT = {}
local function rt(d)
    local r = RT[d]
    if not r then
        r = { n = 0, rq = 0, vx = 0, vy = 0, vz = 0, rideQ = -1, rideMs = 0, breathMs = -1e12, dirty = false,
              stat = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0, fast = 0, alt = 0, tired = 0 },
              -- vol monté (Server.mountedStep) : vitesses mesurées, temps en l'air, XP de vol
              air = false, airT = 0, flightAcc = 0, hs = 0, vs = 0, forced = false,
              statsMs = -1e12, statsCheckMs = -1e12, statsQ = 0,
              -- besoins (0.5) : vol ensemble (lien, faim), feux sous lui, défense du cavalier
              bondAcc = 0, fireMs = -1e12, defendMs = -1e12 }
        RT[d] = r
    end
    return r
end

-- Pour chaque joueur (clé : son numéro en ligne) : horloges anti-répétition.
-- 0.10.5 : le serveur redonne les numéros à chaque connexion ; un nouveau venu qui reçoit celui d'un joueur parti
-- héritait de ses horloges (son premier appel dans les 5 s était ignoré, sans réponse) : l'entrée garde le nom du
-- compte, un autre nom repart de zéro. (Pas d'effacement au « hello » : un jeu modifié s'en servirait pour remettre
-- ses délais à zéro.)
local PL = {}
local function pl(player)
    local id = DBL.netId(player) or -1
    local name = DBL.userName(player)
    local p = PL[id]
    if not p or p.name ~= name then
        p = { rideMs = 0, rideBudget = RIDE_BURST, callMs = -1e12, feedMs = 0, cokeMs = 0, healMs = 0,
              whistleMs = -1e12, name = name }
        PL[id] = p
    end
    return p
end

-- Repas, cuissons et soins : une action d'environ 3 s, donc au plus un toutes les `every` ms par joueur en moyenne (un jeu
-- modifié en enverrait des dizaines), CARE_AHEAD d'avance : après un gel du réseau, ceux d'une file arrivent ensemble. En
-- solo, pas de limite : en accéléré, l'action ne dure que 0,6 s. P[key] : l'heure où l'avance prise est rattrapée.
local CARE_AHEAD = 3
local function tooSoon(P, key, every, now)
    return DBL.mode() == "server" and P[key] - now > every * CARE_AHEAD
end
local function noteCare(P, key, every, now)
    P[key] = math.max(P[key], now) + every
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

-- 0.10.12 : le cavalier du dragon, cherché par son numéro ET son nom (un numéro repris par un nouveau venu dans la
-- seconde avant Server.checkSeats n'est pas lui).
local function riderOf(d)
    local p = d and d.r ~= nil and DBL.playerByNetId(d.r) or nil
    if p and isRiderOf(d, p) then return p end
    return nil
end

local function isPassengerOf(d, player)
    if not d or d.p == nil or d.p ~= DBL.netId(player) then return false end
    return d.pn == nil or d.pn == DBL.userName(player)
end

-- 0.10.12 : le passager, de même (numéro et nom).
local function passengerOf(d)
    local p = d and d.p ~= nil and DBL.playerByNetId(d.p) or nil
    if p and isPassengerOf(d, p) then return p end
    return nil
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
-- 0.4 : cp = le cavalier peut emmener un passager (palier 4 de sa compétence), pour les dragons montés.
function Server.encode(d)
    local r = rt(d)
    local e = { i = d.id, s = d.state, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, u = r.vx, w = r.vy, v = r.vz,
                m = d.motion, f = d.flap, g = d.ground or 0, wd = d.wild, r = d.r, p = d.p, n = r.n,
                ro = d.robe or "R" }
    if d.r ~= nil then
        local ok, why = Sim.passengerAllowed(d)
        e.cp = ok
        if not ok then e.cr = why end              -- 0.5 : la raison (palier 4, ou lien 60)
    end
    return e
end

-- ---------------------------------------------------------------- ton dragon (0.4)
-- Description du dragon envoyée à son propriétaire (message « dst », multijoueur) : nom, endurance, épuisé,
-- charges du souffle. Tout de suite si force (changement), sinon au plus une fois par seconde quand l'endurance
-- bouge. En solo, le joueur lit le vrai dragon : rien à envoyer.
-- 0.5 : et ses besoins (lien du propriétaire, faim, santé, humeur, nerveux, enfui, dernière caresse), arrondis ;
-- envoyés seulement au propriétaire (comme la confiance des animaux du jeu, que le serveur n'envoie qu'au joueur
-- concerné, recherche 08 § 4).
-- 0.5 (relecture, point 7) : et les états calculés ici (sf), que le joueur n'a pas à recomparer sur des valeurs arrondies.
local function serverFlags(d)
    local f = Needs.serverFlags(d)
    f.canFly = Dragon.canTakeOff(d)
    f.canBreathe = (Needs.canBreathe(d))
    return f
end

local function needsKey(d)
    local f = serverFlags(d)
    return string.format("%d/%.2f/%.2f/%d/%s/%s/%s/%s/%s/%s%s%s%s%s%s", math.floor(Needs.bondOf(d) + 0.5), d.hunger or 0, d.health or 1,
        math.floor((d.stress or 0) + 0.5), tostring(d.nervous == true), tostring(d.fled == true), tostring(d.petAt),
        tostring(d.healAt), tostring(d.calmAt),
        tostring(f.hungry), tostring(f.starving), tostring(f.hurt), tostring(f.restless), tostring(f.canFly), tostring(f.canBreathe))
end

function Server.sendStats(d, force)
    if DBL.mode() ~= "server" or not d or d.owner == nil then return end
    local r = rt(d)
    local now = DBL.ms()
    -- (0.6 : les délais d'abord, puis la comparaison : avant, needsKey et playerByAccount tournaient à chaque tic ;
    -- un changement part dès que la dernière description a 1 s, après 0,25 s au plus)
    if not force then
        if now - r.statsMs < STATS_MS or now - r.statsCheckMs < STATS_CHECK_MS then return end
        r.statsCheckMs = now
    end
    local st = math.floor((d.stamina or 1) * 1000 + 0.5) / 1000
    local nk = Needs.has(d) and needsKey(d) or ""
    if not force and r.sentSt ~= nil and math.abs(st - r.sentSt) < 0.004 and r.sentCh == d.charges and r.sentNeeds == nk then
        return
    end
    local p = DBL.playerByAccount(d.owner)
    if not p then return end
    r.statsMs, r.sentSt, r.sentCh, r.sentNeeds = now, st, d.charges, nk
    r.statsQ = r.statsQ + 1
    local args = { i = d.id, q = r.statsQ, nk = d.nameId, nm = d.name, st = st, ti = d.tired == true,
                   ch = d.charges, cx = Dragon.chargesMax(d), ro = d.robe or "R" }
    if Needs.has(d) then
        args.bd = math.floor(Needs.bondOf(d) + 0.5)
        args.hu = math.floor((d.hunger or 0) * 100 + 0.5) / 100
        args.he = math.floor((d.health or 1) * 100 + 0.5) / 100
        args.sr = math.floor((d.stress or 0) + 0.5)
        args.nv = d.nervous == true
        args.fl = d.fled == true
        args.pa = d.petAt
        args.fu = d.fledUntil
        args.ha = d.healAt                  -- (0.9.0) dernier soin qui guérit, dernière fumée (DBL_Crafts.lua)
        args.ca = d.calmAt
        args.sf = serverFlags(d)
    end
    DBL.toClients("dst", args, p)
end

-- Le dragon du compte de ce dragonnier, créé s'il n'en a pas (à son nid). Parties d'avant la 0.4 : il reçoit
-- d'abord le dragon de la famille sur lequel il est assis (sauvegarde en vol), ou celui de la famille qu'il
-- avait appelé ; aucun dragon sauvage n'est effacé. nil pour un personnage qui n'est pas de la lignée.
function Server.ensureDragon(player)
    if not player or not DBL.isRider(player) then return nil end
    local account = DBL.account(player)
    if not account then return nil end
    -- 0.10.25 : après un plantage du serveur, son dragon revient de la copie gardée dans son personnage (DBL_Backup.lua)
    Backup.restore(player, account)
    local d = Dragon.ofAccount(account)
    if d then
        Dragon.defaults(d)
        return d
    end
    if DBL.mode() == "sp" then
        -- solo : le dragon sur lequel il est assis (Ride.resume vient de le remettre en selle), ou celui de la
        -- famille qu'il avait appelé (en solo, le seul joueur a toujours le numéro 0)
        local seated = Sim.seatedOn(player)
        if seated and seated.owner == nil then
            d = seated
        else
            local me = DBL.netId(player)
            for _, o in ipairs(DBL.dragons()) do
                if not o.wild and o.owner == nil and o.caller ~= nil and o.caller == me and o.state ~= "away" then
                    d = o
                    break
                end
            end
        end
    else
        -- multijoueur : les sièges sont effacés au démarrage et les numéros en ligne redonnés à chaque connexion
        -- (un autre joueur peut avoir l'ancien numéro) : seulement le dragon de la famille que CE compte montait
        -- à l'arrêt du serveur (d.legacyRider, noté par Server.startCleanup) ; sinon un dragon neuf
        for _, o in ipairs(DBL.dragons()) do
            if not o.wild and o.owner == nil and o.legacyRider ~= nil and o.legacyRider == account then
                d = o
                break
            end
        end
    end
    if d then
        d.legacyRider = nil
        Dragon.adopt(d, account, player)
        DBL.log(string.format("dragon #%d (from an older save) given to %s", d.id, who(player)))
    else
        d = Dragon.create(account, player)
        DBL.log(string.format("new dragon #%d for %s, nest at %.0f,%.0f", d.id, who(player), d.homeX, d.homeY))
        -- 0.8 : son dragon d'avant est mort (Server.flee) : celui-ci est « un autre dragon du Creux », et le prochain
        -- appel réussi le dit au joueur (H.call)
        local st = DBL.store()
        if st.lost and st.lost[account] then
            st.lost[account] = nil
            d.replaced = true
        end
        -- 0.9.0 : un tertre a été dressé pour le dragon d'avant (Server.checkGraves) : lien 40 au lieu de 30
        if st.cairn and st.cairn[account] then
            st.cairn[account] = nil
            d.bond = d.bond or {}
            d.bond[account] = math.max(d.bond[account] or 0, Crafts.CAIRN_BOND)
            DBL.log(string.format("dragon #%d starts at bond %d (cairn of the previous one)", d.id, d.bond[account]))
        end
    end
    Backup.write(player, account, d)
    rt(d).dirty = true
    Server.sendStats(d, true)
    return d
end

-- 0.10.5 : « en selle » (DBL_mounted) et « passager » (DBL_passenger) dans la copie du serveur des données du
-- joueur (c'est elle qui revient au joueur après une reconnexion, Ride.resume). Le jeu du joueur envoie ces deux
-- clés (commande « flags », DBL_Ride.lua keepFlags) ; jusqu'à la 0.10.4, il envoyait toute sa copie
-- (transmitModData), qui remplaçait celle du serveur : une clé écrite par le serveur seul (par ce mod : DBL_letter,
-- DBL_whistle ; par un autre mod) disparaissait à chaque montée et à chaque descente (vu en jeu 42.23.0 sur le banc
-- de pz-modkit).
local function setFlags(player, m, p, a, dx, dy)
    if DBL.mode() ~= "server" or not player then return end
    local md = player:getModData()
    if md.DBL_mounted ~= m then md.DBL_mounted = m end
    if md.DBL_passenger ~= p then md.DBL_passenger = p end
    if md.DBL_ashore ~= a then md.DBL_ashore = a end         -- 0.10.16 : mené à la rive (DBL_Ride.lua, markAshore)
    -- 0.10.17 : le dernier endroit sec survolé (DBL_Ride.lua, Ride.noteDry) ; un message sans lui ne l'efface pas
    if dx ~= nil and md.DBL_dryX ~= dx then md.DBL_dryX = dx end
    if dy ~= nil and md.DBL_dryY ~= dy then md.DBL_dryY = dy end
end

-- Un siège a changé : numéro de siège + 1 (les joueurs ignorent un message de siège plus ancien), et tout le
-- monde est prévenu.
local function seatChanged(d, passengerOnly)
    local r = rt(d)
    r.n = r.n + 1
    r.rideQ = -1                -- un nouveau cavalier recommence ses numéros
    r.rideMs, r.rideTick = DBL.ms(), Server.ticks
    -- 0.10.23 : la position notée à une image lente (Server.stalled) ne sert pas au cavalier suivant (relecture du
    -- 2026-12-22 : remonté dans la fenêtre, un bond de 36 cases était pris d'un coup). Seulement quand la selle change :
    -- un passager qui monte ou descend ne la ferme pas au cavalier, qui reste le même (relecture de la 0.10.23 : après
    -- une image lente de 3 s, sa copie avait 20,8 cases de retard 0,5 s plus tard, au lieu de rattraper d'un coup).
    if not passengerOnly then r.stallUntil = 0 end
    if d.r == nil then r.riderIs = nil end          -- (0.10.35) sièges vides : ne pas retenir un joueur parti (H.hello)
    if d.p == nil then r.passengerIs = nil end
    r.dirty = true
    DBL.toClients("seat", { i = d.id, r = d.r, p = d.p, n = r.n }, nil)
end
Server.seatChanged = seatChanged       -- (aussi pour les bancs hors jeu)

-- ---------------------------------------------------------------- ce que la simulation annonce
Sim.listener.event = function(d, e, x, y, z, target)
    local args = { i = d.id, e = e, x = x, y = y, z = z }
    if target then args.t = DBL.netId(target) end
    DBL.toNear("ev", args, x, y, Net.NEAR, nil)
end

Sim.listener.changed = function(d)
    rt(d).dirty = true
    -- (0.10.0) un sauvage en vol : un passage, que l'AEBS dira au bulletin suivant (DBL_RadioServer.lua)
    if d and d.wild and DBL.RadioServer then
        local ok, err = pcall(DBL.RadioServer.onChanged, d)
        if not ok then DBL.logError("radio", "radio error: " .. tostring(err)) end
    end
end

-- (0.9.0) un dragon posé repart calmement : un sauvage laisse parfois une trace (reposoir, Server.leaveTrace)
Sim.listener.tookOff = function(d)
    if d and d.wild then
        local ok, err = pcall(Server.leaveTrace, d)
        if not ok then DBL.logError("trace", "trace error: " .. tostring(err)) end
    end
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
-- 0.10.26 : mort en selle, en multijoueur : une seconde plus tard, le serveur envoie à tous l'endroit de la mort, celui de SA
-- copie du joueur, et le corps y est créé. Le jeu du mort l'avait posé sur la rive (DBL_Ride.lua, layDead) : ramené sur
-- l'eau, où il ne se fouille pas (essai du 2026-12-27, serveur dédié). La copie du serveur est donc posée au même endroit,
-- et tenue là jusqu'à la création du corps.
local LAY_MS = 5000
Server.laying = {}           -- numéro du joueur -> { n = compte, untilMs, x, y, z }
local function layLater(id, name, why)
    if id == nil or DBL.mode() ~= "server" then return end
    why = tostring(why)
    if not (why:find("dead", 1, true) or why:find("died", 1, true)) then return end
    Server.laying[id] = { n = name, untilMs = DBL.ms() + LAY_MS }
end
function Server.layBodies()
    local now, over = DBL.ms(), {}
    for id, b in pairs(Server.laying) do
        local p = DBL.playerByNetId(id)
        if p == nil or now > b.untilMs or (b.n and p:getUsername() ~= b.n) then
            over[#over + 1] = id
        elseif p:isDead() then
            if b.x == nil then
                local md = p:getModData()
                local fx, fy = md.DBL_dryX, md.DBL_dryY
                if type(fx) ~= "number" or type(fy) ~= "number" then fx, fy = nil, nil end
                b.x, b.y, b.z = Sim.bodySpot(p:getX(), p:getY(), p:getZ(), fx, fy)
                DBL.log(string.format("%s died in the saddle at %.1f,%.1f z=%.2f: body laid at %.1f,%.1f z=%d", who(p),
                    p:getX(), p:getY(), p:getZ(), b.x, b.y, b.z))
            end
            p:setX(b.x); p:setY(b.y); p:setZ(b.z)
            p:setLastX(b.x); p:setLastY(b.y); p:setLastZ(b.z)
        end
    end
    for _, id in ipairs(over) do Server.laying[id] = nil end
end

-- Le passager descend (ou est libéré par le serveur).
function Server.releasePassenger(d, why)
    layLater(d.p, d.pn, why)
    DBL.log(string.format("passenger %s released from dragon #%d (%s)", tostring(d.pn or d.p), d.id, why))
    d.p, d.pn = nil, nil
    d.soft = nil
    seatChanged(d, true)
end

-- Le cavalier n'est plus là (parti, mort, revenu en jeu, ou il a signalé un problème). Sans passager, le
-- dragon repart tout de suite, comme en 0.2 ; avec un passager, il se pose d'abord doucement (le serveur
-- libère le passager une fois posé, Server.releaseLanded).
function Server.riderLost(d, why)
    local passenger = d.p
    DBL.log(string.format("rider %s of dragon #%d gone (%s): %s", tostring(d.rn or d.r), d.id, why,
        passenger and "landing with the passenger" or "takeoff"))
    layLater(d.r, d.rn, why)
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
-- 0.10.21 : ... et au moins 20 images du serveur. Un serveur figé (sauvegarde, chargement de la carte, machine trop
-- chargée) n'en compte pas : partie hébergée du 2026-12-22, 6 images en 9,3 s, et à la reprise les deux cavaliers
-- perdaient leur siège en plein vol, alors que leurs jeux n'avaient pas cessé d'envoyer. Un serveur qui rame sans
-- cesse (2,5 images par seconde) compte encore le silence d'un jeu bloqué en 8 s.
local RIDE_TIMEOUT_TICKS = 20
Server.ticks = 0             -- 0.10.21 : images du serveur (Server.onTick)
Server.tickMs = nil          -- 0.10.21 : heure de la dernière
Server.resumeMs = 0          -- 0.10.21 : fin de la dernière image lente (Server.stalled)
local STALL_SETTLE_MS = 1000 -- 0.10.21 : messages en attente pendant une image lente, lus dans cette fenêtre...
local STALL_RATE = 12        -- 0.10.23 : messages de vol par seconde au plus depuis la position notée (voir H.ride)...
local STALL_SLACK = 15       -- ... plus ceux-ci
local RATE_QUIET_MS = 500    -- ... et tant que le seau de jetons en jette (sur un serveur dédié, la file est lue en
                             -- plusieurs images : ~200 messages après un gel de 10,5 s, le 2026-12-22)
-- 0.10.24 : posé dans l'abri (safehouse) d'un autre joueur, quand le serveur l'interdit (option « SafehouseAllowTrepass »
-- à faux). À pied, le jeu en expulse un joueur au bout de quelques secondes (2 à 16 vues) ; en selle, il y restait
-- (essai du 2026-12-26, 42.23.0, serveur dédié). Le cavalier est mis à pied au bout de TRESPASS_S secondes, et le jeu
-- fait le reste. Le survol reste permis.
local TRESPASS_S = 3
local function trespassing(d, rider)
    if rider == nil or not Sim.isGrounded(d, 0.05) then return false end
    local sq = getCell() and getCell():getGridSquare(math.floor(d.x), math.floor(d.y), 0)
    if sq == nil or SafeHouse == nil then return false end
    local ok, allowed = pcall(function() return SafeHouse.isSafehouseAllowTrepass(sq, rider) end)
    return ok and allowed == false
end

function Server.checkSeats()
    local now = DBL.ms()
    for _, d in ipairs(DBL.dragons()) do
        if d.r ~= nil then
            local ok, why = present(d.r, d.rn)
            local r = rt(d)
            local quiet = now - (r.rideMs or now)
            if not ok then
                Server.riderLost(d, why)
            elseif d.state == "mounted" and quiet > RIDE_TIMEOUT_MS
                and Server.ticks - (r.rideTick or Server.ticks) >= RIDE_TIMEOUT_TICKS then
                Server.riderLost(d, string.format("no ride message for %.0f s", quiet / 1000))
            elseif d.state == "mounted" and trespassing(d, riderOf(d)) then
                r.trespass = (r.trespass or 0) + 1
                if r.trespass >= TRESPASS_S then
                    r.trespass = 0
                    reply(riderOf(d), "seat", false, "IGUI_DBL_NotYourSafehouse")
                    Server.riderLost(d, "landed in the safehouse of another player")
                end
            else
                r.trespass = 0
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
        if d.r ~= nil then holdFall(riderOf(d)) end
        if d.p ~= nil then holdFall(passengerOf(d)) end
    end
end

-- Au démarrage du serveur : les numéros en ligne sauvegardés ne veulent plus rien dire (chacun en reçoit un
-- nouveau en se connectant). Personne n'est monté : un dragon resté « monté » dans la sauvegarde repart.
function Server.startCleanup()
    local n = 0
    for _, d in ipairs(DBL.dragons()) do
        d.caller = nil          -- (0.6) numéro en ligne d'avant le redémarrage : un dragon appelé irait vers celui qui l'a reçu
        -- (0.10.6) le compte de l'appelant (callern) reste : il ne change pas, et le dragon appelé va se poser près de
        -- lui quand il revient (Sim.focus), et non près du joueur le plus proche
        -- (0.10.15) une partie d'avant la 0.10.5 n'a pas ce compte : seul son propriétaire appelle un dragon (H.call),
        -- c'est donc lui (sinon il se posait près du premier autre joueur venu et l'y attendait 2 heures)
        if d.callern == nil and not d.wild and d.owner ~= nil
            and (d.state == "called" or (d.state == "landing" and d.called)) then
            d.callern = d.owner
        end
        d.tgt, d.tgtn = nil, nil   -- (0.10.5) la victime d'un piqué
        if d.state == "dive" then
            -- (0.10.6) un piqué coupé par l'arrêt du serveur ne reprend pas : sans victime, Sim.focus aurait visé le
            -- joueur le plus proche, sans tirage de la chance d'attaque ni alerte (relecture du 2026-12-18)
            Sim.setState(d, "climb")
            DBL.log("server start: dragon #" .. tostring(d.id) .. " was diving: it climbs back")
        end
        if d.r ~= nil or d.p ~= nil or d.state == "mounted" then
            n = n + 1
            -- partie d'avant la 0.4 : le compte qui montait ce dragon de la famille le recevra (Server.ensureDragon)
            if not d.wild and d.owner == nil and d.rn ~= nil then d.legacyRider = d.rn end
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
    local dirty, wanted = {}, {}                  -- wanted (0.10.34) : ceux dont il y a quelque chose à dire ; un dragon au
    for _, d in ipairs(DBL.dragons()) do          -- nid n'est plus comparé à chaque joueur à chaque tic
        local r = rt(d)
        if r.dirty then
            r.dirty = false
            dirty[d] = true
        end
        if dirty[d] or (periodic and d.state ~= "away") then table.insert(wanted, d) end
    end
    -- dragons disparus : à tout le monde
    if #Server.gone > 0 then
        local list = {}
        for _, id in ipairs(Server.gone) do table.insert(list, { i = id, s = "gone" }) end
        Server.gone = {}
        DBL.toClients("st", { d = list, q = nextQ() }, nil)
    end
    if #wanted == 0 then return end
    local enc = {}                                -- (0.6 : chaque dragon encodé une fois, pas une fois par joueur)
    for _, p in ipairs(DBL.onlinePlayers()) do
        local list = {}
        local px, py = p:getX(), p:getY()
        for _, d in ipairs(wanted) do
            -- un dragon qui rentre au nid y est téléporté, loin de ceux qui le voyaient : « away » part à tous
            local everyone = dirty[d] and d.state == "away"
            if everyone or DBL.dist2(px, py, d.x, d.y) <= Net.NEAR then
                enc[d] = enc[d] or Server.encode(d)
                table.insert(list, enc[d])
            end
        end
        if #list > 0 then DBL.toClients("st", { d = list, q = nextQ() }, p) end
    end
end

-- Bilan des messages « ride » (journal -debug) : combien acceptés, ignorés (et pourquoi), relayés.
local rideLogAt = 0
function Server.logRides()
    local now = DBL.ms()
    if now < rideLogAt then return end
    rideLogAt = now + LOG_RIDE_MS
    for _, d in ipairs(DBL.dragons()) do
        local r = RT[d]
        local s = r and r.stat
        if s and (s.ok + s.stale + s.jump + s.rate + s.bad) > 0 then
            DBL.log(string.format("ride relay #%d (%s): %d accepted (%.1f/s), ignored %d stale / %d rate / %d bad, "
                .. "limited %d jump / %d speed / %d altitude / %d tired, %d rs sent",
                d.id, tostring(s.who or d.rn or d.r), s.ok, s.ok * 1000 / LOG_RIDE_MS, s.stale, s.rate, s.bad,
                s.jump, s.fast, s.alt, s.tired, s.sent))
            r.stat = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0, fast = 0, alt = 0, tired = 0 }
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
    local now = DBL.ms() / 1000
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
    local now = DBL.ms()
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
                    Dragon.hush(z)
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
                Dragon.hush(z)
                n = n + 1
            end
        end
    end
    return n
end

-- ---------------------------------------------------------------- demandes des joueurs
local H = {}

-- Un joueur arrive (ou revient) : il n'est sur aucun dragon. On lui libère tout siège encore à son nom, et
-- on lui envoie l'état de tous les dragons. 0.4 : un dragonnier reçoit son dragon (créé à son nid s'il n'en a
-- pas) et sa description ; un personnage de la lignée d'une partie 0.3, sans le métier, reçoit le niveau de
-- départ de la compétence (Skill.grantStart). En solo, le jeu du joueur dit aussi bonjour (sans « snap » ni
-- sièges : la reprise du vol après un chargement est faite par DBL_Ride.lua).
-- 0.10.5 : « en selle » et « passager » du jeu du joueur, recopiés dans la copie du serveur (voir setFlags). Un
-- numéro de dragon ou rien ; un jeu qui mentirait n'y gagne qu'une descente douce au retour. h : l'aide du
-- dragonnier a été montrée (DBL_Client.lua, DBL_hinted).
function H.flags(player, args)
    local m, p = args.m, args.p
    if m ~= nil and type(m) ~= "number" then return end
    if p ~= nil and type(p) ~= "number" then return end
    local a = args.a == true or nil
    -- 0.10.17 : un endroit de la carte (nombres, ou rien)
    local dx, dy = args.dx, args.dy
    if dx ~= nil or dy ~= nil then
        if type(dx) ~= "number" or type(dy) ~= "number" or dx ~= dx or dy ~= dy or math.abs(dx) > 1e6 or math.abs(dy) > 1e6 then
            dx, dy = nil, nil
        end
    end
    -- 0.10.16 : un message plus ancien que le dernier reçu de la même session du jeu est ignoré (voir keepFlags,
    -- DBL_Ride.lua) ; un jeu d'avant (sans s ni q) est suivi comme avant
    local s, q = args.s, args.q
    if type(s) == "number" and type(q) == "number" then
        local P = pl(player)
        if P.flagsS == s and q <= (P.flagsQ or 0) then return end
        P.flagsS, P.flagsQ = s, q
    end
    setFlags(player, m, p, a, dx, dy)
    if args.h == true and DBL.mode() == "server" then player:getModData().DBL_hinted = true end
end

-- 0.10.16 : un joueur sur l'eau dont le jeu ne voit pas de rive (il n'a qu'environ 46 cases autour de lui ; le serveur
-- en a plus de 100 autour de chaque joueur) : la rive la plus proche à Sim.SHORE_FAR cases, cherchée autour de la copie
-- du serveur, renvoyée à ce joueur seul (« shore »). Rien trouvé, ou joueur pas sur l'eau : pas de réponse.
local SHORE_ASK_MIN_MS = 2000
function H.shore(player, args)
    if DBL.mode() ~= "server" then return end
    local P = pl(player)
    local now = DBL.ms()
    if now - (P.shoreMs or 0) < SHORE_ASK_MIN_MS then return end
    P.shoreMs = now
    local x, y = player:getX(), player:getY()
    if player:getZ() > 0.3 or not Sim.isWater(x, y) then return end
    local tx, ty = Sim.nearestDry(x, y, Sim.SHORE_FAR)
    if not tx then
        DBL.log(string.format("shore for %s at %.0f,%.0f: no dry ground within %d tiles", who(player), x, y, Sim.SHORE_FAR))
        return
    end
    DBL.toClients("shore", { x = tx, y = ty }, player)
    DBL.log(string.format("shore for %s at %.0f,%.0f: %.1f,%.1f (%.1f tiles)", who(player), x, y, tx, ty,
        DBL.dist2(x, y, tx, ty)))
end

function H.hello(player, args)
    local list = {}
    if DBL.mode() == "server" then
        local id, name = DBL.netId(player), DBL.userName(player)
        -- 0.10.35 : un joueur qui revient est un nouvel objet du jeu. Le même objet qu'à la montée : son « hello », renvoyé toutes
        -- les 3 s, a attendu que le serveur ait fini de ramer ; il est bien en selle (le dragon partait sans lui).
        for _, d in ipairs(DBL.dragons()) do
            local r = rt(d)
            if d.r ~= nil and r.riderIs ~= player and (d.r == id or (name and d.rn == name)) then
                Server.riderLost(d, "player rejoined")
            end
            if d.p ~= nil and r.passengerIs ~= player and (d.p == id or (name and d.pn == name)) then
                Server.releasePassenger(d, "player rejoined")
            end
        end
        for _, d in ipairs(DBL.dragons()) do
            if d.state ~= "away" then table.insert(list, Server.encode(d)) end
        end
        DBL.toClients("snap", { d = list, q = nextQ() }, player)
    end
    local d = Server.ensureDragon(player)
    if d then
        -- besoins figés pendant que son propriétaire n'était pas là (multijoueur, relecture 0.5, point 5)
        -- (0.6 : seulement après une vraie absence, plus de 2 minutes de jeu sans tic, comme Server.needsMinute : un
        -- « hello » répété par un jeu modifié figeait sinon la faim et le lien à chaque fois)
        if DBL.mode() == "server" and Needs.has(d) and d.needsAt ~= nil and DBL.hours() - d.needsAt > 2 / 60 then
            DBL.log(string.format("needs of dragon #%d frozen for %.1f game hour(s) (owner away)", d.id, DBL.hours() - d.needsAt))
            Needs.freezeFor(d, DBL.hours() - d.needsAt)
        end
        Skill.grantStart(player, DBL.account(player))
        Server.sendStats(d, true)
    end
    DBL.log(string.format("hello from %s (mod %s): dragon rider = %s, own dragon #%s ; snap of %d dragon(s) sent",
        who(player), tostring(args.v), tostring(DBL.isRider(player)), tostring(d and d.id), #list))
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
    local now = DBL.ms()
    if now - P.callMs < CALL_MIN_MS then return end
    P.callMs = now
    -- le sifflet s'entend chez les voisins (le dragonnier l'a déjà joué chez lui)
    DBL.toNear("ev", { i = 0, e = "call", x = player:getX(), y = player:getY(), z = player:getZ() },
        player:getX(), player:getY(), Net.NEAR, player)
    local d = Server.ensureDragon(player)          -- son dragon (le premier appel d'un compte le crée)
    -- 0.5 : blessé, il s'est enfui au nid ; lien < 20 : il peut ne pas venir (1 fois sur 2)
    if d and d.fled then
        reply(player, "call", false, "IGUI_DBL_FledAway")
        DBL.log("call by " .. who(player) .. ": dragon #" .. d.id .. " fled to its nest, does not come")
        return
    end
    local coming = d and d.state ~= "mounted" and d.state ~= "landed" and d.state ~= "called" and d.state ~= "landing"
    if coming and Needs.has(d) and Needs.bondOf(d) < Needs.BOND_FICKLE and ZombRand(2) == 0 then
        reply(player, "call", false, "IGUI_DBL_CallIgnored", true)
        DBL.log(string.format("call by %s: dragon #%d does not come (bond %.0f)", who(player), d.id, Needs.bondOf(d)))
        return
    end
    local ok, why = Sim.call(player, d)
    if ok then
        if d.replaced then
            -- 0.8 : le premier appel après la mort de son dragon d'avant
            d.replaced = nil
            reply(player, "call", true, "IGUI_DBL_NewDragon")
            DBL.log("call by " .. who(player) .. ": dragon #" .. d.id .. " answers in place of the dead one")
        else
            reply(player, "call", true, "IGUI_DBL_Calling")
        end
        rt(d).dirty = true
        -- XP : un appel réussi, au plus une fois par heure de jeu
        local nowH = DBL.hours()
        if d.callXpAt == nil or nowH - d.callXpAt >= Skill.XP_CALL_EVERY_H then
            d.callXpAt = nowH
            Skill.addXp(player, Skill.XP_CALL, "call")
        end
    else
        reply(player, "call", false, why or "IGUI_DBL_AlreadyHere", true)
    end
end

-- Monter sur un dragon posé (siège du dragonnier).
function H.mount(player, args)
    local d = dragonOf(args)
    -- 0.10.26 : redemandé pendant que le serveur ramait : il est déjà en selle, rien à refuser (« Le dragon doit être
    -- posé » s'affichait juste après une montée réussie)
    if d and d.state == "mounted" and isRiderOf(d, player) then
        DBL.log("mount by " .. who(player) .. " on dragon #" .. tostring(d.id) .. " asked again: already in the saddle")
        return
    end
    local ok, why = Sim.canMount(player, d, slack())
    if ok and d.r ~= nil then ok, why = false, "IGUI_DBL_SeatTaken" end
    if ok and Sim.seatedOn(player) then ok, why = false, "IGUI_DBL_SeatTaken" end
    if not ok then
        reply(player, "mount", false, why)
        DBL.log(string.format("mount by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    d.r, d.rn = DBL.netId(player), DBL.userName(player)
    rt(d).riderIs = player
    d.p, d.pn = nil, nil
    d.called = true
    d.motion, d.flap = "ground", 0
    Sim.setState(d, "mounted")
    rt(d).vx, rt(d).vy, rt(d).vz = 0, 0, 0
    rt(d).rideMs, rt(d).rideTick = DBL.ms(), Server.ticks   -- départ du délai sans message de vol (checkSeats)
    seatChanged(d)
    -- le grognement du dragon s'entend chez les voisins (le cavalier le joue chez lui en montant)
    DBL.toNear("ev", { i = d.id, e = "growl", x = d.x, y = d.y, z = d.ground or 0 }, d.x, d.y, Net.NEAR, player)
    DBL.log(string.format("mount by %s on dragon #%d accepted", who(player), d.id))
end

-- Le sol sous (x, y) jusqu'à l'étage z. Si le serveur n'a pas cette partie de la carte, il croit le joueur.
-- (0.6 : borné comme DBL.floorZ, 0 à DBL.MAX_ALT ; un sol forgé à 1e7 mettait sinon le dragon à z 1e7)
-- jump (0.10.18) : le vrai sol d'un saut en parachute (DBL.jumpGround : le toit d'une tour au-dessus de l'étage 7 aussi)
-- 0.10.20 : avec la carte, le toit d'une tour au-dessus de l'étage 7 aussi ; sans elle, le sol annoncé pour le vol
-- reste borné à l'étage 7 (forgé à l'étage 31, il ferait voler le dragon à 38 étages)
local function groundAt(x, y, z, claimed, jump)
    local cell = getCell()
    if cell and cell:getGridSquare(math.floor(x), math.floor(y), 0) == nil and claimed ~= nil then
        return math.max(0, math.min(jump and DBL.TOP_LEVEL or DBL.MAX_ALT, claimed))
    end
    if jump then return DBL.jumpGround(x, y, z) end
    return DBL.floorZ(x, y, z, true)          -- 0.10.20 : le toit d'une tour au-dessus de l'étage 7 aussi (comme le joueur)
end

-- 0.10.26 : le cavalier vient de quitter la selle de d (descente ou saut) ; la même demande, répétée pendant que le
-- serveur ramait, arrive après : sans réponse (« pose-toi d'abord » s'affichait après une descente réussie).
local LEFT_MS = 10000
local function noteLeft(d, player)
    local r = rt(d)
    r.leftBy, r.leftMs = DBL.userName(player), DBL.ms()
end
local function justLeft(d, player)
    if not d then return false end
    local r = rt(d)
    return r.leftBy ~= nil and r.leftBy == DBL.userName(player) and DBL.ms() - r.leftMs < LEFT_MS
end

-- Le dragon d, au sol et sans personne sur le dos, reprend son repos.
local function standDown(d)
    Sim.waitForRider(d, DBL.hours())
    d.r, d.rn, d.p, d.pn = nil, nil, nil, nil
    d.motion, d.flap = nil, nil
    Sim.setState(d, "landed")
    rt(d).vx, rt(d).vy, rt(d).vz = 0, 0, 0
    seatChanged(d)
end

-- Descendre du dragon (posé, pas au-dessus d'un toit). Le passager descend aussi.
function H.dismount(player, args)
    local d = dragonOf(args)
    if d and not isRiderOf(d, player) and justLeft(d, player) then return end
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
    if z > ground + DBL.saddleLevels(d) + 0.1 then
        reply(player, "dismount", false, "IGUI_DBL_LandFirst")
        DBL.log(string.format("dismount by %s refused: dragon #%d not landed (z=%.2f, ground %d)", who(player), d.id, z, ground))
        return
    end
    d.x, d.y = x, y
    d.ground = ground
    d.z = ground + DBL.saddleLevels(d)
    noteLeft(d, player)
    standDown(d)
    DBL.log(string.format("dismount by %s from dragon #%d accepted", who(player), d.id))
end

-- Vitesse horizontale permise au palier t (cases par seconde), course comprise si elle est débloquée, × celle de la
-- robe du dragon d (Gris de rivière + 15 %).
function Server.maxSpeed(t, d)
    local v = DBL.FLIGHT_SPEED * DBL.sandbox("FlightSpeed", 1.0) * Skill.speedMult(t) * Robes.stats(d).speed
        * Needs.speedMult(d)                         -- 0.5 : santé < 0,5 : × 0,8
    if Skill.canRun(t) then v = v * DBL.RUN_BOOST end
    if DBL.mode() ~= "sp" then v = math.min(v, DBL.MP_SPEED_MAX) end
    return v
end

-- 0.4 : ce que le serveur permet au dragon monté, avec le niveau qu'IL connaît du cavalier (multijoueur ; en
-- solo, le jeu du joueur applique les mêmes règles, DBL_Ride.lua). Renvoie la position gardée.
--   - vitesse : au plus celle du palier × 1,25 (+ 1,5 case) depuis le dernier état accepté ; au-delà, le dragon
--     du serveur n'avance que de ce qui est permis vers la position annoncée (un jeu modifié qui va trop vite laisse
--     sa copie en arrière : les autres joueurs la voient voler à la vitesse permise ; depuis la 0.10.21, un bond trop
--     grand est raboté, pas refusé : le siège ne se perd qu'après 8 s sans aucun message accepté, Server.checkSeats) ;
--   - altitude : au plus le palier au-dessus du sol (ou ce qu'il faut pour passer les toits, sous lui et
--     devant lui), + 0,3 étage ; au-dessus (le sol a baissé sous lui), il redescend d'au moins 0,9 étage/s ;
--   - endurance : pas de décollage sous 30 % (ni épuisé) ; épuisé, il ne remonte plus (sauf pour un toit) et
--     descend d'au moins 0,9 étage/s jusqu'au sol (le jeu du cavalier le fait descendre à 1,8 étage/s) ;
--   - le sol sous le dragon est celui que le serveur calcule (groundAt : celui du joueur seulement quand le
--     serveur n'a pas la carte à cet endroit, docs/multijoueur.md § 10) ; la vitesse annoncée (regard devant
--     pour les toits, prolongation chez les autres) est bornée à celle du palier.
-- Renvoie x, y, z, le sol et la vitesse (u, w) gardés.
function Server.limitRide(d, player, x, y, z, args, elapsed, st, from)
    local t = Skill.tier(player)
    local saddle = DBL.saddleLevels(d)
    local dt = math.max(0.1, elapsed)
    -- 0.10.23 : la hauteur se borne toujours depuis le dernier message accepté (d.z), sur le temps écoulé depuis lui.
    -- Avec le temps depuis la position notée au gel (from.el, ci-dessous), la descente permise vers le plafond (au moins
    -- 0,9 étage/s) devenait toute la hauteur : 1 s après une image lente de 1 s, un cavalier qui descendait de z 25,
    -- au-dessus du plafond de son palier ou épuisé, avait sa copie du serveur 13 étages plus bas que lui (relecture du
    -- 2026-12-22, banc hors jeu)
    local vdt = dt
    -- 0.10.21 : après un gel du serveur (Server.stalled), la vitesse se mesure depuis la position notée au gel, sur le
    -- temps écoulé depuis elle : les messages en attente arrivent dans le désordre, la copie du serveur n'est pas un
    -- point de départ sûr
    local ox, oy = d.x, d.y
    if from then ox, oy, dt = from.x, from.y, math.max(dt, from.el) end
    local jump = DBL.dist2(ox, oy, x, y)
    local allowed = Server.maxSpeed(t, d) * SPEED_MARGIN * dt + 1.5
    if jump > allowed then
        local k = allowed / jump
        x, y = ox + (x - ox) * k, oy + (y - oy) * k
        st.fast = st.fast + 1
        DBL.logEvery("ridefast" .. d.id, 5000, string.format("ride #%d: %.1f tiles in %.2f s, more than level %s allows (%.1f)",
            d.id, jump, dt, tostring(t), allowed))
    end
    local claimed = Net.num(args.g)
    if claimed then claimed = math.floor(claimed) end
    local ground = groundAt(x, y, z, claimed)
    local u, w = Net.num(args.u) or 0, Net.num(args.w) or 0
    local v, vmax = math.sqrt(u * u + w * w), Server.maxSpeed(t, d)
    if v > vmax then u, w = u * vmax / v, w * vmax / v end
    -- 0.10.21 : arrêté contre un mur, le cavalier monte sans vitesse (Ride.update) : le serveur regarde devant son cap
    -- (a, b). Sinon il ne voyait que la case sous lui et rabotait la montée : contre la façade d'une tour de 29 étages,
    -- sa copie restait 21,7 étages plus bas que le cavalier, puis sautait (banc multijoueur, scénario tt).
    local lu, lw = u, w
    if v <= 0.5 then
        local a, b = Net.num(args.a), Net.num(args.b)
        if a and b and a * a + b * b > 0.01 then
            local l = math.sqrt(a * a + b * b)
            lu, lw = a / l * 0.6, b / l * 0.6
        end
    end
    local feet = Sim.feetNeeded(x, y, lu, lw, ground)
    local roofAlt = feet and DBL.skyCap(feet + saddle) or -1
    local maxAlt = Skill.maxAlt(t)
    local ceil = DBL.skyCap(math.max(ground + maxAlt + saddle, roofAlt)) + ALT_MARGIN   -- 0.10.21 : étage 31 au plus
    local cap = math.max(ceil, d.z - SINK_MIN * vdt)
    if z > cap then
        DBL.logEvery("ridealt" .. d.id, 5000, string.format("ride #%d: z=%.2f above what level %s allows (%.2f)",
            d.id, z, tostring(t), cap))
        z = cap
        st.alt = st.alt + 1
    end
    Dragon.defaults(d)
    -- (relecture de la 0.10.23) la même marge que chez le cavalier (Ride.update : 0,02) : à 0,05, une copie entre les
    -- deux était « posée » pour le serveur, mais pas pour le cavalier, qui montait le long d'une façade en volant ; la
    -- copie, clouée, finissait 7 étages sous lui (banc hors jeu, endurance 20 %)
    local wasDown = d.z <= (d.ground or ground) + saddle + 0.02
    local held = wasDown and not Dragon.canTakeOff(d)
    if held then
        -- 0.10.23 : posé et retenu au sol, seule compte la colonne sous lui, pas devant son cap : un cap tourné vers une
        -- façade proche laissait la selle monter sur le toit (relecture du 2026-12-22 : selle annoncée à z 12 gardée, le
        -- dragon à 20 % d'endurance, une tour de 29 étages à 1,4 case ; 0,81 sans cap). Comme chez le cavalier
        -- (Ride.update), qui ne bouge pas au sol.
        local under = Sim.feetNeeded(x, y, 0, 0, ground)
        roofAlt = under and DBL.skyCap(under + saddle) or -1
    end
    if held and z > math.max(d.z, roofAlt) + 0.02 then
        z = math.max(d.z, roofAlt)
        st.tired = st.tired + 1
    elseif d.tired then
        local down = math.max(roofAlt, ground + saddle, d.z - SINK_MIN * vdt)
        if z > down + 0.02 then
            z = down
            st.tired = st.tired + 1
        end
    end
    return x, y, z, ground, u, w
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
    local q, x, y, z = Net.seq(args.q), Net.num(args.x), Net.num(args.y), Net.num(args.z)
    if not (q and x and y and z) then st.bad = st.bad + 1; return end
    if q <= r.rideQ then st.stale = st.stale + 1; return end         -- arrivé après un plus récent
    local now = DBL.ms()
    Server.frameCheck(now)          -- 0.10.21 : image lente vue avant OnTick (les messages passent parfois avant lui)
    -- 0.10.23 : un jeu modifié qui inonde le serveur (100 messages/s) gardait la fenêtre de rattrapage ouverte : chaque
    -- message jeté par le seau de jetons repoussait sa fermeture (RATE_QUIET_MS), jusqu'à 8 s, et des bonds de 196 cases
    -- d'un message à l'autre étaient pris (relecture du 2026-12-22, banc hors jeu). Un jeu envoie 10 messages par seconde
    -- en vol (Ride.sendRide), ceux qui attendaient pendant le gel compris : depuis la position notée, plus de STALL_RATE
    -- par seconde (+ STALL_SLACK), c'est autre chose qu'une file d'attente, la fenêtre se ferme. Une vraie file n'est
    -- jamais coupée, si longue soit-elle (sur un serveur dédié, elle est lue en plusieurs images : 3,1 s pour un seul
    -- cavalier après un gel de 9,5 s, banc multijoueur, scénario sg ; plus avec plusieurs joueurs).
    if (r.stallUntil or 0) > now then
        r.stallN = (r.stallN or 0) + 1
        local sinceS = (now - (r.stallMs or now)) / 1000
        if r.stallN > sinceS * STALL_RATE + STALL_SLACK then
            r.stallUntil = 0
            DBL.logEvery("rideflood" .. d.id, 5000, string.format("ride #%d: %d messages in %.1f s since the stall point, "
                .. "more than a game sends: catch-up window closed", d.id, r.stallN, sinceS))
        end
    end
    local P = pl(player)
    -- seau de jetons : un jeton toutes les 80 ms, 2 au plus ; un message en coûte un
    P.rideBudget = math.min(RIDE_BURST, P.rideBudget + (now - P.rideMs) / RIDE_MIN_MS)
    P.rideMs = now
    if P.rideBudget < 1 then st.rate, r.rateMs = st.rate + 1, now; return end
    local jump = DBL.dist2(d.x, d.y, x, y)
    local el = (now - r.rideMs) / 1000
    local allowed = math.max(RIDE_JUMP, RIDE_SPEED_MAX * el + 2)
    -- 0.10.21 : après une image lente du serveur, une position est permise aussi si elle est à portée de la position
    -- notée à cette image (Server.stalled), sur le temps écoulé depuis elle : le cavalier volait pendant ce temps ; sans
    -- elle, sa vraie position était refusée à la reprise (« jump of 131.0 tiles »)
    local from = (r.stallUntil or 0) > now and { x = r.stallX, y = r.stallY, el = (now - r.stallMs) / 1000 } or nil
    local reach = from and DBL.dist2(from.x, from.y, x, y)
    if jump > allowed and not (from and reach <= RIDE_SPEED_MAX * from.el + 2) then
        -- 0.10.21 : un bond trop grand n'est plus refusé : la copie du serveur avance de ce qui est permis vers ce point
        -- (puis Server.limitRide la borne encore à la vitesse du palier). Refusé, il ne changeait rien : la copie restait
        -- en place, le message suivant était encore un bond, l'écart ne se refermait pas (le saut permis grandit de
        -- 15 cases/s, le cavalier vole presque aussi vite) et le siège se perdait 8 s plus tard, faute de message
        -- accepté (serveur dédié chargé du 2026-12-22 : images lentes de 0,5 à 1,3 s, puis 51 et 46 bonds refusés de
        -- suite, les deux cavaliers posés au sol ; aussi après une coupure du réseau du cavalier de 1,5 s)
        st.jump = st.jump + 1
        DBL.logEvery("ridejump" .. d.id, 5000, string.format("ride #%d: jump of %.1f tiles (allowed %.1f)%s: kept %.1f "
            .. "tiles toward it", d.id, jump, allowed, from and string.format("; %.1f from the stall point (allowed %.1f)",
            reach, RIDE_SPEED_MAX * from.el + 2) or "", allowed))
        local k = allowed / jump
        x, y = d.x + (x - d.x) * k, d.y + (y - d.y) * k
        from = nil
    end
    -- 0.10.21 : borne de l'étage 31 (DBL.TOP_LEVEL), plus de l'étage 15 + 3. Depuis la 0.10.20, au-dessus d'un toit à
    -- l'étage 11 ou plus, le plafond (toit + 7 + selle) passait z 18 : le serveur ignorait chaque message (essai du
    -- 2026-12-22 sur un serveur dédié, tour de 29 étages : sa copie figée à z 17,81 dans la tour 7 s, puis 58 cases d'un
    -- coup ; « 12 bad »)
    if z < -0.5 or z > DBL.TOP_LEVEL + 3 then st.bad = st.bad + 1; return end
    P.rideBudget = P.rideBudget - 1
    local ground, u, w
    x, y, z, ground, u, w = Server.limitRide(d, player, x, y, z, args, el, st, from)
    -- la position notée ne sert plus au premier message accepté après la file d'attente (1 s après la dernière image
    -- lente, et 500 ms sans message jeté par le seau de jetons : sur un serveur dédié, la file est lue en plusieurs
    -- images) : un bond forgé ne doit pas en profiter ensuite
    if from and now - Server.resumeMs > STALL_SETTLE_MS and now - (r.rateMs or 0) > RATE_QUIET_MS then
        r.stallUntil = 0
    end
    r.rideQ, r.rideMs, r.rideTick = q, now, Server.ticks
    st.who = d.rn or d.r
    d.x, d.y, d.z = x, y, z
    local a, b = Net.num(args.a), Net.num(args.b)
    if a and b and a * a + b * b > 0.01 then
        local l = math.sqrt(a * a + b * b)
        d.hx, d.hy = a / l, b / l
    end
    r.vx, r.vy, r.vz = u, w, 0                -- (bornée à la vitesse du palier, Server.limitRide)
    d.motion = (type(args.m) == "string" and MOTIONS[args.m]) and args.m or "fly"
    d.flap = math.max(0, math.min(3, Net.num(args.f) or 1))
    d.ground = ground                         -- le sol calculé par le serveur, pas celui annoncé (g)
    d.t = 0
    r.rq = r.rq + 1
    st.ok = st.ok + 1
    local out = { i = d.id, q = r.rq, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, u = r.vx, w = r.vy,
                  m = d.motion, f = d.flap, g = d.ground or 0, ro = d.robe or "R" }
    st.sent = st.sent + DBL.toNear("rs", out, d.x, d.y, Net.NEAR, player)
end

-- Monter derrière le dragonnier (siège du passager) : n'importe quel joueur, sans le trait.
function H.board(player, args)
    local d = dragonOf(args)
    -- 0.10.26 : redemandé pendant que le serveur ramait (comme H.mount) : déjà assis, « siège pris » était faux
    if d and d.state == "mounted" and isPassengerOf(d, player) then return end
    local ok, why = Sim.canBoard(player, d, slack())
    if ok and Sim.seatedOn(player) then ok, why = false, "IGUI_DBL_SeatTaken" end
    if not ok then
        reply(player, "board", false, why)
        DBL.log(string.format("board by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    d.p, d.pn = DBL.netId(player), DBL.userName(player)
    rt(d).passengerIs = player
    seatChanged(d, true)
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
    if isRiderOf(d, player) and args.why == Net.SEAT_REFUSED and d.p == nil
        and d.z <= (d.ground or 0) + DBL.saddleLevels(d) + 0.1 then
        -- 0.10.26 : le serveur a ramé, le joueur s'est éloigné avant d'être en selle : le dragon l'attend où il est
        -- (jusqu'à la 0.10.25 il s'envolait vers son nid)
        standDown(d)
        DBL.log(string.format("rider %s never sat on dragon #%d: it waits where it stands", who(player), d.id))
    elseif isRiderOf(d, player) then
        Server.riderLost(d, "abort: " .. tostring(args.why))
    elseif isPassengerOf(d, player) then
        Server.releasePassenger(d, "abort: " .. tostring(args.why))
    end
end

-- Souffle du dragon monté : relayé aux joueurs proches (flammes, lumières, sons), zombies enflammés, vrais feux.
-- 0.4 : le serveur décide — palier 2 de la compétence, délai du palier (6, 4 ou 3 s), une charge (3 au plus,
-- +1 toutes les 20 minutes de jeu), 5 % d'endurance ; il choisit LUI-MÊME les zombies touchés (les plus proches
-- du cône, 6 au plus, jamais à l'abri) et envoie leurs numéros : chaque joueur enflamme ceux qu'il contrôle
-- (recherche 07 § 2). En solo, il les enflamme sur place. Vrais incendies : palier 5 et option « Le souffle brûle ».
local KINDS = { roof = true, building = true, tree = true, wall = true, flammable = true }
function H.breath(player, args)
    local d = dragonOf(args)
    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then
        DBL.log("breath from " .. who(player) .. " ignored: not the rider of dragon #" .. tostring(args.i))
        return
    end
    local r = rt(d)
    local now = DBL.ms()
    local t = Skill.tier(player)
    Dragon.defaults(d)
    if not Skill.canBreathe(t) then
        reply(player, "breath", false, "IGUI_DBL_BreathLocked")
        Server.sendStats(d, true)
        DBL.log(string.format("breath #%d refused: level %s has no fire breath yet", d.id, tostring(t)))
        return
    end
    local cooldownMs = Skill.breathCooldown(t) * 1000 - BREATH_MARGIN_MS
    if now - r.breathMs < cooldownMs then
        Server.sendStats(d, true)
        DBL.log(string.format("breath #%d ignored: %.1f s after the previous one (level %s: %.1f s)", d.id,
            (now - r.breathMs) / 1000, tostring(t), Skill.breathCooldown(t)))
        return
    end
    local hungerOk, hungerWhy = Needs.canBreathe(d)
    if not hungerOk then
        reply(player, "breath", false, hungerWhy)
        Server.sendStats(d, true)
        DBL.log(string.format("breath #%d refused: starving (hunger %.2f)", d.id, d.hunger or 0))
        return
    end
    local nowH = DBL.hours()
    Dragon.recharge(d, nowH)
    if (d.charges or 0) < 1 then
        reply(player, "breath", false, "IGUI_DBL_NoCharge")
        Server.sendStats(d, true)
        DBL.log(string.format("breath #%d refused: no charge left", d.id))
        return
    end
    local x, y, z = Net.num(args.x), Net.num(args.y), Net.num(args.z)
    local reach = Net.num(args.r)
    -- 0.10.26 : z hors des étages du jeu (jeu modifié) : pas relayé (feux et sons à l'étage 10 000 000 chez les voisins)
    if not (x and y and z and reach) or z < -32 or z >= 32 then
        Server.sendStats(d, true)            -- le joueur a retiré une charge à l'avance : on lui redit le vrai nombre
        return
    end
    -- portée : celle que donne la hauteur du dragon (8 + 0,8 par étage au-dessus du sol), + 1 de marge
    local own = Dragon.breathReach(d, d.z - (d.ground or 0))
    reach = math.max(1, math.min(BREATH_REACH_MAX * Robes.stats(d).reach, reach, own + 1))
    if DBL.dist2(d.x, d.y, x, y) > reach + 2 + slack() then
        DBL.log(string.format("breath #%d ignored: aim point %.1f tiles away (reach %.1f)", d.id, DBL.dist2(d.x, d.y, x, y), reach))
        Server.sendStats(d, true)
        return
    end
    r.breathMs = now
    Dragon.useCharge(d, nowH)
    local before = d.stamina
    d.stamina = math.max(0, d.stamina - Dragon.BREATH_COST)
    local hx, hy = Net.num(args.a), Net.num(args.b)
    if not (hx and hy) or hx * hx + hy * hy < 0.25 then hx, hy = d.hx, d.hy end
    local l = math.sqrt(hx * hx + hy * hy)
    hx, hy = hx / l, hy / l
    -- le jet part devant le dragon : à plus de 60° de son cap (connu du serveur), on prend son cap
    if hx * d.hx + hy * d.hy < 0.5 then
        DBL.log(string.format("breath #%d: direction %.2f,%.2f too far from the dragon's heading %.2f,%.2f: heading used",
            d.id, hx, hy, d.hx, d.hy))
        hx, hy = d.hx, d.hy
    end
    -- origine du jet : celle du cavalier si elle est vraisemblable (le dragon du serveur a jusqu'à 100 ms de retard)
    local ox, oy = Net.num(args.ox), Net.num(args.oy)
    if not (ox and oy) or DBL.dist2(ox, oy, d.x, d.y) > 3 + slack() then
        local shift = Robes.mouthShift(d)                -- (gueule de la forme, 0.4.3 ; 0 pour la forme actuelle)
        ox, oy = d.x + d.hx * shift, d.y + d.hy * shift
    end
    -- zombies touchés : choisis ici, enflammés par le jeu qui les contrôle
    local zs = Dragon.breathZombies(ox, oy, d.z, reach, hx, hy, Dragon.breathMaxZombies(d))
    local ids = {}
    if DBL.mode() == "server" then
        for _, zz in ipairs(zs) do
            table.insert(ids, zz:getOnlineID())
            Dragon.hush(zz)
        end
    else
        for _, zz in ipairs(zs) do Dragon.ignite(zz) end
    end
    local fx = { i = d.id, x = x, y = y, z = math.floor(z), a = hx, b = hy, r = reach, zs = ids }
    local relayed = DBL.toNear("breathFx", fx, d.x, d.y, Net.NEAR, player)
    DBL.toClients("bres", { i = d.id, zs = ids, ch = d.charges, n = #zs }, player)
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
    local burns = {}                         -- (0.9.0) pour le signal « après un souffle » (DBL_API.lua)
    if Skill.realFires(t) and DBL.sandbox("BreathBurns", true) and type(args.t) == "table" then
        local nowS = now / 1000
        for k = 1, BURN_MAX do
            local tg = args.t[k]
            if type(tg) ~= "table" then break end
            local tx, ty, tz = Net.num(tg.x), Net.num(tg.y), Net.num(tg.z)
            if tx and ty and tz then
                tx, ty, tz = math.floor(tx), math.floor(ty), math.floor(tz)
                local far = DBL.dist2(d.x, d.y, tx + 0.5, ty + 0.5)
                -- dans le cône devant le dragon (28° chez le cavalier ; ici 40° et 2 cases de marge pour le réseau)
                local fa = (tx + 0.5 - ox) * hx + (ty + 0.5 - oy) * hy
                local fl = math.abs((ty + 0.5 - oy) * hx - (tx + 0.5 - ox) * hy)
                -- (0.9.0) une case protégée par un autre mod (sa forge, par exemple : API.addBurnFilter) ne prend pas feu
                if far <= reach * 1.15 + 3 and tz >= 0 and tz <= math.floor(d.z) + 1 and fa >= 0 and fl <= fa * 0.84 + 2
                    and not API.isProtected(tx, ty, tz) then
                    -- délai : distance le long du jet (donnée par le cavalier, sinon calculée ici)
                    local along = Net.num(tg.d)
                    if along == nil then along = (tx + 0.5 - d.x) * hx + (ty + 0.5 - d.y) * hy end
                    along = math.max(0, math.min(reach + 3, along))
                    local kind = (type(tg.k) == "string" and KINDS[tg.k]) and tg.k or "flammable"
                    table.insert(Server.burnQueue, { at = nowS + BURN_DELAY + along * 0.02, x = tx, y = ty, z = tz, kind = kind })
                    table.insert(burns, { x = tx, y = ty, z = tz })
                    queued = queued + 1
                end
            end
        end
    end
    -- XP : +1 par zombie enflammé, 4 au plus par souffle
    if #zs > 0 then
        Skill.addXp(player, math.min(#zs, Skill.XP_ZOMBIE_MAX) * Skill.XP_ZOMBIE, "breath")
    end
    -- besoins (0.5) : un souffle donne un peu faim ; des zombies brûlés ensemble : +1 de lien
    Needs.addHunger(d, Needs.HUNGER_BREATH)
    if #zs > 0 then Needs.addBond(d, d.owner, Needs.BOND_BREATH) end
    -- (0.10.26) posé, « pose-toi bientôt » et « il descend se poser » n'ont pas de sens : les icônes le disent
    Server.staminaEvents(d, before, not Sim.isGrounded(d, 0.05) and player or nil)
    Server.sendStats(d, true)
    -- (0.9.0) le signal public « après un souffle », pour les autres mods (DBL_API.lua)
    -- 0.10.19 : la robe qui s'applique (Robes.of : « R » quand l'option des robes est décochée), pas celle tirée
    API.emitBreath({ kind = "breath", dragon = d.id, owner = d.owner, robe = Robes.of(d), player = player,
                     x = x, y = y, z = math.floor(z), ox = ox, oy = oy, hx = hx, hy = hy, reach = reach,
                     zombies = #zs, burns = burns })
    DBL.log(string.format("breath #%d from %s: %d zombie(s), relayed to %d player(s), %d real fire(s) queued, "
        .. "%d server zombie(s) guarded, %d charge(s) left, stamina %.0f/100",
        d.id, who(player), #zs, relayed, queued, guarded, d.charges, d.stamina * 100))
end

-- Renommer son dragon (posé, à côté de lui) : 30 caractères au plus, vérifié ici.
function H.name(player, args)
    local d = dragonOf(args)
    if not d or not Sim.isOwner(player, d) then
        reply(player, "name", false, "IGUI_DBL_NotYourDragon")
        DBL.log("rename by " .. who(player) .. " refused: not the owner of dragon #" .. tostring(args.i))
        return
    end
    local landed = d.state == "landed" or (d.state == "mounted" and isRiderOf(d, player) and Sim.isGrounded(d, 0.1))
    if not landed then
        reply(player, "name", false, "IGUI_DBL_NotLanded")
        return
    end
    if d.state == "landed" and DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Dragon.RENAME_DIST + slack() then
        reply(player, "name", false, "IGUI_DBL_TooFar")
        return
    end
    local name, why = Dragon.cleanName(args.n)
    if not name then
        reply(player, "name", false, why)
        DBL.log("rename by " .. who(player) .. " refused: bad name")
        return
    end
    d.name = name
    Server.sendStats(d, true)
    reply(player, "name", true, "IGUI_DBL_Renamed")
    DBL.log(string.format("dragon #%d renamed by %s", d.id, who(player)))
end

-- ---------------------------------------------------------------- s'occuper de son dragon (0.5)
-- Ton dragon posé, à côté de toi, à pied : ok, ou false et la clé du refus. others : un autre joueur peut-il
-- (nourrir avec l'option « Nourrir le dragon d'un autre »).
local function careCheck(player, d, others)
    if not d or not Needs.has(d) then return false, "IGUI_DBL_NotYourDragon" end
    if not Sim.isOwner(player, d) and not others then return false, "IGUI_DBL_NotYourDragon" end
    if d.state ~= "landed" then return false, "IGUI_DBL_NotLanded" end
    if Sim.seatedOn(player) or player:getVehicle() then return false, "IGUI_DBL_OnFoot" end
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Needs.CARE_DIST + slack() then return false, "IGUI_DBL_TooFar" end
    if math.abs(math.floor(player:getZ()) - (d.ground or 0)) > 0 then return false, "IGUI_DBL_TooFar" end
    return true, nil
end

-- Caresser son dragon (action de 3 s chez le joueur) : lien +2, humeur -10, XP +2 ; une fois par heure de jeu.
function H.pet(player, args)
    local d = dragonOf(args)
    local ok, why = careCheck(player, d, false)
    local nowH = DBL.hours()
    if ok and not Needs.petReady(d, nowH) then ok, why = false, "IGUI_DBL_PetTooSoon" end
    if not ok then
        reply(player, "pet", false, why)
        DBL.log(string.format("pet by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    d.petAt = nowH
    Needs.addBond(d, d.owner, Needs.BOND_PET)
    Needs.addStress(d, -Needs.STRESS_PET)
    Skill.addXp(player, Skill.XP_PET, "pet")
    -- (0.9.0) un dragon bien soigné mue : parfois, une écaille de mue de sa robe (DBL_Crafts.lua, Crafts.moltDue)
    local molted = Crafts.moltDue(d, Needs.bondOf(d), nowH, ZombRand(100))
    if molted then
        d.moltAt = nowH
        -- 0.10.19 : l'écaille de la robe montrée (option des robes décochée : Rouille, pas la robe tirée au sort)
        local it = API.giveItem(player, API.scaleType(Robes.of(d)), 1)[1]
        DBL.log(string.format("dragon #%d molted: %s given to %s", d.id, it and it:getFullType() or "nothing", who(player)))
    end
    Server.sendStats(d, true)
    reply(player, "pet", true, molted and "IGUI_DBL_PettedMolt" or "IGUI_DBL_Petted")
    DBL.log(string.format("dragon #%d petted by %s: bond %.0f, stress %.0f", d.id, who(player), Needs.bondOf(d), d.stress or 0))
end

-- La viande demandée, dans l'inventaire de ce joueur (sacs compris), par son numéro.
local function itemOf(player, id)
    if not id then return nil end
    local inv = player:getInventory()
    local ok, it = pcall(function() return inv:getItemWithIDRecursiv(id) end)
    if ok and it then return it end
    ok, it = pcall(function() return inv:getItemWithID(id) end)
    if ok and it then return it end
    return nil
end

-- Retire l'objet de l'inventaire du joueur (le serveur décide, comme les commandes du jeu : ClientCommands.lua,
-- Remove puis sendRemoveItemFromContainer pour que le jeu du joueur le retire aussi).
local function removeItem(player, item)
    local c = item:getContainer() or player:getInventory()
    local held = player:isHandItem(item)
    pcall(function() player:removeFromHands(item) end)
    c:Remove(item)
    if DBL.mode() == "server" then
        if held then sendEquip(player) end      -- 0.10.26 : les autres joueurs le voyaient encore dans sa main
        local ok, err = pcall(sendRemoveItemFromContainer, c, item)
        if not ok then DBL.log("sendRemoveItemFromContainer error: " .. tostring(err)) end
    end
end

-- Nourrir son dragon (action chez le joueur) d'une viande de son inventaire, crue ou cuite, pas pourrie : le serveur
-- vérifie et retire l'objet ; faim - valeur de la viande, lien +3 (de celui qui nourrit), humeur -5, XP +2.
function H.feed(player, args)
    local d = dragonOf(args)
    local ok, why = careCheck(player, d, Needs.feedOthers())
    local P = pl(player)
    local nowMs = DBL.ms()
    if ok and tooSoon(P, "feedMs", Needs.FEED_EVERY_MS, nowMs) then ok, why = false, "IGUI_DBL_FeedTooSoon" end
    local item = ok and itemOf(player, Net.itemId(args.it)) or nil
    if ok and not item then ok, why = false, "IGUI_DBL_NoSuchMeat" end
    if ok then ok, why = Needs.isMeat(item) end
    if ok and (d.hunger or 0) < Needs.HUNGER_MIN_FEED then ok, why = false, "IGUI_DBL_NotHungry" end
    if not ok then
        reply(player, "feed", false, why)
        DBL.log(string.format("feed by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    noteCare(P, "feedMs", Needs.FEED_EVERY_MS, nowMs)
    local value = Needs.feedValue(item)
    local name = item:getFullType()
    removeItem(player, item)
    local before = d.hunger or 0
    d.hunger = math.max(0, before - value)
    -- lien, humeur et XP au prorata de la faim retirée : 0,1 de faim = le gain plein (relecture 0.5, point 3)
    local k = math.min(1, (before - d.hunger) / Needs.FEED_FULL)
    Needs.addBond(d, DBL.account(player), Needs.BOND_FEED * k)
    Needs.addStress(d, -Needs.STRESS_FEED * k)
    -- XP : seulement pour son propre dragon (0.6 : le dragonnier qui nourrissait le dragon d'un autre la recevait aussi,
    -- alors que l'option dit « sans XP de Dressage », README)
    if DBL.isRider(player) and Sim.isOwner(player, d) and k > 0 then Skill.addXp(player, Skill.XP_FEED * k, "feed") end
    Server.sendStats(d, true)
    reply(player, "feed", true, "IGUI_DBL_Fed")
    DBL.log(string.format("dragon #%d fed by %s with %s: hunger -%.3f -> %.2f, rewards x%.2f, bond %.1f", d.id, who(player),
        tostring(name), before - d.hunger, d.hunger, k, Needs.bondOf(d, DBL.account(player))))
end

-- ---------------------------------------------------------------- le souffle qui cuit (0.9.0, DBL_Crafts.lua)
-- Donne n objets à ce joueur : le serveur les crée et prévient son jeu (sendAddItemToContainer, comme la Lettre de
-- Mémé, DBL_LoreServer.lua). Aussi pour les autres mods (API.giveItem). Renvoie la liste des objets.
function API.giveItem(player, fullType, n)
    local out = {}
    if not player or type(fullType) ~= "string" then return out end
    local inv = player:getInventory()
    if not inv then return out end
    n = tonumber(n) or 1
    if n ~= n then n = 1 end          -- 0.10.26 : 0/0 donnait 50 objets
    local count = math.max(0, math.min(50, math.floor(n)))
    for _ = 1, count do
        local ok, it = pcall(function() return inv:AddItem(fullType) end)
        if not ok or not it then
            DBL.log("giveItem: could not create " .. tostring(fullType))
            break
        end
        if DBL.mode() == "server" then
            local okS, err = pcall(sendAddItemToContainer, inv, it)
            if not okS then DBL.log("sendAddItemToContainer error: " .. tostring(err)) end
        end
        table.insert(out, it)
    end
    return out
end

-- Le dragon de ce joueur, en copie (un autre mod ne peut rien y changer). nil s'il n'en a pas.
function API.dragonOf(player)
    local d = player and Dragon.ofAccount(DBL.account(player)) or nil
    if not d then return nil end
    return { id = d.id, name = d.name, nameId = d.nameId, robe = Robes.of(d), state = d.state,   -- 0.10.19 : Robes.of
             x = d.x, y = d.y, z = d.z, ground = d.ground or 0, bond = Needs.bondOf(d), hunger = d.hunger or 0,
             health = d.health or 1, stress = d.stress or 0, charges = d.charges or 0, chargesMax = Dragon.chargesMax(d),
             stamina = d.stamina or 1, fled = d.fled == true }
end

-- Un souffle « outil » du dragon posé à côté de son propriétaire (cokerie, ou un autre mod par l'API) : palier 2 de la
-- compétence, faim, une charge. Vérifie tout, puis consomme (charge, 5 % d'endurance, faim d'un souffle), relaie un jet
-- court et bas devant la gueule, sans feu au sol, à tous les joueurs proches (le propriétaire compris), et envoie le
-- signal « après un souffle ». Renvoie ok, clé du refus.
local function toolBreath(player, d, why)
    local ok, err = careCheck(player, d, false)
    if not ok then return false, err end
    Dragon.defaults(d)
    if not Skill.canBreathe(Skill.tier(player)) then return false, "IGUI_DBL_BreathLocked" end
    local hungerOk, hungerWhy = Needs.canBreathe(d)
    if not hungerOk then return false, hungerWhy end
    local nowH = DBL.hours()
    Dragon.recharge(d, nowH)
    if (d.charges or 0) < 1 then return false, "IGUI_DBL_NoCharge" end
    Dragon.useCharge(d, nowH)
    local before = d.stamina
    d.stamina = math.max(0, d.stamina - Dragon.BREATH_COST)
    Needs.addHunger(d, Needs.HUNGER_BREATH)
    Server.staminaEvents(d, before, nil)          -- (0.10.26) personne à prévenir : il est déjà posé (« il descend se poser »)
    local hx, hy = d.hx or 1, d.hy or 0
    local l = math.sqrt(hx * hx + hy * hy)
    if l < 1e-6 then hx, hy, l = 1, 0, 1 end
    hx, hy = hx / l, hy / l
    local gz = d.ground or 0
    local tx, ty = d.x + hx * 2, d.y + hy * 2
    DBL.toNear("breathFx", { i = d.id, x = tx, y = ty, z = gz, a = hx, b = hy, r = 2, zs = {}, ck = true },
        d.x, d.y, Net.NEAR, nil)
    Server.sendStats(d, true)
    API.emitBreath({ kind = why, dragon = d.id, owner = d.owner, robe = Robes.of(d), player = player,   -- 0.10.19
                     x = tx, y = ty, z = gz, ox = d.x, oy = d.y, hx = hx, hy = hy, reach = 2, zombies = 0, burns = {} })
    return true, nil
end

function API.useBreath(player, why)
    local d = player and Dragon.ofAccount(DBL.account(player)) or nil
    local ok, key = toolBreath(player, d, type(why) == "string" and why or "mod")
    DBL.log(string.format("API.useBreath(%s) by %s: %s", tostring(why), who(player), ok and "ok" or tostring(key)))
    return ok, key
end

-- Souffle de cokerie : 8 charbons de bois de l'inventaire (sacs compris) → 4 cokes. Le serveur choisit lui-même les
-- charbons (le joueur n'envoie que le numéro du dragon).
function H.coke(player, args)
    local d = dragonOf(args)
    local P = pl(player)
    local nowMs = DBL.ms()
    if tooSoon(P, "cokeMs", Crafts.COKE_EVERY_MS, nowMs) then return end
    local ok, why = true, nil
    if not Crafts.cokeOn() then ok, why = false, "IGUI_DBL_CokeOff" end
    if ok then ok, why = careCheck(player, d, false) end
    local coal = ok and Crafts.charcoalOf(player) or {}
    if ok and #coal < Crafts.COKE_IN then ok, why = false, "IGUI_DBL_NoCharcoal" end
    if ok then ok, why = toolBreath(player, d, "coke") end
    if not ok then
        reply(player, "coke", false, why)
        if d then Server.sendStats(d, true) end
        DBL.log(string.format("coke by %s on dragon #%s refused (%s, %d charcoal)", who(player), tostring(args.i),
            tostring(why), #coal))
        return
    end
    noteCare(P, "cokeMs", Crafts.COKE_EVERY_MS, nowMs)
    for k = 1, Crafts.COKE_IN do removeItem(player, coal[k]) end
    local given = API.giveItem(player, Crafts.COKE_TYPE, Crafts.COKE_OUT)
    Skill.addXp(player, Crafts.COKE_XP, "coke")
    reply(player, "coke", true, "IGUI_DBL_CokeDone")
    DBL.log(string.format("coke: dragon #%d of %s turned %d charcoal into %d coke, %d charge(s) left", d.id, who(player),
        Crafts.COKE_IN, #given, d.charges or 0))
end

-- Un usage d'un objet à usages (onguent au saindoux, 3 usages) : le jeu le retire tout seul au dernier
-- (ReplaceOnDeplete : la jarre vide). Sur le serveur, UseAndSync prévient le jeu du joueur (le jeu fait de même,
-- server/BuildingObjects/ISBuildUtil.lua).
local function useOnce(player, item)
    if DBL.mode() == "server" and item.UseAndSync then
        local ok, err = pcall(function() item:UseAndSync() end)
        if ok then return end
        DBL.log("UseAndSync error: " .. tostring(err))
    end
    local ok, err = pcall(function() item:Use() end)
    if not ok then
        DBL.log("Use error: " .. tostring(err) .. " (item removed)")
        removeItem(player, item)
    end
end

-- Soigner son dragon (action de 3 s chez le joueur) avec un onguent du Creux de son inventaire : cataplasme
-- (+0,25 de santé), onguent au saindoux (+0,15, un usage), fumée de camomille (humeur -20, nervosité deux fois plus
-- courte). Lien +1, XP +1 (son propre dragon). Option « Nourrir le dragon d'un autre » : aussi le dragon d'un autre.
function H.heal(player, args)
    local d = dragonOf(args)
    local ok, why = careCheck(player, d, Needs.feedOthers())
    local P = pl(player)
    local nowMs = DBL.ms()
    if ok and tooSoon(P, "healMs", Crafts.HEAL_EVERY_MS, nowMs) then return end
    local item = ok and itemOf(player, Net.itemId(args.it)) or nil
    if ok and not item then ok, why = false, "IGUI_DBL_NotASalve" end
    local nowH = DBL.hours()
    if ok then ok, why = Crafts.salveReady(d, item, nowH) end
    if not ok then
        reply(player, "heal", false, why)
        DBL.log(string.format("heal by %s on dragon #%s refused (%s)", who(player), tostring(args.i), tostring(why)))
        return
    end
    noteCare(P, "healMs", Crafts.HEAL_EVERY_MS, nowMs)
    local s = Crafts.salveOf(item)
    local name = Crafts.fullType(item)
    if s.uses then useOnce(player, item) else removeItem(player, item) end
    local healed, calmed = 0, 0
    if s.heal then
        d.healAt = nowH
        healed = Needs.heal(d, s.heal)
        Needs.addStress(d, -Crafts.SALVE_STRESS)
    end
    if s.calm then
        d.calmAt = nowH
        calmed = -Needs.addStress(d, -s.calm)
        if d.nervousUntil ~= nil and d.nervousUntil > nowH then
            d.nervousUntil = nowH + (d.nervousUntil - nowH) / 2
        end
    end
    Needs.addBond(d, DBL.account(player), Crafts.SALVE_BOND)
    if DBL.isRider(player) and Sim.isOwner(player, d) then Skill.addXp(player, Crafts.SALVE_XP, "salve") end
    Server.sendStats(d, true)
    reply(player, "heal", true, s.heal and "IGUI_DBL_Healed" or "IGUI_DBL_Calmed")
    DBL.log(string.format("dragon #%d cared for by %s with %s: health +%.2f -> %.2f, stress -%.0f -> %.0f", d.id, who(player),
        tostring(name), healed, d.health or 1, calmed, d.stress or 0))
end

-- Siffler dans un sifflet du Creux. Le Dragonnier appelle son dragon (le même appel que la touche, H.call). Un survivant
-- qui n'a jamais été présenté attire un dragon sauvage, qui pique sur lui (option « Le sifflet attire les sauvages » :
-- en solo seulement par défaut ; une fois par jour de jeu au plus ; dehors ; jamais si la chance d'attaque est 0).
function H.whistle(player, args)
    local item = itemOf(player, Net.itemId(args.it))
    if not item or Crafts.fullType(item) ~= Crafts.WHISTLE then
        reply(player, "whistle", false, "IGUI_DBL_NoWhistle")
        DBL.log("whistle by " .. who(player) .. " refused: no Hollow whistle")
        return
    end
    if DBL.isRider(player) then
        H.call(player, args)
        return
    end
    local P = pl(player)
    local now = DBL.ms()
    if now - P.whistleMs < CALL_MIN_MS then return end
    P.whistleMs = now
    local x, y, z = player:getX(), player:getY(), player:getZ()
    DBL.toNear("ev", { i = 0, e = "call", x = x, y = y, z = z }, x, y, Net.NEAR, player)
    local why = nil
    if not Crafts.lureOn() then why = "option off"
    elseif not DBL.isExposed(player) then why = "not outside"
    elseif DBL.sandbox("AttackChance", 35) <= 0 then why = "attack chance 0" end
    local st = DBL.store()
    st.lures = st.lures or {}
    local key = DBL.account(player) or "solo"
    local nowH = DBL.hours()
    if not why and st.lures[key] and nowH - st.lures[key] < Crafts.LURE_EVERY_H then why = "already today" end
    local d = nil
    if not why then
        d = Sim.lure(player)
        if not d then why = "no wild dragon free" end
    end
    if why then
        reply(player, "whistle", true, "IGUI_DBL_WhistleNothing", true)
        DBL.log("whistle by " .. who(player) .. " (not Shown): nothing comes (" .. why .. ")")
        return
    end
    st.lures[key] = nowH
    rt(d).dirty = true
    DBL.log(string.format("whistle by %s (not Shown): wild dragon #%d comes and dives", who(player), d.id))
end

-- Sauter de son dragon en vol avec un parachute plié de Knox Parachute sur le dos (3 étages de vide au moins). Le
-- serveur libère la selle (le dragon repart, ou se pose doucement s'il porte un passager : riderLost) ; le jeu du
-- cavalier le laisse tomber, et Knox Parachute ouvre la voile comme pour toute chute (KP_Client.lua, ouverture
-- automatique ou touche).
function H.jump(player, args)
    local d = dragonOf(args)
    if d and not isRiderOf(d, player) and justLeft(d, player) then return end
    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then
        reply(player, "jump", false, "IGUI_DBL_LandFirst")
        DBL.log("jump by " .. who(player) .. " refused: not the rider of dragon #" .. tostring(args.i))
        return
    end
    local ok, why = Crafts.canJump(player)
    local claimed = Net.num(args.g)
    local ground = groundAt(d.x, d.y, d.z, claimed and math.floor(claimed) or nil, true)
    local h = d.z - ground
    if ok and h < Crafts.JUMP_MIN_H - 0.5 then ok, why = false, "IGUI_DBL_TooLowToJump" end
    if not ok then
        reply(player, "jump", false, why)
        DBL.log(string.format("jump by %s from dragon #%d refused (%s, %.1f levels above the ground)", who(player), d.id,
            tostring(why), h))
        return
    end
    noteLeft(d, player)
    Server.riderLost(d, string.format("jumped with a parachute, %.1f levels above the ground", h))
    reply(player, "jump", true, "IGUI_DBL_Jumped")
end

-- 0.10.29 : os et écailles restent au sol, comme ce que pose un joueur (ISDropWorldItemAction) ou le jeu (ItemSpawner) :
-- l'option du jeu qui supprime tout objet au sol sauf ceux de sa liste (ItemRemovalListBlacklistToggle) les effaçait un jour
-- plus tard. Un objet lourd qui tombe des mains, lui, suit la règle du jeu : pas gardé. Renvoie l'objet posé, ou nil.
function Server.layTrace(sq, tp)
    local item = sq:AddWorldInventoryItem(tp, ZombRandFloat(0.15, 0.85), ZombRandFloat(0.15, 0.85), 0)
    local onGround = item and item:getWorldItem()
    if onGround then onGround:setIgnoreRemoveSandbox(true) end
    return item
end

-- Reposoirs : un sauvage qui s'est posé et repart calmement laisse parfois des os (crâne de cerf, os de grosse bête)
-- et, plus rarement, une écaille de mue de sa robe, là où il s'est posé. Jamais en ville, jamais deux traces à moins
-- de 40 cases en 3 jours. Le serveur pose les objets (AddWorldInventoryItem les envoie lui-même aux joueurs :
-- IsoGridSquare.AddWorldInventoryItem, transmitCompleteItemToClients).
function Server.leaveTrace(d)
    if not d or not d.wild or not Crafts.tracesOn() then return false end
    if ZombRand(100) >= Crafts.TRACE_CHANCE then return false end
    local x, y, z = math.floor(d.x), math.floor(d.y), d.ground or 0
    if z ~= 0 or not Crafts.wildGround(x, y) then return false end
    local st = DBL.store()
    st.traces = st.traces or {}
    local nowH = DBL.hours()
    for _, t in ipairs(st.traces) do
        if nowH - (t.at or 0) < Crafts.TRACE_GAP_H and DBL.dist2(x, y, t.x, t.y) < Crafts.TRACE_GAP then return false end
    end
    local cell = getCell()
    local sq = cell and cell:getGridSquare(x, y, z)
    if not sq then return false end
    local put = {}
    for _ = 1, 1 + ZombRand(2) do
        local tp = Crafts.TRACE_BONES[ZombRand(#Crafts.TRACE_BONES) + 1]
        if Server.layTrace(sq, tp) then table.insert(put, tp) end
    end
    if Crafts.moltOn() and ZombRand(100) < Crafts.TRACE_SCALE then
        local tp = API.scaleType(Robes.of(d))      -- 0.10.19 : la robe montrée (option décochée : Rouille)
        if Server.layTrace(sq, tp) then table.insert(put, tp) end
    end
    table.insert(st.traces, { x = x, y = y, at = nowH })
    while #st.traces > Crafts.TRACE_MAX do table.remove(st.traces, 1) end
    DBL.log(string.format("wild dragon #%d left a trace at %d,%d: %s", d.id, x, y, table.concat(put, ", ")))
    return true
end

-- Tertre (option « Le dragon peut mourir ») : là où un dragon est mort, son tombeau est noté (données de la partie) ;
-- un cairn de pierres du jeu dressé à moins de 3 cases dans les 30 jours fait commencer le dragon suivant au lien 40.
function Server.noteGrave(d)
    if not d or d.owner == nil then return end
    local st = DBL.store()
    st.graves = st.graves or {}
    local x, y, z = d.x, d.y, d.ground or 0
    if d.state == "away" then
        x, y, z = d.homeX or x, d.homeY or y, 0
    elseif not Sim.isGrounded(d, 0.05) then
        -- 0.10.6 : mort en vol, l'étage du sol sous lui ; d.ground peut garder celui du toit qu'il vient de quitter, et
        -- le tombeau était noté en l'air, où aucun tertre ne peut être dressé (relecture du 2026-12-18)
        z = DBL.floorZ(x, y, d.z, true)        -- 0.10.18 : sur le toit d'une tour au-dessus de l'étage 7 aussi
    end
    st.graves[d.owner] = { x = math.floor(x), y = math.floor(y), z = z, name = d.name, nameId = d.nameId, at = DBL.hours() }
    DBL.log(string.format("grave of dragon #%d noted at %d,%d,%d", d.id, math.floor(x), math.floor(y), z))
end

local function cairnNear(cell, g)
    for dx = -Crafts.CAIRN_DIST, Crafts.CAIRN_DIST do
        for dy = -Crafts.CAIRN_DIST, Crafts.CAIRN_DIST do
            local sq = cell:getGridSquare(g.x + dx, g.y + dy, g.z or 0)
            if sq then
                local objs = sq:getObjects()
                for i = 0, objs:size() - 1 do
                    local o = objs:get(i)
                    local spr = o and o:getSprite()
                    if spr and spr:getName() == Crafts.CAIRN_SPRITE then return true end
                end
            end
        end
    end
    return false
end

-- Le lien d'un compte avec ce dragon monte à 40 au moins (tertre). Renvoie true s'il a changé.
local function cairnBond(d, account)
    if not Needs.has(d) then return false end
    d.bond = d.bond or {}
    local before = d.bond[account] or Needs.BOND_START
    if before >= Crafts.CAIRN_BOND then return false end
    d.bond[account] = Crafts.CAIRN_BOND
    return true
end

-- Toutes les 5 s (Server.onTick) : un tertre est-il dressé près d'un tombeau ? (seulement là où la carte est chargée)
function Server.checkGraves()
    local st = DBL.store()
    if not st.graves then return end
    local cell = getCell()
    if not cell then return end
    local nowH = DBL.hours()
    for account, g in pairs(st.graves) do
        if nowH - (g.at or nowH) > Crafts.GRAVE_H then
            st.graves[account] = nil
            DBL.log("grave of " .. tostring(account) .. " forgotten (30 days without a cairn)")
        elseif cell:getGridSquare(g.x, g.y, g.z or 0) and cairnNear(cell, g) then
            st.graves[account] = nil
            local d = Dragon.ofAccount(account)
            if d then
                cairnBond(d, account)
                rt(d).dirty = true
                Server.sendStats(d, true)
            else
                st.cairn = st.cairn or {}
                st.cairn[account] = true     -- le prochain dragon de ce compte (Server.ensureDragon)
            end
            local p = DBL.playerByAccount(account)
            if p then reply(p, "needs", true, "IGUI_DBL_CairnRaised") end
            DBL.log(string.format("cairn raised for the dragon of %s at %d,%d: next bond %d", tostring(account), g.x, g.y,
                Crafts.CAIRN_BOND))
        end
    end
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
    if not ok then DBL.logError("handle" .. cmd, "server: error in " .. cmd .. ": " .. tostring(err)) end
end

-- ---------------------------------------------------------------- endurance, XP de vol, charges (0.4)
-- Le propriétaire de ce dragon, pour un message sur son dragon : nil si son personnage est mort et que le nouveau, même
-- compte, n'a pas le métier (0.10.26 : il lisait que « son » dragon s'était enfui, était reposé ou mort). Le tertre
-- (Server.checkGraves) répond, lui, à celui qui le dresse, quel que soit son métier.
local function riderToTell(d)
    local owner = DBL.playerByAccount(d.owner)
    return owner and DBL.isRider(owner) and owner or nil
end

-- Seuils de l'endurance franchis : avertissement à 25 % (en vol), épuisé à 0 (il se pose tout seul : le jeu du
-- cavalier le fait descendre, DBL_Ride.lua, et le serveur ne le laisse plus monter), reposé à 30 %.
-- player : le joueur à prévenir (le cavalier), ou nil.
function Server.staminaEvents(d, before, player)
    local s = d.stamina or 1
    before = before or s
    if s <= 0 and not d.tired then
        d.tired = true
        rt(d).forced = true
        if player then reply(player, "stamina", false, "IGUI_DBL_StaminaOut") end
        Server.sendStats(d, true)
        DBL.log(string.format("dragon #%d exhausted: it lands", d.id))
    elseif d.tired and s >= Dragon.TAKEOFF_MIN then
        d.tired = false
        local owner = riderToTell(d)
        if owner then reply(owner, "stamina", true, "IGUI_DBL_StaminaBack") end
        Server.sendStats(d, true)
        DBL.log(string.format("dragon #%d rested: it can fly again", d.id))
    elseif player and before > Dragon.LOW and s <= Dragon.LOW then
        reply(player, "stamina", false, "IGUI_DBL_StaminaLow")
        Server.sendStats(d, true)
    end
end

-- Un dragon monté, à chaque tic : vitesses mesurées (lissées sur une demi-seconde environ), endurance (le vol la
-- vide, plus vite en montée et en course ; posé, elle remonte), XP de vol (1 toutes les 10 s en l'air) et
-- d'atterrissage doux (+3, après au moins 15 s de vol, sauf atterrissage forcé par la fatigue). En multijoueur,
-- la position vient des messages « ride » déjà vérifiés ; en solo, c'est le dragon que pilote DBL_Ride.lua.
function Server.mountedStep(d, dt)
    local r = rt(d)
    local rider = riderOf(d)                        -- 0.10.12 : numéro et nom
    local t = Skill.tier(rider)
    if r.mx == nil then r.mx, r.my, r.mz = d.x, d.y, d.z end
    local hs = DBL.dist2(r.mx, r.my, d.x, d.y) / dt
    local vs = (d.z - r.mz) / dt
    r.mx, r.my, r.mz = d.x, d.y, d.z
    local base = DBL.FLIGHT_SPEED * DBL.sandbox("FlightSpeed", 1.0) * Skill.speedMult(t) * Robes.stats(d).speed
        * Needs.speedMult(d)
    -- saut (reprise après un chargement). 0.10.24 : la limite suit la vitesse de vol ; à 40 cases/s fixes, la course avec
    -- l'option « vitesse de vol » à 3 (41,5 cases/s) passait pour un saut, et ne coûtait plus que le vol normal
    if hs > math.max(40, base * 3) then hs, vs = 0, 0 end
    local k = math.min(1, dt * 2)
    r.hs = r.hs + (hs - r.hs) * k
    r.vs = r.vs + (vs - r.vs) * k
    local before = d.stamina or 1
    if Sim.isGrounded(d, 0.05) then
        Dragon.rest(d, dt)
        if r.air then
            r.air = false
            if rider and r.airT >= Skill.XP_LANDING_MIN_S and not r.forced then
                Skill.addXp(rider, Skill.XP_LANDING, "soft landing")
            end
            DBL.log(string.format("dragon #%d landed after %.0f s in the air%s", d.id, r.airT, r.forced and " (exhausted)" or ""))
        end
        r.airT, r.forced = 0, d.tired == true
    else
        if not r.air then r.air, r.airT = true, 0 end
        r.airT = r.airT + dt
        local hard = r.vs > 0.6 or r.hs > base * 1.15
        Dragon.drain(d, dt, t, hard)
        -- besoins (0.5) : le vol donne faim (+0,02 par minute) ; 1 point de lien par 2 minutes de vol ensemble
        if Needs.has(d) then
            Needs.addHunger(d, Needs.HUNGER_FLIGHT_MIN / 60 * dt)
            r.bondAcc = r.bondAcc + dt
            while r.bondAcc >= Needs.BOND_FLIGHT_S do
                r.bondAcc = r.bondAcc - Needs.BOND_FLIGHT_S
                Needs.addBond(d, d.owner, 1)
            end
        end
        r.flightAcc = r.flightAcc + dt
        while r.flightAcc >= Skill.XP_FLIGHT_EVERY do
            r.flightAcc = r.flightAcc - Skill.XP_FLIGHT_EVERY
            if rider then Skill.addXp(rider, 1, "flight") end
        end
    end
    Server.staminaEvents(d, before, rider)
end

-- Chaque seconde : l'XP gardée en réserve pendant le vol (le joueur n'était pas « dans le monde », DBL_Skill.lua)
-- est versée dès qu'il y est de nouveau ; le niveau de départ d'un personnage d'une partie 0.3 est donné dès que
-- c'est possible (Skill.grantStart).
function Server.payXp()
    for _, p in ipairs(DBL.onlinePlayers()) do
        if p:isDead() then
            Skill.forget(p)                  -- 0.10.9 : un mort que OnCharacterDeath a manqué (DBL_Skill.lua)
        else
            Skill.followName(p)              -- 0.10.10 : un personnage renommé garde sa réserve (DBL_Skill.lua)
            if DBL.isRider(p) then
                Skill.payBank(p)
                Skill.grantStart(p, DBL.account(p))
            end
        end
    end
    Skill.pruneSeen()                        -- 0.10.13 : pas l'objet d'un joueur parti
end

-- Tous les dragons de dragonnier, à chaque tic : charges qui reviennent, endurance (vol monté, repos posé ou au
-- nid), description envoyée au propriétaire.
local needsAcc = 0
local needsMinuteAt = nil
-- realDt (0.10.5) : le temps vraiment écoulé depuis le tic précédent, au plus 1 s (dt, lui, est plafonné à 0,25 s
-- pour la simulation) ; le vol monté le prend, car les positions du cavalier avancent, elles, au temps réel.
function Server.careStep(dt, realDt)
    local nowH = DBL.hours()
    needsAcc = needsAcc + dt
    local tick = needsAcc >= NEEDS_TICK
    local tickDt = needsAcc
    if tick then needsAcc = 0 end
    local minute = math.floor(nowH * 60)
    local newMinute = minute ~= needsMinuteAt
    needsMinuteAt = minute
    local nowMs = DBL.ms()
    for _, d in ipairs(DBL.dragons()) do
        -- 0.10.27 : au nid, deux fois par seconde suffisent. Un dragon par compte y reste pour toujours : 500 comptes prenaient
        -- 10 ms au serveur dix fois par seconde (mesuré hors jeu dans la machine Lua du jeu).
        local rest = dt
        if d.state == "away" then rest = tick and tickDt or 0 end
        if d.owner ~= nil and (tick or newMinute) and DBL.getDragon(d.id) == d then
            if tick then Server.needsTick(d, tickDt, nowMs) end
            if newMinute and DBL.getDragon(d.id) == d then Server.needsMinute(d, nowH) end
        end
        if d.owner ~= nil and rest > 0 and DBL.getDragon(d.id) == d then
            Dragon.defaults(d)
            local recharged = Dragon.recharge(d, nowH)
            if d.state == "mounted" then
                Server.mountedStep(d, realDt or dt)
            elseif d.state == "landed" or d.state == "away" then
                local before = d.stamina
                Dragon.rest(d, rest)
                Server.staminaEvents(d, before, nil)
                rt(d).air = false
            end
            Server.sendStats(d, recharged)
        end
    end
end

-- ---------------------------------------------------------------- besoins (0.5)
-- 0.10.15 : un zombie griffé (multijoueur) meurt dans le jeu qui le contrôle, mais le serveur le garde vivant dans sa
-- liste encore 3 à 7 s (essai du 2026-12-21 sur un serveur dédié). La griffe suivante, 3 s plus tard, retombait sur
-- lui (« already dead here » dans ce jeu) : une griffe sur deux perdue, et il blessait encore le dragon posé. Le
-- serveur note donc les zombies qu'il fait griffer et ne les compte plus pendant CLAWED_MS.
local CLAWED_MS = 10000
local clawed = {}                  -- zombie du serveur -> { ms = heure de la griffe, id = son numéro en ligne }

local function clawedLately(z, nowMs)
    local c = clawed[z]
    return c ~= nil and nowMs - c.ms < CLAWED_MS and c.id == z:getOnlineID()
end

local function noteClawed(z, nowMs)
    for k, c in pairs(clawed) do
        if nowMs - c.ms >= CLAWED_MS then clawed[k] = nil end
    end
    clawed[z] = { ms = nowMs, id = z:getOnlineID() }
end

-- Zombies vivants à moins de dist cases de (x, y), au même étage (liste) ; sans ceux qu'il vient de faire griffer.
-- 0.10.34 : lus sur les cases autour (IsoGridSquare.getMovingObjects), et non dans la liste de tous les zombies du serveur :
-- dix dragons posés et 10 000 zombies prenaient près de la moitié de chaque tic.
local function zombiesNear(x, y, zi, dist)
    local out = {}
    local cell = getCell()
    if not cell then return out end
    local nowMs = DBL.ms()
    for sx = math.floor(x - dist), math.floor(x + dist) do
        for sy = math.floor(y - dist), math.floor(y + dist) do
            local sq = cell:getGridSquare(sx, sy, zi)
            local here = sq and sq:getMovingObjects()
            for i = 0, (here and here:size() or 0) - 1 do
                local z = here:get(i)
                if instanceof(z, "IsoZombie") and not z:isDead() and DBL.dist2(z:getX(), z:getY(), x, y) <= dist
                    and not clawedLately(z, nowMs) then
                    table.insert(out, z)
                end
            end
        end
    end
    return out
end

-- La case sous le dragon brûle-t-elle ?
local function burningUnder(d)
    local cell = getCell()
    local sq = cell and cell:getGridSquare(math.floor(d.x), math.floor(d.y), d.ground or 0)
    if not sq then return false end
    local ok, v = pcall(function() return sq:has(IsoFlagType.burning) end)
    return ok and v == true
end

-- Posé (ou monté au sol) : ce qui le blesse.
local function onGround(d)
    return d.state == "landed" or (d.state == "mounted" and Sim.isGrounded(d, 0.05))
end

-- Blessé, il s'enfuit à son nid (ou meurt, option « Le dragon peut mourir »). Un cavalier assis sur lui au sol
-- descend (riderLost) ; en vol, la fuite attend qu'il se soit posé (DBL_Needs.updateFlags n'est pas appelé).
function Server.flee(d, nowH)
    local owner = riderToTell(d)
    if d.r ~= nil then Server.riderLost(d, "dragon fled") end
    if d.p ~= nil then Server.releasePassenger(d, "dragon fled") end
    if Needs.canDie() then
        DBL.log(string.format("dragon #%d of %s died (health 0)", d.id, tostring(d.owner)))
        if owner then reply(owner, "needs", false, "IGUI_DBL_DragonDied") end
        if d.owner ~= nil then
            local st = DBL.store()
            st.lost = st.lost or {}
            st.lost[d.owner] = true          -- le prochain dragon de ce compte sera « un autre dragon du Creux »
            -- (0.9.0) son tombeau : un tertre dressé là fera commencer le suivant au lien 40 (Server.checkGraves)
            Server.noteGrave(d)
            if owner then reply(owner, "needs", true, "IGUI_DBL_GraveHint", true) end
            Backup.forget(d.owner)
        end
        Sim.removeDragon(d)
        return
    end
    Sim.sendHome(d)
    rt(d).dirty = true
    if owner then reply(owner, "needs", false, "IGUI_DBL_DragonFled") end
    DBL.log(string.format("dragon #%d fled to its nest (health 0), back in %.0f game hours", d.id, Needs.FLEE_H))
end

-- Lien >= 80 : il griffe un zombie collé à son cavalier posé, ou à son propriétaire à pied à moins de 2 cases de lui
-- posé (relecture 0.5, point 8), toutes les 3 s. Le serveur choisit le zombie ; le jeu
-- qui le contrôle le tue (message « claw », comme les zombies du souffle, recherche 07 § 2) ; en solo, ici.
function Server.defend(d, who)
    local zs = zombiesNear(who:getX(), who:getY(), math.floor(who:getZ()), Needs.DEFEND_DIST)
    local z = zs[1]
    if not z then return false end
    local zx, zy, zz = z:getX(), z:getY(), z:getZ()
    if DBL.mode() == "server" then
        noteClawed(z, DBL.ms())
        local n = DBL.toNear("claw", { i = d.id, z = z:getOnlineID() }, d.x, d.y, Net.NEAR, nil)
        DBL.log(string.format("claw: dragon #%d (bond %.0f) asks the player who controls zombie %s to kill it "
            .. "(next to %s at %.1f,%.1f ; sent to %d player(s))", d.id, Needs.bondOf(d), tostring(z:getOnlineID()),
            DBL.userName(who) or "?", zx, zy, n or 0))
    else
        -- pz-modkit: ignore zombie-kill-undone -- solo seulement (DBL.mode() ~= "server", plus haut)
        local ok = pcall(function() z:Kill(nil) end)
        if not ok then pcall(function() z:setHealth(0) end) end
        DBL.log(string.format("claw: dragon #%d kills a zombie next to %s", d.id, tostring(DBL.userName(who) or "the player")))
    end
    DBL.toNear("ev", { i = d.id, e = "attack", k = "claw", x = zx, y = zy, z = zz }, d.x, d.y, Net.NEAR, nil)
    return true
end

-- Toutes les 0,5 s, pour chaque dragon à soi : zombies collés et feux sous lui (dragon posé), défense du cavalier.
-- Besoins figés : en multijoueur, son propriétaire n'est pas connecté (relecture 0.5, point 5).
local function frozen(d)
    return DBL.mode() == "server" and DBL.playerByAccount(d.owner) == nil
end

-- Peut-il s'enfuir maintenant ? Pas en l'air avec un cavalier ou un passager (il les lâcherait) : il se pose d'abord
-- (relecture 0.5, point 9).
local function canFleeNow(d)
    if onGround(d) or d.state == "away" then return true end
    return d.r == nil and d.p == nil and d.state ~= "mounted"
end

function Server.needsTick(d, dt, nowMs)
    if not Needs.has(d) or d.fled or frozen(d) then return end
    local r = rt(d)
    if onGround(d) then
        local gz = d.ground or 0
        -- temps réel (relecture 0.5, point 6) : zombies collés (santé), zombies autour (humeur)
        local around = zombiesNear(d.x, d.y, gz, Needs.STRESS_ZOMBIE_DIST)
        local close = 0
        for _, z in ipairs(around) do
            if DBL.dist2(z:getX(), z:getY(), d.x, d.y) <= Needs.ZOMBIE_DIST then close = close + 1 end
        end
        if close > 0 then Needs.hurt(d, Needs.ZOMBIE_HIT_S * close * dt) end
        if #around > 0 then Needs.addStress(d, Needs.STRESS_ZOMBIE_S * #around * dt) end
        if burningUnder(d) then
            -- le lien ne baisse que pour SES feux (un souffle de ce dragon dans la minute), pas un feu de camp
            -- ni le Molotov d'un autre (relecture 0.5, point 10) ; la blessure, elle, vient de tout feu
            if Needs.hurt(d, Needs.FIRE_HIT_S * dt) > 0 and nowMs - r.fireMs > SELF_FIRE_MS
                and nowMs - r.breathMs < SELF_FIRE_MS then
                Needs.addBond(d, d.owner, -Needs.BOND_SELF_FIRE)
                DBL.log(string.format("dragon #%d burned by its own fire: bond -%d", d.id, Needs.BOND_SELF_FIRE))
            end
            r.fireMs = nowMs
        end
        if Needs.defends(d) and nowMs - r.defendMs >= Needs.DEFEND_EVERY_S * 1000 then
            local who = nil
            if d.state == "mounted" and d.r ~= nil then
                who = riderOf(d)                    -- 0.10.12 : numéro et nom
            elseif d.state == "landed" then
                local owner = DBL.playerByAccount(d.owner)
                if owner and not owner:isDead() and Sim.seatedOn(owner) == nil
                    and DBL.dist2(owner:getX(), owner:getY(), d.x, d.y) <= Needs.DEFEND_OWNER_DIST
                    and math.floor(owner:getZ()) == gz then
                    who = owner
                end
            end
            if who and Server.defend(d, who) then r.defendMs = nowMs end
        end
    end
    -- Des heures sans aucun joueur (serveur vide sans pause) : needsMinute, juste après, les fige puis pose la fuite. Posée
    -- ici d'abord, elle était repoussée d'autant : 212 heures au nid au lieu de 12 (0.10.26).
    local nowH = DBL.hours()
    if (d.health or 1) <= 0 and canFleeNow(d) and nowH - (d.needsAt or nowH) <= 2 / 60 then
        if Needs.updateFlags(d, nowH) == "fled" then Server.flee(d, nowH) end
    end
end

-- Une fois par minute de jeu, pour chaque dragon à soi : le temps qui passe depuis d.needsAt (rattrapage du temps
-- passé au nid ou hors ligne, par tranches d'une heure de jeu au plus), puis les états (nerveux, enfui, revenu).
function Server.needsMinute(d, nowH)
    Needs.ensure(d)
    if not Needs.has(d) then return end
    Needs.newbornMinute(d, nowH)
    -- propriétaire déconnecté (multijoueur) : rien ne change pour son dragon (relecture 0.5, point 5)
    if frozen(d) then
        Needs.freezeFor(d, nowH - (d.needsAt or nowH))
        rt(d).ownerObj = nil                      -- (0.6 : ne garde pas l'objet joueur d'un propriétaire parti)
        return
    end
    local owner = DBL.playerByAccount(d.owner)
    -- multijoueur : première minute depuis que son propriétaire est (re)venu (un nouvel objet joueur sur le serveur),
    -- ou depuis le démarrage : le temps d'avant est figé, même si cette minute passe avant son « hello » (serveur
    -- resté vide sans s'arrêter : aucun tic pendant ce temps-là)
    local r = rt(d)
    if DBL.mode() == "server" and r.ownerObj ~= owner then
        r.ownerObj = owner
        local gap = nowH - (d.needsAt or nowH)
        if gap > 2 / 60 then
            DBL.log(string.format("needs of dragon #%d frozen for %.1f game hour(s) (owner back)", d.id, gap))
            Needs.freezeFor(d, gap)
        end
    end
    local seen = owner and not owner:isDead() and d.state ~= "away"
        and (isRiderOf(d, owner) or DBL.dist2(owner:getX(), owner:getY(), d.x, d.y) <= Needs.SEEN_DIST)
    local grounded = onGround(d) or d.state == "away"
    local zombies = 0
    if onGround(d) then zombies = #zombiesNear(d.x, d.y, d.ground or 0, Needs.STRESS_ZOMBIE_DIST) end
    local atNest = d.state == "away"
    -- repos : posé (ou monté au sol) ou au nid, sans zombie autour. Enfui (blessé), il se calme mais ne guérit pas
    -- (Needs.pass) : il revient à 0,3 de santé au bout de 12 heures (DBL_Needs.updateFlags)
    local ctx = { resting = grounded and zombies == 0, zombies = zombies, night = Needs.isNight(), atNest = atNest }
    -- rattrapage : les heures rattrapées prennent un contexte neutre (pas les zombies de maintenant : relecture 0.5,
    -- point 11), la dernière minute le contexte du moment ; un tic normal (une minute, deux au plus si le serveur
    -- a pris du retard) est tout entier « du moment »
    local okH, hourNow = pcall(function() return getGameTime():getHour() end)
    local elapsed = math.min(nowH - (d.needsAt or nowH), Needs.CATCHUP_MAX_H)
    local liveH = (elapsed <= 2 / 60) and elapsed or 1 / 60
    local catchH = elapsed - liveH
    local t = nowH - elapsed
    while catchH > 1e-9 do
        local chunk = math.min(1, catchH)
        t = t + chunk
        local night = ctx.night
        if okH and type(hourNow) == "number" then
            local h = DBL.wrap(hourNow - (nowH - t), 24)      -- (0.6 : « % » de Kahlua garde le signe, DBL.wrap)
            night = h >= 21 or h < 6
        end
        Needs.pass(d, chunk, t, { resting = grounded, zombies = 0, night = night, atNest = atNest })
        catchH = catchH - chunk
    end
    if liveH > 1e-9 then Needs.pass(d, liveH, nowH, ctx) end
    d.needsAt = nowH
    if seen then d.seenAt = nowH end              -- après le rattrapage : les heures rattrapées restent une absence
    if (d.stamina or 1) > Needs.maxStamina(d) then d.stamina = Needs.maxStamina(d) end   -- faim > 0,5 : 75 % au plus
    -- en l'air avec quelqu'un sur lui, il ne s'enfuit pas (il les lâcherait) : la fuite attend qu'il se pose
    if canFleeNow(d) then
        local ev = Needs.updateFlags(d, nowH)
        if ev == "fled" then
            Server.flee(d, nowH)
            return
        elseif ev == "back" then
            local p = riderToTell(d)
            if p then reply(p, "needs", true, "IGUI_DBL_DragonBack") end
            DBL.log(string.format("dragon #%d healed enough at its nest: it comes again (health %.2f)", d.id, d.health))
        end
    end
    Server.sendStats(d, false)
end

-- ---------------------------------------------------------------- boucle principale
local lastMs = nil
local lastCheck = -1
local xpAcc = 0
local started = false
local seatAcc = 0
local graveAcc = 0
local hushAcc = 0

local function step(dt, realDt)
    local mp = DBL.mode() == "server"
    if mp and not started then
        started = true
        Server.startCleanup()
    end
    local players = DBL.onlinePlayers()
    if #players == 0 then
        Skill.pruneSeen()                              -- 0.10.13 : serveur vide, rien à garder des joueurs partis
        return
    end
    DBL.holdAccounts(players)
    local now = DBL.hours()
    if math.floor(now * 60) ~= lastCheck then          -- une fois par minute de jeu
        lastCheck = math.floor(now * 60)
        Sim.census()
    end
    for _, d in ipairs(DBL.dragons()) do
        Robes.ensure(d)                                -- dragon d'avant la 0.4.2 (sauvage aussi) : Rouille
        if d.state == "away" and (d.owner ~= nil or d.legacyRider ~= nil) then
            -- (0.6) ton dragon au nid attend le prochain appel : Sim.update n'y fait que compter le temps ; sans ce
            -- raccourci, Sim.focus et Sim.update parcouraient joueurs et dragons pour chaque dragon au nid, à chaque tic
            d.t = (d.t or 0) + dt
        elseif d.state ~= "mounted" then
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
    Server.careStep(dt, realDt)
    Backup.step(DBL.ms(), players)
    xpAcc = xpAcc + dt
    if xpAcc >= 1 then
        xpAcc = 0
        Server.payXp()
    end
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
        if not ok then Server.burnQueue = {}; DBL.logError("burn", "burn error: " .. tostring(err)) end
    end
    if #Server.guards > 0 then
        local ok, err = pcall(Server.guardStep)
        if not ok then Server.guards = {}; DBL.logError("guard", "guard error: " .. tostring(err)) end
    end
    hushAcc = hushAcc + dt
    if hushAcc >= 1 then
        hushAcc = 0
        local ok, err = pcall(Dragon.unhush)
        if not ok then Dragon.hushed = {}; DBL.logError("hush", "fire spread error: " .. tostring(err)) end
    end
    -- (0.9.0) tertres, toutes les 5 s, seulement s'il y a un tombeau en attente
    graveAcc = graveAcc + dt
    if graveAcc >= 5 then
        graveAcc = 0
        local st = DBL.store()
        local any = false
        for _ in pairs(st.graves or {}) do any = true; break end        -- (Kahlua n'a pas next)
        if any then
            local ok, err = pcall(Server.checkGraves)
            if not ok then DBL.logError("graves", "graves error: " .. tostring(err)) end
        end
    end
end

-- 0.10.21 : une image lente du serveur (plus de 400 ms : sauvegarde, chargement de la carte, machine trop chargée).
-- Le cavalier a volé pendant ce temps, et ses messages attendaient : le serveur les lit ensuite d'un coup, dans
-- l'ordre ou non, et le seau de jetons n'en prend que deux, les plus anciens. Le saut permis, compté depuis le dernier
-- message accepté (8 cases, puis 15 cases par seconde), refusait alors la vraie position, loin devant :
-- - partie hébergée du 2026-12-22, gel de 9,5 s en plein vol : « jump of 131.0 tiles (allowed 16.2) », 49 refus ;
-- - banc multijoueur, une seule image de 700 ms, cavalier au plus vite (14 cases/s) : 8,4 cases d'écart, rattrapées
--   à 1 case par seconde, copie du serveur 64 cases derrière 4 s plus tard (siège perdu au bout de 8 s sans message
--   accepté).
-- Le serveur note donc, à l'image lente, la position de sa copie et l'heure de son dernier message accepté ; jusqu'au
-- premier message accepté plus d'1 s après la dernière image lente (STALL_SETTLE_MS) et 500 ms sans message jeté par
-- le seau de jetons (RATE_QUIET_MS), une position est permise si elle est à portée de ce point (RIDE_SPEED_MAX, puis
-- la vitesse du niveau), sur le temps écoulé depuis lui, quel que soit l'ordre des messages. Une autre image lente
-- dans la fenêtre garde ce point (la copie est alors une vieille position de la file), 20 s au plus : sur un serveur
-- qui rame sans cesse, la fenêtre ne se ferme pas, et la portée doit rester bornée.
-- Hors de cette portée, un bond n'est plus refusé : la copie avance de ce qui est permis vers lui (H.ride) et rattrape
-- le cavalier d'elle-même, à ~25 cases/s de plus que lui. La position notée la remet à jour d'un coup après un long
-- gel (sans elle : 4 s de plus pour 73 cases) ; pour une image de 700 ms, le rattrapage suffit, le seuil de 400 ms
-- n'y change presque rien (banc : 2,1 cases d'écart 0,5 s après, au lieu de 1,9).
local SLOW_MS = 400
local ANCHOR_MAX_MS = 20000
function Server.stalled(stallMs)
    local now = DBL.ms()
    Server.resumeMs = now
    for _, d in ipairs(DBL.dragons()) do
        local r = RT[d]
        if r and d.state == "mounted" then
            if (r.stallUntil or 0) <= now or now - (r.stallMs or now) > ANCHOR_MAX_MS then
                r.stallX, r.stallY, r.stallMs = d.x, d.y, r.rideMs or now
                r.stallN = 0                -- 0.10.23 : messages comptés depuis ce point (H.ride)
            end
            r.stallUntil = now + RIDE_TIMEOUT_MS
        end
    end
    DBL.logEvery("stalled", 5000, string.format("server stalled %.1f s: riders' flight allowed from where the server "
        .. "last had them", stallMs / 1000))
end

-- Une fois par image : par OnTick, ou par le premier message de vol de l'image s'il passe avant lui.
local slowSeen = nil
function Server.frameCheck(now)
    local t = Server.tickMs
    if t and now - t > SLOW_MS and slowSeen ~= t then
        slowSeen = t
        Server.stalled(now - t)
    end
end

-- Un tic : 10 par seconde sur un serveur (recherche 05 § 1.4), à chaque image en solo.
function Server.onTick()
    local ms = DBL.ms()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    Server.frameCheck(ms)
    lastMs = ms
    Server.tickMs, Server.ticks = ms, Server.ticks + 1
    if dt <= 0 or isGamePaused() then return end
    local laid, why = pcall(Server.layBodies)
    if not laid then DBL.logError("lay", "body error: " .. tostring(why)) end
    -- (0.6 : protégé ; une erreur arrêtait sinon à chaque tic la vie des dragons, sans trace sans -debug)
    -- 0.10.5 : le vol monté reçoit aussi le temps réel (au plus 1 s). Jusqu'à la 0.10.4, sur un serveur qui rame (tics
    -- de plus de 0,25 s), la distance parcourue en un tic était divisée par 0,25 s : vitesse mesurée gonflée, vol
    -- compté comme un effort (endurance × 2), et endurance, XP de vol et faim comptés sur 0,25 s seulement.
    local ok, err = pcall(step, math.min(dt, 0.25), math.min(dt, 1.0))
    DBL.releaseAccounts()                              -- entre deux pas, un message relit la vraie liste des joueurs
    if not ok then DBL.logError("step", "server step error: " .. tostring(err)) end
end

-- 0.10.26 : ce que le jeu pose « aux pieds » du cavalier en l'air : l'objet lourd qui quitte ses mains quand il prend une arme
-- (générateur, enclume), l'objet fabriqué qui ne tient plus dans son sac. Il restait suspendu sur la case vide où il vole : en
-- solo, une case créée par le mod ; sur un serveur, celles que la carte a le long des lignes électriques et contre les
-- bâtiments (essai du 2026-12-28 : générateur posé à l'étage 2). Il tombe maintenant au sol, sous lui.
-- 0.10.36 : au-dessus de l'eau, sur la rive la plus proche (Sim.bodySpot, comme le corps d'un mort en selle) : posé sur la case
-- d'eau, l'objet n'était plus à la portée de personne.
-- Renvoie la case du sol, ou nil si le jeu peut faire seul.
function Server.squareBelow(player)
    local seated = false
    for _, d in pairs(DBL.store().dragons) do
        if d.state == "mounted" and (isRiderOf(d, player) or isPassengerOf(d, player)) then seated = true end
    end
    local sq = seated and player:getCurrentSquare()
    if not sq then return nil end
    -- (loin de tout bâtiment, un serveur n'a aucune case en l'air : la case du cavalier est alors celle de l'eau, à l'étage 0)
    local x, y = sq:getX(), sq:getY()
    if (sq:TreatAsSolidFloor() or sq:getFloor() ~= nil) and not (sq:getZ() == 0 and Sim.isWater(x, y)) then return nil end
    local tx, ty, tz = Sim.bodySpot(x + 0.5, y + 0.5, sq:getZ())
    return getCell():getGridSquare(math.floor(tx), math.floor(ty), tz)
end

function Server.installFalls()
    local complete, dropAll, addOrDrop = ISUnequipAction.complete, forceDropHeavyItems, Actions.addOrDropItem
    local function fall(player, item, below)
        local inv = player:getInventory()
        inv:Remove(item)
        sendRemoveItemFromContainer(inv, item)
        below:AddWorldInventoryItem(item, 0.5, 0.5, 0)
    end
    function ISUnequipAction:complete()
        local below = self.reason ~= "drop" and self.reason ~= "place" and isForceDropHeavyItem(self.item)
            and Server.squareBelow(self.character)
        if not below then return complete(self) end
        local reason = self.reason
        self.reason = "drop"                      -- le jeu vide les mains et laisse l'objet dans l'inventaire
        local done = complete(self)
        self.reason = reason
        fall(self.character, self.item, below)
        return done
    end
    function forceDropHeavyItems(character)
        local below = character and Server.squareBelow(character)
        if not below then return dropAll(character) end
        for _, item in ipairs({ character:getPrimaryHandItem() or false, character:getSecondaryHandItem() or false }) do
            if item and isForceDropHeavyItem(item) and character:getInventory():contains(item) then
                character:removeFromHands(item)
                fall(character, item, below)
            end
        end
        if not isServer() then ISInventoryPage.renderDirty = true end
    end
    Actions.addOrDropItem = function(character, item)
        local inv = character:getInventory()
        local below = not inv:contains(item) and Server.squareBelow(character)
        if not below then return addOrDrop(character, item) end
        inv:AddItem(item)
        if inv:getCapacityWeight() > inv:getEffectiveCapacity(character) then
            inv:Remove(item)
            below:AddWorldInventoryItem(item, 0.5, 0.5, 0)
            return
        end
        sendAddItemToContainer(inv, item)
    end
end
if ISUnequipAction and forceDropHeavyItems and Actions then Server.installFalls() end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= DBL.NET then return end
    Server.handle(command, player, args)
end)

-- 0.10.10 : un nouveau personnage n'est pas un renommé (DBL_Skill.lua, Skill.newCharacter). OnNewGame part sur le
-- serveur à la création du personnage (comme pour la lettre, DBL_LoreServer.lua), et en solo ; ce fichier n'est pas
-- chargé par le jeu d'un joueur de multijoueur.
Events.OnNewGame.Add(function(player)
    if isClient() or not player then return end
    Skill.newCharacter(player)
end)

-- Sur un serveur : Events.OnTick. En solo, c'est DBL_World.lua (World.onTick) qui appelle Server.onTick au
-- début de chaque image, AVANT d'animer les dragons et de faire voler le dragon monté : le même ordre
-- qu'en 0.2 (ce fichier est chargé après ceux du joueur, son OnTick passerait sinon en dernier).
if DBL.mode() == "server" then
    Events.OnTick.Add(Server.onTick)
end
