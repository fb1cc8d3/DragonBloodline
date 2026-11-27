-- Banc d'essai hors jeu du mod Dragon Bloodline : simule l'API du jeu (le strict nécessaire) et déroule
-- deux scénarios. Usage : lua sim_dbl.lua <dossier media/lua>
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
                                    RidersAreSafe = true, FlightSpeed = 1.0, BreathSetsFires = true } }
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
getClimateManager = function() return { getDayLightStrength = function() return 0.8 end,
    getFogIntensity = function() return 0.5 end, getAmbient = function() return 0.7 end } end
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

-- monde : sol à z = 0 partout, un bâtiment de 2 étages en 120..125
local function square(x, y, z)
    local inBuilding = x >= 120 and x <= 125 and y >= 100 and y <= 105
    if z > 0 and not (inBuilding and z <= 1) then return nil end
    return {
        TreatAsSolidFloor = function() return true end, getFloor = function() return {} end,
        isOutside = function() return not inBuilding end, getBuilding = function() return inBuilding and {} or nil end,
        isFree = function() return true end, getZ = function() return z end,
    }
end
local zombies = {}
for i = 1, 6 do
    local zz = { x = 100 + i, y = 90, z = 0, fire = false }
    function zz:getX() return self.x end
    function zz:getY() return self.y end
    function zz:getZ() return self.z end
    function zz:isDead() return false end
    function zz:SetOnFire() self.fire = true end
    table.insert(zombies, zz)
end
getCell = function() return {
    getGridSquare = function(self, x, y, z) return square(x, y, z) end,
    getZombieList = function() return { size = function() return #zombies end, get = function(_, i) return zombies[i + 1] end } end,
} end
local sounds = {}
getWorld = function() return { getFreeEmitter = function(self, x, y, z)
    return { playSound = function(_, name) sounds[name] = (sounds[name] or 0) + 1; return 1 end }
end } end
local draws, texs = 0, {}
getRenderer = function() return { render = function(self, ...)
    local n = select("#", ...)
    assert(n == 10, "render: " .. n .. " arguments")
    draws = draws + 1
end } end
getTexture = function(p) texs[p] = true; return { path = p } end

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
    return p
end
local player
getSpecificPlayer = function(i) return player end
getPlayer = function() return player end
isoToScreenX = function(i, x, y, z) return 960 + ((x - player.x) - (y - player.y)) * 64 end
isoToScreenY = function(i, x, y, z) return 540 + ((x - player.x) + (y - player.y)) * 32 - (z - player.z) * 192 end

local function run(seconds, step)
    step = step or 0.033
    for _ = 1, math.floor(seconds / step) do
        clockMs = clockMs + step * 1000
        worldHours = worldHours + step / 150      -- 1 h de jeu = 150 s réelles (journée d'1 h)
        fire("OnPlayerUpdate", player)
        if player.z > 0 then player.z = math.max(0, player.z - 0.3) end   -- chute appliquée par le jeu
        fire("OnTick", 0)
        fire("OnPreUIDraw")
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
print = realPrint
DBL = DragonBloodline
assert(DBL.SPRITES and DBL.SPRITES.frames.fly0_M, "sprite data")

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

local n = 0; for _ in pairs(texs) do n = n + 1 end
local s = {}; for k, v in pairs(sounds) do table.insert(s, k .. "=" .. v) end
print("dessins : " .. draws .. " ; textures : " .. n .. " ; sons : " .. table.concat(s, " "))
print("OK")
