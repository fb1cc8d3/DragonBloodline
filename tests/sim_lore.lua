-- Banc d'essai hors jeu de l'HISTOIRE de Dragon Bloodline (0.4, « Les Familles du Creux ») : objets à lire, textes,
-- Lettre de Mémé donnée une seule fois et par le serveur, nom du dragon dans la lettre, butin, livres de compétence.
--
-- Usage : lua tests/sim_lore.lua <dossier media/lua du mod> [dossier media du jeu]
--   Le dossier du jeu (par défaut celui de Steam sur Mac) sert à vérifier que les icônes, modèles 3D et listes de
--   butin cités existent vraiment dans le jeu ; sans lui, ces vérifications sont sautées (le reste tourne).
--
-- Parties :
--   1. scripts des objets (scripts/DragonBloodline/DBL_Lore.txt) : champs connus du jeu, valeurs ;
--   2. traductions FR/EN (fichiers JSON du mod) : JSON valide, pas de clé en double, mêmes clés dans les deux
--      langues, toutes les clés citées présentes, textes de 4 à 10 lignes, repères {dragon} / {texte} ;
--   3. avec les fichiers du jeu : icônes, modèles, listes de butin vraiment tirées par une pièce ;
--   4. solo : lettre (métier, trait, personnage d'avant la 0.4, une seule fois), nom du dragon, affichage, butin
--      et option, livres avec et sans la compétence DBL_DragonHandling ;
--   5. multijoueur (banc tests/mp) : la lettre est créée par le serveur, une seule fois, envoyée au bon joueur.
local ROOT = (arg[1] or ""):gsub("/+$", "")
local HERE = (arg[0] or ""):match("^(.*)[/\\]") or "."
local GAME = arg[2] or ((os.getenv("HOME") or "") ..
    "/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java/media")
if ROOT == "" then io.stderr:write("usage : lua tests/sim_lore.lua <dossier media/lua du mod> [dossier media du jeu]\n"); os.exit(2) end
local MEDIA = ROOT:gsub("/lua$", "")
package.path = HERE .. "/mp/?.lua;" .. package.path

local failures = 0
local function check(cond, msg)
    if not cond then
        failures = failures + 1
        print("   ÉCHEC : " .. msg)
    end
    return cond
end
local function say(fmt, ...) print("   | " .. string.format(fmt, ...)) end
local function readFile(p)
    local f = io.open(p, "rb")
    if not f then return nil end
    local s = f:read("a"); f:close()
    return s
end
local function exists(p) local f = io.open(p, "rb"); if f then f:close(); return true end return false end

-- ================================================================== 1. scripts des objets
print("== 1. scripts des objets (DBL_Lore.txt)")
local function parseScript(src)
    src = src:gsub("/%*.-%*/", "")
    local module = src:match("module%s+([%w_]+)")
    local items = {}
    for name, body in src:gmatch("item%s+([%w_]+)%s*(%b{})") do
        local fields, order = {}, {}
        for line in body:sub(2, -2):gmatch("[^\n]+") do
            local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*,%s*$")
            if k then
                check(fields[k] == nil, "champ " .. k .. " deux fois dans " .. name)
                fields[k] = v; table.insert(order, k)
            elseif line:match("%S") then
                check(false, "ligne illisible dans l'objet " .. name .. " : " .. line)
            end
        end
        items[name] = fields
    end
    return module, items
end
local scriptPath = MEDIA .. "/scripts/DragonBloodline/DBL_Lore.txt"
local scriptSrc = readFile(scriptPath)
assert(scriptSrc, "introuvable : " .. scriptPath)
local MODULE, ITEMS = parseScript(scriptSrc)
check(MODULE == "DragonBloodline", "module DragonBloodline attendu")
-- Champs des objets de littérature acceptés par le jeu (Item.DoParam ; pz-scripts-data blocks/item.yaml).
local KNOWN = { DisplayCategory = true, ItemType = true, Weight = true, Icon = true, ReadType = true, StaticModel = true,
                WorldStaticModel = true, Tags = true, Tooltip = true, OnCreate = true, LvlSkillTrained = true,
                NumLevelsTrained = true, NumberOfPages = true, SkillTrained = true }
local MEDIA_ITEMS = { "DBL_MamawLetter", "DBL_BiblePage", "DBL_NestNotebook", "DBL_EmberNote" }
local BOOK_ITEMS = { "DBL_RiderManual1", "DBL_RiderManual2", "DBL_RiderManual3" }
local ON_CREATE = {}                       -- nom complet → fonction OnCreate (pour les objets créés par les bancs)
local nItems = 0
for name, f in pairs(ITEMS) do
    nItems = nItems + 1
    for k in pairs(f) do check(KNOWN[k], name .. " : champ inconnu du jeu " .. k) end
    for _, k in ipairs({ "DisplayCategory", "ItemType", "Weight", "Icon", "StaticModel", "WorldStaticModel", "Tooltip" }) do
        check(f[k] ~= nil, name .. " : champ " .. k .. " manquant")
    end
    check(f.ItemType == "base:literature", name .. " : ItemType = base:literature attendu")
    check(tonumber(f.Weight) and tonumber(f.Weight) > 0, name .. " : poids")
    if f.OnCreate then ON_CREATE[MODULE .. "." .. name] = f.OnCreate end
end
check(nItems == 7, "7 objets attendus, " .. nItems .. " trouvés")
for _, n in ipairs(MEDIA_ITEMS) do
    local f = ITEMS[n] or {}
    check(f.OnCreate == "DragonBloodline.Lore.onCreate", n .. " : OnCreate = DragonBloodline.Lore.onCreate attendu")
    check(f.ReadType == "newspaper" or f.ReadType == "book", n .. " : ReadType")
end
local BOOK_LEVELS = { 3, 5, 7 }          -- un Dragonnier commence au niveau 2 : volumes 2 à 4 des livres du jeu
for i, n in ipairs(BOOK_ITEMS) do
    local f = ITEMS[n] or {}
    check(f.SkillTrained == "DBL_DragonHandling", n .. " : SkillTrained = DBL_DragonHandling")
    check(tonumber(f.LvlSkillTrained) == BOOK_LEVELS[i], n .. " : LvlSkillTrained = " .. BOOK_LEVELS[i])
    check(tonumber(f.NumLevelsTrained) == 2, n .. " : NumLevelsTrained = 2 (comme les livres du jeu)")
    check(tonumber(f.NumberOfPages) and tonumber(f.NumberOfPages) > 0, n .. " : NumberOfPages")
    check(f.DisplayCategory == "SkillBook", n .. " : DisplayCategory = SkillBook")
    check(f.OnCreate == nil, n .. " : un livre de compétence n'a pas d'OnCreate")
end
say("%d objets, champs connus du jeu ; icônes : %s", nItems, (function()
    local t = {}
    for _, n in ipairs(MEDIA_ITEMS) do table.insert(t, n .. "=" .. tostring(ITEMS[n] and ITEMS[n].Icon)) end
    table.insert(t, "manuels=" .. tostring(ITEMS.DBL_RiderManual1 and ITEMS.DBL_RiderManual1.Icon))
    return table.concat(t, ", ")
end)())

-- ================================================================== 2. traductions
print("== 2. traductions FR / EN")
-- Lecteur JSON strict d'un objet { "clé": "texte", … } : refuse le JSON invalide et les clés en double.
local function parseJSON(src, where)
    local i, n = 1, #src
    local function ws() while i <= n and src:sub(i, i):match("%s") do i = i + 1 end end
    local function err(m) error(where .. " : JSON invalide (" .. m .. ") vers l'octet " .. i, 0) end
    local function str()
        if src:sub(i, i) ~= '"' then err("chaîne attendue") end
        i = i + 1
        local out = {}
        while true do
            local c = src:sub(i, i)
            if c == "" then err("chaîne non fermée") end
            if c == '"' then i = i + 1; break end
            if c == "\\" then
                local e = src:sub(i + 1, i + 1)
                local map = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
                if map[e] then table.insert(out, map[e]); i = i + 2
                elseif e == "u" then
                    local h = src:sub(i + 2, i + 5)
                    if not h:match("^%x%x%x%x$") then err("\\u") end
                    table.insert(out, utf8.char(tonumber(h, 16))); i = i + 6
                else err("échappement \\" .. e) end
            else
                if c:byte() < 32 then err("caractère de contrôle") end
                table.insert(out, c); i = i + 1
            end
        end
        return table.concat(out)
    end
    local obj, order, dup = {}, {}, {}
    ws(); if src:sub(i, i) ~= "{" then err("{ attendu") end
    i = i + 1; ws()
    if src:sub(i, i) == "}" then i = i + 1
    else
        while true do
            ws(); local k = str(); ws()
            if src:sub(i, i) ~= ":" then err(": attendu") end
            i = i + 1; ws()
            local v = str()
            if obj[k] ~= nil then table.insert(dup, k) end
            obj[k] = v; table.insert(order, k)
            ws()
            local c = src:sub(i, i)
            if c == "," then i = i + 1
            elseif c == "}" then i = i + 1; break
            else err(", ou } attendu") end
        end
    end
    ws(); if i <= n then err("texte après }") end
    return obj, order, dup
end
local TR = { FR = {}, EN = {} }               -- TR[langue][fichier] = table
local FILES = { "UI.json", "IG_UI.json", "ContextMenu.json", "Sandbox.json", "ItemName.json", "Tooltip.json",
                "Print_Media.json", "Print_Text.json" }
for lang in pairs(TR) do
    for _, file in ipairs(FILES) do
        local p = ROOT .. "/shared/Translate/" .. lang .. "/" .. file
        local src = readFile(p)
        if check(src ~= nil, "fichier manquant : " .. lang .. "/" .. file) then
            local ok, obj, _, dup = pcall(parseJSON, src, lang .. "/" .. file)
            if check(ok, tostring(obj)) then
                check(#dup == 0, lang .. "/" .. file .. " : clé en double " .. table.concat(dup or {}, ", "))
                TR[lang][file] = obj
            end
        end
    end
end
local nKeys = 0
for _, file in ipairs(FILES) do
    local fr, en = TR.FR[file] or {}, TR.EN[file] or {}
    for k in pairs(fr) do nKeys = nKeys + 1; check(en[k] ~= nil, "EN/" .. file .. " : clé manquante " .. k) end
    for k in pairs(en) do check(fr[k] ~= nil, "FR/" .. file .. " : clé manquante " .. k) end
    for lang, t in pairs({ FR = fr, EN = en }) do
        for k, v in pairs(t) do check(v ~= "", lang .. "/" .. file .. " : texte vide pour " .. k) end
    end
end
local function need(file, key)
    for _, lang in ipairs({ "FR", "EN" }) do
        check(TR[lang][file] and TR[lang][file][key], lang .. "/" .. file .. " : clé " .. key .. " manquante")
    end
end
-- clés citées par les scripts et le code
for name, f in pairs(ITEMS) do
    need("ItemName.json", MODULE .. "." .. name)
    need("Tooltip.json", f.Tooltip)
end
for _, id in ipairs(MEDIA_ITEMS) do
    need("Print_Media.json", "Print_Media_" .. id .. "_title")
    need("Print_Media.json", "Print_Media_" .. id .. "_info")
    need("Print_Text.json", "Print_Text_" .. id .. "_info")
end
for _, k in ipairs({ "UI_prof_DBL_DragonRider", "UI_profdesc_DBL_DragonRider", "UI_trait_DBL_DragonRider",
                     "UI_trait_DBL_DragonRiderDesc", "UI_quick_tip_DBL_1", "UI_quick_tip_DBL_2", "UI_quick_tip_DBL_3",
                     "UI_quick_tip_joke_DBL_1" }) do need("UI.json", k) end
need("IG_UI.json", "IGUI_DBL_DefaultDragonName")
need("Sandbox.json", "Sandbox_DragonBloodline_LoreLoot")
need("Sandbox.json", "Sandbox_DragonBloodline_LoreLoot_tooltip")
-- quatre conseils de l'écran de chargement (le jeu prend toutes les clés UI_quick_tip…, GameLoadingState)
for _, lang in ipairs({ "FR", "EN" }) do
    local n = 0
    for k in pairs(TR[lang]["UI.json"] or {}) do if k:match("^UI_quick_tip.*DBL") then n = n + 1 end end
    check(n == 4, lang .. " : 4 conseils d'écran de chargement attendus, " .. n)
    check((TR[lang]["UI.json"]["UI_trait_DBL_DragonRiderDesc"] or ""):find(lang == "FR" and "Creux" or "Hollow", 1, true),
        lang .. " : la description du trait parle du Creux")
end
-- textes des imprimés : 4 à 10 lignes, pas de < > ^ (mise en page du jeu), repères à leur place, pas de %
for _, lang in ipairs({ "FR", "EN" }) do
    for _, id in ipairs(MEDIA_ITEMS) do
        local text = (TR[lang]["Print_Text.json"] or {})["Print_Text_" .. id .. "_info"] or ""
        local layout = (TR[lang]["Print_Media.json"] or {})["Print_Media_" .. id .. "_info"] or ""
        local lines = 0
        for line in (text .. "\\n"):gmatch("(.-)\\n") do if line:match("%S") then lines = lines + 1 end end
        check(lines >= 4 and lines <= 10, string.format("%s %s : %d lignes (4 à 10 attendues)", lang, id, lines))
        check(not text:find("[<>%^]"), lang .. " " .. id .. " : < > ^ interdits dans le texte (mise en page du jeu)")
        check(not text:find("%", 1, true) and not layout:find("%", 1, true), lang .. " " .. id .. " : pas de % (le traducteur du jeu s'en sert)")
        check(not text:find("\n", 1, true), lang .. " " .. id .. " : retours à la ligne écrits \\\\n comme le jeu")
        local wantName = id == "DBL_MamawLetter"
        check((text:find("{dragon}", 1, true) ~= nil) == wantName, lang .. " " .. id .. " : repère {dragon} " ..
            (wantName and "attendu (nom du dragon)" or "inattendu"))
        local _, nTexte = layout:gsub("{texte}", "")
        check(nTexte == 1, lang .. " " .. id .. " : la mise en page doit avoir un seul repère {texte}")
        check(layout:match("^<type:parent, width:%d+, height:%d+>"), lang .. " " .. id .. " : la mise en page commence par type:parent")
        for elem in layout:gmatch("<([^>]*)>") do
            for kv in elem:gmatch("[^,]+") do
                check(kv:find(":", 1, true), lang .. " " .. id .. " : paramètre sans « : » dans la mise en page : " .. kv)
            end
        end
    end
end
say("%d clés par langue, mêmes clés en FR et en EN, JSON valides sans doublon", nKeys)
-- option de partie
local sandboxSrc = readFile(MEDIA .. "/sandbox-options.txt") or ""
local opt = sandboxSrc:match("option DragonBloodline%.LoreLoot%s*(%b{})")
if check(opt, "option DragonBloodline.LoreLoot absente de sandbox-options.txt") then
    check(opt:find("type = double", 1, true) and opt:find("min = 0.0", 1, true) and opt:find("default = 1.0", 1, true)
          and opt:find("translation = DragonBloodline_LoreLoot", 1, true) and opt:find("page = DragonBloodline", 1, true),
          "option LoreLoot : type double, min 0, défaut 1, page et traduction")
end

-- ================================================================== 3. avec les fichiers du jeu
print("== 3. icônes, modèles et listes de butin du jeu")
local LOOT_FILE = ROOT .. "/server/DragonBloodline/DBL_LoreLoot.lua"
local lootSrc = readFile(LOOT_FILE) or ""
local LOOT_LISTS = {}
for w, list in lootSrc:gmatch('{%s*([%d%.]+)%s*,%s*"([%w_]+)"%s*}') do LOOT_LISTS[list] = true end
local gameOk = exists(GAME .. "/scripts/generated/items/literature.txt")
if not gameOk then
    say("fichiers du jeu introuvables (%s) : partie sautée", GAME)
else
    local lit = readFile(GAME .. "/scripts/generated/items/literature.txt")
    local icons = {}
    for v in lit:gmatch("Icon%s*=%s*([%w_]+)") do icons[v] = true end
    for v in lit:gmatch("IconsForTexture%s*=%s*([%w_;]+)") do for x in v:gmatch("[^;]+") do icons[x] = true end end
    local models = {}
    local p = io.popen('grep -rhoE "^\\s*model [A-Za-z0-9_]+" "' .. GAME .. '/scripts" 2>/dev/null')
    for line in p:lines() do models[line:match("model%s+([%w_]+)")] = true end
    p:close()
    for name, f in pairs(ITEMS) do
        -- icône du mod (media/textures/Item_<Icon>.png, 32 × 32 : choisie par le joueur en 0.4) ou d'un objet du jeu
        local png = readFile(MEDIA .. "/textures/Item_" .. tostring(f.Icon) .. ".png")
        local w, h
        if png and #png > 24 and png:sub(2, 4) == "PNG" then
            w = ((png:byte(17) * 256 + png:byte(18)) * 256 + png:byte(19)) * 256 + png:byte(20)
            h = ((png:byte(21) * 256 + png:byte(22)) * 256 + png:byte(23)) * 256 + png:byte(24)
        end
        check(icons[f.Icon] or (w == 32 and h == 32), name .. " : l'icône " .. tostring(f.Icon)
            .. " n'est ni une image 32 × 32 du mod (media/textures/Item_" .. tostring(f.Icon) .. ".png) ni celle d'un objet du jeu")
        check(models[f.StaticModel], name .. " : modèle " .. tostring(f.StaticModel) .. " absent des scripts du jeu")
        check(models[f.WorldStaticModel], name .. " : modèle " .. tostring(f.WorldStaticModel) .. " absent des scripts du jeu")
    end
    local proc = readFile(GAME .. "/lua/server/Items/ProceduralDistributions.lua") or ""
    local dist = readFile(GAME .. "/lua/server/Items/Distributions.lua") or ""
    local n = 0
    for list in pairs(LOOT_LISTS) do
        n = n + 1
        check(proc:find("\n%s*" .. list .. "%s*=%s*{"), "liste " .. list .. " absente de ProceduralDistributions.lua")
        check(dist:find('name="' .. list .. '"', 1, true), "liste " .. list .. " tirée par aucune pièce (Distributions.lua)")
    end
    say("icônes et modèles du jeu trouvés ; %d listes de butin, toutes tirées par une pièce de Distributions.lua", n)
end

-- ================================================================== 4. solo
print("== 4. solo : lettre, nom du dragon, affichage, butin, livres")
local real_random = math.random
local function lua51Env(name)
    local env = {}
    for _, k in ipairs({ "type", "tonumber", "tostring", "pairs", "ipairs", "select", "error", "assert", "pcall",
                         "xpcall", "setmetatable", "getmetatable", "rawget", "rawset", "rawequal", "unpack", "print" }) do
        env[k] = _G[k]
    end
    env.unpack = table.unpack
    env.string, env.table, env.math = {}, {}, {}
    for k, v in pairs(string) do env.string[k] = v end
    for k, v in pairs(table) do env.table[k] = v end
    for k, v in pairs(math) do env.math[k] = v end
    env.math.random, env.math.randomseed = nil, nil            -- absents de Kahlua (comme next)
    env.math.atan2 = function(y, x) return math.atan(y, x) end
    env._G = env
    return env
end
-- Un monde solo (isClient/isServer faux) ou un client de multijoueur (mode = "client"), avec les fichiers du mod.
local function newWorld(opts)
    opts = opts or {}
    local lang = opts.lang or "FR"
    local env = lua51Env()
    local W = { env = env, handlers = {}, sends = 0, parses = 0, md = {}, players = {}, logs = {} }
    env.Events = setmetatable({}, { __index = function(t, k)
        local e = { Add = function(f) W.handlers[k] = W.handlers[k] or {}; table.insert(W.handlers[k], f) end,
                    Remove = function() end }
        rawset(t, k, e); return e end })
    function W.fire(name, ...) for _, f in ipairs(W.handlers[name] or {}) do f(...) end end
    env.isClient = function() return opts.mode == "client" end
    env.isServer = function() return false end
    env.getDebug = function() return true end
    env.print = function(s) table.insert(W.logs, tostring(s)) end
    env.getTimestampMs = function() return 0 end
    env.ZombRand = function(a) return 0 end
    env.SandboxVars = { DragonBloodline = { LoreLoot = opts.loreLoot or 1.0 } }
    env.ModData = { getOrCreate = function(tag) W.md[tag] = W.md[tag] or {}; return W.md[tag] end }
    env.ResourceLocation = { of = function(s) return s end }
    local TRAIT = { id = "dragonbloodline:dragonrider" }
    env.CharacterTrait = { get = function(rl) if rl == TRAIT.id then return TRAIT end return nil end }
    env.getText = function(k, ...)
        local v
        for _, file in ipairs(FILES) do v = v or (TR[lang][file] or {})[k] end
        return v or k
    end
    env.getTextOrNull = function(k) for _, file in ipairs(FILES) do local v = (TR[lang][file] or {})[k]; if v then return v end end return nil end
    env.sendAddItemToContainer = function() W.sends = W.sends + 1; error("sendAddItemToContainer appelé en solo") end
    env.ItemPickerJava = { Parse = function() W.parses = W.parses + 1 end }
    -- listes de butin du jeu (vides) et table des livres du jeu
    env.ProceduralDistributions = { list = {} }
    for list in pairs(LOOT_LISTS) do env.ProceduralDistributions.list[list] = { rolls = 4, items = { "Base.Vanilla", 5 } } end
    env.SkillBook = { Husbandry = { perk = "PERK_Husbandry", maxMultiplier1 = 3 } }
    -- compétences : Perks.<nom> pour celles du jeu ; DBL_DragonHandling selon opts.perk
    local MAX = { getId = function() return "MAX" end }
    local HANDLING = { getId = function() return "DBL_DragonHandling" end }
    env.Perks = { Husbandry = "PERK_Husbandry" }
    if opts.perk == "table" then env.Perks.DBL_DragonHandling = HANDLING end
    env.Perks.FromString = function(s)
        if opts.perk == "fromString" and s == "DBL_DragonHandling" then return HANDLING end
        return MAX
    end
    W.HANDLING = HANDLING
    -- objets
    local uid = 0
    local function newItem(ft)
        uid = uid + 1
        local it = { ft = ft, md = nil, id = uid }
        function it:getFullType() return self.ft end
        function it:getType() return (self.ft:gsub("^[^.]*%.", "")) end
        function it:getModData() self.md = self.md or {}; return self.md end
        function it:hasModData() if not self.md then return false end for _ in pairs(self.md) do return true end return false end
        local fnName = ON_CREATE[ft]
        if fnName then
            local fn = env
            for part in fnName:gmatch("[^.]+") do fn = fn and rawget(fn, part) end
            assert(type(fn) == "function", "OnCreate introuvable : " .. fnName)
            fn(it)
        end
        return it
    end
    W.newItem = newItem
    function W.newPlayer(spec)
        local p = { spec = spec, md = {}, inv = { items = {} } }
        function p.inv:AddItem(ft) local it = newItem(ft); table.insert(self.items, it); return it end
        function p:getInventory() return self.inv end
        function p:getModData() return self.md end
        function p:hasTrait(t) return spec.trait == true and t == TRAIT end
        function p:isDead() return false end
        function p:getUsername() return nil end
        function p:getFullName() return spec.name or "Ada Pruitt" end
        function p:getDescriptor()
            return { getCharacterProfession = function()
                if not spec.profession then return nil end
                return { toString = function() return spec.profession end }
            end }
        end
        function p:getPlayerNum() return 0 end
        function p:letters()
            local n = {}
            for _, it in ipairs(self.inv.items) do if it.ft == "DragonBloodline.DBL_MamawLetter" then table.insert(n, it) end end
            return n
        end
        return p
    end
    W.current = nil
    env.getSpecificPlayer = function(i) return i == 0 and W.current or nil end
    env.getPlayer = function() return W.current end
    env.getOnlinePlayers = function() return { size = function() return 0 end, get = function() return nil end } end
    -- la lecture d'un imprimé, comme le jeu (ISReadABook:displayPrintMedia, l. 252-264) : titre, mise en page, texte
    env.ISReadABook = { shown = {} }
    function env.ISReadABook.displayPrintMedia(self)
        if opts.readerFails then error("panne volontaire du lecteur") end
        local val = self.item:getModData().printMedia
        table.insert(env.ISReadABook.shown, { id = val.id, title = env.getText(val.title), data = env.getText(val.info),
            text = string.gsub(env.getText(val.text), "\\n", "\n") })
    end
    -- chargement : DBL_Core puis les fichiers de l'histoire, dans l'ordre du jeu (shared, client, server)
    local loaded = {}
    env.require = function(name)
        if loaded[name] then return end
        loaded[name] = true
        if name == "DragonBloodline/DBL_ModelData" or name == "DragonBloodline/DBL_SpriteData" then
            local fx = HERE .. "/fixtures/" .. name:match("[^/]+$") .. ".lua"
            local chunk = assert(loadfile(fx, "t", env)); chunk(); return
        end
        for _, sub in ipairs({ "shared", "client", "server" }) do
            local p = ROOT .. "/" .. sub .. "/" .. name .. ".lua"
            if exists(p) then local chunk = assert(loadfile(p, "t", env)); chunk(); return end
        end
        -- module du jeu (Items/ProceduralDistributions, XpSystem/XPSystem_SkillBook, TimedActions/ISReadABook) : déjà là
    end
    for _, f in ipairs({ "DragonBloodline/DBL_Core", "DragonBloodline/DBL_Net", "DragonBloodline/DBL_Lore",
                         "DragonBloodline/DBL_LoreClient", "DragonBloodline/DBL_LoreLoot", "DragonBloodline/DBL_LoreServer" }) do
        env.require(f)
    end
    W.fire("OnPreDistributionMerge")
    W.fire("OnInitGlobalModData", false)
    return W
end

-- 4a. le Dragonnier (métier) reçoit la lettre à sa création, une fois
local W = newWorld({ lang = "FR" })
local env = W.env
local Lore = env.DragonBloodline.Lore
check(Lore and Lore.onCreate and Lore.giveLetter and Lore.wrapReader, "fonctions de l'histoire chargées")
local job = W.newPlayer({ profession = "dragonbloodline:dragonrider_job", name = "Earl Pruitt" })
W.current = job
W.fire("OnNewGame", job, nil)
local L = job:letters()
check(#L == 1, "Dragonnier (métier) : 1 lettre attendue à la création, " .. #L)
local pm = L[1] and L[1]:getModData().printMedia
check(pm and pm.id == "DBL_MamawLetter" and pm.title == "Print_Media_DBL_MamawLetter_title"
      and pm.info == "Print_Media_DBL_MamawLetter_info" and pm.text == "Print_Text_DBL_MamawLetter_info",
      "la lettre a la donnée printMedia du jeu {id, title, info, text}")
check(L[1] and L[1]:getModData().literatureTitle == "Print_Media_DBL_MamawLetter_title", "literatureTitle = titre (comme le jeu)")
W.fire("OnNewGame", job, nil)
for _ = 1, 5 do W.fire("EveryOneMinute") end
check(#job:letters() == 1, "OnNewGame deux fois et 5 minutes de jeu : toujours 1 lettre, " .. #job:letters())
check(W.sends == 0, "solo : sendAddItemToContainer jamais appelé")
-- 4b. le trait seul (personnage fait comme en 0.3) à la création
local trait = W.newPlayer({ trait = true, name = "Ada Pruitt" })
W.current = trait
W.fire("OnNewGame", trait, nil)
check(#trait:letters() == 1, "trait seul à la création : 1 lettre")
-- 4c. personnage ordinaire : rien, ni à la création, ni plus tard
local nobody = W.newPlayer({ name = "Bob Smith" })
W.current = nobody
W.fire("OnNewGame", nobody, nil)
for _ = 1, 3 do W.fire("EveryOneMinute") end
check(#nobody:letters() == 0, "personnage sans métier ni trait : aucune lettre")
-- 4d. personnage d'avant la 0.4 (trait, déjà créé : pas d'OnNewGame) : la lettre arrive une fois
local old = W.newPlayer({ trait = true, name = "Ruth Varney" })
W.current = old
W.fire("EveryOneMinute")
check(#old:letters() == 1, "personnage d'avant la 0.4 : 1 lettre à la minute de jeu suivante")
for _ = 1, 5 do W.fire("EveryOneMinute") end
check(#old:letters() == 1, "… et pas une de plus")
-- la marque du personnage perdue (copie du joueur écrasée, comme en multijoueur) : la liste du serveur suffit
old.md.DBL_letter = nil
W.fire("EveryOneMinute")
check(#old:letters() == 1, "marque perdue : la liste des personnages servis (ModData DragonBloodlineLore) empêche une 2e lettre")
check(W.md.DragonBloodlineLore and W.md.DragonBloodlineLore.letters["solo|Ruth Varney"] == true, "personnage noté dans DragonBloodlineLore")
say("Dragonnier (métier) et trait seul : 1 lettre à la création ; ordinaire : 0 ; personnage d'avant la 0.4 : 1, une seule fois")

-- 4e. nom du dragon dans la lettre
local function show(world, item, player)
    world.env.ISReadABook.shown = {}
    world.env.ISReadABook.displayPrintMedia({ item = item, character = player, playerNum = 0 })
    return world.env.ISReadABook.shown[1]
end
local realGetText = env.getText
local s = show(W, L[1], job)
check(s and s.title == "Lettre de Mémé", "titre de la fenêtre : « Lettre de Mémé »")
check(s and s.text:find("Vieille-Rouille viendra", 1, true), "sans DBL.familyDragonName : nom par défaut « Vieille-Rouille »")
check(s and not s.text:find("{dragon}", 1, true) and not s.data:find("{texte}", 1, true), "repères remplis")
check(s and s.text:find("\n", 1, true) and not s.text:find("\\n", 1, true), "retours à la ligne du texte (\\n → ligne)")
check(s and s.data:find("font:SdfCaveat>Mon petit,^^", 1, true), "mise en page : le texte écrit sur la feuille, ^ pour les lignes")
check(env.getText == realGetText, "getText remis tel quel après l'affichage")
-- le serveur connaît le nom du dragon (fonction de l'autre partie de la 0.4) : il est noté sur la lettre
env.DragonBloodline.familyDragonName = function(p) return "Biscuit" end
local job2 = W.newPlayer({ profession = "dragonbloodline:dragonrider_job", name = "Darlene Pruitt" })
W.fire("OnNewGame", job2, nil)
local L2 = job2:letters()[1]
check(L2 and L2:getModData().DBL_dragon == "Biscuit", "nom du dragon noté sur la lettre (DBL_dragon)")
env.DragonBloodline.familyDragonName = function(p) return "Autre-Nom" end
s = show(W, L2, job2)
check(s and s.text:find("Biscuit viendra", 1, true) and s.data:find("Biscuit viendra", 1, true),
      "la lettre garde le nom noté à sa création (vue texte et vue feuille)")
-- lettre sans nom noté : le jeu du lecteur demande à DBL.familyDragonName
s = show(W, L[1], job)
check(s and s.text:find("Autre-Nom viendra", 1, true), "lettre sans nom noté : DBL.familyDragonName du lecteur")
-- nom avec des caractères de mise en page ; nom en clé de texte ; fonction en erreur
env.DragonBloodline.familyDragonName = function(p) return " <Gnôle>^{x} " end
s = show(W, L[1], job)
check(s and s.text:find("Gnôlex viendra", 1, true) and not s.data:find("<Gnôle", 1, true), "nom nettoyé (< > ^ { } retirés)")
env.DragonBloodline.familyDragonName = function(p) return "IGUI_DBL_DefaultDragonName" end
s = show(W, L[1], job)
check(s and s.text:find("Vieille-Rouille viendra", 1, true), "nom rendu en clé de texte IGUI_ : traduit")
env.DragonBloodline.familyDragonName = function(p) error("panne volontaire") end
s = show(W, L[1], job)
check(s and s.text:find("Vieille-Rouille viendra", 1, true), "DBL.familyDragonName en erreur : nom par défaut, pas de plantage")
env.DragonBloodline.familyDragonName = nil
-- fusion de la 0.4 : le serveur crée d'abord le dragon du compte (DBL.Server.ensureDragon) ; la lettre note le nom
-- donné par le joueur tel quel, ou la CLÉ du nom tiré au hasard, que le jeu du lecteur traduit dans sa langue
local ensured = 0
env.DragonBloodline.Server = { ensureDragon = function(p) ensured = ensured + 1; return { nameId = 7 } end }
local job3 = W.newPlayer({ profession = "dragonbloodline:dragonrider_job", name = "Earl Pruitt" })
W.fire("OnNewGame", job3, nil)
local L3 = job3:letters()[1]
check(ensured == 1, "le dragon du compte est créé avant la lettre (ensureDragon appelé une fois)")
check(L3 and L3:getModData().DBL_dragon == "IGUI_DBL_DragonName7", "nom tiré au hasard : la clé est notée, pas un texte traduit")
s = show(W, L3, job3)
local name7 = realGetText("IGUI_DBL_DragonName7")
check(s and name7 ~= "IGUI_DBL_DragonName7" and s.text:find(name7 .. " viendra", 1, true), "clé du nom traduite à la lecture : " .. tostring(name7))
env.DragonBloodline.Server = { ensureDragon = function(p) return { name = "Rhubarbe", nameId = 3 } end }
local job4 = W.newPlayer({ profession = "dragonbloodline:dragonrider_job", name = "Ada Pruitt" })
W.fire("OnNewGame", job4, nil)
check(job4:letters()[1] and job4:letters()[1]:getModData().DBL_dragon == "Rhubarbe", "nom donné par le joueur : noté tel quel")
env.DragonBloodline.Server = nil
-- un imprimé du jeu ne passe pas par notre remplissage
local flier = W.newItem("Base.Flier")
flier:getModData().printMedia = { id = "KnoxKnews_July1", title = "T", info = "I", text = "X" }
s = show(W, flier, job)
check(s and s.text == "X" and s.data == "I", "imprimé du jeu : textes du jeu intacts")
-- les autres imprimés du mod
for _, id in ipairs(MEDIA_ITEMS) do
    if id ~= "DBL_MamawLetter" then
        local it = W.newItem("DragonBloodline." .. id)
        s = show(W, it, job)
        check(s and s.title == TR.FR["Print_Media.json"]["Print_Media_" .. id .. "_title"] and #s.text > 100
              and not s.data:find("{texte}", 1, true), id .. " : titre, texte et feuille affichés")
    end
end
-- en anglais
local WE = newWorld({ lang = "EN" })
local pe = WE.newPlayer({ profession = "dragonbloodline:dragonrider_job" })
WE.fire("OnNewGame", pe, nil)
s = show(WE, pe:letters()[1], pe)
check(s and s.title == "Mamaw's Letter" and s.text:find("Old Rust will come", 1, true), "EN : « Mamaw's Letter », nom par défaut Old Rust")
-- le lecteur du jeu plante : getText est quand même remis
local WF = newWorld({ readerFails = true })
local pf = WF.newPlayer({ trait = true })
WF.fire("OnNewGame", pf, nil)
local realF = WF.env.getText
local okF = pcall(show, WF, pf:letters()[1], pf)
check(not okF and WF.env.getText == realF, "erreur dans le lecteur du jeu : getText remis quand même")
say("nom par défaut FR/EN, nom noté par le serveur, nom du lecteur, nom nettoyé, erreurs rattrapées, imprimés du jeu intacts")

-- 4f. chez un joueur de multijoueur, le fichier du serveur ne fait rien
local WC = newWorld({ mode = "client" })
check(WC.env.DragonBloodline.Lore.giveLetter == nil, "client : DBL_LoreServer.lua s'arrête tout de suite (isClient)")
check(not WC.handlers.OnNewGame and not WC.handlers.EveryOneMinute, "client : ni OnNewGame ni EveryOneMinute pour la lettre")
check(WC.parses == 0, "client : ItemPickerJava.Parse jamais appelé")

-- 4g. butin et option LoreLoot
local function lootCount(world, fullType)
    local n, w = 0, 0
    for list, t in pairs(world.env.ProceduralDistributions.list) do
        for i = 1, #t.items - 1 do
            if t.items[i] == fullType then n = n + 1; w = w + t.items[i + 1] end
        end
    end
    return n, w
end
local expected = {}
for ft, entries in pairs(env.DragonBloodline.Lore.LOOT) do
    local n, w = 0, 0
    for _, e in ipairs(entries) do n = n + 1; w = w + e[1] end
    expected[ft] = { n = n, w = w }
    local gn, gw = lootCount(W, ft)
    check(gn == n and math.abs(gw - w) < 1e-9, ft .. " : " .. n .. " entrées de butin attendues (poids " .. w .. "), " .. gn)
end
check(expected["DragonBloodline.DBL_MamawLetter"] == nil, "la Lettre de Mémé n'est pas du butin")
for _, id in ipairs({ "DBL_BiblePage", "DBL_NestNotebook", "DBL_EmberNote", "DBL_RiderManual1", "DBL_RiderManual2", "DBL_RiderManual3" }) do
    check(expected["DragonBloodline." .. id], id .. " : dans le butin")
end
check(W.env.ProceduralDistributions.list.BarnTools.items[1] == "Base.Vanilla", "objets du jeu gardés dans les listes")
-- l'option de la sauvegarde change : 0 → plus rien ; 2 → poids doublés ; une seule fois chaque entrée
W.env.SandboxVars.DragonBloodline.LoreLoot = 0
W.fire("OnInitGlobalModData", false)
local anyLeft = 0
for ft in pairs(expected) do anyLeft = anyLeft + lootCount(W, ft) end
check(anyLeft == 0, "LoreLoot = 0 : aucun objet de l'histoire dans le butin")
check(W.parses == 1, "solo : ItemPickerJava.Parse après le changement d'option")
W.env.SandboxVars.DragonBloodline.LoreLoot = 2
W.fire("OnInitGlobalModData", false)
W.fire("OnInitGlobalModData", false)
for ft, e in pairs(expected) do
    local n, w = lootCount(W, ft)
    check(n == e.n and math.abs(w - 2 * e.w) < 1e-9, ft .. " : LoreLoot = 2 → poids doublés, sans doublon")
end
check(W.parses == 2, "option inchangée au 2e chargement : pas de nouveau Parse")
say("6 objets dans %d listes ; option 0 = rien, 2 = poids doublés ; listes relues seulement si l'option change", (function()
    local n = 0; for _ in pairs(LOOT_LISTS) do n = n + 1 end; return n end)())

-- 4h. livres de compétence
local function bookChecks(world, wantPerk, what)
    local sb = world.env.SkillBook.DBL_DragonHandling
    if not check(sb ~= nil, what .. " : entrée SkillBook.DBL_DragonHandling") then return end
    check(sb.perk == wantPerk, what .. " : compétence des livres")
    -- comme ISReadABook:new (l. 491-503) : multiplicateur choisi d'après le niveau du livre
    local mult = { [1] = sb.maxMultiplier1, [3] = sb.maxMultiplier2, [5] = sb.maxMultiplier3, [7] = sb.maxMultiplier4, [9] = sb.maxMultiplier5 }
    local want = { 5, 8, 12 }
    for i, n in ipairs(BOOK_ITEMS) do
        local lvl = tonumber(ITEMS[n].LvlSkillTrained)
        check(mult[lvl] == want[i], what .. " : " .. n .. " multiplicateur " .. want[i] .. " (comme les livres d'élevage du jeu)")
        -- comme ISInventoryPaneContextMenu.lua l. 1061 : SkillBook[livre:getSkillTrained()].perk sans vérification
        check(world.env.SkillBook[ITEMS[n].SkillTrained].perk ~= nil, what .. " : menu clic droit sans plantage")
    end
end
bookChecks(W, "PERK_Husbandry", "sans DBL_DragonHandling (perks.txt absent)")
check(W.env.DragonBloodline.Lore.skillBookFallback == true, "repli sur l'Élevage signalé")
local WP = newWorld({ perk = "table" })
bookChecks(WP, WP.HANDLING, "avec Perks.DBL_DragonHandling")
local WS = newWorld({ perk = "fromString" })
bookChecks(WS, WS.HANDLING, "avec Perks.FromString seulement")
check(WS.env.DragonBloodline.Lore.handlingPerk() == WS.HANDLING and W.env.DragonBloodline.Lore.handlingPerk() == nil,
      "Perks.FromString rend Perks.MAX pour un nom inconnu : reconnu comme absent")
say("livres : niveaux 3-4, 5-6, 7-8 ; multiplicateurs 5, 8, 12 ; Élevage si la compétence manque, jamais de plantage")

-- ================================================================== 5. multijoueur (banc tests/mp)
print("== 5. multijoueur : la lettre vient du serveur, une fois")
local Harness = require("harness")
local Stubs = require("pz_stubs")
local Strict = require("strict")
local overrides = {
    ["shared/DragonBloodline/DBL_ModelData.lua"] = HERE .. "/fixtures/DBL_ModelData.lua",
    ["shared/DragonBloodline/DBL_SpriteData.lua"] = HERE .. "/fixtures/DBL_SpriteData.lua",
}
local H = Harness.new({ seed = 1, modRoot = ROOT, overrides = overrides,
    sandbox = { DragonBloodline = { WildDragons = 0, PassHours = 4, AttackChance = 0, AttackDamage = 1.0, RidersAreSafe = true,
                                    FlightSpeed = 1.0, BreathBurns = true, GroundFires = true, LoreLoot = 1.0 } } })
H.itemOnCreate = ON_CREATE
local okMP, errMP = xpcall(function()
    local S = H:startServer()
    local A = H:connect("A", { id = 3, user = "joueurA", name = "Ada Pruitt", x = 100.5, y = 100.5, trait = true })   -- d'avant la 0.4
    local B = H:connect("B", { id = 7, user = "joueurB", name = "Bob Smith", x = 104.5, y = 100.5 })                -- ordinaire
    local C = H:connect("C", { id = 12, user = "joueurC", name = "Earl Pruitt", x = 100.5, y = 106.5,
                                profession = "dragonbloodline:dragonrider_job", trait = true })                    -- nouveau Dragonnier
    local function letters(p) return p:getInventory():getCountType("DragonBloodline.DBL_MamawLetter") end
    local sA, sB, sC = S.players[3], S.players[7], S.players[12]
    -- création du personnage de C : OnNewGame sur le serveur (CreatePlayerPacket.processServer) ; le jeu de C le
    -- reçoit aussi (IsoWorld.init), où le fichier du serveur ne tourne pas
    S:fire("OnNewGame", sC, nil)
    C:fire("OnNewGame", C.localPlayer, nil)
    H:health()
    check(letters(sC) == 1, "C (nouveau Dragonnier) : 1 lettre créée par le serveur, " .. letters(sC))
    check(letters(C.localPlayer) == 0, "C : son propre jeu ne crée pas de lettre")
    local item = sC:getInventory():getItems():get(0)
    check(item:getModData().printMedia and item:getModData().printMedia.id == "DBL_MamawLetter", "lettre de C : printMedia posé par OnCreate sur le serveur")
    -- quelques minutes de jeu : A (d'avant la 0.4) reçoit la sienne, envoyée à son jeu ; B rien ; C pas une 2e
    H:run(12)
    check(letters(sA) == 1, "A (trait, d'avant la 0.4) : 1 lettre sur le serveur, " .. letters(sA))
    check(letters(A.localPlayer) == 1, "A : la lettre arrive dans l'inventaire de son jeu (sendAddItemToContainer)")
    local la = A.localPlayer:getInventory():getItems():get(0)
    check(la and la:getModData().printMedia and la:getModData().printMedia.id == "DBL_MamawLetter", "A : la donnée printMedia suit l'objet")
    check(letters(sB) == 0 and letters(B.localPlayer) == 0, "B (ordinaire) : aucune lettre")
    check(letters(sC) == 1, "C : toujours 1 lettre (pas de 2e par le rattrapage)")
    H:run(12)
    local sends, fromClients = 0, 0
    for _, e in ipairs(H.itemSends or {}) do
        if e.proc == "S" then sends = sends + 1 else fromClients = fromClients + 1 end
    end
    check(letters(sA) == 1 and letters(A.localPlayer) == 1, "A : toujours 1 lettre après 24 s")
    check(sends == 1 and fromClients == 0, "un seul envoi, par le serveur (" .. sends .. " du serveur, " .. fromClients .. " des joueurs)")
    for _, c in ipairs({ A, B, C }) do
        check(c.handlers.OnNewGame == nil or #c.handlers.OnNewGame == 0, c.name .. " : aucun gestionnaire OnNewGame chez le joueur")
    end
    -- affichage chez A : le lecteur du jeu (simulé) et notre remplissage
    local shown
    A.env.ISReadABook = { displayPrintMedia = function(self)
        local val = self.item:getModData().printMedia
        shown = { text = A.env.getText(val.text), data = A.env.getText(val.info) }
    end }
    check(A.env.DragonBloodline.Lore.wrapReader() == true, "A : lecteur enveloppé")
    A.env.ISReadABook.displayPrintMedia({ item = la, character = A.localPlayer })
    check(shown and shown.text == "Print_Text_DBL_MamawLetter_info" and shown.data == "Print_Media_DBL_MamawLetter_info",
          "A : (le banc multijoueur rend les clés telles quelles) clés du texte et de la mise en page demandées")
    H:health()
    say("serveur : lettre de C à la création, de A une minute après sa connexion, envoyée à A seul ; B rien ; aucun doublon")
end, function(e) if Harness.isFailure(e) then return e.msg end return debug.traceback(tostring(e), 2) end)
check(okMP, "banc multijoueur : " .. tostring(errMP))

-- ---------------------------------------------------------------- 6. textes écrits dans le code Lua
-- Un caractère non ASCII dans une chaîne du code Lua s'affiche « ? » en jeu (test de la 0.4.0 : « Suie ? endurance
-- 80 % ? feu 1/3 », séparateur « · ») ; les textes accentués passent par les traductions (JSON).
print("== 6. pas de caractère non ASCII dans les chaînes du code Lua")
do
    local p = io.popen('find "' .. ROOT .. '" -name "*.lua" -not -path "*/Translate/*"')
    local nFiles, bad = 0, {}
    for f in p:lines() do
        nFiles = nFiles + 1
        local n = 0
        for line in io.lines(f) do
            n = n + 1
            local code = line:gsub("%-%-.*$", "")
            if code:find("[\128-\255]") and code:find("[\"']") then table.insert(bad, f:gsub("^.*/lua/", "") .. ":" .. n) end
        end
    end
    p:close()
    check(#bad == 0, "caractères non ASCII dans des chaînes du code (affichés « ? » en jeu) : " .. table.concat(bad, ", "))
    say("%d fichiers Lua relus", nFiles)
end

-- ---------------------------------------------------------------- 7. opérateur « % » (0.6)
-- Dans le Lua du jeu (Kahlua), « a % b » garde le signe de a (KahluaThread.primitiveMath : a - (int)(a / b) * b) :
-- -1 % 8 y vaut -1, et 7 en Lua 5 (les bancs ne peuvent pas le voir). Le mod utilise DBL.wrap pour un nombre qui peut
-- être négatif ; « % » n'est permis que sur ces nombres toujours positifs (compteurs, temps d'animation).
print("== 7. opérateur « % » seulement sur des nombres positifs (Kahlua garde le signe)")
do
    local ALLOWED = { "Ride.stoodUp % 20", "Ride.inRoom % 20", "Ride.noSquare % 40",   -- compteurs
                      "math.floor(a.t * info.fps) % info.n",                            -- temps d'animation (>= 0)
                      "warm.i % #list", "f % cols", "floor(p.age * 30)) % 30", "p.seed % 8" }   -- index, âge, tirage
    local p = io.popen('find "' .. ROOT .. '" -name "*.lua" -not -path "*/Translate/*"')
    local bad, uses = {}, 0
    for f in p:lines() do
        local n = 0
        for line in io.lines(f) do
            n = n + 1
            local code = line:gsub('"[^"]*"', '""'):gsub("'[^']*'", "''"):gsub("%-%-.*$", "")
            if code:find("%", 1, true) then
                uses = uses + 1
                local ok = false
                for _, a in ipairs(ALLOWED) do if code:find(a, 1, true) then ok = true end end
                if not ok then table.insert(bad, f:gsub("^.*/lua/", "") .. ":" .. n) end
            end
        end
    end
    p:close()
    check(#bad == 0, "« % » sur un nombre qui peut être négatif (Kahlua garde le signe : utiliser DBL.wrap) : "
        .. table.concat(bad, ", "))
    say("%d usage(s) de « %% », tous sur des nombres positifs", uses)
end

print(failures == 0 and "OK" or ("ÉCHEC : " .. failures .. " vérification(s)"))
os.exit(failures == 0 and 0 or 1)
