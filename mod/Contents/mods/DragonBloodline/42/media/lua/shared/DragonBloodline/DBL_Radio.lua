-- Dragon Bloodline : la radio du Creux (0.10.0) — partie commune au serveur et aux joueurs.
--
-- Deux choses passent à la radio, toutes deux décidées par le serveur (ou en solo) : server/DragonBloodline/
-- DBL_RadioServer.lua.
--   - La fréquence des familles, 27,2 MHz : Earl Pruitt, un vieil homme des familles du Creux, parle les premiers
--     jours de la partie. Des nouvelles (jours 0 à 2), puis l'appel des familles (jours 3 à 6), puis son sifflet seul
--     (jours 7 à 9), puis le silence. Comme la balise de Knox Visitor (KV_BeaconServer.lua) : une chaîne à nous
--     (DynamicRadioChannel), ajoutée à l'événement du jeu OnLoadRadioScripts.
--   - Une ligne de plus dans le bulletin horaire de l'AEBS (le système de diffusion d'urgence du jeu), seulement quand
--     un dragon sauvage est vraiment passé dans les 2 dernières heures de jeu, avec le côté de la carte où il est passé.
--
-- Fréquences du jeu en kHz. Déjà prises : les chaînes de media/radio/RadioData.xml (89,4 ; 91,2 ; 93,2 ; 94,2 ; 95,0 ;
-- 98,0 ; 101,2 ; 107,6 MHz), l'AEBS (tirée entre 88 et 108 MHz au début de la partie, media/lua/server/radio/
-- ISDynamicRadio.lua), Knox Visitor (243,0 MHz). 27,2 MHz est dans la bande des radios CB ; on y arrive par pas de
-- 0,2 MHz. Radios du jeu qui la reçoivent (media/scripts/generated/items/radio.txt, MinChannel / MaxChannel) :
-- talkie-walkies 3, 4 et 5, radio à dos, radios amateurs 1, 2 et bricolée. Pas les postes FM (88 à 108 MHz).
--
-- Langue : la radio parle dans la langue du serveur (celle du jeu en solo et en partie hébergée). Un serveur dédié ne
-- charge pas les traductions des mods (journal : « Missing translation » pour toutes nos clés, essai du 06/12/2026) :
-- il lit alors lui-même nos fichiers Translate/<langue>/IG_UI.json (Radio.text). Une langue que nous n'avons pas :
-- tout en anglais (Radio.EN), le nom du côté de la carte aussi. tests/sim_lore.lua vérifie que Radio.EN est le texte
-- de Translate/EN/IG_UI.json et que Radio.LANGS est la liste de nos dossiers Translate.
--
-- Kahlua : pas de next(), pas de math.random.

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline

DBL.Radio = DBL.Radio or {}
local Radio = DBL.Radio

Radio.FREQ = 27200                 -- kHz (27,2 MHz)
Radio.UUID = "DBL-FAM-272"         -- identifiant fixe de la chaîne
Radio.CHANNEL_KEY = "IGUI_DBL_RadioChannel"
Radio.COLOR_EARL = { 0.86, 0.74, 0.52 }
Radio.COLOR_WHISTLE = { 0.62, 0.72, 0.80 }
Radio.COLOR_AEBS = { 1.0, 1.0, 1.0 }   -- comme les lignes de l'AEBS (ISWeatherChannel.lua, FillBroadcast)

-- Option « La radio du Creux » (cochée) : la chaîne d'Earl et la ligne de l'AEBS. Lue au chargement du monde pour la
-- chaîne (OnLoadRadioScripts), à chaque bulletin pour l'AEBS.
function Radio.on()
    return DBL.sandbox("RadioCreux", true) == true
end

-- ---------------------------------------------------------------- Earl, sur la fréquence des familles
-- Earl est Earl Pruitt (né en 1938, la Bible des Pruitt) ; sa bête est Vieille-Rouille (« elle »), son sifflet celui des
-- Pruitt : deux notes, la deuxième plus basse (docs/histoire.md). Il lit son propre nom en dernier.
-- Chaque bulletin est une liste de clés (IG_UI.json). « news » : trois bulletins qui tournent ; « names » : deux ;
-- « whistle » : un ; « last » : le dernier jour.
local HELLO, OUT = "IGUI_DBL_Earl_Hello", "IGUI_DBL_Earl_Out"
Radio.WHISTLE_KEY = "IGUI_DBL_Earl_WhistleSound"
Radio.PROGRAM = {
    news = {
        { HELLO, "IGUI_DBL_Earl_Road", "IGUI_DBL_Earl_BeastsOut", "IGUI_DBL_Earl_Dead", "IGUI_DBL_Earl_Roof", OUT },
        { "IGUI_DBL_Earl_Hello2", "IGUI_DBL_Earl_Sexton", "IGUI_DBL_Earl_Whistle", "IGUI_DBL_Earl_Feed",
          "IGUI_DBL_Earl_Soldiers", OUT },
        { HELLO, "IGUI_DBL_Earl_Phones", "IGUI_DBL_Earl_Mine", "IGUI_DBL_Earl_Kiln", OUT },
    },
    names = {
        { "IGUI_DBL_Earl_Names", "IGUI_DBL_Earl_Sextons", "IGUI_DBL_Earl_Spurlock", "IGUI_DBL_Earl_Akers",
          "IGUI_DBL_Earl_Pruitt", OUT },
        { "IGUI_DBL_Earl_Names2", "IGUI_DBL_Earl_Sextons", "IGUI_DBL_Earl_Spurlock", "IGUI_DBL_Earl_Akers",
          "IGUI_DBL_Earl_Pruitt", "IGUI_DBL_Earl_KeepOn", OUT },
    },
    whistle = {
        { Radio.WHISTLE_KEY, "IGUI_DBL_Earl_Static", Radio.WHISTLE_KEY },
    },
    last = {
        { Radio.WHISTLE_KEY, "IGUI_DBL_Earl_Static", "IGUI_DBL_Earl_Came" },
    },
}
-- Heures de jeu où Earl parle (s'il ne parle pas déjà) : toutes les 2 heures le jour, toutes les 3 heures pour le
-- sifflet. Une ligne dure de 1,5 à 5 s réelles (RadioChannel.update) : un bulletin passe en une demi-minute.
Radio.HOURS = {
    news = { [6] = true, [8] = true, [10] = true, [12] = true, [14] = true, [16] = true, [18] = true, [20] = true, [22] = true },
    whistle = { [7] = true, [10] = true, [13] = true, [16] = true, [19] = true, [22] = true },
}
Radio.HOURS.names = Radio.HOURS.news
Radio.HOURS.last = Radio.HOURS.whistle
Radio.SILENT_DAY = 10              -- à partir du jour 10 de la partie, plus rien

-- La partie du programme pour ce jour de la partie (0 = le premier jour), ou nil : le silence.
function Radio.phase(day)
    day = math.floor(tonumber(day) or 0)
    if day < 0 then return nil end
    if day <= 2 then return "news" end
    if day <= 6 then return "names" end
    if day <= 8 then return "whistle" end
    if day == 9 then return "last" end
    return nil
end

-- Le bulletin d'Earl pour ce jour de la partie (nuits passées, GameTime.getNightsSurvived : 0 le premier jour ; le jeu
-- compte l'âge du monde à partir de 7 h, GameTime.getWorldAgeHours) et cette heure de l'horloge (0 à 23,
-- GameTime.getHour) : liste de clés et partie du programme, ou nil (pas cette heure-là, ou le silence). Les bulletins
-- tournent dans l'ordre, d'une heure où Earl parle à la suivante.
function Radio.bulletin(day, hour)
    day = math.floor(tonumber(day) or 0)
    hour = math.floor(tonumber(hour) or 0)
    local ph = Radio.phase(day)
    if ph == nil or not Radio.HOURS[ph][hour] then return nil end
    local list = Radio.PROGRAM[ph]
    -- 0.10.19 : l'appel des familles commence le jour 3 par « Je vais lire les noms » et reprend les jours suivants par
    -- « Comme hier. Les noms. » (docs/histoire.md) ; la rotation d'une heure à l'autre faisait dire « Comme hier » dès
    -- 6 h le jour 3, puis une heure sur deux (relecture du 2026-12-22).
    if ph == "names" then return list[day <= 3 and 1 or 2], ph end
    local slot = math.floor((day * 24 + hour) / 2)
    local i = slot - math.floor(slot / #list) * #list + 1
    return list[i], ph
end

-- ---------------------------------------------------------------- la ligne de l'AEBS
Radio.AEBS_KEYS = { "IGUI_DBL_AEBS_Contact", "IGUI_DBL_AEBS_Livestock", "IGUI_DBL_AEBS_LowAir" }
Radio.AEBS_MAX_H = 2               -- un passage sort au bulletin suivant s'il date de moins de 2 heures de jeu
Radio.WILD_FLIGHT = { pass = true, dive = true, climb = true, landing = true, takeoff = true }

-- Le côté de la carte où se trouve (x, y) : grille 3 × 3 des bornes de la carte (en cases). Le nord est vers les y
-- petits (IsoDirections.N = 0, -1). Rend la clé du nom de zone de l'AEBS du jeu (Translate/<langue>/
-- DynamicRadio.json : AEBS_zone_name_s, …, déjà traduite dans toutes les langues du jeu).
Radio.ZONES = { { "nw", "n", "ne" }, { "w", "c", "e" }, { "sw", "s", "se" } }
function Radio.zoneKey(x, y, minX, minY, maxX, maxY)
    local function third(v, lo, hi)
        if hi <= lo then return 2 end
        local t = (v - lo) / (hi - lo)
        if t < 1 / 3 then return 1 end
        if t < 2 / 3 then return 2 end
        return 3
    end
    return "AEBS_zone_name_" .. Radio.ZONES[third(y, minY, maxY)][third(x, minX, maxX)]
end

-- Les bornes de la carte chargée, en cases (cellules du jeu × leur taille).
-- 0.10.20 : les cellules qui ont des données (IsoMetaGrid.getCellData : celles des cartes chargées ; en 42.23.0, les
-- 4 065 cellules de « Muldraugh, KY », 0,0 à 77,62, autant que ses fichiers .lotheader), cherchées une fois puis
-- gardées. Relecture du 2026-12-22, vu en jeu (serveur dédié et partie hébergée, 42.23.0) : getCellMinX… et
-- getMinX… de la grille donnent -250 à 250 cellules, tout le monde possible ; chaque passage tombait au centre de
-- cette grille, et la ligne de l'AEBS disait toujours « secteur du centre ». Le balayage des 251 001 cellules coûte
-- 124 ms sur le serveur dédié, une fois (au premier passage dit). Sans la grille : getCellMinX… comme avant.
Radio.bounds = nil
function Radio.mapBounds()
    local b = Radio.bounds
    if b then return b[1], b[2], b[3], b[4] end
    local ok, x0, y0, x1, y1, size = pcall(function()
        local mg = getWorld():getMetaGrid()
        local a0, b0, a1, b1
        for x = mg:getMinX(), mg:getMaxX() do
            for y = mg:getMinY(), mg:getMaxY() do
                if mg:getCellData(x, y) ~= nil then      -- (x croissant : le premier est le plus petit)
                    a0, a1 = a0 or x, x
                    if b0 == nil or y < b0 then b0 = y end
                    if b1 == nil or y > b1 then b1 = y end
                end
            end
        end
        return a0, b0, a1, b1, getCellSizeInSquares()
    end)
    if ok and x0 and size then
        Radio.bounds = { x0 * size, y0 * size, (x1 + 1) * size, (y1 + 1) * size }
        b = Radio.bounds
        return b[1], b[2], b[3], b[4]
    end
    ok, x0, y0, x1, y1, size = pcall(function()
        return getCellMinX(), getCellMinY(), getCellMaxX(), getCellMaxY(), getCellSizeInSquares()
    end)
    if not ok or not size then return nil end
    return x0 * size, y0 * size, (x1 + 1) * size, (y1 + 1) * size
end

-- ---------------------------------------------------------------- textes anglais de repli (= Translate/EN/IG_UI.json)
Radio.EN = {
    IGUI_DBL_RadioChannel = "Families' frequency",
    IGUI_DBL_Earl_Hello = "This is Earl, on the families' frequency. If you can hear me, don't answer yet. Listen.",
    IGUI_DBL_Earl_Road = "The road to Muldraugh is shut. Soldiers. They let nobody through.",
    IGUI_DBL_Earl_BeastsOut = "The beasts came out of their holes last night. All of them, I think. They're hunting.",
    IGUI_DBL_Earl_Dead = "They don't touch the dead. They burn them, and they go.",
    IGUI_DBL_Earl_Roof = "Those who were never shown: stay under a roof. A beast never goes under a roof.",
    IGUI_DBL_Earl_Out = "Earl, out.",
    IGUI_DBL_Earl_Hello2 = "This is Earl.",
    IGUI_DBL_Earl_Sexton = "No word from the Sextons. Their chimney's gone cold.",
    IGUI_DBL_Earl_Whistle = "If you still have your whistle, blow it far from the houses.",
    IGUI_DBL_Earl_Feed = "Feed your beasts. A hungry beast knows nobody.",
    IGUI_DBL_Earl_Soldiers = "And don't talk to the soldiers. Not this time.",
    IGUI_DBL_Earl_Phones = "The phones have been dead since the fifth.",
    IGUI_DBL_Earl_Mine = "Old Rust flew over the house this morning. She didn't land.",
    IGUI_DBL_Earl_Kiln = "If anyone's at the Hollow, light the lime kiln. I'll see the smoke.",
    IGUI_DBL_Earl_Names = "This is Earl. I'm going to read the names. If it's yours, whistle into the set.",
    IGUI_DBL_Earl_Names2 = "This is Earl. Same as yesterday. The names.",
    IGUI_DBL_Earl_Pruitt = "The Pruitts. The house on the ridge. ... That's me. Darlene, I'm still here.",
    IGUI_DBL_Earl_Sextons = "The Sextons. ... Nobody.",
    IGUI_DBL_Earl_Spurlock = "The Spurlocks. Ruby, if you can hear me, the boat's still at the ford.",
    IGUI_DBL_Earl_Akers = "The Akers. Hollis, Tammy. ... Nobody.",
    IGUI_DBL_Earl_KeepOn = "I'll leave the set on.",
    IGUI_DBL_Earl_WhistleSound = "*two whistled notes, the second one lower*",
    IGUI_DBL_Earl_Static = "<fzzt>",
    IGUI_DBL_Earl_Came = "She came. I'm going to feed her.",
    IGUI_DBL_AEBS_Contact = "Large airborne contact, %1 sector. Non-mechanical. No transponder.",
    IGUI_DBL_AEBS_Livestock = "Livestock losses reported, %1 sector. Avoid open ground.",
    IGUI_DBL_AEBS_LowAir = "Low-altitude air activity, %1 sector. Not an aircraft.",
}

-- Langues de nos traductions (les dossiers Translate/ du mod).
Radio.LANGS = { EN = true, FR = true, ES = true, ES_CL = true, ES_MX = true, AR = true, PTBR = true, RU = true, CN = true }
-- Les côtés de la carte en anglais (Translate/EN/DynamicRadio.json du jeu), pour une ligne de l'AEBS toute en anglais.
Radio.ZONE_EN = {
    AEBS_zone_name_nw = "North-West", AEBS_zone_name_n = "North", AEBS_zone_name_ne = "North-East",
    AEBS_zone_name_w = "West", AEBS_zone_name_c = "Central", AEBS_zone_name_e = "East",
    AEBS_zone_name_sw = "South-West", AEBS_zone_name_s = "South", AEBS_zone_name_se = "South-East",
}
Radio.MOD_ID = "DragonBloodline"
Radio.TRANSLATE = "media/lua/shared/Translate/"

-- La langue de cette machine (Translator.getLanguage : « FR », « ES_MX »…), « EN » si on ne la connaît pas.
function Radio.lang()
    local ok, l = pcall(function() return tostring(Translator.getLanguage():name()) end)
    if ok and type(l) == "string" and l ~= "" and l ~= "nil" then return l end
    return "EN"
end

-- Un objet JSON plat « { "clé": "texte", … } » (nos fichiers de traduction) en table. Comprend \" \\ \n \t.
function Radio.parseJson(s)
    local t, i = {}, 1
    while true do
        local _, b, k = s:find('"([^"\\]+)"%s*:%s*"', i)
        if not b then break end
        local parts, j = {}, b + 1
        while true do
            local q = s:find('[\\"]', j)
            if not q then return t end
            parts[#parts + 1] = s:sub(j, q - 1)
            if s:sub(q, q) == '"' then j = q + 1; break end
            local e = s:sub(q + 1, q + 1)
            parts[#parts + 1] = (e == "n" and "\n") or (e == "t" and "\t") or e
            j = q + 2
        end
        t[k] = table.concat(parts)
        i = j
    end
    return t
end

-- Nos textes de cette langue, lus une fois dans le fichier du mod (getModFileReader, chemin depuis le dossier 42 du
-- mod : vérifié sur le serveur dédié le 06/12/2026), ou nil si le fichier manque.
function Radio.own(lang)
    Radio.OWN = Radio.OWN or {}
    if Radio.OWN[lang] == nil then
        local ok, t = pcall(function()
            local r = getModFileReader(Radio.MOD_ID, Radio.TRANSLATE .. lang .. "/IG_UI.json", false)
            if not r then return nil end
            local lines = {}
            while true do
                local l = r:readLine()
                if l == nil then break end
                lines[#lines + 1] = l
            end
            r:close()
            return Radio.parseJson(table.concat(lines, "\n"))
        end)
        Radio.OWN[lang] = (ok and type(t) == "table") and t or false
    end
    return Radio.OWN[lang] or nil
end

-- Le texte d'une clé dans la langue de cette machine : la traduction chargée par le jeu (getTextOrNull, sans message
-- d'erreur au journal), sinon nos fichiers lus par nous (serveur dédié), sinon l'anglais de Radio.EN. zoneKey (ligne
-- de l'AEBS) : le nom du côté de la carte remplace %1, dans la langue de la ligne (le jeu le traduit dans toutes ses
-- langues ; en anglais, Radio.ZONE_EN) : jamais une ligne à moitié anglaise.
-- le nom d'un côté de la carte : celui du jeu (sa langue), sinon l'anglais
local function zoneName(zoneKey, english)
    local z = english and Radio.ZONE_EN[zoneKey] or nil
    if z == nil then
        local ok, r = pcall(function() return getTextOrNull(zoneKey) end)
        if ok and type(r) == "string" and r ~= "" and r ~= zoneKey then z = r end
    end
    return z or Radio.ZONE_EN[zoneKey] or tostring(zoneKey)
end

function Radio.text(key, zoneKey)
    local lang = Radio.lang()
    local t = nil
    if lang ~= "EN" and Radio.LANGS[lang] then
        -- 0.10.39 : le côté de la carte donné au jeu dans le même appel. Avec la clé seule, un texte qui a %1 faisait
        -- écrire au jeu un avertissement avec une MissingFormatArgumentException (« Missing arguments for », mesuré
        -- sur 42.23.0 dans une partie sans debug) ; le texte revenait avec « %1$s », remplacé plus bas.
        local zl = zoneKey ~= nil and zoneName(zoneKey, false) or nil
        local ok, r = pcall(function() if zl ~= nil then return getTextOrNull(key, zl) end return getTextOrNull(key) end)
        if ok and type(r) == "string" and r ~= "" and r ~= key then t = r end
        if t == nil then
            local own = Radio.own(lang)
            if own and type(own[key]) == "string" and own[key] ~= "" then t = own[key] end
        end
    end
    local english = t == nil
    if english then t = Radio.EN[key] or key end
    if zoneKey ~= nil then
        local z = zoneName(zoneKey, english)
        local rep = (z:gsub("%%", "%%%%"))
        t = t:gsub("%%1%$s", rep)          -- le jeu range « %1 » sous la forme « %1$s » (getTextOrNull, vu en solo)
        t = t:gsub("%%1", rep)             -- nos fichiers lus par nous gardent « %1 »
    end
    return t
end
