-- Dragon Bloodline : ce que le jeu d'un joueur reçoit du serveur.
--
-- Messages du serveur (docs/multijoueur.md § 4) : snap, st (état des dragons proches), rs (dragon monté
-- par un autre joueur), seat (sièges), ev (sons, animation d'attaque, textes), struck (« tu es blessé »),
-- breathFx (souffle d'un autre cavalier), res (réponse à une demande) ; 0.4 : dst (description de NOTRE dragon :
-- nom, endurance, charges), bres (réponse du serveur à notre souffle : zombies choisis, charges).
-- En solo, le serveur est sur la même machine : il appelle NetClient.handle directement, et seuls seat, ev,
-- struck, breathFx et res servent (les dragons affichés sont alors les vrais, pas des copies).
--
-- Copies des dragons (multijoueur) : DBL.view["d" .. id], avec les mêmes noms de champs que les vrais
-- dragons (x, y, z, hx, hy, state, ground, wild, r, p...), ce qui permet à DBL_Render, DBL_World et
-- DBL_Ride de les lire sans savoir d'où elles viennent. Lissage (recherche 05 § 5.4) :
--   - dragon du serveur (4 états par seconde) : la copie avance avec la vitesse du dragon (u, w, et v pour
--     l'altitude) pendant 0,5 s au plus après chaque état, et rattrape l'écart restant en 0,3 s ; au-delà de
--     8 cases d'écart, on se recale d'un coup. (Rattraper seulement, sans avancer, laisserait la copie
--     vitesse × 0,3 s en arrière : 2 cases pour un dragon de passage.)
--   - dragon monté par un autre joueur (10 états par seconde) : on montre la position d'il y a 150 ms, entre
--     les deux états reçus qui l'encadrent ; sans état récent, on prolonge 0,5 s au plus ;
--   - le dragon que CE joueur monte n'est jamais touché : c'est son jeu qui le pilote (DBL_Ride.lua).
-- Les messages peuvent arriver dans le désordre : un état plus ancien que le dernier reçu est ignoré
-- (numéros q, et n pour les sièges).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Dragon"

local DBL = DragonBloodline
DBL.NetClient = DBL.NetClient or {}
local NC = DBL.NetClient
local Net = DBL.Net
local Dragon = DBL.Dragon

-- Notre dragon, tel que le serveur le décrit (multijoueur, message « dst ») : mêmes noms de champs que les
-- vrais dragons (id, nameId, name, stamina, tired, charges) + chargesMax. nil tant que rien n'est arrivé.
NC.mine = NC.mine or nil

local CATCH_UP = 0.3        -- secondes pour rattraper la position du serveur
NC.gone = NC.gone or {}     -- dragons retirés par le serveur (« gone »)
local SNAP_DIST = 8         -- au-delà, recalage d'un coup
local PREDICT_MAX = 0.5     -- secondes de prolongation au plus sans nouvel état
local INTERP_DELAY = 150    -- ms de retard pour un dragon monté par un autre joueur
local FORGET_MS = 5000      -- une copie sans nouvelles depuis 5 s est retirée (sauf celle du dragon où l'on est assis)
local HELLO_EVERY = 3000    -- « hello » renvoyé toutes les 3 s tant que le serveur n'a rien envoyé...
local HELLO_TRIES = 10      -- ... 10 essais au plus

NC.helloAt = nil
NC.helloTries = 0
NC.heard = false            -- « snap », la réponse du serveur à « hello », est-il arrivé ?

local function key(id) return "d" .. tostring(id) end

local function ride()
    return DBL.Ride
end

-- ---------------------------------------------------------------- copies
-- Une copie est-elle le dragon que ce joueur monte ? (alors on n'y touche pas)
local function isMine(rp)
    local R = ride()
    return R ~= nil and R.dragonId ~= nil and R.dragonId == rp.id
end

local function newCopy(id)
    local rp = { id = id, state = "away", x = 0, y = 0, z = 0, hx = 1, hy = 0, ground = 0, wild = false,
                 placed = false, q = -1, rq = -1, n = -1, sx = 0, sy = 0, sz = 0, shx = 1, shy = 0,
                 svx = 0, svy = 0, svz = 0, predict = 0, seenMs = 0, snaps = nil }
    DBL.view[key(id)] = rp
    return rp
end

local function removeCopy(id)
    DBL.view[key(id)] = nil
    if DBL.World and DBL.World.anim then DBL.World.anim[id] = nil end
end

-- Les sièges ont changé (seat, ou état plus récent) : DBL_Ride.lua fait monter ou descendre ce joueur.
local function applySeat(rp, r, p, n)
    if n == nil or n <= rp.n then return false end
    rp.n = n
    rp.r, rp.p = r, p
    return true
end

-- Un état de dragon reçu (st ou snap) : e = { i, s, x, y, z, a, b, u, w, m, f, g, wd, r, p, n }.
local function applyState(e, q, now)
    local id = Net.id(e.i)
    if not id then return end
    if e.s == "gone" then
        NC.gone[id] = true
        removeCopy(id)
        -- (0.6) notre dragon retiré (mort, option « Le dragon peut mourir ») : sa description aussi, sinon ses moodles
        -- (« mal en point ») restaient affichés jusqu'au prochain appel
        if NC.mine and NC.mine.id == id then NC.mine = nil end
        return
    end
    -- un dragon retiré par le serveur ne revient jamais (numéros jamais réutilisés) : un état parti avant
    -- « gone » et arrivé après (ordre non garanti) recréerait sinon un dragon figé en l'air
    if NC.gone[id] then return end
    local rp = DBL.view[key(id)] or newCopy(id)
    if q <= rp.q then return end                 -- arrivé après un état plus récent
    rp.q = q
    rp.seenMs = now
    local seatMoved = applySeat(rp, Net.num(e.r), Net.num(e.p), Net.num(e.n))
    -- passager permis par le palier du cavalier (0.4) : écrit aussi dans la copie que ce joueur monte
    if e.cp ~= nil then rp.cp = e.cp == true end
    rp.cr = type(e.cr) == "string" and e.cr or nil      -- 0.5 : pourquoi pas de passager (palier 4, ou lien 60)
    -- robe (0.4.2) : aussi dans la copie que ce joueur monte (dessin, vitesse ressentie)
    if type(e.ro) == "string" then rp.robe = e.ro end
    if not isMine(rp) then
        rp.state = type(e.s) == "string" and e.s or rp.state
        rp.wild = e.wd == true
        rp.ground = Net.num(e.g) or rp.ground
        if rp.state ~= "mounted" then rp.snaps = nil end
        -- un dragon monté par un autre est placé par ses messages « rs » ; sinon, état du serveur
        if not (rp.state == "mounted" and rp.snaps) then
            local x, y, z = Net.num(e.x), Net.num(e.y), Net.num(e.z)
            if x and y and z then
                rp.sx, rp.sy, rp.sz = x, y, z
                rp.shx, rp.shy = Net.num(e.a) or rp.shx, Net.num(e.b) or rp.shy
                rp.svx, rp.svy, rp.svz = Net.num(e.u) or 0, Net.num(e.w) or 0, Net.num(e.v) or 0
                rp.predict = PREDICT_MAX
                if rp.state == "mounted" then
                    rp.motion = type(e.m) == "string" and e.m or rp.motion
                    rp.flap = Net.num(e.f) or rp.flap
                end
                if not rp.placed then
                    rp.x, rp.y, rp.z, rp.hx, rp.hy = x, y, z, rp.shx, rp.shy
                    rp.placed = true
                end
            end
        end
    end
    if seatMoved and ride() then ride().onSeat(rp) end
end

-- Dragon monté par un autre joueur : on garde les 3 derniers états, datés à leur arrivée.
local function applyRide(args, now)
    local id = Net.id(args.i)
    if not id or NC.gone[id] then return end
    local rp = DBL.view[key(id)] or newCopy(id)
    if isMine(rp) then return end
    -- pas de cavalier connu : message parti juste avant la descente (et arrivé après) ; on l'ignore
    if rp.r == nil then return end
    local q = Net.num(args.q)
    if not q or q <= rp.rq then return end
    local x, y, z = Net.num(args.x), Net.num(args.y), Net.num(args.z)
    if not (x and y and z) then return end
    rp.rq = q
    rp.seenMs = now
    rp.state = "mounted"
    rp.motion = type(args.m) == "string" and args.m or "fly"
    rp.flap = Net.num(args.f) or 1
    if type(args.ro) == "string" then rp.robe = args.ro end
    rp.ground = Net.num(args.g) or rp.ground
    local s = { t = now, x = x, y = y, z = z, hx = Net.num(args.a) or rp.hx, hy = Net.num(args.b) or rp.hy,
                vx = Net.num(args.u) or 0, vy = Net.num(args.w) or 0 }
    rp.snaps = rp.snaps or {}
    table.insert(rp.snaps, s)
    while #rp.snaps > 3 do table.remove(rp.snaps, 1) end
    if not rp.placed then
        rp.x, rp.y, rp.z, rp.hx, rp.hy = x, y, z, s.hx, s.hy
        rp.placed = true
    end
end

local function normalize(rp)
    local l = math.sqrt(rp.hx * rp.hx + rp.hy * rp.hy)
    if l > 1e-6 then rp.hx, rp.hy = rp.hx / l, rp.hy / l else rp.hx, rp.hy = 1, 0 end
end

-- Dragon monté par un autre : position d'il y a 150 ms entre deux états, ou prolongée 0,5 s au plus.
local function interpolate(rp, now)
    local list = rp.snaps
    local t = now - INTERP_DELAY
    local a, b = nil, nil
    for i = 1, #list - 1 do
        if list[i].t <= t and t <= list[i + 1].t then a, b = list[i], list[i + 1] end
    end
    if a and b then
        local k = (b.t > a.t) and (t - a.t) / (b.t - a.t) or 1
        rp.x = a.x + (b.x - a.x) * k
        rp.y = a.y + (b.y - a.y) * k
        rp.z = a.z + (b.z - a.z) * k
        rp.hx = a.hx + (b.hx - a.hx) * k
        rp.hy = a.hy + (b.hy - a.hy) * k
        rp.vx, rp.vy = b.vx, b.vy
        rp.vz = (b.t > a.t) and (b.z - a.z) * 1000 / (b.t - a.t) or 0
    else
        local last = list[#list]
        if t < list[1].t then last = list[1] end
        local ahead = math.max(0, math.min(PREDICT_MAX, (t - last.t) / 1000))
        rp.x = last.x + last.vx * ahead
        rp.y = last.y + last.vy * ahead
        rp.z = last.z
        rp.hx, rp.hy = last.hx, last.hy
        rp.vx, rp.vy, rp.vz = last.vx, last.vy, 0
    end
    normalize(rp)
end

-- Dragon du serveur : la copie avance comme lui (prolongation), puis rattrape l'écart en CATCH_UP secondes.
local function predict(rp, dt)
    rp.vx, rp.vy, rp.vz = 0, 0, 0
    if rp.predict > 0 then
        local step = math.min(dt, rp.predict)
        rp.predict = rp.predict - step
        local mx, my, mz = rp.svx * step, rp.svy * step, rp.svz * step
        local lowest = (rp.ground or 0) + DBL.saddleLevels(rp)       -- jamais sous le sol en descendant
        rp.sx, rp.sy, rp.sz = rp.sx + mx, rp.sy + my, math.max(math.min(rp.sz, lowest), rp.sz + mz)
        rp.x, rp.y, rp.z = rp.x + mx, rp.y + my, math.max(math.min(rp.z, lowest), rp.z + mz)
        rp.vx, rp.vy, rp.vz = rp.svx, rp.svy, rp.svz
    end
    if DBL.dist2(rp.x, rp.y, rp.sx, rp.sy) > SNAP_DIST or math.abs(rp.z - rp.sz) > SNAP_DIST then
        rp.x, rp.y, rp.z = rp.sx, rp.sy, rp.sz
        rp.hx, rp.hy = rp.shx, rp.shy
    else
        local k = math.min(1, dt / CATCH_UP)
        rp.x = rp.x + (rp.sx - rp.x) * k
        rp.y = rp.y + (rp.sy - rp.y) * k
        rp.z = rp.z + (rp.sz - rp.z) * k
        if math.abs(rp.z - rp.sz) < 0.001 then rp.z = rp.sz end
        rp.hx = rp.hx + (rp.shx - rp.hx) * k
        rp.hy = rp.hy + (rp.shy - rp.hy) * k
    end
    normalize(rp)
end

-- ---------------------------------------------------------------- messages
local H = {}

function H.snap(args)
    local now = getTimestampMs()
    local q = Net.num(args.q) or 0
    local n = 0
    if type(args.d) == "table" then
        for _, e in ipairs(args.d) do
            if type(e) == "table" then applyState(e, q, now); n = n + 1 end
        end
    end
    NC.heard = true
    DBL.log(string.format("snap received: %d dragon(s)", n))
end

function H.st(args)
    local now = getTimestampMs()
    local q = Net.num(args.q) or 0
    if type(args.d) == "table" then
        for _, e in ipairs(args.d) do
            if type(e) == "table" then applyState(e, q, now) end
        end
    end
    -- (0.7.2) pas NC.heard : ces états arrivent à tous les joueurs, même pendant « Cliquez pour commencer », avant
    -- que ce jeu ait dit bonjour. Seul « snap », la réponse à « hello », arrête les essais (NC.onTick).
end

function H.rs(args)
    applyRide(args, getTimestampMs())
end

-- Sièges. En solo, le serveur a déjà écrit d.r et d.p dans le vrai dragon (le même que celui affiché).
function H.seat(args)
    local id = Net.id(args.i)
    if not id then return end
    local d
    if DBL.mode() == "sp" then
        d = DBL.getDragon(id)
    else
        d = DBL.view[key(id)]
        if not d or not applySeat(d, Net.num(args.r), Net.num(args.p), Net.num(args.n)) then return end
    end
    if d and ride() then ride().onSeat(d) end
end

-- Réponse du serveur à une demande : texte au-dessus du joueur (bon, neutre ou mauvais).
-- 0.10.16 : la rive trouvée par le serveur pour ce joueur, sur l'eau sans rive vue ici (DBL_Ride.lua, Ride.askShore)
function H.shore(args)
    local x, y = Net.num(args.x), Net.num(args.y)
    if not x or not y or not ride() then return end
    ride().onShore(DBL.me(), x, y)
end

function H.res(args)
    local player = DBL.me()
    if not player then return end
    local text = type(args.w) == "string" and getText(args.w) or nil
    if text then
        if args.k == true then
            HaloTextHelper.addGoodText(player, text)
        elseif args.n == true then
            HaloTextHelper.addText(player, text)
        else
            HaloTextHelper.addBadText(player, text)
        end
    end
    DBL.log(string.format("server answer to %s: %s (%s)", tostring(args.c),
        (args.k == true and "ok") or (args.n == true and "info") or "refused", tostring(args.w)))
    if ride() and ride().onAnswer then ride().onAnswer(args.c, args.k == true) end
end

-- Événements des dragons : sons, animation d'attaque, textes.
function H.ev(args)
    local e = args.e
    local x, y, z = Net.num(args.x), Net.num(args.y), Net.num(args.z)
    if type(e) ~= "string" or not (x and y and z) then return end
    local d = DBL.viewDragon(Net.id(args.i))
    local player = DBL.me()
    if e == "growl" or e == "land" then
        DBL.playAt("DBL_Growl", x, y, z)
    elseif e == "roar" then
        DBL.playAt("DBL_Roar", x, y, z)
    elseif e == "dive" then
        DBL.playAt("DBL_Roar", x, y, z)
        if player and args.t ~= nil and args.t == DBL.netId(player) then
            HaloTextHelper.addBadText(player, getText("IGUI_DBL_DragonDives"))
        end
    elseif e == "call" then
        DBL.playAt("DBL_Call", x, y, z)
    elseif e == "attack" then
        -- un autre joueur est attaqué (la victime reçoit « struck ») : on voit l'attaque et on l'entend
        if d and DBL.World then DBL.World.playOnce(d, "attack") end
        if args.k == "claw" then
            DBL.playAt("DBL_Claw", x, y, z)
        elseif args.k == "fire" and d and DBL.Fire then
            local victim = DBL.playerByNetId(Net.num(args.t))
            DBL.Fire.breath(d, x, y, math.floor(z), 1.0, { attack = true, target = victim })
        end
    end
end

-- États longs où le jeu ne joue pas un renversement (pas de to_bumped.xml dans media/actiongroups/player/<état>, jeu 42.23) :
-- il attend, et le personnage tombe bien plus tard, sans raison. Assis, couché, au sport, à la corde ou à l'échelle, occupé
-- d'un animal, en chute, en voiture (0.10.26). Sous une voile de Knox Parachute, il tomberait en plein ciel. On pêche aussi
-- assis par terre : l'état est alors « fishing », et la pêche finie ramène assis (fishing/to_sitonground-sitting.xml).
local NO_FALL = { "^siton", "^onbed", "^fitness", "^climb", "animal$", "^falling" }
local function canFall(player)
    if player:getVehicle() or player:isSitOnGround() then return false end
    if DBL.Sim.underCanopy(player) then return false end
    local state = string.lower(tostring(player:getCurrentActionContextStateName()))
    for _, pattern in ipairs(NO_FALL) do
        if string.find(state, pattern) then return false end
    end
    return true
end

-- Ce joueur est blessé par un dragon (blessures déjà posées par le serveur) : renversement, son, texte,
-- jet de flammes qui le suit.
function H.struck(args)
    local player = DBL.me()
    if not player or player:isDead() then return end
    local d = DBL.viewDragon(Net.id(args.i))
    if d and DBL.World then DBL.World.playOnce(d, "attack") end
    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local parts = (type(args.p) == "table") and table.concat(args.p, ", ") or ""
    -- 0.10.26 : un dormeur se réveille, comme le jeu réveille celui qu'un zombie attaque (il ne le fait seul que sous 10 de
    -- santé : on pouvait finir la nuit presque mort, écran noir)
    if player:isAsleep() then player:forceAwake() end
    if args.k == "claw" then
        -- la pêche s'arrête ; debout, le personnage tombe aussitôt
        if player:getCurrentActionContextStateName() == "fishing" then player:setVariable("FishingFinished", true) end
        if canFall(player) then
            player:setBumpType("stagger")
            player:setVariable("BumpDone", false)
            player:setVariable("BumpFall", true)
            player:setVariable("BumpFallType", "pushedFront")
        end
        DBL.playAt("DBL_Claw", px, py, pz)
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_Clawed"))
    else
        -- jet de flammes de la gueule sur le personnage (suivi), sons compris : DBL_Fire.lua
        if d and DBL.Fire then
            DBL.Fire.breath(d, px, py, math.floor(pz), 1.0, { attack = true, target = player })
        end
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_Burned"))
    end
    DBL.log(string.format("struck by dragon #%s: %s on %s", tostring(args.i), tostring(args.k), parts))
end

-- Les zombies choisis par le serveur pour un souffle (leurs numéros en ligne) : CE jeu enflamme ceux qu'il
-- contrôle (un zombie qui n'est pas à lui serait éteint au paquet suivant de son propriétaire, recherche
-- 07 § 2.2). Multijoueur seulement (en solo, le serveur, sur cette machine, les a déjà enflammés).
function NC.igniteIds(ids)
    if DBL.mode() ~= "client" or type(ids) ~= "table" then return 0 end
    local want, any = {}, false
    for _, v in ipairs(ids) do
        local n = Net.num(v)
        if n then want[n] = true; any = true end
    end
    if not any then return 0 end
    local cell = getCell()
    if not cell then return 0 end
    local list = cell:getZombieList()
    local n = 0
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        -- pz-modkit: ignore remote-zombie -- multijoueur seulement (DBL.mode() == "client", plus haut)
        if z and not z:isDead() and want[z:getOnlineID()] and not z:isRemoteZombie() then
            Dragon.ignite(z)
            n = n + 1
        end
    end
    return n
end

-- 0.5 : un dragon (lien >= 80) griffe un zombie collé à son cavalier posé ; le serveur l'a choisi, le jeu qui le
-- contrôle le tue (comme les zombies du souffle). Le son et l'animation arrivent par « ev ».
function H.claw(args)
    if DBL.mode() ~= "client" then return end
    local id = Net.num(args.z)
    local cell = getCell()
    if not id or not cell then return end
    local list = cell:getZombieList()
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z and z:getOnlineID() == id then
            if z:isDead() then
                DBL.log("claw: zombie " .. tostring(id) .. " already dead here (dragon #" .. tostring(args.i) .. ")")
            elseif z:isRemoteZombie() then   -- pz-modkit: ignore remote-zombie -- multijoueur seulement (DBL.mode())
                DBL.log("claw: zombie " .. tostring(id) .. " is controlled by another player: left to them (dragon #"
                    .. tostring(args.i) .. ")")
            else
                local ok = pcall(function() z:Kill(nil) end)
                if not ok then pcall(function() z:setHealth(0) end) end
                DBL.log("claw: zombie " .. tostring(id) .. " killed here (we control it ; dragon #" .. tostring(args.i)
                    .. ", Kill " .. (ok and "ok" or "failed: setHealth(0)") .. ", dead now: " .. tostring(z:isDead()) .. ")")
            end
            return
        end
    end
    DBL.log("claw: zombie " .. tostring(id) .. " not loaded here (dragon #" .. tostring(args.i) .. ")")
end

-- Souffle d'un autre cavalier : flammes, lumières, sons, et les zombies choisis par le serveur que CE jeu contrôle.
function H.breathFx(args)
    -- d'abord les zombies : ils n'ont pas besoin de la copie du dragon, oubliée après FORGET_MS sans nouvelles (serveur figé)
    -- et pas encore revenue si ce message arrive avant l'état suivant ; la charge, elle, est déjà partie
    local burned = NC.igniteIds(args.zs)
    local d = DBL.viewDragon(Net.id(args.i))
    local x, y, z, reach = Net.num(args.x), Net.num(args.y), Net.num(args.z), Net.num(args.r)
    if not (d and x and y and z and reach) then return end
    if args.ck == true then
        -- (0.9.0) souffle « outil » du dragon posé (cokerie, ou un autre mod) : jet court et bas, droit, sans feu au sol
        if DBL.Fire then DBL.Fire.breath(d, x, y, z, 0.8, { groundFires = false, sweep = 0, cone = 0.6, follow = false }) end
        return
    end
    if DBL.Fire then DBL.Fire.breath(d, x, y, z, 1.2, {}) end
    DBL.logEvery("breathFx", 2000, string.format("breathFx from dragon #%d: %d own zombie(s) set on fire", d.id, burned))
end

-- Réponse du serveur à NOTRE souffle (DBL_Ride.lua).
function H.bres(args)
    if ride() and ride().onBreathResult then ride().onBreathResult(args) end
end

-- Description de notre dragon (multijoueur) : nom, endurance, épuisé, charges. Numéro q : un message plus
-- ancien que le dernier reçu est ignoré.
function H.dst(args)
    local id = Net.id(args.i)
    if not id or NC.gone[id] then return end    -- parti avant « gone » et arrivé après : la fiche d'un dragon mort reviendrait
    local q = Net.num(args.q) or 0
    local m = NC.mine
    if m and m.id == id and q <= (m.q or -1) then return end
    if not m or m.id ~= id then
        m = { id = id }
        NC.mine = m
    end
    m.q = q
    if ride() then ride().predicted = nil end   -- le vrai nombre de charges est arrivé
    m.nameId = Net.num(args.nk)
    m.name = type(args.nm) == "string" and args.nm or nil
    m.stamina = Net.num(args.st) or m.stamina or 1
    m.tired = args.ti == true
    m.charges = Net.num(args.ch) or m.charges or 0
    m.chargesMax = Net.num(args.cx) or m.chargesMax
    if type(args.ro) == "string" then m.robe = args.ro end
    -- besoins (0.5, DBL_Needs.lua) : seulement pour le propriétaire ; bond est ici un nombre (le lien du propriétaire)
    if args.bd ~= nil then
        m.bond = Net.num(args.bd) or m.bond
        m.hunger = Net.num(args.hu) or m.hunger
        m.health = Net.num(args.he) or m.health
        m.stress = Net.num(args.sr) or m.stress
        m.nervous = args.nv == true
        m.fled = args.fl == true
        m.petAt = Net.num(args.pa)
        m.fledUntil = Net.num(args.fu)
        m.healAt = Net.num(args.ha)         -- (0.9.0) dernier soin qui guérit, dernière fumée (DBL_Crafts.lua)
        m.calmAt = Net.num(args.ca)
        -- les états calculés par le serveur (relecture 0.5, point 7) : DBL_Needs les lit avant de recomparer
        local sf = type(args.sf) == "table" and args.sf or {}
        m.srv = { hungry = sf.hungry == true, starving = sf.starving == true, hurt = sf.hurt == true,
                  restless = sf.restless == true, canFly = sf.canFly ~= false, canBreathe = sf.canBreathe ~= false }
    end
    DBL.logEvery("dst", 5000, string.format("own dragon #%d: stamina %.0f/100%s, %d/%d charge(s)", id, m.stamina * 100,
        m.tired and " (exhausted)" or "", m.charges, m.chargesMax or 0))
end

function NC.handle(cmd, args)
    local h = H[cmd]
    if not h or type(args) ~= "table" then return end
    local ok, err = pcall(h, args)
    if not ok then DBL.logError("client" .. tostring(cmd), "client: error in " .. tostring(cmd) .. ": " .. tostring(err)) end
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= DBL.NET then return end
    NC.handle(command, args)
end)

-- ---------------------------------------------------------------- bonjour au serveur
-- À la création du joueur (multijoueur) : le serveur répond par « snap » et libère tout siège encore à
-- notre nom (on revient : on n'est sur aucun dragon).
-- 0.7.2 : le premier « hello » part au premier tick du jeu (NC.onTick), plus à la création du joueur. Envoyé là, il
-- arrivait avant que le serveur connaisse notre personnage et se perdait : 5 connexions sur 5 à l'essai local du
-- 05/12/2026, l'état des dragons n'arrivait qu'au 2e essai, 5 s plus tard. Le « beaconHello » de Knox Visitor, envoyé
-- au premier tick, passait chaque fois. Les essais s'arrêtent au seul « snap » : les états « st » arrivent déjà pendant
-- l'écran « Cliquez pour commencer », avant le premier tick (le même essai, avec la 1re version de cette correction :
-- aucun « hello » envoyé, ni chez J1 ni chez J2).
function NC.hello()
    -- en solo, le serveur est sur cette machine : il crée au besoin le dragon du dragonnier (sans « snap »)
    if DBL.mode() == "sp" then
        DBL.toServer("hello", { v = DBL.VERSION })
        return
    end
    if DBL.mode() ~= "client" then return end
    NC.heard = false
    NC.helloTries = 0
    NC.helloAt = getTimestampMs()   -- dû dès le premier tick (l'horloge de chaque machine est la sienne)
end

-- ---------------------------------------------------------------- à chaque image (multijoueur)
local lastMs = nil
function NC.onTick()
    if DBL.mode() ~= "client" then return end
    local now = getTimestampMs()
    local dt = lastMs and (now - lastMs) / 1000 or 0
    lastMs = now
    -- bonjour au serveur, puis de nouveau tant qu'il n'a rien répondu (un message est fiable, mais le serveur
    -- pouvait ne pas encore connaître notre personnage)
    if NC.helloAt and now >= NC.helloAt and DBL.me() then
        if NC.heard or NC.helloTries >= HELLO_TRIES then
            NC.helloAt = nil
        else
            NC.helloTries = NC.helloTries + 1
            NC.helloAt = now + HELLO_EVERY
            DBL.toServer("hello", { v = DBL.VERSION })
            if NC.helloTries == 1 then
                DBL.log("hello sent to the server")
            else
                DBL.log("hello sent again (no answer yet), try " .. NC.helloTries)
            end
        end
    end
    if dt <= 0 then return end
    dt = math.min(dt, 0.25)
    local player = DBL.me()
    local forget = {}
    for _, rp in pairs(DBL.view) do
        if rp.placed and not isMine(rp) then
            if rp.state == "mounted" and rp.snaps and #rp.snaps > 0 then
                interpolate(rp, now)
            else
                predict(rp, dt)
            end
        end
        -- sans nouvelles depuis 5 s : retiré (après la boucle : on ne retire rien pendant un parcours). Le serveur
        -- envoie 4 fois par seconde l'état des dragons à moins de 200 cases de nous : une copie sans nouvelles est
        -- celle d'un dragon parti loin (par exemple rentré à un nid lointain : sinon elle resterait figée en l'air,
        -- relecture 0.4, point 2). Jamais celle du dragon où ce joueur est assis (cavalier ou passager).
        local seated = isMine(rp) or (ride() ~= nil and ride().passengerOf == rp.id)
        if player and not seated and now - rp.seenMs > FORGET_MS then
            table.insert(forget, rp.id)
        end
    end
    for _, id in ipairs(forget) do removeCopy(id) end
end

Events.OnTick.Add(NC.onTick)
