-- Dragon Bloodline : la cassette « Films de famille 1958-1966 » (0.10.0) — fichier partagé.
--
-- Une VHS maison : les films 8 mm d'une famille du Creux, recopiés sur cassette. Elle se regarde comme les cassettes du
-- jeu, dans un magnétoscope branché sur une télé ; le texte s'affiche dans la langue de chaque joueur (chaque machine
-- enregistre les cassettes, et les textes sont des clés RM_ de Translate/<langue>/Recorded_Media.json).
--
-- Comment le jeu fait (vérifié avec jdis.py, jeu 42.22.2) :
--   - Les cassettes sont dans la table RecMedia, lue à l'événement OnInitRecordedMedia (media/lua/shared/
--     RecordedMedia/ISRecordedMedia.lua : RecordedMedia.register, puis titre et lignes). Les numéros sont gardés dans
--     la sauvegarde et envoyés par le serveur aux joueurs (RecordedMedia.sendRequestData) : une cassette ajoutée par un
--     mod prend le numéro suivant, sans décaler celles d'une partie déjà commencée.
--   - Le butin (ItemPickerJava.doRollItemInternal) donne à tout objet dont le script a une MediaCategory une cassette au
--     hasard de cette catégorie, ou retire l'objet. Notre objet n'a donc PAS de MediaCategory : sa fonction OnCreate
--     lui pose notre cassette (InventoryItem.setRecordedMediaData), et le jeu en fait une VHS (catégorie autre que
--     « CDs » : type 1, RecordedMedia.getMediaTypeForCategory) qui prend le nom traduit de la cassette.
--   - Notre catégorie, « DBL-VHS », n'est jamais tirée au hasard (getRandomFromCategory ne connaît que les CD, les VHS
--     du commerce et les VHS maison) : la cassette n'existe que là où le mod la pose (DBL_LoreLoot.lua).

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline

DBL.Films = DBL.Films or {}
local Films = DBL.Films

Films.ID = "dbl-family-films-1958-1966"
-- 0.10.19 : la fenêtre Littérature du jeu fait un onglet par catégorie, titré par getText("IGUI_LiteratureUI_RecordedMedia_"
-- .. catégorie) (ISLiteratureUI.lua) : la clé est dans IG_UI.json (avant, la clé brute s'affichait, vu en jeu le 2026-12-22).
Films.CATEGORY = "DBL-VHS"
Films.ITEM = "DragonBloodline.DBL_FamilyFilms"
Films.LINES = 10
Films.COLOR = { 0.80, 0.78, 0.72 }   -- descriptions des images (film muet)

RecMedia = RecMedia or {}
do
    local lines = {}
    for i = 1, Films.LINES do
        lines[i] = { text = "RM_DBL_Films_" .. i, r = Films.COLOR[1], g = Films.COLOR[2], b = Films.COLOR[3], codes = "BOR-1" }
    end
    RecMedia[Films.ID] = {
        itemDisplayName = "RM_DBL_Films_Item",
        title = "RM_DBL_Films_Title",
        subtitle = nil,
        author = nil,
        extra = nil,
        spawning = 0,
        category = Films.CATEGORY,
        lines = lines,
    }
end

-- Les données de la cassette chez le jeu (après OnInitRecordedMedia), ou nil.
function Films.media()
    local ok, md = pcall(function() return getZomboidRadio():getRecordedMedia():getMediaData(Films.ID) end)
    if ok then return md end
    return nil
end

-- OnCreate de l'objet (champ OnCreate du script) : le jeu l'appelle à la création, là où l'objet naît (le serveur pour
-- le butin en multijoueur).
function Films.onCreate(item)
    if item == nil then return end
    local md = Films.media()
    if md == nil then
        DBL.log("films: recorded media " .. Films.ID .. " not found")
        return
    end
    item:setRecordedMediaData(md)
end
