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
-- formes des robes (0.4.3) : leurs données vont avec celles du modèle actuel ; avec les données d'essai, elles ne
-- sont pas chargées (les robes gardent alors la forme actuelle, Robes.shapeOf) : formes vérifiées avec « real »
local SHAPE_DATA = {}
for _, f in ipairs({ "massif", "elance", "belier" }) do
    SHAPE_DATA["DragonBloodline/DBL_ModelData_" .. f] = true
    SHAPE_DATA["DragonBloodline/DBL_SpriteData_" .. f] = true
end
local loaded = {}
function require(name)
    if loaded[name] then return end
    loaded[name] = true
    if name == "PZAPI/ModOptions" then return end
    if DATA[name] and not USE_REAL then
        dofile(HERE .. "/fixtures/" .. name:match("[^/]+$") .. ".lua")
        return
    end
    if SHAPE_DATA[name] and not USE_REAL then return end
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
-- texte : la clé ; avec des arguments, « clé(arg1,arg2) » (pour vérifier ce qui est passé aux textes à %1, %2)
getText = function(k, ...)
    local n = select("#", ...)
    if n == 0 then return k end
    local t = {}
    for i = 1, n do t[i] = tostring((select(i, ...))) end
    return k .. "(" .. table.concat(t, ",") .. ")"
end
ZombRand = function(a, b)
    if b == nil then return real_random(0, a - 1) end
    return real_random(a, b - 1)
end
ZombRandFloat = function(a, b) return a + (b - a) * real_random() end
local clockMs = 0
local worldHours = 100
getTimestampMs = function() return clockMs end
getGameTime = function() return { getWorldAgeHours = function() return worldHours end,
                                   getHour = function() return math.floor(worldHours % 24) end } end
-- Progression = false : les scénarios 1 à 5 vérifient le vol et le souffle de la 0.3 (option désactivée = tout
-- débloqué comme au niveau 10)
SandboxVars = { DragonBloodline = { WildDragons = 1, PassHours = 4.0, AttackChance = 100, AttackDamage = 1.0,
                                    RidersAreSafe = true, FlightSpeed = 1.0, BreathBurns = true,
                                    GroundFires = true, Progression = false, SkillXP = 1.0, BreathCharges = 3,
                                    BreathRechargeMinutes = 20, BreathMaxZombies = 6, Robes = false,
                                    -- 0.5 : besoins neutres pour les scénarios d'avant (les scénarios des besoins les activent)
                                    HungerRate = 0, DragonDamage = 0, BondRate = 1.0, Mood = false, DragonCanDie = false, FeedOthers = false } }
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
local halos = {}                  -- textes au-dessus du joueur, dans l'ordre
HaloTextHelper = {
    addGoodText = function(p, t) say("HALO+ " .. t); table.insert(halos, t) end,
    addBadText = function(p, t) say("HALO- " .. t); table.insert(halos, t) end,
    addText = function(p, t) say("HALO " .. t); table.insert(halos, t) end,
}
ISWorldObjectContextMenu = { addToolTip = function() return {} end, setTest = function() return true end }
-- menus clic droit (ISContextMenu) : options gardées dans opts ; sous-menus (addSubMenu) dans option.sub
local function newMenu()
    local m = { opts = {} }
    function m:addOption(t, a, f, b, c) local o = { text = t, f = f, a = a, b = b, c = c }; table.insert(self.opts, o); return o end
    function m:addSubMenu(o, sub) o.sub = sub end
    return m
end
ISContextMenu = { getNew = function(self, parent) return newMenu() end }
-- l'option dont le texte commence par pattern (sous-menus compris), ou nil
local function findOpt(menu, pattern)
    for _, o in ipairs(menu.opts) do
        if o.text:find(pattern) then return o end
        if o.sub then
            local r = findOpt(o.sub, pattern)
            if r then return r end
        end
    end
    return nil
end
BodyPartType = setmetatable({}, { __index = function(t, k) return "BPT_" .. k end })
local fires = 0
local realFires = {}              -- vrais feux du jeu allumés par le souffle (IsoFireManager.StartFire)
IsoFireManager = { StartFire = function(cell, sq, b, e)
    assert(cell and sq and b == true and e == 100, "StartFire(cellule, case, true, 100)")
    fires = fires + 1
    table.insert(realFires, { x = sq:getX(), y = sq:getY(), z = sq:getZ() })
end }
-- compétence du mod (media/perks.txt) : le jeu la crée au démarrage (CustomPerks.init) ; paliers × 1,5
-- (PerkFactory.AddPerk) ; Perks.FromString d'un nom inconnu → Perks.MAX (recherche 09 § A.1, A.2)
local PERK_XP = { 40, 60, 90, 130, 180, 240, 310, 390, 480, 580 }
local PERK_TOTAL = {}
do local t = 0; for i, v in ipairs(PERK_XP) do t = t + v * 1.5; PERK_TOTAL[i] = t end end
local PERK = { id = "DBL_DragonHandling",
    getTotalXpForLevel = function(self, n) return n <= 0 and 0 or PERK_TOTAL[math.min(10, n)] end }
local PERK_ON = true              -- false : comme si media/perks.txt n'avait pas été lu
Perks = { MAX = { id = "MAX" }, FromString = function(id)
    if PERK_ON and id == "DBL_DragonHandling" then return PERK end
    return Perks.MAX
end }
local xpCalls = {}                -- appels à l'XP du jeu (addXp / addXpNoMultiplier), pour les scénarios
-- addXp (LuaManager$GlobalObject.addXp) en solo : isExistInTheWorld, puis getXp():AddXP(perk, n) avec les
-- multiplicateurs (bonus de départ : 0 → × 0,25, 1 → × 1, 2 → × 1,33, 3 et plus → × 1,66 ; recherche 09 § A.7)
addXp = function(p, perk, n)
    assert(perk == PERK, "addXp : compétence inconnue")
    assert(type(n) == "number", "addXp : montant")
    table.insert(xpCalls, { kind = "addXp", n = n })
    if not p:isExistInTheWorld() then return end
    p:getXp():AddXP(perk, n)
end
addXpNoMultiplier = function(p, perk, n)
    assert(perk == PERK, "addXpNoMultiplier : compétence inconnue")
    table.insert(xpCalls, { kind = "noMult", n = n })
    if not p:isExistInTheWorld() then return end
    p:getXp():AddXP(perk, n, true, false, false)
end
local BOOST_MULT = { [0] = 0.25, [1] = 1.0, [2] = 1.33, [3] = 1.66 }
-- texte dessiné (TextManager.DrawStringCentre) : le texte du dragon monté
UIFont = { Small = "Small", Medium = "Medium" }
local labels = {}
getTextManager = function() return {
    DrawStringCentre = function(self, font, x, y, text, r, g, b, a)
        assert(font == UIFont.Small and type(x) == "number" and type(y) == "number" and type(text) == "string",
            "DrawStringCentre(police, x, y, texte, r, g, b, a)")
        for _, v in ipairs({ r, g, b, a }) do assert(type(v) == "number" and v >= 0 and v <= 1, "couleur") end
        table.insert(labels, text)
    end,
    MeasureStringX = function() return 100 end,
    getFontHeight = function() return 14 end,
} end
-- boîte de texte du jeu (ISTextBox), pour « Renommer » ; le banc appuie lui-même sur « OK »
local textBoxes = {}
ISTextBox = { new = function(self, x, y, w, h, text, default, target, onclick, playerNum, p1, p2)
    local box = { text = text, default = default, target = target, onclick = onclick, param1 = p1, param2 = p2 }
    function box:initialise() end
    function box:addToUIManager() table.insert(textBoxes, self) end
    return box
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
-- 0.5 : objets de nourriture (Food) : type d'aliment du script (FoodType), valeur nourrissante (HungerChange, négative),
-- pourri, étiquettes ; et l'inventaire du joueur (ItemContainer : getAllEvalRecurse, getItemWithIDRecursiv, Remove)
local itemUid = 1000
local function newFood(ft, foodType, hunger, opts)
    opts = opts or {}
    itemUid = itemUid + 1
    local it = { _class = opts.class or "Food", ft = ft, foodType = foodType, hunger = hunger, rotten = opts.rotten == true,
                 tags = opts.tags or {}, uid = itemUid }
    function it:getFoodType() return self.foodType end
    function it:getHungerChange() return self.hunger end
    function it:isRotten() return self.rotten end
    function it:hasTag(t) return self.tags[t] == true end
    function it:getID() return self.uid end
    function it:getFullType() return self.ft end
    function it:getDisplayName() return "DisplayName_" .. self.ft end
    function it:getContainer() return self.container end
    return it
end
local function newInventory()
    local inv = { items = {} }
    local function list(t) return { size = function() return #t end, get = function(_, i) return t[i + 1] end } end
    function inv:AddItem(it) table.insert(self.items, it); it.container = self; return it end
    function inv:contains(it, deep) for _, v in ipairs(self.items) do if v == it then return true end end return false end
    function inv:getItemWithID(id) for _, v in ipairs(self.items) do if v.uid == id then return v end end return nil end
    function inv:getItemWithIDRecursiv(id) return self:getItemWithID(id) end
    function inv:getAllEvalRecurse(fn)
        local out = {}
        for _, v in ipairs(self.items) do if fn(v) then table.insert(out, v) end end
        return list(out)
    end
    function inv:Remove(it)
        for i, v in ipairs(self.items) do if v == it then table.remove(self.items, i); it.container = nil; return end end
        error("Remove : objet absent de l'inventaire")
    end
    return inv
end
-- actions chronométrées du jeu (ISBaseTimedAction, ISTimedActionQueue) : le banc les fait avancer (doActions)
local actionQueue = {}
ISBaseTimedAction = { }
ISBaseTimedAction.__index = ISBaseTimedAction
function ISBaseTimedAction:derive(name)
    local c = setmetatable({ Type = name }, { __index = self })
    c.__index = c
    return c
end
function ISBaseTimedAction.new(cls, character)
    local o = setmetatable({}, cls)
    o.character = character
    o.maxTime = -1
    return o
end
function ISBaseTimedAction:setActionAnim(a) self.anim = a end
function ISBaseTimedAction:setOverrideHandModels(a, b) self.hand = a end
function ISBaseTimedAction:stop() self.stopped = true end
function ISBaseTimedAction:perform() self.done = true end
ISTimedActionQueue = { add = function(a) table.insert(actionQueue, a); return a end }
-- fait avancer les actions en attente : valide → début → (durée) → fin ; renvoie le nombre faites
local function doActions()
    local n = 0
    while #actionQueue > 0 do
        local a = table.remove(actionQueue, 1)
        assert(a.maxTime and a.maxTime > 0, "action sans durée")
        if a:isValid() then
            a:start()
            a:perform()
            n = n + 1
        else
            a.invalid = true
        end
    end
    return n
end
-- fenêtre du jeu (ISCollapsableWindow), pour la fiche du dragon : le banc lit ce qu'elle écrit
local windows = {}
ISCollapsableWindow = {}
ISCollapsableWindow.__index = ISCollapsableWindow
function ISCollapsableWindow:derive(name)
    local c = setmetatable({ Type = name }, { __index = self })
    c.__index = c
    return c
end
function ISCollapsableWindow.new(cls, x, y, w, h)
    local o = setmetatable({}, cls)
    o.x, o.y, o.width, o.height, o.drawn, o.isCollapsed = x, y, w, h, {}, false
    return o
end
function ISCollapsableWindow:initialise() end
function ISCollapsableWindow:createChildren() end
function ISCollapsableWindow:addToUIManager() table.insert(windows, self); self.shown = true end
function ISCollapsableWindow:removeFromUIManager() self.shown = false end
function ISCollapsableWindow:close() self.closed = true end
function ISCollapsableWindow:setTitle(t) self.title = t end
function ISCollapsableWindow:titleBarHeight() return 16 end
function ISCollapsableWindow:prerender() end
function ISCollapsableWindow:render() self.drawn = {} end
function ISCollapsableWindow:getWidth() return self.width end
function ISCollapsableWindow:getHeight() return self.height end
function ISCollapsableWindow:setWidth(w) self.width = w end
function ISCollapsableWindow:setHeight(h) self.height = h end
function ISCollapsableWindow:drawText(t, x, y, r, g, b, a) table.insert(self.drawn, { t = t, r = r, g = g, b = b }) end
function ISCollapsableWindow:drawTextRight(t, x, y) table.insert(self.drawn, { t = t, label = true }) end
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
local function newZombie(x, y, z)
    local zz = { x = x, y = y, z = z or 0, fire = false, spread = 6 }
    function zz:getX() return self.x end
    function zz:getY() return self.y end
    function zz:getZ() return self.z end
    function zz:isDead() return self.dead == true end
    function zz:Kill(killer) self.dead = true end                         -- 0.5 : griffé par le dragon (lien 80)
    function zz:SetOnFire() self.fire = true end
    function zz:isOnFire() return self.fire end
    function zz:getFireSpreadProbability() return self.spread end
    function zz:setFireSpreadProbability(v) self.spread = v end
    function zz:StopBurning() self.fire = false end
    table.insert(zombies, zz)
    return zz
end
for i = 1, 6 do newZombie(100 + i, 90, 0) end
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
local warmModels = {}             -- modèles dessinés (nom -> nombre d'appels), préchargement compris
local stats = { calls3D = 0, warm = {}, anims3D = {}, rider3D = 0, rider2D = 0, mountedFrames = 0,
                unseen = 0, bobMin = 1e9, bobMax = -1e9, dragon3D = 0, between = 0 }
-- modèles 3D déclarés par le mod (scripts « model » de DBL_Models3D.txt, générés par make_dragon3d.py, et de
-- DBL_Models3D_<forme>.txt, 0.4.3) : le jeu dessine l'icône de l'objet à la place d'un modèle inconnu
-- (LuaManager$GlobalObject.Render3DItem) ; chaque maillage (.glb) et chaque texture cités doivent exister
local modelScripts = {}
do
    local sdir = ROOT .. "/../scripts/DragonBloodline/"
    local ls = io.popen('ls -1 "' .. sdir .. '"')
    local files = {}
    for fn in ls:lines() do if fn:match("^DBL_Models3D.*%.txt$") then table.insert(files, fn) end end
    ls:close()
    assert(#files >= 1, "scripts/DragonBloodline/DBL_Models3D.txt introuvable")
    for _, fn in ipairs(files) do
        local f = assert(io.open(sdir .. fn))
        local text = f:read("a")
        f:close()
        for name, body in text:gmatch("\n%s*model%s+([%w_]+)%s*(%b{})") do
            local mesh, texture = body:match("mesh%s*=%s*([^,%s]+)"), body:match("texture%s*=%s*([^,%s]+)")
            local g = io.open(ROOT .. "/../models_X/" .. tostring(mesh) .. ".glb")
            assert(g, fn .. " : maillage introuvable " .. tostring(mesh) .. " (modèle " .. name .. ")")
            g:close()
            local t = io.open(ROOT .. "/../textures/" .. tostring(texture) .. ".png")
            assert(t, fn .. " : texture introuvable " .. tostring(texture) .. " (modèle " .. name .. ")")
            t:close()
            modelScripts["DragonBloodline." .. name] = true
        end
    end
end
-- instanceItem crée un NOUVEL exemplaire à chaque appel (InventoryItemFactory.CreateItem) ; son modèle
-- (InventoryItem.getWorldStaticItem) : modData.worldStaticModel (setWorldStaticModel), sinon celui du script
local created = setmetatable({}, { __mode = "k" })
local itemsMade = 0
instanceItem = function(ft)
    assert(type(ft) == "string", "instanceItem: nom attendu")
    if not modelFrames[ft] then return nil end
    local it = { fullType = ft, wsm = nil, worldScale = 1.0 }
    function it:setWorldStaticModel(name)
        assert(type(name) == "string", "setWorldStaticModel(nom)")
        self.wsm = name
    end
    function it:getWorldStaticItem() return self.wsm or self.fullType end
    function it:setWorldScale(k) self.worldScale = k end
    created[it] = true
    itemsMade = itemsMade + 1
    items[ft] = true
    return it
end
Render3DItem = function(...)
    local n = select("#", ...)
    assert(n == 6, "Render3DItem: " .. n .. " arguments")
    local item, sq, x, y, z, rot = ...
    assert(item and item.fullType and modelFrames[item.fullType], "Render3DItem : objet hors de MODEL")
    assert(created[item], "Render3DItem : objet non créé par instanceItem")
    local model = item:getWorldStaticItem()
    assert(modelScripts[model], "Render3DItem : modèle inconnu " .. tostring(model) .. " (le jeu dessinerait l'icône)")
    assert(sq ~= nil, "Render3DItem : case nil")
    assert(type(x) == "number" and type(y) == "number" and type(z) == "number", "Render3DItem : position")
    assert(type(rot) == "number" and rot >= 0 and rot < 360, "Render3DItem : angle " .. tostring(rot))
    stats.calls3D = stats.calls3D + 1
    table.insert(frameCalls, { key = item.fullType, model = model, x = x, y = y, z = z, rot = rot })
    warmModels[model] = (warmModels[model] or 0) + 1
end

-- joueur
local function newPlayer(rider)
    local p = { x = 100.5, y = 100.5, z = 0, md = {}, dir = 0, sit = false, noclip = false, ign = false,
                dead = false, fallTime = 0, wounds = {}, rider = rider, square = true, vars = {}, inv = newInventory() }
    function p:getInventory() return self.inv end
    function p:removeFromHands(it) end
    function p:faceLocation(x, y) self.faced = { x, y } end
    function p:shouldBeTurning() return false end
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
    -- « dans le monde » (IsoMovingObject.isExistInTheWorld : une case, et le personnage dans sa liste) : addXp
    -- ne fait rien sinon (LuaManager$GlobalObject.addXp) ; le banc peut le couper (p.inWorld = false)
    function p:isExistInTheWorld() return self.inWorld ~= false end
    -- XP de la compétence du mod : total, bonus de départ (XPBoosts du métier : 2 ; trait d'une partie 0.3 : 0)
    p.xp, p.boost = 0, 2
    function p:getPerkLevel(perk)
        assert(perk == PERK, "getPerkLevel : compétence inconnue")
        local lv = 0
        for i = 1, 10 do if self.xp >= PERK_TOTAL[i] - 1e-9 then lv = i end end
        return lv
    end
    function p:getXp()
        local me = self
        return {
            AddXP = function(_, perk, n, noMult, doBoost, remote)
                assert(perk == PERK and type(n) == "number", "AddXP(perk, n)")
                if noMult ~= true then n = n * (BOOST_MULT[math.min(3, me.boost)] or 0.25) end
                me.xp = math.min(PERK_TOTAL[10], me.xp + n)
            end,
            getXP = function(_, perk) return me.xp end,
            getPerkBoost = function(_, perk) assert(perk == PERK); return me.boost end,
        }
    end
    return p
end
-- XP pour être juste au niveau lv
local function setLevel(p, lv) p.xp = lv <= 0 and 0 or PERK_TOTAL[lv] end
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
local riderBreaths = 0            -- souffles du cavalier montrés (flammes), pas les attaques des sauvages
do
    local realBreath = DBL.Fire.breath
    DBL.Fire.breath = function(d, x, y, z, k, o)
        if not (o and o.attack) then riderBreaths = riderBreaths + 1 end
        return realBreath(d, x, y, z, k, o)
    end
end

-- ------------------------------------------------------------------ scénario 1 : dragonnier (3D)
print("== scénario 1 : dragonnier, option 3D cochée")
player = newPlayer(true)
fire("OnCreatePlayer", 0, player)
run(5)
local warmCalls = stats.calls3D
local warmSeen = 0
for _ in pairs(warmModels) do warmSeen = warmSeen + 1 end
local nRobes = #DBL.Robes.ORDER
print(string.format("préchargement : %d appels, %d modèles différents dessinés sur %d (%d images x %d robes)", warmCalls,
    warmSeen, nFrames * nRobes, nFrames, nRobes))
assert(warmSeen == nFrames * nRobes, "préchargement incomplet : toutes les images de toutes les robes")
-- (0.4.3) et chacune dans sa forme : les noms que le dessin demandera
local warmMissing = 0
for _, robe in ipairs(DBL.Robes.ORDER) do
    local M = DBL.Robes.shapeOfRobe(robe).model()
    for _, a in pairs(M.anims) do
        for _, key in ipairs(a.frames) do
            if not warmModels[DBL.Robes.modelName(key, robe, M)] then warmMissing = warmMissing + 1 end
        end
    end
end
assert(warmMissing == 0, "préchargement : " .. warmMissing .. " modèle(s) de robe pas préchargés dans leur forme")
press(Keyboard.KEY_LEFT)          -- appel
print("après appel : " .. dragonsState())
run(25)
print("après 25 s : " .. dragonsState())
local d = DBL.Ride.nearestLanded(player, 6)
assert(d, "aucun dragon posé près du joueur")
assert(DBL.World.pose(d).anim == "idle", "dragon posé : animation " .. tostring(DBL.World.pose(d).anim))
local menu = newMenu()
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
-- texte du dragon monté (0.4) : nom, endurance, charges, dessiné à chaque image en selle
print(string.format("texte du dragon monté : %d images, dernier « %s »", #labels, labels[#labels] or ""))
assert(#labels > stats.mountedFrames * 0.9, "texte du dragon monté pas dessiné en selle")
assert(labels[#labels]:find("IGUI_DBL_LabelName%(IGUI_DBL_DragonName%d+,IGUI_DBL_Robe_[RNGP]%)")
    and labels[#labels]:find("IGUI_DBL_LabelStamina") and labels[#labels]:find("IGUI_DBL_LabelCharges"),
    "texte du dragon monté incomplet (nom, robe, endurance, charges)")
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

-- ------------------------------------------------------------------ 0.4 : outils des scénarios 6 à 9
local saddle6 = DBL.saddleLevels()
local function mineD() return DBL.Dragon.ofAccount("sp") end
local function freshRider(x, y, lv)
    md = {}
    DBL.World.anim = {}
    -- les 6 zombies du banc, à leur place (le scénario 4 en a déplacé un), sans ceux ajoutés depuis
    for i = #zombies, 7, -1 do table.remove(zombies, i) end
    for i, z in ipairs(zombies) do z.x, z.y, z.z, z.fire, z.spread = 100 + i, 90, 0, false, 6 end
    player = newPlayer(true)
    player.x, player.y = x, y
    setLevel(player, lv or 0)
    DBL.Ride.dragonId, DBL.Ride.passengerOf = nil, nil
    fire("OnCreatePlayer", 0, player)
    run(0.5)
end
local function callMount()
    press(Keyboard.KEY_LEFT)
    local t = 0
    while not DBL.Ride.nearestLanded(player, 6) and t < 45 do run(0.5); t = t + 0.5 end
    local d = DBL.Ride.nearestLanded(player, 6)
    assert(d, "aucun dragon posé près du joueur après l'appel : " .. dragonsState())
    run(0.5)
    press(Keyboard.KEY_LEFT)
    assert(DBL.Ride.isMounted(), "pas monté sur son dragon")
    return d
end
local function climb(sec) keys[200] = true; run(sec); keys[200] = nil end
local function landDismount()
    keys[208] = true; run(7); keys[208] = nil
    press(Keyboard.KEY_LEFT)
    assert(not DBL.Ride.isMounted(), "pas descendu du dragon : " .. dragonsState())
end
local function speedOver(sec, running)
    keys[17] = true
    if running then keys[42] = true end
    local vmax = 0
    for _ = 1, math.floor(sec / 0.033) do
        run(0.033)
        vmax = math.max(vmax, math.sqrt(DBL.Ride.vx ^ 2 + DBL.Ride.vy ^ 2))
    end
    keys[17], keys[42] = nil, nil
    return vmax
end
local function hasHalo(since, key)
    for i = since + 1, #halos do if halos[i] == key then return true end end
    return false
end
local function xpSince(i0, kind, n)
    local k, sum = 0, 0
    for i = i0 + 1, #xpCalls do
        local c = xpCalls[i]
        if (kind == nil or c.kind == kind) and (n == nil or math.abs(c.n - n) < 1e-9) then k = k + 1; sum = sum + c.n end
    end
    return k, sum
end
local function litCount() local n = 0; for _, z in ipairs(zombies) do if z.fire then n = n + 1 end end; return n end
local function place(x, y, z, hx, hy)
    local d = DBL.Ride.getDragon()
    d.x, d.y, d.hx, d.hy = x, y, hx or 1, hy or 0
    if z then d.z = z end
    DBL.Ride.vx, DBL.Ride.vy = 0, 0
    run(0.1)
    return d
end

-- ------------------------------------------------------------------ scénario 6 : progression
print("== scénario 6 : progression active — paliers de « Dressage de dragon » chez le joueur et sur le serveur")
SandboxVars.DragonBloodline.Progression = true
SandboxVars.DragonBloodline.WildDragons = 0
local xp0 = #xpCalls
freshRider(60.5, 60.5, 0)
local mine = mineD()
assert(mine and mine.owner == "sp" and not mine.wild and mine.state == "away" and mine.nameId, "dragon créé au nid au bonjour")
assert(DBL.dist2(mine.x, mine.y, player.x, player.y) > 95, "nid à 100 cases du dragonnier")
assert(DBL.familyDragonName(player) == "IGUI_DBL_DragonName" .. mine.nameId, "DBL.familyDragonName")
assert(#xpCalls == xp0, "bonjour d'un personnage du métier (bonus 2) : aucune XP de départ")
local dd6 = callMount()
assert(dd6 == mine, "le dragon venu à l'appel est celui du compte")
assert(xpSince(xp0, "addXp", 2) == 1, "XP d'appel (+2) donnée une fois")
climb(6)
local z6 = DBL.Ride.getDragon().z
print(string.format("niveau 0 : z=%.2f après 6 s de montée (plafond %.2f)", z6, 2 + saddle6))
assert(z6 <= 2 + saddle6 + 0.01 and z6 >= 2 + saddle6 - 0.05, "niveau 0 : plafond à 2 étages au-dessus du sol")
local v6 = speedOver(4, true)
print(string.format("niveau 0 : vitesse max %.2f cases/s avec la touche de course", v6))
assert(v6 <= 7 * 0.7 + 1e-6 and v6 > 7 * 0.7 * 0.95, "niveau 0 : vitesse × 0,7 et pas de course en vol")
local rb, ch, h0 = riderBreaths, mine.charges, #halos
press(Keyboard.KEY_RIGHT); run(0.2)
assert(riderBreaths == rb and mine.charges == ch, "niveau 0 : pas de souffle chez le joueur")
assert(hasHalo(h0, "IGUI_DBL_BreathLocked"), "niveau 0 : texte « pas encore de souffle »")
DBL.Server.handle("breath", player, { i = mine.id, x = mine.x + 5, y = mine.y, z = 0, a = 1, b = 0, r = 8 })
assert(mine.charges == ch, "serveur : souffle refusé au niveau 0")
setLevel(player, 1)
climb(3)
z6 = DBL.Ride.getDragon().z
assert(z6 <= 3 + saddle6 + 0.01 and z6 >= 3 + saddle6 - 0.05, "niveau 1 : plafond à 3 étages")
-- niveau 2 : souffle (6 s), zombies enflammés, pas de vrai incendie
setLevel(player, 2)
place(96, 90, nil, 1, 0)
local xpB = #xpCalls
press(Keyboard.KEY_RIGHT); run(1.5)
print(string.format("niveau 2 : souffle, %d zombie(s) en feu, %d charge(s)", litCount(), mine.charges))
assert(riderBreaths == rb + 1 and mine.charges == ch - 1, "niveau 2 : un souffle, une charge")
assert(litCount() == 6, "niveau 2 : les 6 zombies du cône en feu")
assert(xpSince(xpB, "addXp", 4) == 1, "XP du souffle : +4 au plus (6 zombies)")
run(1); press(Keyboard.KEY_RIGHT); run(0.2)
assert(riderBreaths == rb + 1, "niveau 2 : 6 s entre deux souffles chez le joueur")
DBL.Ride.breathReady = 0; press(Keyboard.KEY_RIGHT); run(0.2)       -- le jeu du joueur passe outre : le serveur refuse
assert(riderBreaths == rb + 2 and mine.charges == ch - 1, "serveur : 6 s entre deux souffles au niveau 2")
run(6.5)
place(126.5, 102.5, 1.8, 1, 0)
realFires = {}
press(Keyboard.KEY_RIGHT); run(1.5)
assert(mine.charges == ch - 2 and #realFires == 0, "niveau 2 : souffle sur l'arbre sans vrai incendie")
setLevel(player, 5)
run(6.2)                                            -- le délai du souffle précédent (niveau 2 : 6 s)
realFires = {}
press(Keyboard.KEY_RIGHT); run(1.5)
local tree6 = false
for _, f in ipairs(realFires) do if f.x == 130 and f.y == 102 then tree6 = true end end
assert(mine.charges == ch - 3 and tree6, "niveau 5 : le souffle allume l'arbre")
-- niveau 3 : course ; 7 : 7 étages ; 10 : × 1,1
place(60, 60, nil, 1, 0)
setLevel(player, 3)
local v3 = speedOver(4, true)
assert(math.abs(v3 - 7 * 0.85 * 1.8) < 0.05, string.format("niveau 3 : course × 0,85 × 1,8 (%.2f)", v3))
place(60, 60, nil, 1, 0)
setLevel(player, 7)
climb(4)
z6 = DBL.Ride.getDragon().z
assert(z6 <= 7 + saddle6 + 0.01 and z6 >= 7 + saddle6 - 0.05, "niveau 7 : plafond à 7 étages")
setLevel(player, 4)
run(1.5)
z6 = DBL.Ride.getDragon().z
assert(z6 < 7 + saddle6 - 1.0, "palier plus bas : le dragon redescend doucement sous le plafond")
setLevel(player, 10)
local v10 = speedOver(4, true)
assert(math.abs(v10 - 7 * 1.1 * 1.8) < 0.05, string.format("niveau 10 : vitesse × 1,1 (%.2f)", v10))
-- progression désactivée : comportement de la 0.3 (niveau 0, tout permis)
SandboxVars.DragonBloodline.Progression = false
setLevel(player, 0)
place(60, 60, nil, 1, 0)
climb(4)
z6 = DBL.Ride.getDragon().z
local v0 = speedOver(3, true)
print(string.format("progression désactivée, niveau 0 : z=%.2f, vitesse %.2f", z6, v0))
assert(z6 > 2 + saddle6 + 1.0 and math.abs(v0 - 7 * 1.1 * 1.8) < 0.1, "progression désactivée : tout débloqué comme au niveau 10")
SandboxVars.DragonBloodline.Progression = true
local xpL = #xpCalls
local flights = xpSince(xp0, "addXp", 1)
landDismount()
print(string.format("XP données par le serveur : %d de vol (1 toutes les 10 s), atterrissage doux %d", flights,
    xpSince(xpL, "addXp", 3)))
assert(flights >= 4, "XP de vol (1 toutes les 10 s)")
assert(xpSince(xpL, "addXp", 3) == 1, "XP d'atterrissage doux (+3) une fois")
-- un petit saut (décoller, se reposer tout de suite) ne rapporte pas d'XP d'atterrissage
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "remonté pour le petit saut")
local xpH = #xpCalls
climb(1.0)
keys[208] = true; run(3); keys[208] = nil
run(0.5)
assert(DBL.Ride.isGrounded(DBL.Ride.getDragon()) and xpSince(xpH, "addXp", 3) == 0, "petit saut : pas d'XP d'atterrissage")
press(Keyboard.KEY_LEFT)
assert(not DBL.Ride.isMounted(), "redescendu après le petit saut")

-- ------------------------------------------------------------------ scénario 7 : endurance
print("== scénario 7 : endurance en vol — consommation, avertissement, atterrissage forcé, pas de décollage sous 30 %")
freshRider(60.5, 60.5, 0)
mine = mineD()
callMount()
climb(3)
local s7 = mine.stamina
keys[17] = true; run(10); keys[17] = nil
local used = s7 - mine.stamina
print(string.format("niveau 0 : %.4f d'endurance en 10 s de croisière (attendu %.4f)", used, 10 / 300))
assert(math.abs(used - 10 / 300) < 0.004, "croisière : plein → vide en 5 minutes au niveau 0")
setLevel(player, 3)
place(60, 60, nil, 1, 0)
s7 = mine.stamina
keys[17] = true; keys[42] = true; run(10); keys[17], keys[42] = nil, nil
used = s7 - mine.stamina
local want = 10 * 2 * (1 - 0.04 * 3) / 300
print(string.format("niveau 3, course : %.4f en 10 s (attendu ≈ %.4f)", used, want))
assert(math.abs(used - want) < 0.006, "course : consommation × 2, −4 % par niveau")
place(60, 60, nil, 1, 0)
local h7 = #halos
mine.stamina = 0.2515
run(2)
assert(hasHalo(h7, "IGUI_DBL_StaminaLow"), "avertissement à 25 %")
mine.stamina = 0.003
h7 = #halos
local xpF = #xpCalls
keys[200] = true                                   -- il ne peut plus monter : il descend tout seul
local landedT = nil
for i = 1, 200 do
    run(0.033)
    if not landedT and DBL.Ride.isGrounded(DBL.Ride.getDragon()) then landedT = i * 0.033 end
end
keys[200] = nil
print(string.format("épuisé : posé tout seul en %.1f s ; %s", landedT or -1, dragonsState()))
assert(mine.tired and hasHalo(h7, "IGUI_DBL_StaminaOut"), "épuisé à 0 (texte)")
assert(landedT, "épuisé : le dragon ne s'est pas posé tout seul")
run(0.5)
assert(xpSince(xpF, "addXp", 3) == 0, "atterrissage forcé : pas d'XP d'atterrissage doux")
h7 = #halos
keys[200] = true; keys[17] = true; run(2); keys[200], keys[17] = nil, nil
assert(DBL.Ride.isGrounded(DBL.Ride.getDragon()) and hasHalo(h7, "IGUI_DBL_TooTired"), "épuisé : pas de décollage")
local tRest = 0
while mine.tired and tRest < 60 do run(1); tRest = tRest + 1 end
print(string.format("reposé en %d s (endurance %.2f)", tRest, mine.stamina))
assert(not mine.tired and mine.stamina >= 0.3 and tRest >= 30 and tRest <= 40, "repos : 0 → 30 % en 36 s environ")
mine.stamina = 0.2
climb(1.5)
assert(DBL.Ride.isGrounded(DBL.Ride.getDragon()), "sous 30 % : pas de décollage")
mine.stamina = 0.9
climb(1.5)
assert(not DBL.Ride.isGrounded(DBL.Ride.getDragon()), "reposé : il redécolle")
landDismount()

-- ------------------------------------------------------------------ scénario 8 : souffle à charges
print("== scénario 8 : souffle à charges — 3 charges, recharge, 6 zombies au plus, jamais à l'abri")
freshRider(90.5, 92.5, 8)
mine = mineD()
callMount()
climb(1)
for _, p in ipairs({ { 101.5, 90.4 }, { 102.5, 89.6 }, { 103.5, 90.5 } }) do newZombie(p[1], p[2], 0) end
place(96, 90, nil, 1, 0)
press(Keyboard.KEY_RIGHT); run(1.5)
local far = 0
for _, z in ipairs(zombies) do if z.y > 85 and z.y < 95 and z.x > 104 and z.fire then far = far + 1 end end
print(string.format("souffle sur 9 zombies : %d en feu (les plus loin en feu : %d)", litCount(), far))
assert(litCount() == 6, "6 zombies au plus par souffle")
assert(not zombies[6].fire, "les plus proches d'abord (celui à 10 cases n'est pas touché)")
-- petites flammes au sol (solo) : un zombie qui y prend feu compte dans la limite du souffle (ici déjà atteinte)
assert(#DBL.Fire.groundFires >= 1, "pas de petites flammes au sol après le souffle")
local gf = DBL.Fire.groundFires[1]
-- un zombie choisi par le serveur pour un souffle suivant, debout sur une petite flamme de ce souffle (à sa
-- limite) : il garde son feu (0.4.2 : la note de Dragon.ignite ; avant, il était éteint)
local chosen8 = newZombie(gf.x + 0.5, gf.y + 0.5, gf.z)
DBL.Dragon.ignite(chosen8)
run(0.1)
assert(chosen8.fire and #DBL.Fire.groundFires >= 1, "zombie choisi par le serveur éteint par les petites flammes d'un souffle précédent")
chosen8.fire = false; chosen8.x = chosen8.x + 30
local walker8 = newZombie(gf.x + 0.5, gf.y + 0.5, gf.z)
walker8.fire = true                                 -- le jeu l'enflamme (IsoGameCharacter.FireCheck)
run(0.1)
print(string.format("zombie entré dans une petite flamme après un souffle à 6 zombies : %s ; flammes restantes %d",
    walker8.fire and "en feu" or "éteint", #DBL.Fire.groundFires))
assert(not walker8.fire and #DBL.Fire.groundFires == 0, "petites flammes : un 7e zombie enflammé par le souffle")
local under = newZombie(121.5, 102.5, 0)            -- dans le bâtiment (sous le toit)
local outside = newZombie(118.5, 102.5, 0)
run(2.0)
place(116.5, 102.5, 1.8, 1, 0)
press(Keyboard.KEY_RIGHT); run(1.5)
assert(outside.fire and not under.fire, "jamais un zombie dans un bâtiment ou sous un toit")
assert(mine.charges == 1, "deux souffles, deux charges")
run(2.0); place(60, 60, nil, 1, 0)
press(Keyboard.KEY_RIGHT); run(1.5)
assert(mine.charges == 0, "trois souffles : plus de charge")
-- souffle sans zombie : un zombie qui entre dans ses petites flammes y brûle (il reste de la place dans la limite)
assert(#DBL.Fire.groundFires >= 1, "pas de petites flammes au sol après le souffle sans zombie")
do
    local g2 = DBL.Fire.groundFires[1]
    local walker9 = newZombie(g2.x + 0.5, g2.y + 0.5, g2.z)
    walker9.fire = true
    run(0.1)
    print(string.format("zombie entré dans une petite flamme d'un souffle sans zombie : %s", walker9.fire and "en feu" or "éteint"))
    assert(walker9.fire and #DBL.Fire.groundFires >= 1, "petites flammes : un zombie dans la limite éteint à tort")
end
run(2.0)
local rb8, h8 = riderBreaths, #halos
press(Keyboard.KEY_RIGHT); run(0.3)
assert(riderBreaths == rb8 and hasHalo(h8, "IGUI_DBL_NoCharge"), "4e souffle refusé chez le joueur (texte)")
mine.charges = 0
DBL.Ride.breathReady = 0
DBL.Server.handle("breath", player, { i = mine.id, x = mine.x + 5, y = mine.y, z = 0, a = 1, b = 0, r = 8 })
assert(mine.charges == 0, "serveur : souffle refusé sans charge")
local tc = 0
while mine.charges < 1 and tc < 70 do run(1); tc = tc + 1 end
print(string.format("une charge revenue après %d s réelles (20 minutes de jeu = 50 s ici)", tc))
assert(mine.charges == 1 and tc >= 35 and tc <= 52, "+1 charge toutes les 20 minutes de jeu")
run(2)
press(Keyboard.KEY_RIGHT); run(1.5)
assert(riderBreaths == rb8 + 1 and mine.charges == 0, "souffle avec la charge revenue")
landDismount()

-- ------------------------------------------------------------------ scénario 9 : ton dragon
print("== scénario 9 : ton dragon — propriétaire, sauvage non montable, renommer, nid, partie 0.3")
mine = mineD()
local wild = DBL.newDragon(true)
wild.state, wild.x, wild.y, wild.z, wild.ground = "landed", player.x + 1.5, player.y + 0.5, saddle6, 0
wild.restUntil, wild.called, wild.hx, wild.hy = DBL.hours() + 50, true, 1, 0
local okW, whyW = DBL.Ride.canMount(player, wild)
assert(not okW and whyW == "IGUI_DBL_WildNoMount", "dragon sauvage posé : pas montable")
local okS = DBL.Sim.canMount(player, wild, 0)
assert(not okS, "serveur : dragon sauvage pas montable")
DBL.Server.handle("mount", player, { i = wild.id })
assert(wild.state == "landed" and wild.r == nil, "serveur : « mount » sur un sauvage refusé")
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted() and DBL.Ride.dragonId == mine.id, "la touche d'action monte sur SON dragon, pas sur le sauvage")
press(Keyboard.KEY_LEFT)
assert(not DBL.Ride.isMounted(), "redescendu")
DBL.removeDragon(wild)
-- renommer (clic droit sur son dragon posé)
local menu9 = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu9, {}, false)
local renameOpt = findOpt(menu9, "^ContextMenu_DBL_RenameRobe%(IGUI_DBL_Robe_R%)")   -- (option décochée : Rouille)
assert(renameOpt, "menu : « Renommer » sur son dragon posé")
local function typeName(text)
    renameOpt.f(renameOpt.a, renameOpt.b)
    local box = textBoxes[#textBoxes]
    assert(box and box.maxChars == 30, "boîte de texte de 30 caractères")
    box.onclick(box.target, { internal = "OK", parent = { entry = { getText = function() return text end } } }, box.param1, box.param2)
end
typeName("  Braisette  ")
assert(mine.name == "Braisette" and DBL.familyDragonName(player) == "Braisette", "renommé « Braisette »")
local h9 = #halos
typeName(string.rep("é", 31))
assert(mine.name == "Braisette" and hasHalo(h9, "IGUI_DBL_NameBad"), "nom de 31 caractères refusé")
DBL.Server.handle("name", player, { i = mine.id, n = string.rep("a", 31) })
assert(mine.name == "Braisette", "serveur : nom trop long refusé")
DBL.Server.handle("name", player, { i = mine.id, n = "\1<b>Mabelle" })
assert(mine.name == "bMabelle", "serveur : caractères de contrôle et balises retirés (" .. tostring(mine.name) .. ")")
-- il repart à son nid et y reste
local nDragons = #DBL.dragons()
mine.restUntil = DBL.hours()
local tn = 0
while mine.state ~= "away" and tn < 90 do run(1); tn = tn + 1 end
run(30)
print(string.format("reparti au nid en %d s : %s", tn, dragonsState()))
assert(DBL.getDragon(mine.id) == mine and mine.state == "away", "ton dragon n'est pas effacé : il est au nid")
assert(math.abs(mine.x - mine.homeX) < 1e-6 and math.abs(mine.y - mine.homeY) < 1e-6, "position du nid gardée")
assert(#DBL.dragons() == nDragons, "aucun dragon créé ni effacé")
local back = callMount()
assert(back == mine and back.name == "bMabelle", "rappelé depuis le nid : le même dragon, avec son nom")
landDismount()
-- partie 0.3 : dragon de la famille monté, un dragon sauvage ; personnage avec le trait mais sans le métier
md = { DragonBloodline = { nextId = 3, dragons = {
    d1 = { id = 1, wild = false, state = "mounted", x = 70.5, y = 70.5, z = 2.8, ground = 0, hx = 1, hy = 0, t = 0,
           returnAt = 0, r = 0, motion = "fly", flap = 1 },
    d2 = { id = 2, wild = true, state = "away", x = 0, y = 0, z = 0, ground = 0, hx = 1, hy = 0, t = 0,
           returnAt = DBL.hours() + 500 } } } }
DBL.World.anim = {}
SandboxVars.DragonBloodline.WildDragons = 1        -- (à 0, le recensement retire les sauvages au loin, comme en 0.3)
player = newPlayer(true)
player.x, player.y, player.z = 70.5, 70.5, 2.8
player.boost = 0
setLevel(player, 0)
player.md.DBL_mounted = 1
DBL.Ride.dragonId = nil
local xpM = #xpCalls
player.inWorld = false                              -- pas encore « dans le monde » au bonjour : rien n'est donné…
fire("OnCreatePlayer", 0, player)
run(0.5)
assert(xpSince(xpM, "noMult") == 0 and player:getPerkLevel(PERK) == 0
    and not (DBL.store().skillGranted or {}).sp, "niveau de départ marqué « donné » sans l'avoir donné")
player.inWorld = true                               -- … puis il est donné dès que possible (chaque seconde)
run(1.5)
local d1, d2 = DBL.getDragon(1), DBL.getDragon(2)
print(string.format("partie 0.3 : #1 propriétaire %s, nom %s ; #2 sauvage %s ; niveau %d", tostring(d1.owner),
    tostring(d1.nameId), tostring(d2 and d2.wild), player:getPerkLevel(PERK)))
assert(DBL.Ride.isMounted() and DBL.Ride.dragonId == 1, "reprise du vol sur le dragon de la partie 0.3")
assert(d1.owner == "sp" and d1.nameId and d1.stamina > 0.99 and d1.charges == 3 and d1.homeX, "dragon de la famille donné au dragonnier")
assert(d2 and d2.wild and d2.owner == nil, "le dragon sauvage n'est pas effacé ni donné")
assert(xpSince(xpM, "noMult", 150) == 1 and player:getPerkLevel(PERK) == 2, "trait sans métier : niveau de départ (2) donné")
DBL.Ride.dragonId = nil
fire("OnCreatePlayer", 0, player)
run(0.5)
assert(xpSince(xpM, "noMult") == 1, "niveau de départ donné une seule fois")
local xpZ = #xpCalls
local xpBefore = player.xp
DBL.Skill.addXp(player, 1, "test")
assert(math.abs(player.xp - xpBefore - 1.0) < 1e-9, "sans bonus de départ : XP × 4 pour compenser le × 0,25 du jeu")
-- hors du monde (copie du serveur en plein air, en multijoueur) : l'XP est gardée, puis versée
player.inWorld = false
xpBefore = player.xp
DBL.Skill.addXp(player, 1, "test")
run(1.5)
assert(player.xp == xpBefore and (DBL.store().xpBank or {}).sp == 4, "hors du monde : XP gardée en réserve")
player.inWorld = true
run(1.5)
print(string.format("XP gardée hors du monde puis versée : +%.2f", player.xp - xpBefore))
assert(math.abs(player.xp - xpBefore - 1.0) < 1e-9 and (DBL.store().xpBank or {}).sp == nil, "réserve d'XP versée une fois")
landDismount()

-- ------------------------------------------------------------------ scénario 10 : robes des dragons (0.4.2)
-- (dans une fonction : la partie principale du banc a déjà presque 200 variables locales, la limite de Lua)
;(function()
print("== scénario 10 : robes des dragons — tirage, modèle dessiné, caractéristiques, option décochée, parties d'avant")
local Robes = DBL.Robes
SandboxVars.DragonBloodline.Robes = true
SandboxVars.DragonBloodline.Progression = true
SandboxVars.DragonBloodline.WildDragons = 0
-- tirage pondéré (ZombRand) : Rouille 40 %, Noir 30 %, Gris 25 %, Pie 5 %
local cnt, N = { R = 0, N = 0, G = 0, P = 0 }, 20000
for _ = 1, N do local r = Robes.roll(); cnt[r] = cnt[r] + 1 end
print(string.format("tirage de %d robes : R %.1f %%, N %.1f %%, G %.1f %%, P %.1f %%", N, cnt.R * 100 / N, cnt.N * 100 / N,
    cnt.G * 100 / N, cnt.P * 100 / N))
assert(math.abs(cnt.R / N - 0.40) < 0.02 and math.abs(cnt.N / N - 0.30) < 0.02 and math.abs(cnt.G / N - 0.25) < 0.02
    and math.abs(cnt.P / N - 0.05) < 0.01, "tirage des robes : 40 / 30 / 25 / 5")
local made = { R = 0, N = 0, G = 0, P = 0 }
for _ = 1, 200 do
    local w = DBL.newDragon(true)
    assert(Robes.LIST[w.robe], "un dragon sauvage reçoit une robe à sa création")
    made[w.robe] = made[w.robe] + 1
    DBL.removeDragon(w)
end
print(string.format("200 dragons sauvages créés : R %d, N %d, G %d, P %d", made.R, made.N, made.G, made.P))
assert(made.R > 50 and made.N > 30 and made.G > 25 and made.P > 0, "robes tirées à la création des dragons")
-- un Dragonnier de niveau 8 et son dragon, robe imposée par le banc
freshRider(60.5, 60.5, 8)
mine = mineD()
assert(Robes.LIST[mine.robe], "le dragon du Dragonnier reçoit une robe à sa création")
local function setRobe(r) mine.robe = r; run(0.1) end
setRobe("N")
callMount()
local seenModel = nil
for _ = 1, 10 do
    run(0.033)
    for _, c in ipairs(frameCalls) do
        if math.abs(c.x - player.x) < 30 then seenModel = c.model end
    end
end
print("modèle dessiné pour un Noir de gouffre : " .. tostring(seenModel))
assert(seenModel and seenModel:find(USE_REAL and "_Nmassif$" or "_N$"), "le Noir de gouffre n'est pas dessiné avec son modèle (forme massif)")
assert(labels[#labels]:find("IGUI_DBL_Robe_N"), "le texte du dragon monté ne donne pas la robe")
-- vitesse : Gris + 15 % (niveau 8 : 7 × 1 × 1,8 = 12,6 ; Gris 14,5), chez le joueur ; le serveur la borne de même
setRobe("R")
climb(1.5)
local vR = speedOver(4, true)
setRobe("G")
place(60, 60, nil, 1, 0)
local vG = speedOver(4, true)
print(string.format("vitesse avec la course au niveau 8 : Rouille %.2f, Gris %.2f cases/s", vR, vG))
assert(math.abs(vR - 7 * 1.8) < 0.05 and math.abs(vG - 7 * 1.8 * 1.15) < 0.05, "Gris de rivière : vitesse + 15 %")
assert(math.abs(DBL.Server.maxSpeed(8, mine) - 7 * 1.8 * 1.15) < 1e-6, "serveur : vitesse permise du Gris (+ 15 %)")
setRobe("R")
assert(math.abs(DBL.Server.maxSpeed(8, mine) - 7 * 1.8) < 1e-6, "serveur : vitesse permise de la Rouille")
-- endurance : Rouille × 0,8, Gris et Noir : 10 % plus courte (× 1/0,9), Pie × 1 (niveau 8 : × 0,68)
local function drainOver(r, sec)
    setRobe(r)
    place(60, 60, nil, 1, 0)
    mine.stamina = 0.9
    local s0 = mine.stamina
    keys[17] = true; run(sec); keys[17] = nil
    return s0 - mine.stamina
end
local dR, dG, dP = drainOver("R", 10), drainOver("G", 10), drainOver("P", 10)
local base = 10 / 300 * (1 - 0.04 * 8)
print(string.format("endurance en 10 s de croisière (niveau 8) : Rouille %.4f, Gris %.4f, Pie %.4f (base %.4f)", dR, dG, dP, base))
assert(math.abs(dR - base * 0.8) < 0.002 and math.abs(dG - base / 0.9) < 0.002 and math.abs(dP - base) < 0.002,
    "endurance des robes : Rouille × 0,8, Gris × 1/0,9, Pie × 1")
-- souffle : Noir, portée + 15 % et un zombie de plus ; serveur : la même limite
keys[208] = true; run(4); keys[208] = nil       -- posé : portée 8 + 0,8 × selle
for _, z in ipairs(zombies) do z.x, z.fire = 300, false end
local function breathAt(r, list)
    setRobe(r)
    for _, z in ipairs(zombies) do z.fire = false end
    place(96, 90, DBL.saddleLevels(mine), 1, 0)       -- posé à la hauteur de selle de la forme de la robe
    local made = {}
    for _, p in ipairs(list) do table.insert(made, newZombie(p[1], p[2], 0)) end
    DBL.Ride.breathReady = 0
    run(3.2)                                         -- délai du niveau 8 (3 s) depuis le souffle précédent
    mine.charges = 3
    press(Keyboard.KEY_RIGHT); run(1.2)
    local n = 0
    for _, z in ipairs(made) do if z.fire then n = n + 1 end; z.x = 300 end
    return n
end
local far = { { 96 + 9.3, 90 } }                    -- au-delà de la portée de la Rouille posée (8,6), en deçà du Noir (9,9)
local farR, farN = breathAt("R", far), breathAt("N", far)
local eight = {}
for k = 1, 8 do table.insert(eight, { 97.5 + k * 0.7, 90 + ((k % 2 == 0) and 0.3 or -0.3) }) end
local litR, litN = breathAt("R", eight), breathAt("N", eight)
print(string.format("souffle posé : zombie à 9,3 cases en feu (Rouille %d, Noir %d) ; sur 8 zombies : Rouille %d, Noir %d",
    farR, farN, litR, litN))
assert(farR == 0 and farN == 1, "Noir de gouffre : portée + 15 %")
-- Élancé (Gris) : le cône part de sa gueule, plus loin devant (posé : + 0,39 case) ; portée de la Rouille posée 8,64
if USE_REAL then
local shiftG = (function()
    setRobe("G")
    place(96, 90, DBL.saddleLevels(mine), 1, 0)       -- (posé à la hauteur de selle de sa forme : la robe a changé)
    return Robes.mouthShift(DBL.Ride.getDragon())
end)()
local farG = breathAt("G", { { 96 + 8.85, 90 } })
local farR2 = breathAt("R", { { 96 + 8.85, 90 } })
print(string.format("souffle posé, zombie à 8,85 cases : Rouille %d, Gris élancé %d (gueule + %.2f case)", farR2, farG, shiftG))
assert(shiftG > 0.3 and shiftG < 0.5 and farR2 == 0 and farG == 1, "Élancé : le souffle ne part pas de sa gueule")
end
assert(litR == 6 and litN == 7, "Noir de gouffre : un zombie de plus par souffle")
-- serveur : un souffle annoncé à 30 cases de portée est ramené à la portée de la robe (+ 1 case)
local function forged(r, dist)
    setRobe(r)
    local z = newZombie(96 + dist, 90, 0)
    DBL.Ride.breathReady = 0
    run(3.2)
    mine.charges = 3
    local d = DBL.Ride.getDragon()
    DBL.Server.handle("breath", player, { i = d.id, x = d.x + 5, y = d.y, z = 0, a = 1, b = 0, r = 30, ox = d.x, oy = d.y })
    local lit = z.fire
    z.x = 300
    return lit
end
local fR, fN = forged("R", 10.2), forged("N", 10.2)
print(string.format("souffle forgé à 30 cases, zombie à 10,2 : Rouille %s, Noir %s", tostring(fR), tostring(fN)))
assert(not fR and fN, "serveur : portée du souffle bornée à celle de la robe")
-- Pie calcaire : 4 charges (une de plus que l'option) ; le serveur refuse la 5e
setRobe("P")
mine.charges = 4
local accepted = 0
for k = 1, 5 do
    DBL.Ride.breathReady = 0
    run(3.2)
    local before = mine.charges
    DBL.Server.handle("breath", player, { i = mine.id, x = mine.x + 5, y = mine.y, z = 0, a = 1, b = 0, r = 8 })
    if mine.charges < before then accepted = accepted + 1 end
end
print(string.format("Pie calcaire : %d souffles acceptés sur 5 (charges au plus %d)", accepted, DBL.Dragon.chargesMax(mine)))
assert(DBL.Dragon.chargesMax(mine) == 4 and accepted == 4, "Pie calcaire : 4 charges, la 5e refusée")
mine.charges, mine.chargeAt = 0, DBL.hours() - 5
DBL.Dragon.recharge(mine, DBL.hours())
assert(mine.charges == 4, "Pie calcaire : la recharge s'arrête à 4 charges (" .. tostring(mine.charges) .. ")")
setRobe("R")
run(0.5)
assert(DBL.Dragon.chargesMax(mine) == 3 and mine.charges == 3, "Rouille : 3 charges (les 4 de la Pie ramenées à 3)")
-- renommer : la robe dans le titre de la boîte
landDismount()
local menu10 = newMenu()
setRobe("G")
fire("OnFillWorldObjectContextMenu", 0, menu10, {}, false)
local ren = findOpt(menu10, "^ContextMenu_DBL_RenameRobe")
assert(ren and ren.text:find("IGUI_DBL_Robe_G"), "menu « Renommer » : la robe manque")
ren.f(ren.a, ren.b)
assert(textBoxes[#textBoxes].text == "IGUI_DBL_RenameRobe(IGUI_DBL_Robe_G)", "boîte « Renommer » : la robe manque")
-- formes (préparées pour plus tard) : une forme d'essai plus grande pour le Noir ; hauteur de selle, siège du
-- passager et hauteur du cavalier lus dans la forme, aussi par le serveur (dragon posé à la hauteur de sa selle)
do
    local base = Robes.SHAPES.base
    local s0 = base.model().saddleHeightIdle
    Robes.SHAPES.essai = { model = base.model, sprites = base.sprites, scale = 1.5, riderLift = 0.25, passengerBack = 0.8 }
    Robes.LIST.N.shape = "essai"
    setRobe("N")
    run(1.0)
    print(string.format("forme d'essai (x 1,5) : selle %.3f étage (base %.3f), passager %.2f case, dragon du serveur à z %.3f",
        DBL.saddleLevels(mine), s0, Robes.passengerBack(mine), mine.z))
    assert(math.abs(DBL.saddleLevels(mine) - s0 * 1.5) < 1e-9 and math.abs(Robes.passengerBack(mine) - 1.2) < 1e-9
        and Robes.riderLift(mine) == 0.25 and Robes.scale(mine) == 1.5, "forme d'essai : points pas lus dans la forme")
    assert(math.abs(mine.z - ((mine.ground or 0) + s0 * 1.5)) < 0.05, "serveur : dragon posé pas à la hauteur de selle de sa forme")
    Robes.LIST.N.shape = "massif"
    Robes.SHAPES.essai = nil
    setRobe("R")
    run(1.0)
    assert(math.abs(mine.z - ((mine.ground or 0) + s0)) < 0.05, "forme de base : dragon posé pas à la hauteur de sa selle")
end
-- formes (0.4.3) : Noir massif, Gris élancé, Pie vieux bélier, Rouille la forme actuelle. Pour chaque robe : la table
-- de sa forme (DBL_ModelData_<forme>.lua), hauteur de selle chez le joueur et sur le serveur (dragon posé à cette
-- hauteur), modèle dessiné, points de l'image affichée (selle, gueule, passager assis sur le dos), images 2D du
-- dossier de la forme (vraies données seulement)
if not USE_REAL then
    assert(Robes.shapeName(mine) == "base", "données d'essai : les robes gardent la forme actuelle")
    print("formes des robes : vérifiées avec les vraies données (real)")
else
    local SD = DragonBloodline.SHAPES_DATA
    for _, r in ipairs({ "R", "N", "G", "P" }) do
        local sn = Robes.LIST[r].shape
        local M = (sn == "base") and DragonBloodline.MODEL or (SD and SD[sn])
        assert(M, "forme " .. sn .. " : pas de données")
        setRobe(r)
        local seen
        for _ = 1, 30 do
            run(0.033)
            for _, c in ipairs(frameCalls) do if math.abs(c.x - mine.x) < 6 and math.abs(c.y - mine.y) < 6 then seen = c.model end end
        end
        assert(Robes.model(mine) == M and Robes.shapeName(mine) == sn, "robe " .. r .. " : pas la table de la forme " .. sn)
        local suffix = (M.robeModels and M.robeModels[r]) or ""
        assert(seen and seen:sub(-#suffix - 3):match("%d%d" .. suffix .. "$"), "robe " .. r .. " : modèle dessiné " .. tostring(seen))
        local sad = DBL.saddleLevels(mine)
        assert(math.abs(sad - M.saddleHeightIdle) < 1e-9, "robe " .. r .. " : hauteur de selle pas celle de sa forme")
        assert(math.abs(mine.z - ((mine.ground or 0) + M.saddleHeightIdle)) < 0.05,
            "serveur : dragon " .. r .. " posé à z " .. mine.z .. " au lieu de la selle de sa forme " .. M.saddleHeightIdle)
        local g = DBL.Render.geometry(mine)
        assert(g.key and g.pts == M.points[g.key], "robe " .. r .. " : points de l'image pas lus dans sa forme")
        local mw = DBL.Render.mouthWorld(mine)
        assert(math.abs(mw.z - (g.oz + g.pts.mouth.z)) < 1e-9, "robe " .. r .. " : gueule pas celle de sa forme")
        local sw, ps = DBL.Render.saddleWorld(mine), DBL.Ride.passengerSeat(mine)
        local back = math.sqrt((sw.x - ps.x) ^ 2 + (sw.y - ps.y) ^ 2)
        if g.pts.passenger then
            assert(math.abs(ps.z - (g.oz + g.pts.passenger.z)) < 1e-9 and ps.z < sw.z,
                "robe " .. r .. " : passager pas assis sur le point de sa forme")
        else
            assert(math.abs(ps.z - sw.z) < 1e-9 and math.abs(back - 0.6) < 1e-6, "Rouille : passager plus comme avant")
        end
        -- images 2D (option du jeu « objets 3D » décochée) : celles du dossier de la forme
        opt3D = false
        run(0.1)
        local folder = (Robes.sprites(mine) and Robes.sprites(mine).folder) or ""
        local found
        for p in pairs(texs) do
            if p:find("^media/textures/DragonBloodline/" .. folder .. "DBL_%a+_%d+_%d%.png$") then
                if folder ~= "" or not p:find("^media/textures/DragonBloodline/%a+/") then found = p end
            end
        end
        opt3D = true
        assert(found and pngSize(ROOT .. "/../" .. found:sub(7)), "robe " .. r .. " : images 2D pas dans le dossier de sa forme (" .. folder .. ")")
        print(string.format("robe %s, forme %s : modèle %s ; selle posée %.3f étage (serveur z %.3f) ; passager %.2f étage, %.2f case "
            .. "derrière ; 2D %s", r, sn, seen:match("[^.]+$"), sad, mine.z - (mine.ground or 0), ps.z - (mine.ground or 0), back, found:match("[^/]+/[^/]+$")))
    end
end
-- option décochée : dessiné en Rouille, sans caractéristique (comme en 0.4.1)
SandboxVars.DragonBloodline.Robes = false
assert(Robes.of(mine) == "R" and DBL.Dragon.chargesMax(mine) == 3 and DBL.Server.maxSpeed(8, mine) == 7 * 1.8
    and Robes.stats(mine).stamina == 1.0, "option décochée : un Gris n'a plus de caractéristique")
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "remonté (option décochée)")
seenModel = nil
for _ = 1, 10 do
    run(0.033)
    for _, c in ipairs(frameCalls) do if math.abs(c.x - player.x) < 30 then seenModel = c.model end end
end
assert(seenModel and not seenModel:find("_%u%l*$"), "option décochée : le Gris n'est pas dessiné en Rouille (" .. tostring(seenModel) .. ")")
landDismount()
SandboxVars.DragonBloodline.Robes = true
-- parties d'avant la 0.4.2 : dragons sans robe → Rouille (le sien et les sauvages)
SandboxVars.DragonBloodline.WildDragons = 1        -- (sinon le sauvage peut être retiré avant le tic qui le migre)
local old = DBL.newDragon(true)
old.robe = nil
mine.robe = nil
run(0.5)
assert(mine.robe == "R", "ton dragon sans robe (partie d'avant) : pas devenu Rouille")
assert(old.robe == "R", "dragon sauvage sans robe (partie d'avant) : pas devenu Rouille")
DBL.removeDragon(old)
SandboxVars.DragonBloodline.WildDragons = 0
SandboxVars.DragonBloodline.Robes = false
end)()

-- ------------------------------------------------------------------ scénario 11 : besoins de ton dragon (0.5)
;(function()
print("== scénario 11 : besoins de ton dragon (0.5) — lien, faim, santé, humeur, soins, paliers, caractères, options")
local Needs, Care, Sim, Server = DBL.Needs, DBL.Care, DBL.Sim, DBL.Server
local SV = SandboxVars.DragonBloodline
SV.Robes, SV.Progression, SV.WildDragons = false, true, 0
SV.HungerRate, SV.DragonDamage, SV.BondRate, SV.Mood, SV.DragonCanDie, SV.FeedOthers = 1.0, 1.0, 1.0, true, false, false
worldHours = 1000 + 12                              -- midi (le Noir de gouffre est à l'aise la nuit)
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
-- la raison d'une entrée grisée (son info-bulle), ou nil
local function tipOf(o) return o and o.notAvailable and o.toolTip and o.toolTip.description or nil end
-- le temps de jeu passe (rattrapage par DBL_Server.needsMinute, au tic suivant)
local function advance(h) worldHours = worldHours + h; run(0.034) end
local function keepLanded(d) d.restUntil = worldHours + 1000; d.called = true end
local function bond() return Needs.bondOf(mine) end
local function setBond(v) mine.bond.sp = v end
freshRider(60.5, 140.5, 8)
mine = mineD()
assert(mine and mine.state == "away", "pas de dragon au nid pour le dragonnier")
assert(bond() == 30 and mine.hunger < 0.001 and mine.health == 1 and mine.stress == 0 and mine.needsAt ~= nil,
    "nouveau dragon : lien 30, repu, en forme, calme")
-- faim : +0,33 par jour de jeu, rattrapée d'un coup (dragon au nid, temps passé sans tic du serveur)
advance(24)
print(string.format("un jour de jeu au nid : faim %.3f, santé %.2f, humeur %.1f, lien %.1f", mine.hunger, mine.health, mine.stress, bond()))
assert(near(mine.hunger, 0.33, 0.004) and mine.health == 1 and mine.stress < 1 and near(bond(), 30, 0.01), "faim d'un jour de jeu (rattrapage)")
-- faim > 0,5 : endurance maximale 75 %
mine.hunger, mine.stamina = 0.6, 1
advance(1 / 60)
assert(near(mine.stamina, 0.75, 1e-6), "faim > 0,5 : endurance maximale 75 % (" .. mine.stamina .. ")")
mine.hunger = 0
-- appelé, monté : affamé (> 0,8), il ne souffle plus et ne décolle plus (chez le joueur ; serveur : souffle)
callMount()
keepLanded(mine)
mine.hunger = 0.9
run(0.2)
local h0, ch0, rb0 = #halos, mine.charges, riderBreaths
DBL.Ride.breathReady = 0
press(Keyboard.KEY_RIGHT)
run(0.2)
assert(mine.charges == ch0 and riderBreaths == rb0 and hasHalo(h0, "IGUI_DBL_TooHungryBreath"),
    "affamé : souffle refusé chez le joueur (pas de flammes)")
Server.handle("breath", player, { i = mine.id, x = mine.x + 5, y = mine.y, z = 0, a = 1, b = 0, r = 8 })
assert(mine.charges == ch0, "affamé : souffle forgé accepté par le serveur")
local z0 = mine.z
keys[17] = true; run(1.5); keys[17] = nil
assert(near(mine.z, z0, 0.02) and hasHalo(h0, "IGUI_DBL_TooHungryFly"), "affamé : il décolle")
-- affamé : -1 de lien et -0,05 de santé par heure de jeu
advance(2)
print(string.format("affamé 2 h : lien %.2f, santé %.3f", bond(), mine.health))
assert(near(bond(), 28, 0.05) and near(mine.health, 0.9, 0.006), "affamé : lien -1 et santé -0,05 par heure")
mine.hunger, mine.health = 0, 1
-- label au-dessus du cavalier : faim, blessure, nervosité
mine.hunger, mine.health, mine.stress = 0.6, 0.4, 70
local text = DBL.Ride.label(mine)
assert(text:find("IGUI_DBL_LabelHungry") and text:find("IGUI_DBL_LabelHurt") and text:find("IGUI_DBL_LabelNervous"),
    "texte du dragon monté : faim, blessure, nervosité (" .. tostring(text) .. ")")
mine.hunger, mine.health, mine.stress = 0, 1, 0
landDismount()
keepLanded(mine)
-- ---------------------------------------------------------------- nourrir (menu, action, serveur)
local steak = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
local rotten = player.inv:AddItem(newFood("Base.Chicken", "Poultry", -0.33, { rotten = true }))
local can = player.inv:AddItem(newFood("Base.CannedChiliOpen", "Meat", -0.16, { tags = { ["base:hasmetal"] = true } }))
local apple = player.inv:AddItem(newFood("Base.Apple", "Fruits", -0.15))
mine.hunger = 0.5
player.x, player.y = mine.x + 1.5, mine.y
local menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
local feedOpt = findOpt(menu, "^ContextMenu_DBL_Feed")
assert(feedOpt and not feedOpt.notAvailable and feedOpt.sub and #feedOpt.sub.opts == 1
    and feedOpt.sub.opts[1].text == "DisplayName_Base.Steak", "menu Nourrir : seulement la viande mangeable (pas pourrie, pas en boîte, pas de pomme)")
assert(findOpt(menu, "^ContextMenu_DBL_Info") and findOpt(menu, "^ContextMenu_DBL_Pet") and findOpt(menu, "^ContextMenu_DBL_RenameRobe"),
    "sous-menu du dragon : Info, Caresser, Nourrir, Renommer")
local x0, b0, h1 = #xpCalls, bond(), #halos
local o = feedOpt.sub.opts[1]
o.f(o.a, o.b, o.c)
assert(doActions() == 1, "action Nourrir pas faite")
print(string.format("nourri d'un steak : faim %.3f, lien %.0f, inventaire %d objets", mine.hunger, bond(), #player.inv.items))
assert(near(mine.hunger, 0.46, 1e-6) and bond() == b0 + 3 and not player.inv:contains(steak)
    and hasHalo(h1, "IGUI_DBL_Fed") and xpSince(x0, "addXp") == 1, "nourrir : faim -0,04, lien +3, viande retirée par le serveur, XP")
-- messages forgés : la même viande (déjà mangée), une pomme, de la viande pourrie, une boîte, rien à manger
local function forgedFeed(it, key)
    local h = #halos
    local hu = mine.hunger
    Server.handle("feed", player, { i = mine.id, it = it and it:getID() or 99999 })
    assert(mine.hunger == hu and hasHalo(h, key), "nourrir : message forgé accepté (" .. key .. ")")
end
forgedFeed(steak, "IGUI_DBL_NoSuchMeat")
forgedFeed(apple, "IGUI_DBL_NotMeat")
forgedFeed(rotten, "IGUI_DBL_MeatRotten")
forgedFeed(can, "IGUI_DBL_NotMeat")
forgedFeed(nil, "IGUI_DBL_NoSuchMeat")
local steak2 = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
mine.hunger = 0.01
forgedFeed(steak2, "IGUI_DBL_NotHungry")
assert(player.inv:contains(steak2), "nourrir sans faim : la viande a été retirée")
mine.hunger = 0.5
player.x = mine.x + 6
forgedFeed(steak2, "IGUI_DBL_TooFar")
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
feedOpt = findOpt(menu, "^ContextMenu_DBL_Feed")
assert(tipOf(feedOpt) == "IGUI_DBL_CareTooFar", "menu : Nourrir grisé, trop loin")
-- action commencée puis le joueur s'éloigne : action annulée, rien envoyé
player.x = mine.x + 1.5
Care.feed(player, mine.id, steak2)
player.x = mine.x + 6
assert(doActions() == 0 and player.inv:contains(steak2) and mine.hunger == 0.5, "action Nourrir faite de trop loin")
player.x = mine.x + 1.5
-- pas de viande, pas faim : grisé avec la raison
player.inv:Remove(steak2)
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
assert(tipOf(findOpt(menu, "^ContextMenu_DBL_Feed")) == "IGUI_DBL_NoMeat", "menu : Nourrir grisé, pas de viande")
player.inv:AddItem(steak2)
mine.hunger = 0.01
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
assert(tipOf(findOpt(menu, "^ContextMenu_DBL_Feed")) == "IGUI_DBL_NotHungry", "menu : Nourrir grisé, il n'a pas faim")
mine.hunger = 0
-- ---------------------------------------------------------------- caresser (une fois par heure de jeu)
mine.stress = 30
local petOpt = findOpt(menu, "^ContextMenu_DBL_Pet")
assert(petOpt and not petOpt.notAvailable, "menu : Caresser grisé sans raison")
x0, b0, h1 = #xpCalls, bond(), #halos
petOpt.f(petOpt.a, petOpt.b)
assert(doActions() == 1, "action Caresser pas faite")
assert(bond() == b0 + 2 and mine.stress == 20 and hasHalo(h1, "IGUI_DBL_Petted") and xpSince(x0, "addXp") == 1 and mine.petAt ~= nil,
    "caresser : lien +2, humeur -10, XP")
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
assert(tipOf(findOpt(menu, "^ContextMenu_DBL_Pet")) == "IGUI_DBL_PetTooSoon", "menu : Caresser grisé, déjà caressé")
h1 = #halos
Server.handle("pet", player, { i = mine.id })
assert(bond() == b0 + 2 and hasHalo(h1, "IGUI_DBL_PetTooSoon"), "caresser deux fois dans l'heure : accepté par le serveur")
advance(1.01)
keepLanded(mine)
Server.handle("pet", player, { i = mine.id })
assert(bond() == b0 + 4, "caresser une heure plus tard : refusé")
-- dragon en vol : entrées grisées « il vole »
mine.state = "called"
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
assert(tipOf(findOpt(menu, "^ContextMenu_DBL_Pet")) == "IGUI_DBL_CareFlying", "menu : Caresser grisé, il vole")
h1 = #halos
Server.handle("pet", player, { i = mine.id })
assert(hasHalo(h1, "IGUI_DBL_NotLanded"), "caresser un dragon en vol : accepté par le serveur")
mine.state = "landed"
-- ---------------------------------------------------------------- fiche du dragon
setBond(35)
local w = Care.openSheet(player, mine.id)
w:prerender(); w:render()
local seen = {}
for _, dd in ipairs(w.drawn) do seen[dd.t] = true end
assert(seen["IGUI_DBL_Sheet_Bond"] and seen["IGUI_DBL_SheetOutOf100(35)"] and seen["IGUI_DBL_Sheet_Hunger"] and seen["IGUI_DBL_Sheet_Health"]
    and seen["IGUI_DBL_Sheet_Mood"] and seen["IGUI_DBL_Sheet_Stamina"] and seen["IGUI_DBL_Sheet_Skill"], "fiche : lignes du niveau 8 (chiffres)")
local low = DBL.Dragon.sheetData(mine, 2)
local function rowOf(data, key) for _, r in ipairs(data.rows) do if r.key == key then return r end end end
assert(rowOf(low, "Bond").value == "IGUI_DBL_Bond_Familiar" and rowOf(low, "Hunger").value == "IGUI_DBL_Hunger_Full"
    and not rowOf(low, "Temper"), "fiche au niveau 2 : des mots, pas le caractère")
SV.Robes = true
mine.robe = "N"
assert(rowOf(DBL.Dragon.sheetData(mine, 5), "Temper").value == "IGUI_DBL_Temper_moody" and not rowOf(DBL.Dragon.sheetData(mine, 4), "Temper"),
    "fiche : le caractère de la robe à partir du niveau 5")
mine.robe = "R"
SV.Robes = false
Sim.sendHome(mine)
w:prerender()
assert(w.closed, "fiche restée ouverte, le dragon parti au nid")
-- ---------------------------------------------------------------- paliers du lien
-- < 20 : il ne vient qu'une fois sur deux au sifflet
setBond(10)
local came, ignored = 0, 0
for _ = 1, 20 do
    Sim.sendHome(mine)
    local h = #halos
    Server.handle("call", player, {})
    if hasHalo(h, "IGUI_DBL_CallIgnored") then ignored = ignored + 1 elseif hasHalo(h, "IGUI_DBL_Calling") then came = came + 1 end
    run(5.1)
end
print(string.format("lien 10 : %d venues, %d sifflets ignorés sur 20", came, ignored))
assert(came + ignored == 20 and ignored >= 4 and ignored <= 16, "lien < 20 : il vient une fois sur deux")
setBond(20)
ignored = 0
for _ = 1, 6 do
    Sim.sendHome(mine)
    local h = #halos
    Server.handle("call", player, {})
    if hasHalo(h, "IGUI_DBL_CallIgnored") then ignored = ignored + 1 end
    run(5.1)
end
assert(ignored == 0, "lien 20 : sifflet ignoré")
-- >= 40 : endurance 10 % plus lente à baisser ; santé < 0,5 : 20 % plus courte
local function drainOf(b, he)
    setBond(b); mine.health = he; mine.stamina = 1
    DBL.Dragon.drain(mine, 10, 8, false)
    return 1 - mine.stamina
end
local d39, d40, dHurt = drainOf(39, 1), drainOf(40, 1), drainOf(39, 0.4)
assert(near(d40 / d39, 0.9, 1e-6) and near(dHurt / d39, 1.25, 1e-6), "lien 40 : endurance × 0,9 ; blessé : × 1,25")
mine.health = 1
-- >= 60 : passager (avec le palier 4) ; vu par le serveur
mine.r = DBL.netId(player)
setBond(59)
local okP, whyP = Sim.passengerAllowed(mine)
assert(okP == false and whyP == "IGUI_DBL_NoPassengerBond", "lien 59 : passager permis")
setBond(60)
assert(Sim.passengerAllowed(mine) == true, "lien 60 : passager refusé")
mine.r = nil
-- >= 80 : arrive deux fois plus vite ; stress > 60 : deux fois moins vite
setBond(79); mine.stress = 0
local v79 = Sim.callSpeed(mine)
setBond(80)
local v80 = Sim.callSpeed(mine)
mine.stress = 70
local v80s = Sim.callSpeed(mine)
mine.stress = 0
assert(near(v80, v79 * 2) and near(v80s, v79), "vitesse à l'appel : lien 80 × 2, stress > 60 × 0,5")
-- lien 80 : il griffe un zombie collé à son cavalier posé, toutes les 3 s
callMount()
keepLanded(mine)
local snd0 = sounds.DBL_Claw or 0
local zc = newZombie(player.x + 0.6, player.y, 0)
run(3.3)
assert(zc.dead and (sounds.DBL_Claw or 0) > snd0, "lien 80 : le zombie collé au cavalier n'est pas griffé")
setBond(79)
local zc2 = newZombie(player.x + 0.6, player.y, 0)
run(3.5)
assert(not zc2.dead, "lien 79 : il griffe déjà")
zc.x, zc2.x = 300, 300
zc2.dead = true
-- ---------------------------------------------------------------- santé
-- blessé (< 0,5) : vitesse × 0,8 chez le joueur et sur le serveur
mine.health = 0.4
climb(1.5)
local vHurt = speedOver(4, true)
print(string.format("blessé, niveau 8, course : %.2f cases/s (en forme : 12,6)", vHurt))
assert(near(vHurt, 7 * 1.8 * 0.8, 0.05) and near(Server.maxSpeed(8, mine), 7 * 1.8 * 0.8), "blessé : vitesse × 0,8")
mine.health = 1
-- vol ensemble : faim +0,02 par minute de vol (+ le temps qui passe), lien +1 toutes les 2 minutes
setBond(50); mine.hunger = 0; mine.stamina = 1
keys[17] = true; run(120.5); keys[17] = nil
print(string.format("2 minutes de vol : faim %.4f (attendu 0,051), lien %.2f", mine.hunger, bond()))
assert(near(mine.hunger, 0.04 + 120.5 / 150 * 0.33 / 24, 0.004) and near(bond(), 51, 0.01), "vol : faim et lien")
-- souffle qui brûle un zombie : faim +0,01, lien +1
local dB = place(200.5, 200.5, nil, 1, 0)
local zB = newZombie(dB.x + 5, dB.y, 0)
local hB, bB = mine.hunger, bond()
DBL.Ride.breathReady = 0
mine.charges = 3
press(Keyboard.KEY_RIGHT); run(1.2)
print(string.format("souffle sur un zombie : en feu %s, faim +%.4f, lien %.1f -> %.1f", tostring(zB.fire), mine.hunger - hB, bB, bond()))
assert(zB.fire and near(mine.hunger - hB, 0.01, 0.001) and near(bond(), bB + 1), "souffle : faim +0,01, lien +1")
zB.x, zB.fire = 300, false
landDismount()
keepLanded(mine)
player.x, player.y = mine.x + 2.5, mine.y
-- zombies collés au dragon posé : -0,01 par seconde chacun ; l'humeur monte
mine.stress = 0
local za, zb = newZombie(mine.x + 0.5, mine.y, 0), newZombie(mine.x - 0.5, mine.y, 0)
run(5)
print(string.format("deux zombies collés 5 s : santé %.3f, humeur %.1f", mine.health, mine.stress))
assert(near(mine.health, 0.9, 0.02) and mine.stress > 5, "zombies collés : santé -0,01/s chacun, humeur en hausse")
za.x, zb.x = 300, 300
-- feux sous lui : -0,02 par seconde, lien -2 une fois par épisode
local sq = getCell():getGridSquare(mine.x, mine.y, 0)
sq:getProperties():set(IsoFlagType.burning)
mine.health, b0 = 1, bond()
run(2)
local bAfter = bond()
run(2)
sq:getProperties():unset(IsoFlagType.burning)
print(string.format("feu sous lui 4 s : santé %.3f, lien %.1f -> %.1f", mine.health, b0, bond()))
assert(near(mine.health, 0.92, 0.02) and near(bAfter, b0 - 2) and near(bond(), b0 - 2), "feux sous lui : santé -0,02/s, lien -2 une fois")
-- repos : +0,1 par heure de jeu, × 1,5 repu
mine.health, mine.hunger = 0.5, 0
advance(1)
assert(near(mine.health, 0.65, 0.003), "repos : santé +0,15 en une heure (repu)")
mine.health, mine.hunger = 0.5, 0.3
advance(1)
assert(near(mine.health, 0.6, 0.003), "repos : santé +0,1 en une heure")
mine.hunger = 0
-- à 0 : il s'enfuit au nid (sans cavalier), ne vient plus pendant 12 heures, puis revient à 0,3
player.x, player.y = mine.x + 2, mine.y
press(Keyboard.KEY_LEFT)                            -- (posé à côté : on monte)
assert(DBL.Ride.isMounted(), "pas remonté sur son dragon")
mine.health = 0.003
local zf = newZombie(mine.x + 0.4, mine.y, 0)
h1 = #halos
run(1)
zf.x = 300
print(string.format("santé à 0 : état %s, enfui %s, monté %s", mine.state, tostring(mine.fled), tostring(DBL.Ride.isMounted())))
assert(mine.state == "away" and mine.fled and not DBL.Ride.isMounted() and hasHalo(h1, "IGUI_DBL_DragonFled"),
    "santé à 0 : il ne s'enfuit pas au nid (ou garde son cavalier)")
h1 = #halos
run(5.1)
Server.handle("call", player, {})
assert(mine.state == "away" and hasHalo(h1, "IGUI_DBL_FledAway"), "enfui : il vient au sifflet")
advance(12.1)
assert(not mine.fled and mine.health >= 0.3 and mine.health < 0.31, "12 heures plus tard : pas revenu à 0,3")
h1 = #halos
run(5.1)
Server.handle("call", player, {})
assert(hasHalo(h1, "IGUI_DBL_Calling"), "revenu : il ne vient pas au sifflet")
local t = 0
while not DBL.Ride.nearestLanded(player, 6) and t < 45 do run(0.5); t = t + 0.5 end
keepLanded(mine)
-- option « Le dragon peut mourir »
SV.DragonCanDie = true
mine.health = 0.003
local zd = newZombie(mine.x + 0.4, mine.y, 0)
h1 = #halos
run(1)
zd.x = 300
assert(mineD() == nil and hasHalo(h1, "IGUI_DBL_DragonDied"), "option « peut mourir » : il ne meurt pas")
SV.DragonCanDie = false
run(5.1)
Server.handle("call", player, {})
mine = mineD()
assert(mine and Needs.bondOf(mine) == 30, "après sa mort, pas de nouveau dragon (lien 30) au prochain appel")
t = 0
while not DBL.Ride.nearestLanded(player, 6) and t < 45 do run(0.5); t = t + 0.5 end
keepLanded(mine)
-- ---------------------------------------------------------------- humeur
-- zombies près de lui posé : +2 par zombie par minute de jeu
advance(1 / 60)                                     -- (mise à jour des besoins juste avant : needsAt = maintenant)
mine.stress = 0
local zs3 = { newZombie(mine.x + 4, mine.y, 0), newZombie(mine.x - 4, mine.y, 0), newZombie(mine.x, mine.y + 4, 0) }
advance(10 / 60)
print(string.format("trois zombies à 4 cases, 10 minutes : humeur %.1f", mine.stress))
assert(near(mine.stress, 60, 1.5), "zombies près de lui : humeur +2 par zombie par minute")
for _, z in ipairs(zs3) do z.x = 300 end
-- repos : -5 par heure
mine.stress = 50
advance(2)
assert(near(mine.stress, 40, 0.2), "repos : humeur -5 par heure")
-- > 80 : nerveux, il refuse d'être monté pendant 10 minutes de jeu (chez le joueur et sur le serveur)
mine.stress = 85
advance(1 / 60)
assert(mine.nervous, "humeur > 80 : pas nerveux")
player.x, player.y = mine.x + 2, mine.y
local okM, whyM = DBL.Ride.canMount(player, mine)
assert(not okM and whyM == "IGUI_DBL_TooNervous", "nerveux : monté chez le joueur")
Server.handle("mount", player, { i = mine.id })
assert(mine.state == "landed" and mine.r == nil, "nerveux : monté par un message forgé")
mine.stress = 10
advance(1 / 60)
assert(mine.nervous, "nerveux : calmé avant 10 minutes")
advance(11 / 60)
assert(not mine.nervous and DBL.Ride.canMount(player, mine), "10 minutes plus tard : toujours nerveux")
-- option « Humeur » décochée : toujours calme
SV.Mood = false
mine.stress = 90
advance(1 / 60)
assert(mine.stress == 0 and not mine.nervous, "humeur décochée : stress gardé")
SV.Mood = true
-- ---------------------------------------------------------------- caractère des robes
SV.Robes = true
local function stressGain(robe, night)
    mine.robe = robe; mine.stress = 0
    Needs.addStress(mine, 10, night)
    return mine.stress
end
assert(near(stressGain("R", false), 7) and near(stressGain("N", false), 15) and near(stressGain("N", true), 8)
    and near(stressGain("G", false), 10), "caractère : Rouille calme × 0,7, Noir ombrageux × 1,5 (× 0,8 la nuit)")
worldHours = math.floor(worldHours / 24) * 24 + 23
assert(Needs.isNight(), "23 h : pas la nuit")
worldHours = worldHours + 14
assert(not Needs.isNight(), "13 h : la nuit")
mine.robe = "G"; setBond(30)
Needs.addBond(mine, "sp", 2)
assert(near(bond(), 33), "caractère : Gris docile, lien gagné × 1,5")
mine.robe = "P"; mine.health = 0.5
Needs.heal(mine, 0.1)
assert(near(mine.health, 0.7), "caractère : Pie robuste, santé regagnée × 2")
SV.Robes = false
mine.robe = "P"; mine.health = 0.5
Needs.heal(mine, 0.1)
assert(near(mine.health, 0.6), "robes décochées : caractère encore appliqué")
mine.robe, mine.health, mine.stress = "R", 1, 0
-- ---------------------------------------------------------------- options
SV.HungerRate = 0
mine.hunger = 0.3
advance(1)
assert(mine.hunger == 0, "faim à 0 : il a encore faim")
SV.HungerRate = 2
advance(12)
assert(near(mine.hunger, 0.33, 0.004), "faim × 2 : pas 0,33 en 12 heures")
SV.HungerRate = 1
mine.hunger = 0
SV.DragonDamage = 0
local zi = newZombie(mine.x + 0.4, mine.y, 0)
run(2)
zi.x = 300
assert(mine.health == 1, "blessures à 0 : il est blessé")
SV.DragonDamage = 1
SV.BondRate = 2
setBond(40)
advance(1.01)
keepLanded(mine)
player.x, player.y = mine.x + 1.5, mine.y
Server.handle("pet", player, { i = mine.id })
assert(near(bond(), 44), "lien × 2 : caresse pas à +4")
SV.BondRate = 0
advance(1.01)
keepLanded(mine)
Server.handle("pet", player, { i = mine.id })
assert(near(bond(), 44), "lien à 0 : le lien bouge encore")
SV.BondRate = 1
-- ---------------------------------------------------------------- rattrapage : trois jours sans le voir
SV.HungerRate = 0
Sim.sendHome(mine)
setBond(50); mine.stress = 0; mine.seenAt = worldHours
advance(96)
print(string.format("4 jours sans le voir (faim à 0) : lien %.2f, humeur %.1f", bond(), mine.stress))
assert(near(bond(), 49, 0.05) and near(mine.stress, 72, 0.5), "absence : lien -1 par jour après 3 jours, humeur +1 par heure après un jour")
SV.HungerRate = 1
-- ---------------------------------------------------------------- partie d'avant la 0.5
local old = DBL.newDragon(false)
old.owner, old.state, old.homeX, old.homeY, old.x, old.y = "ancien", "away", 0, 0, 0, 0
old.stamina, old.charges = 1, 3
advance(1 / 60)
print(string.format("dragon d'une partie 0.4 : lien %s, faim %.4f, santé %s", tostring(Needs.bondOf(old)), old.hunger or -1, tostring(old.health)))
assert(Needs.bondOf(old) == 40 and old.hunger < 0.001 and old.health == 1 and old.stress == 0 and old.needsAt ~= nil,
    "partie 0.4 : lien 40, repu (pas de rattrapage du temps d'avant)")
DBL.removeDragon(old)
-- sauvages : pas de besoins
local wild = DBL.newDragon(true)
advance(1 / 60)
assert(wild.hunger == nil and wild.bond == nil, "un dragon sauvage a des besoins")
DBL.removeDragon(wild)
SV.HungerRate, SV.DragonDamage, SV.Mood = 0, 0, false
end)()

local s = {}; for k, v in pairs(sounds) do table.insert(s, k .. "=" .. v) end
print("dessins 2D : " .. draws .. " ; appels 3D : " .. stats.calls3D .. " ; textures : " .. n .. " ; sons : " .. table.concat(s, " "))
assert((sounds.DBL_Wing or 0) > 0, "aucun son d'aile")
assert(netCalls == 0, "fonction réseau du jeu appelée en solo (" .. netCalls .. " fois)")
print("OK")
