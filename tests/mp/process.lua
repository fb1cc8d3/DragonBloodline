-- Un processus du jeu (le serveur, ou un client) : son environnement Lua (une table de globales), ses fichiers
-- du mod, ses événements, sa carte, ses joueurs, et ce qui se passe à chacun de ses tics.
--
-- Chargement (R1 §1.1) : serveur = shared/ puis server/ (client/ seulement listé) ; client = shared/, client/,
-- puis server/ (les fichiers de server/ doivent sortir tout de suite sur un client). Dans chaque dossier, les
-- fichiers sont pris dans l'ordre alphabétique de leur chemin, comme le jeu.
--
-- Un tic de client (≈ 30 Hz) : paquets reçus (OnServerCommand…) → mise à jour du joueur local (OnPlayerUpdate,
-- marche, chute, envoi de sa position toutes les 200 ms avec z arrondi à l'étage) → copies des autres joueurs →
-- zombies dont il est propriétaire → OnTick → dessin (RenderOpaqueObjectsInWorld, OnPreUIDraw).
-- Un tic du serveur (10 Hz) : paquets reçus (OnClientCommand, positions…) → copies des joueurs reposées sur leur
-- dernier paquet, chute (R2 §3), synchro des blessures → OnTick (sauf serveur vide en pause).
local Strict = require("strict")
local U = require("util")
local W = require("world")
local Stubs = require("pz_stubs")

local Process = {}
Process.__index = Process

local floor = math.floor

-- ---------------------------------------------------------------- environnement Lua (comme Kahlua)
local function kahluaToString(v)
    if math.type(v) == "float" and v == floor(v) and math.abs(v) < 1e15 then return string.format("%d", v) end
    return tostring(v)
end

local function newEnv(proc)
    local env = {}
    env._G = env
    for _, k in ipairs({ "type", "tonumber", "pairs", "ipairs", "select", "error", "assert", "pcall",
                         "xpcall", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal" }) do
        env[k] = _G[k]
    end
    -- Le pairs de Kahlua (essayé avec les classes du jeu, 42.23) suit les clés présentes au départ : une clé effacée pendant le
    -- parcours est quand même visitée, avec une valeur nil. Celui de Lua ne la montre pas.
    env.pairs = function(t)
        local keys, n, i = {}, 0, 0
        for k in pairs(t) do n = n + 1; keys[n] = k end
        return function()
            i = i + 1
            local k = keys[i]
            if k ~= nil then return k, t[k] end
        end, t, nil
    end
    env.tostring = kahluaToString      -- Kahlua écrit 5.0 comme « 5 »
    env.unpack = table.unpack
    env.string = {}
    for _, k in ipairs({ "byte", "char", "find", "format", "gmatch", "gsub", "len", "lower", "match", "rep",
                         "reverse", "sub", "upper" }) do env.string[k] = string[k] end
    env.table = { insert = table.insert, remove = table.remove, concat = table.concat, sort = table.sort }
    env.math = {}
    for k, v in pairs(math) do env.math[k] = v end
    -- Kahlua n'a pas math.random (ni next) : absents ici aussi, pour qu'un appel plante (comme sim_dbl.lua)
    env.math.random, env.math.randomseed = nil, nil
    env.math.type, env.math.tointeger, env.math.ult = nil, nil, nil
    env.math.atan2 = function(y, x) return math.atan(y, x) end
    env.math.pow = function(a, b) return a ^ b end
    env.math.log10 = function(x) return math.log(x, 10) end
    env.math.cosh = function(x) return (math.exp(x) + math.exp(-x)) / 2 end
    env.math.sinh = function(x) return (math.exp(x) - math.exp(-x)) / 2 end
    env.math.tanh = function(x) local a, b = math.exp(x), math.exp(-x); return (a - b) / (a + b) end
    env.coroutine = coroutine
    env.os = { time = os.time, date = os.date, clock = os.clock, difftime = os.difftime }
    env.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = kahluaToString((select(i, ...))) end
        proc:log(table.concat(parts, "\t"))
    end
    env.require = function(name) return proc:require(name) end
    setmetatable(env, { __index = function(_, k)
        proc.unknownGlobals[k] = (proc.unknownGlobals[k] or 0) + 1
        return nil
    end })
    return env
end

-- ---------------------------------------------------------------- création
function Process.new(H, name, kind, opts)
    opts = opts or {}
    local p = setmetatable({}, Process)
    p.H, p.name, p.kind = H, name, kind
    p.isServer, p.isClient = kind == "server", kind == "client"
    p.dirs = p.isServer and { "shared", "server" } or { "shared", "client", "server" }
    p.handlers, p.inbox, p.ccTimes = {}, {}, {}
    p.connected = p.isServer
    p.players, p.zombies, p.zombieById = {}, {}, {}
    p.modData, p.syncVars, p.keys = {}, {}, {}
    p.sandbox = U.deepcopy(H.sandbox)
    p.opt3D = true
    p.additive = false
    p.frame = { t = 0, calls3D = {}, quads21 = 0, draws2D = {}, dragons = {} }
    p.stats = { localObjects = 0, localFires = 0, clientStartFire = 0, created = 0, createExisting = 0,
                serverSounds = 0, serverLights = 0, noclipRefused = 0, ccNotLocal = 0, scOnClient = 0 }
    p.anomalies, p.errors, p.logLines, p.sounds, p.halos = {}, {}, {}, {}, {}
    p.unknownGlobals, p.loaded, p.files, p.requireMissing = {}, {}, {}, {}
    p.preTick = {}
    p.rng = U.rng(H.seed * 1000 + (U.hash(name) % 100000))
    p.clockOffset = opts.clockOffset or 0
    p.period = p.isServer and 100 or 1000 / 30
    p.tickCount = 0
    p.nextPosAt, p.nextStateAt, p.nextZombieAt = 0, 0, 0
    p.syncDamageAt, p.syncHealthAt, p.syncXpAt = {}, {}, {}
    p.modelsDrawn = {}           -- modèles 3D dessinés (préchargement compris) : nom -> nombre d'appels
    p.cell = H.world:newCell(p)
    p.env = newEnv(p)
    Stubs.install(p)
    for _, t in pairs(H.world.zombies) do p:addZombieCopy(t) end
    return p
end

function Process:log(line)
    -- 0.6 : une erreur rattrapée par le mod (pcall puis DBL.logError) fait échouer le banc (H:health), à part des
    -- erreurs Lua du processus (le mod l'a vue et l'a écrite : c'est une détection, comme une vérification)
    if type(line) == "string" and line:find("[DragonBloodline] ERROR ", 1, true) then
        table.insert(self.H.caught, { t = self.H.now, proc = self.name, msg = line })
    end
    table.insert(self.logLines, string.format("%7.2f %s", self.H.now / 1000, line))
    if #self.logLines > 60 then table.remove(self.logLines, 1) end
    if self.H.verbose then print("      [" .. self.name .. "] " .. line) end
end

function Process:addZombieCopy(t)
    local z = W.IsoZombie.new({ _proc = self, _zid = t.id, _x = t.x, _y = t.y, _z = t.z, _owner = t.owner,
                                _onFire = false, _spread = 6, _dead = false })
    table.insert(self.zombies, z)
    self.zombieById[t.id] = z
end

-- ---------------------------------------------------------------- chargement des fichiers
local VANILLA = { ["PZAPI/ModOptions"] = true }

function Process:runFile(dir, rel)
    local key = rel:gsub("%.lua$", "")
    if self.loaded[key] then return end
    self.loaded[key] = true
    local H = self.H
    local path = H.overrides[dir .. "/" .. rel] or (H.modRoot .. "/" .. dir .. "/" .. rel)
    local src = U.readFile(path)
    -- mutations (autotest) : remplacements de texte dans le source avant le chargement
    for _, rep in ipairs(H.patches[dir .. "/" .. rel] or {}) do
        local a, b = src:find(rep[1], 1, true)
        if not a then H:fatal("mutation : texte introuvable dans " .. dir .. "/" .. rel .. " : " .. rep[1]:sub(1, 60)) end
        src = src:sub(1, a - 1) .. rep[2] .. src:sub(b + 1)
        H.patched = (H.patched or 0) + 1
    end
    if not H.overrides[dir .. "/" .. rel] then
        for _, pb in ipairs(U.kahluaSyntax(src)) do
            H.syntaxProblems[dir .. "/" .. rel .. " " .. pb] = true
        end
    end
    table.insert(self.files, dir .. "/" .. rel)
    local f, err = load(src, "@" .. dir .. "/" .. rel, "t", self.env)
    if not f then
        H:fatal(string.format("le fichier %s/%s ne se charge pas (%s) : %s", dir, rel, self.name, err))
    end
    local ok, e = xpcall(f, debug.traceback)
    if not ok then self:luaError("chargement de " .. dir .. "/" .. rel, e) end
end

function Process:loadDir(dir)
    for _, rel in ipairs(U.listLua(self.H.modRoot .. "/" .. dir)) do self:runFile(dir, rel) end
end

function Process:require(name)
    if type(name) ~= "string" then error("require : nom de module attendu", 2) end
    local key = name:gsub("%.lua$", "")
    if self.loaded[key] then return end
    if VANILLA[key] then self.loaded[key] = true; return end
    for _, dir in ipairs(self.dirs) do
        local rel = key .. ".lua"
        if self.H.overrides[dir .. "/" .. rel] or U.exists(self.H.modRoot .. "/" .. dir .. "/" .. rel) then
            self:runFile(dir, rel)
            return
        end
    end
    -- comme le jeu : un avertissement et on continue
    local where = U.exists(self.H.modRoot .. "/client/" .. key .. ".lua") and " (fichier de client/, absent sur le serveur)" or ""
    self.requireMissing[key .. where] = true
    self:log('require("' .. name .. '") introuvable' .. where)
end

-- ---------------------------------------------------------------- événements et erreurs
function Process:luaError(what, err)
    local msg = tostring(err)
    local e = { t = self.H.now, proc = self.name, what = what, msg = msg }
    table.insert(self.errors, e)
    table.insert(self.H.errors, e)
    self:log("ERREUR " .. what .. " : " .. msg:match("^[^\n]*"))
end

function Process:fire(name, ...)
    local list = self.handlers[name]
    if not list or #list == 0 then return end
    local copy = { table.unpack(list) }
    for _, f in ipairs(copy) do
        local ok, err = xpcall(f, debug.traceback, ...)
        if not ok then self:luaError(name, err) end
    end
end

-- ---------------------------------------------------------------- cartes chargées
function Process:isLoaded(x, y)
    local R = self.H.loadChunks
    local cx, cy = x // W.CHUNK, y // W.CHUNK
    if self.isClient then
        local lp = self.localPlayer
        if not lp then return false end
        return math.abs(cx - floor(lp._x) // W.CHUNK) <= R and math.abs(cy - floor(lp._y) // W.CHUNK) <= R
    end
    for _, p in pairs(self.players) do
        if not p._gone and math.abs(cx - floor(p._x) // W.CHUNK) <= R and math.abs(cy - floor(p._y) // W.CHUNK) <= R then
            return true
        end
    end
    return false
end

-- Étage du plus haut sol plein en dessous (ou au niveau) de (x, y, z) dans la carte de ce processus.
function Process:floorBelow(x, y, z)
    for lz = floor(z), 0, -1 do
        local sq = self.cell:getGridSquare(x, y, lz)
        if sq and sq:TreatAsSolidFloor() then return lz end
    end
    return nil
end

-- ---------------------------------------------------------------- tic
function Process:tick()
    local H = self.H
    local now = H.now
    local dt = math.max(0, (now - (self.lastTickAt or (now - self.period))) / 1000)
    self.lastTickAt = now
    self.tickCount = self.tickCount + 1
    for _, f in ipairs(self.preTick) do f(self, dt) end
    self:receive()
    -- « Cliquez pour commencer » : les messages du serveur arrivent, le jeu ne tourne pas encore (harness.lua, H.new)
    if not self.isServer and self.startAt and now < self.startAt then return end
    if self.isServer then self:serverWorld(dt) else self:clientWorld(dt) end
    self:timeEvents()
    if self.isServer then
        if not H:serverPaused() then
            self:fire("OnTick", self.tickCount)
            for _, f in ipairs(H.serverProbes) do f(self) end
        end
    else
        self:fire("OnTick", self.tickCount)
        self:render()
    end
end

function Process:timeEvents()
    local m = floor(self.H:worldHours() * 60)
    if self.lastMinute == nil then self.lastMinute = m; return end
    if m ~= self.lastMinute then
        local before = self.lastMinute
        self.lastMinute = m
        self:fire("EveryOneMinute")
        if m // 10 ~= before // 10 then self:fire("EveryTenMinutes") end
        if m // 60 ~= before // 60 then self:fire("EveryHours") end
    end
end

-- ---------------------------------------------------------------- paquets reçus
function Process:receive()
    local H = self.H
    -- PlayerXpPacket (une fois par seconde) : le joueur relit toute son XP (XP.load vide puis remplit sa table).
    -- File à part, à latence fixe : elle ne tire pas sur le hasard du faux réseau (les autres paquets gardent
    -- exactement le même ordre qu'avant la 0.4, et les mutations de l'autotest leur graine)
    if self.xpInbox and #self.xpInbox > 0 then
        local rest = {}
        for _, m in ipairs(self.xpInbox) do
            if m.at <= H.now then
                local lp = self.localPlayer
                if lp then lp._xp, lp._boost = m.xp, m.boost end
            else
                table.insert(rest, m)
            end
        end
        self.xpInbox = rest
    end
    for _, m in ipairs(H.net:due(self)) do
        local k, pl = m.kind, m.payload
        if k == "ccmd" then
            local player = self.players[pl.id]
            if not player or player._gone then
                if m.entry then m.entry.status = "perdu (joueur déconnecté)" end
            else
                if m.entry then m.entry.status = "livré"; m.entry.at = H.now end
                self:fire("OnClientCommand", pl.module, pl.cmd, player, pl.args)
            end
        elseif k == "scmd" then
            if m.entry then m.entry.status = "livré"; m.entry.at = H.now end
            self:fire("OnServerCommand", pl.module, pl.cmd, pl.args)
        elseif k == "pos" then
            if self.isServer then H:serverGotPosition(pl, m.from) else self:remotePosition(pl) end
        elseif k == "state" then
            if self.isServer then
                local sp = self.players[pl.id]
                if sp and not sp._gone then
                    sp._sit = pl.sit
                    if pl.bump then sp._bump = pl.bump end
                    H:relay(self, m.from, "state", pl, nil)
                end
            else
                local r = self.players[pl.id]
                if r and r._kind == "remote" then
                    r._sit = pl.sit
                    if pl.bump then r._bump = pl.bump; r._bumpCount = r._bumpCount + 1 end
                end
            end
        elseif k == "var" then
            local r = self.players[pl.id]
            if r and not r._gone then
                r._vars[pl.k] = pl.v
                if self.isServer then
                    r._synced = r._synced or {}
                    r._synced[pl.k] = pl.v
                    H:relay(self, m.from, "var", pl, nil)
                end
            end
        elseif k == "damage" then
            local lp = self.localPlayer
            if lp then lp._bd._parts = U.deepcopy(pl.parts) end
        elseif k == "health" then
            local lp = self.localPlayer
            if lp then
                for t, h in pairs(pl.health) do
                    local d = lp._bd._parts[t]
                    if d then d.health = h end
                end
            end
        elseif k == "fire" then
            -- StartFirePacket.isConsistent : la case doit exister, life ≤ 3000 (R3 §1.1)
            local sq = self.cell:getGridSquare(pl.x, pl.y, pl.z)
            if sq and pl.life <= 3000 then
                local f = W.IsoFire.new({ _proc = self, _replicated = true, _netKey = pl.key, _life = pl.life, _perm = false })
                sq:AddTileObject(f)
            end
        elseif k == "obj" then
            local sq = self.cell:getGridSquare(pl.x, pl.y, pl.z)
            if sq then
                local cls = pl.cls == "IsoFire" and W.IsoFire or W.IsoObject
                local o = cls.new({ _proc = self, _replicated = true, _netKey = pl.key, _perm = pl.perm, _md = U.deepcopy(pl.md) })
                sq:AddTileObject(o)
            end
        elseif k == "unobj" then
            local sq = self.cell:getGridSquare(pl.x, pl.y, pl.z)
            if sq then
                for i = #sq._objs, 1, -1 do
                    if sq._objs[i]._netKey == pl.key then table.remove(sq._objs, i) end
                end
                local burning = false
                for _, o in ipairs(sq._objs) do if Strict.instanceof(o, "IsoFire") then burning = true end end
                if not burning then sq._flags.burning = nil end
            end
        elseif k == "zombie" then
            local z = self.zombieById[pl.id]
            if z and (self.isServer or z._owner ~= self.name) then
                -- NetworkZombieVariables : IsOnFire → SetOnFire, sinon StopBurning (R3 §2.2)
                z._onFire = pl.fire == true
                if pl.x then z._x, z._y = pl.x, pl.y end
                if self.isServer then H:relay(self, m.from, "zombie", pl, nil) end
            end
        elseif k == "sound" then
            H:serverRelaySound(pl, m.from)
        elseif k == "sound2" then
            H:soundPlayed(self, pl.name, pl.x, pl.y, pl.z, "relayé")
        elseif k == "extrainfo" then
            local lp = self.localPlayer
            if lp then lp._noclip = pl.noclip == true; lp._noclipResetAt = H.now end
        elseif k == "moddata" then
            if self.isServer then
                self:fire("OnReceiveGlobalModData", pl.tag, pl.t or false)
                -- le serveur ne range rien lui-même (R1 §3)
            else
                self:fire("OnReceiveGlobalModData", pl.tag, pl.t or false)
            end
        elseif k == "playermd" then
            -- la table entière remplace la copie de ce processus (Player.m:transmitModData)
            local p = self.isServer and self.players[pl.id] or self.localPlayer
            if p and p._id == pl.id then p._md = pl.t or {} end
        elseif k == "mdreq" then
            local t = self.modData[pl.tag]
            H.net:post(self, m.from, "moddata", { tag = pl.tag, t = t and (U.netCopy(t)) or nil })
        end
    end
end

-- Paquet de position d'un autre joueur reçu par un client (PlayerPacket.processClient, R2 §2).
function Process:remotePosition(pl)
    local r = self.players[pl.id]
    if not r or r._kind ~= "remote" or r._gone then return end
    local x, y, z = pl.x, pl.y, pl.z
    -- 0.10.22 : une copie dont la position du réseau avance « bouge » (isMoving, état « movement ») : le jeu le tire du
    -- réseau, un setMoving(false) de Lua n'y change rien (essai en jeu du 2026-12-22, trace image par image : en vol,
    -- une copie remise à zéro reste en « movement » jusqu'à l'arrêt du dragon ; en vol stationnaire, qui monte et
    -- descend un peu, elle s'assoit : la hauteur ne compte pas). Seuil : 0,05 case d'un paquet au suivant (200 ms) ; un
    -- pas lent en fait 0,25, la selle d'un dragon posé du mod de référence glisse de 0,03
    r._netMoving = math.abs(x - r._tx) + math.abs(y - r._ty) > 0.05
    r._tx, r._ty, r._tz = x, y, z
    if pl.dx then r._dx, r._dy = pl.dx, pl.dy end
    if pl.vars then for kk, v in pairs(pl.vars) do r._vars[kk] = v end end
    r._vehicle = pl.vehicle and Stubs.Vehicle.new({ _proc = self, _x = x, _y = y, _id = 1 }) or nil
    if r._inWorld and not r._sit then
        -- téléportation (arrondie à la case) si l'écart est grand ; jamais pour un joueur assis
        local dxy = U.dist2(r._x, r._y, x, y)
        local d3 = math.sqrt(dxy * dxy + (z - r._z) ^ 2)
        local fz = self:floorBelow(floor(r._x), floor(r._y), r._z) or 0
        if dxy > 7 or (d3 > 1 and (z > floor(r._z) or z < fz)) then
            r._x, r._y, r._z = floor(x), floor(y), z
            r._teleports = (r._teleports or 0) + 1
        else
            r._z = z
        end
    end
    -- retiré du monde si la case (x, y, étage) n'existe pas chez ce client ; revient sur une case existante
    local sq = self.cell:getGridSquare(x, y, z)
    if not sq then
        if r._inWorld then
            r._inWorld = false
            r._removals = r._removals + 1
            r._removedAt = self.H.now
        end
    elseif not r._inWorld then
        r._inWorld = true
        r._readds = r._readds + 1
        r._x, r._y, r._z = x, y, z
        r._sit = false               -- resetState : l'état assis revient au prochain paquet d'état
        r._evSit = nil               -- (0.10.22) un évènement envoyé avant le retrait est perdu avec l'état
    end
end

-- ---------------------------------------------------------------- monde d'un client
local MOVE_KEYS = { 17, 31, 30, 32 }

function Process:clientWorld(dt)
    local H = self.H
    local now = H.now
    local lp = self.localPlayer
    if lp and not lp._dead then
        self:fire("OnPlayerUpdate", lp)
        -- marche commandée par le scénario (pas assis, pas bloqué)
        local w = lp._walk
        if w and not (lp._sit or lp._block or lp._ignore or lp._vehicle) then
            local dx, dy = w.x - lp._x, w.y - lp._y
            local d = math.sqrt(dx * dx + dy * dy)
            local step = (w.speed or 3) * dt
            if d <= step then lp._x, lp._y = w.x, w.y; lp._walk = nil
            elseif d > 1e-6 then
                lp._x, lp._y = lp._x + dx / d * step, lp._y + dy / d * step
                lp._dx, lp._dy = dx / d, dy / d
            end
        end
        -- assis + touche de déplacement → il se relève, sauf déplacements bloqués (PlayerSitOnGroundState)
        if lp._sit and not lp._block then
            for _, k in ipairs(MOVE_KEYS) do
                if self.keys[k] then
                    lp._sit = false
                    lp._stoodUp = lp._stoodUp + 1
                    H:playerStateChanged(lp)
                    break
                end
            end
        end
        if lp._vehicle then lp._x, lp._y, lp._z = lp._vehicle._x, lp._vehicle._y, 0 end
        self:fallLocal(lp, dt)
        -- position envoyée au plus toutes les 200 ms, z arrondi à l'étage ; jamais en véhicule (R2 §1)
        if not lp._vehicle and now >= self.nextPosAt then
            self.nextPosAt = now + 200
            H:sendPosition(self, lp)
        end
        -- état assis renvoyé au repos (environ toutes les secondes) : seulement si H.sitSyncAtRest. Le jeu 42.23 ne le
        -- fait pas (essai en partie hébergée du 2026-12-22 : copies remises à zéro par un gel du serveur, restées debout
        -- plus de 15 minutes, leurs joueurs assis) : une copie remise à zéro (resetState) reste debout, au mod de la
        -- rasseoir
        if H.sitSyncAtRest and lp._sit and now >= self.nextStateAt then
            self.nextStateAt = now + 1000
            H:playerStateChanged(lp)
        end
    end
    for _, r in pairs(self.players) do
        if r._kind == "remote" and not r._gone and r._inWorld and not r._vehicle then self:updateRemote(r, dt) end
    end
    -- zombies simulés par ce client : leur état (en feu ou non) part vers le serveur
    if now >= self.nextZombieAt then
        self.nextZombieAt = now + 200
        for _, z in ipairs(self.zombies) do
            if z._owner == self.name and not z._dead then
                H.net:post(self, H.server, "zombie", { id = z._zid, fire = z._onFire, x = z._x, y = z._y })
            end
        end
    end
end

-- Chute du joueur local (sans dégâts sur un client : handleLandingImpact sort sur un client, R2 §2).
function Process:fallLocal(p, dt)
    local x, y = floor(p._x), floor(p._y)
    local fz = self:floorBelow(x, y, p._z)
    if fz == nil then return end
    if p._z > fz + 1e-6 then
        if not p._falling then p._falling = true; p._fallStart = p._z end
        p._fallSpeed = p._fallSpeed + Stubs.G * dt
        p._fallTime = p._fallTime + dt
        local nz = p._z - p._fallSpeed * dt
        if nz <= fz then
            table.insert(p._falls, { t = self.H.now, height = (p._fallStart or p._z) - fz, speed = p._fallSpeed })
            p._z = fz
            p._falling, p._fallSpeed, p._fallTime = false, 0, 0
        else
            p._z = nz
        end
    else
        if p._z < fz then p._z = fz end
        p._falling, p._fallSpeed = false, 0
    end
end

-- Copie d'un autre joueur chez ce client (IsoPlayer.updateRemotePlayer, R2 §2).
function Process:updateRemote(r, dt)
    -- forceGetUp est une variable lue à chaque image (actiongroups/player/sitonground*/to_getup.xml) : posée sur une
    -- copie assise, elle la relève, même plus tard
    if r._sit and r._vars.forceGetUp == true then r._sit = false; r._vars.forceGetUp = false end
    if not r._sit then          -- assis : isPlayerMoving = false, il ne suit pas sa cible
        local dx, dy = r._tx - r._x, r._ty - r._y
        local d = math.sqrt(dx * dx + dy * dy)
        local step = 10 * dt
        if d <= step then r._x, r._y = r._tx, r._ty
        elseif d > 1e-6 then r._x, r._y = r._x + dx / d * step, r._y + dy / d * step end
        -- 0.10.22 : en marche si sa position du réseau avance (Process:remotePosition), ou si elle est loin de lui
        -- (tenue ailleurs : sur la selle d'un dragon, alors que son joueur est descendu à côté). Vu en jeu (partie
        -- hébergée, 2026-12-22) : une copie tenue sur la selle à 1,3 case de sa position du réseau est restée en
        -- « movement » 1,5 s, et le jeu ne l'a pas assise
        r._moving = r._netMoving == true or d > 0.5
    else
        r._moving = false
    end
    -- 0.10.22 : EventSitOnGround reçu de Lua à l'image d'avant (pz_stubs : reportEvent), lu ici après isMoving : de
    -- « movement », le jeu n'assoit pas (actiongroups/player/movement/to_idle.xml demande isMoving faux, et
    -- idle/to_sitonground.xml part de « idle » seulement)
    if r._evSit then
        r._evSit = nil
        if not r._sit and not r._moving then r._sit = true end
    end
    -- chute chez l'observateur, sans dégâts, s'il est sur une case sans sol
    local sq = self.cell:getGridSquare(floor(r._x), floor(r._y), floor(r._z))
    if not sq then return end               -- current == nil : rien n'est mis à jour
    if sq:TreatAsSolidFloor() and r._z <= floor(r._z) + 1e-6 then
        r._falling, r._fallSpeed = false, 0
        return
    end
    local fz = self:floorBelow(floor(r._x), floor(r._y), r._z) or 0
    r._falling = true
    r._fallSpeed = r._fallSpeed + Stubs.G * dt
    local nz = r._z - r._fallSpeed * dt
    if nz <= fz then r._z = fz; r._falling, r._fallSpeed = false, 0 else r._z = nz end
end

-- ---------------------------------------------------------------- monde du serveur
function Process:serverWorld(dt)
    local H = self.H
    local now = H.now
    for id, p in pairs(self.players) do
        if not p._gone and not p._vehicle and not p._dead then
            -- repose la copie sur le dernier paquet (z entier), puis ensureOnTile (étages zi et zi+1)
            p._x, p._y, p._z, p._lz = p._realx, p._realy, p._realz, p._realz
            local zi = floor(p._z)
            local sq = self.cell:getGridSquare(floor(p._x), floor(p._y), zi)
            -- IsoPlayer.updateRemotePlayer (serveur) : removeFromSquare, puis ensureOnTile aux étages zi et zi+1 ;
            -- sans case, le joueur n'est dans aucune liste getMovingObjects → isExistInTheWorld() faux, et addXp ne
            -- fait rien (LuaManager$GlobalObject.addXp ; relecture 0.4, point 1)
            p._inWorld = (sq or self.cell:getGridSquare(floor(p._x), floor(p._y), zi + 1)) ~= nil
            if sq and not (sq:TreatAsSolidFloor() and p._z <= zi + 1e-6) then
                -- case sans sol : updateFalling sur le serveur, la vitesse s'accumule (R2 §3)
                p._falling = true
                p._fallSpeed = p._fallSpeed + Stubs.G * dt
                p._fallTime = p._fallTime + dt
                if p._fallSpeed > p._maxFallSpeed then p._maxFallSpeed = p._fallSpeed end
                local fz = self:floorBelow(floor(p._x), floor(p._y), zi - 1) or 0
                local drop = p._fallSpeed * dt
                if p._z - drop <= fz then
                    -- DoLand → handleLandingImpact sur le serveur : dégâts de chute
                    if p._fallSpeed > 3.0 then
                        local d = p._bd._parts["BPT_LowerLeg_L"] or { damage = 0, cut = false, scratched = false, burned = false, health = 100 }
                        d.damage, d.fall = d.damage + p._fallSpeed * 3, true
                        p._bd._parts["BPT_LowerLeg_L"] = d
                        table.insert(H.fallDamage, { t = now, user = p._user, speed = p._fallSpeed, z = p._z })
                    end
                    p._falling, p._fallSpeed, p._fallTime = false, 0, 0
                else
                    p._z = p._z - drop
                end
            elseif sq then
                p._falling, p._fallSpeed = false, 0
            end
            -- le serveur envoie la santé (500 ms) et tout le BodyDamage (2 s) au client du joueur (R3 §3.1)
            local c = H:clientOf(p)
            if c then
                local phase = (id % 7) * 37
                if now >= (self.syncHealthAt[id] or phase) then
                    self.syncHealthAt[id] = now + 500
                    local hl = {}
                    for t, d in pairs(p._bd._parts) do hl[t] = d.health end
                    H.net:post(self, c, "health", { health = hl })
                end
                -- l'XP (et les traits) : une fois par seconde (NetworkPlayerManager.update → syncXp, recherche 09 § A.9)
                if now >= (self.syncXpAt[id] or (phase + 300)) then
                    self.syncXpAt[id] = now + 1000
                    c.xpInbox = c.xpInbox or {}
                    table.insert(c.xpInbox, { at = now + H.net.latency + H.net.jitter / 2, xp = p._xp, boost = p._boost })
                end
                if now >= (self.syncDamageAt[id] or (phase + 1000)) then
                    self.syncDamageAt[id] = now + 2000
                    H:sendDamage(p, "synchro 2 s")
                end
            end
        end
    end
end

-- ---------------------------------------------------------------- dessin d'un client
function Process:render()
    local H = self.H
    local lp = self.localPlayer
    if not lp then return end
    self.frame = { t = H.now, calls3D = {}, quads21 = 0, draws2D = {}, dragons = {} }
    self.additive = false
    local fx, fy, fz = floor(lp._x), floor(lp._y), floor(lp._z)
    self:fire("RenderOpaqueObjectsInWorld", 0, fx, fy, fz, lp:getCurrentSquare())
    self:fire("OnPreUIDraw")
    if self.additive then
        table.insert(self.anomalies, "mode additif laissé actif après le dessin")
        self.additive = false
    end
    self:analyseFrame()
    for _, f in ipairs(H.frameProbes) do f(self, self.frame) end
end

-- Dragons dessinés en 3D à cette image : selle et gueule de l'image, calculées depuis l'appel à Render3DItem
-- et les points de MODEL (même calcul que sim_dbl.lua, indépendant du code du mod).
function Process:analyseFrame()
    local DBL = rawget(self.env, "DragonBloodline")
    local M = type(DBL) == "table" and rawget(DBL, "MODEL") or nil
    if not (M and M.points) then return end
    local lp = self.localPlayer
    for _, c in ipairs(self.frame.calls3D) do
        if math.abs(c.x - lp._x) < 150 and math.abs(c.y - lp._y) < 150 then      -- pas le préchargement à 500 cases
            local deg = (c.rot - (M.yawOffsetDeg or 0)) / (M.yawSign or 1)
            local hx, hy = math.cos(math.rad(deg)), math.sin(math.rad(deg))
            local pts = M.points[c.key]
            if pts and pts.saddle then
                local s = pts.saddle
                local d = { key = c.key, anim = c.key:match("DBLF_(%a+)_%d+$") or c.key, hx = hx, hy = hy,
                            model = c.model, robe = (c.model or ""):match("_(%u)%l*$") or "R", shape = (c.model or ""):match("_%u(%l+)$") or "base",
                            ox = c.x, oy = c.y, oz = c.z,
                            x = c.x + hx * s.x + hy * s.y, y = c.y + hy * s.x - hx * s.y, z = c.z + s.z }
                if pts.mouth then
                    local m = pts.mouth
                    d.mx, d.my, d.mz = c.x + hx * m.x + hy * m.y, c.y + hy * m.x - hx * m.y, c.z + m.z
                end
                table.insert(self.frame.dragons, d)
            end
        end
    end
end

-- Noms des objets 3D du modèle (pour instanceItem).
function Process:modelFrames()
    local DBL = rawget(self.env, "DragonBloodline")
    local M = type(DBL) == "table" and rawget(DBL, "MODEL") or nil
    if self._frames and self._framesOf == M then return self._frames end
    local set = {}
    if M and M.anims then
        for _, a in pairs(M.anims) do for _, k in ipairs(a.frames or {}) do set[k] = true end end
    end
    self._frames, self._framesOf = set, M
    return set
end

return Process
