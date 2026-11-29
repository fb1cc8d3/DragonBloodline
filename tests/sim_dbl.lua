-- Banc d'essai hors jeu du mod Dragon Bloodline : simule l'API du jeu (le strict nécessaire) et déroule
-- quatre scénarios. Usage : lua sim_dbl.lua <dossier media/lua> [real]
-- Par défaut, les données du modèle 3D et des images 2D viennent de tests/fixtures/ ; avec « real »,
-- ce sont les fichiers générés du mod (DBL_ModelData.lua, DBL_SpriteData.lua).
local ROOT = arg[1]
local HERE = (arg[0] or ""):match("^(.*)[/\\]") or "."
local USE_REAL = arg[2] == "real"
-- Kahlua n'a pas ces fonctions : on les retire pour qu'un appel plante ici aussi.
next = nil
local real_random = math.random
math.random = nil
-- (Kahlua a table.sort, dans stdlib.lua du jeu ; seuls next et math.random manquent)
math.atan2 = function(y, x) return math.atan(y, x) end   -- Kahlua a atan2 (Lua 5.5 non)

local handlers = {}
Events = setmetatable({}, { __index = function(t, k)
    local e = { Add = function(f) handlers[k] = handlers[k] or {}; table.insert(handlers[k], f) end,
                Remove = function() end }
    rawset(t, k, e); return e end })
local function fire(name, ...)
    for _, f in ipairs(handlers[name] or {}) do f(...) end
end

local DATA = { ["DragonBloodline/DBL_ModelData"] = true, ["DragonBloodline/DBL_SpriteData"] = true }
local loaded = {}
function require(name)
    if loaded[name] then return end
    loaded[name] = true
    if name == "PZAPI/ModOptions" then return end
    if DATA[name] and not USE_REAL then
        dofile(HERE .. "/fixtures/" .. name:match("[^/]+$") .. ".lua")
        return
    end
    for _, sub in ipairs({ "shared", "client", "server" }) do
        local p = ROOT .. "/" .. sub .. "/" .. name .. ".lua"
        local f = io.open(p)
        if f then f:close(); dofile(p); return end
    end
    if DATA[name] then print('   require("' .. name .. '") failed'); return end   -- comme le jeu : avertissement
    error("module not found: " .. name)
end

-- ------------------------------------------------------------------ API simulée
local function say(s) print("   | " .. s) end
getDebug = function() return true end
isClient = function() return false end
isServer = function() return false end
-- réseau (0.3) : en solo, le mod appelle directement le serveur et le joueur (DBL_Net.lua) ; les fonctions
-- réseau du jeu ne doivent jamais servir (en solo, sendServerCommand ne fait rien, getOnlinePlayers est vide)
local netCalls = 0                -- compté aussi quand l'erreur est rattrapée par un pcall du mod
local function noNet(name) return function() netCalls = netCalls + 1; error(name .. " appelé en solo") end end
sendClientCommand = noNet("sendClientCommand")
sendServerCommand = noNet("sendServerCommand")
sendDamage = noNet("sendDamage")
getOnlinePlayers = function() return { size = function() return 0 end, get = function() return nil end } end
getPlayerByOnlineID = function() return nil end
isGamePaused = function() return false end
getText = function(k) return k end
ZombRand = function(a, b)
    if b == nil then return real_random(0, a - 1) end
    return real_random(a, b - 1)
end
ZombRandFloat = function(a, b) return a + (b - a) * real_random() end
local clockMs = 0
local worldHours = 100
getTimestampMs = function() return clockMs end
getGameTime = function() return { getWorldAgeHours = function() return worldHours end } end
SandboxVars = { DragonBloodline = { WildDragons = 1, PassHours = 4.0, AttackChance = 100, AttackDamage = 1.0,
                                    RidersAreSafe = true, FlightSpeed = 1.0, BreathBurns = true,
                                    GroundFires = true } }
local md = {}
ModData = { getOrCreate = function(tag) md[tag] = md[tag] or {}; return md[tag] end }
Keyboard = { KEY_UP = 200, KEY_DOWN = 208, KEY_LEFT = 203, KEY_RIGHT = 205 }
PZAPI = { ModOptions = { create = function()
    return { addKeyBind = function(self, id, name, key) return { getValue = function() return key end } end }
end } }
local keys = {}
isKeyDown = function(k) return keys[k] == true end
local KEYMAP = { Forward = 17, Backward = 31, Left = 30, Right = 32, Run = 42, Sprint = 219 }
local opt3D = true                -- option du jeu « objets au sol en 3D »
getCore = function() return {
    getKey = function(self, n) return KEYMAP[n] or 0 end,
    getScreenWidth = function() return 1920 end, getScreenHeight = function() return 1080 end,
    isOption3DGroundItem = function() return opt3D end,
} end
local daylight = 0.8
getClimateManager = function() return { getDayLightStrength = function() return daylight end,
    getFogIntensity = function() return 0.5 end, getAmbient = function() return 0.7 end,
    getWindAngleRadians = function() return 1.0 end, getWindIntensity = function() return 0.4 end } end
HaloTextHelper = {
    addGoodText = function(p, t) say("HALO+ " .. t) end,
    addBadText = function(p, t) say("HALO- " .. t) end,
    addText = function(p, t) say("HALO " .. t) end,
}
ISWorldObjectContextMenu = { addToolTip = function() return {} end, setTest = function() return true end }
BodyPartType = setmetatable({}, { __index = function(t, k) return "BPT_" .. k end })
local fires = 0
local realFires = {}              -- vrais feux du jeu allumés par le souffle (IsoFireManager.StartFire)
IsoFireManager = { StartFire = function(cell, sq, b, e)
    assert(cell and sq and b == true and e == 100, "StartFire(cellule, case, true, 100)")
    fires = fires + 1
    table.insert(realFires, { x = sq:getX(), y = sq:getY(), z = sq:getZ() })
end }
local TRAIT = { id = "dragonbloodline:dragonrider" }
ResourceLocation = { of = function(s) return s end }
CharacterTrait = { get = function(rl) assert(rl == "dragonbloodline:dragonrider"); return TRAIT end }

-- monde : sol à z = 0 partout, un bâtiment de 2 étages en 120..125 × 100..105 (pièces aux étages 0 et 1,
-- toit en pente à l'étage 2 : un objet, pas un sol), un arbre en 130,102. Les cases sont gardées (objets
-- posés, drapeaux) ; une case de « unloaded » n'est pas chargée (getGridSquare renvoie nil).
IsoFlagType = { burning = "burning", smoke = "smoke", water = "water" }
local squares, unloaded, created = {}, {}, {}
local airCount = 0                       -- cases d'air créées par le mod (createNewGridSquare)
local function sqKey(x, y, z) return x .. "," .. y .. "," .. z end
local function square(x, y, z)
    x, y, z = math.floor(x), math.floor(y), math.floor(z)
    local key = sqKey(x, y, z)
    if unloaded[key] then return nil end
    local sq = squares[key]
    if sq ~= nil then return sq or nil end
    local inBuilding = x >= 120 and x <= 125 and y >= 100 and y <= 105
    local air = created[key] == true and not (inBuilding and z <= 2)     -- case vide créée par le mod (sans sol)
    if z > 0 and not (inBuilding and z <= 2) and not air then squares[key] = false; return nil end
    local roof = inBuilding and z == 2
    local tree = x == 130 and y == 102 and z == 0
    local objs, flags = {}, {}
    if inBuilding and z == 1 then table.insert(objs, { _class = "IsoObject", floor = true }) end
    if roof then table.insert(objs, { _class = "IsoObject", roof = true }) end
    if tree then table.insert(objs, { _class = "IsoTree" }) end
    sq = {
        objs = objs, flags = flags,
        TreatAsSolidFloor = function() return not roof and not air end,
        getFloor = function() return (not roof and not air) and {} or nil end,
        getRoom = function() return (inBuilding and z <= 1) and {} or nil end,
        getTree = function() return tree and {} or nil end, getWall = function() return nil end,
        isOutside = function() return not inBuilding end, getBuilding = function() return inBuilding and {} or nil end,
        isFree = function() return true end, getX = function() return x end, getY = function() return y end,
        getZ = function() return z end,
        has = function(_, f) assert(f ~= nil, "has(nil)"); return flags[f] == true end,
        getProperties = function() return { unset = function(_, f) assert(f ~= nil); flags[f] = nil end,
                                             set = function(_, f) flags[f] = true end } end,
        getObjects = function() return { size = function() return #objs end, get = function(_, i)
            assert(i >= 0 and i < #objs, "getObjects():get hors liste"); return objs[i + 1] end } end,
        AddTileObject = function(self, o)
            table.insert(objs, o); o.square = self
            if o._class == "IsoFire" then flags.burning = true end   -- IsoFire.update pose ce drapeau
        end,
        transmitRemoveItemFromSquare = function(self, o)
            for i, v in ipairs(objs) do if v == o then table.remove(objs, i); o.square = nil; return 1 end end
            return 0
        end,
    }
    squares[key] = sq
    return sq
end
-- Feux posés sur les cases chargées (pour vérifier qu'il n'en reste aucun)
local function firesInWorld()
    local n = 0
    for _, sq in pairs(squares) do
        if sq then for _, o in ipairs(sq.objs) do if o._class == "IsoFire" then n = n + 1 end end end
    end
    return n
end
local function burningSquares()
    local n = 0
    for _, sq in pairs(squares) do if sq and sq.flags.burning then n = n + 1 end end
    return n
end
local firesMade = 0
IsoFire = { new = function(cell, sq)
    assert(cell and sq, "IsoFire.new(cellule, case)")
    firesMade = firesMade + 1
    local f = { _class = "IsoFire", perm = true, stage = nil, radius = nil, md = nil }
    function f:getModData() self.md = self.md or {}; return self.md end
    function f:hasModData() return self.md ~= nil and (function() for _ in pairs(self.md) do return true end return false end)() end
    function f:setLifeStage(n) assert(n == 0 or n == 1 or n == 2 or n == 4, "stade " .. tostring(n)); self.stage = n end
    function f:setLightRadius(r) self.radius = r end
    function f:isPermanent() return self.perm end
    return f
end }
-- case où un vrai feu peut prendre (IsoFire.CanAddFire) : pas d'eau, pas déjà en feu, quelque chose dessus ;
-- sans « n'importe où », seulement ce qui brûle seul (ici l'arbre)
IsoFire.CanAddFire = function(sq, anywhere)
    if not sq or sq.flags.burning or sq.flags.water then return false end
    local something = #sq.objs > 0 or sq:getZ() == 0
    if anywhere then return something end
    return sq:getTree() ~= nil
end
instanceof = function(o, cls) return type(o) == "table" and o._class == cls end
-- lumières temporaires : vivantes « vie » tics de 30 images/s (LightingJNI.checkLights)
local lights = {}
local lightsMaxAlive, lightsTotal = 0, 0
IsoLightSource = { new = function(x, y, z, r, g, b, radius, life)
    for _, v in ipairs({ x, y, z, radius, life }) do assert(v == math.floor(v), "IsoLightSource : entier attendu") end
    for _, v in ipairs({ r, g, b }) do assert(v >= 0 and v <= 1, "IsoLightSource : couleur hors de 0..1") end
    assert(life > 0, "IsoLightSource sans vie : lumière permanente")
    return { x = x, y = y, z = z, radius = radius, life = life }
end }
local lamppostStack = { add = function(_, l)
    local now = clockMs / 1000
    for i = #lights, 1, -1 do if lights[i] <= now then table.remove(lights, i) end end
    table.insert(lights, now + l.life / 30)
    lightsTotal = lightsTotal + 1
    lightsMaxAlive = math.max(lightsMaxAlive, #lights)
    assert(#lights <= 6, "plus de 6 lumières du feu en même temps")
    return true
end }
local zombies = {}
for i = 1, 6 do
    local zz = { x = 100 + i, y = 90, z = 0, fire = false, spread = 6 }
    function zz:getX() return self.x end
    function zz:getY() return self.y end
    function zz:getZ() return self.z end
    function zz:isDead() return false end
    function zz:SetOnFire() self.fire = true end
    function zz:isOnFire() return self.fire end
    function zz:getFireSpreadProbability() return self.spread end
    function zz:setFireSpreadProbability(v) self.spread = v end
    table.insert(zombies, zz)
end
getCell = function() return {
    getGridSquare = function(self, x, y, z) return square(x, y, z) end,
    -- IsoCell.createNewGridSquare : une case vide (sans sol) si elle n'existe pas ; nil hors de la carte chargée
    createNewGridSquare = function(self, x, y, z, recalc)
        x, y, z = math.floor(x), math.floor(y), math.floor(z)
        local key = sqKey(x, y, z)
        if unloaded[key] then return nil end
        local sq = square(x, y, z)
        if sq then return sq end
        created[key] = true
        squares[key] = nil
        airCount = airCount + 1
        return square(x, y, z)
    end,
    getZombieList = function() return { size = function() return #zombies end, get = function(_, i) return zombies[i + 1] end } end,
    getLamppostPositions = function() return lamppostStack end,
} end
local sounds = {}
getWorld = function() return { getFreeEmitter = function(self, x, y, z)
    return { playSound = function(_, name) sounds[name] = (sounds[name] or 0) + 1; return 1 end }
end } end

-- dessin 2D : 10 arguments (image ordinaire) hors du mode additif, 21 arguments (quad tourné du feu) dedans
local draws, texs, renderCalls = 0, {}, {}
local REND = { additive = false, toggles = 0, frameDraws = 0 }
local renderer = {
    render = function(self, ...)
        local n = select("#", ...)
        assert(n == 10 or n == 21, "render: " .. n .. " arguments")
        if n == 21 then
            assert(REND.additive, "quad du feu dessiné hors du mode additif")
            local a = select(21, ...)
            assert(a >= 0.004, "opacité de sommet trop faible : le jeu ne dessinerait rien")
            for k = 2, 21 do assert(select(k, ...) == select(k, ...), "NaN dans un quad du feu") end
        else
            assert(not REND.additive, "image ordinaire dessinée en mode additif")
            local t, x, y, w, h = ...
            table.insert(renderCalls, { path = t.path, x = x, y = y, w = w, h = h })
        end
        draws = draws + 1
        REND.frameDraws = REND.frameDraws + 1
    end,
    setDoAdditive = function(self, v)
        assert(type(v) == "boolean", "setDoAdditive(booléen)")
        assert(v ~= REND.additive, "setDoAdditive(" .. tostring(v) .. ") deux fois de suite")
        REND.additive = v
        REND.toggles = REND.toggles + 1
    end,
    getDoAdditive = function() return REND.additive end,
}
getRenderer = function() return renderer end
-- Taille d'une image PNG du mod (en-tête IHDR), nil si le fichier n'existe pas.
local function pngSize(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local head = f:read(24); f:close()
    local function u32(i) local a, b, c, d = head:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + d end
    return u32(17), u32(21)
end
local function texture(p, w, h, wo, ho, ox, oy)
    return { path = p, getXStart = function() return 0 end, getXEnd = function() return 1 end,
        getYStart = function() return 0 end, getYEnd = function() return 1 end,
        getWidth = function() return w end, getHeight = function() return h end,
        getWidthOrig = function() return wo or w end, getHeightOrig = function() return ho or h end,
        getOffsetX = function() return ox or 0 end, getOffsetY = function() return oy or 0 end }
end
-- textures du feu (make_fire.py) : doivent exister, en puissances de 2
local FIRE_TEX = { DBL_FlameAtlas = true, DBL_SmokeAtlas = true, DBL_Glow = true, DBL_Streak = true,
                   DBL_Ember = true, DBL_Scorch = true, DBL_Ring = true }
getTexture = function(p)
    texs[p] = true
    if p:sub(1, 15) == "media/textures/" then       -- fichier du mod
        local name = p:match("([^/]+)%.png$") or p
        local w, h = pngSize(ROOT .. "/../" .. p:sub(7))
        if w then
            if FIRE_TEX[name] then
                assert(w & (w - 1) == 0 and h & (h - 1) == 0, p .. " : taille " .. w .. "x" .. h .. " pas en puissances de 2")
            end
            return texture(p, w, h)
        end
        assert(not FIRE_TEX[name], "texture du feu absente : " .. p)
        -- images 2D du dragon et ombre : pas encore générées (agent MODÈLE) -> image factice
        if name:match("^DBL_%a+_%d+_%d$") or name == "DBL_Shadow" then return texture(p, 64, 64) end
        return nil
    end
    if p:match("^Fire_0[23]_%d+$") then return texture(p, 82, 113, 128, 256, 28, 143) end   -- images du jeu (Tiles2x)
    return texture(p, 64, 64)
end

-- dessin 3D : Render3DItem(objet, case, x, y, z, angle) et instanceItem
local modelFrames = {}            -- noms d'objets de toutes les images de MODEL
local items = {}
local frameCalls = {}             -- appels de Render3DItem pendant l'image en cours
local stats = { calls3D = 0, warm = {}, anims3D = {}, rider3D = 0, rider2D = 0, mountedFrames = 0,
                unseen = 0, bobMin = 1e9, bobMax = -1e9, dragon3D = 0, between = 0 }
instanceItem = function(ft)
    assert(type(ft) == "string", "instanceItem: nom attendu")
    if not modelFrames[ft] then return nil end
    items[ft] = items[ft] or { fullType = ft }
    return items[ft]
end
Render3DItem = function(...)
    local n = select("#", ...)
    assert(n == 6, "Render3DItem: " .. n .. " arguments")
    local item, sq, x, y, z, rot = ...
    assert(item and item.fullType and modelFrames[item.fullType], "Render3DItem : objet hors de MODEL")
    assert(items[item.fullType] == item, "Render3DItem : objet non créé par instanceItem")
    assert(sq ~= nil, "Render3DItem : case nil")
    assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "Render3DItem : position")
    assert(type(rot) == "number" and rot >= 0 and rot < 360, "Render3DItem : angle " .. tostring(rot))
    stats.calls3D = stats.calls3D + 1
    table.insert(frameCalls, { key = item.fullType, x = x, y = y, z = z, rot = rot })
end

-- joueur
local function newPlayer(rider)
    local p = { x = 100.5, y = 100.5, z = 0, md = {}, dir = 0, sit = false, noclip = false, ign = false,
                dead = false, fallTime = 0, wounds = {}, rider = rider, square = true, vars = {} }
    function p:getX() return self.x end
    function p:getY() return self.y end
    function p:getZ() return self.z end
    function p:setX(v) self.x = v end
    function p:setY(v) self.y = v end
    function p:setZ(v) self.z = v end
    function p:setLastX() end
    function p:setLastY() end
    function p:setLastZ() end
    function p:setFallTime(v) self.fallTime = v end
    function p:setLastFallSpeed(v) self.fallSpeed = v end
    function p:isbFalling() return false end
    function p:setbFalling() end
    function p:isDead() return self.dead end
    function p:getVehicle() return nil end
    function p:getCurrentSquare()
        -- IsoMovingObject.setCurrentSquareFromPosition : la case de son étage, sinon la première qui existe en dessous
        for lz = math.floor(self.z), 0, -1 do
            local sq = square(math.floor(self.x), math.floor(self.y), lz)
            if sq then return sq end
        end
        return nil
    end
    function p:getForwardDirection() return { getX = function() return 1 end, getY = function() return 0 end } end
    function p:setDirectionAngle(a) self.dir = a end
    function p:setTargetAndCurrentDirection(x, y)
        assert(x * x + y * y > 1e-9, "setTargetAndCurrentDirection : direction nulle")
        self.tdir = { x, y }
    end
    function p:isSitOnGround() return self.sit end
    function p:reportEvent(e)
        if e == "EventSitOnGround" then
            assert(self.vars.DBL_Riding == true, "assis sans la pose de cavalier (DBL_Riding)")
            self.sit = true
        end
    end
    function p:setVariable(k, v)
        self.vars[k] = v
        if k == "forceGetUp" and v then self.sit = false end
    end
    function p:clearVariable(k) self.vars[k] = nil end
    function p:setBumpType(t) self.bump = t end
    function p:getBodyDamage() local me = self; return { getBodyPart = function(_, bpt)
        return { AddDamage = function(_, v) table.insert(me.wounds, bpt .. ":" .. v) end,
                 setCut = function() end, setScratched = function() end, setBurned = function() end }
    end } end
    function p:StopAllActionQueue() end
    function p:isNoClip() return self.noclip end
    function p:setNoClip(v, forced) assert(forced == true, "setNoClip sans isForced"); self.noclip = v end
    function p:setIgnoreMovement(v) self.ign = v end
    function p:setBlockMovement(v) self.block = v end
    function p:isBlockMovement() return self.block == true end
    function p:getModData() return self.md end
    function p:getPlayerNum() return 0 end
    function p:isSneaking() return false end
    function p:setSneaking() end
    function p:isAsleep() return false end
    function p:hasTrait(t) return self.rider and t == TRAIT end
    function p:isOnFire() return self.onFire == true end
    function p:getFireSpreadProbability() return self.spread or 6 end
    function p:setFireSpreadProbability(v) self.spread = v end
    return p
end
local player
getSpecificPlayer = function(i) return player end
getPlayer = function() return player end
isoToScreenX = function(i, x, y, z) return 960 + ((x - player.x) - (y - player.y)) * 64 end
isoToScreenY = function(i, x, y, z) return 540 + ((x - player.x) + (y - player.y)) * 32 - (z - player.z) * 192 end

-- ------------------------------------------------------------------ vérifications au moment du dessin
local DBL
local fireDrawn = false            -- DBL.Fire.draw() appelé pendant l'image ?
local frameMaxDraws = 0
local function near(a, b, eps) return math.abs(a - b) < (eps or 1e-6) end

-- 3D : le cavalier est-il exactement sur la selle de l'image dessinée ? (calcul indépendant du mod :
-- cap retrouvé depuis l'angle passé à Render3DItem, selle de l'image lue dans MODEL)
local function checkRider3D(d)
    local M = DragonBloodline.MODEL
    local found = false
    for _, c in ipairs(frameCalls) do
        if math.abs(c.x - player.x) < 100 then                       -- pas un préchargement (à 500 cases)
            stats.dragon3D = stats.dragon3D + 1
            stats.anims3D[c.key:match("DBLF_(%a+)_%d+$") or c.key] = true
            local deg = (c.rot - (M.yawOffsetDeg or 0)) / (M.yawSign or 1)
            local hx, hy = math.cos(math.rad(deg)), math.sin(math.rad(deg))
            local p = M.points[c.key].saddle
            local sx = c.x + hx * p.x + hy * p.y
            local sy = c.y + hy * p.x - hx * p.y
            local sz = c.z + p.z
            if d and near(sx, player.x) and near(sy, player.y) and near(sz, player.z) then
                assert(near(hx, d.hx, 1e-4) and near(hy, d.hy, 1e-4), "angle 3D ≠ cap du dragon")
                found = true
            end
        end
    end
    return found
end

-- 2D : l'ancrage (la selle) de l'image du dragon tombe-t-il sur le cavalier ?
local function checkRider2D()
    local S = DragonBloodline.SPRITES
    local px, py = isoToScreenX(0, player.x, player.y, player.z), isoToScreenY(0, player.x, player.y, player.z)
    for _, c in ipairs(renderCalls) do
        local anim, i, dir = (c.path or ""):match("DBL_(%a+)_(%d+)_(%d)%.png$")
        if anim then
            local info = S.anims[anim][tonumber(i)][tonumber(dir)]
            local k = c.w / info.w
            if near(c.x + info.ax * k, px, 1e-4) and near(c.y + info.ay * k, py, 1e-4) then return true end
        end
    end
    return false
end

local function step(dt)
    clockMs = clockMs + dt * 1000
    worldHours = worldHours + dt / 150      -- 1 h de jeu = 150 s réelles (journée d'1 h)
    fire("OnPlayerUpdate", player)
    -- règle du jeu (PlayerSitOnGroundState.execute) : assis + touche de déplacement → il se relève,
    -- sauf si les déplacements sont bloqués (IsoPlayer.pressedMovement renvoie false)
    if player.sit and not player.block and (keys[17] or keys[31] or keys[30] or keys[32]) then
        player.sit = false
        player.stoodUp = (player.stoodUp or 0) + 1
    end
    if player.z > 0 then player.z = math.max(0, player.z - 0.3) end   -- chute appliquée par le jeu
    fire("OnTick", 0)
    -- dessin du monde, puis de l'interface
    frameCalls = {}
    local fx, fy, fz = math.floor(player.x), math.floor(player.y), math.floor(player.z)
    fire("RenderOpaqueObjectsInWorld", 0, fx, fy, fz, square(fx, fy, fz))
    local n0 = #frameCalls
    fire("RenderOpaqueObjectsInWorld", 1, fx, fy, fz, square(fx, fy, fz))
    assert(#frameCalls == n0, "dessin 3D pour le joueur 1")
    if not opt3D then assert(n0 == 0, "Render3DItem appelé alors que l'option 3D est décochée") end
    local mounted = DBL and DBL.Ride and DBL.Ride.isMounted()
    local d = mounted and DBL.Ride.getDragon() or nil
    local ok3D = checkRider3D(d)
    renderCalls = {}
    REND.frameDraws = 0
    fireDrawn = false
    fire("OnPreUIDraw")
    -- DBL_Render appelle DBL.Fire.draw() à la fin de son dessin ; sinon le banc l'appelle ici
    if DBL and DBL.Fire and not fireDrawn then DBL.Fire.draw() end
    assert(not REND.additive, "mode additif laissé actif après le dessin")
    frameMaxDraws = math.max(frameMaxDraws, REND.frameDraws)
    if d then
        stats.mountedFrames = stats.mountedFrames + 1
        local s = DBL.Render.saddleWorld(d)
        assert(near(player.x, s.x, 1e-9) and near(player.y, s.y, 1e-9) and near(player.z, s.z, 1e-9),
            "cavalier pas sur la selle au moment du dessin")
        assert(player.vars.DBL_Riding == true, "monté sans la pose de cavalier")
        assert(player.tdir and near(player.tdir[1], d.hx) and near(player.tdir[2], d.hy),
            "le cavalier ne regarde pas dans la direction du dragon")
        local a = math.deg(math.atan2(player.tdir[2], player.tdir[1])) % 45
        if a > 1 and a < 44 then stats.between = stats.between + 1 end     -- entre deux des 8 directions
        local ok2D = checkRider2D()
        if ok3D then stats.rider3D = stats.rider3D + 1 end
        if ok2D then stats.rider2D = stats.rider2D + 1 end
        if not ok3D and not ok2D then stats.unseen = stats.unseen + 1 end
        -- le jeu ne dessine le cavalier que si sa case courante est à l'écran, à l'étage de la CASE
        -- (FBORenderCell.renderPlayer → IsoGridSquare.IsOnScreen) : en l'air, elle doit être à son étage, sinon
        -- c'est la case du sol, loin sous lui (Knox Parachute, test en jeu du 2026-11-29)
        if player.z >= 1 then
            local cur = player:getCurrentSquare()
            local gap = cur and (player.z - cur:getZ()) or 99
            stats.ownGap = math.max(stats.ownGap or 0, gap)
            if gap >= 1 then stats.ownHidden = (stats.ownHidden or 0) + 1 end
        end
        if ok3D and ok2D then error("dragon monté dessiné en 3D et en 2D à la fois") end
        if ok3D and not DBL.Ride.isGrounded(d) then
            stats.bobMin = math.min(stats.bobMin, player.z - d.z)
            stats.bobMax = math.max(stats.bobMax, player.z - d.z)
        end
    end
end

local function run(seconds, dt)
    dt = dt or 0.033
    for _ = 1, math.floor(seconds / dt) do step(dt) end
end
local function press(k) fire("OnKeyPressed", k) end
local function dragonsState()
    local out = {}
    for _, d in pairs(ModData.getOrCreate("DragonBloodline").dragons or {}) do
        table.insert(out, string.format("#%d %s (%.1f,%.1f z=%.2f)", d.id, d.state, d.x, d.y, d.z))
    end
    return table.concat(out, " ; ")
end
local function setKeys(t) local out = {}; for k in pairs(t) do table.insert(out, k) end; return table.concat(out, " ") end

-- ------------------------------------------------------------------ chargement
local realPrint = print
print = function(s) realPrint("   " .. tostring(s)) end
require "DragonBloodline/DBL_Client"
require "DragonBloodline/DBL_Fire"        -- le jeu charge tous les fichiers de lua/client
require "DragonBloodline/DBL_Server"      -- puis ceux de lua/server (en solo aussi, au chargement de la partie)
print = realPrint
DBL = DragonBloodline
assert(DBL.MODEL and DBL.MODEL.anims and DBL.MODEL.points, "données du modèle 3D (MODEL)")
assert(DBL.SPRITES and DBL.SPRITES.anims, "données des images 2D (SPRITES)")
local nFrames = 0
for _, a in pairs(DBL.MODEL.anims) do
    for _, k in ipairs(a.frames) do
        if not modelFrames[k] then nFrames = nFrames + 1 end
        modelFrames[k] = true
        assert(DBL.MODEL.points[k] and DBL.MODEL.points[k].saddle and DBL.MODEL.points[k].mouth, "points de " .. k)
    end
end
print(string.format("données : %s ; %d images 3D ; selle posée %.2f étage", USE_REAL and "fichiers du mod" or "tests/fixtures",
    nFrames, DBL.saddleLevels()))
assert(DBL.Fire and DBL.Fire.breath and DBL.Fire.draw, "DBL_Fire")
do
    local realDraw = DBL.Fire.draw
    DBL.Fire.draw = function() fireDrawn = true; return realDraw() end
end

-- ------------------------------------------------------------------ scénario 1 : dragonnier (3D)
print("== scénario 1 : dragonnier, option 3D cochée")
player = newPlayer(true)
fire("OnCreatePlayer", 0, player)
run(5)
local warmCalls = stats.calls3D
local warmSeen = 0
for _ in pairs(items) do warmSeen = warmSeen + 1 end
print(string.format("préchargement : %d appels, %d images différentes sur %d", warmCalls, warmSeen, nFrames))
assert(warmSeen == nFrames, "préchargement incomplet")
press(Keyboard.KEY_LEFT)          -- appel
print("après appel : " .. dragonsState())
run(25)
print("après 25 s : " .. dragonsState())
local d = DBL.Ride.nearestLanded(player, 6)
assert(d, "aucun dragon posé près du joueur")
assert(DBL.World.pose(d).anim == "idle", "dragon posé : animation " .. tostring(DBL.World.pose(d).anim))
local menu = { opts = {} }
function menu:addOption(t, a, f, b) local o = { text = t, f = f, a = a, b = b }; table.insert(self.opts, o); return o end
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
for _, o in ipairs(menu.opts) do print("menu : " .. o.text .. (o.notAvailable and " (grisé)" or "")) end
press(Keyboard.KEY_LEFT)          -- monter
assert(DBL.Ride.isMounted(), "pas monté")
assert(player.sit and player.noclip and player.ign and player.block, "état monté incomplet")
assert(player.vars.DBL_Riding == true, "pose de cavalier absente")
run(0.5)
keys[17] = true; keys[200] = true  -- avant + monter
run(3)
keys[200] = nil
print(string.format("en vol : joueur %.1f,%.1f z=%.2f cap %.2f,%.2f ; %s", player.x, player.y, player.z,
    player.tdir[1], player.tdir[2], dragonsState()))
assert(player.sit and (player.stoodUp or 0) == 0, "le cavalier s'est relevé en dirigeant le dragon")
assert(player.z > 3, "le dragon n'a pas pris d'altitude")
keys[42] = true; run(2); keys[42] = nil
keys[30] = true; run(1.5); keys[30] = nil   -- virage : cap continu, pas seulement 8 directions
press(Keyboard.KEY_RIGHT)         -- souffle
run(1.5)
keys[17] = nil
press(Keyboard.KEY_LEFT)          -- descendre du dragon en l'air : refusé
assert(DBL.Ride.isMounted(), "descendu en l'air")
keys[208] = true; run(6); keys[208] = nil
print(string.format("posé : joueur z=%.2f ; %s", player.z, dragonsState()))
press(Keyboard.KEY_LEFT)          -- descendre
assert(not DBL.Ride.isMounted(), "toujours monté")
assert(player.z == 0 and not player.noclip and not player.ign and not player.block and not player.sit, "état après descente")
print(string.format("descendu : joueur %.1f,%.1f z=%.2f fallTime=%s", player.x, player.y, player.z, tostring(player.fallTime)))
assert(player.vars.DBL_Riding == true, "pose retirée trop tôt (avant que le personnage se relève)")
run(2)
assert(player.vars.DBL_Riding == nil, "pose de cavalier pas retirée après la descente")
-- sauvegarde en vol puis rechargement
press(Keyboard.KEY_LEFT); keys[200] = true; run(2); keys[200] = nil
local zSaved = DBL.Ride.getDragon().z
DBL.Ride.dragonId = nil           -- comme après un rechargement de Lua
player.vars = {}; player.sit = false
fire("OnCreatePlayer", 0, player)
assert(DBL.Ride.isMounted() and near(DBL.Ride.getDragon().z, zSaved) and near(player.z, DBL.Render.saddleWorld(DBL.Ride.getDragon()).z),
    "reprise du vol après chargement")
assert(player.vars.DBL_Riding == true and player.sit, "pose de cavalier après chargement")
print("reprise après chargement : ok, z=" .. string.format("%.2f", player.z))

-- option 3D décochée : images 2D, le cavalier sur la selle de l'image
print("== option 3D décochée (images 2D)")
local before3D, before2D = stats.calls3D, stats.rider2D
opt3D = false
keys[17] = true; run(2); keys[17] = nil
run(0.5)
print(string.format("2D : %d images avec le cavalier sur la selle, %d appels 3D", stats.rider2D - before2D, stats.calls3D - before3D))
assert(stats.calls3D == before3D, "Render3DItem appelé en 2D")
assert(stats.rider2D - before2D > 60, "dragon monté pas dessiné en 2D")
opt3D = true
run(0.5)

keys[208] = true; run(8); keys[208] = nil; press(Keyboard.KEY_LEFT)
-- souffle à basse altitude sur les zombies (101..106, 90)
press(Keyboard.KEY_LEFT); player.x = 0; keys[200] = true; run(0.4); keys[200] = nil
local dd = DBL.Ride.getDragon(); dd.x, dd.y, dd.hx, dd.hy = 96, 90, 1, 0
DBL.Ride.breathReady = 0; press(Keyboard.KEY_RIGHT); run(1.5)
local m = DBL.Render.mouthWorld(dd)
assert(m.x > dd.x + 2 and near(m.y, dd.y, 0.5), "gueule pas devant le dragon")
keys[208] = true; run(4); keys[208] = nil; press(Keyboard.KEY_LEFT)
-- mort en vol
press(Keyboard.KEY_LEFT); keys[200] = true; run(1); keys[200] = nil
fire("OnPlayerDeath", player)
assert(not DBL.Ride.isMounted(), "toujours monté après la mort")
assert(player.vars.DBL_Riding == nil, "pose de cavalier gardée après la mort")
print("zombies en feu : " .. (function() local n = 0; for _, z in ipairs(zombies) do if z.fire then n = n + 1 end end; return n end)() .. " ; feux au sol : " .. fires)
print(string.format("monté : %d images, cavalier sur la selle de l'image 3D %d fois, 2D %d fois, invisible %d fois",
    stats.mountedFrames, stats.rider3D, stats.rider2D, stats.unseen))
print(string.format("selle de l'image - selle moyenne en vol : %.3f .. %.3f étage", stats.bobMin, stats.bobMax))
print("animations 3D dessinées : " .. setKeys(stats.anims3D))
print(string.format("cavalier tourné entre deux des 8 directions : %d images", stats.between))
assert(stats.between > 10, "le cavalier ne suit pas le cap continu du dragon")
assert(stats.unseen == 0, "dragon monté ni en 3D ni en 2D")
print(string.format("cavalier dessiné chez lui (case à son étage) : caché %d images, écart max %.2f étage, %d cases d'air créées",
    stats.ownHidden or 0, stats.ownGap or 0, airCount))
assert((stats.ownHidden or 0) == 0, string.format("cavalier pas dessiné chez lui sur %d images : sa case est jusqu'à %.2f étage(s) "
    .. "sous lui (Ride.keepVisible)", stats.ownHidden or 0, stats.ownGap or 0))
assert(stats.rider3D > 200, "trop peu d'images 3D avec le cavalier sur la selle")
assert(stats.bobMax - stats.bobMin > 0.01, "le cavalier ne suit pas le mouvement de la selle")
for _, a in ipairs({ "idle", "takeoff", "fly", "glide" }) do
    assert(stats.anims3D[a], "animation 3D jamais dessinée : " .. a)
end
for _, z in ipairs(zombies) do
    assert(not z.fire or z.spread == 0, "zombie en feu qui peut encore allumer des feux")
end

-- ------------------------------------------------------------------ scénario 2 : personnage ordinaire
print("== scénario 2 : personnage sans la lignée")
md = {}
DBL.World.anim = {}
stats.anims3D = {}
player = newPlayer(false)
fire("OnCreatePlayer", 0, player)
press(Keyboard.KEY_LEFT)          -- appel refusé
local t = 0
while #player.wounds == 0 and t < 4000 do run(1); t = t + 1 end
print(string.format("blessures après %d s : %s ; %s", t, table.concat(player.wounds, ", "), dragonsState()))
assert(#player.wounds > 0, "jamais attaqué")
run(1)
print("animations 3D dessinées : " .. setKeys(stats.anims3D))
assert(stats.anims3D.attack, "animation d'attaque jamais dessinée")
assert(stats.anims3D.glide, "piqué sans l'animation plané")
run(400)
print("plus tard : " .. dragonsState())
-- à l'abri : le dragon renonce
player.wounds = {}
player.x, player.y = 122.5, 102.5
run(2000)
print("à l'abri pendant 2000 s, blessures : " .. #player.wounds)
assert(#player.wounds == 0, "attaqué à l'abri")

-- ------------------------------------------------------------------ scénario 3 : données générées absentes
print("== scénario 3 : sans DBL_ModelData.lua ni DBL_SpriteData.lua (rien ne doit planter)")
local savedM, savedS = DragonBloodline.MODEL, DragonBloodline.SPRITES
DragonBloodline.MODEL, DragonBloodline.SPRITES = nil, nil
md = {}
DBL.World.anim = {}
player = newPlayer(true)
fire("OnCreatePlayer", 0, player)
run(11)
press(Keyboard.KEY_LEFT); run(25)
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "pas monté sans les données")
keys[17] = true; keys[200] = true; run(3); keys[17] = nil; keys[200] = nil
local d3 = DBL.Ride.getDragon()
assert(near(player.z, d3.z, 1e-9) and near(player.x, d3.x, 1e-9), "sans modèle, le cavalier doit être sur (x, y, z) du dragon")
keys[208] = true; run(6); keys[208] = nil; press(Keyboard.KEY_LEFT)
assert(not DBL.Ride.isMounted(), "toujours monté sans les données")
print("sans données : ok, selle posée " .. DBL.saddleLevels() .. " étage")
DragonBloodline.MODEL, DragonBloodline.SPRITES = savedM, savedS

-- ------------------------------------------------------------------ scénario 4 : le souffle de feu
print("== scénario 4 : souffle de feu (dessin à chaque image)")
local Fire = DBL.Fire
local function settle(sec) run(sec or 12) end
settle()                                  -- fin des souffles des scénarios précédents
md = {}
DBL.World.anim = {}
SandboxVars.DragonBloodline.WildDragons = 0
player = newPlayer(true)
player.x, player.y = 80.5, 80.5
local function quiet() return not Fire.busy() end
assert(quiet(), "effets encore actifs avant le scénario 4")
local function partsCount()
    local n = 0; for _, l in pairs(Fire.parts) do n = n + #l end; return n
end
-- a) souffle du dragon monté, à 6 étages, de nuit : toute la durée, dessin à chaque image
daylight = 0.0
local function soundsNow() local t = {}; for k, v in pairs(sounds) do t[k] = v end; return t end
local function played(since, name) return (sounds[name] or 0) - (since[name] or 0) end
local snd = soundsNow()
local dr = { id = 900, state = "pass", x = 70, y = 80, z = 6, hx = 1, hy = 0, ground = 0 }
local b = Fire.breath(dr, 82, 80, 0, 1.2, {})
assert(b and b.v0 > 0 and not b.attack and b.fires == true, "souffle du cavalier")
local maxParts, maxDraws, frames, toggles0 = 0, 0, 0, REND.toggles
for _ = 1, 45 do                          -- 1,5 s : le dragon avance pendant le souffle
    dr.x = dr.x + 7 * 0.033
    run(0.033)
    frames = frames + 1
    maxParts = math.max(maxParts, partsCount())
    maxDraws = math.max(maxDraws, REND.frameDraws)
end
assert(b.hit, "le jet n'a jamais touché le sol")
print(string.format("souffle : impact à %.1f,%.1f après %.2f s ; jusqu'à %d particules, %d quads par image (budget 320)",
    b.ix, b.iy, b.hitT, maxParts, maxDraws))
assert(maxDraws <= 320, "trop de quads par image : " .. maxDraws)
assert(REND.toggles - toggles0 >= 4 * frames - 4, "le mode additif n'est pas activé puis coupé à chaque image")
assert(played(snd, "DBL_Fire") >= 1 and played(snd, "CampfireLight") >= 1 and played(snd, "FlameTrapExplode") >= 1,
    "sons du souffle")
assert(lightsTotal > 0 and lightsMaxAlive <= 6, "lumières du jeu")
print(string.format("lumières : %d allumées, au plus %d en même temps ; feux au sol allumés : %d (cases en feu : %d)",
    lightsTotal, lightsMaxAlive, #Fire.groundFires, burningSquares()))
assert(#Fire.groundFires >= 1 and firesInWorld() == #Fire.groundFires, "feux au sol")
for _, g in ipairs(Fire.groundFires) do
    assert(g.obj.perm and g.obj.md and g.obj.md.DBL_fire == true, "feu au sol non marqué")
    local dx, dy = g.x + 0.5 - player.x, g.y + 0.5 - player.y
    assert(math.abs(dx) >= 2 or math.abs(dy) >= 2, "feu sous les pieds du joueur")
end
-- un zombie qui entre dans un feu prend feu : il ne doit pas pouvoir allumer de vrai feu
local zg = Fire.groundFires[1]
local walker = zombies[1]
walker.x, walker.y, walker.fire, walker.spread = zg.x + 0.5, zg.y + 0.5, true, 6
run(0.5)
assert(walker.spread == 0, "zombie enflammé par un feu au sol : propagation pas coupée")
-- pause : rien ne bouge
local before = partsCount()
isGamePaused = function() return true end
run(1)
isGamePaused = function() return false end
assert(partsCount() == before, "le feu a bougé pendant la pause")
run(10)
assert(#Fire.breaths == 0 and #Fire.groundFires == 0, "souffle ou feux au sol pas terminés")
assert(firesInWorld() == 0 and burningSquares() == 0, "feu permanent resté dans le monde")
assert(#(DBL.store().groundFires or {}) == 0, "feu encore noté dans les données de la partie")
print("après 10 s : plus de feu au sol, plus de case en feu ; " .. Fire.stats.removed .. " feux retirés")

-- b) sauvegarde pendant que les feux brûlent : ils sont retirés avant l'écriture du monde
daylight = 0.9
b = Fire.breath(dr, dr.x + 12, 80, 0, 1.2, {})
run(1.0)
assert(#Fire.groundFires >= 1, "pas de feu au sol avant la sauvegarde")
fire("OnSave")
assert(#Fire.groundFires == 0 and firesInWorld() == 0 and burningSquares() == 0, "feu resté après OnSave")
assert(#(DBL.store().groundFires or {}) == 0, "feu noté après OnSave")
print("sauvegarde pendant le souffle : feux retirés")
run(4)

-- c) feu déchargé avec sa case : noté, puis retiré quand la case revient
b = Fire.breath(dr, dr.x + 12, 80, 0, 1.2, {})
run(1.0)
assert(#Fire.groundFires >= 1, "pas de feu au sol")
local gone = Fire.groundFires[1]
local key = sqKey(gone.x, gone.y, gone.z)
unloaded[key] = true                     -- le joueur s'éloigne : la case est déchargée avec le feu
run(9)
assert(#Fire.groundFires == 0, "feux au sol pas terminés")
assert(#DBL.store().groundFires == 1, "le feu d'une case déchargée doit rester noté")
-- au chargement de la partie, un autre objet feu (relu de la sauvegarde) revient sur la case
unloaded[key] = nil
local saved = IsoFire.new({}, square(gone.x, gone.y, gone.z))
saved:getModData().DBL_fire = true
square(gone.x, gone.y, gone.z):AddTileObject(saved)
local campfire = IsoFire.new({}, square(gone.x + 3, gone.y, 0))      -- un feu de camp voisin : à garder
square(gone.x + 3, gone.y, 0):AddTileObject(campfire)
fire("OnGameStart")
run(1.5)
assert(#DBL.store().groundFires == 0, "feu noté pas retiré au chargement")
assert(firesInWorld() == 1 and campfire.square ~= nil, "seul le feu de camp doit rester")
square(gone.x + 3, gone.y, 0):transmitRemoveItemFromSquare(campfire)
print("feu d'une case déchargée : retiré quand la case revient ; feu de camp voisin intact")

-- d) attaque d'un dragon sauvage sur le joueur : jet visé sur lui, pas de feux au sol
snd = soundsNow()
local made = firesMade
local wild = { id = 901, state = "dive", x = player.x - 1.5, y = player.y, z = 1.2, hx = 1, hy = 0, ground = 0 }
b = Fire.breath(wild, player.x, player.y, 0, 1.0, { attack = true, target = player })
assert(b.attack and not b.fires, "attaque : pas de feux au sol")
for _ = 1, 30 do wild.x = wild.x + 0.3; wild.z = wild.z + 0.05; run(0.033) end
assert(b.hit and played(snd, "MolotovCocktailExplode") >= 1, "attaque : impact et son")
assert(math.abs(b.ix - player.x) < 2.5 and math.abs(b.iy - player.y) < 2.5, "attaque : le jet doit toucher le joueur")
run(4)
assert(firesMade == made, "l'attaque ne doit pas allumer de feu")
assert(#Fire.breaths == 0 and partsCount() == 0, "souffle ou particules encore actifs")
run(17)                                   -- les traces brûlées s'effacent en 20 s
assert(not Fire.busy(), "effets encore actifs après 20 s")
print(string.format("attaque : impact à %.1f m du joueur, aucun feu au sol", math.sqrt((b.ix - player.x) ^ 2 + (b.iy - player.y) ^ 2)))
print(string.format("feu : au plus %d quads par image (toutes images), %d lumières au total, au plus %d vivantes",
    frameMaxDraws, lightsTotal, lightsMaxAlive))

local n = 0
for p in pairs(texs) do
    n = n + 1
    assert(not p:find("_M%.png$"), "image « montée » (_M) demandée : " .. p)
end
-- ------------------------------------------------------------------ scénario 5 : toits et vrais feux
print("== scénario 5 : survol d'un bâtiment (toit à l'étage 2) et souffle qui l'enflamme")
md = {}
DBL.World.anim = {}
SandboxVars.DragonBloodline.WildDragons = 1
player = newPlayer(true)
player.x, player.y = 104.5, 102.5
fire("OnCreatePlayer", 0, player)
run(11)
press(Keyboard.KEY_LEFT); run(30)                 -- appel, le dragon se pose
press(Keyboard.KEY_LEFT)                          -- monter
assert(DBL.Ride.isMounted(), "scénario 5 : pas monté")
local dz = DBL.Ride.getDragon()
local saddle = DBL.saddleLevels()
-- vers l'est (+x) : droite + arrière ; le dragon décolle tout seul et doit passer au-dessus du toit
dz.y = 102.5; dz.hx, dz.hy = 1, 0
local over, worst = 0, 99
keys[32] = true; keys[31] = true
for _ = 1, 400 do
    if player.x > 127 then break end
    run(0.033)
    local fx, fy = math.floor(player.x), math.floor(player.y)
    if fx >= 120 and fx <= 125 and fy >= 100 and fy <= 105 then
        over = over + 1
        worst = math.min(worst, dz.z - saddle)                 -- pieds du dragon (la selle oscille un peu en vol)
        assert(player.z >= 3 + saddle - 0.1, "cavalier dans le toit")
    end
end
keys[32] = nil; keys[31] = nil
print(string.format("au-dessus du bâtiment : %d images, pieds du dragon au plus bas à l'étage %.2f (toit : étage 2) ; arrivée %.1f,%.1f z=%.2f",
    over, worst, player.x, player.y, player.z))
assert(over > 10, "le dragon n'a pas survolé le bâtiment")
assert(worst >= 3 - 0.01, "le dragon est passé dans le toit")
-- au-dessus du toit, on ne peut pas descendre dans le toit, ni descendre du dragon
dz.x, dz.y = 122.5, 102.5
run(0.5)
keys[208] = true; run(3); keys[208] = nil
assert(player.z >= 3 + saddle - 0.01, string.format("descendu dans le toit : z=%.2f", player.z))
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "descendu du dragon au-dessus d'un toit")
-- souffle vers l'est depuis l'ouest du bâtiment, à hauteur du toit
dz.x, dz.y, dz.z = 114.5, 102.5, 3.2; dz.hx, dz.hy = 1, 0
DBL.Ride.vx, DBL.Ride.vy = 0, 0
realFires = {}
run(4)                                             -- recharge du souffle
press(Keyboard.KEY_RIGHT)
run(1.5)
local roofs, rooms, nearP = 0, 0, 0
for _, f in ipairs(realFires) do
    if f.z == 2 then roofs = roofs + 1 elseif f.z == 1 then rooms = rooms + 1 end
    if math.abs(f.x + 0.5 - player.x) < 2.5 and math.abs(f.y + 0.5 - player.y) < 2.5 then nearP = nearP + 1 end
end
print(string.format("souffle sur le bâtiment : %d vrais feux (toit %d, étage sous le toit %d)", #realFires, roofs, rooms))
assert(#realFires >= 2 and #realFires <= 4, "nombre de vrais feux par souffle")
assert(roofs >= 1 and rooms >= 1, "le toit et l'étage sous le toit doivent prendre feu")
assert(nearP == 0, "feu allumé à côté du cavalier")
-- l'arbre (130,102) : souffle depuis le côté est du bâtiment, à 1,8 étage (sous le toit, plus de bâtiment devant)
dz.x, dz.y, dz.z = 126.5, 102.5, 1.8; dz.hx, dz.hy = 1, 0
realFires = {}
run(4)
press(Keyboard.KEY_RIGHT)
run(1.5)
local treeLit = false
for _, f in ipairs(realFires) do if f.x == 130 and f.y == 102 and f.z == 0 then treeLit = true end end
assert(treeLit, "l'arbre devant le dragon doit prendre feu")
-- option désactivée : aucun vrai feu
SandboxVars.DragonBloodline.BreathBurns = false
realFires = {}
run(4)
press(Keyboard.KEY_RIGHT)
run(1.5)
assert(#realFires == 0, "option « Le souffle brûle » désactivée : aucun vrai feu")
SandboxVars.DragonBloodline.BreathBurns = true
print("arbre en feu ; option désactivée : aucun feu")

local s = {}; for k, v in pairs(sounds) do table.insert(s, k .. "=" .. v) end
print("dessins 2D : " .. draws .. " ; appels 3D : " .. stats.calls3D .. " ; textures : " .. n .. " ; sons : " .. table.concat(s, " "))
assert((sounds.DBL_Wing or 0) > 0, "aucun son d'aile")
assert(netCalls == 0, "fonction réseau du jeu appelée en solo (" .. netCalls .. " fois)")
print("OK")
