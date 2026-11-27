-- Banc d'essai hors jeu du mod Dragon Bloodline : simule l'API du jeu (le strict nécessaire) et déroule
-- trois scénarios. Usage : lua sim_dbl.lua <dossier media/lua>
local ROOT = arg[1]
-- Kahlua n'a pas ces fonctions : on les retire pour qu'un appel plante ici aussi.
next = nil
local real_random = math.random
math.random = nil
table.sort = nil
math.atan2 = function(y, x) return math.atan(y, x) end   -- Kahlua a atan2 (Lua 5.5 non)

local handlers = {}
Events = setmetatable({}, { __index = function(t, k)
    local e = { Add = function(f) handlers[k] = handlers[k] or {}; table.insert(handlers[k], f) end,
                Remove = function() end }
    rawset(t, k, e); return e end })
local function fire(name, ...)
    for _, f in ipairs(handlers[name] or {}) do f(...) end
end

local loaded = {}
function require(name)
    if loaded[name] then return end
    loaded[name] = true
    if name == "PZAPI/ModOptions" then return end
    for _, sub in ipairs({ "shared", "client", "server" }) do
        local p = ROOT .. "/" .. sub .. "/" .. name .. ".lua"
        local f = io.open(p)
        if f then f:close(); dofile(p); return end
    end
    error("module not found: " .. name)
end

-- ------------------------------------------------------------------ API simulée
local LOG = {}
local function say(s) print("   | " .. s) end
getDebug = function() return true end
isClient = function() return false end
isServer = function() return false end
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
                                    RidersAreSafe = true, FlightSpeed = 1.0, BreathSetsFires = true,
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
getCore = function() return {
    getKey = function(self, n) return KEYMAP[n] or 0 end,
    getScreenWidth = function() return 1920 end, getScreenHeight = function() return 1080 end,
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
IsoFireManager = { StartFire = function(cell, sq, b, e) fires = fires + 1 end }
local TRAIT = { id = "dragonbloodline:dragonrider" }
ResourceLocation = { of = function(s) return s end }
CharacterTrait = { get = function(rl) assert(rl == "dragonbloodline:dragonrider"); return TRAIT end }

-- monde : sol à z = 0 partout, un bâtiment de 2 étages en 120..125. Les cases sont gardées (objets posés,
-- drapeaux) ; une case de « unloaded » n'est pas chargée (getGridSquare renvoie nil).
IsoFlagType = { burning = "burning", smoke = "smoke", water = "water" }
local squares, unloaded = {}, {}
local function sqKey(x, y, z) return x .. "," .. y .. "," .. z end
local function square(x, y, z)
    x, y, z = math.floor(x), math.floor(y), math.floor(z)
    local key = sqKey(x, y, z)
    if unloaded[key] then return nil end
    local sq = squares[key]
    if sq ~= nil then return sq or nil end
    local inBuilding = x >= 120 and x <= 125 and y >= 100 and y <= 105
    if z > 0 and not (inBuilding and z <= 1) then squares[key] = false; return nil end
    local objs, flags = {}, {}
    sq = {
        objs = objs, flags = flags,
        TreatAsSolidFloor = function() return true end, getFloor = function() return {} end,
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
    getZombieList = function() return { size = function() return #zombies end, get = function(_, i) return zombies[i + 1] end } end,
    getLamppostPositions = function() return lamppostStack end,
} end
local sounds = {}
getWorld = function() return { getFreeEmitter = function(self, x, y, z)
    return { playSound = function(_, name) sounds[name] = (sounds[name] or 0) + 1; return 1 end }
end } end
-- dessin : 10 arguments (image ordinaire) hors du mode additif, 21 arguments (quad tourné du feu) dedans
local draws, texs = 0, {}
local REND = { additive = false, toggles = 0, frameDraws = 0, fireQuads = 0 }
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
getTexture = function(p)
    texs[p] = true
    if p:sub(1, 15) == "media/textures/" then       -- fichier du mod : doit exister
        local w, h = pngSize(ROOT .. "/../" .. p:sub(7))
        if not w then return nil end
        if p:find("DragonBloodline/DBL_") and not p:find("DBL_fly") and not p:find("DBL_land") and not p:find("DBL_Shadow") then
            assert(w & (w - 1) == 0 and h & (h - 1) == 0, p .. " : taille " .. w .. "x" .. h .. " pas en puissances de 2")
        end
        return texture(p, w, h)
    end
    if p:match("^Fire_0[23]_%d+$") then return texture(p, 82, 113, 128, 256, 28, 143) end   -- images du jeu (Tiles2x)
    return texture(p, 64, 64)
end

-- joueur
local function newPlayer(rider)
    local p = { x = 100.5, y = 100.5, z = 0, md = {}, dir = 0, sit = false, noclip = false, ign = false,
                dead = false, fallTime = 0, wounds = {}, rider = rider, square = true }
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
    function p:getCurrentSquare() return square(math.floor(self.x), math.floor(self.y), math.floor(self.z)) end
    function p:getForwardDirection() return { getX = function() return 1 end, getY = function() return 0 end } end
    function p:setDirectionAngle(a) self.dir = a end
    function p:isSitOnGround() return self.sit end
    function p:reportEvent(e) if e == "EventSitOnGround" then self.sit = true end end
    function p:setVariable(k, v) if k == "forceGetUp" and v then self.sit = false end end
    function p:setBumpType(t) self.bump = t end
    function p:getBodyDamage() local me = self; return { getBodyPart = function(_, bpt)
        return { AddDamage = function(_, v) table.insert(me.wounds, bpt .. ":" .. v) end,
                 setCut = function() end, setScratched = function() end, setBurned = function() end }
    end } end
    function p:StopAllActionQueue() end
    function p:isNoClip() return self.noclip end
    function p:setNoClip(v, forced) assert(forced == true, "setNoClip sans isForced"); self.noclip = v end
    function p:setIgnoreMovement(v) self.ign = v end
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

local fireDrawn = false
local frameMaxDraws = 0
local function run(seconds, step)
    step = step or 0.033
    for _ = 1, math.floor(seconds / step) do
        clockMs = clockMs + step * 1000
        worldHours = worldHours + step / 150      -- 1 h de jeu = 150 s réelles (journée d'1 h)
        fire("OnPlayerUpdate", player)
        if player.z > 0 then player.z = math.max(0, player.z - 0.3) end   -- chute appliquée par le jeu
        fire("OnTick", 0)
        REND.frameDraws = 0
        fireDrawn = false
        fire("OnPreUIDraw")
        -- DBL_Render (v0.2) appelle DBL.Fire.draw() à la fin de son dessin ; sinon on l'appelle ici
        if DBL and DBL.Fire and not fireDrawn then DBL.Fire.draw() end
        assert(not REND.additive, "mode additif laissé actif après le dessin")
        frameMaxDraws = math.max(frameMaxDraws, REND.frameDraws)
        assert(not DBL or not DBL.Ride or not DBL.Ride.isMounted() or math.abs(player.z - DBL.Ride.getDragon().z) < 1e-9,
            "cavalier pas sur la selle au moment du dessin")
    end
end
local function press(k) fire("OnKeyPressed", k) end
local function dragonsState()
    local out = {}
    for _, d in pairs(ModData.getOrCreate("DragonBloodline").dragons or {}) do
        table.insert(out, string.format("#%d %s (%.1f,%.1f z=%.2f)", d.id, d.state, d.x, d.y, d.z))
    end
    return table.concat(out, " ; ")
end

-- ------------------------------------------------------------------ chargement
local realPrint = print
print = function(s) realPrint("   " .. tostring(s)) end
require "DragonBloodline/DBL_Client"
require "DragonBloodline/DBL_Fire"        -- le jeu charge tous les fichiers de lua/client
print = realPrint
DBL = DragonBloodline
assert(DBL.SPRITES and DBL.SPRITES.frames.fly0_M, "sprite data")
assert(DBL.Fire and DBL.Fire.breath and DBL.Fire.draw, "DBL_Fire")
do
    local realDraw = DBL.Fire.draw
    DBL.Fire.draw = function() fireDrawn = true; return realDraw() end
end

-- ------------------------------------------------------------------ scénario 1 : dragonnier
print("== scénario 1 : dragonnier")
player = newPlayer(true)
fire("OnCreatePlayer", 0, player)
run(5)
press(Keyboard.KEY_LEFT)          -- appel
print("après appel : " .. dragonsState())
run(25)
print("après 25 s : " .. dragonsState())
local d = DBL.Ride.nearestLanded(player, 6)
assert(d, "aucun dragon posé près du joueur")
local menu = { opts = {} }
function menu:addOption(t, a, f, b) local o = { text = t, f = f, a = a, b = b }; table.insert(self.opts, o); return o end
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
for _, o in ipairs(menu.opts) do print("menu : " .. o.text .. (o.notAvailable and " (grisé)" or "")) end
press(Keyboard.KEY_LEFT)          -- monter
assert(DBL.Ride.isMounted(), "pas monté")
assert(player.sit and player.noclip and player.ign, "état monté incomplet")
keys[17] = true; keys[200] = true  -- avant + monter
run(3)
keys[200] = nil
print(string.format("en vol : joueur %.1f,%.1f z=%.2f dir=%d ; %s", player.x, player.y, player.z, player.dir, dragonsState()))
assert(player.z > 3, "le dragon n'a pas pris d'altitude")
keys[42] = true; run(2); keys[42] = nil
press(Keyboard.KEY_RIGHT)         -- souffle
run(1.5)
keys[17] = nil
press(Keyboard.KEY_LEFT)          -- descendre du dragon en l'air : refusé
assert(DBL.Ride.isMounted(), "descendu en l'air")
keys[208] = true; run(6); keys[208] = nil
print(string.format("posé : joueur z=%.2f ; %s", player.z, dragonsState()))
press(Keyboard.KEY_LEFT)          -- descendre
assert(not DBL.Ride.isMounted(), "toujours monté")
assert(player.z == 0 and not player.noclip and not player.ign and not player.sit, "état après descente")
print(string.format("descendu : joueur %.1f,%.1f z=%.2f fallTime=%s", player.x, player.y, player.z, tostring(player.fallTime)))
run(2)
-- sauvegarde en vol puis rechargement
press(Keyboard.KEY_LEFT); keys[200] = true; run(2); keys[200] = nil
local zSaved = player.z
DBL.Ride.dragonId = nil           -- comme après un rechargement de Lua
fire("OnCreatePlayer", 0, player)
assert(DBL.Ride.isMounted() and player.z == zSaved, "reprise du vol après chargement")
print("reprise après chargement : ok, z=" .. string.format("%.2f", player.z))
keys[208] = true; run(8); keys[208] = nil; press(Keyboard.KEY_LEFT)
-- souffle à basse altitude sur les zombies (101..106, 90)
press(Keyboard.KEY_LEFT); player.x = 0; keys[200] = true; run(0.4); keys[200] = nil
local dd = DBL.Ride.getDragon(); dd.x, dd.y, dd.hx, dd.hy = 96, 90, 1, 0
DBL.Ride.breathReady = 0; press(Keyboard.KEY_RIGHT); run(1.5)
keys[208] = true; run(4); keys[208] = nil; press(Keyboard.KEY_LEFT)
-- mort en vol
press(Keyboard.KEY_LEFT); keys[200] = true; run(1); keys[200] = nil
fire("OnPlayerDeath", player)
assert(not DBL.Ride.isMounted(), "toujours monté après la mort")
print("zombies en feu : " .. (function() local n = 0; for _, z in ipairs(zombies) do if z.fire then n = n + 1 end end; return n end)() .. " ; feux au sol : " .. fires)
for _, z in ipairs(zombies) do
    assert(not z.fire or z.spread == 0, "zombie en feu qui peut encore allumer des feux")
end

-- ------------------------------------------------------------------ scénario 2 : personnage ordinaire
print("== scénario 2 : personnage sans la lignée")
md = {}
DBL.World.anim = {}
player = newPlayer(false)
fire("OnCreatePlayer", 0, player)
press(Keyboard.KEY_LEFT)          -- appel refusé
local t = 0
while #player.wounds == 0 and t < 2000 do run(1); t = t + 1 end
print(string.format("blessures après %d s : %s ; %s", t, table.concat(player.wounds, ", "), dragonsState()))
assert(#player.wounds > 0, "jamais attaqué")
run(400)
print("plus tard : " .. dragonsState())
-- à l'abri : le dragon renonce
player.wounds = {}
player.x, player.y = 122.5, 102.5
run(2000)
print("à l'abri pendant 2000 s, blessures : " .. #player.wounds)
assert(#player.wounds == 0, "attaqué à l'abri")

-- ------------------------------------------------------------------ scénario 3 : le souffle de feu
print("== scénario 3 : souffle de feu (dessin à chaque image)")
local Fire = DBL.Fire
local function settle(sec) run(sec or 12) end
settle()                                  -- fin des souffles des scénarios précédents
md = {}
DBL.World.anim = {}
SandboxVars.DragonBloodline.WildDragons = 0
player = newPlayer(true)
player.x, player.y = 80.5, 80.5
local function quiet() return not Fire.busy() end
assert(quiet(), "effets encore actifs avant le scénario 3")
local function partsCount()
    local n = 0; for _, l in pairs(Fire.parts) do n = n + #l end; return n
end
-- a) souffle du dragon monté, à 6 étages, de nuit : toute la durée, dessin à chaque image
daylight = 0.0
for k in pairs(sounds) do sounds[k] = nil end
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
assert((sounds.DBL_Fire or 0) >= 1 and (sounds.CampfireLight or 0) >= 1 and (sounds.FlameTrapExplode or 0) >= 1,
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
for k in pairs(sounds) do sounds[k] = nil end
local made = firesMade
local wild = { id = 901, state = "dive", x = player.x - 1.5, y = player.y, z = 1.2, hx = 1, hy = 0, ground = 0 }
b = Fire.breath(wild, player.x, player.y, 0, 1.0, { attack = true, target = player })
assert(b.attack and not b.fires, "attaque : pas de feux au sol")
for _ = 1, 30 do wild.x = wild.x + 0.3; wild.z = wild.z + 0.05; run(0.033) end
assert(b.hit and (sounds.MolotovCocktailExplode or 0) >= 1, "attaque : impact et son")
assert(math.abs(b.ix - player.x) < 2 and math.abs(b.iy - player.y) < 2, "attaque : le jet doit toucher le joueur")
run(4)
assert(firesMade == made, "l'attaque ne doit pas allumer de feu")
assert(#Fire.breaths == 0 and partsCount() == 0, "souffle ou particules encore actifs")
run(17)                                   -- les traces brûlées s'effacent en 20 s
assert(not Fire.busy(), "effets encore actifs après 20 s")
print(string.format("attaque : impact à %.1f m du joueur, aucun feu au sol", math.sqrt((b.ix - player.x) ^ 2 + (b.iy - player.y) ^ 2)))
print(string.format("feu : au plus %d quads par image (toutes images), %d lumières au total, au plus %d vivantes",
    frameMaxDraws, lightsTotal, lightsMaxAlive))

local n = 0; for _ in pairs(texs) do n = n + 1 end
local s = {}; for k, v in pairs(sounds) do table.insert(s, k .. "=" .. v) end
print("dessins : " .. draws .. " ; textures : " .. n .. " ; sons : " .. table.concat(s, " "))
print("OK")
