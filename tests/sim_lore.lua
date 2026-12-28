-- Banc d'essai hors jeu de l'HISTOIRE de Dragon Bloodline (0.4, « Les Familles du Creux ») : objets à lire, textes,
-- Lettre de Mémé donnée une seule fois et par le serveur, nom du dragon dans la lettre, butin, livres de compétence.
--
-- Usage : lua tests/sim_lore.lua <dossier media/lua du mod> [dossier media du jeu]
--   Le dossier du jeu (par défaut celui de Steam sur Mac) sert à vérifier que les icônes, modèles 3D et listes de
--   butin cités existent vraiment dans le jeu ; sans lui, ces vérifications sont sautées (le reste tourne).
--
-- Parties :
--   1. scripts des objets (scripts/DragonBloodline/DBL_Lore.txt) : champs connus du jeu, valeurs ;
--   2. traductions (fichiers JSON du mod, 0.6 : EN, FR, ES et ses copies ES_MX / ES_CL, PTBR, RU, CN) : JSON valide,
--      pas de clé en double, mêmes clés que EN, toutes les clés citées présentes, Mod.json, copies ES_MX / ES_CL, CN
--      sans papiers, textes de 4 à 10 lignes qui tiennent sur la feuille (mesurés avec les polices .fnt du jeu, comme
--      le banc dev/test_lore.lua de Knox Visitor), caractères présents dans les polices des papiers, tampon sur la
--      feuille, conseils de chargement sur une ligne, repères {dragon} / {texte} ;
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
                NumLevelsTrained = true, NumberOfPages = true, SkillTrained = true,
                FireFuelRatio = true }     -- 0.10 : la cassette, comme VHS_Home du jeu (generated/items/normal.txt)
-- objets à lire (OnCreate = DragonBloodline.Lore.onCreate) ; 0.8 : cinq de plus
local MEDIA_ITEMS = { "DBL_MamawLetter", "DBL_BiblePage", "DBL_NestNotebook", "DBL_EmberNote", "DBL_EmberCopy",
                      "DBL_LandDeed", "DBL_PublisherLetter", "DBL_FarrierLedger", "DBL_LimeLabel" }
-- 0.8 : les variantes d'un même objet (Lore.VARIANTS, carnet de Knox Visitor) : identifiant d'imprimé → objet
local VARIANT_OF = { DBL_Registry_Sexton = "DBL_BiblePage", DBL_Registry_Spurlock = "DBL_BiblePage",
                     DBL_Registry_Akers = "DBL_BiblePage", DBL_NestNotebook_Knox = "DBL_NestNotebook" }
-- tous les imprimés : ceux des objets, puis les variantes
local MEDIA_IDS = {}
for _, id in ipairs(MEDIA_ITEMS) do MEDIA_IDS[#MEDIA_IDS + 1] = id end
for _, id in ipairs({ "DBL_Registry_Sexton", "DBL_Registry_Spurlock", "DBL_Registry_Akers", "DBL_NestNotebook_Knox" }) do
    MEDIA_IDS[#MEDIA_IDS + 1] = id
end
local function itemOf(id) return VARIANT_OF[id] or id end
-- 0.8 : les feuillets du Registre nomment des dragons parmi les 30 noms du mod (IGUI_DBL_DragonName<n>) : le même
-- nom que IG_UI dans chaque langue
local REGISTRY_NAMES = { DBL_BiblePage = { 1, 2 }, DBL_Registry_Sexton = { 5 }, DBL_Registry_Spurlock = { 4 },
                         DBL_Registry_Akers = { 23, 1 } }
-- objets sans texte à lire (0.8 : la courtepointe, un souvenir)
local PLAIN_ITEMS = { DBL_ShowingQuilt = true }
-- 0.10 : la cassette « Films de famille 1958-1966 », une VHS comme VHS_Home du jeu, mais SANS MediaCategory (le butin
-- du jeu lui donnerait une cassette au hasard, ou la retirerait : ItemPickerJava.doRollItemInternal) ; sa cassette
-- est posée par OnCreate (DBL_Films.lua)
local TAPE_ITEMS = { DBL_FamilyFilms = true }
local BOOK_ITEMS = { "DBL_RiderManual1", "DBL_RiderManual2", "DBL_RiderManual3" }
local ON_CREATE = {}                       -- nom complet → fonction OnCreate (pour les objets créés par les bancs)
local nItems = 0
for name, f in pairs(ITEMS) do
    nItems = nItems + 1
    for k in pairs(f) do check(KNOWN[k], name .. " : champ inconnu du jeu " .. k) end
    for _, k in ipairs({ "DisplayCategory", "ItemType", "Weight", "Icon", "WorldStaticModel", "Tooltip" }) do
        check(f[k] ~= nil, name .. " : champ " .. k .. " manquant")
    end
    if TAPE_ITEMS[name] then
        check(f.ItemType == "base:normal" and f.OnCreate == "DragonBloodline.Films.onCreate" and f.ReadType == nil
              and f.StaticModel == nil and f.MediaCategory == nil and f.Icon == "Cassette3" and f.WorldStaticModel == "VHSBox3",
              name .. " : cassette (base:normal, OnCreate = DragonBloodline.Films.onCreate, pas de MediaCategory, "
              .. "icône et modèle de VHS_Home)")
    elseif PLAIN_ITEMS[name] then
        check(f.ItemType == "base:normal" and f.OnCreate == nil and f.ReadType == nil,
              name .. " : souvenir sans texte (base:normal, ni OnCreate ni ReadType)")
    else
        check(f.ItemType == "base:literature", name .. " : ItemType = base:literature attendu")
        check(f.StaticModel ~= nil, name .. " : champ StaticModel manquant")
    end
    check(tonumber(f.Weight) and tonumber(f.Weight) > 0, name .. " : poids")
    if f.OnCreate then ON_CREATE[MODULE .. "." .. name] = f.OnCreate end
end
check(nItems == 14, "14 objets attendus (0.10), " .. nItems .. " trouvés")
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

-- ================================================================== 1 bis. objets à usages, version
-- (0.9.0, essai en jeu du 2026-12-06) Un objet à usages utilisé par le serveur (UseAndSync) arrive chez le joueur par
-- le paquet ItemStats : le serveur envoie usages × UseDelta (getCurrentUsesFloat, en flottant 32 bits) et le joueur
-- refait usages = (int)(getMaxUses() × cette valeur) (ItemStatsPacket.applyItemStats, troncature ; getMaxUses =
-- floor(1 / UseDelta), DrainableComboItem). Avec UseDelta = 0.33, 3 × 0,66 = 1,98 → 1 : le joueur voyait un usage de
-- moins que le serveur. La valeur doit survivre à ce calcul pour chaque nombre d'usages.
print("== 1 bis. objets à usages (DBL_Crafts.txt) et numéro de version")
local function f32(x) return (string.unpack("f", string.pack("f", x))) end
local function trunc(x) return x >= 0 and math.floor(x) or -math.floor(-x) end
local craftsSrc = readFile(MEDIA .. "/scripts/DragonBloodline/DBL_Crafts.txt")
assert(craftsSrc, "introuvable : scripts/DragonBloodline/DBL_Crafts.txt")
local _, CRAFT_ITEMS = parseScript(craftsSrc)
local nDrain = 0
for name, f in pairs(CRAFT_ITEMS) do
    if f.ItemType == "base:drainable" then
        nDrain = nDrain + 1
        local d = f32(tonumber(f.UseDelta) or 0)
        check(d > 0, name .. " : UseDelta")
        local maxUses = math.floor(f32(1 / d))
        local bad = {}
        for u = 1, maxUses do
            local seen = trunc(f32(maxUses * f32(u * d)))
            if seen ~= u then table.insert(bad, u .. "→" .. seen) end
        end
        check(#bad == 0, name .. " : UseDelta = " .. tostring(f.UseDelta) .. " : le joueur verrait " .. table.concat(bad, ", ")
              .. " usages après UseAndSync (ItemStatsPacket : troncature)")
        check(f.ReplaceOnDeplete ~= nil, name .. " : ReplaceOnDeplete attendu")
        -- 0.10.26 : « Tout combiner » du jeu tronque les usages (ISConsolidateDrainable : 1 + 1 en rendait 1)
        check(f.cantBeConsolided == "true", name .. " : cantBeConsolided = true attendu (deux jarres réunies perdent un soin)")
        if #bad == 0 then say("%s : UseDelta %s → %d usages, synchro du joueur juste", name, f.UseDelta, maxUses) end
    end
end
check(nDrain == 1, "1 objet à usages attendu (onguent au saindoux), " .. nDrain .. " trouvé(s)")
-- 0.10.1 (essai en jeu du 2026-12-06) : chaque ingrédient consommé porte flags[ItemCount] (sans lui, le jeu compte la
-- nourriture en portions : « 3 camomilles séchées » prenaient 3 % d'une seule), et un contenant consommé (la jarre) est
-- détruit vide (mode:destroy, flags[IsEmpty]) : sinon il restait, et l'onguent fini en rendait un deuxième.
local CONTAINERS = { "Base.ClayJar" }
local nRec, nIn = 0, 0
for rname, body in craftsSrc:gsub("/%*.-%*/", ""):gmatch("craftRecipe%s+([%w_]+)%s*(%b{})") do
    nRec = nRec + 1
    local inputs = body:match("inputs%s*(%b{})") or "{}"
    for line in inputs:sub(2, -2):gmatch("[^\n]+") do
        local what = line:match("^%s*item%s+%d+%s+(.-)%s*,%s*$")
        if what then
            nIn = nIn + 1
            local flags = what:match("flags%[([^%]]*)%]") or ""
            if not what:find("mode:keep", 1, true) then
                check(flags:find("ItemCount", 1, true) ~= nil, rname .. " : flags[ItemCount] attendu sur « " .. what .. " »")
            end
            for _, t in ipairs(CONTAINERS) do
                if what:find(t, 1, true) then
                    check(what:find("mode:destroy", 1, true) ~= nil and flags:find("IsEmpty", 1, true) ~= nil,
                          rname .. " : " .. t .. " : mode:destroy et flags[IsEmpty] attendus")
                end
            end
        end
    end
end
check(nRec == 3 and nIn == 10, "3 recettes et 10 ingrédients attendus : " .. nRec .. " et " .. nIn)
say("recettes : %d, %d ingrédients comptés en objets entiers, jarre détruite vide", nRec, nIn)
-- Le numéro de version du code (envoyé dans « hello ») suit celui de mod.info (oublié en 0.9.0 avant l'essai en jeu).
local modInfo = readFile(MEDIA .. "/../mod.info") or ""
local modVersion = modInfo:match("modversion=([%d%.]+)")
local coreVersion = (readFile(MEDIA .. "/lua/shared/DragonBloodline/DBL_Core.lua") or ""):match('DBL%.VERSION%s*=%s*"([^"]+)"')
check(modVersion ~= nil and modVersion == coreVersion, "DBL.VERSION (" .. tostring(coreVersion) .. ") = modversion de mod.info ("
      .. tostring(modVersion) .. ") attendu")
say("version %s (mod.info et DBL_Core.lua)", tostring(modVersion))

-- ================================================================== 2. traductions
print("== 2. traductions (EN, FR, ES, ES_MX, ES_CL, AR, PTBR, RU, CN)")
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
-- Langues du mod (0.6) : EN, FR, ES et ses copies ES_MX / ES_CL / AR, PTBR, RU, CN.
-- COPIES : ES_MX, ES_CL et AR sont des copies exactes de ES (sans copie, ces joueurs verraient l'anglais : leur
-- language.json n'a pas de « base », Translator.forLanguageStack, jeu 42.22.2).
-- PAPERLESS : pas de Print_Media ni de Print_Text. Le jeu écrit les papiers (PZAPI/ui/organisms/PrintMedia.lua) avec
-- les polices SDF de media/fonts/ (SdfCaveat et SdfOldRegular sur la feuille, SdfOldBold pour le tampon et le titre,
-- SdfRegular pour la vue « texte » et la barre de la fenêtre), qu'aucune langue ne remplace et qui n'ont aucun
-- caractère chinois : rien n'est dessiné (feuille) ou « ? » (SdfRegular), AtomUIText.updateInternalValues. Le joueur
-- chinois lit les papiers en anglais (repli clé par clé), avec le nom de son dragon : les 30 noms CN restent en
-- lettres latines, comme les noms des survivants dans le chinois du jeu (SurvivorNames.json).
local LANGS = { "EN", "FR", "ES", "ES_MX", "ES_CL", "AR", "PTBR", "RU", "CN" }
local COPIES = { ES_MX = "ES", ES_CL = "ES", AR = "ES" }
local PAPERLESS = { CN = true }
local function rulesOf(lang) return COPIES[lang] or lang end
-- le Creux dans chaque langue (glossaire du mod : ~/.claude/skills/pz-mod-docs/references/glossaire-dragon.md)
local HOLLOW = { EN = "Hollow", FR = "Creux", ES = "Hondonada", PTBR = "Grota", RU = "Лощин", CN = "山坳" }
local TR = {}                                 -- TR[langue][fichier] = table
local FILES = { "UI.json", "IG_UI.json", "ContextMenu.json", "Sandbox.json", "ItemName.json", "Tooltip.json",
                "Print_Media.json", "Print_Text.json", "Recorded_Media.json" }   -- 0.10 : la cassette (toutes les langues)
local PAPER_FILES = { ["Print_Media.json"] = true, ["Print_Text.json"] = true }
local function expected(lang, file) return not (PAPERLESS[lang] and PAPER_FILES[file]) end
local TDIR = ROOT .. "/shared/Translate/"
-- dossiers de langue : exactement LANGS (une langue ajoutée doit l'être aussi ici), jamais de language.json (il
-- remplacerait la langue du jeu : Languages.loadTranslateDirectory)
do
    local want, found = {}, {}
    for _, l in ipairs(LANGS) do want[l] = true end
    local p = io.popen('ls "' .. TDIR .. '"')
    for d in p:lines() do
        found[d] = true
        check(want[d], "dossier de langue inattendu : Translate/" .. d .. " (l'ajouter à LANGS dans ce banc)")
    end
    p:close()
    for _, l in ipairs(LANGS) do
        check(found[l], "dossier de langue manquant : Translate/" .. l)
        check(not exists(TDIR .. l .. "/language.json"), l .. "/language.json : il remplacerait la langue du jeu")
    end
end
for _, lang in ipairs(LANGS) do
    TR[lang] = {}
    for _, file in ipairs(FILES) do
        local src = readFile(TDIR .. lang .. "/" .. file)
        if not expected(lang, file) then
            check(src == nil, lang .. "/" .. file .. " : pas de papiers dans cette langue (les polices des papiers n'en ont "
                .. "aucun caractère : feuille vide, « ? » dans la vue texte ; le joueur lit l'anglais)")
        elseif check(src ~= nil, "fichier manquant : " .. lang .. "/" .. file) then
            local ok, obj, _, dup = pcall(parseJSON, src, lang .. "/" .. file)
            if check(ok, tostring(obj)) then
                check(#dup == 0, lang .. "/" .. file .. " : clé en double " .. table.concat(dup or {}, ", "))
                TR[lang][file] = obj
            end
        end
    end
end
-- Mod.json : nom et description de la liste des mods dans la langue du joueur (Translator.readModTranslation) ; le
-- nom du mod reste « Dragon Bloodline » partout ; EN n'en a pas besoin (mod.info est en anglais)
for _, lang in ipairs(LANGS) do
    local src = readFile(TDIR .. lang .. "/Mod.json")
    if lang == "EN" then
        check(src == nil, "EN/Mod.json : inutile, le nom et la description anglais sont ceux de mod.info")
    elseif check(src ~= nil, lang .. "/Mod.json manquant : description de la liste des mods") then
        local ok, obj = pcall(parseJSON, src, lang .. "/Mod.json")
        if check(ok, tostring(obj)) then
            for k in pairs(obj) do
                check(k == "name" or k == "description", lang .. "/Mod.json : clé « " .. k .. " » (seulement name, description)")
            end
            check(obj.name == "Dragon Bloodline", lang .. "/Mod.json : le nom du mod reste « Dragon Bloodline »")
            check((obj.description or ""):match("%S"), lang .. "/Mod.json : une description non vide")
        end
    end
end
-- copies : ES_MX, ES_CL et AR = ES, fichier pour fichier
for copy, base in pairs(COPIES) do
    local list = { "Mod.json" }
    for _, f in ipairs(FILES) do list[#list + 1] = f end
    for _, f in ipairs(list) do
        check(readFile(TDIR .. copy .. "/" .. f) == readFile(TDIR .. base .. "/" .. f), copy .. "/" .. f .. " : copie exacte de " .. base .. " attendue")
    end
end
-- mêmes clés que EN, textes non vides
local nKeys = 0
for _, file in ipairs(FILES) do
    local en = TR.EN[file] or {}
    for _ in pairs(en) do nKeys = nKeys + 1 end
    for _, lang in ipairs(LANGS) do
        local t = TR[lang][file]
        if lang ~= "EN" and expected(lang, file) then
            t = t or {}
            for k in pairs(en) do check(t[k] ~= nil, lang .. "/" .. file .. " : clé manquante " .. k) end
            for k in pairs(t) do check(en[k] ~= nil, lang .. "/" .. file .. " : clé en trop " .. k) end
        end
        for k, v in pairs(t or {}) do check(v ~= "", lang .. "/" .. file .. " : texte vide pour " .. k) end
    end
end
local function need(file, key)
    for _, lang in ipairs(LANGS) do
        if expected(lang, file) then
            check(TR[lang][file] and TR[lang][file][key], lang .. "/" .. file .. " : clé " .. tostring(key) .. " manquante")
        end
    end
end
-- clés citées par les scripts et le code
for name, f in pairs(ITEMS) do
    need("ItemName.json", MODULE .. "." .. name)
    need("Tooltip.json", f.Tooltip)
end
for _, id in ipairs(MEDIA_IDS) do
    need("Print_Media.json", "Print_Media_" .. id .. "_title")
    need("Print_Media.json", "Print_Media_" .. id .. "_info")
    need("Print_Text.json", "Print_Text_" .. id .. "_info")
end
for _, k in ipairs({ "UI_prof_DBL_DragonRider", "UI_profdesc_DBL_DragonRider", "UI_trait_DBL_DragonRider",
                     "UI_trait_DBL_DragonRiderDesc", "UI_quick_tip_DBL_1", "UI_quick_tip_DBL_2", "UI_quick_tip_DBL_3",
                     "UI_quick_tip_DBL_4", "UI_quick_tip_DBL_5", "UI_quick_tip_joke_DBL_1" }) do need("UI.json", k) end
need("IG_UI.json", "IGUI_DBL_DefaultDragonName")
need("IG_UI.json", "IGUI_DBL_NewDragon")
need("IG_UI.json", "IGUI_LiteratureUI_RecordedMedia_DBL-VHS")   -- 0.10.19 : onglet de la cassette (fenêtre Littérature du jeu)
need("Sandbox.json", "Sandbox_DragonBloodline_LoreLoot")
need("Sandbox.json", "Sandbox_DragonBloodline_LoreLoot_tooltip")
-- six conseils de l'écran de chargement (le jeu prend toutes les clés UI_quick_tip…, GameLoadingState ; 0.8 : deux de plus)
for _, lang in ipairs(LANGS) do
    local n = 0
    for k in pairs(TR[lang]["UI.json"] or {}) do if k:match("^UI_quick_tip.*DBL") then n = n + 1 end end
    check(n == 6, lang .. " : 6 conseils d'écran de chargement attendus, " .. n)
    check(((TR[lang]["UI.json"] or {})["UI_trait_DBL_DragonRiderDesc"] or ""):find(HOLLOW[rulesOf(lang)] or "?", 1, true),
        lang .. " : la description du trait parle du Creux (" .. tostring(HOLLOW[rulesOf(lang)]) .. ")")
end
-- bulles des moodles du dragon : DBL_Moodles.splitTip coupe le titre au premier « / » ; autant de « / » qu'en EN
-- (« Souffle : %1 / %2 » ferait du nombre de souffles une description)
for _, lang in ipairs(LANGS) do
    for k, v in pairs(TR[lang]["IG_UI.json"] or {}) do
        if k:match("^IGUI_DBL_Moodle_") then
            local _, n = v:gsub(" / ", "")
            local _, nEN = ((TR.EN["IG_UI.json"] or {})[k] or ""):gsub(" / ", "")
            check(n == nEN, lang .. " " .. k .. " : " .. nEN .. " séparateur(s) « / » attendu(s) (titre / description), " .. n)
        end
    end
end
-- 0.10.28 : ce qu'on lit aussi en nourrissant ou en soignant le dragon d'un AUTRE ne dit pas « ton dragon »
do
    local YOURS = { FR = "[Tt]on dragon", EN = "[Yy]our dragon", ES = "[Tt]u dragón", PTBR = "[Ss]eu dragão", RU = "[Вв]?аш дракон", CN = "你的龙" }
    for _, lang in ipairs(LANGS) do
        local ig = TR[lang]["IG_UI.json"] or {}
        for _, k in ipairs({ "NotHungry", "Fed", "NotMeat", "MeatRotten", "NotHurt", "AlreadyCalm", "CareFlying", "CareTooFar", "OnFoot",
            "SheetInfo", "NotLanded", "TooFar" }) do
            local v = ig["IGUI_DBL_" .. k]
            check(v and not v:find(YOURS[rulesOf(lang)] or "?") and not v:find("свое"), lang .. " IGUI_DBL_" .. k .. " : dit aussi d'un dragon d'autrui : " .. tostring(v))
        end
        -- montrés aussi au pied d'un dragon posé, ou en selle au sol : pas d'ordre de se poser
        local tip = tostring(ig.IGUI_DBL_Moodle_Hunger_2) .. tostring(ig.IGUI_DBL_Moodle_Stamina_2)
        for _, w in ipairs({ "Pose%-toi", "Land ", "Aterriza", "Pouse", "[Сс]ядьте", "садитесь", "落地" }) do
            check(not tip:find(w), lang .. " : affamé ou essoufflé, « pose-toi » dit à quelqu'un déjà au sol")
        end
    end
end
-- le nom par défaut du dragon est le premier des 30 noms (la Bible de famille parle de lui et de Suie)
for _, lang in ipairs(LANGS) do
    local ig = TR[lang]["IG_UI.json"] or {}
    check(ig.IGUI_DBL_DefaultDragonName == ig.IGUI_DBL_DragonName1, lang .. " : nom par défaut = IGUI_DBL_DragonName1")
    for id, nums in pairs(REGISTRY_NAMES) do
        local page = (TR[lang]["Print_Text.json"] or {})["Print_Text_" .. id .. "_info"]
        if page then
            for _, n in ipairs(nums) do
                local name = ig["IGUI_DBL_DragonName" .. n]
                check(name and page:find(name, 1, true), lang .. " " .. id .. " : le feuillet nomme le dragon " .. n
                    .. " comme IG_UI (" .. tostring(name) .. ")")
            end
        end
    end
end
-- 0.8 : règles de l'histoire (comme le banc de Knox Visitor) : pas de magie, pas d'explication du virus, pas de mot
-- d'ovni, pas de légende amérindienne, dans les papiers, les infobulles et les messages FR et EN
do
    local BANNED = {
        FR = { "ovni", "extraterrestre", "soucoupe", "martien", "magie", "magique", "sortilège", "virus", "indien",
               "indienne", "cherokee", "shawnee" },
        EN = { "ufo", "alien", "saucer", "martian", "magic", "spell", "virus", "indian", "cherokee", "shawnee" },
    }
    for lang, words in pairs(BANNED) do
        for _, file in ipairs({ "Print_Text.json", "Tooltip.json", "IG_UI.json", "UI.json", "ItemName.json",
                                "Recorded_Media.json", "Sandbox.json" }) do
            for k, v in pairs(TR[lang][file] or {}) do
                local low = " " .. v:lower():gsub("[%p%c]", " ") .. " "
                for _, w in ipairs(words) do
                    check(not low:find(" " .. w .. " ", 1, true), lang .. " " .. k .. " : mot interdit par les règles de l'histoire : " .. w)
                end
            end
        end
    end
end

-- 0.10 : la radio du Creux et la cassette. Radio.EN (repli d'un serveur sans les traductions du mod) = le texte de
-- Translate/EN/IG_UI.json ; toutes les clés citées par DBL_Radio.lua dans toutes les langues ; « %1 » (le nom de zone de
-- l'AEBS du jeu) une fois dans chaque ligne de l'AEBS ; pas de « [ » (balises de texte du jeu, [img=…], [col=…]) ;
-- la cassette a ses LINES lignes, un titre et un nom dans chaque langue ; WHIPPOORWILL n'est jamais nommé.
do
    local src = readFile(ROOT .. "/shared/DragonBloodline/DBL_Radio.lua") or ""
    local en, nEN = {}, 0
    for k, v in src:gmatch('\n%s+(IGUI_DBL_[%w_]+) = "(.-)",') do en[k] = v; nEN = nEN + 1 end
    check(nEN == 28, "DBL_Radio.lua : 28 textes anglais de repli attendus (Radio.EN), " .. nEN)
    local used = {}
    for k in src:gmatch('"(IGUI_DBL_[%w_]+)"') do used[k] = true end
    for k in pairs(used) do
        check(en[k] ~= nil, "DBL_Radio.lua : clé " .. k .. " sans texte anglais de repli dans Radio.EN")
        need("IG_UI.json", k)
    end
    for k, v in pairs(en) do
        check((TR.EN["IG_UI.json"] or {})[k] == v, "Radio.EN." .. k .. " = Translate/EN/IG_UI.json attendu")
    end
    local fsrc = readFile(ROOT .. "/shared/DragonBloodline/DBL_Films.lua") or ""
    local nLines = tonumber(fsrc:match("Films%.LINES = (%d+)") or "")
    check(nLines == 10, "DBL_Films.lua : Films.LINES = 10")
    local rmKeys = { "RM_DBL_Films_Item", "RM_DBL_Films_Title" }
    for i = 1, nLines or 0 do rmKeys[#rmKeys + 1] = "RM_DBL_Films_" .. i end
    for _, k in ipairs(rmKeys) do need("Recorded_Media.json", k) end
    local nRM = 0
    for _ in pairs(TR.EN["Recorded_Media.json"] or {}) do nRM = nRM + 1 end
    check(nRM == #rmKeys, "EN/Recorded_Media.json : " .. #rmKeys .. " clés attendues (la cassette), " .. nRM)
    for _, lang in ipairs(LANGS) do
        local ig = TR[lang]["IG_UI.json"] or {}
        for _, k in ipairs({ "IGUI_DBL_AEBS_Contact", "IGUI_DBL_AEBS_Livestock", "IGUI_DBL_AEBS_LowAir" }) do
            local _, n = (ig[k] or ""):gsub("%%1", "")
            check(n == 1, lang .. " " .. k .. " : « %1 » (nom de zone de l'AEBS) une fois, " .. n)
        end
        for k in pairs(en) do
            check(not (ig[k] or ""):find("[", 1, true), lang .. " " .. k .. " : pas de « [ » (balises de texte du jeu)")
        end
        for _, k in ipairs(rmKeys) do
            check(not ((TR[lang]["Recorded_Media.json"] or {})[k] or ""):find("[", 1, true),
                  lang .. " " .. k .. " : pas de « [ » (balises de texte du jeu)")
        end
        for _, file in ipairs(FILES) do
            for k, v in pairs(TR[lang][file] or {}) do
                check(not v:lower():find("whippoorwill", 1, true), lang .. " " .. k .. " : WHIPPOORWILL n'est jamais nommé ici")
            end
        end
    end
    say("radio : %d textes de repli = EN, %d clés citées dans les %d langues ; cassette : %d lignes", nEN,
        (function() local n = 0; for _ in pairs(used) do n = n + 1 end; return n end)(), #LANGS, nLines or 0)
    -- serveur dédié (il ne charge pas les traductions des mods) : Radio.parseJson lit nos IG_UI.json comme le jeu,
    -- Radio.LANGS = nos dossiers de langue, Radio.ZONE_EN = les côtés de la carte de Translate/EN/DynamicRadio.json
    local pj = src:match("\n(function Radio%.parseJson%(s%).-\nend)\n")
    local Radio = {}
    local okL = pj and pcall(function() (loadstring or load)("local Radio = ...\n" .. pj)(Radio) end)
    local nRead = 0
    if check(okL and type(Radio.parseJson) == "function", "DBL_Radio.lua : Radio.parseJson introuvable ou illisible") then
        for _, lang in ipairs(LANGS) do
            local mine = Radio.parseJson(readFile(TDIR .. lang .. "/IG_UI.json") or "")
            local ref, nM, nR = TR[lang]["IG_UI.json"] or {}, 0, 0
            for k, v in pairs(ref) do nR = nR + 1; check(mine[k] == v, lang .. " " .. k .. " : Radio.parseJson lit autre chose") end
            for _ in pairs(mine) do nM = nM + 1 end
            check(nM == nR, lang .. "/IG_UI.json : Radio.parseJson lit " .. nM .. " clés, le fichier en a " .. nR)
            nRead = nRead + nM
        end
    end
    local rl = {}
    for l in (src:match("Radio%.LANGS = {(.-)}") or ""):gmatch("([%u_]+) = true") do rl[l] = true end
    for _, l in ipairs(LANGS) do check(rl[l], "Radio.LANGS : langue " .. l .. " oubliée") ; rl[l] = nil end
    for l in pairs(rl) do check(false, "Radio.LANGS : langue " .. l .. " sans dossier Translate") end
    local zsrc = readFile(GAME .. "/lua/shared/Translate/EN/DynamicRadio.json")
    if zsrc then
        local zone = {}
        for k, v in src:gmatch('(AEBS_zone_name_%a+) = "(.-)"') do zone[k] = v end
        local nZ = 0
        for k, v in zsrc:gmatch('"(AEBS_zone_name_%a+)":%s*"(.-)"') do
            nZ = nZ + 1
            check(zone[k] == v, "Radio.ZONE_EN." .. k .. " = « " .. v .. " » (Translate/EN/DynamicRadio.json du jeu) attendu")
        end
        check(nZ == 9, "9 côtés de la carte dans DynamicRadio.json du jeu, " .. nZ)
    end
    say("radio, serveur dédié : %d textes relus par Radio.parseJson dans les %d langues", nRead, #LANGS)
end

-- Polices du jeu (fichiers .fnt AngelCode) : avance de chaque caractère, crénages, hauteur de ligne. Le jeu lit
-- media/fonts/EN/fonts.txt puis media/fonts/<langue>/fonts.txt (TextManager.Init) ; une police « sdf » est dans
-- media/fonts/, les autres dans media/fonts/<dossier>/1x/ (taille de police automatique à 1080 lignes : « 1x »,
-- Core.getOptionFontSizeReal). nil sans les fichiers du jeu. (Repris du banc dev/test_lore.lua de Knox Visitor.)
local FONT_FILES, FONT_TABLES = {}, {}
local function loadFnt(path)
    if FONT_FILES[path] ~= nil then return FONT_FILES[path] or nil end
    local src = readFile(path)
    if not src then FONT_FILES[path] = false; return nil end
    local f = { adv = {}, kern = {}, max = -1, lineHeight = tonumber(src:match("lineHeight=(%d+)")) }
    for sid, adv in src:gmatch("char id=(%d+)[^\n]-xadvance=(%-?%d+)") do
        local id = tonumber(sid)
        f.adv[id] = tonumber(adv)
        if id > f.max then f.max = id end
    end
    for a, b, n in src:gmatch("kerning first=(%d+)%s+second=(%d+)%s+amount=(%-?%d+)") do
        f.kern[tonumber(a) * 65536 + tonumber(b)] = tonumber(n)
    end
    FONT_FILES[path] = f
    return f
end
local function gameFont(lang, name)
    local t = FONT_TABLES[lang]
    if not t then
        t = {}
        for _, d in ipairs({ "EN", lang }) do
            local src = readFile(GAME .. "/fonts/" .. d .. "/fonts.txt")
            for fname, body in (src or ""):gmatch("font%s+([%w_]+)%s*(%b{})") do
                local fnt = body:match("fnt%s*=%s*([^,%s}]+)")
                if fnt then t[fname] = { dir = d, fnt = fnt, sdf = body:find("type%s*=%s*sdf") ~= nil } end
            end
        end
        FONT_TABLES[lang] = t
    end
    local e = t[name]
    if not e then return nil end
    if e.sdf then return loadFnt(GAME .. "/fonts/" .. e.fnt) end
    return loadFnt(GAME .. "/fonts/" .. e.dir .. "/1x/" .. e.fnt) or loadFnt(GAME .. "/fonts/" .. e.fnt)
end
-- Un caractère que la police n'a pas : au-delà de sa table, « ? » ; dans la table sans glyphe, rien
-- (AtomUIText.updateInternalValues, AngelCodeFont : table de taille id maximal + 1).
local function glyph(font, c)
    if c > font.max then return 63, true end
    return c, font.adv[c] == nil
end
-- Largeur d'une ligne sans retour à la ligne (tampons, conseils de chargement), en pixels de la police.
local function lineWidth(s, font)
    local x, prev = 0, nil
    for _, c in utf8.codes(s) do
        local g = glyph(font, c)
        if font.adv[g] then
            if prev then x = x + (font.kern[prev * 65536 + g] or 0) end
            x = x + font.adv[g]
            prev = g
        end
    end
    return x
end
-- Nombre de lignes à l'écran d'un texte d'AtomUIText avec autoWidth (AtomUIText.updateInternalValues, 1re boucle) :
-- une ligne passe à la suivante à la dernière espace vue, dès que la largeur atteint autoWidth ; sans espace, pas de
-- coupure. Rend aussi les caractères que la police n'a pas.
local function wrapLines(text, font, autoWidth)
    local lastSpace, x, xAtSpace, prev, lines, missing = -1, 0, 0, nil, 1, {}
    local i = 0
    for _, c in utf8.codes(text) do
        i = i + 1
        if c == 10 then
            x, lastSpace, lines = 0, -1, lines + 1
        else
            if c == 32 then lastSpace, xAtSpace = i, x end
            if x >= autoWidth and lastSpace ~= -1 then
                lastSpace, lines, x = -1, lines + 1, x - xAtSpace
            end
            local g, absent = glyph(font, c)
            if absent then missing[utf8.char(c)] = true end
            if font.adv[g] then
                if prev then x = x + (font.kern[prev * 65536 + g] or 0) end
                prev = g
                x = x + font.adv[g]
            end
        end
    end
    return lines, missing
end
local function keysOf(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    table.sort(out)
    return table.concat(out)
end
local function absentFrom(s, font)
    local miss = {}
    for _, c in utf8.codes(s) do
        local _, absent = glyph(font, c)
        if absent and c ~= 10 then miss[utf8.char(c)] = true end
    end
    return keysOf(miss)
end
local FONTS_OK = gameFont("EN", "SdfCaveat") ~= nil and gameFont("EN", "SdfOldRegular") ~= nil and gameFont("EN", "NewMedium") ~= nil

-- conseils de l'écran de chargement : une seule ligne centrée, sans retour à la ligne, police NewMedium de la langue
-- (GameLoadingState.doQuickTips). Limite : 1280 pixels en « 1x » (le conseil tient en entier même sur un écran de
-- 1280 de large). Sans les polices du jeu : moins de 160 caractères (80 en chinois, deux fois plus larges).
local TIP_MAX_PX = 1280
local tipWidest = {}
for _, lang in ipairs(LANGS) do
    local font = gameFont(lang, "NewMedium")
    for k, v in pairs(TR[lang]["UI.json"] or {}) do
        if k:match("^UI_quick_tip") then
            check(not v:find("%", 1, true), lang .. " " .. k .. " : conseil sans %")
            if font then
                local w = lineWidth(v, font)
                if w > (tipWidest[lang] or 0) then tipWidest[lang] = w end
                check(w <= TIP_MAX_PX, string.format("%s %s : %.0f pixels de large (%d au plus : une seule ligne à l'écran)", lang, k, w, TIP_MAX_PX))
            else
                check(utf8.len(v) < (lang == "CN" and 80 or 160), lang .. " " .. k .. " : conseil court")
            end
        end
    end
end

-- Textes des imprimés : 4 à 10 lignes, pas de < > ^ (mise en page du jeu), repères à leur place, pas de % ; la mise
-- en page est celle de EN, sauf le texte et la place du tampon ; le texte tient sur la feuille et ses caractères sont
-- dans les polices des papiers. Hauteur à l'écran (AtomUIText.updateInternalValues, 2e boucle) : chaque retour à la
-- ligne descend de lineHeight + textLeading, la dernière ligne fait lineHeight, le tout x scaleY.
-- Lettre de Mémé : mesurée avec le plus large des 31 noms du dragon de la langue à la place de {dragon}.
local STAMP = "(<type:text, )x:%-?%d+, y:%-?%d+(, [^>]*font:SdfOldBold>)[^<]*"
local function elements(layout)
    local out = {}
    for params, text in layout:gmatch("<([^>]*)>([^<]*)") do
        local p = {}
        for kv in params:gmatch("[^,]+") do
            local k, v = kv:match("^%s*([%w_]+)%s*:%s*(.-)%s*$")
            if k then p[k] = v end
        end
        out[#out + 1] = { p = p, text = text }
    end
    return out
end
local function widestName(lang, font)
    local ig, best, bw = TR[lang]["IG_UI.json"] or {}, "", -1
    for k, v in pairs(ig) do
        if k:match("^IGUI_DBL_DragonName%d+$") or k == "IGUI_DBL_DefaultDragonName" then
            local w = font and lineWidth(v, font) or utf8.len(v) or #v
            if w > bw then best, bw = v, w end
        end
    end
    return best
end
local fill = {}                                  -- fill[langue] = { part de la place prise, papier }
for _, lang in ipairs(LANGS) do
    if not PAPERLESS[lang] then
    for _, id in ipairs(MEDIA_IDS) do
        local text = (TR[lang]["Print_Text.json"] or {})["Print_Text_" .. id .. "_info"] or ""
        local title = (TR[lang]["Print_Media.json"] or {})["Print_Media_" .. id .. "_title"] or ""
        local layout = (TR[lang]["Print_Media.json"] or {})["Print_Media_" .. id .. "_info"] or ""
        local lines = 0
        for line in (text .. "\\n"):gmatch("(.-)\\n") do if line:match("%S") then lines = lines + 1 end end
        check(lines >= 4 and lines <= 10, string.format("%s %s : %d lignes (4 à 10 attendues)", lang, id, lines))
        check(not text:find("[<>%^]"), lang .. " " .. id .. " : < > ^ interdits dans le texte (mise en page du jeu)")
        check(not text:find("%", 1, true) and not layout:find("%", 1, true), lang .. " " .. id .. " : pas de % (le traducteur du jeu s'en sert)")
        check(not text:find("\n", 1, true), lang .. " " .. id .. " : retours à la ligne écrits \\\\n comme le jeu")
        local wantName = id == "DBL_MamawLetter"
        local _, nDragon = text:gsub("{dragon}", "")
        check(nDragon == (wantName and 1 or 0), lang .. " " .. id .. " : repère {dragon} " ..
            (wantName and "attendu une fois (nom du dragon)" or "inattendu"))
        check(not text:gsub("{dragon}", ""):find("[{}]"), lang .. " " .. id .. " : pas d'autre repère { } dans le texte")
        local _, nTexte = layout:gsub("{texte}", "")
        check(nTexte == 1, lang .. " " .. id .. " : la mise en page doit avoir un seul repère {texte}")
        check(layout:match("^<type:parent, width:%d+, height:%d+>"), lang .. " " .. id .. " : la mise en page commence par type:parent")
        local enLayout = (TR.EN["Print_Media.json"] or {})["Print_Media_" .. id .. "_info"] or ""
        check(layout:gsub(STAMP, "%1x:#, y:#%2") == enLayout:gsub(STAMP, "%1x:#, y:#%2"),
              lang .. " " .. id .. " : mise en page différente de EN (seuls le texte et la place du tampon changent)")
        for elem in layout:gmatch("<([^>]*)>") do
            check(elem:match("^type:"), lang .. " " .. id .. " : élément sans type : " .. elem)
            for kv in elem:gmatch("[^,]+") do
                check(kv:find(":", 1, true), lang .. " " .. id .. " : paramètre sans « : » dans la mise en page : " .. kv)
            end
        end
        if not FONTS_OK then
            check(utf8.len(text) and utf8.len(text) <= 900, string.format("%s %s : %d caractères (900 au plus sans les polices du jeu)",
                  lang, id, utf8.len(text) or -1))
        else
            local elems = elements(layout)
            local W, H = tonumber(elems[1].p.width), tonumber(elems[1].p.height)
            local te
            for _, e in ipairs(elems) do if e.text == "{texte}" then te = e end end
            local font = te and gameFont("EN", te.p.font or "SdfRegular")
            if check(font and W and H, lang .. " " .. id .. " : élément {texte} et sa police") then
                local body = text:gsub("{dragon}", (widestName(lang, font):gsub("%%", "%%%%"))):gsub("\\n", "\n")
                local nLines, missing = wrapLines(body, font, tonumber(te.p.autoWidth) or 1e9)
                local top, lead = tonumber(te.p.y), tonumber(te.p.textLeading) or 0
                local bottom = top + ((nLines - 1) * (font.lineHeight + lead) + font.lineHeight) * tonumber(te.p.scaleY)
                local limit, below = H - top, "la marge du bas"
                for _, e in ipairs(elems) do
                    local y = tonumber(e.p.y or "")
                    if e ~= te and (e.p.type == "text" or e.p.type == "texture") and y and y > top and y < limit
                       and (e.p.height == nil or tonumber(e.p.height) < H - 20) then
                        limit, below = y, (e.p.type == "text" and "le tampon" or "un dessin")
                    end
                end
                check(bottom <= limit, string.format("%s %s : %d lignes à l'écran, le texte descend à %.0f px, plus bas que %s (%.0f px)",
                      lang, id, nLines, bottom, below, limit))
                local part = (bottom - top) / (limit - top)
                if part > ((fill[lang] or {})[1] or 0) then fill[lang] = { part, id } end
                check(next(missing) == nil, lang .. " " .. id .. " : caractères absents de la police " .. tostring(te.p.font)
                      .. " de la feuille : " .. keysOf(missing))
                -- vue « texte » (bouton carnet) : le texte en SdfRegular, le titre en SdfOldBold ; barre de la fenêtre :
                -- le titre en SdfRegular (PZAPI/ui/organisms/PrintMedia.lua, PZAPI/ui/atoms/Text.lua)
                local reg, bold = gameFont("EN", "SdfRegular"), gameFont("EN", "SdfOldBold")
                check(absentFrom(body, reg) == "", lang .. " " .. id .. " : caractères absents de SdfRegular (vue texte) : " .. absentFrom(body, reg))
                check(absentFrom(title, reg) == "" and absentFrom(title, bold) == "", lang .. " " .. id .. " : titre : caractères absents de SdfRegular ou SdfOldBold")
                -- tampons (texte en SdfOldBold sans autoWidth, « ^ » = ligne suivante) : sur la feuille, en entier
                for _, e in ipairs(elems) do
                    if e ~= te and e.p.type == "text" and e.text ~= "" then
                        local f = gameFont("EN", e.p.font or "SdfRegular")
                        local w, n = 0, 0
                        for l in (e.text .. "^"):gmatch("(.-)%^") do
                            n = n + 1
                            w = math.max(w, lineWidth(l, f))
                            check(absentFrom(l, f) == "", lang .. " " .. id .. " : tampon « " .. l .. " » : caractères absents de " .. tostring(e.p.font))
                        end
                        local x, y = tonumber(e.p.x), tonumber(e.p.y)
                        local sx, sy = tonumber(e.p.scaleX or 1), tonumber(e.p.scaleY or 1)
                        check(x >= 10 and x + w * sx <= W - 10 and y + n * f.lineHeight * sy <= H - 4,
                              string.format("%s %s : tampon « %s » hors de la feuille (x %.0f à %.0f, feuille %.0f x %.0f)", lang, id, e.text, x, x + w * sx, W, H))
                    end
                end
            end
        end
    end
    end
end
if FONTS_OK then
    local parts = {}
    for _, lang in ipairs(LANGS) do
        if fill[lang] then parts[#parts + 1] = string.format("%s %.0f %% (%s)", lang, fill[lang][1] * 100, fill[lang][2]) end
    end
    say("papiers : feuille la plus remplie par langue (hauteur du texte / place libre) : %s", table.concat(parts, ", "))
    parts = {}
    for _, lang in ipairs(LANGS) do parts[#parts + 1] = lang .. " " .. math.floor(tipWidest[lang] or 0) end
    say("conseils de chargement, le plus large en pixels (%d au plus) : %s", TIP_MAX_PX, table.concat(parts, ", "))
else
    say("polices du jeu introuvables : taille des papiers comptée en caractères (900 au plus)")
end
say("%d clés EN ; %d langues (%s), mêmes clés que EN, JSON valides sans doublon ; CN sans papiers ; ES_MX, ES_CL et AR = ES",
    nKeys, #LANGS, table.concat(LANGS, ", "))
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
    -- 0.8 : la courtepointe prend l'icône du drap du jeu (objets ordinaires : normal.txt)
    for v in (readFile(GAME .. "/scripts/generated/items/normal.txt") or ""):gmatch("Icon%s*=%s*([%w_]+)") do icons[v] = true end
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
        check(f.StaticModel == nil or models[f.StaticModel], name .. " : modèle " .. tostring(f.StaticModel) .. " absent des scripts du jeu")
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
-- 0.10.23 : graine du hasard (ZombRand) affichée et rejouable. Lua 5.4 et plus en tirent une au hasard à chaque
-- lancement : un échec rare ne se rejouait pas (vu une fois en 67 lancements du banc solo). DBL_SEED=<n> la rejoue.
-- Dans un bloc do : le bloc principal du banc solo est à la limite de 200 variables locales de Lua.
do
    local seed = tonumber(os.getenv("DBL_SEED") or "") or (os.time() % 1000000)
    math.randomseed(seed)
    print("graine du hasard : " .. seed .. " (pour la rejouer : DBL_SEED=" .. seed .. ")")
end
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
    -- comme le jeu (Translator.forLanguageStack) : la langue du joueur, puis l'anglais clé par clé, puis la clé
    local function lookup(k)
        for _, l in ipairs({ lang, "EN" }) do
            for _, file in ipairs(FILES) do
                local v = ((TR[l] or {})[file] or {})[k]
                if v then return v end
            end
        end
        return nil
    end
    env.getText = function(k, ...) return lookup(k) or k end
    env.getTextOrNull = function(k) return lookup(k) end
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
        function p.inv:containsTypeRecurse(ft)   -- 0.10.15 (le jeu : sacs compris ; ici, pas de sac)
            for _, it in ipairs(self.items) do if it.ft == ft then return true end end
            return false
        end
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
    local files = { "DragonBloodline/DBL_Core", "DragonBloodline/DBL_Net", "DragonBloodline/DBL_Lore",
                    "DragonBloodline/DBL_LoreClient", "DragonBloodline/DBL_LoreLoot", "DragonBloodline/DBL_LoreServer" }
    if opts.skill then table.insert(files, 4, "DragonBloodline/DBL_Skill") end   -- 0.10.10 : le renommage (followName)
    for _, f in ipairs(files) do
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

-- 4d bis (0.10.10). un administrateur renomme un dragonnier dont le jeu a effacé les marques (la barre d'accès rapide
-- renvoie toute la copie du joueur au premier vêtement changé) : ni seconde lettre ni second sifflet, et les listes
-- suivent le nouveau nom. Jusqu'à la 0.10.9, les listes ne connaissaient que l'ancien nom (vu en jeu 42.23.0).
;(function()
    local WR = newWorld({ lang = "FR", skill = true })
    local DBLR = WR.env.DragonBloodline
    check(DBLR.Skill and DBLR.Skill.followName and DBLR.Lore.renamed, "0.10.10 : followName et Lore.renamed chargés")
    local spec = { trait = true, name = "Ruth Varney" }
    local pr = WR.newPlayer(spec)
    WR.current = pr
    local function whistles()
        local n = 0
        for _, it in ipairs(pr.inv.items) do if it.ft == "DragonBloodline.DBL_HollowWhistle" then n = n + 1 end end
        return n
    end
    WR.fire("EveryOneMinute")
    check(#pr:letters() == 1 and whistles() == 1, "0.10.10 : lettre et sifflet donnés une fois avant le renommage")
    pr.md.DBL_letter, pr.md.DBL_whistle = nil, nil
    -- 0.10.15 : la lettre rangée dans un coffre (plus dans l'inventaire) : seules les listes l'empêchent de revenir
    -- (avec la lettre dans l'inventaire, la vérification de l'inventaire de la 0.10.15 cachait des listes fausses)
    local kept = {}
    for _, it in ipairs(pr.inv.items) do if it.ft ~= "DragonBloodline.DBL_MamawLetter" then table.insert(kept, it) end end
    local stored = #pr.inv.items - #kept
    pr.inv.items = kept
    check(stored == 1 and #pr:letters() == 0, "0.10.10 : lettre rangée hors de l'inventaire (" .. stored .. ")")
    spec.name = "Ruth Pike"
    for _ = 1, 3 do WR.fire("EveryOneMinute") end
    check(#pr:letters() == 0, "0.10.10 : personnage renommé, lettre rangée : " .. #pr:letters() .. " lettre de plus (0 attendue)")
    check(whistles() == 1, "0.10.10 : personnage renommé : " .. whistles() .. " sifflets (1 attendu)")
    local st = WR.md.DragonBloodlineLore
    check(st.letters["solo|Ruth Pike"] == true and st.letters["solo|Ruth Varney"] == nil
          and st.whistles["solo|Ruth Pike"] == true and st.whistles["solo|Ruth Varney"] == nil,
          "0.10.10 : les listes suivent le nouveau nom")
    -- mort (OnCharacterDeath), puis un personnage d'un autre nom sans OnNewGame (trait donné plus tard) : pas un
    -- renommage, sa propre lettre
    pr._class = "IsoPlayer"
    WR.env.instanceof = WR.env.instanceof or function(o, c) return type(o) == "table" and o._class == c end
    WR.fire("OnCharacterDeath", pr)
    local spec2 = { trait = true, name = "Hazel Combs" }
    local pn = WR.newPlayer(spec2)
    WR.current = pn
    WR.fire("EveryOneMinute")
    check(#pn:letters() == 1, "0.10.10 : nouveau personnage après la mort : " .. #pn:letters() .. " lettre (1 attendue)")
    check(st.letters["solo|Ruth Pike"] == true, "0.10.10 : la marque du mort n'est pas passée au nouveau personnage")
end)()
say("0.10.10 : personnage renommé par un administrateur : ni seconde lettre ni second sifflet ; nouveau personnage après une mort : sa lettre")

-- 4d ter (0.10.12). La mort d'un animal (IsoAnimal hérite d'IsoPlayer et lance OnCharacterDeath ; en solo, même compte
-- que le joueur) ou d'un personnage non joueur d'un autre mod n'est pas un renommage du dragonnier : ses listes ne
-- bougent pas, et ni lettre ni sifflet de plus quand le jeu efface ses marques. Vu au tour 8 sur la 0.10.11.
;(function()
    local function dies(cls, name)
        local o = { _class = cls }
        function o:getFullName() return name end
        function o:getUsername() return nil end
        function o:isDead() return true end
        return o
    end
    local W1 = newWorld({ lang = "FR", skill = true })
    local spec = { trait = true, name = "Ruth Varney" }
    W1.current = W1.newPlayer(spec)
    W1.fire("EveryOneMinute")
    -- la partie est rechargée : le personnage n'a pas encore été vu dans cette session (seul le filtre des animaux joue)
    local W2 = newWorld({ lang = "FR", skill = true })
    W2.md = W1.md
    local p2 = W2.newPlayer(spec)
    -- (0.10.15) en solo, le jeu garde la marque du sifflet, et elle seule compte désormais (la liste ne sert plus qu'en
    -- multijoueur) : seule la marque de la lettre est effacée ici ; la liste du sifflet est regardée plus bas
    p2.md.DBL_whistle = true
    W2.current = p2
    local inst = W2.env.instanceof or function(o, c) return type(o) == "table" and o._class == c end
    W2.env.instanceof = function(o, c)
        if type(o) == "table" and o._class == "IsoAnimal" then return c == "IsoAnimal" or c == "IsoPlayer" end
        return inst(o, c)
    end
    local st = W2.md.DragonBloodlineLore
    W2.fire("OnCharacterDeath", dies("IsoAnimal", "Holstein Cow"))
    check(st.letters["solo|Ruth Varney"] == true and st.letters["solo|Holstein Cow"] == nil,
          "0.10.12 : mort d'un animal juste après le chargement : listes de la lettre déplacées")
    -- 0.10.13 (tour 9) : un personnage non joueur d'un autre mod (IsoPlayer, pas un animal) meurt lui aussi avant que le
    -- personnage ait été vu : il n'est pas en ligne, son nom n'est pas suivi
    W2.fire("OnCharacterDeath", dies("IsoPlayer", "Early Stranger"))
    check(st.letters["solo|Ruth Varney"] == true and st.letters["solo|Early Stranger"] == nil,
          "0.10.13 : mort d'un personnage non joueur juste après le chargement : listes de la lettre déplacées")
    -- vu ensuite (minute de jeu) : la mort d'un personnage non joueur d'un autre mod (un IsoPlayer, pas un animal)
    W2.fire("EveryOneMinute")
    W2.fire("OnCharacterDeath", dies("IsoPlayer", "Wandering Stranger"))
    check(st.letters["solo|Ruth Varney"] == true and st.letters["solo|Wandering Stranger"] == nil,
          "0.10.12 : mort d'un personnage non joueur : listes de la lettre déplacées")
    -- 0.10.13 (tour 9) : une vache que le joueur a renommée du nom de son personnage (setCustomName ; getFullName rend
    -- alors ce nom, vu en jeu) meurt : le nom noté et la réserve d'XP du dragonnier ne partent pas avec elle
    local g = W2.md.DragonBloodline
    g.xpKept = g.xpKept or {}
    g.xpKept.sp = { n = 16, who = "Ruth Varney" }
    W2.fire("OnCharacterDeath", dies("IsoAnimal", "Ruth Varney"))
    check(g.xpKept.sp and g.xpKept.sp.n == 16 and g.names and g.names.sp == "Ruth Varney", string.format(
          "0.10.13 : mort d'une vache renommée comme le dragonnier : réserve %s, nom noté %s (16 et Ruth Varney attendus)",
          tostring(g.xpKept.sp and g.xpKept.sp.n), tostring(g.names and g.names.sp)))
    g.xpKept.sp = nil
    for _ = 1, 3 do W2.fire("EveryOneMinute") end
    local w = 0
    for _, it in ipairs(p2.inv.items) do if it.ft == "DragonBloodline.DBL_HollowWhistle" then w = w + 1 end end
    check(#p2:letters() == 0 and w == 0, string.format(
          "0.10.12 : après ces morts, marques effacées : %d lettre(s), %d sifflet(s) de plus (0 attendu)", #p2:letters(), w))
    check(st.whistles["solo|Ruth Varney"] == true and st.whistles["solo|Wandering Stranger"] == nil
          and st.whistles["solo|Early Stranger"] == nil, "0.10.12 : après ces morts, liste du sifflet déplacée")
end)()
say("0.10.12-13 : mort d'un animal ou d'un personnage non joueur, même avant que le joueur soit vu : listes de la lettre et du sifflet intactes")

-- 4d quater (0.10.15). Vieilles sauvegardes (relecture du 2026-12-21) :
-- F1 : listes sous un ancien nom (renommage d'avant la 0.10.10, ou listes déplacées à tort par la 0.10.11-12), marques
-- effacées : le personnage, vu pour la première fois sous son nom actuel, a déjà sa lettre et son sifflet : ni l'un ni
-- l'autre en double, marques et listes notées sous son nom actuel.
-- F2 : un personnage recréé sous le nom d'un mort en 0.9.0 à 0.10.5 n'avait pas reçu le sifflet (la liste du mort le
-- lui refusait) : en solo, la marque suffit, il le reçoit.
;(function()
    local W1 = newWorld({ lang = "FR", skill = true })
    W1.md.DragonBloodlineLore = { letters = { ["solo|Ruth Varney"] = true }, whistles = { ["solo|Ruth Varney"] = true } }
    local p1 = W1.newPlayer({ trait = true, name = "Ruth Pike" })
    p1.inv:AddItem("DragonBloodline.DBL_MamawLetter")
    p1.inv:AddItem("DragonBloodline.DBL_HollowWhistle")
    W1.current = p1
    for _ = 1, 3 do W1.fire("EveryOneMinute") end
    local function count(p, ft)
        local n = 0
        for _, it in ipairs(p.inv.items) do if it.ft == ft then n = n + 1 end end
        return n
    end
    check(count(p1, "DragonBloodline.DBL_MamawLetter") == 1 and count(p1, "DragonBloodline.DBL_HollowWhistle") == 1,
        string.format("0.10.15 F1 : listes sous un ancien nom : %d lettre(s), %d sifflet(s) (1 et 1 attendus)",
            count(p1, "DragonBloodline.DBL_MamawLetter"), count(p1, "DragonBloodline.DBL_HollowWhistle")))
    local st1 = W1.md.DragonBloodlineLore
    check(p1.md.DBL_letter == true and p1.md.DBL_whistle == true and st1.letters["solo|Ruth Pike"] == true
        and st1.whistles["solo|Ruth Pike"] == true, "0.10.15 F1 : marques et listes pas notées sous le nom actuel")
    -- F2 : Kate Doe recréée sous le nom d'une morte en 0.10.5 : sa lettre (marque posée à sa création), pas de sifflet
    local W2 = newWorld({ lang = "FR", skill = true })
    W2.md.DragonBloodlineLore = { letters = { ["solo|Kate Doe"] = true }, whistles = { ["solo|Kate Doe"] = true } }
    local p2 = W2.newPlayer({ trait = true, name = "Kate Doe" })
    p2.md.DBL_letter = true
    p2.inv:AddItem("DragonBloodline.DBL_MamawLetter")
    W2.current = p2
    for _ = 1, 3 do W2.fire("EveryOneMinute") end
    check(count(p2, "DragonBloodline.DBL_HollowWhistle") == 1 and p2.md.DBL_whistle == true,
        string.format("0.10.15 F2 : personnage recréé sous le nom d'un mort en 0.10.5 : %d sifflet(s) (1 attendu)",
            count(p2, "DragonBloodline.DBL_HollowWhistle")))
    check(count(p2, "DragonBloodline.DBL_MamawLetter") == 1, "0.10.15 F2 : une seconde lettre")
end)()
say("0.10.15 : vieilles sauvegardes : listes sous un ancien nom, ni lettre ni sifflet en double ; recréé sous le nom d'un mort (0.10.5) : son sifflet")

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
check(s and s.data:find("font:SdfCaveat>Mon trésor,^^", 1, true), "mise en page : le texte écrit sur la feuille, ^ pour les lignes")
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
-- les autres imprimés du mod (0.8 : variantes comprises, posées comme le ferait le tirage du serveur)
local function paper(world, id)
    local it = world.newItem("DragonBloodline." .. itemOf(id))
    if VARIANT_OF[id] then it:getModData().printMedia = world.env.DragonBloodline.Lore.mediaKeys(id) end
    return it
end
for _, id in ipairs(MEDIA_IDS) do
    if id ~= "DBL_MamawLetter" then
        s = show(W, paper(W, id), job)
        check(s and s.title == TR.FR["Print_Media.json"]["Print_Media_" .. id .. "_title"] and #s.text > 100
              and not s.data:find("{texte}", 1, true), id .. " : titre, texte et feuille affichés")
    end
end
-- 0.8 : les variantes, tirées à la création de l'objet (ZombRand du jeu : 0 à n - 1)
do
    local Lore8 = env.DragonBloodline.Lore
    local realRand = env.ZombRand
    local seen = {}
    for r = 0, 3 do
        env.ZombRand = function(n) return r % n end
        local it = W.newItem("DragonBloodline.DBL_BiblePage")
        local pm = it:getModData().printMedia
        seen[pm and pm.id or "?"] = true
        check(pm and pm.title == "Print_Media_" .. pm.id .. "_title" and pm.text == "Print_Text_" .. pm.id .. "_info"
              and it:getModData().literatureTitle == pm.title, "feuillet du Registre : printMedia complet (tirage " .. r .. ")")
    end
    check(seen.DBL_BiblePage and seen.DBL_Registry_Sexton and seen.DBL_Registry_Spurlock and seen.DBL_Registry_Akers,
          "feuillet du Registre : les quatre familles tirées (Pruitt, Sexton, Spurlock, Akers)")
    -- un objet qui a déjà son imprimé le garde (pas de second tirage)
    env.ZombRand = function(n) return n - 1 end
    local kept = W.newItem("DragonBloodline.DBL_BiblePage")
    local keptId = kept:getModData().printMedia.id
    env.ZombRand = function(n) return 0 end
    Lore8.onCreate(kept)
    check(kept:getModData().printMedia.id == keptId and keptId == "DBL_Registry_Akers", "variante gardée si onCreate repasse")
    -- carnet du nid : la variante de Knox Visitor seulement si ce mod est actif (getActivatedMods)
    local function mods(list)
        return function() return { size = function() return #list end, get = function(_, i) return list[i + 1] end } end
    end
    env.ZombRand = function(n) return 0 end
    env.getActivatedMods = nil
    check(W.newItem("DragonBloodline.DBL_NestNotebook"):getModData().printMedia.id == "DBL_NestNotebook", "carnet sans getActivatedMods : texte de base")
    env.getActivatedMods = mods({ "DragonBloodline" })
    check(W.newItem("DragonBloodline.DBL_NestNotebook"):getModData().printMedia.id == "DBL_NestNotebook", "carnet sans Knox Visitor : texte de base")
    env.getActivatedMods = mods({ "DragonBloodline", "KnoxVisitor" })
    check(W.newItem("DragonBloodline.DBL_NestNotebook"):getModData().printMedia.id == "DBL_NestNotebook_Knox", "carnet avec Knox Visitor, tirage 0 : variante de Knox")
    env.getActivatedMods = mods({ "\\KnoxVisitor" })
    check(Lore8.modActive("KnoxVisitor"), "identifiant de mod écrit avec « \\ » devant : reconnu")
    env.ZombRand = function(n) return 1 end
    check(W.newItem("DragonBloodline.DBL_NestNotebook"):getModData().printMedia.id == "DBL_NestNotebook", "carnet avec Knox Visitor, tirage 1 : texte de base")
    env.getActivatedMods = function() error("panne volontaire") end
    check(not Lore8.modActive("KnoxVisitor"), "getActivatedMods en erreur : mod vu comme absent, pas de plantage")
    env.getActivatedMods = nil
    env.ZombRand = realRand
    -- les autres objets n'ont qu'un texte
    for _, id in ipairs(MEDIA_ITEMS) do
        if id ~= "DBL_BiblePage" and id ~= "DBL_NestNotebook" then
            check(Lore8.pickMedia(id) == id, id .. " : un seul texte")
        end
    end
    check(Lore8.pickMedia("DBL_ShowingQuilt") == nil and Lore8.pickMedia("DBL_RiderManual1") == nil, "objets sans imprimé : rien")
    for id in pairs(VARIANT_OF) do check(Lore8.isOurMedia(id), id .. " : reconnu comme imprimé du mod (lecteur)") end
end
say("0.8 : quatre feuillets du Registre tirés au hasard, variante gardée, carnet de Knox seulement avec Knox Visitor")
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

-- 4e bis. dans chaque autre langue du mod (0.6) : titre, texte et feuille de la langue, nom par défaut de la langue ;
-- en chinois (pas de papiers traduits), les papiers en anglais par le repli clé par clé, avec le nom chinois du dragon,
-- qui reste en lettres latines (les polices des papiers n'ont pas de caractère chinois)
for _, lang in ipairs(LANGS) do
    if lang ~= "FR" and lang ~= "EN" then
        local WL = newWorld({ lang = lang })
        local pl = WL.newPlayer({ profession = "dragonbloodline:dragonrider_job" })
        WL.fire("OnNewGame", pl, nil)
        local src = PAPERLESS[lang] and "EN" or lang
        local name = TR[lang]["IG_UI.json"].IGUI_DBL_DefaultDragonName
        for _, id in ipairs(MEDIA_IDS) do
            local it = id == "DBL_MamawLetter" and pl:letters()[1] or paper(WL, id)
            local okL, sL = pcall(show, WL, it, pl)
            local want = TR[src]["Print_Text.json"]["Print_Text_" .. id .. "_info"]:gsub("{dragon}", (name:gsub("%%", "%%%%"))):gsub("\\n", "\n")
            check(okL and sL and sL.title == TR[src]["Print_Media.json"]["Print_Media_" .. id .. "_title"] and sL.text == want
                  and not sL.data:find("{texte}", 1, true) and not sL.data:find("{dragon}", 1, true),
                  lang .. " " .. id .. " : titre, texte et feuille " .. (src == lang and "de la langue" or "en anglais (repli)"))
        end
        check(not name:find("[\128-\255]") or not PAPERLESS[lang], lang .. " : nom du dragon par défaut en lettres latines "
              .. "(il est écrit dans la lettre anglaise, et les polices des papiers n'ont pas cette écriture)")
        if PAPERLESS[lang] then
            for k, v in pairs(TR[lang]["IG_UI.json"]) do
                if k:match("^IGUI_DBL_DragonName%d+$") then
                    check(v == TR.EN["IG_UI.json"][k], lang .. " " .. k .. " : nom du dragon gardé en anglais (lettre anglaise)")
                end
            end
        end
    end
end
say("ES, ES_MX, ES_CL, AR, PTBR, RU : papiers dans la langue ; CN : papiers en anglais (repli), noms du dragon en anglais")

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
for name in pairs(ITEMS) do
    if name ~= "DBL_MamawLetter" then check(expected["DragonBloodline." .. name], name .. " : dans le butin") end
end
-- 0.8 : l'original de la note BRAISE (« copie unique ») n'est plus qu'au bunker ; la fiche de renvoi est dans les bureaux
do
    local where = {}
    for _, e in ipairs(env.DragonBloodline.Lore.LOOT["DragonBloodline.DBL_EmberNote"] or {}) do where[e[2]] = true end
    check(where.ArmyBunkerStorage and where.ArmyBunkerLockers and not where.ControlRoomCounter and not where.ArmySurplusLiterature,
          "note BRAISE : seulement au bunker (ArmyBunkerStorage, ArmyBunkerLockers)")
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
-- 0.10.26 : l'option changée sur un serveur en marche compte sans redémarrage
W.env.SandboxVars.DragonBloodline.LoreLoot = 7
W.fire("EveryTenMinutes"); W.fire("EveryTenMinutes")
check(W.parses == 3, "option changée en cours de partie : une relecture en 10 minutes")
say((function() local n = 0; for _ in pairs(expected) do n = n + 1 end; return n end)() .. " objets dans %d listes ; option 0 = rien, 2 = poids doublés ; listes relues seulement si l'option change", (function()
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
    local function whistles(p) return p:getInventory():getCountType("DragonBloodline.DBL_HollowWhistle") end   -- 0.9.0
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
    -- (0.9.0) A reçoit aussi le sifflet de la famille : deux envois en tout, la lettre et le sifflet
    check(sends == 2 and fromClients == 0, "deux envois à A (lettre, sifflet), par le serveur (" .. sends .. " du serveur, " .. fromClients .. " des joueurs)")
    check(whistles(sC) == 1 and whistles(C.localPlayer) == 0, "C (nouveau Dragonnier) : le sifflet créé par le serveur avec la lettre")
    check(whistles(sA) == 1 and whistles(A.localPlayer) == 1, "A (d'avant la 0.9.0) : 1 sifflet, arrivé dans son jeu")
    check(whistles(sB) == 0 and whistles(B.localPlayer) == 0, "B (ordinaire) : aucun sifflet")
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
    -- (0.10.6) C meurt et recrée un Dragonnier du même nom, sur le même compte : lettre ET sifflet (avant, la liste de
    -- la partie, par compte et nom complet, lui refusait le sifflet)
    H:disconnect(C)
    local C2 = H:connect("C2", { id = 13, user = "joueurC", name = "Earl Pruitt", x = 100.5, y = 108.5,
                                 profession = "dragonbloodline:dragonrider_job", trait = true })
    local sC2 = S.players[13]
    S:fire("OnNewGame", sC2, nil)
    check(letters(sC2) == 1, "C recréé sous le même nom : 1 lettre, " .. letters(sC2))
    check(whistles(sC2) == 1, "0.10.6 : C recréé sous le même nom : pas de sifflet (" .. whistles(sC2) .. ")")
    H:disconnect(C2)
    H:health()
    say("serveur : lettre de C à la création, de A une minute après sa connexion, envoyée à A seul ; B rien ; aucun doublon ; "
        .. "personnage recréé sous le même nom : lettre et sifflet")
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
