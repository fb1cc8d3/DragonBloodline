-- Le banc multijoueur : horloge commune, un serveur et des clients (process.lua) reliés par le faux réseau
-- (net.lua), commandes des joueurs (touches, marche, pilote), sondes, vérifications et contexte d'échec.
local Strict = require("strict")
local U = require("util")
local W = require("world")
local Net = require("net")
local Stubs = require("pz_stubs")
local Process = require("process")

local H = {}
H.__index = H

local floor = math.floor

function H.new(opts)
    local self = setmetatable({}, H)
    self.now = 0                         -- ms
    self.seed = opts.seed or 1
    self.game = opts.game or 23          -- version mineure du jeu simulée (42.23 par défaut ; 42.22 : --game 42.22)
    self.verbose = opts.verbose
    self.modRoot = opts.modRoot
    self.overrides = opts.overrides or {}
    self.patches = opts.patches or {}
    Strict.missing, Strict.writes = {}, {}          -- un banc neuf ne reprend pas les erreurs d'un autre
    self.procs, self.clients = {}, {}
    self.clientByUser = {}
    self.sandbox = opts.sandbox or {}
    self.serverOptions = { NoFire = false, PauseEmpty = true, AntiCheatNoClip = 4, AntiCheatSpeed = 2 }
    self.screenScale = 24                -- pixels par case (zoom arrière : environ 50 cases visibles)
    self.loadChunks = 8                  -- morceaux de 8 cases chargés autour d'un joueur (64 cases)
    self.relevance = 64                  -- positions relayées aux joueurs à moins de 64 cases
    self.soundRange = 70                 -- playSound relayé à moins de 70 cases (R3 §4.1)
    self.worldHours0 = 100
    -- Écran « Cliquez pour commencer » (multijoueur, jeu 42.22) : après OnCreatePlayer, le jeu attend un clic. Les
    -- messages du serveur arrivent déjà (OnServerCommand), mais OnTick ne tourne pas encore (essai réel du 05/12/2026 :
    -- l'état des dragons était reçu avant le premier tick). 0,5 s par défaut (les scénarios comptent leurs secondes).
    self.clickWait = opts.clickWait or 500
    self.frameProbes, self.serverProbes = {}, {}
    self.errors, self.errSeen = {}, 0
    self.caught = {}                     -- (0.6) erreurs rattrapées par le mod (DBL.logError)
    self.missSeen, self.writeSeen = 0, 0
    self.violations, self.startFireCalls, self.serverFires, self.fireLog = {}, {}, {}, {}
    self.noises, self.fallDamage, self.speedViolations = {}, {}, {}
    self.xpLog = {}                      -- XP donnée par le serveur (addXp), dans l'ordre
    self.xpLost = {}                     -- addXp appelé pour un joueur pas « dans le monde » (XP perdue)
    self.syntaxProblems = {}
    self.netKey = 0
    self.world = W.new(self)
    self.net = Net.new(self, { seed = self.seed, latency = opts.latency, jitter = opts.jitter, shuffle = opts.shuffle })
    return self
end

function H:worldHours() return self.worldHours0 + self.now / 1000 / 150 end   -- 1 h de jeu = 150 s

-- Modèles 3D déclarés par le mod (scripts « model » de scripts/DragonBloodline/DBL_Models3D.txt) : un nom inconnu
-- ferait dessiner l'icône de l'objet (Render3DItem). nil si le mod n'a pas ce fichier (mods de l'autotest).
function H:modelScripts()
    if self._models == nil then
        self._models = false
        -- DBL_Models3D.txt et DBL_Models3D_<forme>.txt (0.4.3) ; chaque maillage et chaque texture cités doivent exister
        local sdir = self.modRoot .. "/../scripts/DragonBloodline/"
        local f = io.open(sdir .. "DBL_Models3D.txt")
        if f then
            f:close()
            local t = {}
            local ls = io.popen('ls -1 "' .. sdir .. '"')
            for fn in ls:lines() do
                if fn:match("^DBL_Models3D.*%.txt$") then
                    local g = assert(io.open(sdir .. fn))
                    local text = g:read("a")
                    g:close()
                    for name, body in text:gmatch("\n%s*model%s+([%w_]+)%s*(%b{})") do
                        local mesh, texture = body:match("mesh%s*=%s*([^,%s]+)"), body:match("texture%s*=%s*([^,%s]+)")
                        local m = io.open(self.modRoot .. "/../models_X/" .. tostring(mesh) .. ".glb")
                        assert(m, fn .. " : maillage introuvable " .. tostring(mesh))
                        m:close()
                        local x = io.open(self.modRoot .. "/../textures/" .. tostring(texture) .. ".png")
                        assert(x, fn .. " : texture introuvable " .. tostring(texture))
                        x:close()
                        t["DragonBloodline." .. name] = true
                    end
                end
            end
            ls:close()
            self._models = t
        end
    end
    return self._models or nil
end
function H:sec() return self.now / 1000 end

-- ---------------------------------------------------------------- échecs
local FAIL = {}
function H:fail(msg, ctx)
    error(setmetatable({ msg = msg, ctx = ctx }, FAIL), 0)
end
function H.isFailure(e) return getmetatable(e) == FAIL end
function H:fatal(msg) self:fail(msg) end
function H:check(cond, msg, ctx) if not cond then self:fail(msg, ctx) end end

-- Erreurs Lua du mod, stubs manquants, écritures sur des objets du jeu, anomalies de dessin.
function H:health()
    if #self.errors > self.errSeen then
        local e = self.errors[self.errSeen + 1]
        self.errSeen = #self.errors
        self:fail(string.format("erreur Lua dans le processus %s (%s) à %.2f s :\n%s", e.proc, e.what, e.t / 1000, e.msg))
    end
    if #Strict.missing > self.missSeen then
        local m = Strict.missing[self.missSeen + 1]
        self.missSeen = #Strict.missing
        self:fail(m)
    end
    if #Strict.writes > self.writeSeen then
        local m = Strict.writes[self.writeSeen + 1]
        self.writeSeen = #Strict.writes
        self:fail(m)
    end
    if #self.caught > (self.caughtSeen or 0) then
        local c = self.caught[(self.caughtSeen or 0) + 1]
        self.caughtSeen = #self.caught
        self:fail(string.format("erreur rattrapée par le mod chez %s à %.2f s : %s", c.proc, c.t / 1000, c.msg))
    end
    for _, p in ipairs(self.procs) do
        if #p.anomalies > (p.anomSeen or 0) then
            local a = p.anomalies[(p.anomSeen or 0) + 1]
            p.anomSeen = #p.anomalies
            self:fail("dessin incorrect chez " .. p.name .. " : " .. a)
        end
    end
end

function H:violation(proc, msg)
    table.insert(self.violations, { t = self.now, proc = proc.name, msg = msg })
end

-- ---------------------------------------------------------------- processus
function H:startServer()
    local s = Process.new(self, "S", "server", { clockOffset = 0 })
    self.server = s
    table.insert(self.procs, s)
    s.nextAt = 100
    s:loadDir("shared")
    s.listedClientFiles = U.listLua(self.modRoot .. "/client")    -- listés pour la somme de contrôle, pas exécutés
    s:loadDir("server")
    s:fire("OnGameBoot")
    s:fire("OnInitGlobalModData", true)
    s:fire("OnServerStarted")
    s:fire("OnGameTimeLoaded")
    self:health()
    return s
end

local CLOCKS = { A = 1234, B = -2345, C = 3456 }   -- horloges des machines pas communes (R1 §5.4)
local PHASE = { A = 5, B = 16, C = 27 }

-- spec : { id, user, x, y, z, trait, coopHost, md } (md : données du joueur gardées par le serveur, rendues au retour)
function H:connect(name, spec)
    local p = Process.new(self, name, "client", { clockOffset = CLOCKS[name] or (#self.clients * 777) })
    p.connected = true
    p.coopHost = spec.coopHost
    p.spec = spec
    local lp = Stubs.newPlayer(p, spec, "local")
    p.localPlayer = lp
    p.players[spec.id] = lp
    table.insert(self.procs, p)
    table.insert(self.clients, p)
    self.clientByUser[spec.user] = p
    -- la copie du serveur (traits appliqués sur le serveur, R1 §4)
    local sp = Stubs.newPlayer(self.server, spec, "server")
    sp._speedGraceUntil = self.now + 15000
    self.server.players[spec.id] = sp
    -- copies des autres joueurs chez le nouveau, et du nouveau chez les autres
    for _, c in ipairs(self.clients) do
        if c ~= p and c.connected then
            local o = c.localPlayer
            local r = Stubs.newPlayer(p, { id = o._id, user = o._user, x = o._x, y = o._y, z = floor(o._z) }, "remote")
            r._sit = o._sit
            r._inWorld = p.cell:getGridSquare(o._x, o._y, floor(o._z)) ~= nil
            p.players[o._id] = r
            local r2 = Stubs.newPlayer(c, spec, "remote")
            r2._inWorld = c.cell:getGridSquare(spec.x, spec.y, floor(spec.z or 0)) ~= nil
            c.players[spec.id] = r2
        end
    end
    -- chargement du Lua du client puis début de partie
    p:loadDir("shared")
    p:loadDir("client")
    p:fire("OnGameBoot")
    p:loadDir("server")
    p:fire("OnInitGlobalModData", false)
    -- Essai réel du 05/12/2026 (jeu 42.22, serveur dédié local) : une commande envoyée pendant OnCreatePlayer
    -- n'arrive jamais au serveur (le « hello » de Dragon Bloodline 0.7.1, perdu 5 fois sur 5). Sonde du 08/12/2026
    -- (42.22.2, deux arrivées et un retour) : ni une commande ni transmitModData envoyées pendant OnGameStart ou
    -- OnCreatePlayer ; tout ce qui part du premier OnTick arrive. Le banc les perd aussi (pz_stubs.lua).
    p.creatingPlayer = true
    p:fire("OnGameStart")
    p:fire("OnCreatePlayer", 0, lp)
    p.creatingPlayer = nil
    p.nextAt = self.now + (PHASE[name] or 10)
    p.startAt = self.now + self.clickWait   -- « Cliquez pour commencer » (voir H.new)
    self:health()
    return p
end

function H:disconnect(p)
    p.connected = false
    p.disconnectedAt = self.now
    self.net:dropFrom(p)
    p.inbox = {}
    p.xpInbox = {}
    local id = p.localPlayer._id
    local sp = self.server.players[id]
    if sp then sp._gone = true; self.server.players[id] = nil end
    for _, c in ipairs(self.clients) do
        if c ~= p and c.connected then
            local r = c.players[id]
            if r then r._gone = true; r._inWorld = false; c.players[id] = nil end
        end
    end
    self.clientByUser[p.localPlayer._user] = nil
end

-- Le jeu de p se fige (processus arrêté, réseau coupé) : plus rien n'en part ni n'y arrive, mais le serveur garde
-- le joueur jusqu'à H:disconnect. Vu en jeu (42.23.0, banc de pz-modkit, 18/12/2026) : « Disconnected player »
-- n'arrive au serveur qu'une dizaine de secondes après l'arrêt du jeu ; Dragon Bloodline avait déjà libéré le siège
-- du cavalier muet (« no ride message for 9 s »).
function H:hang(p)
    p.connected = false
    p.hung = true
    self.net:dropFrom(p)
    p.inbox = {}
end

function H:serverPaused()
    if not self.serverOptions.PauseEmpty then return false end
    for _, c in ipairs(self.clients) do if c.connected then return false end end
    return true
end

function H:clientOf(serverPlayer)
    local c = self.clientByUser[serverPlayer._user]
    if c and c.connected then return c end
    return nil
end

function H:serverPlayerOfBodyDamage(bd)
    for _, p in pairs(self.server.players) do if p._bd == bd then return p end end
    return nil
end

-- ---------------------------------------------------------------- horloge
function H:run(seconds)
    local target = self.now + seconds * 1000
    while true do
        local best
        for _, p in ipairs(self.procs) do
            if p.connected and (not best or p.nextAt < best.nextAt) then best = p end
        end
        if not best or best.nextAt > target then self.now = target; break end
        self.now = best.nextAt
        best:tick()
        if best.isServer then best.nextAt = best.nextAt + best.period
        else best.nextAt = best.nextAt + best.period + (best.rng.float() - 0.5) * 4 end
        self:health()
    end
end

-- Avance jusqu'à ce que pred() soit vrai (vérifié toutes les 50 ms) ; renvoie true, ou false après maxSec.
function H:runUntil(pred, maxSec, step)
    local t0 = self.now
    step = step or 0.05
    while self.now - t0 < maxSec * 1000 do
        if pred() then return true end
        self:run(step)
    end
    return pred() and true or false
end

-- ---------------------------------------------------------------- commandes des joueurs
function H:press(p, key)
    p:fire("OnKeyStartPressed", key)
    p:fire("OnKeyPressed", key)
    self:health()
end

function H:keys(p, list, on)
    for _, k in ipairs(list) do p.keys[k] = on and true or nil end
end
function H:releaseAll(p) p.keys = {} end

function H:walk(p, x, y, speed) p.localPlayer._walk = { x = x, y = y, speed = speed or 3 } end
function H:walkTo(p, x, y, maxSec)
    self:walk(p, x, y)
    return self:runUntil(function() return p.localPlayer._walk == nil end, maxSec or 30)
end

-- Téléportation par le banc (comme une téléportation d'administrateur : limiteur de vitesse remis à zéro).
function H:teleport(p, x, y, z)
    local lp = p.localPlayer
    lp._x, lp._y, lp._z = x, y, z or 0
    lp._lx, lp._ly, lp._lz = x, y, z or 0
    local sp = self.server.players[lp._id]
    if sp then sp._speedGraceUntil = self.now + 15000; sp._sw = nil end
end

function H:setVehicle(p, on)
    local lp = p.localPlayer
    local v = on and Stubs.Vehicle.new({ _proc = p, _x = lp._x, _y = lp._y, _id = lp._id }) or nil
    lp._vehicle = v
    local sp = self.server.players[lp._id]
    if sp then sp._vehicle = on and Stubs.Vehicle.new({ _proc = self.server, _x = lp._x, _y = lp._y, _id = lp._id }) or nil end
    for _, c in ipairs(self.clients) do
        local r = c ~= p and c.players[lp._id]
        if r then r._vehicle = on and Stubs.Vehicle.new({ _proc = c, _x = lp._x, _y = lp._y, _id = lp._id }) or nil end
    end
end

-- Pilote : avant chaque tic du client, choisit les touches de déplacement (les 8 directions du jeu) et
-- monter / descendre pour aller vers t = { x, y, z, tol }. Touches du jeu : avant = (-1,-1), arrière =
-- (1,1), gauche = (-1,1), droite = (1,-1) (vers le haut de l'écran = nord-ouest).
local COMBOS = {
    { k = { 17 }, x = -1, y = -1 }, { k = { 31 }, x = 1, y = 1 }, { k = { 30 }, x = -1, y = 1 },
    { k = { 32 }, x = 1, y = -1 }, { k = { 17, 32 }, x = 0, y = -1 }, { k = { 31, 30 }, x = 0, y = 1 },
    { k = { 31, 32 }, x = 1, y = 0 }, { k = { 17, 30 }, x = -1, y = 0 },
}
for _, c in ipairs(COMBOS) do local l = math.sqrt(c.x * c.x + c.y * c.y); c.x, c.y = c.x / l, c.y / l end

function H:pilot(p, t)
    p.pilotTarget = t
    if not p.pilotHook then
        p.pilotHook = function(proc)
            local tg = proc.pilotTarget
            if not tg then return end
            local lp = proc.localPlayer
            for _, k in ipairs({ 17, 31, 30, 32, 200, 208 }) do proc.keys[k] = nil end
            if tg.x then
                local dx, dy = tg.x - lp._x, tg.y - lp._y
                local d = math.sqrt(dx * dx + dy * dy)
                if d > (tg.coast or 2.5) then
                    local best, bd = nil, -2
                    for _, c in ipairs(COMBOS) do
                        local dot = (dx * c.x + dy * c.y) / d
                        if dot > bd then best, bd = c, dot end
                    end
                    for _, k in ipairs(best.k) do proc.keys[k] = true end
                end
            end
            if tg.z then
                if lp._z < tg.z - 0.25 then proc.keys[200] = true
                elseif lp._z > tg.z + 0.25 then proc.keys[208] = true end
            end
            if tg.down then proc.keys[208] = true end
        end
        table.insert(p.preTick, p.pilotHook)
    end
end
function H:stopPilot(p)
    p.pilotTarget = nil
    for _, k in ipairs({ 17, 31, 30, 32, 200, 208 }) do p.keys[k] = nil end
end
function H:pilotTo(p, t, maxSec)
    self:pilot(p, t)
    local ok = self:runUntil(function()
        local lp = p.localPlayer
        local okxy = not t.x or U.dist2(lp._x, lp._y, t.x, t.y) <= (t.tol or 2.5)
        local okz = not t.z or math.abs(lp._z - t.z) <= 0.35
        return okxy and okz
    end, maxSec or 20)
    return ok
end

function H:onFrame(f) table.insert(self.frameProbes, f); return f end
function H:onServerTick(f) table.insert(self.serverProbes, f); return f end
function H:removeProbe(f)
    for _, l in ipairs({ self.frameProbes, self.serverProbes }) do
        for i = #l, 1, -1 do if l[i] == f then table.remove(l, i) end end
    end
end

function H:setSandbox(k, v)
    self.sandbox[k] = v
    for _, p in ipairs(self.procs) do p.sandbox[k] = v end
end

-- Le serveur coupe le noclip du client (ExtraInfoPacket : /noclip, changement de rôle, R2 §5).
function H:serverResetsNoclip(p) self.net:post(self.server, p, "extrainfo", { noclip = false }) end

-- ---------------------------------------------------------------- réplication (appelée par les stubs)
function H:sendPosition(proc, lp)
    self.net:post(proc, self.server, "pos", { id = lp._id, x = lp._x, y = lp._y, z = floor(lp._z),
                                             dx = lp._dx, dy = lp._dy })
end

-- PlayerPacket.processServer (R2 §1) : met à jour la copie du serveur, contrôle de vitesse, relais aux autres.
function H:serverGotPosition(pl, from)
    local sp = self.server.players[pl.id]
    if not sp or sp._gone then return end
    local now = self.now
    -- anti-triche Speed : vitesse horizontale sur des fenêtres d'au moins 1 s, limite 20 cases/s (R2 §4.2)
    if not sp._sw then
        sp._sw = { t = now, x = pl.x, y = pl.y }
    elseif now - sp._sw.t >= 1000 then
        local v = U.dist2(sp._sw.x, sp._sw.y, pl.x, pl.y) * 1000 / (now - sp._sw.t)
        sp._maxSpeed = math.max(sp._maxSpeed or 0, v)
        if v > 20 and now >= (sp._speedGraceUntil or 0) then
            table.insert(self.speedViolations, { t = now, user = sp._user, v = v })
        end
        sp._sw = { t = now, x = pl.x, y = pl.y }
    end
    sp._realx, sp._realy, sp._realz = pl.x, pl.y, pl.z
    sp._x, sp._y = pl.x, pl.y
    if pl.dx then sp._dx, sp._dy = pl.dx, pl.dy end
    -- relais aux joueurs proches, avec les variables mémorisées en chaînes (GameServer.setCustomVariables)
    local out = U.deepcopy(pl)
    if sp._synced then
        out.vars = {}
        for k, v in pairs(sp._synced) do out.vars[k] = tostring(v) end
    end
    out.vehicle = sp._vehicle ~= nil
    self:relay(self.server, from, "pos", out, { x = pl.x, y = pl.y, r = self.relevance })
end

-- Envoie un paquet du serveur à tous les clients connectés sauf « except » (et à portée si range).
function H:relay(server, except, kind, payload, range)
    for _, c in ipairs(self.clients) do
        if c.connected and c ~= except then
            local ok = true
            if range then
                local lp = c.localPlayer
                ok = U.dist2(lp._x, lp._y, range.x, range.y) <= range.r
            end
            if ok then self.net:post(server, c, kind, U.deepcopy(payload)) end
        end
    end
end

function H:playerStateChanged(p, bump)
    local proc = p._proc
    if p._kind ~= "local" or not proc.isClient or not proc.connected then return end
    self.net:post(proc, self.server, "state", { id = p._id, sit = p._sit, bump = bump and p._bump or nil })
end

-- setVariable : envoyé seulement pour un joueur local et une clé de addVariableToSyncList (R2 §6).
function H:playerVariable(p, k, v)
    local proc = p._proc
    if p._kind ~= "local" or not proc.isClient or not proc.connected or not proc.syncVars[k] then return end
    local tv = type(v)
    if tv ~= "boolean" and tv ~= "string" and tv ~= "number" then return end
    self.net:post(proc, self.server, "var", { id = p._id, k = k, v = v })
end

function H:sendDamage(serverPlayer, why)
    local c = self:clientOf(serverPlayer)
    if c then self.net:post(self.server, c, "damage", { parts = U.deepcopy(serverPlayer._bd._parts), why = why }) end
end

-- Vrai feu allumé par le serveur, envoyé aux clients qui ont la case chargée (R3 §1.1).
function H:serverStartFire(server, sq, ignite, fs, life)
    local canAdd = server.env.IsoFire.CanAddFire(sq, ignite)
    if not canAdd then
        table.insert(self.serverFires, { t = self.now, x = sq._x, y = sq._y, z = sq._z, refused = true })
        return
    end
    self.netKey = self.netKey + 1
    local f = W.IsoFire.new({ _proc = server, _perm = false, _life = life, _netKey = self.netKey, _real = true })
    sq:AddTileObject(f)
    table.insert(self.serverFires, { t = self.now, x = sq._x, y = sq._y, z = sq._z, life = life })
    for _, c in ipairs(self.clients) do
        if c.connected and c:isLoaded(sq._x, sq._y) then
            self.net:post(server, c, "fire", { x = sq._x, y = sq._y, z = sq._z, life = life, key = self.netKey })
        end
    end
end

function H:replicateObject(sq, obj)
    self.netKey = self.netKey + 1
    obj._netKey = self.netKey
    for _, c in ipairs(self.clients) do
        if c.connected and c:isLoaded(sq._x, sq._y) then
            self.net:post(self.server, c, "obj", { x = sq._x, y = sq._y, z = sq._z, key = obj._netKey,
                cls = Strict.className(obj), perm = obj._perm, md = U.deepcopy(obj._md) })
        end
    end
end

function H:replicateRemove(sq, obj)
    for _, c in ipairs(self.clients) do
        if c.connected then
            self.net:post(self.server, c, "unobj", { x = sq._x, y = sq._y, z = sq._z, key = obj._netKey })
        end
    end
end

-- Sons : journal par client ; playSound sur un client est relayé par le serveur aux autres (R3 §4.1).
function H:soundPlayed(proc, name, x, y, z, how)
    table.insert(proc.sounds, { t = self.now, name = name, x = x, y = y, z = z, how = how })
end
function H:relaySound(proc, name, x, y, z, parent)
    if parent and parent._invisible then return end
    self.net:post(proc, self.server, "sound", { name = name, x = x, y = y, z = z })
end
function H:serverRelaySound(pl, from)
    for _, c in ipairs(self.clients) do
        if c.connected and c ~= from then
            local lp = c.localPlayer
            if U.dist2(lp._x, lp._y, pl.x, pl.y) <= self.soundRange then
                self.net:post(self.server, c, "sound2", U.deepcopy(pl))
            end
        end
    end
end
function H:relaySoundFromServer(name, x, y, z, range)
    for _, c in ipairs(self.clients) do
        if c.connected and U.dist2(c.localPlayer._x, c.localPlayer._y, x, y) <= range then
            self.net:post(self.server, c, "sound2", { name = name, x = x, y = y, z = z })
        end
    end
end

function H:halo(proc, p, text, kind)
    table.insert(proc.halos, { t = self.now, target = p and p._user, text = tostring(text), kind = kind })
    if self.verbose then print("      [" .. proc.name .. "] HALO" .. kind .. " " .. tostring(text)) end
end

function H:transmitModData(proc, tag)
    local t = proc.modData[tag]
    local copy = t and (U.netCopy(t)) or nil
    if proc.isClient then
        self.net:post(proc, self.server, "moddata", { tag = tag, t = copy })
    else
        for _, c in ipairs(self.clients) do
            if c.connected then self.net:post(proc, c, "moddata", { tag = tag, t = U.deepcopy(copy) }) end
        end
    end
end
function H:requestModData(proc, tag) self.net:post(proc, self.server, "mdreq", { tag = tag }) end
-- Données du joueur id telles que le serveur les garde (ce qui revient au joueur après une reconnexion).
function H:serverPlayerModData(id)
    local sp = self.server.players[id]
    return sp and sp._md or nil
end

-- ---------------------------------------------------------------- lecture de l'état (vérifications)
-- Dragons du serveur : ModData « DragonBloodline ».dragons (la vérité conservée par le serveur, plan §5).
function H:serverDragons()
    local md = self.server.modData.DragonBloodline
    local out = {}
    if type(md) ~= "table" or type(md.dragons) ~= "table" then return out, false end
    for _, d in pairs(md.dragons) do
        if type(d) == "table" and type(d.x) == "number" then table.insert(out, d) end
    end
    table.sort(out, function(a, b) return (a.id or 0) < (b.id or 0) end)
    return out, true
end


-- ---------------------------------------------------------------- contexte d'échec
function H:context()
    local L = {}
    local function add(s) table.insert(L, "   | " .. s) end
    add(string.format("temps %.2f s ; fichiers chargés sur le serveur : %s", self.now / 1000,
        #self.server.files > 0 and table.concat(self.server.files, ", ") or "aucun"))
    local srv = U.listLua(self.modRoot .. "/server")
    if #srv == 0 then add("aucun fichier dans server/ : le serveur ne fait tourner que shared/") end
    for _, p in ipairs(self.procs) do
        local parts = {}
        local ids = {}
        for id in pairs(p.players) do table.insert(ids, id) end
        table.sort(ids)
        for _, id in ipairs(ids) do
            local pl = p.players[id]
            table.insert(parts, string.format("%s[%s](%.1f,%.1f z=%.2f%s%s%s%s)", pl._user, pl._kind:sub(1, 1),
                pl._x, pl._y, pl._z, pl._sit and " assis" or "", pl._inWorld and "" or " RETIRÉ",
                pl._vars.DBL_Riding ~= nil and (" DBL_Riding=" .. tostring(pl._vars.DBL_Riding)) or "",
                #Stubs.wounds(pl) > 0 and (" blessures=" .. table.concat(Stubs.wounds(pl), "/")) or ""))
        end
        add(string.format("%s%s : %s", p.name, p.connected and "" or " (déconnecté)", table.concat(parts, " ")))
        if p.isClient and p.frame then
            local ds = {}
            for _, d in ipairs(p.frame.dragons) do
                table.insert(ds, string.format("%s(%.1f,%.1f z=%.2f)", d.anim, d.x, d.y, d.z))
            end
            if #ds > 0 then add("   dessine : " .. table.concat(ds, " ")) end
        end
    end
    local ds, readable = self:serverDragons()
    if readable then
        local parts = {}
        for _, d in ipairs(ds) do
            table.insert(parts, string.format("#%s %s (%.1f,%.1f z=%.2f)", tostring(d.id), tostring(d.state), d.x, d.y, d.z or 0))
        end
        add("dragons du serveur : " .. (#parts > 0 and table.concat(parts, " ; ") or "aucun"))
    else
        add("dragons du serveur : ModData DragonBloodline.dragons absent")
    end
    add("commandes échangées : " .. (#self.net.log > 0 and self.net:summary() or "aucune"))
    add("dernières commandes :")
    for _, l in ipairs(self.net:tail(10)) do add("   " .. l) end
    for _, p in ipairs(self.procs) do
        local n = #p.logLines
        if n > 0 then
            add("journal " .. p.name .. " (fin) :")
            for i = math.max(1, n - 5), n do add("   " .. p.logLines[i]) end
        end
    end
    return table.concat(L, "\n")
end

return H
