-- Dragon Bloodline : l'histoire de la 0.4, « Les Familles du Creux » (fichier partagé : serveur, joueurs, solo).
--
-- L'univers (docs/recherche/11_univers_histoire.md § 4 B) : depuis plus de deux siècles, quelques familles des
-- collines du comté gardent des dragons dans les gouffres calcaires. À sept ans, chaque enfant est « présenté au
-- Creux » : le dragon apprend son odeur. En 1958, l'armée a ouvert un dossier (« BRAISE ») puis l'a classé.
-- En juillet 1993, les familles sont mortes ou ont tourné, et leurs dragons sont sortis chasser.
--
-- Ce fichier :
--   - les identifiants des objets de l'histoire (scripts/DragonBloodline/DBL_Lore.txt) ;
--   - Lore.onCreate : la fonction OnCreate des objets à lire (9 en 0.8). Elle leur pose la donnée « printMedia »
--     que le jeu lit pour ouvrir sa fenêtre des imprimés (menu « Inspecter ») : c'est ce que fait le jeu pour ses
--     prospectus (RecipeCodeHelper.setPrintMediaInfo : {id, title, info, text} et literatureTitle = title) ;
--   - 0.8, « Le Registre du Creux » : les variantes d'un même objet (feuillets de quatre familles, carnet du nid
--     avec ou sans Knox Visitor), tirées par le serveur à la création de l'objet ;
--   - le nom du dragon cité dans la Lettre de Mémé ;
--   - la compétence « Dressage de dragon » des livres (DBL_DragonHandling, déclarée dans media/perks.txt).
-- Le serveur donne la lettre (server/DragonBloodline/DBL_LoreServer.lua) et met les objets dans le butin
-- (server/DragonBloodline/DBL_LoreLoot.lua) ; chaque joueur affiche les textes (client/DragonBloodline/DBL_LoreClient.lua).

require "DragonBloodline/DBL_Core"

DragonBloodline = DragonBloodline or {}
local DBL = DragonBloodline
DBL.Lore = DBL.Lore or {}
local Lore = DBL.Lore

Lore.MODULE = "DragonBloodline"
Lore.LETTER = "DragonBloodline.DBL_MamawLetter"     -- la Lettre de Mémé (objet de départ)
Lore.JOB_ID = "dragonbloodline:dragonrider_job"     -- le métier « Dragonnier » (déclaré dans media/registries.lua)
Lore.PERK_ID = "DBL_DragonHandling"                 -- la compétence « Dressage de dragon » (media/perks.txt)
Lore.FALLBACK_PERK = "Husbandry"                    -- « Élevage » : prise par les livres si DBL_DragonHandling manque

-- Les objets à lire : type de l'objet → identifiant de l'imprimé. Clés de texte, comme celles du jeu :
--   Print_Media_<id>_title (titre), Print_Media_<id>_info (mise en page, Print_Media.json),
--   Print_Text_<id>_info (texte, Print_Text.json ; « \n » = retour à la ligne).
Lore.MEDIA = {
    DBL_MamawLetter = "DBL_MamawLetter",          -- Lettre de Mémé
    DBL_BiblePage = "DBL_BiblePage",              -- Feuillet du Registre du Creux (0.8 ; « Page de Bible de famille » avant)
    DBL_NestNotebook = "DBL_NestNotebook",        -- Carnet du nid
    DBL_EmberNote = "DBL_EmberNote",              -- Note du dossier BRAISE (l'original, seulement au bunker en 0.8)
    DBL_EmberCopy = "DBL_EmberCopy",              -- 0.8 : fiche de renvoi du dossier BRAISE (bureaux de l'armée)
    DBL_LandDeed = "DBL_LandDeed",                -- 0.8 : copie d'un acte de 1789
    DBL_PublisherLetter = "DBL_PublisherLetter",  -- 0.8 : lettre d'un éditeur de Louisville (1961)
    DBL_FarrierLedger = "DBL_FarrierLedger",      -- 0.8 : page du livre de comptes de la forge de Coalfield (1882)
    DBL_LimeLabel = "DBL_LimeLabel",              -- 0.8 : étiquette de sac de chaux
}

-- 0.8, « Le Registre du Creux » : un objet, plusieurs textes. Le serveur (ou le solo) tire la variante à la
-- création de l'objet (Lore.onCreate) ; la donnée printMedia suit l'objet (sauvegarde et réseau) et chaque joueur
-- lit les textes dans sa langue. Le premier identifiant est celui d'avant la 0.8 (les objets déjà trouvés le
-- gardent) : le feuillet des Pruitt garde l'identifiant de l'ancienne « Page de Bible de famille ».
Lore.VARIANTS = {
    DBL_BiblePage = { "DBL_BiblePage", "DBL_Registry_Sexton", "DBL_Registry_Spurlock", "DBL_Registry_Akers" },
}
-- Pont avec Knox Visitor (même auteur) : si ce mod est actif, un carnet du nid sur deux a la variante où « une
-- lumière est tombée » le soir du 4 juillet. Rien ne dit ce que c'était.
Lore.KNOX_MOD = "KnoxVisitor"
Lore.KNOX_NOTEBOOK = "DBL_NestNotebook_Knox"

local OUR_IDS = {}
for _, id in pairs(Lore.MEDIA) do OUR_IDS[id] = true end
for _, list in pairs(Lore.VARIANTS) do
    for _, id in ipairs(list) do OUR_IDS[id] = true end
end
OUR_IDS[Lore.KNOX_NOTEBOOK] = true

-- Les trois volumes du Manuel du dragonnier (livres de compétence).
Lore.BOOKS = { "DragonBloodline.DBL_RiderManual1", "DragonBloodline.DBL_RiderManual2", "DragonBloodline.DBL_RiderManual3" }

-- Est-ce un imprimé de ce mod ? (id = item:getModData().printMedia.id)
function Lore.isOurMedia(id)
    return type(id) == "string" and OUR_IDS[id] == true
end

-- Les clés de texte d'un imprimé.
function Lore.mediaKeys(id)
    return { id = id, title = "Print_Media_" .. id .. "_title", info = "Print_Media_" .. id .. "_info",
             text = "Print_Text_" .. id .. "_info" }
end

-- Un mod est-il actif ? (getActivatedMods : liste des identifiants, ISPauseModListUI.lua du jeu ; même fonction que
-- KV_SiteServer.lua de Knox Visitor). Un identifiant peut être écrit avec « \ » devant (listes de mods de la 42).
function Lore.modActive(id)
    if not id or type(getActivatedMods) ~= "function" then return false end
    local ok, list = pcall(getActivatedMods)
    if not ok or not list then return false end
    for i = 0, list:size() - 1 do
        local m = tostring(list:get(i))
        if m == id or m == "\\" .. id then return true end
    end
    return false
end

-- L'imprimé d'un objet qu'on crée : sa variante tirée au hasard, ou son seul texte ; nil si ce n'est pas un objet
-- à lire de ce mod.
function Lore.pickMedia(itemType)
    local id = Lore.MEDIA[itemType]
    if not id then return nil end
    local list = Lore.VARIANTS[itemType]
    if list then return list[ZombRand(#list) + 1] or id end
    if itemType == "DBL_NestNotebook" and Lore.modActive(Lore.KNOX_MOD) and ZombRand(2) == 0 then
        return Lore.KNOX_NOTEBOOK
    end
    return id
end

-- OnCreate des objets à lire (champ OnCreate des scripts) : le jeu l'appelle à la création de l'objet, sur la
-- machine qui le crée (le serveur pour le butin et la lettre). La donnée suit l'objet (sauvegarde et réseau).
-- Un objet qui a déjà son imprimé le garde (la variante n'est jamais tirée deux fois).
function Lore.onCreate(item)
    if item == nil then return end
    local md = item:getModData()
    local old = md.printMedia
    if type(old) == "table" and Lore.isOurMedia(old.id) then return end
    local id = Lore.pickMedia(item:getType())
    if not id then return end
    md.printMedia = Lore.mediaKeys(id)
    md.literatureTitle = md.printMedia.title     -- « Relire » et « Lu(e) récemment », comme les imprimés du jeu
end

-- ---------------------------------------------------------------- le nom du dragon dans la lettre
-- Le nom passe dans la mise en page du jeu : on retire les caractères qu'elle utilise (< > ^) et ceux de nos
-- repères ({ }), et les retours à la ligne. nil si rien ne reste.
function Lore.cleanName(s)
    if type(s) ~= "string" then return nil end
    s = string.gsub(s, "[<>%^{}\r\n]", "")
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    if s == "" then return nil end
    return s
end

-- Le nom du dragon de la famille de ce personnage, ou nil s'il n'est pas (encore) connu.
-- DBL.familyDragonName(player) (shared/DragonBloodline/DBL_Dragon.lua) rend le nom du dragon du compte ; sans
-- dragon (ou si la fonction manque), la lettre prend le nom par défaut (« Vieille-Rouille » / "Old Rust", clé
-- IGUI_DBL_DefaultDragonName). Une erreur dans cette fonction ne doit pas empêcher de donner ou de lire la
-- lettre : appel protégé. Si le nom rendu est une clé de texte (IGUI_…), il est traduit.
-- Le nom d'un dragon à noter sur la lettre, sans le traduire : le nom donné par le joueur, sinon la clé du nom tiré
-- au hasard (Dragon.displayName fait la même chose en le traduisant). nil sans dragon.
function Lore.storedName(d)
    if type(d) ~= "table" then return nil end
    if type(d.name) == "string" and d.name ~= "" then return d.name end
    local k = tonumber(d.nameId)
    if k == nil then return nil end
    return "IGUI_DBL_DragonName" .. tostring(math.floor(k))
end

function Lore.familyName(player)
    if player == nil then return nil end
    local ok, name = pcall(function()
        local name = DBL.familyDragonName and DBL.familyDragonName(player)
        return name
    end)
    if not ok then
        DBL.log("lore: familyDragonName error: " .. tostring(name))
        return nil
    end
    if type(name) == "string" and string.sub(name, 1, 5) == "IGUI_" then name = getText(name) end
    return Lore.cleanName(name)
end

function Lore.defaultName()
    return getText("IGUI_DBL_DefaultDragonName")
end

-- Le nom à écrire dans la lettre : celui noté sur la lettre par le serveur quand il l'a donnée (DBL_dragon),
-- sinon celui que connaît le jeu du lecteur, sinon le nom par défaut.
function Lore.letterName(item, player)
    local md = item and item:hasModData() and item:getModData() or nil
    local raw = md and md.DBL_dragon
    if type(raw) == "string" and string.sub(raw, 1, 5) == "IGUI_" then raw = getText(raw) end
    local name = Lore.cleanName(raw)
    if not name then name = Lore.familyName(player) end
    if not name then name = Lore.defaultName() end
    return name
end

-- ---------------------------------------------------------------- textes à afficher
-- Dans string.gsub, « % » est spécial dans le texte de remplacement : on le double.
local function literal(s)
    return (string.gsub(s, "%%", "%%%%"))
end

-- Le texte d'un imprimé, avec le nom du dragon à la place de {dragon}.
function Lore.fillText(text, name)
    return (string.gsub(text, "{dragon}", literal(name or "")))
end

-- La mise en page d'un imprimé (Print_Media_<id>_info) avec son texte à la place de {texte} : dans la mise en
-- page du jeu, « ^ » est le retour à la ligne et < > séparent les éléments (PZAPI/ui/organisms/PrintMedia.lua).
function Lore.fillLayout(layout, text)
    local body = string.gsub(text, "\\n", "^")
    body = string.gsub(body, "[<>]", "")
    return (string.gsub(layout, "{texte}", literal(body)))
end

-- ---------------------------------------------------------------- qui reçoit la lettre
-- Le personnage a-t-il le métier « Dragonnier » ? (CharacterProfession:toString() rend son identifiant
-- « espace:nom », comme le registre du jeu ; appel protégé : le métier n'existe que si son script est chargé.)
function Lore.hasRiderJob(player)
    if player == nil then return false end
    local ok, yes = pcall(function()
        local desc = player:getDescriptor()
        local prof = desc and desc:getCharacterProfession()
        return prof ~= nil and prof:toString() == Lore.JOB_ID
    end)
    return ok and yes == true
end

-- À sa création, ce personnage est-il un dragonnier ? Le métier, ou le trait (personnages faits comme en 0.3,
-- ou trait donné autrement).
function Lore.isRiderAtCreation(player)
    return Lore.hasRiderJob(player) or DBL.isRider(player)
end

-- ---------------------------------------------------------------- la compétence des livres
-- La compétence « Dressage de dragon », ou nil si le jeu ne la connaît pas. Le jeu range chaque compétence de
-- mod dans la table Perks sous son nom (CustomPerks.initLua, avant le chargement du Lua) ; Perks.FromString
-- rend Perks.MAX (et non nil) pour un nom inconnu : on vérifie donc son identifiant.
function Lore.handlingPerk()
    if Perks == nil then return nil end
    local p = Perks[Lore.PERK_ID]
    if p ~= nil then return p end
    local ok, q = pcall(function()
        local r = Perks.FromString(Lore.PERK_ID)
        if r ~= nil and r:getId() == Lore.PERK_ID then return r end
        return nil
    end)
    if ok then return q end
    return nil
end
