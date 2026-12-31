-- Banc d'essai hors jeu du mod Dragon Bloodline : simule l'API du jeu (le strict nécessaire) et déroule
-- quatre scénarios. Usage : lua sim_dbl.lua <dossier media/lua> [real] [42.22]
-- (0.10.5) version du jeu simulée : 42.23 par défaut (setNoClip à un argument seulement) ; 42.22 : forme forcée.
-- Par défaut, les données du modèle 3D et des images 2D viennent de tests/fixtures/ ; avec « real »,
-- ce sont les fichiers générés du mod (DBL_ModelData.lua, DBL_SpriteData.lua).
local ROOT = arg[1]
local HERE = (arg[0] or ""):match("^(.*)[/\\]") or "."
local USE_REAL = arg[2] == "real"
GAME_MINOR = 23                   -- (global : limite des 200 locales)
for i = 2, #arg do
    local m = tostring(arg[i]):match("^42%.(%d+)$")
    if m then GAME_MINOR = tonumber(m) end
end
-- Kahlua n'a pas ces fonctions : on les retire pour qu'un appel plante ici aussi.
next = nil
-- 0.10.23 : graine du hasard (ZombRand) affichée et rejouable. Lua 5.4 et plus en tirent une au hasard à chaque
-- lancement : un échec rare ne se rejouait pas (vu une fois en 67 lancements du banc solo). DBL_SEED=<n> la rejoue.
-- Dans un bloc do : le bloc principal du banc solo est à la limite de 200 variables locales de Lua.
do
    local seed = tonumber(os.getenv("DBL_SEED") or "") or (os.time() % 1000000)
    math.randomseed(seed)
    print("graine du hasard : " .. seed .. " (pour la rejouer : DBL_SEED=" .. seed .. ")")
end
local real_random = math.random
math.random = nil
-- (Kahlua a table.sort, dans stdlib.lua du jeu ; seuls next et math.random manquent)
math.atan2 = function(y, x) return math.atan(y, x) end   -- Kahlua a atan2 (Lua 5.5 non)

local handlers = {}
Events = setmetatable({}, { __index = function(t, k)
    local e = { Add = function(f) handlers[k] = handlers[k] or {}; table.insert(handlers[k], f) end,
                Remove = function(f)
                    local l = handlers[k] or {}
                    for i = #l, 1, -1 do if l[i] == f then table.remove(l, i) end end
                end }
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
-- triches du jeu (no-clip forcé…) : seulement en mode debug ou en multijoueur (PlayerCheats.set / isSet →
-- isCheatAllowed : Core.debug, GameClient.client ou GameServer.server ; vérifié dans le jar 42.22.2)
function cheatsAllowed() return getDebug() or isClient() or isServer() end   -- (global : limite des 200 locales)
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
testLogTick = false                 -- (global : limite des 200 locales) option du joueur « Journal de test » (0.6)
getFileReader = function() return nil end   -- ModOptions.ini : voir sim_reglages.lua
getFileWriter = function() return nil end
PZAPI = { ModOptions = { create = function()
    return { addKeyBind = function(self, id, name, key) return { getValue = function() return key end } end,
             addTickBox = function(self, id, name, v, tip)
                 assert(id == "testlog" and v == false and type(name) == "string" and type(tip) == "string",
                     "addTickBox(id, nom, défaut décoché, info-bulle)")
                 return { getValue = function() return testLogTick end }
             end }
end } }
local keys = {}
isKeyDown = function(k) return keys[k] == true end
local KEYMAP = { Forward = 17, Backward = 31, Left = 30, Right = 32, Run = 42, Sprint = 219 }
-- volume par son (0.10.31) : aucun son dans ce banc, voir test_volume.lua
GameSounds = { getCategories = function() return { size = function() return 0 end } end }
SystemDisabler = { getEnableAdvancedSoundOptions = function() return true end }
local opt3D = true                -- option du jeu « objets au sol en 3D »
getCore = function() return {
    getKey = function(self, n) return KEYMAP[n] or 0 end,
    getAltKey = function(self, n) return ALTMAP and ALTMAP[n] or 0 end,     -- (global : limite des 200 locales)
    getGameVersion = function() return { getMajor = function() return 42 end,
                                         getMinor = function() return GAME_MINOR end } end,
    getScreenWidth = function() return 1920 end, getScreenHeight = function() return 1080 end,
    isOption3DGroundItem = function() return opt3D end, getOptionSoundVolume = function() return 8 end,
    getOptionMoodleSize = function() return moodleSizeOpt or 7 end,     -- (global : limite des 200 locales)
    getGoodHighlitedColor = function() return colorInfo(goodColor or { 0, 1, 0 }) end,
    getBadHighlitedColor = function() return colorInfo(badColor or { 1, 0, 0 }) end,
} end
function colorInfo(c) return { getR = function() return c[1] end, getG = function() return c[2] end, getB = function() return c[3] end } end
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
-- petit menu ouvert sous un bouton (ISContextMenu.get(joueur, x, y)) : le dernier ouvert est gardé
popupMenus = {}                     -- global : le bloc principal du banc est à 200 variables locales
ISContextMenu.get = function(pn, x, y)
    assert(type(pn) == "number" and type(x) == "number" and type(y) == "number", "ISContextMenu.get(joueur, x, y)")
    local m = newMenu()
    table.insert(popupMenus, m)
    return m
end
-- écran du joueur (écran partagé) et manette : un seul joueur, sans manette
getPlayerScreenLeft = function(pn) return 0 end
getPlayerScreenTop = function(pn) return 0 end
getPlayerScreenWidth = function(pn) return 1920 end
getPlayerScreenHeight = function(pn) return 1080 end
getJoypadData = function(pn) return nil end
getJoypadFocus = function(pn) return nil end
setJoypadFocus = function(pn, ui) end
Joypad = { BButton = 2 }
getMouseX = function() return 0 end
getMouseY = function() return 0 end
-- élément d'interface du jeu (ISUIElement), pour les moodles du dragon : le banc le dessine lui-même (draw) et
-- garde ce qui est dessiné dans e.frame (textures avec leur teinte, rectangles, textes)
ISUIElement = {}
ISUIElement.__index = ISUIElement
function ISUIElement:derive(name)
    local c = setmetatable({ Type = name }, { __index = self })
    c.__index = c
    return c
end
function ISUIElement.new(cls, x, y, w, h)
    for _, v in ipairs({ x, y, w, h }) do assert(type(v) == "number", "ISUIElement:new(x, y, w, h)") end
    return setmetatable({ x = x, y = y, width = w, height = h }, cls)
end
function ISUIElement:initialise() end
function ISUIElement:instantiate()
    self.javaObject = { consume = true, setConsumeMouseEvents = function(j, v) j.consume = v end }
end
function ISUIElement:addToUIManager() assert(self.javaObject, "addToUIManager avant instantiate"); self.shown = true end
function ISUIElement:removeFromUIManager() self.shown = false end
function ISUIElement:setAlwaysOnTop(v) self.onTop = v end
-- cadre de l'élément (comme ISUIElement du jeu : sans parent, x et y sont ceux de l'écran ; on dessine par rapport à lui)
function ISUIElement:setX(v) assert(type(v) == "number", "setX"); self.x = v end
function ISUIElement:setY(v) assert(type(v) == "number", "setY"); self.y = v end
function ISUIElement:setWidth(v) assert(type(v) == "number", "setWidth"); self.width = v end
function ISUIElement:setHeight(v) assert(type(v) == "number", "setHeight"); self.height = v end
function ISUIElement:getAbsoluteX() return self.x end
function ISUIElement:getAbsoluteY() return self.y end
local function uiFrame(e) e.frame = e.frame or { tex = {}, rects = {}, texts = {} }; return e.frame end
-- les dessins sont notés en coordonnées de l'écran (cadre de l'élément + position dans le cadre)
function ISUIElement:drawTextureScaled(t, x, y, w, h, a, r, g, b)
    assert(t ~= nil, "drawTextureScaled sans texture")
    for _, v in ipairs({ x, y, w, h, a, r, g, b }) do assert(type(v) == "number", "drawTextureScaled(t, x, y, w, h, a, r, g, b)") end
    table.insert(uiFrame(self).tex, { path = t.path, x = self.x + x, y = self.y + y, w = w, h = h, a = a, r = r, g = g, b = b })
end
function ISUIElement:drawRect(x, y, w, h, a, r, g, b)
    for _, v in ipairs({ x, y, w, h, a, r, g, b }) do assert(type(v) == "number", "drawRect(x, y, w, h, a, r, g, b)") end
    table.insert(uiFrame(self).rects, { x = self.x + x, y = self.y + y, w = w, h = h, r = r, g = g, b = b })
end
function ISUIElement:drawRectBorder(x, y, w, h, a, r, g, b)
    for _, v in ipairs({ x, y, w, h, a, r, g, b }) do assert(type(v) == "number", "drawRectBorder(x, y, w, h, a, r, g, b)") end
end
function ISUIElement:drawText(t, x, y, r, g, b, a, font)
    assert(type(t) == "string" and type(x) == "number" and type(y) == "number", "drawText(texte, x, y, r, g, b, a, police)")
    table.insert(uiFrame(self).texts, t)
end
-- colonne des moodles du cavalier (UIManager.getMoodleUI) : en haut à droite
UIManager = { getMoodleUI = function(pn) return { isVisible = function() return true end,
    getAbsoluteX = function() return 1860 end, getAbsoluteY = function() return 120 end } end }
-- bouton du jeu (ISButton) : le banc l'actionne lui-même (click)
ISButton = {}
ISButton.__index = ISButton
function ISButton:new(x, y, w, h, title, target, onclick)
    local b = setmetatable({ x = x, y = y, w = w, h = h, title = title, target = target, onclick = onclick, enable = true,
                             visible = true }, ISButton)
    return b
end
function ISButton:initialise() end
function ISButton:setX(v) self.x = v end
function ISButton:setY(v) self.y = v end
function ISButton:getWidth() return self.w end
function ISButton:getHeight() return self.h end
function ISButton:getAbsoluteX() return self.x end
function ISButton:getAbsoluteY() return self.y end
function ISButton:setTooltip(t) self.tooltip = t end
function ISButton:setVisible(v) self.visible = v end
function ISButton:click() assert(self.enable, "bouton grisé actionné"); self.onclick(self.target, self) end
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
labelLine = nil                     -- morceaux de la ligne A dessinés pendant l'image en cours
labelPieces = {}                    -- (global, limite des 200 locales) morceaux de la dernière ligne A dessinée
getTextManager = function() return {
    DrawStringCentre = function(self, font, x, y, text, r, g, b, a)
        assert(font == UIFont.Small and type(x) == "number" and type(y) == "number" and type(text) == "string",
            "DrawStringCentre(police, x, y, texte, r, g, b, a)")
        for _, v in ipairs({ r, g, b, a }) do assert(type(v) == "number" and v >= 0 and v <= 1, "couleur") end
        table.insert(labels, text)
    end,
    -- ligne A (0.5) : morceaux colorés, chacun avec son ombre noire ; une ligne par image (labels), ses couleurs
    -- (labelColors : texte -> rouge orangé ?)
    DrawString = function(self, font, x, y, text, r, g, b, a)
        assert(font == UIFont.Small and type(x) == "number" and type(y) == "number" and type(text) == "string",
            "DrawString(police, x, y, texte, r, g, b, a)")
        for _, v in ipairs({ r, g, b, a }) do assert(type(v) == "number" and v >= 0 and v <= 1, "couleur") end
        if r == 0 and g == 0 and b == 0 then return end           -- l'ombre
        labelLine = labelLine or {}
        table.insert(labelLine, { text = text, alert = (g < 0.6) })
    end,
    MeasureStringX = function(_, _, t) return TEXT_PX and #t * TEXT_PX or 100 end,       -- (TEXT_PX : pixels par lettre)
    getFontHeight = function() return 14 end,
} end
-- boîte de texte du jeu (ISTextBox), pour « Renommer » ; le banc appuie lui-même sur « OK »
local textBoxes = {}
ISTextBox = { new = function(self, x, y, w, h, text, default, target, onclick, playerNum, p1, p2)
    local box = { text = text, default = default, target = target, onclick = onclick, param1 = p1, param2 = p2 }
    function box:initialise() end
    function box:addToUIManager() table.insert(textBoxes, self) end
    function box:centerOnScreen(pn) self.centered = pn end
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
local zombies = {}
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
        isFree = function() return true end, hasFloorOverWater = function() return flags.water == true and flags.deck == true end,
        getX = function() return x end, getY = function() return y end,
        -- IsoGridSquare.getLightLevel : 1 (plein jour) ; light pour une case moins éclairée (0.10.21 : une case d'air
        -- créée par un mod n'est pas toujours éclairée par le jeu)
        getLightLevel = function(self) return self.light or 1 end,
        getZ = function() return z end,
        -- (0.10.34) IsoGridSquare.getMovingObjects : les zombies qui sont sur cette case
        getMovingObjects = function()
            local here = {}
            for _, zz in ipairs(zombies) do
                if math.floor(zz.x) == x and math.floor(zz.y) == y and math.floor(zz.z) == z then table.insert(here, zz) end
            end
            return { size = function() return #here end, get = function(_, i) return here[i + 1] end }
        end,
        has = function(_, f) assert(f ~= nil, "has(nil)"); return flags[f] == true end,
        getProperties = function() return { unset = function(_, f) assert(f ~= nil); flags[f] = nil end,
                                             set = function(_, f) flags[f] = true end } end,
        getObjects = function() return { size = function() return #objs end, get = function(_, i)
            assert(i >= 0 and i < #objs, "getObjects():get hors liste")
            local o = objs[i + 1]
            -- (0.10.5) IsoObject.getSprite : nil pour ces objets du banc sans sprite (sol, toit, feu)
            if o.getSprite == nil and getmetatable(o) == nil then
                setmetatable(o, { __index = { getSprite = function() return nil end } })
            end
            return o end } end,
        AddTileObject = function(self, o)
            table.insert(objs, o); o.square = self
            if o._class == "IsoFire" then flags.burning = true end   -- IsoFire.update pose ce drapeau
        end,
        -- (0.9.0) objets posés au sol (IsoGridSquare.AddWorldInventoryItem) : leurs types, dans items
        items = {},
        AddWorldInventoryItem = function(self, tp, xo, yo, zo)
            assert(type(tp) == "string" and xo >= 0 and xo <= 1 and yo >= 0 and yo <= 1, "AddWorldInventoryItem(type, x, y, z)")
            table.insert(self.items, tp)
            -- (0.10.29) gardé si le mod le demande (IsoWorldInventoryObject.setIgnoreRemoveSandbox)
            local kept = function(_, on) if on == true then self.kept = (self.kept or 0) + 1 end end
            return { getFullType = function() return tp end,
                getWorldItem = function() return { setIgnoreRemoveSandbox = kept } end }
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
-- numéros d'objets comme ceux du jeu (InventoryItemFactory.CreateItem : 1 233 423 à 2 147 483 645 ; relecture 0.5,
-- point 1) ; opts.uid pour en imposer un (négatif, par exemple)
local itemUid = 734512908
-- ItemTag : hasTag ne prend qu'un ItemTag (jar 42.22), jamais une chaîne (relecture 0.5, point 2)
ItemTag = { HAS_METAL = setmetatable({ name = "base:hasmetal" }, { __tostring = function() return "ItemTag.HAS_METAL" end }) }
local function newFood(ft, foodType, hunger, opts)
    opts = opts or {}
    itemUid = itemUid + 104729
    local it = { _class = opts.class or "Food", ft = ft, foodType = foodType, hunger = hunger, rotten = opts.rotten == true,
                 tags = opts.tags or {}, uid = opts.uid or itemUid }
    function it:getFoodType() return self.foodType end
    function it:getHungerChange() return self.hunger end
    function it:isRotten() return self.rotten end
    function it:hasTag(t)
        assert(type(t) == "table", "hasTag : un ItemTag attendu (jar 42.22 : hasTag(ItemTag)), pas « " .. tostring(t) .. " »")
        return self.tags[t] == true
    end
    function it:getID() return self.uid end
    function it:getFullType() return self.ft end
    function it:isFavorite() return self.favorite == true end
    function it:getDisplayName() return "DisplayName_" .. self.ft end
    -- Food.getName(joueur) : le nom de l'inventaire, avec l'état (mesuré sur les vraies classes : getDisplayName ne le dit pas)
    function it:getName(who)
        assert(type(who) == "table" and who.getInventory, "getName : le joueur attendu")
        return "Name_" .. self.ft .. (self.cooked and "_Cooked" or "")
    end
    function it:getContainer() return self.container end
    return it
end
local function newInventory()
    local inv = { items = {} }
    local function list(t) return { size = function() return #t end, get = function(_, i) return t[i + 1] end } end
    -- AddItem(type) : le jeu crée l'objet (0.9.0 : écailles, coke, jarre vide donnés par le serveur, API.giveItem)
    function inv:AddItem(it)
        if type(it) == "string" then it = newFood(it, nil, 0, { class = "InventoryItem" }) end
        table.insert(self.items, it); it.container = self; return it
    end
    function inv:contains(it, deep) for _, v in ipairs(self.items) do if v == it then return true end end return false end
    -- (le jeu prend un int : un nombre à virgule venu de Lua y est tronqué, comme un cast Java)
    function inv:getItemWithID(id)
        if type(id) == "number" and id ~= math.floor(id) then id = (id >= 0) and math.floor(id) or -math.floor(-id) end
        for _, v in ipairs(self.items) do if v.uid == id then return v end end
        return nil
    end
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
ISTimedActionQueue = { add = function(a) table.insert(actionQueue, a); return a end, clear = function(who) who.walkAct = false; who.acts = nil end,
    getTimedActionQueue = function(who) return { queue = who.acts or {} } end }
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
function ISCollapsableWindow:createChildren() self.children = self.children or {} end
-- addToUIManager instancie la fenêtre (createChildren une fois, comme ISUIElement:instantiate)
function ISCollapsableWindow:addToUIManager()
    table.insert(windows, self); self.shown = true
    if not self.instantiated then self.instantiated = true; self:createChildren() end
end
function ISCollapsableWindow:addChild(c) self.children = self.children or {}; table.insert(self.children, c) end
function ISCollapsableWindow:setInfo(t) self.info = t end
function ISCollapsableWindow:setResizable(v) self.resizable = v end
-- dessin : le banc garde les textures, les rectangles et les barres (ISUIElement:drawProgressBar)
function ISCollapsableWindow:drawRect(x, y, w, h, a, r, g, b)
    for _, v in ipairs({ x, y, w, h, a, r, g, b }) do assert(type(v) == "number", "drawRect(x, y, w, h, a, r, g, b)") end
    self.rects = self.rects or {}; table.insert(self.rects, { x = x, y = y, w = w, h = h })
end
function ISCollapsableWindow:drawRectBorder(x, y, w, h, a, r, g, b)
    for _, v in ipairs({ x, y, w, h, a, r, g, b }) do assert(type(v) == "number", "drawRectBorder(x, y, w, h, a, r, g, b)") end
end
function ISCollapsableWindow:drawTextureScaled(t, x, y, w, h, a, r, g, b)
    assert(t ~= nil, "drawTextureScaled sans texture"); self.textures = self.textures or {}; table.insert(self.textures, t)
end
function ISCollapsableWindow:drawTextureScaledAspect(t, x, y, w, h, a, r, g, b)
    assert(t ~= nil, "drawTextureScaledAspect sans texture"); self.textures = self.textures or {}; table.insert(self.textures, t)
end
function ISCollapsableWindow:drawProgressBar(x, y, w, h, f, fg)
    assert(type(f) == "number" and f >= 0 and f <= 1 and type(fg) == "table" and fg.r and fg.a, "drawProgressBar(x, y, w, h, f, couleur)")
    self.pbars = self.pbars or {}; table.insert(self.pbars, { x = x, w = w, f = f, fg = fg })
end
ISCollapsableWindowJoypad = ISCollapsableWindow:derive("ISCollapsableWindowJoypad")
function ISCollapsableWindowJoypad:insertNewLineOfButtons(b) self.joyButtons = self.joyButtons or {}; table.insert(self.joyButtons, b) end
function ISCollapsableWindow:removeFromUIManager() self.shown = false end
function ISCollapsableWindow:close() self.closed = true end
function ISCollapsableWindow:setTitle(t) self.title = t end
function ISCollapsableWindow:titleBarHeight() return 16 end
function ISCollapsableWindow:prerender() end
function ISCollapsableWindow:render() self.drawn = {}; self.pbars = {}; self.rects = {} end
function ISCollapsableWindow:getWidth() return self.width end
function ISCollapsableWindow:getHeight() return self.height end
function ISCollapsableWindow:setWidth(w) self.width = w end
function ISCollapsableWindow:setHeight(h) self.height = h end
function ISCollapsableWindow:drawText(t, x, y, r, g, b, a) table.insert(self.drawn, { t = t, x = x, r = r, g = g, b = b }) end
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
local function newZombie(x, y, z)
    local zz = { _class = "IsoZombie", x = x, y = y, z = z or 0, fire = false, spread = 6 }
    function zz:getX() return self.x end
    function zz:getY() return self.y end
    function zz:getZ() return self.z end
    function zz:setX(v) assert(type(v) == "number", "setX"); self.x = v end
    function zz:setY(v) assert(type(v) == "number", "setY"); self.y = v end
    -- en solo, le jeu dit « distant » pour TOUS les zombies (personne n'en a la main ; vu en jeu, pz-modkit 0.4.3) ;
    -- remote = copie d'un zombie qu'un autre joueur simule, en multijoueur
    function zz:isRemoteZombie()
        if not isClient() and not isServer() then return true end
        return self.remote == true
    end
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
animals = {}                                           -- mêmes méthodes de feu que les zombies (IsoGameCharacter)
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
    getAnimals = function() return { size = function() return #animals end, get = function(_, i) return animals[i + 1] end } end,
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
    if p:sub(1, 25) == "media/ui/DragonBloodline/" then           -- icônes du mod (moodles du dragon) : doivent exister
        local w, h = pngSize(ROOT .. "/../" .. p:sub(7))
        assert(w, "icône du mod absente : " .. p)
        return texture(p, w, h)
    end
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
    table.insert(frameCalls, { key = item.fullType, model = model, x = x, y = y, z = z, rot = rot,
                               sqz = sq.getZ and sq:getZ() or nil })       -- (0.10.19 : étage de la case qui l'éclaire)
    warmModels[model] = (warmModels[model] or 0) + 1
end

-- joueur
local function newPlayer(rider)
    local p = { x = 100.5, y = 100.5, z = 0, md = {}, dir = 0, sit = false, noclip = false, ign = false,
                dead = false, fallTime = 0, wounds = {}, rider = rider, square = true, vars = {}, inv = newInventory() }
    -- (0.10.35) IsoPlayer.playSound et son émetteur : le numéro du son, joué jusqu'à stopOrTriggerSound
    p.heard, p.soundsOn = {}, 0
    function p:playSound(name) self.heard[#self.heard + 1] = name; self.soundsOn = self.soundsOn + 1; return #self.heard end
    function p:getEmitter()
        return { isPlaying = function(_, k) return self.heard[k] ~= nil end,
            stopOrTriggerSound = function(_, k) assert(self.heard[k], "son inconnu"); self.soundsOn = self.soundsOn - 1 end }
    end
    function p:getInventory() return self.inv end
    function p:removeFromHands(it) end
    function p:isHandItem(it) return false end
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
    -- assis sur un banc ou couché sur un lit (sitonfurniture, onbed) : seul « getup » en sort (forceGetUp), et le jeu n'y
    -- accepte ni EventSitOnGround ni un renversement (vraies règles du jeu, 2026-12-27) ; se lever prend une seconde
    function p:isSittingOnFurniture() return self.furniture == "chair" end
    function p:isOnBed() return self.furniture == "bed" end
    function p:forceAwake() self.woken = (self.woken or 0) + 1; self.sleeping = false end
    -- règles du jeu : sitonground -> getup si forceGetUp ou isMoving (actiongroups/player/sitonground/to_getup.xml) ;
    -- isMoving mis par la marche automatique (PathFindBehavior2.update) et pas remis à faux quand on l'annule
    function p:reportEvent(e)
        if e == "EventSitOnGround" then
            assert(self.vars.DBL_Riding == true, "assis sans la pose de cavalier (DBL_Riding)")
            if not self.moving and not self.vars.forceGetUp and not self.furniture and not self.doing and not self.aim
                and clockMs >= (self.upAt or 0) then
                self.sit = true
            end
        end
    end
    -- viser (état « aim ») : EventSitOnGround refusé, et la touche n'est plus lue une fois les commandes coupées (vraies règles)
    function p:isAiming() return self.aim == true end
    function p:nullifyAiming() self.aim = false end
    -- (0.10.32) course et sprint « en bascule » : l'état que garde le jeu
    function p:isForceRun() return self.forceRun == true end
    function p:isForceSprint() return self.forceSprint == true end
    function p:setForceRun(v) self.forceRun = v end
    function p:setForceSprint(v) self.forceSprint = v end
    function p:isCurrentActionPathfinding() return self.walkAct == true end
    function p:isMoving() return self.moving == true end
    function p:setMoving(v) self.moving = v == true end
    function p:getPathFindBehavior2() local me = self; return { cancel = function() me.path = nil end } end
    function p:setPath2(v) if v == nil then self.path = nil end end
    function p:setAutoWalk(v) self.autoWalk = v end
    function p:getCurrentActionContextStateName()
        if self.furniture then return self.furniture == "bed" and "onbed" or "sitonfurniture" end
        if self.fishMs == clockMs then return "fishing" end          -- l'état ne change qu'à l'image suivante
        return self.doing or (self.sit and "sitonground") or (self.moving and "movement" or "idle")
    end
    -- traîner un corps (draggingbody-*) et pêcher (fishing) : le jeu n'y accepte pas EventSitOnGround (vraies règles du jeu,
    -- 2026-12-27) ; le corps lâché, ou FishingFinished, ramène debout
    function p:isDraggingCorpse() return self.doing ~= nil and self.doing:find("^draggingbody") ~= nil end
    function p:isGrappling() return self:isDraggingCorpse() end
    function p:setDoGrappleLetGo() if self:isDraggingCorpse() then self.doing, self.upAt = nil, clockMs + 1000 end end
    function p:getVariableBoolean(k) local v = self.vars[k]; return v == true or v == "true" end
    function p:setVariable(k, v)
        self.vars[k] = v
        if k == "FishingFinished" and v and self.doing == "fishing" then self.doing, self.fishMs = nil, clockMs end
        if k == "forceGetUp" and v then
            if self.furniture then self.furniture, self.upAt = nil, clockMs + 1000 end
            self.sit = false
        end
    end
    function p:clearVariable(k) self.vars[k] = nil end
    function p:setBumpType(t) self.bump = t end
    function p:getBodyDamage() local me = self; return { getBodyPart = function(_, bpt)
        return { AddDamage = function(_, v) table.insert(me.wounds, bpt .. ":" .. v) end,
                 setCut = function() end, setScratched = function() end, setBurned = function() end }
    end } end
    function p:StopAllActionQueue() end
    function p:isNoClip() return self.noclip and cheatsAllowed() end
    function p:isInvisible() return self.invisible == true end
    function p:isGhostMode() return self.ghost == true end
    function p:setNoClip(v, forced)
        if GAME_MINOR >= 23 then
            -- 42.23 : plus de forme forcée (« expected 1 argument, got 2 ») ; en solo, debug compris, comme avant
            assert(forced == nil, "expected 1 argument, got 2 (setNoClip : 42.23 n'a que la forme à un argument)")
        else
            assert(forced == true, "setNoClip sans isForced")
        end
        if cheatsAllowed() then self.noclip = v end                    -- PlayerCheats.set : rien en solo sans debug
    end
    -- collisions du jeu (champ IsoMovingObject.collidable, vrai au départ)
    p.collidable = true
    function p:setCollidable(v) self.collidable = v == true end
    function p:isCollidable() return self.collidable end
    function p:setIgnoreMovement(v) self.ign = v end
    function p:setBlockMovement(v) self.block = v end
    function p:isBlockMovement() return self.block == true end
    function p:getModData() return self.md end
    function p:getFullName() return self.fullName or "Jane Doe" end
    function p:getPlayerNum() return 0 end
    function p:isSneaking() return false end
    function p:setSneaking() end
    function p:isAsleep() return self.sleeping == true end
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
    -- règles du jeu 42.22.2 (0.6) : IsoPlayer.updateInternal2 remet collidable à vrai à chaque image (@1425), sauf
    -- si les déplacements sont ignorés (retour @1314) ; puis IsoMovingObject.postupdate fait ses collisions (DoCollide
    -- @667 → IsoGridSquare.testCollideAdjacent, sautées seulement en no-clip @15) si le personnage est collidable
    if not player.ign then player.collidable = true end
    if player.collidable and not player:isNoClip() and DBL and DBL.Ride and (DBL.Ride.dragonId or DBL.Ride.passengerOf) then
        stats.gameCollide = (stats.gameCollide or 0) + 1        -- collisions du jeu sur le personnage en selle
    end
    -- règle du jeu (PlayerSitOnGroundState.execute) : assis + touche de déplacement → il se relève,
    -- sauf si les déplacements sont bloqués (IsoPlayer.pressedMovement renvoie false)
    if player.path then player.moving = true end                       -- marche automatique en cours
    if player.sit and player.moving then player.sit = false; player.stoodUp = (player.stoodUp or 0) + 1 end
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
    labelLine = nil
    fire("OnPreUIDraw")
    if labelLine then
        local parts = {}
        for _, p in ipairs(labelLine) do table.insert(parts, p.text) end
        table.insert(labels, table.concat(parts))
        labelPieces = labelLine
    end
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
require "DragonBloodline/DBL_Moodles"
require "DragonBloodline/DBL_Server"      -- puis ceux de lua/server (en solo aussi, au chargement de la partie)
-- 0.6 : une erreur rattrapée par le mod (pcall puis DBL.logError) fait échouer le banc comme une erreur Lua
print = function(s, ...)
    if tostring(s):find("[DragonBloodline] ERROR ", 1, true) then error("erreur rattrapée par le mod : " .. tostring(s), 2) end
    return realPrint(s, ...)
end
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
QUITTE = DBL.Ride.getDragon()     -- (globale : 200 locales au plus ici)
QUITTE.stay = nil                 -- monté dans une partie d'avant la 0.10.28, ou après s'être posé pour un passager
press(Keyboard.KEY_LEFT)          -- descendre
assert(not DBL.Ride.isMounted(), "toujours monté")
assert(QUITTE.state == "landed" and QUITTE.stay == true, "0.10.28 : quitté, le dragon n'attend pas une minute réelle")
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
press(Keyboard.KEY_LEFT); player.x = player.x - 5; keys[200] = true; run(0.4); keys[200] = nil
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
-- (0.6.1) aucune case d'air sans case juste en dessous : le jeu la prendrait pour un plancher et ne dessinerait plus
-- le sol vu derrière elle (FBORenderCutaways$ChunkLevelData.calculateOccludingSquares) : taches noires au sol
do                                         -- (« created » est masquée plus bas par la table des objets)
    local high, orphans = 0, 0
    for key, sq in pairs(squares) do
        local x, y, z = key:match("^(-?%d+),(-?%d+),(-?%d+)$")
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if sq and z and z >= 2 and sq:getBuilding() == nil then   -- case d'air (hors du bâtiment et de son toit)
            high = high + 1
            if square(x, y, z - 1) == nil then orphans = orphans + 1 end
        end
    end
    print(string.format("cases d'air à l'étage 2 ou plus : %d, sans case en dessous : %d", high, orphans))
    assert(high > 0, "vol : aucune case d'air à l'étage 2 ou plus (le contrôle des colonnes ne voit rien)")
    assert(orphans == 0, string.format("%d case(s) d'air sans case en dessous : le jeu les prend pour un plancher "
        .. "qui cache le sol (taches noires, Ride.keepVisible)", orphans))
end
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
-- 0.10.26 : administrateur invisible, puis fantôme : les sauvages passent sans l'attaquer (comme les zombies du jeu)
for _, how in ipairs({ "invisible", "ghost" }) do
    player[how] = true
    for _ = 1, 1500 do run(1) end
    assert(#player.wounds == 0, "administrateur " .. how .. " attaqué par un dragon sauvage")
    player[how] = nil
end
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
-- (0.10.26) un animal aussi : une vache d'un enclos allumait un vrai incendie
do
    local cow, hen = newZombie(zg.x + 0.5, zg.y + 0.5, 0), newZombie(zg.x + 40.5, zg.y + 0.5, 0)
    table.remove(zombies); table.remove(zombies)
    cow.fire, hen.fire = true, true
    animals[1], animals[2] = cow, hen
    run(0.5)
    assert(walker.spread == 0, "zombie enflammé par un feu au sol : propagation pas coupée")
    assert(cow.spread == 0, "animal enflammé par un feu au sol : propagation pas coupée")
    assert(hen.spread == 6, "animal en feu loin des nôtres : sa propagation a changé")
    animals[1], animals[2], cow.fire, hen.fire = nil, nil, false, false
end
-- (0.10.26) la valeur du jeu est rendue une fois le zombie éteint (ou son objet réutilisé pour un autre), jamais avant
do
    clockMs = clockMs + DBL.Dragon.HUSH_MS + 1000
    DBL.Dragon.unhush()
    assert(walker.spread == 0, "zombie qui brûle encore : propagation rendue")
    walker.fire = false
    local burning = zombies[2].fire
    zombies[2].fire = false
    DBL.Dragon.hush(zombies[2])
    DBL.Dragon.unhush()
    assert(walker.spread == 6 and zombies[2].spread == 0, "zombie éteint : propagation pas rendue, ou rendue trop tôt au suivant")
    clockMs = clockMs + DBL.Dragon.HUSH_MS - 1000
    DBL.Dragon.hush(zombies[2])                          -- repris par un second souffle : la valeur gardée est celle du jeu
    clockMs = clockMs + 2000
    DBL.Dragon.unhush()
    assert(zombies[2].spread == 0, "second souffle : délai pas repris")
    clockMs = clockMs + DBL.Dragon.HUSH_MS
    DBL.Dragon.unhush()
    assert(zombies[2].spread == 6, "second souffle : valeur du jeu perdue")
    for z in pairs(DBL.Dragon.hushed) do assert(z.fire, "zombies éteints retenus pour rien") end
    -- rendue par la boucle du jeu, sans appel direct
    DBL.Dragon.hush(zombies[2])
    DBL.Dragon.hushed[zombies[2]].ms = clockMs - DBL.Dragon.HUSH_MS - 1
    run(1.5)
    assert(zombies[2].spread == 6, "propagation jamais rendue en jeu")
    walker.fire, walker.spread, zombies[2].fire, zombies[2].spread = true, 0, burning, burning and 0 or 6
end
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
h0 = #halos
press(Keyboard.KEY_RIGHT); run(0.3); press(Keyboard.KEY_RIGHT); run(1.2)
assert(not hasHalo(h0, "IGUI_DBL_BreathTooSoon"), "0.10.27 : rien à dire d'une touche appuyée deux fois pendant le jet")
print(string.format("niveau 2 : souffle, %d zombie(s) en feu, %d charge(s)", litCount(), mine.charges))
assert(riderBreaths == rb + 1 and mine.charges == ch - 1, "niveau 2 : un souffle, une charge")
assert(litCount() == 6, "niveau 2 : les 6 zombies du cône en feu")
assert(xpSince(xpB, "addXp", 4) == 1, "XP du souffle : +4 au plus (6 zombies)")
run(1); press(Keyboard.KEY_RIGHT); run(0.2)
assert(riderBreaths == rb + 1, "niveau 2 : 6 s entre deux souffles chez le joueur")
assert(hasHalo(h0, "IGUI_DBL_BreathTooSoon"), "0.10.27 : souffle demandé trop tôt : un texte le dit")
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
-- 0.10.32 : course en bascule (options du jeu) : l'état gardé par le jeu compte, touche lâchée
for _, k in ipairs({ "forceRun", "forceSprint" }) do
    place(60, 60, nil, 1, 0)
    player[k] = true
    v3 = speedOver(4)
    player[k] = false
    assert(math.abs(v3 - 7 * 0.85 * 1.8) < 0.05, string.format("niveau 3 : course en bascule (%s, %.2f)", k, v3))
end
place(60, 60, nil, 1, 0)
v3 = speedOver(4)
assert(math.abs(v3 - 7 * 0.85) < 0.05, string.format("niveau 3 : sans course (%.2f)", v3))
-- 0.10.37 : la deuxième touche de chaque action (Options > Touches), seule enfoncée ; { action, touche, sens attendu en x et en y }
ALTMAP = { Forward = 23, Backward = 24, Left = 36, Right = 38, Run = 54, Sprint = 53 }
for _, t in ipairs({ { "Forward", -1, -1 }, { "Backward", 1, 1 }, { "Left", -1, 1 }, { "Right", 1, -1 } }) do
    place(60, 60, nil, 1, 0)
    keys[ALTMAP[t[1]]] = true; run(3); keys[ALTMAP[t[1]]] = nil
    assert(DBL.Ride.vx * t[2] > 1 and DBL.Ride.vy * t[3] > 1, string.format("deuxième touche « %s » : %.2f, %.2f", t[1],
        DBL.Ride.vx, DBL.Ride.vy))
end
for _, k in ipairs({ "Run", "Sprint" }) do
    place(60, 60, nil, 1, 0)
    keys[ALTMAP[k]] = true; v3 = speedOver(4); keys[ALTMAP[k]] = nil
    assert(math.abs(v3 - 7 * 0.85 * 1.8) < 0.05, string.format("deuxième touche « %s » : %.2f", k, v3))
end
-- une deuxième touche qui est aussi une touche du dragon : celle du dragon l'emporte (la flèche haut monte sans avancer)
for _, o in ipairs({ DBL.Ride.keyUp, DBL.Ride.keyDown, DBL.Ride.keyFire, DBL.Ride.keyAction }) do
    place(60, 60, nil, 1, 0)
    ALTMAP = { Forward = o:getValue() }
    keys[ALTMAP.Forward] = true; run(3); keys[ALTMAP.Forward] = nil
    assert(math.abs(DBL.Ride.vx) < 0.01 and math.abs(DBL.Ride.vy) < 0.01, "touche du dragon prise pour une touche de déplacement")
end
ALTMAP = nil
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
keys[17] = true                                    -- 0.10.9 : même en avançant (le décollage auto le remontait)
local landedT = nil
for i = 1, 200 do
    run(0.033)
    if not landedT and DBL.Ride.isGrounded(DBL.Ride.getDragon()) then landedT = i * 0.033 end
end
keys[200], keys[17] = nil, nil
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
-- (0.10.26) en selle, dragon posé : son souffle le fatigue, sans « pose-toi bientôt » ni « il descend se poser »
do
    local ch, hu, bond = mine.charges, mine.hunger, mine.bond
    for _, s in ipairs({ 0.28, 0.02 }) do
        for _, flying in ipairs({ false, true }) do
            run(7)                                 -- 6 s entre deux souffles au niveau 3
            assert(DBL.Ride.isGrounded(DBL.Ride.getDragon()), "souffle posé : le dragon n'est pas au sol")
            mine.stamina, mine.charges, mine.hunger, mine.tired = s, 3, 0, false
            local z, h = mine.z, #halos
            if flying then mine.z = z + 3 end
            DBL.Server.handle("breath", player, { i = mine.id, x = mine.x + 5, y = mine.y, z = 0, a = 1, b = 0, r = 8 })
            assert(mine.stamina < s and mine.charges < 3, "souffle posé ou en vol : refusé")
            assert(hasHalo(h, s > 0.1 and "IGUI_DBL_StaminaLow" or "IGUI_DBL_StaminaOut") == flying,
                (flying and "souffle en vol : pas prévenu à " or "souffle posé : texte de vol à ") .. s .. " d'endurance")
            assert((mine.tired == true) == (s < 0.1), "souffle : épuisé mal noté")
            mine.z = z
        end
    end
    mine.stamina = 0.3
    run(0.1)
    assert(not mine.tired, "souffle posé : pas reposé à 30 %")
    mine.charges, mine.hunger, mine.bond = ch, hu, bond
end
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
-- 0.10.13 : un personnage non joueur d'un autre mod (un IsoPlayer, numéro 0 lui aussi) n'est pas posé sur la selle
do
    local npc = newPlayer(false)
    npc.x, npc.y, npc.z = 140.5, 140.5, 0
    fire("OnPlayerUpdate", npc)
    assert(npc.x == 140.5 and npc.y == 140.5 and npc.z == 0, string.format(
        "0.10.13 : personnage non joueur posé sur la selle (%.1f, %.1f, %.1f)", npc.x, npc.y, npc.z))
    -- sa mort (ou celle d'un animal, un IsoPlayer lui aussi) n'est pas celle du cavalier : le vol continue
    fire("OnPlayerDeath", npc)
    assert(DBL.Ride.isMounted() and DBL.Ride.dragonId == mine.id,
        "0.10.13 : la mort d'un personnage non joueur fait descendre le cavalier (« rider died »)")
end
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
mine.restUntil, mine.stay = DBL.hours(), nil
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
    and not player.md.DBL_startGiven, "niveau de départ marqué « donné » sans l'avoir donné")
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
assert(player.xp == xpBefore and ((DBL.store().xpKept or {}).sp or {}).n == 4, "hors du monde : XP gardée en réserve")
player.inWorld = true
run(1.5)
print(string.format("XP gardée hors du monde puis versée : +%.2f", player.xp - xpBefore))
assert(math.abs(player.xp - xpBefore - 1.0) < 1e-9 and (DBL.store().xpKept or {}).sp == nil, "réserve d'XP versée une fois")
-- 0.10.8 et 0.10.9 : la réserve et le niveau de départ appartiennent au personnage. La réserve est gardée par le
-- serveur seul (données de la partie, avec le nom du personnage : le jeu du joueur renvoie sa copie des données du
-- personnage à chaque vêtement changé, et l'écraserait). Un personnage recréé sur le même compte (autre nom, ses propres
-- données) ne reçoit pas la réserve du mort, et reçoit, lui, son niveau de départ ; à la mort (OnCharacterDeath, ou
-- isDead() vu par le serveur), la réserve part ; celle d'une partie de la 0.10.7 (par compte) est versée une fois ;
-- celle de la 0.10.8 (données du personnage) n'est pas lue. (Dans une fonction : la limite des 200 locales.)
;(function()
local function recreated(without)
    local md = {}
    for k, v in pairs(player.md) do if k ~= without then md[k] = v end end
    return md
end
local function keptN() local e = (DBL.store().xpKept or {}).sp; return e and e.n end
local flightEvery = DBL.Skill.XP_FLIGHT_EVERY
DBL.Skill.XP_FLIGHT_EVERY = 1e9                     -- pas d'XP de vol pendant ces mesures
player.inWorld = false
xpBefore = player.xp
DBL.Skill.addXp(player, 1, "test")
local mdDead, nameDead = player.md, player.fullName
player.md = recreated("DBL_startGiven")
player.fullName = "Other Person"
fire("OnNewGame", player, nil)                      -- le jeu crée le personnage (0.10.10 : pas un renommé)
player.inWorld = true
run(1.5)
assert(player.xp == xpBefore and keptN() == nil, string.format(
    "0.10.9 : la réserve du mort versée au personnage recréé, ou gardée (+%.2f, %s)", player.xp - xpBefore, tostring(keptN())))
player.md, player.fullName = mdDead, nameDead
player.inWorld = false
DBL.Skill.addXp(player, 1, "test")
player._class = "IsoPlayer"
fire("OnCharacterDeath", player)
player._class = nil
assert(keptN() == nil, "0.10.9 : réserve gardée après la mort du personnage (OnCharacterDeath)")
DBL.Skill.addXp(player, 1, "test")
player.dead = true
DBL.Server.payXp()
player.dead = false
assert(keptN() == nil, "0.10.9 : réserve gardée après une mort que l'évènement a manquée (isDead)")
player.inWorld = true
player.md.DBL_xpKept = 5
xpBefore = player.xp
run(1.5)
assert(player.xp == xpBefore, string.format("0.10.9 : réserve de la 0.10.8 (données du personnage) versée (+%.2f)",
    player.xp - xpBefore))
player.md.DBL_xpKept = nil
DBL.store().xpBank = { sp = 2 }
run(1.5)
run(1.5)
assert(math.abs(player.xp - xpBefore - 0.5) < 1e-9 and DBL.store().xpBank.sp == nil,
    string.format("0.10.8 : réserve d'une partie 0.10.7 pas versée une seule fois (+%.2f)", player.xp - xpBefore))
-- 0.10.10 : un administrateur renomme le personnage (fenêtre Statistiques du joueur), sans mort : la réserve suit le
-- nouveau nom et lui est versée ; après une mort, le nom noté est effacé (le personnage suivant n'est pas un renommé)
DBL.Server.payXp()
local nameNoted = (DBL.store().names or {}).sp
player.inWorld = false
DBL.Skill.addXp(player, 1, "test")
local nameBefore = player.fullName
player.fullName = "Renamed Person"
DBL.Skill.addXp(player, 1, "test")                  -- 0.10.11 : XP dans la seconde qui suit, avant Server.payXp
player.inWorld = true
xpBefore = player.xp
run(1.5)
assert(math.abs(player.xp - xpBefore - 2.0) < 1e-9 and keptN() == nil, string.format(
    "0.10.10/0.10.11 : réserve du personnage renommé perdue ou gardée (+%.2f attendu +2.00, %s)", player.xp - xpBefore,
    tostring(keptN())))
assert(nameNoted == nameBefore or (nameNoted == "Jane Doe" and nameBefore == nil), "0.10.10 : nom du personnage pas noté")
assert(DBL.store().names.sp == "Renamed Person", "0.10.10 : nouveau nom pas noté")
-- 0.10.10 : renommé pendant que l'XP est en réserve, sans autre XP ensuite : Server.payXp suit le nom chaque seconde,
-- avant de verser, et la réserve va au renommé
player.inWorld = false
DBL.Skill.addXp(player, 1, "test")
player.fullName = "Quiet Rename"
player.inWorld = true
xpBefore = player.xp
run(1.5)
assert(player.xp > xpBefore and keptN() == nil and DBL.store().names.sp == "Quiet Rename", string.format(
    "0.10.10 : personnage renommé sans autre XP : réserve perdue (+%.2f, %s)", player.xp - xpBefore, tostring(keptN())))
player.fullName = "Renamed Person"
run(1.5)
player._class = "IsoPlayer"
fire("OnCharacterDeath", player)
player._class = nil
assert(DBL.store().names.sp == nil, "0.10.10 : nom noté gardé après la mort")
player.fullName = nameBefore
DBL.Server.payXp()
-- 0.10.11 : renommé puis mort dans la même seconde : la réserve et le nom noté partent quand même
player.inWorld = false
DBL.Skill.addXp(player, 1, "test")
player.fullName = "Dying Person"
player._class = "IsoPlayer"
fire("OnCharacterDeath", player)
player._class = nil
assert(keptN() == nil and DBL.store().names.sp == nil, string.format(
    "0.10.11 : renommé puis mort dans la seconde : réserve %s, nom noté %s", tostring(keptN()),
    tostring(DBL.store().names.sp)))
-- 0.10.11 : un nouveau personnage du même nom (la mort d'avant n'a pas été vue) : sa création vide la réserve
player.fullName = nameBefore
DBL.Server.payXp()
DBL.Skill.addXp(player, 1, "test")
fire("OnNewGame", player, nil)
assert(keptN() == nil, "0.10.11 : réserve d'un personnage d'avant gardée à la création d'un nouveau du même nom")
player.inWorld = true
DBL.Server.payXp()
-- 0.10.10 : partie de la 0.10.9 (aucun nom noté) avec la réserve d'un autre personnage du compte : pas versée
DBL.store().names = nil
DBL.store().xpKept = { sp = { n = 4, who = "Someone Else" } }
xpBefore = player.xp
run(1.5)
assert(player.xp == xpBefore and keptN() == nil, string.format(
    "0.10.10 : réserve d'un autre personnage (partie 0.10.9) versée ou gardée (+%.2f, %s)", player.xp - xpBefore,
    tostring(keptN())))
-- 0.10.12 : la réserve par compte d'une partie de la 0.10.7 (sans nom) part aussi à la création d'un nouveau personnage
DBL.store().xpBank = { sp = 3 }
fire("OnNewGame", player, nil)
xpBefore = player.xp
run(1.5)
assert(player.xp == xpBefore and DBL.store().xpBank.sp == nil, string.format(
    "0.10.12 : réserve d'une partie 0.10.7 versée au nouveau personnage (+%.2f)", player.xp - xpBefore))
-- 0.10.12 : un animal (IsoAnimal hérite d'IsoPlayer ; en solo, même compte que le joueur) ou un personnage non joueur
-- d'un autre mod meurt : ni renommage du dragonnier, ni réserve perdue (vu au tour 8 sur la 0.10.11)
do
    DBL.Server.payXp()
    player.inWorld = false
    DBL.Skill.addXp(player, 1, "test")
    local keptB, nameB = keptN(), DBL.store().names.sp
    local inst = instanceof
    instanceof = function(o, c)
        if type(o) == "table" and o._class == "IsoAnimal" then return c == "IsoAnimal" or c == "IsoPlayer" end
        return inst(o, c)
    end
    for _, x in ipairs({ { "IsoAnimal", "Holstein Cow" }, { "IsoPlayer", "Wandering Stranger" } }) do
        local o = { _class = x[1] }
        function o:isDead() return true end
        function o:getFullName() return x[2] end
        function o:getUsername() return nil end
        fire("OnCharacterDeath", o)
        assert(keptN() == keptB and DBL.store().names.sp == nameB, string.format(
            "0.10.12 : mort de « %s » (%s) prise pour celle du dragonnier : réserve %s → %s, nom noté %s → %s",
            x[2], x[1], tostring(keptB), tostring(keptN()), tostring(nameB), tostring(DBL.store().names.sp)))
    end
    instanceof = inst
    player.inWorld = true
    DBL.Server.payXp()
end
-- 0.10.12 : le personnage d'avant, mort, encore vu une fois après la création du suivant (liste des joueurs en
-- retard) : ce n'est pas un renommage du nouveau, qui garde son nom noté et sa réserve
do
    local nameNow = DBL.store().names.sp
    local old = { _class = "IsoPlayer", dead = false }
    function old:isDead() return self.dead end
    function old:getFullName() return "Old Self" end
    function old:getUsername() return nil end
    DBL.store().names.sp = "Old Self"
    DBL.Skill.followName(old)            -- vu vivant
    old.dead = true
    fire("OnNewGame", player, nil)
    DBL.Skill.forget(old)                -- comme Server.payXp, s'il était encore dans la liste (avant tout autre appel)
    assert(DBL.store().names.sp == nameNow, string.format(
        "0.10.12 : la mort d'avant prise pour un renommage du nouveau personnage : nom noté %s (%s attendu)",
        tostring(DBL.store().names.sp), tostring(nameNow)))
    player.inWorld = false
    DBL.Skill.addXp(player, 1, "test")
    local keptB = keptN()
    DBL.Skill.forget(old)
    assert(keptN() == keptB and keptB ~= nil, string.format(
        "0.10.12 : réserve du nouveau personnage perdue à la mort d'avant vue en retard : %s → %s", tostring(keptB),
        tostring(keptN())))
    player.inWorld = true
    DBL.Server.payXp()
end
local xpAlive, xpN = player.xp, #xpCalls
player.md = recreated("DBL_startGiven")
setLevel(player, 0)
run(1.5)
assert(xpSince(xpN, "noMult", 150) == 1 and player:getPerkLevel(PERK) == 2,
    "0.10.8 : personnage recréé (trait sans le métier) : pas de niveau de départ")
player.md, player.xp = mdDead, xpAlive
DBL.Skill.XP_FLIGHT_EVERY = flightEvery
end)()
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
-- 0.10.28 : une partie qui commence à 7 h : l'âge du monde saute de 24 heures à la première image, après la création du
-- dragon. Ni faim ni absence, même si une première minute est passée avant le saut ; puis le temps compte comme avant
assert(mine.newborn == 2 or mine.newborn == 1, "nouveau dragon : pas marqué nouveau-né")
advance(24)
assert(mine.hunger < 0.001 and mine.seenAt == worldHours and mine.needsAt == worldHours,
    "départ à 7 h : " .. mine.hunger .. " de faim à la première minute")
advance(1 / 60); advance(1 / 60)
assert(mine.newborn == nil, "nouveau-né après trois minutes")
mine.hunger = 0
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
local can = player.inv:AddItem(newFood("Base.CannedChiliOpen", "Meat", -0.16, { tags = { [ItemTag.HAS_METAL] = true } }))
local apple = player.inv:AddItem(newFood("Base.Apple", "Fruits", -0.15))
mine.hunger = 0.5
player.x, player.y = mine.x + 1.5, mine.y
local menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
local feedOpt = findOpt(menu, "^ContextMenu_DBL_Feed")
assert(feedOpt and not feedOpt.notAvailable and feedOpt.sub and #feedOpt.sub.opts == 1
    and feedOpt.sub.opts[1].text == "Name_Base.Steak", "menu Nourrir : seulement la viande mangeable (pas pourrie, pas en boîte, pas de pomme)")
assert(findOpt(menu, "^ContextMenu_DBL_Info") and findOpt(menu, "^ContextMenu_DBL_Pet") and findOpt(menu, "^ContextMenu_DBL_RenameRobe"),
    "sous-menu du dragon : Info, Caresser, Nourrir, Renommer")
local x0, b0, h1 = #xpCalls, bond(), #halos
local o = feedOpt.sub.opts[1]
o.f(o.a, o.b, o.c)
-- (0.10.35) nourrir s'entend, comme pour les bêtes du jeu ; le son s'arrête à la fin du geste, et si le geste est coupé
local nHeard = #player.heard
assert(doActions() == 1, "action Nourrir pas faite")
assert(#player.heard == nHeard + 1 and player.heard[nHeard + 1] == "GiveFoodAnimal" and player.soundsOn == 0, "nourrir : geste muet, ou son laissé après le geste")
local cut = DBL.Care.Action:new(player, mine, "feed", steak)
cut:start(); cut:stop()
assert(#player.heard == nHeard + 2 and player.soundsOn == 0 and cut.stopped, "nourrir : son laissé après un geste coupé")
cut = DBL.Care.Action:new(player, mine, "pet", nil)
cut:start(); cut:stop()
assert(#player.heard == nHeard + 2, "caresser : le bruit du repas")
print(string.format("nourri d'un steak (numéro %d) : faim %.3f, lien %.2f, inventaire %d objets", steak:getID(), mine.hunger,
    bond(), #player.inv.items))
-- un steak retire 0,04 : lien, humeur et XP au prorata (0,1 de faim = le gain plein : × 0,4 ; relecture 0.5, point 3)
local _, xpN = xpSince(x0, "addXp")
assert(steak:getID() > 1e7 and near(mine.hunger, 0.46, 1e-6) and near(bond(), b0 + 1.2) and not player.inv:contains(steak)
    and hasHalo(h1, "IGUI_DBL_Fed") and xpSince(x0, "addXp") == 1, "nourrir : faim -0,04, lien +1,2, viande retirée par le serveur, XP")
-- (0.10.35) vingt steaks, dont un favori et trois cuits : une ligne par sorte, la même dans les trois menus, le favori en dernier
do
    local keep, herd = player.inv.items, {}
    player.inv.items = herd
    for k = 1, 20 do
        local it = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
        it.favorite = k == 1; it.cooked = k > 17
    end
    player.inv:AddItem(newFood("Base.Rabbitmeat", "Game", -0.3)).favorite = true
    local function lines(sub, what)
        local seen, n = {}, 0
        for _, l in ipairs(sub.opts) do
            assert(not seen[l.text], what .. " : deux lignes « " .. l.text .. " »")
            seen[l.text] = l.c or (l.args and l.args[3]); n = n + 1
        end
        assert(n == 3 and seen["Name_Base.Steak"] and seen["Name_Base.Steak_Cooked"] and seen["Name_Base.Rabbitmeat"],
            what .. " : " .. n .. " lignes au lieu de 3 (steak, steak cuit, lapin)")
        assert(not seen["Name_Base.Steak"]:isFavorite(), what .. " : le steak favori avant les autres")
        assert(sub.opts[3].text == "Name_Base.Rabbitmeat", what .. " : le lapin, seul et favori, pas en dernier")
    end
    local own, other = newMenu(), newMenu()
    DBL.Care.fillMenu(player, own, mine, function() end)
    lines(findOpt(own, "^ContextMenu_DBL_Feed").sub, "menu de son dragon")
    DBL.Care.fillOthersMenu(player, other, mine)
    lines(findOpt(other, "^ContextMenu_DBL_Feed").sub, "menu du dragon d'un autre")
    local sheet = DBL.Care.openSheet(player, mine.id)
    sheet:onFeed()
    lines(popupMenus[#popupMenus], "bouton de la fiche")
    sheet:close()
    player.inv.items = keep
end
-- messages forgés : la même viande (déjà mangée), une pomme, de la viande pourrie, une boîte, rien à manger
local function forgedFeed(it, key, id)
    run(2.6)                                        -- (au plus un repas toutes les 2,5 s)
    local h = #halos
    local hu = mine.hunger
    Server.handle("feed", player, { i = mine.id, it = id or (it and it:getID()) or 99999 })
    assert(mine.hunger == hu and hasHalo(h, key), "nourrir : message forgé accepté (" .. key .. ")")
end
forgedFeed(steak, "IGUI_DBL_NoSuchMeat")
forgedFeed(apple, "IGUI_DBL_NotMeat")
forgedFeed(rotten, "IGUI_DBL_MeatRotten")
forgedFeed(can, "IGUI_DBL_NotMeat")
forgedFeed(nil, "IGUI_DBL_NoSuchMeat")
-- un numéro à virgule : le jeu le tronquerait en celui d'une vraie viande ; le serveur le refuse
local s3 = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
forgedFeed(nil, "IGUI_DBL_NoSuchMeat", s3:getID() + 0.5)
assert(player.inv:contains(s3), "nourrir : numéro à virgule accepté (tronqué en celui d'une viande)")
player.inv:Remove(s3)
-- un poulet entier (−0,16) : le gain plein ; un objet au numéro négatif (le jeu en a) ; un lardon (−0,001) : presque rien
local chicken = player.inv:AddItem(newFood("Base.ChickenWhole", "Poultry", -1.6, { uid = -2147480000 }))
run(2.6)
b0, x0 = bond(), #xpCalls
Server.handle("feed", player, { i = mine.id, it = chicken:getID() })
local _, xpC = xpSince(x0, "addXp")
print(string.format("poulet entier : faim %.4f, lien +%.3f, XP %.2f (steak %.2f)", mine.hunger, bond() - b0, xpC or 0, xpN or 0))
assert(not player.inv:contains(chicken) and near(mine.hunger, 0.30, 0.003) and near(bond(), b0 + 3)
    and xpC > xpN * 2, "nourrir d'un poulet entier (numéro négatif) : faim -0,16, lien +3 (gain plein), XP pleine")
local bits = player.inv:AddItem(newFood("Base.BaconBits", "Bacon", -0.01))
local bits2 = {}
for k = 1, 5 do bits2[k] = player.inv:AddItem(newFood("Base.BaconBits", "Bacon", -0.01)) end
run(2.6)
b0 = bond()
Server.handle("feed", player, { i = mine.id, it = bits:getID() })
assert(not player.inv:contains(bits) and near(bond(), b0 + 0.03, 1e-6), "nourrir : un lardon au prorata (+0,03)")
-- 0.10.26 : en solo, le temps accéléré raccourcit l'action (0,6 s en x5) : toute la file de repas compte
local h2, left = #halos, 0
for k = 1, 5 do Server.handle("feed", player, { i = mine.id, it = bits2[k]:getID() }) end
for k = 1, 5 do if player.inv:contains(bits2[k]) then left = left + 1 end end
print(string.format("un lardon, puis cinq d'affilée : lien +%.3f, %d refusé(s)", bond() - b0, left))
assert(left == 0 and near(bond(), b0 + 0.18, 1e-6) and not hasHalo(h2, "IGUI_DBL_FeedTooSoon"),
    "nourrir en solo : repas d'une file refusés en temps accéléré")
mine.hunger = 0.5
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
assert(doActions() == 0 and player.inv:contains(steak2) and near(mine.hunger, 0.5, 0.003), "action Nourrir faite de trop loin")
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
do
local w = Care.openSheet(player, mine.id)
w:prerender(); w:render()
local seen = {}
for _, dd in ipairs(w.drawn) do seen[dd.t] = true end
-- fiche B (niveau 8) : barres avec le mot et le chiffre, souffle en cases, cavalier ; avatar = image de sa forme
assert(seen["IGUI_DBL_Bar_Bond"] and seen["IGUI_DBL_Bond_Familiar  35"] and seen["IGUI_DBL_Bar_Satiety"]
    and seen["IGUI_DBL_Bar_Health"] and seen["IGUI_DBL_Bar_Calm"] and seen["IGUI_DBL_Bar_Stamina"]
    and seen["IGUI_DBL_Bar_Breath"] and seen["IGUI_DBL_Bar_Rider"] and seen["IGUI_DBL_Bar_RiderLevel(8)"],
    "fiche B : barres du niveau 8 (mot et chiffre)")
local nBars = 0
for _, b in ipairs(w.pbars) do if b.w == Care.BAR_W then nBars = nBars + 1 end end
assert(nBars == 5 and #w.pbars == 5 + w.lastData.breath.max and w.lastData.breath.max >= 1, "fiche B : 5 barres et une case par souffle (" .. #w.pbars .. ")")
assert(math.abs(w.pbars[1].f - 0.35) < 1e-9 and w.pbars[1].fg == Care.TONES.warn, "fiche B : barre du lien à 35 (orangée)")
local avatarSeen = false
for _, t in ipairs(w.textures or {}) do if t.path == Care.avatarPath(mine) then avatarSeen = true end end
assert(avatarSeen, "fiche B : l'avatar est l'image du dragon à l'arrêt")
assert(w.renameBtn.enable and w.feedBtn.enable == false and w.feedBtn.tooltip == "IGUI_DBL_NotHungry",
    "fiche B : Renommer actif, Nourrir grisé (pas faim)")
local low = DBL.Dragon.sheetData(mine, 2)
local function barOf(data, key) for _, b in ipairs(data.bars) do if b.key == key then return b end end end
local function rowOf(data, key) for _, r in ipairs(data.rows) do if r.key == key then return r end end end
assert(barOf(low, "Bond").text == "IGUI_DBL_Bond_Familiar" and barOf(low, "Satiety").text == "IGUI_DBL_Hunger_Full"
    and barOf(low, "Bond").frac == 0.25 and #barOf(low, "Bond").ticks == 0 and not rowOf(low, "Temper"),
    "fiche au niveau 2 : des mots, des barres par quarts, pas le caractère")
SV.Robes = true
mine.robe = "N"
assert(rowOf(DBL.Dragon.sheetData(mine, 5), "Temper").value == "IGUI_DBL_Temper_moody" and not rowOf(DBL.Dragon.sheetData(mine, 4), "Temper"),
    "fiche : le caractère de la robe à partir du niveau 5")
assert(#barOf(DBL.Dragon.sheetData(mine, 5), "Bond").ticks == 4, "fiche : les crans des paliers à partir du niveau 5")
mine.robe = "R"
SV.Robes = false
-- 0.10.28 : une grande police (ou une langue aux mots longs) : tout reste dans la fiche, le mot d'une barre dans sa barre,
-- les boutons à droite des barres ; revenue à de petits mots, la barre ne rétrécit pas (les boutons ne bougent pas)
TEXT_PX = 14
function sheetFits(sheet, what)
    local right, top = 0, 0
    for _, dd in ipairs(sheet.drawn) do if dd.x then right = math.max(right, dd.x + #dd.t * TEXT_PX) end end
    for _, b in ipairs(sheet.pbars) do top = math.max(top, b.x + b.w) end
    assert(right <= sheet.width - 10 + 1e-6, what .. " : un texte sort de la fiche (" .. right .. " pour " .. sheet.width .. ")")
    assert(sheet.feedBtn.x >= top + 10 and sheet.renameBtn.x >= top + 10, what .. " : un bouton sur les barres")
    local inBars = 0
    for _, dd in ipairs(sheet.drawn) do
        if dd.x == sheet.pbars[1].x + 7 then
            inBars = inBars + 1
            assert(dd.x + #dd.t * TEXT_PX <= sheet.pbars[1].x + sheet.barW, what .. " : le mot « " .. dd.t .. " » dépasse sa barre")
        end
    end
    assert(inBars == 6, what .. " : " .. inBars .. " mots dans les barres")
end
w:render()
sheetFits(w, "grande police")
local wide = w.barW
assert(wide > Care.BAR_W, "grande police : barres de " .. wide .. " pixels")
mine.name = string.rep("N", 90)
w:render()
assert(w.renameBtn.x >= 25 + Care.AV_W + 30 + 90 * TEXT_PX, "un long nom passe sous le bouton Renommer")
mine.name = nil
-- pas encore de souffle : sa phrase est la plus longue des barres
w.barW = nil
function w:data()
    local data = DBL.Dragon.sheetData(mine, 2)
    data.breath = { on = false }
    return data, mine
end
local gt = getText
getText = function(k, ...) return k == "IGUI_DBL_Bar_NoBreathYet" and string.rep("n", 50) or gt(k, ...) end
w:render()
getText = gt
for _, dd in ipairs(w.drawn) do
    assert(dd.x ~= w.pbars[1].x + 7 or dd.x + #dd.t * TEXT_PX <= dd.x + w.barW - 14 + 1e-6, "« " .. dd.t .. " » dépasse sa barre")
end
w.barW, w.data = wide, nil
TEXT_PX = nil
w:render()
assert(w.barW == wide, "la barre rétrécit à chaque mot")
Sim.sendHome(mine)
w:prerender()
assert(w.closed, "fiche restée ouverte, le dragon parti au nid")
end
-- ---------------------------------------------------------------- paliers du lien
-- < 20 : il ne vient qu'une fois sur deux au sifflet
setBond(10)
local came, ignored = 0, 0
for _ = 1, 40 do                -- (40 tirages à pile ou face : hors de 8 à 32, une chance sur 24 000 ; 20 tirages
    Sim.sendHome(mine)          -- hors de 4 à 16 : une sur 400, vu le 2026-12-22)
    local h = #halos
    Server.handle("call", player, {})
    if hasHalo(h, "IGUI_DBL_CallIgnored") then ignored = ignored + 1 elseif hasHalo(h, "IGUI_DBL_Calling") then came = came + 1 end
    run(5.1)
end
print(string.format("lien 10 : %d venues, %d sifflets ignorés sur 40", came, ignored))
assert(came + ignored == 40 and ignored >= 8 and ignored <= 32, "lien < 20 : il vient une fois sur deux")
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
-- feux sous lui juste après son souffle (ses flammes) : -0,02 par seconde, lien -2 une fois par épisode
local sq = getCell():getGridSquare(mine.x, mine.y, 0)
sq:getProperties():set(IsoFlagType.burning)
mine.health, b0 = 1, bond()
run(2)
local bAfter = bond()
run(2)
sq:getProperties():unset(IsoFlagType.burning)
print(string.format("ses feux sous lui 4 s : santé %.3f, lien %.1f -> %.1f", mine.health, b0, bond()))
assert(near(mine.health, 0.92, 0.02) and near(bAfter, b0 - 2) and near(bond(), b0 - 2), "ses feux sous lui : santé -0,02/s, lien -2 une fois")
-- temps réel (relecture 0.5, point 6) : zombies collés au dragon posé, -1/600 de santé par seconde chacun
-- (5 zombies : santé 0 en 2 minutes réelles) ; chaque blessure fait monter l'humeur (0,05 de santé : +2)
mine.health, mine.stress = 1, 0
local zc5 = {}
for k = 1, 5 do zc5[k] = newZombie(mine.x + 0.7 * math.cos(k * 1.2566), mine.y + 0.7 * math.sin(k * 1.2566), 0) end
run(30)
for _, z in ipairs(zc5) do z.x = 300 end
print(string.format("cinq zombies collés 30 s : santé %.3f (0 en %.0f s réelles), humeur %.1f", mine.health,
    30 / math.max(1e-9, 1 - mine.health), mine.stress))
assert(near(mine.health, 0.75, 0.01) and mine.stress > 14.5 and mine.stress < 17.5,
    "5 zombies collés : santé -1/600 par seconde chacun (0 en 2 minutes réelles), humeur +16 en 30 s")
-- lien 80 : il griffe aussi un zombie collé à son propriétaire à pied, à moins de 2 cases de lui posé (point 8)
local bSave = bond()
setBond(80)
player.x, player.y = mine.x + 1.5, mine.y
local zo = newZombie(player.x + 0.6, player.y, 0)
run(3.3)
local clawNear = zo.dead
zo.x = 300
player.x = mine.x + 3
local zo2 = newZombie(player.x + 0.6, player.y, 0)
run(3.5)
assert(clawNear and not zo2.dead, "lien 80 : propriétaire à pied à 1,5 case pas défendu, ou à 3 cases défendu")
zo2.x, zo2.dead = 300, true
setBond(bSave)
player.x, player.y = mine.x + 2.5, mine.y
mine.stress = 0
-- repos : +0,1 par heure de jeu, × 1,5 repu
mine.health, mine.hunger = 0.5, 0
advance(1)
assert(near(mine.health, 0.65, 0.003), "repos : santé +0,15 en une heure (repu)")
mine.health, mine.hunger = 0.5, 0.3
advance(1)
assert(near(mine.health, 0.6, 0.003), "repos : santé +0,1 en une heure")
mine.hunger = 0
-- 0.10.26 : le dragonnier est mort, son nouveau personnage n'a pas le métier : aucun texte sur le dragon du mort
do
    local function told(rider, what)
        mine = mineD()
        mine.state, mine.fled, mine.tired, mine.stamina, mine.health, mine.hunger = "landed", nil, false, 1, 1, 0
        keepLanded(mine)
        player.rider = rider
        player.x, player.y = mine.x + 30, mine.y
        local h0 = #halos
        if what == "stamina" then
            mine.tired, mine.stamina = true, 0.28
            run(40)
            assert(not mine.tired, "endurance : pas reposé après 40 s")
        else
            mine.health = 0
            run(1.5)
            assert(mine.fled, "santé à 0 : pas enfui")
            advance(12.1); run(2)
            assert(not mine.fled, "pas revenu après 12 h")
        end
        return #halos - h0
    end
    for _, what in ipairs({ "stamina", "needs" }) do
        local yes, no = told(true, what), told(false, what)
        assert(yes >= 1, what .. " : rien dit au dragonnier")
        assert(no == 0, what .. " : " .. no .. " texte(s) sur le dragon du mort, lus par un personnage sans le métier")
    end
    player.rider = true
    mine = mineD()
    mine.state, mine.fled, mine.tired, mine.stamina, mine.health, mine.hunger, mine.stress = "landed", nil, false, 1, 1, 0, 0
    keepLanded(mine)
end
-- à 0 : il s'enfuit au nid (sans cavalier), ne vient plus pendant 12 heures, puis revient à 0,3
player.x, player.y = mine.x + 2, mine.y
press(Keyboard.KEY_LEFT)                            -- (posé à côté : on monte)
assert(DBL.Ride.isMounted(), "pas remonté sur son dragon")
mine.health = 0.001
local zf = newZombie(mine.x + 0.4, mine.y, 0)
h1 = #halos
run(1.5)
zf.x = 300
print(string.format("santé à 0 : état %s, enfui %s, monté %s", mine.state, tostring(mine.fled), tostring(DBL.Ride.isMounted())))
assert(mine.state == "away" and mine.fled and not DBL.Ride.isMounted() and hasHalo(h1, "IGUI_DBL_DragonFled"),
    "santé à 0 : il ne s'enfuit pas au nid (ou garde son cavalier)")
h1 = #halos
run(5.1)
Server.handle("call", player, {})
assert(mine.state == "away" and hasHalo(h1, "IGUI_DBL_FledAway"), "enfui : il vient au sifflet")
mine.stress, mine.seenAt = 88, worldHours           -- (0.10.26) au nid il se calme, sans guérir : −5 par heure
advance(6)
assert(mine.fled and mine.health < 0.01 and mine.stress > 50 and mine.stress < 64, "enfui : " .. mine.stress .. " de stress après 6 heures au nid, santé " .. mine.health)
advance(6.1)
assert(mine.stress < 35 and not mine.nervous, "revenu de sa fuite trop nerveux : " .. mine.stress)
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
mine.health = 0.001
local zd = newZombie(mine.x + 0.4, mine.y, 0)
h1 = #halos
run(1.5)
zd.x = 300
assert(mineD() == nil and hasHalo(h1, "IGUI_DBL_DragonDied"), "option « peut mourir » : il ne meurt pas")
SV.DragonCanDie = false
assert(DBL.store().lost and DBL.store().lost[DBL.account(player)] == true, "0.8 : la mort du dragon n'est pas notée (store.lost)")
run(5.1)
h1 = #halos
Server.handle("call", player, {})
mine = mineD()
assert(mine and Needs.bondOf(mine) == 30, "après sa mort, pas de nouveau dragon (lien 30) au prochain appel")
-- 0.8 (C8) : le premier appel après la mort le dit, une seule fois
assert(hasHalo(h1, "IGUI_DBL_NewDragon") and not hasHalo(h1, "IGUI_DBL_Calling"),
    "0.8 : après sa mort, le nouveau dragon ne dit pas « Un autre dragon du Creux a répondu à ton sifflet »")
assert(not mine.replaced and not DBL.store().lost[DBL.account(player)], "0.8 : la marque du dragon remplacé n'est pas effacée")
print("0.8 : après la mort de son dragon, « Un autre dragon du Creux a répondu à ton sifflet », une fois")
t = 0
while not DBL.Ride.nearestLanded(player, 6) and t < 45 do run(0.5); t = t + 0.5 end
keepLanded(mine)
-- ---------------------------------------------------------------- humeur
-- zombies autour de lui posé (< 6 cases) : temps réel (relecture 0.5, point 6), +0,04 par zombie par seconde
-- (10 zombies : nerveux, > 60, en 2 min 30 réelles) ; le temps rattrapé ne compte pas les zombies de maintenant
-- (point 11 : contexte neutre pour les heures rattrapées)
advance(1 / 60)                                     -- (mise à jour des besoins juste avant : needsAt = maintenant)
mine.stress, mine.health, mine.hunger = 0, 0.5, 0
local zs3 = { newZombie(mine.x + 4, mine.y, 0), newZombie(mine.x - 4, mine.y, 0), newZombie(mine.x, mine.y + 4, 0) }
advance(2)
print(string.format("trois zombies à 4 cases, 2 heures rattrapées : humeur %.2f, santé %.3f", mine.stress, mine.health))
assert(mine.stress < 0.5 and near(mine.health, 0.8, 0.005),
    "rattrapage : les zombies de maintenant comptés sur les heures rattrapées (pas de repos, ou humeur)")
mine.health = 1
for _, z in ipairs(zs3) do z.x = 300 end
local zs10 = {}
for k = 1, 10 do zs10[k] = newZombie(mine.x + 4 * math.cos(k * 0.6283), mine.y + 4 * math.sin(k * 0.6283), 0) end
mine.stress = 0
run(150)
for _, z in ipairs(zs10) do z.x = 300 end
print(string.format("dix zombies à 4 cases, 150 s réelles : humeur %.1f", mine.stress))
assert(near(mine.stress, 60, 1.5), "zombies autour de lui : humeur +0,04 par zombie par seconde réelle (10 : 60 en 150 s)")
-- un feu qui n'est pas le sien (pas de souffle de ce dragon dans la minute) : blessé, le lien ne baisse pas (point 10)
local sqF = getCell():getGridSquare(mine.x, mine.y, 0)
sqF:getProperties():set(IsoFlagType.burning)
mine.health, b0 = 1, bond()
run(2)
sqF:getProperties():unset(IsoFlagType.burning)
assert(mine.health < 0.985 and near(bond(), b0), "un feu qui n'est pas le sien : lien -2")
mine.health = 1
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
assert(Needs.bondOf(old) == 60 and old.hunger < 0.001 and old.health == 1 and old.stress == 0 and old.needsAt ~= nil,
    "partie 0.4 : lien 60 (dragon déjà connu, relecture 0.5 point 12), repu (pas de rattrapage du temps d'avant)")
DBL.removeDragon(old)
-- sauvages : pas de besoins
local wild = DBL.newDragon(true)
advance(1 / 60)
assert(wild.hunger == nil and wild.bond == nil, "un dragon sauvage a des besoins")
DBL.removeDragon(wild)
SV.HungerRate, SV.DragonDamage, SV.Mood = 0, 0, false
end)()

-- ------------------------------------------------------------------ scénario 12 : interface du dragon (0.5)
-- Fiche B (barres), moodles C (colonne d'icônes), ligne A (au-dessus du cavalier) : tout vient de Dragon.sheetData,
-- vérifié ici à chaque seuil ; puis les points de la relecture 0.5 qui ne sont pas déjà vus au scénario 11.
;(function()
print("== scénario 12 : interface du dragon (fiche B, moodles C, ligne A) et relecture 0.5")
local Needs, Care, Sim, Server, Dragon, Mo = DBL.Needs, DBL.Care, DBL.Sim, DBL.Server, DBL.Dragon, DBL.Moodles
local SV = SandboxVars.DragonBloodline
SV.Robes, SV.Progression, SV.WildDragons = false, true, 0
SV.HungerRate, SV.DragonDamage, SV.BondRate, SV.Mood, SV.DragonCanDie, SV.FeedOthers = 1.0, 1.0, 1.0, true, false, false
worldHours = 3000 + 12
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function tipOf(o) return o and o.notAvailable and o.toolTip and o.toolTip.description or nil end
local function advance(h) worldHours = worldHours + h; run(0.034) end
local function keepLanded(d) d.restUntil = worldHours + 1000; d.called = true end
-- seuils de la spécification (dragon_ui/INTEGRATION.md) = constantes du mod
assert(Needs.BOND_FICKLE == 20 and Needs.BOND_STAMINA == 40 and Needs.BOND_PASSENGER == 60 and Needs.BOND_DEFEND == 80
    and Needs.HUNGER_LOW == 0.5 and Needs.HUNGER_STARVING == 0.8 and Needs.HEALTH_LOW == 0.5 and Needs.STRESS_SLOW == 60
    and Needs.STRESS_NERVOUS == 80 and Dragon.LOW == 0.25 and Dragon.TAKEOFF_MIN == 0.30, "seuils de l'interface changés")
-- ---------------------------------------------------------------- fiche B : barres, à chaque seuil
local function fake(t)
    local d = { id = 99, owner = "sp", robe = "R", state = "landed", bond = { sp = 50 }, hunger = 0, health = 1, stress = 0,
                stamina = 1, charges = 3, chargesMax = 3 }
    for k, v in pairs(t or {}) do d[k] = v end
    return d
end
local function barOf(data, key) for _, b in ipairs(data.bars) do if b.key == key then return b end end end
local function toneOf(key, t, level) return barOf(Dragon.sheetData(fake(t), level or 8), key).tone end
local cases = {
    { "Bond", { bond = { sp = 19 } }, "bad" }, { "Bond", { bond = { sp = 20 } }, "warn" }, { "Bond", { bond = { sp = 39 } }, "warn" },
    { "Bond", { bond = { sp = 40 } }, "ok" }, { "Bond", { bond = { sp = 100 } }, "ok" },
    { "Satiety", { hunger = 0.5 }, "ok" }, { "Satiety", { hunger = 0.51 }, "warn" }, { "Satiety", { hunger = 0.8 }, "warn" },
    { "Satiety", { hunger = 0.81 }, "bad" },
    { "Health", { health = 0.5 }, "ok" }, { "Health", { health = 0.49 }, "warn" }, { "Health", { health = 0.2 }, "warn" },
    { "Health", { health = 0.19 }, "bad" },
    { "Calm", { stress = 60 }, "ok" }, { "Calm", { stress = 61 }, "warn" }, { "Calm", { stress = 80 }, "warn" },
    { "Calm", { stress = 81 }, "bad" }, { "Calm", { stress = 10, nervous = true }, "bad" },
    { "Stamina", { stamina = 0.5 }, "ok" }, { "Stamina", { stamina = 0.49 }, "warn" }, { "Stamina", { stamina = 0.26 }, "warn" },
    { "Stamina", { stamina = 0.25 }, "bad" }, { "Stamina", { stamina = 0.9, tired = true }, "bad" },
}
for _, c in ipairs(cases) do
    local got = toneOf(c[1], c[2])
    assert(got == c[3], string.format("fiche B : barre %s, couleur %s au lieu de %s", c[1], tostring(got), c[3]))
end
local d8 = Dragon.sheetData(fake({ bond = { sp = 35 }, hunger = 0.6, stamina = 0.6 }), 8)
local keys8 = {}
for _, b in ipairs(d8.bars) do table.insert(keys8, b.key) end
assert(table.concat(keys8, " ") == "Bond Satiety Health Calm Stamina", "fiche B : barres dans l'ordre (" .. table.concat(keys8, " ") .. ")")
assert(barOf(d8, "Bond").text == "IGUI_DBL_Bond_Familiar  35" and near(barOf(d8, "Bond").frac, 0.35)
    and barOf(d8, "Satiety").text == "IGUI_DBL_Hunger_Hungry  IGUI_DBL_SheetPercent(40)" and near(barOf(d8, "Satiety").frac, 0.4)
    and barOf(d8, "Stamina").text == "IGUI_DBL_Stamina_Winded  IGUI_DBL_SheetPercent(60)", "fiche B au niveau 8 : mot et chiffre")
assert(#barOf(d8, "Bond").ticks == 4 and #barOf(d8, "Stamina").ticks == 2 and near(barOf(d8, "Stamina").ticks[1], 0.25),
    "fiche B au niveau 5 et plus : crans des paliers")
local d2 = Dragon.sheetData(fake({ bond = { sp = 35 }, hunger = 0.6 }), 2)
assert(barOf(d2, "Bond").text == "IGUI_DBL_Bond_Familiar" and barOf(d2, "Bond").frac == 0.25 and #barOf(d2, "Bond").ticks == 0
    and barOf(d2, "Satiety").frac == 0.5, "fiche B sous le niveau 3 : un mot, une barre par quarts, pas de crans")
assert(barOf(Dragon.sheetData(fake({ bond = { sp = 35 } }), 3), "Bond").frac == 0.35, "fiche B au niveau 3 : la barre exacte")
assert(d2.breath.on and d2.breath.n == 3 and d2.breath.max == 3 and not d2.breath.blocked
    and not Dragon.sheetData(fake(), 1).breath.on, "fiche B : souffle en cases à partir du niveau 2")
assert(Dragon.sheetData(fake({ hunger = 0.9 }), 8).breath.blocked, "fiche B : affamé, les cases du souffle pas grisées")
SV.Mood = false
assert(barOf(Dragon.sheetData(fake(), 8), "Calm") == nil, "option Humeur décochée : barre Calme montrée")
SV.Mood = true
-- ---------------------------------------------------------------- moodles C : ordre fixe, seulement ce qui pose problème
local function ids(t, level)
    local out = {}
    for _, m in ipairs(Dragon.sheetData(fake(t), level or 8).moodles) do table.insert(out, m.id .. ":" .. m.tone) end
    return table.concat(out, " ")
end
local mcases = {
    { {}, "head:neutral" },
    { { stamina = 0.6 }, "head:neutral stamina:bad1" }, { { stamina = 0.4 }, "head:neutral stamina:bad2" },
    { { stamina = 0.25 }, "head:neutral stamina:bad3" }, { { tired = true }, "head:neutral stamina:bad3" },
    { { hunger = 0.6 }, "head:neutral hunger:bad2" }, { { hunger = 0.9 }, "head:neutral hunger:bad4" },
    { { health = 0.4, stress = 70 }, "head:neutral hurt:bad2 nervous:bad1" },
    { { health = 0.2, stress = 85 }, "head:neutral hurt:bad3 nervous:bad2" },
    { { health = 0.05 }, "head:neutral hurt:bad4" }, { { nervous = true, stress = 85 }, "head:neutral too_nervous:bad3" },
    { { bond = { sp = 19 } }, "head:neutral bond:bad1" }, { { bond = { sp = 60 } }, "head:neutral bond:good" },
    { { bond = { sp = 85 } }, "head:neutral bond:good" },
    { { stamina = 0.4, hunger = 0.6, health = 0.4, stress = 70, bond = { sp = 85 } },
        "head:neutral stamina:bad2 hunger:bad2 hurt:bad2 nervous:bad1 bond:good" },
    { { fled = true, fledUntil = worldHours + 4.5, hunger = 0.9, health = 0 }, "head:neutral fled:bad4" },
}
for _, c in ipairs(mcases) do
    local got = ids(c[1])
    assert(got == c[2], "moodles : « " .. got .. " » au lieu de « " .. c[2] .. " »")
end
local fledM = Dragon.sheetData(fake({ fled = true, fledUntil = worldHours + 4.5 }), 8).moodles[2]
assert(fledM.tip == "IGUI_DBL_Moodle_Fled" and fledM.args[1] == "5", "moodle « enfui » : heures restantes (" .. tostring(fledM.args[1]) .. ")")
local head = Dragon.sheetData(fake({ charges = 1 }), 8).moodles[1]
assert(head.tip == "IGUI_DBL_Moodle_Head" and head.args[1] == "1" and head.args[2] == "3", "moodle tête : charges du souffle")
SV.Mood = false
assert(ids({ stress = 90, nervous = true }) == "head:neutral", "option Humeur décochée : moodle de nervosité montré")
SV.Mood = true
assert(Dragon.sheetData(fake({ bond = { sp = 50 }, health = 0.95 }), 8).moodles[2] == nil
    and Dragon.sheetData(fake({ health = 0.9 }), 8).label[1] ~= nil, "moodles : un petit bobo (santé 0,9) montré")
-- ---------------------------------------------------------------- moodles C : logique de l'élément
assert(Mo.moodleSize(1) == 32 and Mo.moodleSize(2) == 48 and Mo.moodleSize(6) == 128 and Mo.moodleSize(7, 19) == 48
    and Mo.moodleSize(7, 30) == 80, "moodles : taille selon l'option du jeu")
assert(Mo.texDir(32) == 32 and Mo.texDir(80) == 96 and Mo.texDir(200) == 128, "moodles : dossier d'icônes selon la taille")
local nIcons = 0
for _, dir in ipairs(Mo.DIRS) do
    for _, layer in ipairs({ "Fond", "Cadre" }) do
        local w, h = pngSize(ROOT .. "/../" .. Mo.layerPath(dir, layer):sub(7))
        assert(w == dir and h == dir, "icône " .. Mo.layerPath(dir, layer) .. " absente ou pas en " .. dir .. " px")
        nIcons = nIcons + 1
    end
    for id in pairs(Mo.TEX) do
        local robes = (id == "head") and { "R", "N", "G", "P" } or { "R" }
        for _, r in ipairs(robes) do
            local p = Mo.texPath(dir, id, r)
            local w, h = pngSize(ROOT .. "/../" .. p:sub(7))
            assert(w == dir and h == dir, "icône " .. p .. " absente ou pas en " .. dir .. " px")
            nIcons = nIcons + 1
        end
    end
end
assert(nIcons == 5 * 13, "icônes des moodles : " .. nIcons .. " au lieu de 65")
local dMild = Dragon.sheetData(fake({ hunger = 0.6, stamina = 0.6 }), 8)
local dBad = Dragon.sheetData(fake({ hunger = 0.9 }), 8)
local dFled = Dragon.sheetData(fake({ fled = true }), 8)
assert(Mo.visible(dMild, true, false) == dMild.moodles and Mo.visible(dMild, false, false) == nil
    and Mo.visible(dBad, false, false) == dBad.moodles and Mo.visible(dFled, false, false) == dFled.moodles
    and Mo.visible(dBad, true, true) == nil and Mo.visible(Dragon.sheetData({ robe = "R" }, 8), true, false) == nil,
    "moodles : visibles en selle, à pied seulement si grave ou enfui, jamais pour un passager ni le dragon d'un autre")
local st = {}
local function track(t, ms) local n = Mo.track(st, Dragon.sheetData(fake(t), 8).moodles, ms); return table.concat(n, " ") end
assert(track({ hunger = 0.6 }, 1000) == "hunger" and track({ hunger = 0.6 }, 1100) == "" and track({ hunger = 0.9 }, 1200) == "hunger"
    and track({ hunger = 0.6 }, 1300) == "" and track({}, 1400) == "" and st.prev.hunger == nil and track({ hunger = 0.6 }, 1500) == "hunger",
    "moodles : un moodle qui apparaît ou empire (et lui seul) tremble et montre sa bulle")
assert(st.fx.hunger.shakeUntil == 1500 + Mo.SHAKE_MS and st.fx.hunger.bubbleUntil == 1500 + Mo.BUBBLE_MS, "moodles : durées des effets")
local title, lines = Mo.splitTip("Affamé / Il ne souffle plus et ne décolle plus. Donne-lui de la viande.")
local longest = 0
for _, l in ipairs(lines) do longest = math.max(longest, #l) end
assert(title == "Affamé" and #lines >= 2 and longest <= Mo.TIP_CHARS + 2 and table.concat(lines, " ") == "Il ne souffle plus et ne décolle plus. Donne-lui de la viande.",
    "moodles : bulle (titre et lignes de 28 caractères)")
-- ---------------------------------------------------------------- l'élément en jeu : colonne dessinée, ligne A
freshRider(60.5, 140.5, 8)
mine = mineD()
local e = Mo.elements[0]
assert(e and e.shown and e.javaObject.consume == false, "moodles : élément pas créé à OnCreatePlayer (ou il prend les clics)")
-- (0.10.19 : la fiche est gardée 250 ms ; ici, une image dessinée avec une fiche neuve)
local function frame() e.cache = nil; e.frame = { tex = {}, rects = {}, texts = {} }; e:draw(); return e.frame end
local function texOf(fr, part) for _, t in ipairs(fr.tex) do if t.path:find(part, 1, true) then return t end end end
moodleSizeOpt = 2                                  -- option du jeu : moodles de 48 px
-- le cadre de l'élément ne couvre que la colonne (en 0.5.0 il couvrait l'écran et prenait les clics gauches du monde)
local function smallBox(what)
    assert(e.width <= 48 + Mo.PAD_LEFT + Mo.PAD_RIGHT and e.height <= 8 * 54 + 40 and e.x > 1000,
        string.format("moodles : le cadre de l'élément couvre %dx%d en %d,%d (%s) : il prendrait les clics du monde",
            e.width, e.height, e.x, e.y, what))
end
local fr = frame()
assert(#fr.tex == 0, "moodles : colonne montrée, dragon au nid et sans problème")
assert(e.x < 0 and e.y < 0 and e.width <= 1 and e.height <= 1,
    string.format("moodles : colonne cachée, mais l'élément reste sur l'écran (%dx%d en %d,%d) : il prendrait les clics", e.width, e.height, e.x, e.y))
callMount()
keepLanded(mine)
mine.hunger, mine.health = 0.9, 1
local labels0 = #labels
fr = frame()
local hungerTex = texOf(fr, "/48/DBL_Moodle_faim.png")
local fonds = {}
for _, t in ipairs(fr.tex) do if t.path:find("DBL_MoodleFond", 1, true) then table.insert(fonds, t) end end
assert(hungerTex and texOf(fr, "/48/DBL_Moodle_tete_R.png") and #fonds == 2 and hungerTex.w == 48 and hungerTex.x == 1860 - 12 - 48,
    "moodles : en selle, tête et faim (48 px, à gauche de la colonne du cavalier)")
smallBox("en selle, tête et faim")
-- 0.10.32 : couleurs « bon » et « mauvais » des options du jeu (daltoniens) : aux couleurs d'origine, nos teintes ; sinon les leurs
do
    badColor, goodColor = { 1, 0.5, 0 }, { 0, 0.4, 1 }
    local fondsC = {}
    for _, t in ipairs(frame().tex) do if t.path:find("DBL_MoodleFond", 1, true) then table.insert(fondsC, t) end end
    assert(near(fondsC[2].r, 1) and near(fondsC[2].g, 0.5) and near(fondsC[2].b, 0), "moodles : affamé (4 sur 4) pas à la couleur « mauvais »")
    local n, b1, good = Mo.TONES.neutral, Mo.tone("bad1"), Mo.tone("good")
    assert(near(b1[1], n[1] + (1 - n[1]) / 4) and near(good[3], n[3] + (1 - n[3]) / 2) and Mo.tone("neutral") == n,
        "moodles : degrés vers la couleur choisie")
    assert(Mo.chosen("bad")[2] == 0.5 and Mo.chosen("good")[3] == 1, "couleurs choisies")
    badColor, goodColor = nil, nil
    assert(Mo.chosen("bad") == nil and Mo.tone("bad4") == Mo.TONES.bad4 and Mo.tone("good") == Mo.TONES.good, "couleurs d'origine : nos teintes")
    -- interface masquée (touche du jeu, menu pause) : la ligne du cavalier aussi ; revenue avec elle
    local hadUI, cache = ISUIHandler, DBL.Ride.labelCache
    labelLine = nil; ISUIHandler = { visibleUI = { "ISEquippedItem" } }; DBL.Ride.drawLabel()
    assert(labelLine == nil, "ligne du cavalier dessinée, interface masquée")
    ISUIHandler = { visibleUI = {} }; DBL.Ride.drawLabel()
    assert(labelLine and #labelLine > 0, "ligne du cavalier absente, interface visible")
    labelLine = nil; ISUIHandler, DBL.Ride.labelCache = hadUI, cache
end
-- 0.10.19 : le cadre s'arrête au bord de la colonne des moodles du cavalier (1860 ici) : il en couvrait 32 px
assert(e.x + e.width <= 1860, string.format("moodles : le cadre couvre la colonne du cavalier (%d à %d)", e.x, e.x + e.width))
-- 0.10.19 : la fiche du dragon (Dragon.sheetData) refaite au plus toutes les 250 ms, pas à chaque image
do
    local realSheet, nSheet = Dragon.sheetData, 0
    Dragon.sheetData = function(...) nSheet = nSheet + 1; return realSheet(...) end
    e.cache = nil
    for _ = 1, 5 do e.frame = { tex = {}, rects = {}, texts = {} }; e:draw() end
    local n5 = nSheet
    run(1.0)                                          -- une seconde de vol : la colonne et le texte du cavalier (ligne A)
    Dragon.sheetData = realSheet
    assert(n5 == 1 and nSheet - n5 >= 4 and nSheet - n5 <= 10, string.format(
        "moodles : fiche refaite %d fois en 5 images, %d fois en une seconde (colonne et ligne A : 4 à 10)", n5, nSheet - n5))
end
local bad4 = Mo.TONES.bad4
assert(near(fonds[2].r, bad4[1]) and near(fonds[2].g, bad4[2]) and near(fonds[1].r, Mo.HEAD.R[1]),
    "moodles : fond teinté (rouge foncé pour affamé, couleur de la robe pour la tête)")
local bubbleSeen = false
for _, t in ipairs(fr.texts) do if t == "IGUI_DBL_Moodle_Hunger_2" then bubbleSeen = true end end
assert(bubbleSeen, "moodles : pas de bulle quand un moodle apparaît")
local nameSeen = false
for k = labels0 + 1, #labels do if labels[k] == Dragon.displayName(mine) then nameSeen = true end end
assert(nameSeen or Dragon.displayName(mine) == nil, "moodles : nom du dragon au-dessus de la colonne")
-- ligne A : morceaux en rouge orangé pour ce qui est grave (endurance basse, pas de feu, affamé)
mine.stamina = 0.18
run(0.3)                                              -- (0.10.19 : le texte est refait toutes les 250 ms)
local alerts, plain = {}, {}
for _, pc in ipairs(labelPieces) do
    local k = pc.text:match("^[%w_]+")                -- (les séparateurs « - » n'ont pas de clé)
    if k and pc.alert then alerts[k] = true elseif k then plain[k] = true end
end
assert(alerts.IGUI_DBL_LabelStamina and alerts.IGUI_DBL_LabelNoFire and alerts.IGUI_DBL_LabelStarving and not plain.IGUI_DBL_LabelCharges,
    "ligne A : endurance, pas de feu, affamé en rouge orangé")
mine.stamina, mine.hunger = 1, 0.6
run(0.3)
alerts, plain = {}, {}
for _, pc in ipairs(labelPieces) do
    local k = pc.text:match("^[%w_]+")                -- (les séparateurs « - » n'ont pas de clé)
    if k and pc.alert then alerts[k] = true elseif k then plain[k] = true end
end
assert(plain.IGUI_DBL_LabelHungry and plain.IGUI_DBL_LabelCharges and plain.IGUI_DBL_LabelStamina and not alerts.IGUI_DBL_LabelHungry
    and not alerts.IGUI_DBL_LabelStamina, "ligne A : faim simple et endurance pleine en couleur parchemin")
mine.hunger = 0
landDismount()
keepLanded(mine)
-- à pied : la colonne seulement quand c'est grave
mine.hunger = 0.6
fr = frame()
assert(#fr.tex == 0, "moodles : à pied, colonne montrée pour une faim simple")
mine.health = 0.05
fr = frame()
assert(texOf(fr, "DBL_Moodle_blesse.png"), "moodles : à pied, colonne cachée alors qu'il est très blessé")
mine.health, mine.hunger = 1, 0
moodleSizeOpt = nil
-- ---------------------------------------------------------------- remonter pendant une marche automatique (0.5.2)
-- Test en jeu de la 0.5.1 : descendu puis remonté une seconde plus tard, le cavalier se relevait sans fin et
-- « marchait » sur le dragon. Le jeu le fait marcher tout seul (chemin en cours, isMoving vrai) : il doit être assis.
do
    player.path, player.moving = {}, true
    local stood0 = player.stoodUp or 0
    press(Keyboard.KEY_LEFT)
    assert(DBL.Ride.isMounted(), "remonter pendant une marche : pas monté")
    run(3)
    assert(player.sit and not player.moving and player.path == nil and player.autoWalk == false, string.format(
        "remonter pendant une marche : cavalier pas assis (assis %s, moving %s, chemin %s)",
        tostring(player.sit), tostring(player.moving), tostring(player.path ~= nil)))
    assert((player.stoodUp or 0) - stood0 <= 1, "remonter pendant une marche : le cavalier se relève sans fin ("
        .. ((player.stoodUp or 0) - stood0) .. " fois)")
    landDismount()
    keepLanded(mine)
end
print("   remonter pendant une marche automatique : chemin annulé, isMoving remis à faux, cavalier assis")
-- ---------------------------------------------------------------- zombie collé au cavalier posé (0.5.3)
-- Test en jeu de la 0.5.2 : un zombie arrivé exactement sur la position du cavalier (no-clip) faisait lever une
-- erreur au jeu à chaque image (LungeState, vecteur nul). Il doit être décalé sur le côté.
do
    -- 0.6 : OnZombieUpdate (un appel Lua par zombie et par image) écouté seulement en selle
    run(0.1)
    assert(#(handlers.OnZombieUpdate or {}) == 0, "à pied : OnZombieUpdate écouté (un appel Lua par zombie et par image)")
    press(Keyboard.KEY_LEFT)
    assert(DBL.Ride.isMounted(), "zombie collé : pas monté")
    run(1)
    assert(#(handlers.OnZombieUpdate or {}) == 1, "en selle : OnZombieUpdate pas écouté (zombie collé jamais décalé)")
    local zc = zombies[1]
    zc.x, zc.y, zc.z, zc.remote = player.x, player.y, 0, false
    assert(zc:isRemoteZombie(), "simulation : en solo, isRemoteZombie() vaut true pour tous les zombies")
    fire("OnZombieUpdate", zc)
    local dd = math.sqrt((zc.x - player.x) ^ 2 + (zc.y - player.y) ^ 2)
    assert(dd >= 0.1, string.format("solo : zombie collé au cavalier pas décalé (%.3f case ; 0.10.3)", dd))
    -- multijoueur (le jeu d'un joueur) : seulement les zombies que ce jeu simule
    local realIsClient = isClient
    isClient = function() return true end
    zc.x, zc.y, zc.remote = player.x, player.y, true
    fire("OnZombieUpdate", zc)
    assert(zc.x == player.x and zc.y == player.y, "zombie collé : une copie distante ne doit pas être déplacée par ce jeu")
    zc.remote = false
    fire("OnZombieUpdate", zc)
    dd = math.sqrt((zc.x - player.x) ^ 2 + (zc.y - player.y) ^ 2)
    assert(dd >= 0.1, string.format("multijoueur : zombie collé (à ce jeu) pas décalé (%.3f case)", dd))
    isClient = realIsClient
    landDismount()
    keepLanded(mine)
    zc.x, zc.y = player.x, player.y
    fire("OnZombieUpdate", zc)
    assert(zc.x == player.x and zc.y == player.y, "zombie collé : déplacé alors que le joueur est à pied")
    run(0.1)
    assert(#(handlers.OnZombieUpdate or {}) == 0, "descendu : OnZombieUpdate toujours écouté")
    zc.x, zc.y, zc.z = 101, 90, 0
end
print("   zombie collé au cavalier posé : décalé sur le côté (seulement les siens, seulement monté)")
-- ---------------------------------------------------------------- Renommer : grisé au-delà de ce que le serveur accepte
player.x, player.y = mine.x + Dragon.RENAME_DIST + 1.5, mine.y
local menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
local ren = findOpt(menu, "^ContextMenu_DBL_RenameRobe")
assert(tipOf(ren) == "IGUI_DBL_TooFar", "Renommer pas grisé à " .. (Dragon.RENAME_DIST + 1.5) .. " cases (" .. tostring(tipOf(ren)) .. ")")
local name0 = mine.name
Server.handle("name", player, { i = mine.id, n = "Loin" })
assert(mine.name == name0, "Renommer accepté par le serveur au-delà de Dragon.RENAME_DIST")
player.x = mine.x + Dragon.RENAME_DIST - 1
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
ren = findOpt(menu, "^ContextMenu_DBL_RenameRobe")
assert(ren and not ren.notAvailable, "Renommer grisé à " .. (Dragon.RENAME_DIST - 1) .. " cases")
-- ---------------------------------------------------------------- au nid : il chasse un peu seul (relecture 0.5, point 5)
Sim.sendHome(mine)
advance(1 / 60)
mine.hunger, mine.health = 0.3, 1
advance(24)
assert(mine.state == "away" and mine.hunger == Needs.HUNGER_NEST and mine.health == 1, "au nid : faim pas plafonnée à 0,5 ("
    .. mine.hunger .. ")")
mine.hunger = 0.95
local b0 = Needs.bondOf(mine)
advance(2)
print(string.format("au nid, affamé (0,95) 2 h : faim %.3f, santé %.2f, lien %.1f -> %.1f", mine.hunger, mine.health, b0, Needs.bondOf(mine)))
assert(mine.hunger < 0.95 and mine.health == 1 and near(Needs.bondOf(mine), b0, 0.01), "au nid : affamé, il perd santé ou lien")
mine.hunger = 0
-- (0.10.27) au nid, l'endurance n'est comptée que deux fois par seconde : elle doit revenir aussi vite qu'avant
mine.stamina, b0 = 0.1, 0.1 + 60 / Dragon.REST_S
run(60)
assert(near(mine.stamina, b0, 1.5 / Dragon.REST_S), string.format("au nid : endurance %.3f après 60 s, attendu %.3f", mine.stamina, b0))
mine.stamina = 1
-- ---------------------------------------------------------------- états du serveur (relecture 0.5, point 7)
-- chez le joueur en multijoueur, la description reçue porte les états calculés par le serveur : ils l'emportent
local sv = fake({ hunger = 0, health = 1, stamina = 1, srv = { hungry = true, starving = true, hurt = false, restless = false,
                                                              canFly = false, canBreathe = false } })
local dsv = Dragon.sheetData(sv, 8)
assert(Needs.isStarving(sv) and dsv.flags.starving and barOf(dsv, "Satiety").tone == "bad" and dsv.breath.blocked
    and Dragon.takeOffBlock(sv) == "IGUI_DBL_TooHungryFly" and not (Needs.canBreathe(sv)), "états du serveur ignorés")
local sv2 = fake({ hunger = 0.9, srv = { hungry = false, starving = false, hurt = false, restless = false, canFly = true, canBreathe = true } })
assert(not Needs.isStarving(sv2) and Dragon.takeOffBlock(sv2) == nil and (Needs.canBreathe(sv2)), "états du serveur : recalculés chez le joueur")
-- le serveur le dit trop fatigué pour décoller (son endurance à lui), la copie du joueur est pleine : il ne décolle pas
local sv3 = fake({ stamina = 1, srv = { hungry = false, starving = false, hurt = false, restless = false, canFly = false, canBreathe = true } })
assert(Dragon.takeOffBlock(sv3) == "IGUI_DBL_TooTired", "états du serveur : décollage décidé chez le joueur")
-- ---------------------------------------------------------------- le dragon d'un autre (option, relecture 0.5, point 4)
local d2 = DBL.newDragon(false)
d2.owner, d2.state, d2.x, d2.y, d2.z, d2.ground = "autre", "landed", player.x + 1, player.y, 0, 0
d2.robe = "R"
Needs.ensure(d2)
d2.hunger = 0.5
keepLanded(d2)
player.x = d2.x + 1.5
local bOther = Needs.bondOf(d2, "autre")
local steak = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
assert(findOpt(menu, "^IGUI_DBL_OtherDragon") == nil, "option décochée : menu du dragon d'un autre")
SV.FeedOthers = true
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
local other = findOpt(menu, "^IGUI_DBL_OtherDragon")
-- (0.9.0 : « Soigner » aussi, grisé sans onguent)
assert(other and other.sub and #other.sub.opts == 3 and other.sub.opts[1].text == "ContextMenu_DBL_Info"
    and other.sub.opts[2].text == "ContextMenu_DBL_Feed" and other.sub.opts[2].sub
    and other.sub.opts[3].text == "ContextMenu_DBL_Heal" and tipOf(other.sub.opts[3]) == "IGUI_DBL_NoSalve"
    and findOpt(menu, "^ContextMenu_DBL_Pet") == nil,
    "option cochée : sous-menu du dragon d'un autre (Info, Nourrir, Soigner), sans Caresser ni Renommer")
local meatOpt = other.sub.opts[2].sub.opts[1]
local xpFeed0 = #xpCalls
meatOpt.f(meatOpt.a, meatOpt.b, meatOpt.c)
assert(doActions() == 1, "nourrir le dragon d'un autre : pas d'action")
assert(#xpCalls == xpFeed0, "nourrir le dragon d'un autre : XP de Dressage donnée (l'option dit « sans XP »)")
print(string.format("dragon d'un autre nourri : faim %.2f, lien du joueur %.1f", d2.hunger, Needs.bondOf(d2, "sp")))
-- (un steak : -0,4 de faim pour un humain, -0,04 pour le dragon : 0,4 du gain plein, lien +1,2)
assert(not player.inv:contains(steak) and near(d2.hunger, 0.46, 0.003) and near(Needs.bondOf(d2, "sp"), 1.2, 0.01)
    and near(Needs.bondOf(d2, "autre"), bOther, 0.01), "nourrir le dragon d'un autre : faim, lien du joueur (de 0 à 1,2)")
-- sa fiche : seulement la robe et la forme
local ws = Care.openSheet(player, d2.id)
ws:prerender(); ws:render()
local seen = {}
for _, dd in ipairs(ws.drawn) do seen[dd.t] = true end
assert(seen["IGUI_DBL_OtherDragon(" .. ws.lastData.robe .. ")"] and not seen["IGUI_DBL_YourDragon"],
    "fiche du dragon d'un autre : elle s'appelle « Ton dragon »")
assert(ws.lastData.foreign and seen["IGUI_DBL_SheetForeign"] and #ws.pbars == 0 and not ws.renameBtn.visible,
    "fiche du dragon d'un autre : ses besoins montrés (ou Renommer)")
TEXT_PX = 14                                                     -- 0.10.28 : sa phrase entière dans le cadre
gt = getText                                                     -- (longue comme la vraie, en français)
getText = function(k, ...) return k == "IGUI_DBL_SheetForeign" and string.rep("n", 70) or gt(k, ...) end
ws:render()
getText = gt
for _, dd in ipairs(ws.drawn) do
    assert(not dd.x or dd.x + #dd.t * TEXT_PX <= ws.width - 10, "fiche du dragon d'un autre : « " .. dd.t .. " » sort du cadre")
end
TEXT_PX = nil
ws:close()
SV.FeedOthers = false
DBL.removeDragon(d2)
-- ---------------------------------------------------------------- fuite pendant un atterrissage avec passager (point 9)
-- santé à 0 pendant qu'il se pose doucement avec le passager (cavalier parti) : il se pose d'abord, puis s'enfuit
local d3 = DBL.newDragon(false)
d3.owner, d3.state, d3.x, d3.y, d3.z, d3.ground, d3.p = "sp3", "landing", 300.5, 300.5, 4, 0, 77
Needs.ensure(d3)
d3.health = 0
Server.needsTick(d3, 0.5, getTimestampMs())
Server.needsMinute(d3, DBL.hours())
assert(not d3.fled and d3.p == 77 and d3.state == "landing", "santé à 0 en l'air avec un passager : il le lâche en l'air")
d3.state, d3.z = "landed", 0
Server.needsTick(d3, 0.5, getTimestampMs())
assert(d3.fled and d3.p == nil and d3.state == "away", "santé à 0, posé avec le passager : pas de fuite (ou passager gardé)")
DBL.removeDragon(d3)
SV.HungerRate, SV.DragonDamage, SV.Mood = 0, 0, false
end)()

-- ------------------------------------------------------------------ scénario 13 : solo sans mode debug (0.6)
-- Tous les essais en jeu jusqu'à la 0.5.3 ont été faits avec -debug. Sans debug, en solo, le jeu ignore le no-clip
-- forcé (PlayerCheats.isCheatAllowed) : le cavalier doit quand même voler sans que les collisions du jeu tournent sur
-- lui (setCollidable(false), DBL_Ride.lua : gameCollisions), et les retrouver une fois descendu. Et le journal du mod
-- s'écrit si le joueur a coché l'option « Journal de test (console.txt) ».
print("== scénario 13 : solo sans mode debug — no-clip forcé sans effet, collisions du jeu coupées en selle, journal")
;(function()
local realDebug = getDebug
getDebug = function() return false end
-- journal : option décochée → rien ; cochée → les lignes (DBL.log et DBL.logEvery) ; les erreurs, toujours
local lines, realP = {}, print
print = function(x) table.insert(lines, tostring(x)) end
testLogTick = false
DBL.log("sans debug, option decochee"); DBL.logEvery("t13a", 1000, "sans debug, option decochee (logEvery)")
local off = #lines
testLogTick = true
DBL.log("sans debug, option cochee"); DBL.logEvery("t13b", 1000, "sans debug, option cochee (logEvery)")
local on = #lines - off
testLogTick = false
DBL.logError("t13c", "erreur visible sans debug")
print = realP
assert(off == 0, "journal écrit sans debug ni l'option (" .. off .. " ligne(s))")
assert(on == 2 and lines[1]:find("[DragonBloodline] sans debug, option cochee", 1, true),
    "option « Journal de test » cochée sans debug : lignes pas écrites (" .. on .. ")")
assert(#lines == 3 and lines[3]:find("ERROR", 1, true), "erreur rattrapée pas écrite sans debug")
-- vol : du sol, au-dessus du bâtiment (toit à l'étage 2), puis descente près de l'arbre (130,102)
freshRider(104.5, 102.5, 10)
local d = callMount()
assert(not player:isNoClip(), "solo sans debug : le no-clip forcé ne doit pas agir")
assert(player.collidable == false, "en selle : collisions du jeu pas coupées (setCollidable(false))")
stats.gameCollide = 0
local frames0 = stats.mountedFrames
d.hx, d.hy = 1, 0
keys[32] = true; keys[31] = true                    -- vers l'est (droite + arrière)
for _ = 1, 400 do
    if player.x > 129 then break end
    run(0.033)
end
keys[32], keys[31] = nil, nil
assert(player.x > 128, string.format("solo sans debug : le dragon n'a pas passé le bâtiment (x=%.1f)", player.x))
landDismount()
print(string.format("solo sans debug : %d images en selle, collisions du jeu sur le cavalier %d fois ; descendu à %.1f,%.1f",
    stats.mountedFrames - frames0, stats.gameCollide, player.x, player.y))
assert(stats.gameCollide == 0, "solo sans debug : les collisions du jeu ont tourné " .. stats.gameCollide ..
    " fois sur le cavalier en selle")
assert(player.collidable == true and not player.ign and not player.noclip, "après la descente : collisions du jeu pas rendues")
getDebug = realDebug
end)()

-- ------------------------------------------------------------------ relecture de stabilisation (0.6)
print("== relecture 0.6 : nom forgé, zombies enflammés oubliés, dragon disparu en vol, cases en l'air, fiche, manette, moodles")
;(function()
local Dragon, Care, Mo = DBL.Dragon, DBL.Care, DBL.Moodles
-- nom : dans le jeu, string.byte rend le caractère UTF-16 : un « · » n'y est pas compté par utf8Len. Ici, des octets
-- 183 seuls (non comptés non plus) imitent ce cas : un nom de 106 unités, compté 6, doit être refusé.
assert(Dragon.cleanName("Braise" .. string.rep("\183", 100)) == nil, "nom forgé de 106 unités accepté (compté 6 caractères)")
assert(Dragon.cleanName("Braise") == "Braise", "nom ordinaire refusé")
-- zombies enflammés : les notes de plus de 30 s sont oubliées à chaque souffle (pas seulement par les petites flammes)
for z in pairs(Dragon.ignited) do Dragon.ignited[z] = nil end
Dragon.ignite(zombies[1]); Dragon.ignite(zombies[2])
clockMs = clockMs + Dragon.IGNITED_MS + 1000
Dragon.ignite(zombies[3])
local nIgn = 0
for _ in pairs(Dragon.ignited) do nIgn = nIgn + 1 end
for _, z in ipairs(zombies) do z.fire = false end
assert(nIgn == 1, "zombies enflammés : " .. nIgn .. " note(s) gardée(s) (vieilles notes jamais oubliées)")
-- dragon disparu en plein vol : le cavalier est posé au sol, pas laissé tomber
freshRider(70.5, 70.5, 10)
local d = callMount()
climb(2)
assert(player.z > 2, "dragon disparu : pas monté en l'air")
-- cases en l'air : une vitesse verticale d'une image (sol qui monte d'un coup) ne doit pas créer de cases très haut
local realGetCell, topZ = getCell, -1
getCell = function()
    local c = realGetCell()
    local make = c.createNewGridSquare
    c.createNewGridSquare = function(self, x, y, z, r) topZ = math.max(topZ, math.floor(z)); return make(self, x, y, z, r) end
    return c
end
DBL.Ride.vz = 60
DBL.Ride.keepVisible(player)
getCell = realGetCell
assert(topZ <= math.floor(player.z) + 2, string.format("cases en l'air créées à l'étage %d (cavalier à z %.2f)", topZ, player.z))
DBL.removeDragon(d)
step(0.033)
assert(not DBL.Ride.isMounted() and player.z == 0 and player.collidable == true,
    string.format("dragon disparu en vol : cavalier pas posé au sol (z %.2f)", player.z))
-- fiche : « Info » grisée au-delà de la distance où la fiche se ferme ; manette rendue à la fermeture
freshRider(70.5, 70.5, 10)
press(Keyboard.KEY_LEFT)
local t = 0
while not DBL.Ride.nearestLanded(player, 6) and t < 45 do run(0.5); t = t + 0.5 end
d = DBL.Ride.nearestLanded(player, 6)
assert(d, "fiche : dragon pas posé")
d.restUntil = worldHours + 1000; d.called = true
player.x, player.y = d.x + Care.SHEET_MAX_DIST + 3, d.y
local menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
local o = findOpt(menu, "ContextMenu_DBL_Info")
assert(o and o.notAvailable and o.toolTip.description == "IGUI_DBL_TooFar", "Info pas grisée à 8 cases (la fiche se fermerait aussitôt)")
player.x = d.x + 2
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
o = findOpt(menu, "ContextMenu_DBL_Info")
assert(o and not o.notAvailable, "Info grisée à 2 cases")
local realJD, realGF, realSF = getJoypadData, getJoypadFocus, setJoypadFocus
local focus = nil
getJoypadData = function() return {} end
getJoypadFocus = function() return focus end
setJoypadFocus = function(pn, w) focus = w end
-- (0.10.26) « Renommer » du menu du monde : le jeu ferme le menu et rend la manette AVANT d'appeler l'option (focus vide)
menu = newMenu()
fire("OnFillWorldObjectContextMenu", 0, menu, {}, false)
o = findOpt(menu, "ContextMenu_DBL_RenameRobe")
assert(o, "menu : pas de « Renommer »")
focus = nil
o.f(o.a, o.b)
assert(focus == textBoxes[#textBoxes] and focus.prevFocus == nil, "manette : « Renommer » du menu du monde sans la manette")
focus = nil
local w = Care.openSheet(player, d.id)
assert(focus == w, "manette : focus pas donné à la fiche")
-- (0.10.26) « Nourrir » et « Renommer » ouvrent un menu et une boîte : la manette y passe, puis revient à la fiche
w:onFeed()
local popup = popupMenus[#popupMenus]
assert(focus == popup and popup.origin == w and popup.mouseOver == 1, "manette : menu « Nourrir » sans la manette")
focus = w
w:onRename()
local box = textBoxes[#textBoxes]
assert(focus == box and box.prevFocus == w and box.centered == 0, "manette : boîte « Renommer » sans la manette")
focus = w
-- (0.10.26) B ferme la fiche, même un bouton choisi à la croix ; la boîte refermée après la fiche ne lui rend pas la manette
w.renameBtn.joypadFocused = true
w:onJoypadDown(Joypad.BButton)
assert(focus == nil and Care.sheets[0] == nil, "manette : B ne ferme plus la fiche dès qu'un bouton est choisi")
focus = w
w:onGainJoypadFocus({})
assert(focus == nil, "manette : rendue à une fiche déjà fermée (plus rien ne répond)")
w = Care.openSheet(player, d.id)
w:onGainJoypadFocus({})
assert(focus == w, "manette : la fiche ouverte la refuse")
w:close()
getJoypadData, getJoypadFocus, setJoypadFocus = realJD, realGF, realSF
assert(focus == nil, "manette : focus laissé sur la fiche fermée (boutons de la manette bloqués)")
-- serveur : sol annoncé là où il n'a pas la carte, borné comme DBL.floorZ (un sol forgé à 1e7 mettait le dragon à z 1e7)
local gkey = sqKey(math.floor(d.x), math.floor(d.y), 0)
unloaded[gkey] = true
local _, _, _, gForged = DBL.Server.limitRide(d, player, d.x, d.y, d.z, { g = 9999999 }, 0.1, { fast = 0, alt = 0, tired = 0 })
unloaded[gkey] = nil
assert(gForged <= DBL.MAX_ALT, "serveur : sol forgé accepté là où il n'a pas la carte (" .. tostring(gForged) .. ")")
-- fiche ouverte en selle, dragon posé : « mets pied à terre » (et pas « ton dragon doit être posé »)
player.x = d.x + 1.5
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "fiche en selle : pas monté")
w = Care.openSheet(player, d.id)
w:prerender(); w:render()
assert(not w.feedBtn.enable and w.feedBtn.tooltip == "IGUI_DBL_OnFoot" and w.renameBtn.tooltip == "IGUI_DBL_OnFoot",
    "fiche en selle sur le dragon posé : raison « " .. tostring(w.feedBtn.tooltip) .. " »")
-- 0.10.37 : descendu, la fiche ouverte en selle se ferme à la distance normale
press(Keyboard.KEY_LEFT)
assert(not DBL.Ride.isMounted(), "fiche en selle : pas descendu")
w:prerender()
assert(Care.sheets[0] == w, "fiche fermée juste après la descente")
player.x = d.x + Care.SHEET_MAX_DIST + 3
w:prerender()
assert(Care.sheets[0] == nil, "fiche ouverte en selle : encore là à 8 cases du dragon après la descente")
player.x = d.x + 1.5
-- moodles : seulement pour un dragonnier (un nouveau personnage sans le métier, même compte « sp »)
d.health = 0
local e = Mo.elements[0]
assert(e and e:current() ~= nil, "moodles : rien pour le dragonnier")
player.rider = false
assert(e:current() == nil, "moodles du dragon montrés à un personnage sans le métier")
player.rider = true
d.health = 1
end)()

-- ------------------------------------------------------------------ scénario 14 : le souffle qui cuit (0.9.0)
-- API publique (signal « après un souffle », événement du jeu, mod voisin en panne), souffle de cokerie, écaille de mue,
-- onguents du Creux, sifflet du Creux (appel et sauvage attiré), saut en parachute (Knox Parachute), reposoirs des
-- sauvages, tertre, cueillette. Chaque refus est aussi forgé côté serveur.
;(function()
print("== scénario 14 : le souffle qui cuit (0.9) — API, cokerie, mue, onguents, sifflet, saut, reposoirs, tertre, cueillette")
local Needs, Server, Crafts, API = DBL.Needs, DBL.Server, DBL.Crafts, DBL.API
local SV = SandboxVars.DragonBloodline
SV.Robes, SV.Progression, SV.WildDragons = false, true, 0
SV.HungerRate, SV.DragonDamage, SV.BondRate, SV.Mood, SV.DragonCanDie, SV.FeedOthers = 1.0, 1.0, 1.0, true, false, false
worldHours = 3000 + 12
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) end
local function tipOf(o) return o and o.notAvailable and o.toolTip and o.toolTip.description or nil end
local function advance(h) worldHours = worldHours + h; run(0.034) end
local function keepLanded(d) d.restUntil = worldHours + 1000; d.called = true end
local function thing(ft) return newFood(ft, nil, 0, { class = "InventoryItem" }) end
local function count(ft)
    local n = 0
    for _, it in ipairs(player.inv.items) do if it:getFullType() == ft then n = n + 1 end end
    return n
end
local function menuNow() local m = newMenu(); fire("OnFillWorldObjectContextMenu", 0, m, {}, false); return m end
local function wait(ms) clockMs = clockMs + ms end     -- délais du serveur en temps réel, sans faire tourner le monde
local realZR, realWorld = ZombRand, getWorld
local function rollsZero() ZombRand = function(a, b) if b == nil then return 0 end return realZR(a, b) end end

-- ---------------------------------------------------------------- API : auditeurs, événement du jeu
local heard, events, errs = {}, {}, 0
API.onBreath(function(info) table.insert(heard, info) end)
API.onBreath(function() error("mod voisin en panne") end)
local realLogError = DBL.logError
DBL.logError = function(key, msg) if key == "breathListener" then errs = errs + 1 else return realLogError(key, msg) end end
triggerEvent = function(name, info) table.insert(events, { name = name, info = info }) end
assert(API.VERSION == 1 and API.scaleType("N") == "DragonBloodline.DBL_MoltScaleN" and API.scaleType("P") == "DragonBloodline.DBL_MoltScaleP"
    and API.scaleType("?") == "DragonBloodline.DBL_MoltScaleR", "API : version, écailles des robes")

freshRider(60.5, 140.5, 8)
local d = mineD()
callMount()
keepLanded(d)
-- 0.10.19 (relecture du 2026-12-22) : signal d'un vrai souffle, robes décochées : Rouille, comme le dragon montré
do
    local robe0, n0 = d.robe, #heard
    d.robe = "N"
    wait(3000)
    Server.handle("breath", player, { i = d.id, x = d.x + 5, y = d.y, z = 0, a = 1, b = 0, r = 8 })
    d.robe = robe0
    local hb = heard[#heard]
    assert(#heard == n0 + 1 and hb.kind == "breath" and hb.robe == "R",
        "API : signal d'un souffle, robes décochées (robe " .. tostring(hb and hb.robe) .. ")")
    errs = 0
end
landDismount()
keepLanded(d)
player.x, player.y = d.x + 1.5, d.y
d.hunger, d.health, d.stress = 0, 1, 0
local copy = API.dragonOf(player)
assert(copy and copy ~= d and copy.id == d.id and type(copy.bond) == "number" and near(copy.bond, Needs.bondOf(d))
    and copy.chargesMax >= 3, "API.dragonOf : pas une copie de son dragon")
copy.health, copy.bond = 0, 0
assert(d.health == 1 and Needs.bondOf(d) > 0, "API.dragonOf : la copie change le vrai dragon")
-- 0.10.19 (relecture du 2026-12-22) : option des robes décochée (le banc tourne ainsi), le dragon est montré Rouille :
-- l'API le dit Rouille aussi (avant : la robe tirée au sort)
local robe0 = d.robe
d.robe = "N"
assert(API.dragonOf(player).robe == "R", "API.dragonOf, robes décochées : " .. tostring(API.dragonOf(player).robe))
SV.Robes = true
assert(API.dragonOf(player).robe == "N", "API.dragonOf, robes cochées : " .. tostring(API.dragonOf(player).robe))
SV.Robes = false
d.robe = robe0

-- ---------------------------------------------------------------- souffle de cokerie
for _ = 1, 7 do player.inv:AddItem(thing("Base.Charcoal")) end
local m = menuNow()
assert(tipOf(findOpt(m, "^ContextMenu_DBL_Coke")) == "IGUI_DBL_NoCharcoal", "cokerie : pas grisée avec 7 charbons")
local h0 = #halos
Server.handle("coke", player, { i = d.id })
assert(count("Base.Charcoal") == 7 and count("Base.Coke") == 0 and hasHalo(h0, "IGUI_DBL_NoCharcoal"),
    "cokerie forgée avec 7 charbons : acceptée par le serveur")
local starred = thing("Base.CharcoalCrafted")
starred.favorite = true                                  -- 7 charbons et un favori : pas assez, le favori reste
player.inv:AddItem(starred)
m = menuNow()
h0 = #halos
Server.handle("coke", player, { i = d.id })
assert(tipOf(findOpt(m, "^ContextMenu_DBL_Coke")) == "IGUI_DBL_NoCharcoal" and hasHalo(h0, "IGUI_DBL_NoCharcoal")
    and count("Base.Coke") == 0, "cokerie : charbon en favori compté")
player.inv:Remove(starred)
player.inv:AddItem(thing("Base.CharcoalCrafted"))
player.inv:AddItem(thing("Base.Charcoal"))                -- 9 charbons : il en restera 1
m = menuNow()
local cokeOpt = findOpt(m, "^ContextMenu_DBL_Coke")
assert(cokeOpt and not cokeOpt.notAvailable and cokeOpt.text == "ContextMenu_DBL_Coke(8,4)",
    "cokerie : grisée avec 9 charbons (" .. tostring(tipOf(cokeOpt)) .. ")")
local ch0, st0, hu0, x0, rb0, f0, n0, e0 = d.charges, d.stamina, d.hunger, #xpCalls, riderBreaths, fires, #heard, #events
h0 = #halos
cokeOpt.f(cokeOpt.a, cokeOpt.b)
assert(doActions() == 1, "action Cokerie pas faite")
print(string.format("cokerie : %d coke(s), %d charbon(s) restant(s), charges %d -> %d, endurance %.2f -> %.2f, faim %.3f -> %.3f",
    count("Base.Coke"), count("Base.Charcoal") + count("Base.CharcoalCrafted"), ch0, d.charges, st0, d.stamina, hu0, d.hunger))
assert(count("Base.Coke") == 4 and count("Base.Charcoal") + count("Base.CharcoalCrafted") == 1, "cokerie : 8 charbons -> 4 cokes")
assert(d.charges == ch0 - 1 and near(d.stamina, math.max(0, st0 - DBL.Dragon.BREATH_COST)) and d.hunger > hu0,
    "cokerie : une charge, l'endurance et la faim d'un souffle")
assert(hasHalo(h0, "IGUI_DBL_CokeDone") and xpSince(x0, "addXp") == 1, "cokerie : message, XP")
assert(riderBreaths == rb0 + 1 and fires == f0, "cokerie : jet court montré au joueur, aucun vrai feu")
local last = heard[#heard]
assert(#heard == n0 + 1 and last.kind == "coke" and last.dragon == d.id and last.player == player and #last.burns == 0,
    "API : signal « après un souffle » de la cokerie")
assert(#events == e0 + 1 and events[#events].name == "OnDragonBreath" and events[#events].info == last and errs == 1,
    "API : événement du jeu ; un mod voisin en panne ne casse rien")
-- 0.10.26 : deux cuissons en file, en solo et en temps accéléré (0,6 s d'écart) : les deux comptent
for _ = 1, 8 do player.inv:AddItem(thing("Base.Charcoal")) end
local ch1 = d.charges
Server.handle("coke", player, { i = d.id })
assert(count("Base.Coke") == 8 and d.charges == ch1 - 1, "cokerie en solo : deuxième cuisson de la file perdue")
d.charges = ch1
for _ = 1, 8 do player.inv:AddItem(thing("Base.Charcoal")) end
-- affamé : grisée, refusée
wait(3000)
d.hunger = 0.9
m = menuNow()
assert(tipOf(findOpt(m, "^ContextMenu_DBL_Coke")) == "IGUI_DBL_TooHungryBreath", "cokerie : pas grisée, affamé")
h0 = #halos
Server.handle("coke", player, { i = d.id })
assert(count("Base.Charcoal") == 9 and count("Base.Coke") == 8 and hasHalo(h0, "IGUI_DBL_TooHungryBreath"),
    "cokerie forgée, affamé : acceptée par le serveur")
d.hunger = 0
-- (0.10.26) dragon posé, joueur à pied : la cokerie ne dit pas « pose-toi bientôt » ni « il descend se poser »
do
    local st, ch, hu = d.stamina, d.charges, d.hunger
    for _, s in ipairs({ 0.28, 0.04 }) do
        for _ = 1, 8 do player.inv:AddItem(thing("Base.Charcoal")) end
        d.stamina, d.charges, d.hunger = s, 3, 0
        wait(3000)
        local h, c = #halos, count("Base.Coke")
        Server.handle("coke", player, { i = d.id })
        assert(count("Base.Coke") == c + 4, "cokerie : pas faite à " .. s .. " d'endurance")
        assert(not hasHalo(h, "IGUI_DBL_StaminaLow") and not hasHalo(h, "IGUI_DBL_StaminaOut"),
            "cokerie : texte de vol pour un dragon posé, à " .. s .. " d'endurance")
    end
    assert(d.tired, "cokerie : épuisé, pas noté")
    d.stamina, d.charges, d.hunger, d.tired = st, ch, hu, false
    local cokes = player.inv:getAllEvalRecurse(function(it) return it:getFullType() == "Base.Coke" end)
    for i = cokes:size() - 1, 8, -1 do player.inv:Remove(cokes:get(i)) end
end
assert(#API.giveItem(player, "Base.Coke", 0 / 0) == 1, "API.giveItem : 0/0 objets")
player.inv:Remove(player.inv:getAllEvalRecurse(function(it) return it:getFullType() == "Base.Coke" end):get(8))
-- option décochée : pas d'entrée, refusée
SV.CokeBreath = false
m = menuNow()
assert(findOpt(m, "^ContextMenu_DBL_Coke") == nil, "option Cokerie décochée : entrée dans le menu")
h0 = #halos
Server.handle("coke", player, { i = d.id })
assert(count("Base.Coke") == 8 and hasHalo(h0, "IGUI_DBL_CokeOff"), "option Cokerie décochée : acceptée par le serveur")
SV.CokeBreath = nil
-- API.useBreath : un autre mod fait souffler le dragon posé
local robeB = d.robe
d.robe = "N"                                          -- (0.10.19 : robes décochées, le signal dit Rouille)
local okB = API.useBreath(player, "forge")
d.robe = robeB
assert(okB and heard[#heard].kind == "forge" and heard[#heard].robe == "R", "API.useBreath : souffle pour un autre mod (robe "
    .. tostring(heard[#heard] and heard[#heard].robe) .. ")")
d.state = "called"
local okC, whyC = API.useBreath(player, "forge")
assert(not okC and whyC == "IGUI_DBL_NotLanded", "API.useBreath : dragon en vol (" .. tostring(whyC) .. ")")
d.state = "landed"

-- ---------------------------------------------------------------- écaille de mue
local fake = { health = 1 }
assert(not Crafts.moltDue(fake, 39, 0, 0) and Crafts.moltDue(fake, 40, 0, 19) and not Crafts.moltDue(fake, 40, 0, 20),
    "mue : lien 40, 1 fois sur 5")
fake.moltAt = 0
assert(not Crafts.moltDue(fake, 79, 23.9, 0) and Crafts.moltDue(fake, 79, 24, 0) and Crafts.moltDue(fake, 80, 12, 0)
    and not Crafts.moltDue(fake, 80, 11.9, 0), "mue : une par jour de jeu, deux avec un lien de 80")
fake.health = 0.4
assert(not Crafts.moltDue(fake, 90, 100, 0), "mue : dragon blessé")
SV.Robes = true                                        -- (le banc tourne sans les robes : ici, un Gris d'orage)
d.robe, d.bond.sp, d.petAt, d.moltAt = "G", 45, nil, nil
rollsZero()
h0 = #halos
Server.handle("pet", player, { i = d.id })
ZombRand = realZR
assert(count("DragonBloodline.DBL_MoltScaleG") == 1 and hasHalo(h0, "IGUI_DBL_PettedMolt") and near(d.moltAt, worldHours),
    "mue à la caresse : une écaille de sa robe")
-- 0.10.19 (relecture du 2026-12-22) : option des robes décochée, le dragon est montré Rouille : son écaille aussi
SV.Robes = false
local nR0 = count("DragonBloodline.DBL_MoltScaleR")
d.petAt, d.moltAt = nil, nil
rollsZero()
Server.handle("pet", player, { i = d.id })
ZombRand = realZR
assert(count("DragonBloodline.DBL_MoltScaleR") == nR0 + 1 and count("DragonBloodline.DBL_MoltScaleG") == 1,
    "mue, robes décochées : écaille de la robe tirée au sort, pas de la Rouille montrée")
-- (toutes les écailles comptées : robes décochées, une mue de trop donnerait une Rouille, pas une Grise)
local function scales() return count("DragonBloodline.DBL_MoltScaleG") + count("DragonBloodline.DBL_MoltScaleR") end
local sc0 = scales()
d.moltAt = worldHours
advance(1.01)
keepLanded(d)
rollsZero()
Server.handle("pet", player, { i = d.id })
ZombRand = realZR
assert(scales() == sc0, "mue : deux écailles dans la même journée")
SV.MoltScales = false
d.moltAt = nil
advance(1.01)
keepLanded(d)
rollsZero()
Server.handle("pet", player, { i = d.id })
ZombRand = realZR
assert(scales() == sc0, "option Écailles de mue décochée : écaille donnée")
SV.MoltScales = nil
print("mue : une écaille Gris de rivière à la caresse, pas deux le même jour, rien avec l'option décochée")

-- ---------------------------------------------------------------- onguents du Creux
d.health, d.stress, d.nervousUntil, d.healAt, d.calmAt = 0.5, 0, nil, nil, nil
local poultice = player.inv:AddItem(thing("DragonBloodline.DBL_ClayPoultice"))
local lard = player.inv:AddItem(thing("DragonBloodline.DBL_LardSalve"))
lard.uses = 3
function lard:Use()                                       -- objet à usages : au dernier, la jarre vide (ReplaceOnDeplete)
    self.uses = self.uses - 1
    if self.uses <= 0 then
        local c = self.container
        c:Remove(self)
        c:AddItem("Base.ClayJar")
    end
end
local smoke = player.inv:AddItem(thing("DragonBloodline.DBL_ChamomileSmoke"))
m = menuNow()
local healOpt = findOpt(m, "^ContextMenu_DBL_Heal")
assert(healOpt and healOpt.sub and #healOpt.sub.opts == 3, "Soigner : un sous-menu avec les 3 onguents")
local byName = {}
for _, o in ipairs(healOpt.sub.opts) do byName[o.text:match("DBL_%a+$")] = o end
assert(byName.DBL_ClayPoultice and not byName.DBL_ClayPoultice.notAvailable and not byName.DBL_LardSalve.notAvailable
    and tipOf(byName.DBL_ChamomileSmoke) == "IGUI_DBL_AlreadyCalm", "Soigner : onguents grisés à tort (ou fumée pour un dragon calme)")
do   -- (0.10.26) deux cataplasmes, le premier en favori : le menu prend l'autre ; seul, le favori est proposé
    poultice.favorite = true
    local plain = player.inv:AddItem(thing("DragonBloodline.DBL_ClayPoultice"))
    local function offered()
        for _, o in ipairs(findOpt(menuNow(), "^ContextMenu_DBL_Heal").sub.opts) do
            if o.text:match("DBL_ClayPoultice$") then return o.c end
        end
    end
    assert(offered() == plain, "Soigner : l'onguent en favori pris le premier")
    player.inv:Remove(plain)
    assert(offered() == poultice, "Soigner : seul un favori, pas proposé")
    poultice.favorite = nil
end
local b0
b0, x0, h0 = Needs.bondOf(d), #xpCalls, #halos
local pOpt = byName.DBL_ClayPoultice
pOpt.f(pOpt.a, pOpt.b, pOpt.c)
assert(doActions() == 1, "action Soigner pas faite")
print(string.format("cataplasme : santé %.2f, lien %.1f -> %.1f", d.health, b0, Needs.bondOf(d)))
assert(near(d.health, 0.75) and not player.inv:contains(poultice) and near(Needs.bondOf(d), b0 + 1, 0.01)
    and hasHalo(h0, "IGUI_DBL_Healed") and xpSince(x0, "addXp") == 1 and near(d.healAt, worldHours),
    "cataplasme : +0,25 de santé, retiré par le serveur, lien +1, XP")
h0 = #halos                                     -- (0.10.26 : tout de suite après, comme en temps accéléré : une réponse)
Server.handle("heal", player, { i = d.id, it = lard:getID() })
assert(lard.uses == 3 and near(d.health, 0.75) and hasHalo(h0, "IGUI_DBL_HealTooSoon"), "deuxième soin dans les 2 heures : accepté")
m = menuNow()
healOpt = findOpt(m, "^ContextMenu_DBL_Heal")
assert(tipOf(healOpt.sub.opts[1]) == "IGUI_DBL_HealTooSoon", "Soigner : onguent pas grisé, soin trop tôt")
for k = 1, 3 do
    d.health, d.healAt = 0.5, nil
    wait(3000)
    Server.handle("heal", player, { i = d.id, it = lard:getID() })
    assert(near(d.health, 0.65) and lard.uses == 3 - k, "onguent au saindoux : +0,15, un usage (" .. k .. ")")
end
assert(not player.inv:contains(lard) and count("Base.ClayJar") == 1, "onguent au saindoux : la jarre vide après 3 usages")
d.health, d.healAt = 1, nil
wait(3000)
h0 = #halos
local p2 = player.inv:AddItem(thing("DragonBloodline.DBL_ClayPoultice"))
Server.handle("heal", player, { i = d.id, it = p2:getID() })
assert(player.inv:contains(p2) and hasHalo(h0, "IGUI_DBL_NotHurt"), "cataplasme sur un dragon en forme : accepté")
-- un objet qui n'est pas un onguent (forgé)
local steak = player.inv:AddItem(newFood("Base.Steak", "Beef", -0.4))
d.health = 0.5
wait(3000)
h0 = #halos
Server.handle("heal", player, { i = d.id, it = steak:getID() })
assert(player.inv:contains(steak) and near(d.health, 0.5) and hasHalo(h0, "IGUI_DBL_NotASalve"), "soin forgé avec un steak : accepté")
-- fumée de camomille : humeur -20, nervosité deux fois plus courte
d.stress, d.nervousUntil = 60, worldHours + 4
wait(3000)
h0 = #halos
Server.handle("heal", player, { i = d.id, it = smoke:getID() })
print(string.format("fumée de camomille : humeur %.0f, nervosité jusqu'à +%.1f h", d.stress, d.nervousUntil - worldHours))
assert(near(d.stress, 40) and near(d.nervousUntil, worldHours + 2) and not player.inv:contains(smoke) and hasHalo(h0, "IGUI_DBL_Calmed"),
    "fumée de camomille : humeur -20, nervosité deux fois plus courte, retirée")
d.health, d.stress, d.nervousUntil = 1, 0, nil

-- ---------------------------------------------------------------- sifflet du Creux
local rider = player
local riderWhistle = player.inv:AddItem(thing("DragonBloodline.DBL_HollowWhistle"))
-- le Dragonnier : le même appel que la touche (son dragon au nid revient)
d.state, d.called, d.fled = "away", false, nil
wait(10000)
Server.handle("whistle", rider, { it = riderWhistle:getID() })
assert(d.state ~= "away", "sifflet du Dragonnier : son dragon ne vient pas (" .. tostring(d.state) .. ")")
-- sans sifflet (forgé) : refusé
h0 = #halos
Server.handle("whistle", rider, { it = steak:getID() })
assert(hasHalo(h0, "IGUI_DBL_NoWhistle"), "sifflet forgé (un steak) : accepté")
-- un survivant jamais présenté : un sauvage pique sur lui (option : en solo seulement par défaut)
SV.WildDragons = 1
local w = DBL.newDragon(true)
w.state = "away"
player = newPlayer(false)
player.x, player.y = 60.5, 175.5
local wh = player.inv:AddItem(thing("DragonBloodline.DBL_HollowWhistle"))
local im = newMenu()
fire("OnFillInventoryObjectContextMenu", 0, im, { wh })
local wOpt = findOpt(im, "^ContextMenu_DBL_Whistle")
assert(wOpt and not wOpt.notAvailable, "menu de l'objet : pas d'entrée Siffler")
wait(10000)
wOpt.f(wOpt.a, wOpt.b)
print(string.format("sifflet d'un survivant non présenté : sauvage #%d %s à %.0f cases", w.id, w.state,
    math.sqrt((w.x - player.x) ^ 2 + (w.y - player.y) ^ 2)))
assert(w.state == "dive" and near(DBL.store().lures.sp, worldHours), "sifflet d'un survivant non présenté : aucun sauvage ne pique")
w.state = "away"
wait(10000)
h0 = #halos
Server.handle("whistle", player, { it = wh:getID() })
assert(w.state == "away" and hasHalo(h0, "IGUI_DBL_WhistleNothing"), "sifflet : deux sauvages attirés le même jour")
DBL.store().lures = {}
SV.WhistleLure = Crafts.LURE_NEVER
wait(10000)
Server.handle("whistle", player, { it = wh:getID() })
assert(w.state == "away", "option « Le sifflet attire les sauvages » sur Jamais : sauvage attiré")
SV.WhistleLure = nil
DBL.removeDragon(w)
SV.WildDragons = 0
player = rider

-- ---------------------------------------------------------------- saut en parachute (Knox Parachute)
-- (le sifflet l'a fait venir : il est posé ici, au sol, à côté du cavalier)
d.x, d.y, d.z, d.ground, d.state = player.x - 1.5, player.y, 0, 0, "landed"
keepLanded(d)
run(0.5)
press(Keyboard.KEY_LEFT)
assert(DBL.Ride.isMounted(), "saut : pas monté")
climb(10)
local gz = DBL.floorZ(d.x, d.y, d.z)
print(string.format("en vol pour le saut : %.2f étages au-dessus du sol", d.z - gz))
assert(d.z - gz >= Crafts.JUMP_MIN_H, "pas assez haut pour essayer le saut")
local function seatMenu() return menuNow() end
-- sans Knox Parachute : « Descendre » grisé, comme avant
m = seatMenu()
assert(findOpt(m, "^ContextMenu_DBL_Jump") == nil and tipOf(findOpt(m, "^ContextMenu_DBL_Dismount")) == "IGUI_DBL_LandFirst",
    "en vol sans Knox Parachute : menu")
h0 = #halos
Server.handle("jump", player, { i = d.id, g = gz })
assert(DBL.Ride.isMounted() and d.state == "mounted" and hasHalo(h0, "IGUI_DBL_LandFirst"), "saut forgé sans Knox Parachute : accepté")
-- un parachute plié sur le dos, mais Knox Parachute absent : toujours « Descendre » grisé
local chute = thing("KnoxParachute.Parachute")
function player:getWornItems()
    return { size = function() return 1 end, get = function() return { getItem = function() return chute end } end }
end
m = seatMenu()
assert(findOpt(m, "^ContextMenu_DBL_Jump") == nil and tipOf(findOpt(m, "^ContextMenu_DBL_Dismount")) == "IGUI_DBL_LandFirst",
    "parachute porté sans Knox Parachute : Sauter proposé")
h0 = #halos
Server.handle("jump", player, { i = d.id, g = gz })
assert(DBL.Ride.isMounted() and hasHalo(h0, "IGUI_DBL_LandFirst"), "saut forgé sans Knox Parachute (parachute porté) : accepté")
getActivatedMods = function() return { size = function() return 1 end, get = function() return "KnoxParachute" end } end
-- Knox Parachute actif, pas de parachute sur le dos
local wornFn = player.getWornItems
player.getWornItems = nil
m = seatMenu()
assert(findOpt(m, "^ContextMenu_DBL_Jump") == nil, "Knox Parachute sans parachute porté : Sauter proposé")
player.getWornItems = wornFn
-- trop bas : grisé, refusé
local zHigh = d.z
d.z = gz + 2
m = seatMenu()
assert(tipOf(findOpt(m, "^ContextMenu_DBL_Jump")) == "IGUI_DBL_TooLowToJump", "Sauter : pas grisé à 2 étages")
h0 = #halos
Server.handle("jump", player, { i = d.id, g = gz })
assert(DBL.Ride.isMounted() and hasHalo(h0, "IGUI_DBL_TooLowToJump"), "saut forgé à 2 étages : accepté")
d.z = zHigh
-- l'option décochée
SV.ParachuteJump = false
m = seatMenu()
assert(findOpt(m, "^ContextMenu_DBL_Jump") == nil, "option « Saut en parachute » décochée : Sauter proposé")
SV.ParachuteJump = nil
-- le saut
m = seatMenu()
local jOpt = findOpt(m, "^ContextMenu_DBL_Jump")
assert(jOpt and not jOpt.notAvailable, "Sauter grisé (" .. tostring(tipOf(jOpt)) .. ")")
h0 = #halos
jOpt.f(jOpt.a, jOpt.b)
print(string.format("saut : monté %s, dragon %s, cavalier à z=%.2f", tostring(DBL.Ride.isMounted()), d.state, player.z))
assert(not DBL.Ride.isMounted() and d.r == nil and d.state == "takeoff" and hasHalo(h0, "IGUI_DBL_Jumped") and player.z > gz + 2,
    "saut : selle libérée, dragon reparti, cavalier en l'air (Knox Parachute ouvre la voile)")
player.getWornItems = nil
getActivatedMods = nil
player.z = 0
player.x, player.y = d.x + 1.5, d.y

-- ---------------------------------------------------------------- reposoirs des sauvages
local zoneType = "Forest"
getWorld = function()
    local wd = realWorld()
    wd.getMetaGrid = function() return { getZonesAt = function() return { size = function() return 1 end,
        get = function() return { getType = function() return zoneType end } end } end } end
    return wd
end
local wt = DBL.newDragon(true)
wt.x, wt.y, wt.ground, wt.robe = 200.5, 200.5, 0, "N"
rollsZero()
local tsq = getCell():getGridSquare(200, 200, 0)
SV.Robes = true                                        -- (le banc tourne sans les robes : ici, un Noir de gouffre)
assert(Server.leaveTrace(wt) and #tsq.items == 2 and tsq.items[1] == Crafts.TRACE_BONES[1]
    and tsq.items[2] == "DragonBloodline.DBL_MoltScaleN", "reposoir : des os et une écaille de sa robe")
assert(tsq.kept == 2, "reposoir : le nettoyage du serveur (liste inversée) les efface : " .. tostring(tsq.kept) .. " gardé(s) sur 2")
SV.Robes = false
-- 0.10.19 (relecture du 2026-12-22) : robes décochées, le sauvage est montré Rouille : son écaille aussi
do
    local w2 = DBL.newDragon(true)
    w2.x, w2.y, w2.ground, w2.robe = 300.5, 300.5, 0, "N"
    rollsZero()
    local sq2 = getCell():getGridSquare(300, 300, 0)
    assert(Server.leaveTrace(w2) and sq2.items[2] == "DragonBloodline.DBL_MoltScaleR",
        "reposoir, robes décochées : écaille " .. tostring(sq2.items[2]))
    DBL.removeDragon(w2)
end
wt.x = 230.5                                             -- 30 cases plus loin, le même jour : rien
assert(not Server.leaveTrace(wt) and #getCell():getGridSquare(230, 200, 0).items == 0, "reposoir : deux traces à moins de 40 cases")
wt.x, zoneType = 260.5, "TownZone"
assert(not Server.leaveTrace(wt), "reposoir en ville")
zoneType = "Forest"
assert(Server.leaveTrace(wt), "reposoir à 60 cases dans les bois : pas de trace")
wt.x, wt.wild = 330.5, false
assert(not Server.leaveTrace(wt), "reposoir laissé par un dragon qui a un propriétaire")
wt.wild = true
-- branché sur la simulation : un sauvage posé qui repart calmement (DBL_Sim.lua, Sim.listener.tookOff)
wt.x = 330.5
DBL.Sim.listener.tookOff(wt)
assert(#getCell():getGridSquare(330, 200, 0).items == 2, "reposoir : pas branché sur le départ d'un sauvage (Sim.listener.tookOff)")
wt.x = 400.5
SV.RestingTraces = false
assert(not Server.leaveTrace(wt), "option Reposoirs décochée : trace laissée")
SV.RestingTraces = nil
SV.MoltScales = false
wt.x = 470.5
assert(Server.leaveTrace(wt) and #getCell():getGridSquare(470, 200, 0).items == 1, "option Écailles décochée : écaille au reposoir")
SV.MoltScales = nil
ZombRand = realZR
getWorld = realWorld
DBL.removeDragon(wt)
print("reposoirs : os et écaille Noir de gouffre, jamais deux à moins de 40 cases, jamais en ville")

-- ---------------------------------------------------------------- tertre
SV.DragonCanDie = true
d = mineD()
d.state = "landed"
keepLanded(d)
d.bond.sp = 20
Server.noteGrave(d)
local g = DBL.store().graves.sp
assert(g and g.x == math.floor(d.x) and g.y == math.floor(d.y), "tertre : tombeau pas noté")
run(6)
assert(DBL.store().graves.sp ~= nil and Needs.bondOf(d) < 40, "tertre : tombeau oublié sans cairn")
local cairn = { _class = "IsoObject", getSprite = function() return { getName = function() return Crafts.CAIRN_SPRITE end } end }
getCell():getGridSquare(g.x + 2, g.y - 1, 0):AddTileObject(cairn)
h0 = #halos
run(6)                                                   -- Server.step : un tertre toutes les 5 s
assert(DBL.store().graves.sp == nil and near(Needs.bondOf(d), 40) and hasHalo(h0, "IGUI_DBL_CairnRaised"),
    "tertre dressé : lien 40 (" .. Needs.bondOf(d) .. ")")
-- sans dragon : le suivant commence au lien 40
Server.noteGrave(d)
DBL.removeDragon(d)
Server.checkGraves()
assert(DBL.store().cairn and DBL.store().cairn.sp == true, "tertre sans dragon : rien de noté pour le suivant")
local d3 = Server.ensureDragon(player)
assert(d3 and near(Needs.bondOf(d3), 40) and DBL.store().cairn.sp == nil, "tertre : le dragon suivant ne commence pas au lien 40")
-- 0.10.6 : mort en vol juste après avoir quitté un toit (d.ground garde l'étage du toit) : tombeau au sol sous lui
d3.state, d3.ground, d3.z = "pass", 2, 5.0
Server.noteGrave(d3)
assert(DBL.store().graves.sp.z == 0, "tertre : mort en vol, tombeau noté en l'air à l'étage " .. tostring(DBL.store().graves.sp.z))
DBL.store().graves.sp = nil
d3.ground, d3.z = 0, DBL.saddleLevels(d3)
-- 30 jours sans tertre : oublié
d3.x, d3.y = 300.5, 300.5
Server.noteGrave(d3)
worldHours = worldHours + Crafts.GRAVE_H + 1
Server.checkGraves()
assert(DBL.store().graves.sp == nil and not (DBL.store().cairn and DBL.store().cairn.sp), "tertre : tombeau gardé plus de 30 jours")
SV.DragonCanDie = false
print("tertre : lien 40 tout de suite ou pour le dragon suivant, tombeau oublié après 30 jours")

-- ---------------------------------------------------------------- cueillette
require "DragonBloodline/DBL_Forage"
local function empty(t) for _ in pairs(t) do return false end return true end   -- (pas de next : Kahlua)
local added = {}
local fs = { addForageDef = function(name, def) added[name] = def end, doGenericItemSpawn = function() end }
SV.WildDragons = 1
SV.Robes = true                                        -- (le banc tourne sans les robes)
fire("preAddItemDefs", fs)
local R = added.DBL_MoltScaleR
assert(R and added.DBL_MoltScaleN and added.DBL_MoltScaleG and not added.DBL_MoltScaleP and R.type == "DragonBloodline.DBL_MoltScaleR"
    and R.zones.Forest == 1 and R.zones.FarmLand == 1 and R.zones.TownZone == nil and R.categories[1] == "Artifacts"
    and R.spawnFuncs[1] == fs.doGenericItemSpawn, "cueillette : 3 écailles (pas la Pie), bois et champs, chance 1")
-- 0.10.19 (relecture du 2026-12-22) : option des robes décochée, tous les dragons sont Rouille : l'écaille de Rouille seule
added = {}
SV.Robes = false
fire("preAddItemDefs", fs)
assert(added.DBL_MoltScaleR and not added.DBL_MoltScaleN and not added.DBL_MoltScaleG,
    "cueillette, robes décochées : écailles Noir de gouffre ou Gris d'orage (aucun dragon n'a ces robes)")
added = {}
SV.WildDragons = 0
fire("preAddItemDefs", fs)
assert(empty(added), "cueillette sans dragon sauvage : écailles")
SV.WildDragons, SV.MoltScales = 1, false
fire("preAddItemDefs", fs)
assert(empty(added), "cueillette, option Écailles décochée : écailles")
SV.WildDragons, SV.MoltScales = 0, nil
-- 0.10.1 : le jeu ajoute ensuite des zones à chaque objet (zones mélangées de forageSystem.addItemDef, dont « Nav ») ;
-- au signal onAddForageDefs, nos écailles perdent ville, mobil-homes et routes ; les objets du jeu ne bougent pas.
local function gameZones() return { Forest = 1, FarmLand = 1, Farm = 1, FarmMixForest = 1, TownZone = 1, TrailerPark = 1,
    Nav = 1, ForagingNav = 1 } end
fs.itemDefs = { ["Base.GoldCoin"] = { zones = gameZones() } }
for _, r in ipairs({ "R", "N", "G" }) do fs.itemDefs["DragonBloodline.DBL_MoltScale" .. r] = { zones = gameZones() } end
fire("onAddForageDefs", fs)
for _, r in ipairs({ "R", "N", "G" }) do
    local z = fs.itemDefs["DragonBloodline.DBL_MoltScale" .. r].zones
    assert(z.TownZone == nil and z.TrailerPark == nil and z.Nav == nil and z.ForagingNav == nil,
        "cueillette : écaille " .. r .. " encore en ville ou sur la route")
    assert(z.Forest == 1 and z.FarmLand == 1 and z.Farm == 1 and z.FarmMixForest == 1, "cueillette : écaille " .. r .. " sortie des bois")
end
local gz = fs.itemDefs["Base.GoldCoin"].zones
assert(gz.TownZone == 1 and gz.Nav == 1 and gz.TrailerPark == 1, "cueillette : objet du jeu modifié")
assert(DBL.Forage.onAddForageDefs({}) == 0, "cueillette : table du jeu sans itemDefs")
print("cueillette : Rouille, Noir, Gris dans les bois et les champs, jamais en ville ni sur la route ; rien sans sauvage ni avec l'option décochée")

DBL.logError = realLogError
triggerEvent = nil
API.listeners = {}
end)()

-- ------------------------------------------------------------------ scénario 15 : la radio du Creux (0.10.0)
-- La fréquence des familles (chaîne à nous, option, fréquence prise), le programme d'Earl jour par jour et heure par
-- heure jusqu'au silence, le fichier serveur qui s'arrête chez un joueur, la ligne de l'AEBS seulement après un vrai
-- passage de sauvage (une fois, pas après 2 h, côté de la carte, option), la cassette « Films de famille ».
-- Doublures : celles des classes du jeu utilisées (DynamicRadioChannel, RadioBroadCast, RadioLine, ChannelCategory,
-- RadioScriptManager, WeatherChannel de media/lua/server/radio/ISWeatherChannel.lua, getCell*, RecordedMedia).
;(function()
print("== scénario 15 : la radio du Creux (0.10) — fréquence des familles, Earl, AEBS, cassette")
require "DragonBloodline/DBL_Radio"
require "DragonBloodline/DBL_RadioServer"
require "DragonBloodline/DBL_Films"
local Radio, RS, Films = DBL.Radio, DBL.RadioServer, DBL.Films
local SV = SandboxVars.DragonBloodline
local realGT, realZR = getGameTime, ZombRand
local day, hour = 0, 6
getGameTime = function() return { getWorldAgeHours = function() return worldHours end,
                                   getNightsSurvived = function() return day end,
                                   getHour = function() return hour end } end
-- classes du jeu
local LINE = {}
RadioLine = { new = function(text, r, g, b) return setmetatable({ text = text, r = r, g = g, b = b }, { __index = LINE }) end }
local BC = {}
BC.__index = BC
function BC:AddRadioLine(l) table.insert(self.lines, l) end
-- 0.10.19 : la liste des lignes (une ArrayList du jeu : add(index, ligne), erreur hors des bornes)
function BC:getLines()
    local lines = self.lines
    return { add = function(_, i, l)
                 if i < 0 or i > #lines then error("IndexOutOfBoundsException: " .. tostring(i)) end
                 table.insert(lines, i + 1, l)
             end,
             size = function() return #lines end }
end
RadioBroadCast = { new = function(id, a, b) return setmetatable({ id = id, lines = {} }, BC) end }
ChannelCategory = { Amateur = "Amateur", Radio = "Radio" }
local CH = {}
CH.__index = CH
function CH:getAiringBroadcast() return self.airing end
function CH:setAiringBroadcast(bc) self.airing = bc end
DynamicRadioChannel = { new = function(name, freq, cat, uuid)
    return setmetatable({ name = name, freq = freq, cat = cat, uuid = uuid }, CH) end }
local function newManager()
    local sm = { byFreq = {}, byUuid = {} }
    function sm:AddChannel(ch, overwrite)       -- RadioScriptManager.AddChannel : rien si la fréquence est prise
        if self.byFreq[ch.freq] and not overwrite then return end
        self.byFreq[ch.freq] = ch; self.byUuid[ch.uuid] = ch
    end
    function sm:getRadioChannel(uuid) return self.byUuid[uuid] end
    return sm
end
local weatherFills = 0
WeatherChannel = {
    FillBroadcast = function(gt, bc) weatherFills = weatherFills + 1; bc:AddRadioLine(RadioLine.new("weather", 1, 1, 1)) end,
    AddFuzz = function(c, bc) bc:AddRadioLine(RadioLine.new("<fzzt>", c.r, c.g, c.b)) end,
}
getCellMinX = function() return 0 end
getCellMinY = function() return 0 end
getCellMaxX = function() return 9 end
getCellMaxY = function() return 9 end
getCellSizeInSquares = function() return 300 end       -- carte de 0 à 3000 cases

-- ---------------------------------------------------------------- programme d'Earl
local want = { [0] = "news", "news", "news", "names", "names", "names", "names", "whistle", "whistle", "last" }
for dd = -1, 15 do
    assert(Radio.phase(dd) == want[dd], "phase du jour " .. dd .. " : " .. tostring(Radio.phase(dd)))
end
local seen, perDay = {}, {}
for dd = 0, 12 do
    perDay[dd] = 0
    for hh = 0, 23 do
        local keys, ph = Radio.bulletin(dd, hh)
        if keys then
            perDay[dd] = perDay[dd] + 1
            assert(Radio.HOURS[ph][hh], "Earl parle hors de ses heures (jour " .. dd .. ", " .. hh .. " h)")
            seen[keys] = true
            for _, k in ipairs(keys) do assert(Radio.EN[k], "clé sans texte anglais : " .. k) end
        end
    end
end
for ph, list in pairs(Radio.PROGRAM) do
    for i, keys in ipairs(list) do assert(seen[keys], "bulletin " .. ph .. " " .. i .. " jamais diffusé") end
end
assert(perDay[0] == 9 and perDay[3] == 9 and perDay[7] == 6 and perDay[9] == 6 and perDay[10] == 0 and perDay[12] == 0,
    "nombre d'émissions par jour : " .. perDay[0] .. " " .. perDay[3] .. " " .. perDay[7] .. " " .. perDay[9] .. " " .. perDay[10])
-- 0.10.19 : le jour 3, « Je vais lire les noms » à chaque émission ; « Comme hier. Les noms. » seulement les jours 4 à 6
for dd = 3, 6 do
    for hh = 0, 23 do
        local keys = Radio.bulletin(dd, hh)
        if keys then
            local want1 = dd == 3 and "IGUI_DBL_Earl_Names" or "IGUI_DBL_Earl_Names2"
            assert(keys[1] == want1, string.format("appel des familles, jour %d à %d h : %s", dd, hh, keys[1]))
        end
    end
end
for _, keys in ipairs(Radio.PROGRAM.names) do      -- Earl Pruitt lit son propre nom en dernier
    local iP, iA = 0, 0
    for i, k in ipairs(keys) do
        if k == "IGUI_DBL_Earl_Pruitt" then iP = i elseif k == "IGUI_DBL_Earl_Akers" then iA = i end
    end
    assert(iP > iA and iA > 0, "appel des familles : les Pruitt (Earl) en dernier")
end
assert(Radio.PROGRAM.last[1][#Radio.PROGRAM.last[1]] == "IGUI_DBL_Earl_Came", "dernier jour : « Elle est venue »")
print(string.format("Earl : %d émissions par jour (nouvelles, noms), %d (sifflet), 0 à partir du jour %d",
    perDay[0], perDay[7], Radio.SILENT_DAY))

-- ---------------------------------------------------------------- textes : langue du serveur, repli anglais
-- sans Translator (la doublure) : la langue est l'anglais, le côté de la carte aussi
assert(Radio.lang() == "EN" and Radio.text("IGUI_DBL_Earl_Out") == "Earl, out.", "anglais : " .. Radio.text("IGUI_DBL_Earl_Out"))
assert(Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_s") == "Low-altitude air activity, South sector. Not an aircraft.",
    "anglais avec le côté de la carte : " .. Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_s"))
local lang, asked = "FR", 0
Translator = { getLanguage = function() return { name = function() return lang end } end }
-- jeu en français avec nos traductions (solo) : getTextOrNull, les noms des côtés du jeu. Le jeu range « %1 » sous la
-- forme « %1$s » (Translator, vu en solo le 06/12/2026 : « secteur du nord-est$s » avant la correction)
getTextOrNull = function(k)
    if k == "IGUI_DBL_Earl_Out" then return "Earl, terminé." end
    if k == "IGUI_DBL_AEBS_Contact" then return "Contact aérien, secteur %1$s." end
    if k == "AEBS_zone_name_s" then return "du sud" end
    return nil
end
assert(Radio.text("IGUI_DBL_Earl_Out") == "Earl, terminé." and Radio.text("IGUI_DBL_AEBS_Contact", "AEBS_zone_name_s")
    == "Contact aérien, secteur du sud.", "texte traduit par le jeu pas repris : " .. Radio.text("IGUI_DBL_AEBS_Contact", "AEBS_zone_name_s"))
-- 0.10.39 : le côté est donné au jeu dans le même appel (avec la clé seule, le jeu écrit « Missing arguments for » avec
-- une exception, 42.23.0) ; un jeu qui remplace lui-même le %1 rend la ligne entière
local gotArgs = {}
getTextOrNull = function(k, a)
    if k == "AEBS_zone_name_s" then return "du sud" end
    if k == "IGUI_DBL_AEBS_Contact" then gotArgs[#gotArgs + 1] = tostring(a) return a and ("Contact aérien, secteur " .. a .. ".") or "Contact aérien, secteur %1$s." end
    return nil
end
assert(Radio.text("IGUI_DBL_AEBS_Contact", "AEBS_zone_name_s") == "Contact aérien, secteur du sud." and gotArgs[1] == "du sud",
    "côté pas donné au jeu : " .. tostring(gotArgs[1]))
-- serveur dédié français : le jeu n'a pas nos traductions (journal du 06/12/2026), le serveur lit nos fichiers
local FILES = {}
getModFileReader = function(id, path, create)
    asked = asked + 1
    assert(id == "DragonBloodline" and create == false, "getModFileReader : " .. tostring(id) .. " " .. tostring(create))
    local c = FILES[path]
    if c == nil then return nil end
    local lines, i = {}, 0
    for l in (c .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
    return { readLine = function() i = i + 1; return lines[i] end, close = function() end }
end
FILES["media/lua/shared/Translate/FR/IG_UI.json"] = '{\n    "IGUI_DBL_NotLanded": "Le dragon doit être posé",\n'
    .. '    "IGUI_DBL_AEBS_LowAir": "Activité aérienne à basse altitude, secteur %1. Pas un avion.",\n'
    .. '    "IGUI_DBL_Test_Esc":"Il a dit \\"non\\", \\\\ ici\\n2"\n}\n'
getTextOrNull = function(k) if k == "AEBS_zone_name_c" then return "du centre" end return nil end
Radio.OWN = nil
assert(Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c") == "Activité aérienne à basse altitude, secteur du centre. Pas un avion.",
    "serveur dédié : nos fichiers pas lus : " .. Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c"))
assert(Radio.own("FR").IGUI_DBL_Test_Esc == 'Il a dit "non", \\ ici\n2' and Radio.own("FR").IGUI_DBL_NotLanded == "Le dragon doit être posé",
    "lecture du JSON : " .. tostring(Radio.own("FR").IGUI_DBL_Test_Esc))
Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c")
assert(asked == 1, "fichier de traduction relu à chaque ligne : " .. asked)
-- une clé absente de notre fichier : toute la ligne en anglais, le côté aussi (jamais une ligne mélangée)
assert(Radio.text("IGUI_DBL_AEBS_Contact", "AEBS_zone_name_c") == "Large airborne contact, Central sector. Non-mechanical. No transponder.",
    "clé absente : " .. Radio.text("IGUI_DBL_AEBS_Contact", "AEBS_zone_name_c"))
-- « % » dans le nom d'un côté
getTextOrNull = function(k) if k == "AEBS_zone_name_c" then return "50%" end return nil end
assert(Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c") == "Activité aérienne à basse altitude, secteur 50%. Pas un avion.", "%1 avec un « % »")
-- une langue que nous n'avons pas (allemand) : tout en anglais, même si le jeu traduit le côté
lang = "DE"
getTextOrNull = function(k) if k == "AEBS_zone_name_c" then return "Zentral" end return "DE " .. k end
assert(Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c") == "Low-altitude air activity, Central sector. Not an aircraft.",
    "langue inconnue : " .. Radio.text("IGUI_DBL_AEBS_LowAir", "AEBS_zone_name_c"))
-- une de nos langues sans fichier lisible (ou une erreur de lecture) : anglais
lang, asked = "ES", 0
getTextOrNull = function() return nil end
getModFileReader = function() asked = asked + 1; error("lecture impossible") end
assert(Radio.text("IGUI_DBL_Earl_Out") == "Earl, out." and Radio.text("IGUI_DBL_Earl_Hello2") == "This is Earl." and asked == 1,
    "fichier illisible : " .. Radio.text("IGUI_DBL_Earl_Out") .. " " .. asked)
Translator, getTextOrNull, getModFileReader, Radio.OWN = nil, nil, nil, nil

-- ---------------------------------------------------------------- la chaîne
SV.RadioCreux = false
local sm = newManager()
RS.onLoadRadioScripts(sm, true)
assert(RS.channel == nil and sm.byFreq[27200] == nil, "option décochée : chaîne des familles ajoutée")
SV.RadioCreux = nil
sm = newManager()
sm:AddChannel(DynamicRadioChannel.new("autre mod", 27200, ChannelCategory.Radio, "X-1"), false)
RS.onLoadRadioScripts(sm, true)
assert(RS.channel == nil and sm.byFreq[27200].uuid == "X-1", "fréquence prise par un autre mod : chaîne remplacée")
sm = newManager()
RS.onLoadRadioScripts(sm, true)
local ch = RS.channel
assert(ch and ch.freq == 27200 and ch.cat == "Amateur" and ch.uuid == "DBL-FAM-272" and ch.name == "Families' frequency",
    "chaîne des familles : 27,2 MHz, Amateur, nom anglais de repli")
-- Earl, heure par heure : une émission quand la précédente est finie
local nBc, firstBc, whistleBc = 0, nil, nil
for dd = 0, 12 do
    for hh = 0, 23 do
        day, hour = dd, hh
        ch.airing = nil                                -- l'émission précédente est finie (RadioChannel.update)
        RS.everyHour()
        if ch.airing then
            nBc = nBc + 1
            firstBc = firstBc or ch.airing
            if dd == 7 then whistleBc = whistleBc or ch.airing end
            assert(dd < Radio.SILENT_DAY, "Earl parle au jour " .. dd)
        end
    end
end
assert(nBc == 3 * 9 + 4 * 9 + 2 * 6 + 6, "émissions d'Earl sur 13 jours : " .. nBc)
assert(firstBc.lines[1].text == Radio.EN.IGUI_DBL_Earl_Hello and firstBc.lines[#firstBc.lines].text == "Earl, out."
    and firstBc.lines[1].r == Radio.COLOR_EARL[1], "première émission : « This is Earl… » jusqu'à « Earl, out. »")
assert(whistleBc.lines[1].text == Radio.EN.IGUI_DBL_Earl_WhistleSound and whistleBc.lines[1].b == Radio.COLOR_WHISTLE[3]
    and whistleBc.lines[2].text == "<fzzt>", "jour 7 : le sifflet seul")
-- une émission en cours n'est pas coupée
day, hour = 0, 8
local busy = RadioBroadCast.new("busy", -1, -1)
ch.airing = busy
RS.everyHour()
assert(ch.airing == busy, "émission en cours remplacée")
ch.airing = nil
-- le fichier serveur s'arrête chez un joueur (les fichiers de server/ tournent aussi chez eux en multijoueur)
do
    local saved, realIsClient = DBL.RadioServer, isClient
    DBL.RadioServer = nil
    isClient = function() return true end
    dofile(ROOT .. "/server/DragonBloodline/DBL_RadioServer.lua")
    assert(DBL.RadioServer == nil, "DBL_RadioServer.lua tourne chez un joueur")
    isClient, DBL.RadioServer = realIsClient, saved
end
print(string.format("fréquence des familles : %d émissions sur 13 jours, silence à partir du jour 10 ; option, fréquence prise, fichier serveur", nBc))

-- ---------------------------------------------------------------- l'AEBS
local function bulletin()
    local bc = RadioBroadCast.new("aebs", -1, -1)
    WeatherChannel.FillBroadcast(getGameTime(), bc)
    return bc
end
local function texts(bc) local t = {}; for _, l in ipairs(bc.lines) do t[#t + 1] = l.text end; return table.concat(t, " | ") end
RS.onLoadRadioScripts(newManager(), false)            -- 2e chargement : enveloppée une seule fois
local b = bulletin()
assert(#b.lines == 1 and weatherFills == 1, "AEBS sans passage : " .. texts(b))
RS.onChanged({ wild = false, state = "pass", x = 2900, y = 100 })
RS.onChanged({ wild = true, state = "landed", x = 2900, y = 100 })
assert(DBL.store().radioSeen == nil, "AEBS : dragon de la famille ou sauvage posé noté comme passage")
-- un vrai sauvage passe (Sim.setState → Sim.listener.changed de DBL_Server.lua → RS.onChanged)
local w = DBL.newDragon(true)
w.x, w.y = 2900.5, 100.5
DBL.Sim.setState(w, "pass")
DBL.removeDragon(w)
local s = DBL.store().radioSeen
assert(s and s.x == 2900.5 and s.told == false and s.h == worldHours, "passage d'un sauvage pas noté par DBL_Server.lua")
ZombRand = function(a, b) if b == nil then return 0 end return realZR(a, b) end
b = bulletin()
ZombRand = realZR
-- 0.10.19 : juste après l'intro du jeu (ici « weather »), pas en dernier
assert(#b.lines == 2 and b.lines[1].text == "weather"
    and b.lines[2].text == "Large airborne contact, North-East sector. Non-mechanical. No transponder."
    and b.lines[2].r == 1 and weatherFills == 2, "AEBS après un passage au nord-est : " .. texts(b))
b = bulletin()
assert(#b.lines == 1, "AEBS : le même passage dit deux fois")
-- passage trop vieux (plus de 2 h de jeu)
RS.onChanged({ wild = true, state = "dive", x = 100, y = 2900 })
worldHours = worldHours + 2.5
b = bulletin()
assert(#b.lines == 1, "AEBS : passage de plus de 2 h dit")
-- option décochée
RS.onChanged({ wild = true, state = "climb", x = 100, y = 2900 })
SV.RadioCreux = false
b = bulletin()
assert(#b.lines == 1, "option décochée : ligne de l'AEBS")
SV.RadioCreux = nil
local realGetLines = BC.getLines
BC.getLines = nil                                     -- sans la liste des lignes : à la fin, après un grésillement
ZombRand = function(a, b) if b == nil then return 0 end return realZR(a, b) end
b = bulletin()
ZombRand = realZR
BC.getLines = realGetLines
assert(#b.lines == 3 and b.lines[2].text == "<fzzt>" and b.lines[3].text:find("South-West sector", 1, true),
    "AEBS au sud-ouest, sans getLines : " .. texts(b))
-- côtés de la carte
local Z = function(x, y) return Radio.zoneKey(x, y, 0, 0, 3000, 3000) end
assert(Z(10, 10) == "AEBS_zone_name_nw" and Z(1500, 10) == "AEBS_zone_name_n" and Z(2990, 1500) == "AEBS_zone_name_e"
    and Z(1500, 1500) == "AEBS_zone_name_c" and Z(1500, 2990) == "AEBS_zone_name_s" and Z(10, 2990) == "AEBS_zone_name_sw"
    and Radio.zoneKey(5, 5, 0, 0, 0, 0) == "AEBS_zone_name_c", "côtés de la carte (le nord vers les y petits)")
-- sans bornes de carte : le centre
local realMin = getCellMinX
getCellMinX = nil
RS.onChanged({ wild = true, state = "takeoff", x = 10, y = 10 })
b = bulletin()
getCellMinX = realMin
assert(b.lines[2] and b.lines[2].text:find("Central sector", 1, true), "sans bornes de carte : " .. texts(b))
-- 0.10.20 (essai du 2026-12-22, serveur dédié et partie hébergée, jeu 42.23.0) : getCellMinX… y donnent -250 à 250
-- cellules (tout le monde possible), et chaque passage tombait au centre ; les bornes sont celles des cellules qui ont
-- des données (IsoMetaGrid.getCellData), cherchées une fois puis gardées
do
    local cm = { getCellMinX, getCellMinY, getCellMaxX, getCellMaxY }
    getCellMinX, getCellMinY = function() return -250 end, function() return -250 end
    getCellMaxX, getCellMaxY = function() return 250 end, function() return 250 end
    local scans = 0
    local mg = { getMinX = function() return -30 end, getMinY = function() return -20 end,
        getMaxX = function() return 30 end, getMaxY = function() return 20 end,
        getCellData = function(_, x, y)
            scans = scans + 1
            if x >= 0 and x <= 9 and y >= 0 and y <= 9 and not (x == 0 and y == 0) then return {} end
            return nil
        end }
    local realGW = getWorld
    getWorld = function() return { getMetaGrid = function() return mg end } end
    Radio.bounds = nil
    local x0, y0, x1, y1 = Radio.mapBounds()
    local n1 = scans
    local a0, b0, a1, b1 = Radio.mapBounds()
    getWorld = realGW
    assert(x0 == 0 and y0 == 0 and x1 == 3000 and y1 == 3000 and n1 == 61 * 41, string.format("bornes de la carte "
        .. "(cellules qui ont des données, 0,0 à 9,9 de 300 cases) : %s,%s à %s,%s (%d cellules vues)", tostring(x0),
        tostring(y0), tostring(x1), tostring(y1), n1))
    assert(scans == n1 and a0 == 0 and b1 == 3000, "bornes de la carte : grille balayée à chaque appel")
    -- cherchées au démarrage (OnServerStarted, OnGameStart en solo), pas au premier passage dit ; ni pendant le
    -- chargement (OnLoadRadioScripts : grille pas encore complète, vu sur un serveur dédié 42.23.0)
    Radio.bounds = nil
    getWorld = function() return { getMetaGrid = function() return mg end } end
    RS.onLoadRadioScripts(newManager(), false)
    assert(Radio.bounds == nil, "bornes de la carte gardées pendant le chargement des scripts radio")
    local function registered(ev, f)
        for _, g in ipairs(handlers[ev] or {}) do if g == f then return true end end
        return false
    end
    assert(registered("OnServerStarted", RS.findBounds) and registered("OnGameStart", RS.onGameStart),
        "bornes de la carte : RS.findBounds pas appelée au démarrage (OnServerStarted, OnGameStart)")
    Radio.bounds = { 1, 1, 2, 2 }
    RS.onGameStart()
    getWorld = realGW
    assert(Radio.bounds and Radio.bounds[1] == 0 and Radio.bounds[4] == 3000, "bornes de la carte pas cherchées au "
        .. "début de la partie (OnGameStart, solo)")
    RS.onChanged({ wild = true, state = "takeoff", x = 1500, y = 10 })
    b = bulletin()
    assert(b.lines[2] and b.lines[2].text:find("North sector", 1, true), "passage au nord, getCellMinX… à -250 et 250 "
        .. "(jeu 42.23.0) : " .. texts(b))
    DBL.store().radioSeen = nil
    -- sans aucune cellule de données : getCellMinX…, comme avant (non gardé)
    mg.getCellData = function() return nil end
    getWorld = function() return { getMetaGrid = function() return mg end } end
    Radio.bounds = nil
    local c0, _, c1 = Radio.mapBounds()
    getWorld = realGW
    assert(c0 == -75000 and c1 == 75300 and Radio.bounds == nil, "sans cellule de données : bornes " .. tostring(c0))
    getCellMinX, getCellMinY, getCellMaxX, getCellMaxY = cm[1], cm[2], cm[3], cm[4]
end
-- erreur dans notre ligne : le bulletin du jeu passe quand même
local realLE, errs = DBL.logError, 0
DBL.logError = function(key) if key == "radio" then errs = errs + 1 end end
DBL.store().radioSeen = { x = "?", y = nil, h = worldHours, told = false }
b = bulletin()
DBL.logError = realLE
assert(b.lines[1].text == "weather" and errs == 1, "erreur de la ligne de l'AEBS : bulletin du jeu perdu")
DBL.store().radioSeen = nil
-- 0.10.1 : un même passage n'est dit qu'une fois, même si le sauvage se pose puis redécolle (relecture du 2026-12-06 :
-- chaque changement d'état en vol remettait « déjà dit » à faux)
local function wildEv(id, state) RS.onChanged({ id = id, wild = true, state = state, x = 2900, y = 100 }) end
wildEv(77, "pass")
b = bulletin()
assert(#b.lines == 2, "0.10.1 : premier bulletin d'un passage : " .. texts(b))
wildEv(77, "landing"); wildEv(77, "landed"); wildEv(77, "takeoff"); wildEv(77, "climb"); wildEv(77, "pass")
b = bulletin()
assert(#b.lines == 1, "0.10.1 : le même passage redit après un repos : " .. texts(b))
wildEv(78, "dive")
b = bulletin()
assert(#b.lines == 2, "0.10.1 : un autre sauvage pendant le passage pas dit : " .. texts(b))
wildEv(78, "away")
assert(DBL.store().radioSeen.ended == true, "0.10.1 : fin du passage pas notée")
wildEv(78, "pass")
b = bulletin()
assert(#b.lines == 2, "0.10.1 : passage suivant du même sauvage pas dit : " .. texts(b))
wildEv(79, "landed")
assert(DBL.store().radioSeen.id == 78, "0.10.1 : un sauvage posé efface le passage noté")
DBL.store().radioSeen = nil
-- 0.10.6 : deux sauvages en vol en même temps (option WildDragons >= 2 ; relecture du 2026-12-18) : « déjà dit » est
-- gardé pour chacun. Avant, A dit, puis un changement d'état de B, puis un de A, et le bulletin suivant redisait A.
-- deux vrais sauvages (les sauvages qui n'existent plus sont oubliés de « déjà dit »)
local wA, wB = DBL.newDragon(true), DBL.newDragon(true)
local ids = { [81] = wA.id, [82] = wB.id }
local function wildAt(id, state, x) RS.onChanged({ id = ids[id], wild = true, state = state, x = x, y = 100 }) end
DBL.store().radioTold = nil
wildAt(81, "pass", 2900)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-East", 1, true), "0.10.6 : passage de A pas dit : " .. texts(b))
wildAt(82, "pass", 10)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-West", 1, true), "0.10.6 : passage de B pas dit : " .. texts(b))
wildAt(81, "climb", 2900)
wildAt(82, "dive", 10)
wildAt(81, "landing", 2900)
b = bulletin()
assert(#b.lines == 1, "0.10.6 : deux sauvages : un passage déjà dit redit : " .. texts(b))
-- B pas encore dit, puis un changement d'état de A (déjà dit) : B reste à dire
wildAt(82, "away", 10)
wildAt(82, "pass", 10)
wildAt(81, "takeoff", 2900)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-West", 1, true),
    "0.10.6 : le passage de B, pas encore dit, remplacé par celui de A, déjà dit : " .. texts(b))
-- A repart au loin puis revient : son passage suivant est dit
wildAt(81, "away", 2900)
wildAt(81, "pass", 2900)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-East", 1, true), "0.10.6 : passage suivant de A pas dit : " .. texts(b))
-- un sauvage retiré (recensement) est oublié de « déjà dit » au passage dit suivant
DBL.removeDragon(wB)
wildAt(81, "away", 2900)
wildAt(81, "pass", 2900)
b = bulletin()
assert(DBL.store().radioTold["d" .. wB.id] == nil and DBL.store().radioTold["d" .. wA.id] == true,
    "0.10.6 : sauvage retiré gardé dans « déjà dit »")
-- partie sauvegardée par la 0.10.5 : seul le dernier passage garde « déjà dit » (pas de radioTold) ; après la mise à
-- jour, un changement d'état en vol de ce sauvage ne le fait pas redire (condition de la 0.10.1)
DBL.store().radioTold = nil
DBL.store().radioSeen = { id = ids[81], x = 2900, y = 100, h = worldHours, told = true }
wildAt(81, "landing", 2900)
b = bulletin()
assert(#b.lines == 1, "0.10.6 : partie de la 0.10.5 : passage déjà dit redit après la mise à jour : " .. texts(b))
-- 0.10.7 : le bulletin tombe le plus souvent APRÈS le départ au loin (une heure de jeu = 150 s, un passage ≈ 30 s) ; la
-- 0.10.6 notait alors A « déjà dit » alors qu'il était au loin, et son passage suivant n'était jamais dit
DBL.store().radioSeen, DBL.store().radioTold = nil, nil
wildAt(81, "pass", 2900)
wildAt(81, "away", 2900)
b = bulletin()
assert(#b.lines == 2, "0.10.7 : passage dit après le départ au loin : " .. texts(b))
wildAt(81, "pass", 2900)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-East", 1, true),
    "0.10.7 : passage suivant pas dit, le bulletin d'avant étant tombé après le départ au loin : " .. texts(b))
-- 0.10.7 : partie sauvegardée par la 0.10.5 avec A dit et encore en vol, puis B passe et est dit, puis A change d'état :
-- A n'est pas redit (son « déjà dit » est repris du dernier passage noté)
DBL.store().radioTold = nil
DBL.store().radioSeen = { id = ids[81], x = 2900, y = 100, h = worldHours, told = true }
wildAt(82, "pass", 10)
b = bulletin()
assert(#b.lines == 2 and b.lines[2].text:find("North-West", 1, true), "0.10.7 : partie de la 0.10.5 : B pas dit : " .. texts(b))
wildAt(81, "climb", 2900)
b = bulletin()
assert(#b.lines == 1, "0.10.7 : partie de la 0.10.5 : A redit après le passage de B : " .. texts(b))
DBL.removeDragon(wA)
DBL.store().radioSeen, DBL.store().radioTold = nil, nil
print("AEBS : une ligne après un vrai passage de sauvage, une seule fois par passage (repos compris, deux sauvages compris), pas après 2 h, côté de la carte, option")

-- ---------------------------------------------------------------- la cassette
local rm = RecMedia[Films.ID]
assert(rm and rm.category == "DBL-VHS" and rm.spawning == 0 and rm.itemDisplayName == "RM_DBL_Films_Item"
    and rm.title == "RM_DBL_Films_Title" and #rm.lines == 10 and rm.lines[10].text == "RM_DBL_Films_10"
    and rm.lines[1].codes == "BOR-1", "cassette : entrée RecMedia")
local md0 = { id = Films.ID }
local asked
getZomboidRadio = function() return { getRecordedMedia = function() return { getMediaData = function(_, id)
    asked = id; if id == Films.ID then return md0 end return nil end } end } end
local got
local tape = { setRecordedMediaData = function(_, m) got = m end }
Films.onCreate(tape)
assert(got == md0 and asked == Films.ID, "cassette : OnCreate ne pose pas les données")
got = nil
getZomboidRadio = function() return { getRecordedMedia = function() return { getMediaData = function() return nil end } end } end
Films.onCreate(tape)
Films.onCreate(nil)
getZomboidRadio = nil
Films.onCreate(tape)
assert(got == nil, "cassette sans données : rien ne doit être posé")
-- (le butin de la cassette est vérifié par tests/sim_lore.lua : chaque objet de DBL_Lore.txt dans Lore.LOOT)
print("cassette : 10 lignes, catégorie à nous (jamais tirée au hasard), posée par OnCreate")

getGameTime = realGT
WeatherChannel, DynamicRadioChannel, RadioBroadCast, RadioLine, ChannelCategory = nil, nil, nil, nil, nil
end)()

-- 0.10.5 : fils aériens et têtes de lampadaires ne sont pas des toits (vu en jeu 42.23.0 : un dragon posé sous une ligne
-- électrique s'élevait tout seul dès qu'on montait en selle) ; un toit et ses « accents » sans propriété comptent
;(function()
local function tile(name, props)
    return { _class = "IsoObject", getSprite = function() return { getName = function() return name end,
        getProperties = function() return { has = function(_, k) return props[k] == true end } end } end }
end
local cell = getCell()
local function at(x, y, z, o) cell:createNewGridSquare(x, y, z, true):AddTileObject(o) end
at(140, 110, 2, tile("appliances_com_01_108", { BlocksPlacement = true }))
at(141, 110, 3, tile("appliances_com_01_96", { BlocksPlacement = true }))
at(142, 110, 1, tile("lighting_outdoor_01_9", { BlocksPlacement = true, streetlight = true }))
at(143, 110, 2, tile("roofs_accents_01_17", {}))
assert(DBL.occupiedTop(140.5, 110.5, 1, 8) == nil, "fil aérien (appliances_com_01_108) pris pour un toit")
assert(DBL.occupiedTop(141.5, 110.5, 1, 8) == nil, "fil aérien (appliances_com_01_96) pris pour un toit")
assert(DBL.occupiedTop(142.5, 110.5, 1, 8) == nil, "tête de lampadaire prise pour un toit")
assert(DBL.occupiedTop(143.5, 110.5, 1, 8) == 2, "accent de toit (sans propriété) pas compté")
assert(DBL.occupiedTop(122.5, 102.5, 1, 8) == 2, "toit du bâtiment du banc pas compté")
assert(DBL.Dragon.underCover(cell, 140.5, 110.5, 0) == false, "zombie sous un fil aérien « à l'abri » du souffle")
print("fils aériens et lampadaires : pas des toits ; toit et accent de toit : comptés")
end)()

-- 0.10.6 : demi-tour (vu en jeu en solo, 42.23.0 : un piqué sur un joueur pile derrière le dragon filait tout droit 15 s,
-- le mélange de deux caps exactement opposés ne tournant pas)
;(function()
local function turnaround(tx, ty)
    local d = { x = 0, y = 0, hx = 1, hy = 0 }
    local best = 1e9
    for _ = 1, 120 do                                  -- 4 s à 30 images/s, vitesse et virage du piqué (il en faut 3,2)
        DBL.Sim.steer(d, tx, ty, 11.0, 3.0, 1 / 30)
        best = math.min(best, DBL.dist2(d.x, d.y, tx, ty))
    end
    return best
end
local exact, near = turnaround(-20, 0), turnaround(-20, 1e-6)
assert(exact < 1.8 and near < 1.8, string.format("demi-tour : la cible pile derrière pas atteinte en 4 s "
    .. "(au plus près : %.1f et %.1f cases)", exact, near))
print(string.format("demi-tour : cible pile derrière atteinte (au plus près %.2f, presque derrière %.2f)", exact, near))
end)()

-- 0.10.16 : dragon posé au milieu d'un lac, descente de selle (vu en jeu le 2026-12-21, 42.23.0 : un personnage posé sur
-- l'eau ne peut plus bouger, collision vers chaque case d'eau voisine) : le dragonnier est mené à la rive, par bonds de
-- 10 cases au plus à 1,5 s d'écart (l'anti-triche de vitesse d'un serveur compte plus de 20 cases en une seconde)
;(function()
local function lake(x, y) return x >= 700 and x < 740 and y >= 700 and y < 740 end
for x = 700, 739 do
    for y = 700, 739 do
        local sq = square(x, y, 0)
        sq.flags.water = true
        sq.isFree = function() return false end
    end
end
assert(DBL.Sim.isWater(720.5, 720.5) and not DBL.Sim.isWater(690.5, 720.5), "lac du banc : cases d'eau")
local nx, ny = DBL.Sim.nearestDry(720.5, 720.5, 45)
assert(nx and not lake(nx, ny) and DBL.dist2(nx, ny, 720.5, 720.5) <= 21, "rive la plus proche du milieu du lac : "
    .. tostring(nx) .. "," .. tostring(ny))
local ox, oy, oz = DBL.Sim.offWater(690.5, 720.5, 0)
assert(ox == 690.5 and oy == 720.5 and oz == 0, "sur la terre ferme : pas déplacé")
freshRider(690.5, 720.5, 4)
callMount()
local dd = place(720.5, 720.5, 3)
landDismount()
local x0, y0 = player.x, player.y
local jumps, maxJump, minGap, lastT, t = 0, 0, 99, nil, 0
local lx, ly = dd.x, dd.y          -- (depuis le dragon : un saut tout droit sur la rive doit se voir)
if DBL.dist2(lx, ly, x0, y0) > 1 then jumps, maxJump, lastT = 1, DBL.dist2(lx, ly, x0, y0), 0 end
lx, ly = x0, y0
while t < 15 do
    run(0.1); t = t + 0.1
    local j = DBL.dist2(lx, ly, player.x, player.y)
    if j > 1 then
        jumps = jumps + 1
        maxJump = math.max(maxJump, j)
        if lastT then minGap = math.min(minGap, t - lastT) end
        lastT = t
    end
    lx, ly = player.x, player.y
    if DBL.Ride.ashore == nil and not lake(player.x, player.y) then break end
end
assert(not lake(player.x, player.y) and player.z < 0.05, string.format("dragonnier descendu sur le lac : laissé sur "
    .. "l'eau (%.1f,%.1f, étage %.2f)", player.x, player.y, player.z))
assert(maxJump <= 10.01 and minGap >= 1.4, string.format("bonds vers la rive de %.1f cases à %.1f s d'écart", maxJump, minGap))
print(string.format("dragon posé sur un lac : dragonnier descendu en %.1f,%.1f, mené à la rive en %.1f,%.1f (%d bonds, "
    .. "au plus %.1f cases, %.1f s d'écart au moins)", x0, y0, player.x, player.y, jumps, maxJump, minGap))
assert(player:getModData().DBL_ashore == nil, "marque DBL_ashore restée une fois sur la rive")
-- partie sauvegardée pendant la marche vers la rive, puis rechargée : le personnage revient sur l'eau, marqué
player.x, player.y, player.z = 720.5, 720.5, 0
player:getModData().DBL_ashore = true
DBL.Ride.ashore, DBL.Ride.rejoinUntil = nil, nil
DBL.Ride.resume(player)
local tl = 0
while tl < 15 and (DBL.Ride.ashore ~= nil or lake(player.x, player.y)) do run(0.1); tl = tl + 0.1 end
assert(not lake(player.x, player.y) and player.z < 0.05, string.format("partie rechargée en chemin vers la rive : laissé "
    .. "sur l'eau (%.1f,%.1f, étage %.2f)", player.x, player.y, player.z))
assert(player:getModData().DBL_ashore == nil, "partie rechargée : marque DBL_ashore restée")
print(string.format("partie rechargée en chemin vers la rive : sur la rive en %.1f,%.1f après %.1f s", player.x, player.y, tl))
-- relecture du 2026-12-21 : le dragon est resté posé sur le lac, son dragonnier est mené à la rive, hors de portée pour
-- remonter : il l'appelle, et le dragon vient (avant : « déjà posé », appel refusé à moins de 60 cases, 2 h d'attente)
assert(DBL.Ride.nearestLanded(player, 6) == nil and dd.state == "landed" and lake(dd.x, dd.y), "dragon pas resté sur le lac")
local dc = callMount()
assert(not lake(player.x, player.y), "remonté sur le lac")
landDismount()
assert(not lake(player.x, player.y) and player.z < 0.05, "descendu du dragon appelé sur la rive : sur l'eau")
print(string.format("dragon resté sur le lac : appelé de la rive, il vient (%.1f,%.1f) ; dragonnier remonté puis descendu", dc.x, dc.y))
-- 0.10.17 : saut en parachute au-dessus du lac. Knox Parachute ne cherche la terre qu'à 8 cases sous la voile : au milieu
-- de l'Ohio, le personnage se posait sur l'eau et n'en bougeait plus (vu en jeu le 2026-12-22, solo). Ici la réponse du
-- serveur au saut est appelée directement (Ride.finishJump), et la descente sous la voile est faite à la main.
local function remount()
    if DBL.Ride.nearestLanded(player, 6) then press(Keyboard.KEY_LEFT) else callMount() end
    assert(DBL.Ride.isMounted(), "pas remonté : " .. dragonsState())
end
remount()
local dj = place(720.5, 720.5, 5)
local chuteJ = newFood("KnoxParachute.Parachute", nil, 0, { class = "InventoryItem" })   -- sur le dos
getActivatedMods = function() return { size = function() return 1 end, get = function() return "KnoxParachute" end } end
function player:getWornItems()
    return { size = function() return 1 end, get = function() return { getItem = function() return chuteJ end } end }
end
assert(DBL.Ride.jump(player), "saut refusé : " .. tostring(DBL.Ride.jumpBlock(player, dj)))
player.getWornItems, getActivatedMods = nil, nil
assert(not DBL.Ride.isMounted() and DBL.Ride.jumpWatch ~= nil and player:getModData().DBL_ashore == true,
    "saut : atterrissage pas guetté, ou marque pas posée")
player.x, player.y = 718.5, 721.5
for _ = 1, 20 do player.z = 2; run(0.1) end                 -- sous la voile (le banc n'a pas Knox Parachute : retenu)
assert(player.x == 718.5 and player.y == 721.5 and DBL.Ride.ashore == nil, string.format("saut : déplacé pendant la "
    .. "descente (%.1f,%.1f)", player.x, player.y))
player.z = 0                                                -- posé sur l'eau
local tj = 0
while tj < 20 and (DBL.Ride.ashore ~= nil or lake(player.x, player.y)) do run(0.1); tj = tj + 0.1 end
assert(not lake(player.x, player.y) and player.z < 0.05, string.format("saut en parachute posé sur le lac : laissé sur "
    .. "l'eau (%.1f,%.1f, étage %.2f)", player.x, player.y, player.z))
assert(player:getModData().DBL_ashore == nil and DBL.Ride.jumpWatch == nil, "saut posé sur le lac : marque ou guet restés")
print(string.format("saut en parachute posé sur le lac : mené à la rive en %.1f,%.1f après %.1f s", player.x, player.y, tj))
assert(dj.r == nil and dj.state ~= "mounted", "saut : dragon pas libéré (" .. tostring(dj.state) .. ")")
-- sur la terre ferme : pas déplacé, marque retirée (réponse du serveur seule, d'un dragon du banc)
DBL.Ride.finishJump(player, { id = 999, x = 690.5, y = 725.5, z = 5, hx = 1, hy = 0 })
player.x, player.y, player.z = 689.5, 726.5, 0
run(2)
assert(player.x == 689.5 and player.y == 726.5 and player:getModData().DBL_ashore == nil and DBL.Ride.jumpWatch == nil,
    string.format("saut posé sur la terre ferme : déplacé (%.1f,%.1f) ou marque restée", player.x, player.y))
-- 0.10.17 (relecture du 2026-12-22) : grand lac de 120 cases (rive à 60 du milieu, plus loin que ce que ce jeu voit,
-- Sim.SHORE_RADIUS ; l'Ohio fait près de 300 cases au nord de West Point). Pause pendant la descente (l'horloge du
-- système avance, pas les images du jeu), puis posé sur l'eau : mené vers le dernier endroit sec survolé, la rive
-- cherchée à chaque bond.
local function bigLake(x, y) return x >= 1200 and x < 1320 and y >= 1200 and y < 1320 end
for x = 1200, 1319 do
    for y = 1200, 1319 do
        local sq = square(x, y, 0)
        sq.flags.water = true
        sq.isFree = function() return false end
    end
end
local cx0, cy0 = DBL.Sim.offWater(1260.5, 1260.5, 0)
assert(cx0 == 1260.5 and cy0 == 1260.5, "grand lac du banc : une rive à moins de 45 cases du milieu")
local function kpJump(label)
    local chute = newFood("KnoxParachute.Parachute", nil, 0, { class = "InventoryItem" })
    getActivatedMods = function() return { size = function() return 1 end, get = function() return "KnoxParachute" end } end
    function player:getWornItems()
        return { size = function() return 1 end, get = function() return { getItem = function() return chute end } end }
    end
    local d = DBL.Ride.getDragon()
    assert(DBL.Ride.jump(player), label .. " : saut refusé : " .. tostring(DBL.Ride.jumpBlock(player, d)))
    player.getWornItems, getActivatedMods = nil, nil
end
-- mené à la rive depuis (x, y) : nombre de bonds, le plus long, le plus court écart, temps
local function walkAshore(maxT)
    local n, maxJ, minG, lastT, t = 0, 0, 99, nil, 0
    local lx, ly = player.x, player.y
    while t < maxT do
        run(0.1); t = t + 0.1
        local j = DBL.dist2(lx, ly, player.x, player.y)
        if j > 1 then
            n, maxJ = n + 1, math.max(maxJ, j)
            if lastT then minG = math.min(minG, t - lastT) end
            lastT = t
        end
        lx, ly = player.x, player.y
        if DBL.Ride.ashore == nil and DBL.Ride.jumpWatch == nil and not bigLake(player.x, player.y) then break end
    end
    return n, maxJ, minG, t
end
remount()
place(1190.5, 1262.5, 5)                    -- au-dessus de la terre, à l'ouest du grand lac
run(0.6)
-- (0.10.18 : la montée note déjà l'endroit sec d'où il part, freshMount : celui-ci doit être sous le dragon, ici)
assert(DBL.Ride.lastDry ~= nil and not bigLake(DBL.Ride.lastDry.x, DBL.Ride.lastDry.y)
    and DBL.dist2(DBL.Ride.lastDry.x, DBL.Ride.lastDry.y, 1190.5, 1262.5) < 3, string.format("endroit sec survolé pas "
    .. "noté (%s)", DBL.Ride.lastDry and (DBL.Ride.lastDry.x .. "," .. DBL.Ride.lastDry.y) or "nil"))
local mdk = player:getModData()
mdk.DBL_dryX, mdk.DBL_dryY = nil, nil       -- (celui du saut d'avant)
place(1260.5, 1260.5, 5)                    -- au milieu du lac
run(0.6)
assert(type(mdk.DBL_dryX) == "number" and not bigLake(mdk.DBL_dryX, mdk.DBL_dryY),
    "au-dessus du lac : dernier endroit sec pas gardé dans le personnage")
kpJump("grand lac")
player.x, player.y = 1259.5, 1261.5
for _ = 1, 5 do player.z = 2; run(0.1) end
clockMs = clockMs + 200000                  -- 200 s de pause sans image (le jeu ne lance pas OnTick pendant la pause)
for _ = 1, 5 do player.z = 2; run(0.1) end
isGamePaused = function() return true end   -- ... ou des images pendant la pause : 175 s
for _ = 1, 700 do player.z = 2.3; step(0.25) end
isGamePaused = function() return false end
assert(DBL.Ride.jumpWatch ~= nil and mdk.DBL_ashore == true, "pause pendant la descente : guet fini ou marque retirée")
assert(player.x == 1259.5 and player.y == 1261.5, "pause : déplacé pendant la descente")
player.z = 0                                -- posé au milieu du grand lac
local nB, maxB, minB, tB = walkAshore(60)
assert(not bigLake(player.x, player.y) and player.z < 0.05, string.format("grand lac : laissé sur l'eau (%.1f,%.1f)",
    player.x, player.y))
assert(maxB <= 10.01 and minB >= 1.4, string.format("grand lac : bonds de %.1f cases à %.1f s d'écart", maxB, minB))
assert(mdk.DBL_ashore == nil and DBL.Ride.jumpWatch == nil, "grand lac : marque ou guet restés")
print(string.format("saut au milieu d'un grand lac, pause de 375 s pendant la descente : mené à la rive en %.1f,%.1f "
    .. "(%d bonds en %.1f s)", player.x, player.y, nB, tB))
-- l'endroit sec est au coin du lac : la rive vue en chemin (plus près) est prise, pas le coin
DBL.Ride.lastDry = { x = 1190.5, y = 1190.5 }
DBL.Ride.finishJump(player, { id = 997, x = 1260.5, y = 1260.5, z = 5, hx = 1, hy = 0 })
player.x, player.y, player.z = 1259.5, 1259.5, 0
walkAshore(60)
assert(not bigLake(player.x, player.y), string.format("grand lac, endroit sec au coin : laissé sur l'eau (%.1f,%.1f)",
    player.x, player.y))
assert(DBL.dist2(player.x, player.y, 1199.5, 1199.5) > 15, string.format("grand lac : mené jusqu'au coin (%.1f,%.1f), "
    .. "rive vue en chemin pas prise", player.x, player.y))
print(string.format("grand lac, endroit sec au coin : rive vue en chemin, en %.1f,%.1f", player.x, player.y))
-- aucun endroit sec connu, aucune rive en vue : le guet réessaie toutes les 2 s ; puis un endroit sec connu : mené
DBL.Ride.lastDry, mdk.DBL_dryX, mdk.DBL_dryY = nil, nil, nil
DBL.Ride.finishJump(player, { id = 997, x = 1260.5, y = 1260.5, z = 5, hx = 1, hy = 0 })
player.x, player.y, player.z = 1260.5, 1260.5, 0
run(3)
assert(DBL.Ride.jumpWatch ~= nil and DBL.Ride.ashore == nil and mdk.DBL_ashore == true,
    "posé sur l'eau sans endroit sec connu : guet fini ou marque retirée")
DBL.Ride.lastDry = { x = 1190.5, y = 1262.5 }
run(2.5)
assert(DBL.Ride.ashore ~= nil, "posé sur l'eau : endroit sec connu ensuite, pas de nouvel essai")
walkAshore(60)
assert(not bigLake(player.x, player.y), "grand lac, nouvel essai : laissé sur l'eau")
-- ... et rien du tout pendant tout le guet : il finit, la marque reste (son retour dans la partie le mènera à la rive)
DBL.Ride.lastDry, mdk.DBL_dryX, mdk.DBL_dryY = nil, nil, nil
DBL.Ride.finishJump(player, { id = 997, x = 1260.5, y = 1260.5, z = 5, hx = 1, hy = 0 })
player.x, player.y, player.z = 1260.5, 1260.5, 0
run(165, 0.25)
assert(DBL.Ride.jumpWatch == nil and mdk.DBL_ashore == true, "guet fini sur l'eau : marque retirée")
mdk.DBL_ashore = nil
player.x, player.y, player.z = 1190.5, 1262.5, 0
-- toit d'une tour au-dessus de l'étage 7 (le dragon vole au-dessus des toits ; DBL.floorZ s'arrêtait à DBL.MAX_ALT) :
-- posé dessus, la marque est retirée (avant : vu « en l'air » jusqu'à la fin du guet, puis reposé dans la tour à son
-- retour dans la partie)
for x = 1500, 1502 do
    for y = 1500, 1502 do
        local t = {}
        for k, v in pairs(square(x, y, 0)) do t[k] = v end
        t.getZ = function() return 9 end
        squares[sqKey(x, y, 9)] = t
    end
end
DBL.Ride.finishJump(player, { id = 996, x = 1501.5, y = 1501.5, z = 11, hx = 1, hy = 0 })
player.x, player.y = 1501.5, 1501.5
for _ = 1, 60 do player.z = 9.3; step(0.033) end   -- (le banc fait tomber de 0,3 par image : 9 à OnTick)
assert(DBL.Ride.jumpWatch == nil and mdk.DBL_ashore == nil, "posé sur le toit d'une tour à l'étage 9 : guet ou marque restés")
player.x, player.y, player.z = 1190.5, 1262.5, 0
-- dans un véhicule pendant la marche vers la rive (le bateau d'un autre mod) : pas tiré hors de lui
player.x, player.y, player.z = 720.5, 720.5, 0
DBL.Ride.onShore(player, 699.5, 720.5)
assert(DBL.Ride.ashore ~= nil, "banc : marche vers la rive pas lancée")
local getVehicle0 = player.getVehicle
player.getVehicle = function() return {} end
run(3)
player.getVehicle = getVehicle0
assert(DBL.Ride.ashore == nil and player.x == 720.5 and player.y == 720.5 and mdk.DBL_ashore == nil,
    string.format("dans un véhicule : tiré vers la rive (%.1f,%.1f) ou marque restée", player.x, player.y))
-- 0.10.18 (relecture du 2026-12-22) : une réponse « shore » du serveur arrivée dans un véhicule est ignorée
player.getVehicle = function() return {} end
DBL.Ride.onShore(player, 699.5, 720.5)
player.getVehicle = getVehicle0
assert(DBL.Ride.ashore == nil and player.x == 720.5 and player.y == 720.5 and mdk.DBL_ashore == nil,
    string.format("réponse « shore » dans un véhicule : marche lancée (%.1f,%.1f)", player.x, player.y))
player.x, player.y, player.z = 689.5, 726.5, 0
-- 0.10.18 (relecture du 2026-12-22) : au-dessus du toit d'une tour (étage 9), un retour dans la partie, un dragon
-- disparu et une selle reprise par le serveur reposent sur le toit, pas à l'étage 7 dans la tour (ici, au rez-de-chaussée)
mdk.DBL_ashore = true
player.x, player.y, player.z = 1501.5, 1501.5, 12.3
DBL.Ride.resume(player)
step(0.033)                                         -- (le banc fait tomber de 0,3 : 12 à OnTick)
assert(math.abs(player.z - 9) < 0.01, string.format("revenu au-dessus du toit d'une tour : reposé à l'étage %.2f", player.z))
assert(DBL.Ride.rejoinUntil == nil and DBL.Ride.ashore == nil, "revenu au-dessus du toit d'une tour : retour pas fini")
mdk.DBL_ashore = nil
player.z = 12
DBL.Ride.abort(player, "banc : dragon disparu au-dessus d'une tour")
assert(math.abs(player.z - 9) < 0.01, string.format("dragon disparu au-dessus du toit d'une tour : posé à l'étage %.2f", player.z))
player.z = 12
DBL.Ride.forcedOff(player, { id = 995, x = 1501.5, y = 1501.5, z = 11, hx = 1, hy = 0 }, "banc")
assert(math.abs(player.z - 9) < 0.01, string.format("selle reprise au-dessus du toit d'une tour : posé à l'étage %.2f", player.z))
-- un passager posé au-dessus d'une tour sans case dégagée au sol (Sim.passengerGround), un dragon qui s'y pose avec son
-- passager (Sim.landWithPassenger) : sur le toit à l'étage 9, pas dans la tour (étage 7) ni un étage au-dessus du toit
local flsT, lisT = DBL.Sim.findLandingSpot, DBL.Sim.listener
DBL.Sim.findLandingSpot = function() return nil end
local _, _, pzT = DBL.Sim.passengerGround(1501.5, 1501.5, 12)
local dL = { id = 994, x = 1501.5, y = 1501.5, z = 12, hx = 1, hy = 0, state = "mounted" }
DBL.Sim.listener = {}
local okL, errL = pcall(DBL.Sim.landWithPassenger, dL)
DBL.Sim.findLandingSpot, DBL.Sim.listener = flsT, lisT
assert(okL, tostring(errL))
assert(pzT == 9, "passager au-dessus du toit d'une tour, rien de dégagé au sol : posé à l'étage " .. tostring(pzT))
assert(dL.ground == 9, "dragon posé avec son passager sur le toit d'une tour : à l'étage " .. tostring(dL.ground))
-- un dragon mort au-dessus du toit d'une tour : tombeau sur le toit
DBL.Server.noteGrave({ id = 993, owner = "banc_tour", x = 1501.5, y = 1501.5, z = 12, ground = 0, state = "pass" })
assert(DBL.store().graves.banc_tour and DBL.store().graves.banc_tour.z == 9, "dragon mort au-dessus du toit d'une tour : "
    .. "tombeau à l'étage " .. tostring(DBL.store().graves.banc_tour and DBL.store().graves.banc_tour.z))
DBL.store().graves.banc_tour = nil
-- un saut en parachute au-dessus du toit d'une tour est compté depuis le toit, chez le joueur et sur le serveur (2,2
-- étages de vide sous le dragon : refusé ; compté depuis l'étage 7, ou le sol, il en avait 11,2)
player.x, player.y, player.z = 1190.5, 1262.5, 0
remount()
local dT = place(1501.5, 1501.5, 11.2)
dT.z = 11.2
-- 0.10.19 (relecture du 2026-12-22) : au-dessus du toit, le dragon est éclairé par la case du toit (pas une pièce de
-- l'étage 7, dans la tour) et son ombre tombe sur le toit (pas 2 étages plus bas, sur la façade)
do
    local shadows, realRender = {}, renderer.render
    renderer.render = function(self, t, x, y, w, h, ...)
        if t and (t.path or ""):find("DBL_Shadow", 1, true) then shadows[#shadows + 1] = { y = y, h = h } end
        return realRender(self, t, x, y, w, h, ...)
    end
    local o3 = opt3D
    opt3D = true
    step(0.033)
    opt3D = o3
    renderer.render = realRender
    local sqz
    for _, c in ipairs(frameCalls) do if c.sqz ~= nil then sqz = c.sqz end end
    -- (0.10.21 : ou la case d'air de son étage quand elle existe, ici celle du cavalier, à l'étage 10)
    local wantZ = square(1501, 1501, 10) and 10 or 9
    assert(sqz == wantZ, "au-dessus du toit d'une tour : dragon éclairé par la case de l'étage " .. tostring(sqz)
        .. " (attendu : " .. wantZ .. ")")
    local sh, want = shadows[#shadows], isoToScreenY(0, dT.x, dT.y, 9)
    assert(sh and math.abs(sh.y + sh.h / 2 - want) < 48, string.format("au-dessus du toit d'une tour : ombre en y %s "
        .. "(toit : %.0f ; étage 7 : %.0f)", sh and string.format("%.0f", sh.y + sh.h / 2) or "aucune", want,
        isoToScreenY(0, dT.x, dT.y, 7)))
    dT.x, dT.y, dT.z = 1501.5, 1501.5, 11.2
end
local chuteT = newFood("KnoxParachute.Parachute", nil, 0, { class = "InventoryItem" })
getActivatedMods = function() return { size = function() return 1 end, get = function() return "KnoxParachute" end } end
function player:getWornItems()
    return { size = function() return 1 end, get = function() return { getItem = function() return chuteT end } end }
end
assert(DBL.Ride.jumpBlock(player, dT) == "IGUI_DBL_TooLowToJump", "saut à 2,2 étages au-dessus du toit d'une tour : "
    .. tostring(DBL.Ride.jumpBlock(player, dT)))
local hT = #halos
DBL.Server.handle("jump", player, { i = dT.id, x = dT.x, y = dT.y, z = dT.z, g = 0 })
assert(DBL.Ride.isMounted() and hasHalo(hT, "IGUI_DBL_TooLowToJump"), "saut forgé au-dessus du toit d'une tour (sol "
    .. "annoncé : 0) : accepté par le serveur")
-- le serveur sans les cases sous le dragon croit le sol annoncé, jusqu'en haut des tours (pas borné à l'étage 7)
unloaded[sqKey(1501, 1501, 0)] = true
hT = #halos
DBL.Server.handle("jump", player, { i = dT.id, x = dT.x, y = dT.y, z = dT.z, g = 9 })
unloaded[sqKey(1501, 1501, 0)] = nil
assert(DBL.Ride.isMounted() and hasHalo(hT, "IGUI_DBL_TooLowToJump"), "saut au-dessus du toit d'une tour, serveur sans "
    .. "la case (sol annoncé : 9) : accepté (sol borné à l'étage 7)")
dT.z = 12.5
assert(DBL.Ride.jumpBlock(player, dT) == nil, "saut à 3,5 étages au-dessus du toit d'une tour : refusé")
-- 0.10.20 (essai du 2026-12-22 au-dessus du parking de Louisville, toit à l'étage 9) : au-dessus du toit d'une tour, le
-- plafond de vol (le palier) se compte depuis le toit, pas depuis l'étage 7 (DBL.floorZ s'arrête à DBL.MAX_ALT)
do
    local tC = DBL.Skill.tier(player)
    local wantC = 9 + DBL.Skill.maxAlt(tC) + DBL.saddleLevels(dT)
    place(1501.5, 1501.5, 11.2)
    climb(6)
    local zC = DBL.Ride.getDragon().z
    print(string.format("palier %s au-dessus du toit d'une tour (étage 9) : z=%.2f après 6 s de montée (plafond %.2f)",
        tostring(tC), zC, wantC))
    assert(math.abs(zC - wantC) < 0.06, string.format("au-dessus du toit d'une tour (étage 9) : plafond à %.2f (compté "
        .. "depuis le toit : %.2f ; depuis l'étage 7 : %.2f)", zC, wantC, wantC - 2))
    -- ... et le dragon se pose sur ce toit : la descente de selle y laisse le cavalier (avant : sol à l'étage 7, toit
    -- pris pour un obstacle, pieds à l'étage 10 ; jamais posé, « Posez-vous d'abord »)
    keys[208] = true; run(8); keys[208] = nil
    local dL = DBL.Ride.getDragon()
    assert(math.abs(dL.z - (9 + DBL.saddleLevels(dL))) < 0.05 and DBL.Ride.isGrounded(dL) and dL.ground == 9,
        string.format("posé sur le toit d'une tour (étage 9) : z=%.2f, sol %s", dL.z, tostring(dL.ground)))
    press(Keyboard.KEY_LEFT)
    assert(not DBL.Ride.isMounted() and math.floor(player.z) == 9, string.format("descente de selle sur le toit d'une "
        .. "tour : en selle %s, cavalier à l'étage %.2f", tostring(DBL.Ride.isMounted()), player.z))
    -- 0.10.20 : monté sur un dragon tout juste posé dont la copie a encore 0,03 étage de retard sur sa pose (vu sur un
    -- serveur dédié) : à hauteur de selle, posé, la descente de selle n'est pas refusée
    local realBegin = DBL.Ride.begin
    DBL.Ride.begin = function(p, d) d.z = d.z + 0.03; return realBegin(p, d) end
    remount()
    DBL.Ride.begin = realBegin
    local dM = DBL.Ride.getDragon()
    assert(math.abs(dM.z - (9 + DBL.saddleLevels(dM))) < 0.005 and DBL.Ride.isGrounded(dM), string.format("monté sur "
        .. "un dragon posé avec 0,03 étage de retard : z=%.3f, posé %s", dM.z, tostring(DBL.Ride.isGrounded(dM))))
    -- au sol d'une rue (étage 0) ou d'un toit en pente (le bâtiment du banc : rien de plat au-dessus de l'étage 1),
    -- rien ne change
    assert(DBL.floorZ(122.5, 102.5, 12, true) == 1 and DBL.floorZ(1190.5, 1262.5, 12, true) == 0,
        "sol du vol changé au-dessus d'un toit en pente ou d'une rue")
end
-- 0.10.20 : un souffle sur le toit d'une tour (étage 9) le vise, lui (avant : DBL.floorZ s'arrêtait à l'étage 7 ; le
-- jet finissait 2 étages sous le toit, dans la tour, ses lumières aussi, et le serveur gardait l'anneau contre la
-- propagation du feu autour de l'étage 7)
do
    for x = 1503, 1530 do
        for y = 1500, 1502 do
            local t = {}
            for k, v in pairs(square(x, y, 0)) do t[k] = v end
            t.getZ = function() return 9 end
            squares[sqKey(x, y, 9)] = t
        end
    end
    local sent, realTS = nil, DBL.toServer
    DBL.toServer = function(cmd, args, ...)
        if cmd == "breath" then sent = args end
        return realTS(cmd, args, ...)
    end
    DBL.Ride.breathReady = 0
    place(1501.5, 1501.5, 11.5, 1, 0)
    local lz, realNL = {}, IsoLightSource.new
    IsoLightSource.new = function(x, y, z, ...) lz[#lz + 1] = z; return realNL(x, y, z, ...) end
    DBL.Ride.breathe(player)
    DBL.toServer = realTS
    assert(sent and sent.x > 1503 and sent.x < 1530 and sent.z == 9, string.format("souffle sur le toit d'une tour "
        .. "(étage 9) : visé à l'étage %s (en %s)", tostring(sent and sent.z), tostring(sent and sent.x)))
    run(2)
    IsoLightSource.new = realNL
    table.sort(lz)
    assert(#lz > 0 and lz[1] == 9, string.format("souffle sur le toit d'une tour : %d lumière(s), la plus basse à "
        .. "l'étage %s", #lz, tostring(lz[1])))
    for x = 1503, 1530 do for y = 1500, 1502 do squares[sqKey(x, y, 9)] = nil end end
end
-- 0.10.21 (essais du 2026-12-22, 42.23.0, tour de 29 étages de Louisville) : la recherche de toit s'arrêtait à l'étage
-- 15 et à 6 étages au-dessus du dragon, et il ne freinait qu'à 30 % : il entrait dans la tour (son « sol » pris à ses
-- étages) ; au-dessus, son plafond (sol + 7 + selle) passait l'étage 31, où le jeu laisse le cavalier ; un sauvage de
-- passage volait à sa croisière (4,5 à 6 étages) à travers tout bâtiment plus haut
do
    local function towerSq(x, y, z)
        local t = {}
        for k, v in pairs(square(x, y, 0)) do t[k] = v end
        local objs = { setmetatable({ _class = "IsoObject", floor = true }, { __index = { getSprite = function() return nil end } }) }
        t.getZ = function() return z end
        t.getObjects = function() return { size = function() return #objs end, get = function(_, i) return objs[i + 1] end } end
        squares[sqKey(x, y, z)] = t
    end
    for x = 1600, 1609 do for y = 1500, 1509 do for z = 1, 29 do towerSq(x, y, z) end end end
    local inT = function(x, y) return x >= 1600 and x < 1610 and y >= 1500 and y < 1510 end
    -- le dragonnier vole vers l'est à 6 étages, droit sur la tour : il s'arrête devant et monte par-dessus
    local dW = place(1585.5, 1504.5, 6.8, 1, 0)
    local saddleW = DBL.saddleLevels(dW)
    local low, high = 99, 0
    keys[31], keys[32] = true, true
    for _ = 1, 600 do
        run(0.033)
        local dd = DBL.Ride.getDragon()
        if inT(dd.x, dd.y) then low = math.min(low, dd.z) end
        high = math.max(high, dd.z)
        if dd.x > 1615 then break end
    end
    keys[31], keys[32] = nil, nil
    local dE = DBL.Ride.getDragon()
    print(string.format("tour de 29 étages : dragonnier passé en %.1f (le plus bas au-dessus d'elle : %.2f, le plus haut : "
        .. "%.2f)", dE.x, low, high))
    assert(dE.x > 1612, string.format("tour de 29 étages : dragonnier arrêté en %.1f,%.1f z=%.2f", dE.x, dE.y, dE.z))
    assert(low >= 30 + saddleW - 0.06, string.format("tour de 29 étages : dragonnier dedans, à z %.2f (il fallait %.2f)",
        low, 30 + saddleW))
    assert(high <= 31 + 1e-6, string.format("tour de 29 étages : dragon à z %.2f, plus haut que l'étage 31", high))
    -- au-dessus de son toit, le palier ne mène pas plus haut que l'étage 31 (avant : 29 + 7 + selle ; jeu : cavalier
    -- laissé à 31,00, dragon à 35,81)
    place(1604.5, 1504.5, 30.9)
    climb(4)
    local dC = DBL.Ride.getDragon()
    -- (le cavalier suit la selle, quelques centièmes plus haut selon l'animation)
    assert(dC.z <= 31 + 1e-6 and player.z <= 31.1, string.format("au-dessus de la tour de 29 étages : dragon à z %.2f, "
        .. "cavalier à %.2f (étage 31 au plus)", dC.z, player.z))
    -- une selle déjà plus haut (un dragon à 35,81 d'avant la 0.10.21) : ramenée à l'étage 31 tout de suite
    local dH = place(1604.5, 1504.5, 35.8)
    assert(dH.z <= 31 + 1e-6, string.format("selle à z 35,8 au-dessus de la tour : encore à %.2f", dH.z))
    -- un sauvage de passage à 5 étages, droit sur la tour : par-dessus lui aussi, sans passer l'étage 31
    local w = DBL.newDragon(true)
    w.x, w.y, w.hx, w.hy, w.z, w.cruise, w.ground = 1585.5, 1504.5, 1, 0, 5, 5, 0
    w.ex, w.ey, w.rolled, w.rest = 1700.5, 1504.5, true, false
    DBL.Sim.setState(w, "pass")
    local lowW, highW, tW = 99, 0, 0
    for _ = 1, 900 do
        DBL.Sim.update(w, 0.033, player, DBL.hours())
        tW = tW + 0.033
        if inT(w.x, w.y) then lowW = math.min(lowW, w.z) end
        highW = math.max(highW, w.z)
        if w.x > 1615 or w.state ~= "pass" then break end
    end
    print(string.format("tour de 29 étages : sauvage passé en %.1f (%s) en %.1f s, le plus bas au-dessus d'elle : %.2f, le "
        .. "plus haut : %.2f", w.x, w.state, tW, lowW, highW))
    -- (il monte à 5 étages par seconde : pas de longue attente devant la façade)
    assert(w.x > 1612 and w.state == "pass" and tW < 14, string.format("sauvage arrêté par la tour en %.1f (%s) après %.1f s",
        w.x, w.state, tW))
    assert(lowW >= 30 + DBL.saddleLevels(w) - 0.06 and highW <= 31 + 1e-6, string.format("sauvage dans la tour de 29 "
        .. "étages : z %.2f au-dessus d'elle, %.2f au plus haut", lowW, highW))
    DBL.Sim.removeDragon(w)
    -- un dragon qui se pose sur le toit de la tour (appelé par un dragonnier qui s'y tient) : sa propre case est occupée
    -- à l'étage 29, il y descend quand même (les toits à passer s'arrêtent à 2 cases de sa case)
    local l = DBL.newDragon(true)
    l.x, l.y, l.hx, l.hy, l.z, l.ground = 1596.5, 1504.5, 1, 0, 30.9, 29
    l.lx, l.ly, l.called, l.restUntil = 1604.5, 1504.5, true, DBL.hours() + 1
    DBL.Sim.setState(l, "landing")
    local tL = 0
    while l.state == "landing" and tL < 30 do
        DBL.Sim.update(l, 0.033, player, DBL.hours())
        tL = tL + 0.033
    end
    assert(l.state == "landed" and tL < 8 and math.abs(l.z - (29 + DBL.saddleLevels(l))) < 0.03, string.format("dragon "
        .. "qui se pose sur le toit de la tour de 29 étages : %s en %.1f s, z %.2f", l.state, tL, l.z))
    DBL.Sim.removeDragon(l)
    -- 0.10.23 (relecture du 2026-12-22) : posé et retenu au sol (endurance sous 30 %, ou épuisé), les touches vers la
    -- façade de la tour à 1,4 case : il ne monte plus dessus. Le regard à 1,5 case dans la direction des touches (0.10.21)
    -- comptait la tour comme sous lui : le dragon qui ne peut pas décoller grimpait le long de la façade (z 25,56 en 5 s),
    -- et le serveur gardait la selle annoncée à z 12, le cap tourné vers la tour. Seule la colonne sous la selle compte
    -- (sous le dragon, pour le serveur).
    do
        local m = DBL.Dragon.ofAccount("sp")
        local st = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0, fast = 0, alt = 0, tired = 0 }
        for _, tired in ipairs({ false, true }) do
            local what = tired and "épuisé" or "à 20 % d'endurance"
            local dT = place(1598.6, 1504.5, nil, 1, 0)
            local sad = DBL.saddleLevels(dT)
            dT.z = sad
            DBL.Ride.vx, DBL.Ride.vy = 0, 0
            m.stamina, m.tired = tired and 0 or 0.2, tired
            run(0.3)
            keys[31], keys[32] = true, true            -- vers l'est : la tour à 1,4 case
            local zmax = 0
            for _ = 1, 150 do run(0.033); zmax = math.max(zmax, DBL.Ride.getDragon().z) end
            keys[31], keys[32] = nil, nil
            local dd = DBL.Ride.getDragon()
            print(string.format("dragon %s posé à 1,4 case de la tour, touches vers elle 5 s : z %.2f au plus haut, x %.2f",
                what, zmax, dd.x))
            assert(zmax <= sad + 0.03 and math.abs(dd.x - 1598.6) < 0.05, string.format("dragon %s posé à 1,4 case d'une "
                .. "tour, touches vers elle 5 s : monté à z %.2f (selle %.2f), x %.2f", what, zmax, sad, dd.x))
            -- (encore lancé vers la tour en se posant : l'élan ne compte pas non plus)
            DBL.Ride.vx, DBL.Ride.vy = 3, 0
            local hU, aU = DBL.Ride.clearance(dd, 0, 0, 0, true)
            DBL.Ride.vx, DBL.Ride.vy = 0, 0
            assert(hU == nil and aU == nil, string.format("dragon %s posé à 1,4 case d'une tour, lancé vers elle : la tour "
                .. "comptée sous lui (étage %s, devant %s)", what, tostring(hU), tostring(aU)))
            -- serveur : selle annoncée à z 12, cap vers la tour ou sans cap
            for _, args in ipairs({ { a = 1, b = 0, u = 0, w = 0, g = 0 }, { u = 0, w = 0, g = 0 } }) do
                dT = place(1598.6, 1504.5, nil, 1, 0)
                dT.z, dT.ground = sad, 0
                m.stamina, m.tired = tired and 0 or 0.2, tired
                local _, _, zK = DBL.Server.limitRide(dT, player, 1598.6, 1504.5, 12, args, 0.1, st)
                assert(zK <= sad + 0.03, string.format("serveur, dragon %s posé à 1,4 case d'une tour, selle annoncée à "
                    .. "z 12 %s : gardée à z %.2f (selle %.2f)", what, args.a and "(cap vers la tour)" or "(sans cap)", zK, sad))
            end
        end
        m.stamina, m.tired = 1, false
        -- en forme, au même endroit : il décolle et passe toujours par-dessus la tour (0.10.21, gardé)
        local dF = place(1598.6, 1504.5, nil, 1, 0)
        dF.z = DBL.saddleLevels(dF)
        DBL.Ride.vx, DBL.Ride.vy = 0, 0
        run(0.3)
        keys[31], keys[32] = true, true
        local lowF = 99
        for _ = 1, 900 do
            run(0.033)
            local dd = DBL.Ride.getDragon()
            if inT(dd.x, dd.y) then lowF = math.min(lowF, dd.z) end
            if dd.x > 1612 then break end
        end
        keys[31], keys[32] = nil, nil
        local dG = DBL.Ride.getDragon()
        assert(dG.x > 1612 and lowF >= 30 + DBL.saddleLevels(dG) - 0.06, string.format("dragon en forme posé à 1,4 case de "
            .. "la tour : arrêté en %.1f (le plus bas au-dessus d'elle : %.2f)", dG.x, lowF))
        -- (relecture de la 0.10.23) posé et retenu, encore lancé vers la tour (l'élan d'un atterrissage) : il glissait
        -- jusqu'au-dessus de la façade, puis montait sur le toit (élan de 6 cases/s : z 29,81). Son élan s'arrête devant.
        for _, v0 in ipairs({ 3, 6 }) do
            for _, tired in ipairs({ false, true }) do
                local what = tired and "épuisé" or "à 20 % d'endurance"
                local dS = place(1598.0, 1504.5, nil, 1, 0)
                local sad = DBL.saddleLevels(dS)
                dS.z = sad
                m.stamina, m.tired = tired and 0 or 0.2, tired
                run(0.3)
                DBL.Ride.vx, DBL.Ride.vy = v0, 0
                local zmax, xmax = 0, 0
                for _ = 1, 150 do
                    run(0.033)
                    local dd = DBL.Ride.getDragon()
                    zmax, xmax = math.max(zmax, dd.z), math.max(xmax, dd.x)
                end
                assert(zmax <= sad + 0.03 and xmax < 1599.2, string.format("dragon %s posé à 2 cases d'une tour, lancé "
                    .. "vers elle à %d cases/s : glissé jusqu'en x %.2f (la tour en 1600), monté à z %.2f (selle %.2f)",
                    what, v0, xmax, zmax, sad))
            end
        end
        -- (relecture de la 0.10.23) serveur : une copie à 0,04 étage au-dessus de la selle n'est pas posée chez le cavalier
        -- (marge 0,02), qui monte en volant devant la façade ; avec 0,05 chez le serveur, la copie restait clouée au sol
        -- et finissait 7 étages sous lui
        do
            local st = { ok = 0, stale = 0, jump = 0, rate = 0, bad = 0, sent = 0, fast = 0, alt = 0, tired = 0 }
            local dM = place(1589.5, 1504.5, nil, 1, 0)
            local sad = DBL.saddleLevels(dM)
            m.stamina, m.tired = 0.2, false
            dM.x, dM.y, dM.z, dM.ground = 1589.5, 1504.5, sad + 0.04, 0
            local cx, cz, worst = 1589.5, sad + 0.04, 0
            for _ = 1, 20 do
                cx, cz = cx + 0.7, math.min(30 + sad, cz + 0.5)
                local x, y, z, g = DBL.Server.limitRide(dM, player, cx, 1504.5, cz, { a = 1, b = 0, u = 7, w = 0, g = 0 },
                    0.1, st)
                dM.x, dM.y, dM.z, dM.ground = x, y, z, g
                worst = math.max(worst, cz - z)
            end
            assert(worst < 1, string.format("serveur, endurance 20 %%, copie à la selle + 0,04, cavalier qui monte en volant "
                .. "vers la tour : copie jusqu'à %.2f étages sous lui", worst))
            m.stamina = 1
        end
        place(1590.5, 1504.5, 5, 1, 0)
        run(0.5)
    end
    -- (partie hébergée du 2026-12-22) le long de la façade nord de la tour, au-dessus d'un socle de 3 étages, le dragon
    -- était dessiné avec la case du socle : les étages de la tour au-dessus d'elle passaient par-dessus (dragon noir,
    -- puis invisible, le dragonnier assis dans le vide). La case d'air de son étage, quand elle existe, sert au dessin.
    do
        place(1599.5, 1504.5, 17.81)
        getCell():createNewGridSquare(1599, 1504, 17, true)
        local o3 = opt3D
        opt3D = true
        step(0.033)
        opt3D = o3
        local sqz
        for _, c in ipairs(frameCalls) do if c.sqz ~= nil then sqz = c.sqz end end
        assert(sqz == 17, "dragon le long d'une tour, case d'air à son étage (17) : dessiné avec la case de l'étage "
            .. tostring(sqz) .. " (les étages au-dessus d'elle le cachent)")
        -- une case d'air que le jeu n'éclaire pas (lumière 0,00, vu en jeu le même jour) : dragon noir avec elle ; la
        -- case du sol sous lui reste prise
        square(1599, 1504, 17).light = 0
        opt3D = true
        step(0.033)
        opt3D = o3
        sqz = nil
        for _, c in ipairs(frameCalls) do if c.sqz ~= nil then sqz = c.sqz end end
        assert(sqz == 0, "dragon le long d'une tour, case d'air pas éclairée à son étage : dessiné avec la case de "
            .. "l'étage " .. tostring(sqz) .. " (noir)")
        -- (vu en jeu le même jour, par le second joueur) un sauvage au-dessus de cases que ce joueur n'a jamais vues :
        -- toute sa colonne est à 0,00 ; il est dessiné avec la case du joueur (éclairée), pas tout noir
        square(1599, 1504, 17).light = 1
        local w = DBL.newDragon(true)
        w.x, w.y, w.z, w.hx, w.hy = 1597.5, 1504.5, 9.81, 1, 0
        DBL.Sim.setState(w, "pass")
        getCell():createNewGridSquare(1597, 1504, 9, true)
        square(1597, 1504, 9).light = 0
        square(1597, 1504, 0).light = 0
        local mine = DBL.Ride.getDragon()
        local st = mine.state
        local function wildSqz()
            mine.state = "away"                              -- seul le sauvage est dessiné
            frameCalls = {}
            opt3D = true
            fire("RenderOpaqueObjectsInWorld", 0, 1599, 1504, 17, square(1599, 1504, 17))
            opt3D = o3
            mine.state = st
            local z
            for _, c in ipairs(frameCalls) do if c.sqz ~= nil then z = c.sqz end end
            return #frameCalls, z
        end
        local n
        n, sqz = wildSqz()
        assert(n == 1 and sqz == 17, string.format("sauvage au-dessus de cases jamais vues (lumière 0) : %d dessin(s), "
            .. "case de l'étage %s (attendu : la case du joueur, à l'étage 17 ; sinon il est noir)", n, tostring(sqz)))
        -- le sol sous lui éclairé : c'est lui qui sert (la case du joueur n'est qu'un secours)
        square(1597, 1504, 0).light = 1
        n, sqz = wildSqz()
        assert(n == 1 and sqz == 0, string.format("sauvage au-dessus d'un sol éclairé (case d'air pas éclairée) : "
            .. "dessiné avec la case de l'étage %s, pas celle du sol", tostring(sqz)))
        DBL.Sim.removeDragon(w)
        -- (0.10.19, gardé) au-dessus du toit de la tour, toit et air de son étage pas éclairés ici (jamais vus), une
        -- pièce de l'étage 7 éclairée : la lumière ne vient jamais d'une pièce de la tour (la recherche du sol monte
        -- jusqu'à l'étage 31 ; bornée à l'étage 7, elle prenait cette pièce pour le sol)
        local w2 = DBL.newDragon(true)
        w2.x, w2.y, w2.z, w2.hx, w2.hy = 1604.5, 1504.5, 30.81, 1, 0
        DBL.Sim.setState(w2, "pass")
        square(1604, 1504, 29).light, square(1604, 1504, 30).light = 0, 0
        square(1604, 1504, 7).light = 1
        -- (14 étages au-dessus du joueur, il est hors de l'écran : la case est demandée directement)
        local sq2 = DBL.Render.lightSquare(w2)
        sqz = sq2 and sq2:getZ()
        assert(sqz == 17, string.format("sauvage au-dessus du toit de la tour, toit pas éclairé ici : éclairé par la "
            .. "case de l'étage %s (attendu : la case du joueur, à l'étage 17 ; pas une pièce de la tour)",
            tostring(sqz)))
        DBL.Sim.removeDragon(w2)
        square(1604, 1504, 29).light, square(1604, 1504, 30).light, square(1604, 1504, 7).light = nil, nil, nil
        square(1597, 1504, 0).light = nil
        squares[sqKey(1597, 1504, 9)], created[sqKey(1597, 1504, 9)] = nil, nil
        squares[sqKey(1599, 1504, 17)], created[sqKey(1599, 1504, 17)] = nil, nil
    end
    for x = 1600, 1609 do for y = 1500, 1509 do for z = 1, 29 do squares[sqKey(x, y, z)] = nil end end end
end
-- 0.10.23 (relecture du 2026-12-22) : la fenêtre de rattrapage après une image lente du serveur (0.10.21)
do
    local S = DBL.Server
    local m = DBL.Dragon.ofAccount("sp")
    m.stamina, m.tired = 1, false
    local d = DBL.Ride.getDragon()
    local q = 900000
    local function send(x, y, z, u)
        q = q + 1
        S.handle("ride", player, { i = d.id, q = q, x = x, y = y, z = z or 5, a = 1, b = 0, u = u or 0, w = 0, m = "fly",
                                    f = 1, g = 0 })
    end
    -- 1) un jeu modifié qui inonde le serveur (100 messages/s) gardait la fenêtre ouverte : chaque message jeté par le
    -- seau de jetons repoussait sa fermeture, jusqu'à 8 s ; des bonds de 196 cases d'un message à l'autre étaient pris
    -- pendant 7 s. Plus de 12 messages par seconde depuis la position notée (+ 15) : elle se ferme.
    local function flood(periodMs)
        d.x, d.y, d.z = 2000.5, 2000.5, 5
        clockMs = clockMs + 100; S.onTick(); send(2000.5, 2000.5)
        local ax, ay = d.x, d.y
        clockMs = clockMs + 1000; S.onTick()          -- une image lente (1 s)
        local t0 = clockMs
        local lastX, lastY = d.x, d.y
        local early, late, sign = 0, 0, 1
        while clockMs - t0 < 7000 do
            clockMs = clockMs + periodMs
            if (clockMs - t0) % 100 == 0 then S.onTick() end
            local el = (clockMs - t0 + 1100) / 1000
            local R = 0.9 * math.min(15 * el + 2, S.maxSpeed(DBL.Skill.tier(player), d) * 1.25 * el + 1.5)
            send(ax + sign * R, ay)
            if d.x ~= lastX then
                local hop = DBL.dist2(lastX, lastY, d.x, d.y)
                if clockMs - t0 > 1500 then late = math.max(late, hop) else early = math.max(early, hop) end
                lastX, lastY = d.x, d.y
                sign = -sign
            end
        end
        return early, late
    end
    local e1, l1 = flood(100)
    local e2, l2 = flood(10)
    print(string.format("fenêtre de rattrapage : plus grand bond pris %.1f cases (puis %.1f après 1,5 s) à 10 messages/s, "
        .. "%.1f (puis %.1f) à 100 messages/s", e1, l1, e2, l2))
    assert(e1 > 20, string.format("fenêtre de rattrapage : un bond de %.1f cases au plus juste après l'image lente (la "
        .. "position notée ne sert plus)", e1))
    assert(l1 < 10 and l2 < 10, string.format("fenêtre de rattrapage encore ouverte 1,5 s après l'image lente : bonds de "
        .. "%.1f cases (10 messages/s) et %.1f cases (100 messages/s) pris", l1, l2))
    -- 2) pendant la fenêtre, le plafond et la descente minimale se comptaient sur le temps écoulé depuis la position notée
    -- au gel (from.el), pas depuis le dernier message accepté : 1 s après une image lente de 1 s, un cavalier qui descend
    -- de z 25 (au-dessus du plafond de son palier, ou épuisé) avait sa copie du serveur 13 étages plus bas que lui
    local function descent(withStall, tired)
        d.x, d.y, d.z, d.ground = 3000.5, 3000.5, 25, 0
        m.tired, m.stamina = tired, tired and 0 or 1
        local cz, cx = 25, 3000.5
        clockMs = clockMs + 100; S.onTick(); send(cx, 3000.5, cz, 5)
        if withStall then clockMs = clockMs + 1000; S.onTick(); cx = cx + 5; cz = cz - 1.8 end
        local worst = 0
        for _ = 1, 30 do                      -- 3 s, un message toutes les 100 ms, descente à 1,8 étage/s
            clockMs = clockMs + 100; S.onTick()
            cx, cz = cx + 0.5, cz - 0.18
            send(cx, 3000.5, cz, 5)
            worst = math.max(worst, cz - d.z)
        end
        return worst, cz - d.z
    end
    for _, tired in ipairs({ false, true }) do
        local w0 = descent(false, tired)
        local w1, end1 = descent(true, tired)
        print(string.format("descente %s : copie du serveur au plus %.2f étages sous le cavalier sans gel, %.2f après une "
            .. "image lente de 1 s (%.2f à la fin)", tired and "épuisé" or "au-dessus du plafond", w0, w1, end1))
        assert(w1 <= w0 + 0.3 and math.abs(end1) < 0.1, string.format("descente %s après une image lente de 1 s : copie du "
            .. "serveur jusqu'à %.2f étages sous le cavalier (%.2f sans gel), %.2f à la fin", tired and "épuisé" or
            "au-dessus du plafond", w1, w0, end1))
    end
    m.stamina, m.tired = 1, false
    -- 3) la position notée au gel ne sert pas au cavalier suivant : descendu puis remonté pendant la fenêtre, un message
    -- à 40 cases n'est pas pris d'un coup
    d.x, d.y, d.z, d.ground = 2500.5, 2500.5, 5, 0
    clockMs = clockMs + 100; S.onTick(); send(2500.5, 2500.5)
    clockMs = clockMs + 1000; S.onTick()          -- une image lente (1 s)
    clockMs = clockMs + 1500; S.onTick()
    S.seatChanged(d)
    clockMs = clockMs + 100; S.onTick(); send(2540.5, 2500.5)
    local hop = DBL.dist2(2500.5, 2500.5, d.x, d.y)
    assert(hop < 10, string.format("nouveau cavalier pendant la fenêtre de rattrapage : bond de %.1f cases pris d'un coup "
        .. "(la position notée au gel servait encore)", hop))
    -- 4) (relecture de la 0.10.23) un passager qui descend juste après une image lente de 3 s ne ferme pas la fenêtre au
    -- cavalier, qui reste le même : sa copie rattrapait par bonds rabotés (20,8 cases de retard 0,5 s après)
    local function queue(withSeat)
        d.x, d.y, d.z, d.ground = 5000.5, 5000.5, 5, 0
        local cx = 5000.5
        clockMs = clockMs + 100; S.onTick(); send(cx, 5000.5)
        cx = cx + 36                                -- 3 s de vol à 12 cases/s pendant l'image lente
        clockMs = clockMs + 3000; S.onTick()
        if withSeat then d.p, d.pn = 77, "passager"; S.releasePassenger(d, "banc") end
        local lag = 0
        for _ = 1, 5 do
            clockMs = clockMs + 100; S.onTick()
            cx = cx + 1.2
            send(cx, 5000.5)
            lag = cx - d.x
        end
        return lag
    end
    local lag0, lag1 = queue(false), queue(true)
    print(string.format("image lente de 3 s : copie du serveur %.1f cases derrière le cavalier 0,5 s après, %.1f quand "
        .. "un passager descend à la reprise", lag0, lag1))
    assert(lag1 < lag0 + 2, string.format("passager descendu juste après une image lente : copie du serveur %.1f cases "
        .. "derrière le cavalier 0,5 s après (%.1f sans lui)", lag1, lag0))
end
-- au-dessus d'un toit en pente (le bâtiment du banc : sol à l'étage 1, toit à l'étage 2, rien de plat dessus) : compté
-- depuis le haut du toit, l'étage 3
local gJ, fJ = DBL.jumpGround(122.5, 102.5, 8), DBL.floorZ(122.5, 102.5, 8)
assert(gJ == 3 and fJ == 1, string.format("sol d'un saut au-dessus d'un toit en pente : étage %s (sol %s)", tostring(gJ),
    tostring(fJ)))
player.getWornItems, getActivatedMods = nil, nil
place(1190.5, 1262.5, 1)
landDismount()
-- à la montée : la marque retirée, l'endroit sec repart d'ici (pas d'un vol d'avant, à des kilomètres)
player.x, player.y, player.z = 1190.5, 1262.5, 0
mdk.DBL_ashore = true
DBL.Ride.lastDry = { x = 5000.5, y = 5000.5 }
local mx, my = player.x, player.y
DBL.Ride.ashore = { x = 5000.5, y = 5000.5, z = 0, at = 1e15, lx = mx, ly = my }     -- (bond jamais dû avant la montée)
remount()
assert(mdk.DBL_ashore == nil, "monté en selle : marque DBL_ashore restée")
assert(DBL.Ride.ashore == nil, "monté en selle : marche vers une rive lointaine gardée")
assert(DBL.Ride.lastDry and DBL.dist2(DBL.Ride.lastDry.x, DBL.Ride.lastDry.y, mx, my) < 12, string.format("monté en "
    .. "selle : endroit sec d'un vol d'avant gardé (%s)", DBL.Ride.lastDry and (DBL.Ride.lastDry.x .. "," .. DBL.Ride.lastDry.y) or "nil"))
landDismount()
player.x, player.y, player.z = 689.5, 726.5, 0
end)()

-- ---------------------------------------------------------------- situations (0.10.24)
-- Relecture du 2026-12-26 : ce qu'aucun essai ne déroulait. Bâtiment du banc : x 120 à 126, y 100 à 106, étage 1.
;(function()
local Sim, Ride, Fire = DBL.Sim, DBL.Ride, DBL.Fire
local function mine() for _, d in ipairs(DBL.dragons()) do if Sim.isOwner(player, d) then return d end end end
local function at(x, y, z) player.x, player.y, player.z = x, y, z end
local function nest(d) d.state = "away"; d.r, d.rn, d.p, d.pn, d.lx, d.ly = nil, nil, nil, nil, nil, nil; d.x, d.y = d.homeX, d.homeY end
local function hush(z, sec)      -- le banc fait tomber de 0,3 par image : on tient le joueur à cet étage
    for _ = 1, math.floor(sec / 0.034) do
        if z > 0 then player.z = z + 0.3 end
        step(0.034)
        player.z = z
    end
end
local d = mine()
d.hunger, d.stress, d.fled, d.tired, d.stamina = 0, 0, nil, false, 1
-- 1) appelé dehors, le dragonnier entre à l'étage, au rez-de-chaussée ou au sous-sol : le dragon se pose dehors, au sol
for _, z in ipairs({ 1, 0, -1 }) do
    nest(d)
    at(117.5, 102.5, 0); run(0.5)
    assert(Sim.call(player, d), "situations : appel refusé dehors")
    run(1.5)
    at(121.5, 102.5, z)
    local t = 0
    while d.state ~= "landed" and t < 40 do hush(z, 0.2); t = t + 0.2 end
    local inside = d.x >= 120 and d.x < 126 and d.y >= 100 and d.y < 106
    assert(d.state == "landed" and d.ground == 0 and not inside, string.format("dragonnier entré à l'étage %d : dragon %s "
        .. "en %.1f,%.1f, étage %s, dans le bâtiment : %s", z, d.state, d.x, d.y, tostring(d.ground), tostring(inside)))
    at(d.x + 1, d.y, 0)
    assert(Sim.canMount(player, d), "ressorti au pied du dragon : pas montable (étage " .. z .. ")")
end
-- parti loin sous un toit : un autre endroit dehors, plus près
at(160.5, 160.5, 0)
local near = { lx = 100.5, ly = 100.5, ground = 0 }
at(121.5, 102.5, 1)
local kx, ky, kz = Sim.callSpot(player, near)
assert(kx == 100.5 and ky == 100.5 and kz == 0, "à l'abri, tout près : l'endroit choisi dehors n'est pas gardé")
near.lx, near.ly = 400.5, 400.5
kx, ky, kz = Sim.callSpot(player, near)
assert(kx and kz == 0 and DBL.dist2(kx, ky, 121.5, 102.5) < 20 and not (kx >= 120 and kx < 126 and ky >= 100 and ky < 106),
    "à l'abri, à 400 cases de l'endroit choisi : pas de nouvel endroit dehors")
-- 0.10.26 : rien où se poser (parachute au milieu d'un large fleuve) : cherché tout de suite, puis une fois par seconde
do
    nest(d)
    at(103.5, 100.5, 7.1)
    d.state, d.x, d.y, d.z = "pass", 98, 97, 6.8
    local spot, n = Sim.callSpot, 0
    Sim.callSpot = function() n = n + 1; return nil end
    assert(Sim.call(player, d), "situations : appel refusé en l'air (fleuve)")
    Sim.update(d, 1 / 30, player, DBL.hours())
    assert(n == 1, "endroit pas cherché dès l'appel (" .. n .. ")")
    for _ = 1, 75 do Sim.update(d, 1 / 30, player, DBL.hours()) end
    Sim.callSpot = spot
    assert(d.state == "called" and n >= 3 and n <= 4, "2,5 s sans endroit où se poser : " .. n .. " recherches (3 attendues)")
end
-- 2) appelé pendant une descente en parachute (z 7,1), dragon encore tout près : il se pose au sol, pas en plein ciel
nest(d)
at(103.5, 100.5, 7.1)
d.state, d.x, d.y, d.z = "pass", 98, 97, 6.8
assert(Sim.call(player, d), "situations : appel refusé en l'air")
hush(7.1, 0.3)
local t = 0
while d.state ~= "landed" and t < 40 do hush(math.max(0, 7.1 - t * 0.6), 0.2); t = t + 0.2 end
assert(d.state == "landed" and d.ground == 0 and d.z < 1.5, string.format("appelé en parachute : dragon posé à z %.2f, "
    .. "étage %s (le sol est à 0)", d.z, tostring(d.ground)))
-- 3) posé à un autre étage que le sol sous le dragonnier : il peut le rappeler ; au même étage, « déjà là »
at(110.5, 90.5, 0)
d.state, d.x, d.y, d.ground, d.z = "landed", 112.5, 90.5, 7, 7.76
assert(Sim.call(player, d), "dragon posé 7 étages au-dessus : rappel refusé")
d.state, d.x, d.y, d.ground, d.z = "landed", 112.5, 90.5, 0, 0.76
assert(not Sim.call(player, d), "dragon posé à côté, au même étage : rappelé")
-- ... et par la touche d'action et le menu, même juste au-dessus (la touche voulait le monter : « Approche-toi »)
local function offers(name)
    local ctx, seen = ISContextMenu.getNew(ISContextMenu), false
    fire("OnFillWorldObjectContextMenu", 0, ctx, {}, false)
    for _, o in ipairs(ctx.opts) do if o.text == getText(name) and not o.notAvailable then seen = true end end
    return seen
end
run(11)                          -- le délai entre deux appels
at(110.5, 90.5, 0)
nest(d)
d.state, d.x, d.y, d.ground, d.z = "landed", 111.5, 90.5, 0, 0.76
run(0.1)
assert(not offers("ContextMenu_DBL_Call") and offers("ContextMenu_DBL_Mount"), "dragon posé à côté : le menu propose de l'appeler")
d.ground, d.z = 2, 2.76
run(0.1)
assert(offers("ContextMenu_DBL_Call"), "dragon posé deux étages au-dessus : pas d'appel dans le menu")
press(Keyboard.KEY_LEFT)
run(0.1)
assert(d.state ~= "landed", "dragon posé deux étages au-dessus : la touche ne l'appelle pas")
local t = 0
while d.state ~= "landed" and t < 40 do run(0.2); t = t + 0.2 end
assert(d.state == "landed" and d.ground == 0 and Sim.canMount(player, d), "rappelé du toit : pas posé à côté du dragonnier")
-- 3 bis) 0.10.25 : sous une voile encore ouverte, pas de montée (selle ni passager) avant d'avoir touché le sol
;(function()
    local open = true
    KnoxParachute = { wearsOpen = function() return open end }
    local ok, why = Sim.canMount(player, d)
    assert(not ok and why == "IGUI_DBL_TooFar", "voile ouverte : monté en selle")
    local st, r, z = d.state, d.r, d.z
    d.state, d.r, d.p, d.z = "mounted", "autre", nil, d.ground + DBL.saddleLevels(d)
    local allowed = Sim.passengerAllowed
    Sim.passengerAllowed = function() return true end
    ok, why = Sim.canBoard(player, d)
    assert(not ok and why == "IGUI_DBL_TooFar", "voile ouverte : monté derrière (" .. tostring(why) .. ")")
    open = false
    ok, why = Sim.canBoard(player, d)
    assert(ok, "voile fermée : place du passager refusée (" .. tostring(why) .. ")")
    Sim.passengerAllowed = allowed
    d.state, d.r, d.z = st, r, z
    assert(Sim.canMount(player, d), "voile fermée : selle refusée")
    KnoxParachute = {}          -- une version sans cette fonction : comme sans le mod
    assert(Sim.canMount(player, d), "Knox Parachute sans wearsOpen : selle refusée")
    KnoxParachute = nil
end)()
-- 4) cavalier parti, le dragon pose son passager : le cavalier revenu ne l'emporte pas
d.state, d.x, d.y, d.z, d.ground, d.hx, d.hy, d.p, d.pn, d.r = "mounted", 900.5, 900.5, 14, 0, 1, 0, 7, "Bob", nil
Sim.landWithPassenger(d)
at(110.5, 90.5, 0)
local ok, why = Sim.call(player, d)
assert(not ok and why == "IGUI_DBL_DropsPassenger" and d.x == 900.5, "dragon qui pose un passager : rappelé avec lui à bord")
-- 5) solo, après un plantage : personnage et monde sauvés à des moments différents
local mdp = player:getModData()
local function reload(x, y, z, mounted)
    Ride.dragonId, player.vars, player.sit, player.ign, player.block, player.noclip = nil, {}, false, false, false, false
    at(x, y, z)
    mdp.DBL_mounted = mounted
    fire("OnCreatePlayer", 0, player)
end
nest(d)
d.state, d.r, d.rn, d.x, d.y, d.z = "mounted", DBL.netId(player), "x", 103.5, 100.5, 7.76
reload(140.5, 130.5, 0, nil)
assert(d.state == "takeoff" and d.r == nil and not Ride.isMounted(), "monde : dragon monté par personne après un "
    .. "plantage, jamais libéré (" .. d.state .. ")")
for _, c in ipairs({ { "away", 2100.5 }, { "landed", 301.5 }, { "mounted", 400.5 } }) do
    nest(d)
    d.state, d.x, d.y, d.z = c[1], c[2], 300.5, c[1] == "mounted" and 7.76 or 0
    reload(300.5, 300.5, 7.7, d.id)
    run(0.5)
    assert(not Ride.isMounted() and player.x == 300.5 and player.z == 0 and mdp.DBL_mounted == nil, string.format(
        "personnage sauvé en selle, dragon %s à %.0f cases : en selle %s, en %.1f, z %.2f", c[1], c[2] - 300.5,
        tostring(Ride.isMounted()), player.x, player.z))
    assert(d.state ~= "mounted", "dragon monté trop loin du personnage : resté monté par personne")
end
reload(300.5, 300.5, 7.7, 99999)
step(0.034)
assert(player.z == 0 and mdp.DBL_mounted == nil, string.format("dragon inconnu du monde : chute depuis z %.2f", player.z))
-- la reprise normale : toujours en selle
nest(d)
d.state, d.r, d.x, d.y, d.z = "mounted", DBL.netId(player), 300.5, 300.5, 7.76
reload(300.5, 300.5, 7.7, d.id)
assert(Ride.isMounted() and d.state == "mounted", "partie sauvée en vol : plus en selle au chargement")
-- 5 ter) (0.10.26) mort en vol : le jeu ne fait pas tomber un mort et crée son corps là où il est ; posé au sol à la première
-- image, au sec au-dessus d'un lac ; le passager aussi
-- c[4] : le jeu annonce la mort (OnPlayerDeath) avant OnTick, dans la même image ; l'autre ordre doit marcher aussi
for _, c in ipairs({ { 300.5, 300.5, false }, { 720.5, 720.5, false }, { 300.5, 300.5, true }, { 720.5, 720.5, true },
    { 300.5, 300.5, false, true }, { 720.5, 720.5, false, true }, { 300.5, 300.5, true, true }, { 720.5, 720.5, true, true } }) do
    nest(d)
    d.state, d.r, d.p, d.x, d.y, d.z = "mounted", DBL.netId(player), nil, c[1], c[2], 7.76
    reload(c[1], c[2], 7.7, d.id)
    if c[3] then
        Ride.dragonId, Ride.passengerOf, d.r, d.p = nil, d.id, nil, DBL.netId(player)
    end
    player.dead = true
    if c[4] then fire("OnPlayerDeath", player) end
    step(0.034)
    assert(player.z == 0 and not DBL.Sim.isWater(player.x, player.y), string.format("mort en vol (%s, %.0f) : le corps "
        .. "reste en %.1f,%.1f, étage %.2f", c[3] and "passager" or "dragonnier", c[1], player.x, player.y, player.z))
    if c[1] == 300.5 then assert(DBL.dist2(player.x, player.y, 300.5, 300.5) < 1, "mort en vol : corps pas à la verticale (" .. player.x .. ")") end
    if not c[4] then fire("OnPlayerDeath", player) end
    assert(not Ride.dragonId and not Ride.passengerOf, "mort en vol : encore en selle")
    player.dead, player.ign, player.block, player.noclip, player.sit = false, false, false, false, false
    mdp.DBL_mounted, mdp.DBL_passenger = nil, nil
end
nest(d)
d.state, d.r, d.p, d.x, d.y, d.z = "mounted", DBL.netId(player), nil, 300.5, 300.5, 7.76
reload(300.5, 300.5, 7.7, d.id)
-- 5 bis) (0.10.26) téléporté en selle, en vol puis dragon posé : il reste où on l'a mis, au sol, et le dragon repart
for _, z in ipairs({ 7.76, DBL.saddleLevels(d) }) do
    nest(d)
    d.state, d.r, d.x, d.y, d.z, d.ground = "mounted", DBL.netId(player), 300.5, 300.5, z, 0
    reload(300.5, 300.5, z, d.id)
    run(0.5)
    assert(Ride.isMounted(), "téléporté : pas en selle avant")
    at(600.5, 640.5, 0)
    step(0.034)
    assert(not Ride.isMounted() and player.x == 600.5 and player.y == 640.5, string.format("téléporté de la selle : remis en "
        .. "%.1f,%.1f, en selle %s", player.x, player.y, tostring(Ride.isMounted())))
    run(2)
    assert(DBL.dist2(player.x, player.y, 600.5, 640.5) < 1 and player.z == 0 and not player.noclip and not player.block
        and mdp.DBL_mounted == nil, string.format("téléporté de la selle : à %.1f,%.1f,%.2f, commandes coupées %s", player.x,
        player.y, player.z, tostring(player.block)))
    assert(d.r == nil and d.state ~= "mounted", "téléporté de la selle : dragon monté par personne (" .. d.state .. ")")
end
nest(d)
d.state, d.r, d.x, d.y, d.z = "mounted", DBL.netId(player), 300.5, 300.5, 7.76
reload(300.5, 300.5, 7.7, d.id)
-- 6) endormi en selle : les touches ne pilotent plus
local asleep = player.isAsleep
player.isAsleep = function() return true end
local x0, y0, z0 = d.x, d.y, d.z
keys[17], keys[200] = true, true; run(2); keys[17], keys[200] = nil, nil
player.isAsleep = asleep
-- (au-dessus du plafond de son palier, il descend tout seul : seule une montée compte)
assert(DBL.dist2(x0, y0, d.x, d.y) < 0.5 and d.z < z0 + 0.2, string.format("endormi, touches tenues : %.1f "
    .. "cases, %.1f étages", DBL.dist2(x0, y0, d.x, d.y), d.z - z0))
-- 7) option « vitesse de vol » à 3 : la course coûte toujours le double
local fs, xp = SandboxVars.DragonBloodline.FlightSpeed, player.xp
SandboxVars.DragonBloodline.FlightSpeed = 3
setLevel(player, 10)                 -- palier 10, en course : 41,5 cases/s
local cost = {}
for i, sprint in ipairs({ false, true }) do
    keys[17] = true; keys[42] = sprint or nil; run(2)
    d.stamina = 1; run(2); cost[i] = 1 - d.stamina
    keys[17], keys[42] = nil, nil
end
SandboxVars.DragonBloodline.FlightSpeed, player.xp = fs, xp
assert(cost[2] > cost[1] * 1.6, string.format("vitesse de vol 3 : course %.4f, vol normal %.4f", cost[2], cost[1]))
-- 8) petit feu du souffle : éteint avant que sa case ne se décharge (35 cases), pas avant
Ride.dragonId, player.sit, player.ign, player.block, player.noclip, mdp.DBL_mounted = nil, false, false, false, false, nil
nest(d)
at(140.5, 145.5, 0)
local sq = square(140, 140, 0)
local f = IsoFire.new(getCell(), sq)
f:getModData().DBL_fire = true; sq:AddTileObject(f)
local st = DBL.store()
st.groundFires = { { x = 140, y = 140, z = 0 } }
Fire.groundFires = { { x = 140, y = 140, z = 0, obj = f, t = 0, life = 60, stage = 2 } }
local fires = firesInWorld()
at(140.5, 172.5, 0); run(0.3)
assert(firesInWorld() == fires, "petit feu éteint à 32 cases")
at(140.5, 177.5, 0); run(0.3)
assert(firesInWorld() == fires - 1 and #st.groundFires == 0, "petit feu resté allumé à 37 cases : sa case va se décharger")
-- 9) serveur : posé dans l'abri d'un autre joueur, option « intrus interdits » : mis à pied au bout de 3 contrôles (un par
-- seconde), pas avant ; ni en vol au-dessus, ni quand il y est admis
local S, allowed = DBL.Server, false
SafeHouse = { isSafehouseAllowTrepass = function() return allowed end }
local function seated(z)
    if d.r ~= nil then S.riderLost(d, "banc") end
    nest(d)
    at(300.5, 300.5, z)
    d.state, d.r, d.rn, d.x, d.y, d.z, d.ground = "mounted", DBL.netId(player), DBL.userName(player), 300.5, 300.5, z, 0
    S.seatChanged(d)          -- un cavalier tout neuf : le délai sans message de vol repart
end
local function checks(n) for _ = 1, n do S.checkSeats() end return d.r ~= nil end
seated(DBL.saddleLevels(d))
assert(checks(2), "abri d'un autre : mis à pied avant 3 s")
assert(not checks(1) and d.state == "takeoff", "posé dans l'abri d'un autre : resté en selle (" .. d.state .. ")")
seated(5)
assert(checks(5), "survol de l'abri d'un autre : mis à pied")
allowed = true
seated(DBL.saddleLevels(d))
assert(checks(5), "abri où il est admis : mis à pied")
SafeHouse = nil
S.riderLost(d, "banc")
nest(d)
-- 10) (0.10.26) blessé endormi : réveillé (le jeu ne le fait que sous 10 de santé) ; assis sur un banc ou couché : pas de
-- renversement, qui se jouerait en se levant ; debout : renversé comme avant
at(300.5, 300.5, 0)
player.sit = false
local function clawed(asleep, on)
    player.sleeping, player.woken, player.furniture, player.bump = asleep, 0, on, nil
    DBL.NetClient.handle("struck", { i = d.id, k = "claw", p = { "Hand_L" } })
    return player.woken, player.bump
end
local w0, b0 = clawed(true, nil)
assert(w0 == 1 and not player.sleeping and b0 == "stagger", "griffé en dormant par terre : pas réveillé")
for _, on in ipairs({ "chair", "bed" }) do
    w0, b0 = clawed(on == "bed", on)
    assert(w0 == (on == "bed" and 1 or 0) and b0 == nil, "griffé, " .. on .. " : réveils " .. w0 .. ", renversement " .. tostring(b0))
end
w0, b0 = clawed(false, nil)
assert(w0 == 0 and b0 == "stagger", "griffé debout : pas renversé, ou réveillé sans dormir")
-- ... de même au sport, à la corde, avec un animal, ou sous une voile ; à la pêche, elle s'arrête et il tombe aussitôt
for _, state in ipairs({ "fitness", "climbrope", "climbLadderDown", "petanimal", "milkanimal", "shearanimal", "falling" }) do
    player.doing = state
    w0, b0 = clawed(false, nil)
    assert(b0 == nil, "griffé, " .. state .. " : renversement en attente, il tombera plus tard")
end
player.doing = "fishing"
w0, b0 = clawed(false, nil)
assert(b0 == "stagger" and player.doing == nil, "griffé en pêchant : pêche pas arrêtée, ou pas renversé")
-- on pêche aussi assis par terre (état « fishing ») : la pêche finie, il est toujours assis ; en voiture, pas de chute non plus
for _, how in ipairs({ "ground", "car" }) do
    local drive = player.getVehicle
    player.doing, player.sit = how ~= "car" and "fishing" or nil, how == "ground"
    if how == "car" then player.getVehicle = function() return {} end end
    w0, b0 = clawed(false, nil)
    assert(b0 == nil and player.doing == nil, "griffé, " .. how .. " : renversement en attente, il tombera en se levant")
    player.getVehicle, player.sit = drive, false
end
player.doing = "draggingbody-legsend-onback"
w0, b0 = clawed(false, nil)
assert(b0 == "stagger", "griffé en traînant un corps : pas renversé")
player.doing = nil
KnoxParachute = { wearsOpen = function() return true end }
w0, b0 = clawed(false, nil)
KnoxParachute = nil
assert(b0 == nil, "griffé sous sa voile : renversé en plein ciel")
player.vars.BumpDone, player.vars.BumpFall, player.vars.BumpFallType, player.bump = nil, nil, nil, nil
-- 11) (0.10.26) monter depuis un banc ou un lit : il se lève, puis prend la pose de selle
for _, on in ipairs({ "chair", "bed" }) do
    d.x, d.y, d.z, d.state, d.r, d.called, d.ground = 302.5, 300.5, 0, "landed", nil, true, 0
    at(300.5, 300.5, 0)
    player.furniture = on
    DBL.Server.handle("mount", player, { i = d.id })
    assert(Ride.isMounted(), on .. " : pas monté")
    run(2)
    assert(player.sit and player.furniture == nil and player.vars.DBL_Riding == true, on .. " : resté sur son meuble en selle")
    DBL.Server.riderLost(d, "banc")
    Ride.dragonId, player.sit, player.ign, player.block, player.noclip, mdp.DBL_mounted = nil, false, false, false, false, nil
    nest(d)
end
-- 12) (0.10.26) monter en traînant un corps : refusé, avec le texte du jeu, devant comme derrière ; corps pris entre la
-- demande et la réponse : lâché, puis en selle. Monter en pêchant : la pêche s'arrête
d.x, d.y, d.z, d.state, d.r, d.called, d.ground = 302.5, 300.5, 0, "landed", nil, true, 0
at(300.5, 300.5, 0)
player.doing = "draggingbody-legsend-onback"
local okM, whyM = DBL.Sim.canMount(player, d)
assert(not okM and whyM == "IGUI_CantDoWhileDragging", "monter en traînant un corps : " .. tostring(whyM))
local allowed0 = DBL.Sim.passengerAllowed
DBL.Sim.passengerAllowed = function() return true end
d.state, d.r = "mounted", 4242                          -- un autre joueur tient les rênes
okM, whyM = DBL.Sim.canBoard(player, d)
DBL.Sim.passengerAllowed = allowed0
assert(not okM and whyM == "IGUI_CantDoWhileDragging", "monter derrière en traînant un corps : " .. tostring(whyM))
player.doing = nil
-- (0.10.26) à cheval (Horse Mod, variable HorseRiding) : ni devant, ni derrière ; une selle déjà accordée est refusée
player.vars.HorseRiding = true
DBL.Sim.passengerAllowed = function() return true end
okM, whyM = DBL.Sim.canBoard(player, d)
DBL.Sim.passengerAllowed = allowed0
assert(not okM and whyM == "IGUI_DBL_OnHorse", "monter derrière à cheval : " .. tostring(whyM))
d.state, d.r = "landed", nil
okM, whyM = DBL.Sim.canMount(player, d)
assert(not okM and whyM == "IGUI_DBL_OnHorse", "monter à cheval : " .. tostring(whyM))
d.state, d.r = "mounted", DBL.netId(player)
Ride.onSeat(d)
assert(Ride.dragonId == nil, "à cheval, selle accordée par le serveur : en selle sur les deux")
d.state, d.r = "landed", nil
player.vars.HorseRiding = nil
assert(DBL.Sim.canMount(player, d), "descendu de cheval : selle refusée")
-- (0.10.26) option d'un menu resté ouvert, cliquée une fois descendu : rien (« dragon disparu » le menait au sol)
do
    local x, y, z, said = player.x, player.y, player.z, #halos
    assert(Ride.leave(player) == false and Ride.dismount(player) == false, "vieux menu : descendre d'un dragon qu'on ne monte plus")
    assert(player.x == x and player.y == y and player.z == z and #halos == said, "vieux menu : le joueur a bougé, ou « descendu »")
end
for _, state in ipairs({ "draggingbody-legsend-onback", "fishing" }) do
    d.x, d.y, d.z, d.state, d.r, d.called, d.ground = 302.5, 300.5, 0, "landed", nil, true, 0
    at(300.5, 300.5, 0)
    player.doing, player.vars.FishingFinished = nil, nil
    local canMount = DBL.Sim.canMount
    DBL.Sim.canMount = function() return true end       -- le serveur a dit oui juste avant
    player.doing = state
    DBL.Server.handle("mount", player, { i = d.id })
    DBL.Sim.canMount = canMount
    assert(Ride.isMounted(), state .. " : pas monté")
    run(2.5)
    assert(player.sit and player.doing == nil, state .. " : en selle dans cette pose (" .. tostring(player.doing) .. ")")
    -- descendu : forceGetUp ne reste pas, sinon il se relève la prochaine fois qu'il s'assoit par terre
    DBL.Server.riderLost(d, "banc")
    Ride.dragonId, player.sit, player.ign, player.block, player.noclip, mdp.DBL_mounted = nil, false, false, false, false, nil
    nest(d)
end
player.vars.FishingFinished = nil
d.x, d.y, d.z, d.state, d.r, d.called, d.ground = 302.5, 300.5, 0, "landed", nil, true, 0
at(300.5, 300.5, 0)
-- 13) (0.10.26) monter en visant : la visée est lâchée, il s'assoit ; une marche demandée en selle est retirée de la file
player.aim = true
DBL.Server.handle("mount", player, { i = d.id })
assert(Ride.isMounted(), "en visant : pas monté")
run(1.5)
assert(player.sit and not player.aim, "monté en visant : visée figée, debout sur le dragon")
player.walkAct = true
run(0.7)
assert(player.walkAct == false, "marche demandée en selle : elle bloque les actions suivantes")
-- la même dérivée par un autre mod (aller au cheval), que le jeu ne reconnaît pas ; une autre action n'est pas touchée
do
    local walkF = { Type = "ISWalkToTimedActionF", SuperType = { Type = "ISBaseTimedAction" } }
    player.acts = { { Type = "PathfindToMountPoint", SuperType = walkF }, { Type = "HorseMod_MountAction" } }
    run(0.7)
    assert(player.acts == nil, "marche d'un autre mod en selle : elle bloque les actions suivantes")
    player.acts = { { Type = "HorseMod_MountAction", SuperType = { Type = "ISBaseTimedAction" } } }
    run(0.7)
    assert(player.acts == nil, "monter à cheval depuis la selle : en selle sur les deux")
    player.acts = { { Type = "ISEatFoodAction", SuperType = { Type = "ISBaseTimedAction" } } }
    run(0.7)
    assert(player.acts ~= nil, "manger en selle : file vidée")
    player.acts = nil
end
-- 14) (0.10.26) objet lourd qui quitte les mains en l'air : au sol, pas sur la case vide du cavalier
do
    local heavy, held = { heavy = true, getFullType = function() return "Base.Anvil" end }, {}
    local landed, air = {}, { getX = function() return 300 end, getY = function() return 300 end, getZ = function() return 4 end,
        TreatAsSolidFloor = function() return false end, getFloor = function() return nil end }
    local soil = square(300, 300, 0)
    local keep = { sq = player.getCurrentSquare, inv = player.getInventory, add = soil.AddWorldInventoryItem,
        p = player.getPrimaryHandItem, s = player.getSecondaryHandItem, r = player.removeFromHands }
    air.AddWorldInventoryItem = function(_, it) table.insert(landed, { it, 4 }) end
    soil.AddWorldInventoryItem = function(_, it) table.insert(landed, { it, 0 }) end
    player.getCurrentSquare = function() return player.high and air or soil end
    local sent = {}                                     -- messages du serveur : objet ajouté ou retiré du sac
    player.getInventory = function() return { contains = function(_, it) return held[it] == true end,
        Remove = function(_, it) held[it] = nil end, AddItem = function(_, it) held[it] = true end,
        getCapacityWeight = function() return player.load or 10 end, getEffectiveCapacity = function() return 50 end } end
    local keepSend = { sendRemoveItemFromContainer, sendAddItemToContainer }
    sendRemoveItemFromContainer = function(_, it) sent[it] = "retiré" end
    sendAddItemToContainer = function(_, it) sent[it] = "ajouté" end
    player.getPrimaryHandItem = function() return player.hand end
    player.getSecondaryHandItem = function() return player.hand end
    player.removeFromHands = function() player.hand = nil end
    isForceDropHeavyItem = function(it) return it ~= nil and it.heavy == true end
    ISInventoryPage = ISInventoryPage or {}
    ISUnequipAction = {}                                -- comme les fichiers du jeu 42.23.0
    function ISUnequipAction:complete()
        self.character.hand = nil
        if self.reason ~= "drop" and self.reason ~= "place" and isForceDropHeavyItem(self.item) then
            self.character:getInventory():Remove(self.item)
            self.character:getCurrentSquare():AddWorldInventoryItem(self.item, 0.5, 0.5, 0)
        end
        return true
    end
    forceDropHeavyItems = function(who)
        if isForceDropHeavyItem(who.hand) then
            who:getInventory():Remove(who.hand)
            who:getCurrentSquare():AddWorldInventoryItem(who.hand, 0.5, 0.5, 0)
            who.hand = nil
        end
    end
    Actions = { addOrDropItem = function(who, it)
        local inv = who:getInventory()
        inv:AddItem(it)
        if inv:getCapacityWeight() > 50 then inv:Remove(it) who:getCurrentSquare():AddWorldInventoryItem(it, 0.5, 0.5, 0)
        else sendAddItemToContainer(inv, it) end
    end }
    local gameDrops = 0
    ISInventoryPaneContextMenu = { dropItem = function() gameDrops = gameDrops + 1 end }
    local newAct, isHand = ISUnequipAction.new, player.isHandItem
    ISUnequipAction.new = function(_, who, it, time, reason)
        return setmetatable({ character = who, item = it, maxTime = time, reason = reason }, { __index = ISUnequipAction })
    end
    player.isHandItem = function(_, it) return it ~= nil and it == player.hand end
    Ride.installHeavy()
    DBL.Server.installFalls()
    -- barre rapide en l'air : l'objet est retiré des mains sans raison (il tombe), pas « lâché » (le jeu refuse)
    for _, up in ipairs({ true, false }) do
        landed, held, player.hand, player.high, gameDrops = {}, { [heavy] = true }, heavy, up, 0
        local n = #actionQueue
        ISInventoryPaneContextMenu.dropItem(heavy, 0)
        local act = table.remove(actionQueue, n + 1)
        if up then
            assert(act and gameDrops == 0 and act.reason == nil and act:complete() and #landed == 1 and landed[1][2] == 0,
                "barre rapide en l'air : l'objet lourd ne tombe pas")
        else assert(act == nil and gameDrops == 1, "barre rapide, dragon posé : le jeu fait seul") end
    end
    player.hand, player.high, gameDrops = heavy, true, 0
    ISInventoryPaneContextMenu.dropItem({ heavy = true }, 0)            -- lourd mais pas en main
    ISInventoryPaneContextMenu.dropItem({}, 0)
    assert(gameDrops == 2, "lâcher un autre objet en l'air : la règle du jeu a changé")
    ISUnequipAction.new, player.isHandItem = newAct, isHand
    for _, how in ipairs({ "unequip", "equip" }) do
        for _, up in ipairs({ true, false }) do
            landed, held, player.hand, player.high = {}, { [heavy] = true }, heavy, up
            if how == "unequip" then
                local act = setmetatable({ character = player, item = heavy }, { __index = ISUnequipAction })
                assert(act:complete() == true and act.reason == nil, "objet lourd : action du jeu cassée")
            else forceDropHeavyItems(player) end
            assert(#landed == 1 and landed[1][1] == heavy and landed[1][2] == 0 and not held[heavy] and player.hand == nil,
                "objet lourd, " .. how .. (up and " en l'air" or " posé") .. " : " .. #landed .. " objet(s), étage "
                .. tostring(landed[1] and landed[1][2]))
            assert(not up or sent[heavy] == "retiré", "objet lourd, " .. how .. " en l'air : le sac des joueurs le garde")
            sent = {}
        end
    end
    -- 0.10.36 : au-dessus d'une rivière, l'objet va sur la rive (sur la case d'eau, personne ne peut le reprendre)
    do
        local wet, bank = {}, square(295, 300, 0)
        for x = 296, 304 do for y = 240, 360 do local q = square(x, y, 0); q.flags.water = true; wet[#wet + 1] = q end end
        local keepAdd = bank.AddWorldInventoryItem
        bank.AddWorldInventoryItem = function(_, it) table.insert(landed, { it, "rive" }) end
        landed, held, player.hand, player.high = {}, { [heavy] = true }, heavy, true
        player.getCurrentSquare = function() return setmetatable({ getX = function() return 299 end }, { __index = air }) end
        forceDropHeavyItems(player)
        assert(#landed == 1 and landed[1][2] == "rive" and not held[heavy], "objet lourd lâché au-dessus de l'eau : pas sur la rive")
        -- sur un serveur, loin de tout bâtiment : aucune case en l'air, la case du cavalier est celle de l'eau (vu en jeu le 2026-12-28)
        landed, held, player.hand = {}, { [heavy] = true }, heavy
        player.getCurrentSquare = function() return square(299, 300, 0) end
        forceDropHeavyItems(player)
        assert(#landed == 1 and landed[1][2] == "rive", "objet lourd lâché au-dessus de l'eau, sans case en l'air : pas sur la rive")
        -- plancher bâti sur l'eau (eau et sol à la fois) : on y marche, l'objet reste à ses pieds ; un rocher seul compte comme de l'eau
        local isWater, here = DBL.Sim.isWater, square(299, 300, 0)
        assert(isWater(299.5, 300.5), "banc : pas d'eau")
        here.flags.deck = true
        assert(isWater(299.5, 300.5), "rocher seul au milieu de l'eau : pris pour un ponton")
        square(299, 301, 0).flags.deck = true
        assert(not isWater(299.5, 300.5) and not isWater(299.5, 301.5) and isWater(300.5, 301.5), "ponton pris pour de l'eau")
        assert(DBL.Server.squareBelow(player) == nil, "sur un ponton : l'objet lourd part sur la rive")
        here.flags.deck, square(299, 301, 0).flags.deck = nil, nil
        square(295, 299, 0); square(295, 301, 0)
        square(296, 300, 0).flags.deck = true
        assert(not isWater(296.5, 300.5), "rocher à côté de la rive : pris pour de l'eau")
        square(296, 300, 0).flags.deck = nil
        for _, q in ipairs(wet) do q.flags.water = nil end
        bank.AddWorldInventoryItem = keepAdd
        player.getCurrentSquare = function() return player.high and air or soil end
        sent = {}
    end
    -- objet fabriqué en l'air : dans le sac, ou au sol s'il n'y tient plus
    for _, load in ipairs({ 10, 60 }) do
        local made = { getFullType = function() return "Base.Sheet" end }
        landed, held, sent, player.hand, player.high, player.load = {}, {}, {}, nil, true, load
        Actions.addOrDropItem(player, made)
        if load == 10 then assert(held[made] and #landed == 0 and sent[made] == "ajouté", "objet fabriqué en l'air : pas dans le sac")
        else assert(not held[made] and #landed == 1 and landed[1][2] == 0 and sent[made] == nil,
            "objet fabriqué en l'air, sac plein : étage " .. tostring(landed[1] and landed[1][2])) end
    end
    player.load = nil
    -- en l'air sans dragon (une échelle, un autre mod) : le jeu fait seul
    local r0 = d.r
    d.r = nil
    landed, held, player.hand, player.high = {}, { [heavy] = true }, heavy, true
    forceDropHeavyItems(player)
    assert(landed[1][2] == 4, "en l'air sans dragon : le mod s'en est mêlé")
    d.r = r0
    -- ce qui n'est pas lourd reste au joueur
    landed, held, player.high = {}, {}, true
    local knife = { getFullType = function() return "Base.HuntingKnife" end }
    held[knife], player.hand = true, knife
    setmetatable({ character = player, item = knife }, { __index = ISUnequipAction }):complete()
    forceDropHeavyItems(player)
    assert(#landed == 0 and held[knife], "objet léger : posé au sol")
    player.getCurrentSquare, player.getInventory, soil.AddWorldInventoryItem = keep.sq, keep.inv, keep.add
    player.getPrimaryHandItem, player.getSecondaryHandItem, player.removeFromHands = keep.p, keep.s, keep.r
    player.hand, player.high = nil, nil
    sendRemoveItemFromContainer, sendAddItemToContainer = keepSend[1], keepSend[2]
end
DBL.Server.riderLost(d, "banc")
Ride.dragonId, player.sit, player.ign, player.block, player.noclip, mdp.DBL_mounted = nil, false, false, false, false, nil
nest(d)
d.x, d.y, d.z, d.state, d.r, d.called, d.ground = 302.5, 300.5, 0, "landed", nil, true, 0
at(300.5, 300.5, 0)
DBL.Server.handle("mount", player, { i = d.id })
assert(Ride.isMounted(), "remonté : pas en selle")
player.sit = false                                      -- pas encore assis quand la selle est retirée
Ride.dismount(player)
run(2)
assert(not Ride.isMounted() and player.vars.forceGetUp == false,
    "descendu avant d'être assis : forceGetUp resté vrai (il se relève dès qu'il s'assoit)")
nest(d)
-- 15) (0.10.26) un sauvage posé, réveillé par un étranger qui ne bouge plus : il frappe, il ne tourne pas autour de lui
do
    local stranger = newPlayer(false)
    stranger.x, stranger.y = 300.5, 300.5
    local before, hit = Sim.listener.strike, false
    Sim.listener.strike = function() hit = true end
    local missed = 0
    for _, r0 in ipairs({ 5.9, 5, 4, 3 }) do
        for deg = 0, 345, 15 do
            local w = DBL.newDragon(true)
            w.x, w.y, w.ground, w.hx, w.hy = 300.5 + r0, 300.5, 0, math.cos(math.rad(deg)), math.sin(math.rad(deg))
            w.z, w.state, w.called, w.restUntil, w.t = DBL.saddleLevels(w), "landed", false, DBL.hours() + 1, 0
            hit = false
            local t = 0
            while t < 20 and not hit and w.state ~= "climb" do Sim.update(w, 1 / 60, stranger, DBL.hours()); t = t + 1 / 60 end
            if not hit then missed = missed + 1 end
            DBL.removeDragon(w)
        end
    end
    Sim.listener.strike = before
    assert(missed == 0, "sauvage réveillé par un étranger immobile : " .. missed .. " fois sur 96 il tourne autour sans frapper")
end
-- 16) (0.10.28) jour d'une minute : 2 heures de jeu durent 5 s ; appelé ou quitté, il attend 60 s réelles une fois posé
do
    local x0, y0 = player.x, player.y
    local function waits(prepare, dayMinutes)
        local w = DBL.newDragon(false)
        w.hx, w.hy, w.t = 1, 0, 0
        local hours, landed, t = DBL.hours(), nil, 0
        prepare(w, hours)
        while t < 1200 and w.state ~= "takeoff" do
            t, hours = t + 0.1, hours + 0.1 * 24 / (dayMinutes * 60)
            Sim.update(w, 0.1, player, hours)
            if w.state == "landed" and not landed then landed = t end
        end
        DBL.removeDragon(w)
        return landed and t - landed or -1
    end
    local function called(w)
        w.x, w.y, w.z, w.ground, w.state = x0 - 60, y0, 5, 0, "called"
        w.caller, w.callern, w.lx, w.ly = DBL.netId(player), DBL.userName(player), x0 + 3.5, y0
    end
    local function left(w, hours)
        w.x, w.y, w.ground = x0 + 3.5, y0, 0
        w.z = DBL.saddleLevels(w)
        Sim.waitForRider(w, hours)
        Sim.setState(w, "landed")
    end
    local one, down, usual, long = waits(called, 1), waits(left, 1), waits(called, 90), waits(left, 90)
    assert(one >= 59.8 and one < 61 and down >= 59.8 and down < 61,
        string.format("jour d'une minute : le dragon posé repart au bout de %.1f s (appelé), %.1f s (quitté)", one, down))
    assert(usual > 430 and usual < 452 and long > 440 and long < 452,
        string.format("jour de 1 h 30 : 2 heures de jeu (7 min 30) : %.0f s (appelé), %.0f s (quitté)", usual, long))
    -- posé avec un passager seul, ou sauvage qui se repose : rien de changé (son heure seulement)
    local w = DBL.newDragon(false)
    w.x, w.y, w.z, w.ground, w.stay = x0 + 3.5, y0, 2, 0, true
    Sim.landWithPassenger(w)
    assert(not w.stay, "posé pour un passager : il ne garde pas l'attente du dragonnier")
    DBL.removeDragon(w)
end
-- 17) (0.10.28) l'aide de départ dit la touche choisie dans les Options, la flèche gauche seulement si c'est elle
do
    local key0, md0 = Ride.keyAction, player:getModData().DBL_hinted
    getKeyName = function(k) return "KEY" .. k end
    for _, c in ipairs({ { nil, "IGUI_DBL_Hint(IGUI_DBL_LeftArrow)" }, { Keyboard.KEY_LEFT, "IGUI_DBL_Hint(IGUI_DBL_LeftArrow)" },
        { 34, "IGUI_DBL_Hint(KEY34)" } }) do
        Ride.keyAction = c[1] and { getValue = function() return c[1] end } or nil
        player:getModData().DBL_hinted = nil
        local h0, seen = #halos, false
        fire("OnCreatePlayer", 0, player)
        run(5)
        for i = h0 + 1, #halos do if halos[i] == c[2] then seen = true end end
        assert(seen, "aide de départ attendue : " .. c[2])
    end
    Ride.keyAction, getKeyName = key0, nil
    player:getModData().DBL_hinted = md0
end
print("situations : dragon appelé (étage, sous-sol, parachute, toit, passager), plantage en solo, sommeil, feu au loin, abri : OK")
end)()

do
    local s = {}; for k, v in pairs(sounds) do table.insert(s, k .. "=" .. v) end
    print("dessins 2D : " .. draws .. " ; appels 3D : " .. stats.calls3D .. " ; textures : " .. n .. " ; sons : "
        .. table.concat(s, " "))
end
assert((sounds.DBL_Wing or 0) > 0, "aucun son d'aile")
assert(netCalls == 0, "fonction réseau du jeu appelée en solo (" .. netCalls .. " fois)")
print("OK")
