-- Dragon Bloodline : affichage des objets de l'histoire chez le joueur (Lettre de Mémé, Page de Bible de famille,
-- Carnet du nid, Note du dossier BRAISE).
--
-- Le jeu ouvre un imprimé à la fin de la lecture (ISReadABook:perform → displayPrintMedia, chez le joueur) : il
-- prend le titre, la mise en page et le texte par getText(clé) (shared/TimedActions/ISReadABook.lua, l. 252-264)
-- et les donne à sa fenêtre PZAPI.UI.PrintMedia (vue « image » : la feuille ; bouton carnet : le texte seul).
-- Nos textes ont deux repères qu'il faut remplir avant :
--   {dragon} dans le texte (Print_Text.json) : le nom du dragon de la famille (Lettre de Mémé) ;
--   {texte}  dans la mise en page (Print_Media.json) : le texte lui-même, écrit sur la feuille (un seul texte à
--            traduire pour les deux vues).
-- Pour nos imprimés seulement, getText est remplacé le temps de cet appel par une version qui remplit ces
-- repères, puis remis tel quel (même en cas d'erreur). Les imprimés du jeu ne passent pas par là.

require "TimedActions/ISReadABook"
require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Lore"

local DBL = DragonBloodline
local Lore = DBL.Lore

-- Les trois textes d'un de nos imprimés, prêts à afficher : titre, mise en page remplie, texte rempli.
-- getTextFn : la vraie fonction getText du jeu.
function Lore.mediaTexts(val, name, getTextFn)
    local text = Lore.fillText(getTextFn(val.text), name)
    local layout = Lore.fillLayout(getTextFn(val.info), text)
    return getTextFn(val.title), layout, text
end

function Lore.wrapReader()
    if not ISReadABook or not ISReadABook.displayPrintMedia or ISReadABook.DBL_loreWrapped then return false end
    local original = ISReadABook.displayPrintMedia
    ISReadABook.DBL_loreWrapped = true
    ISReadABook.displayPrintMedia = function(self)
        local item = self.item
        local val = item and item:hasModData() and item:getModData().printMedia or nil
        if not (val and Lore.isOurMedia(val.id)) then return original(self) end
        local realGetText = getText
        local name = Lore.letterName(item, self.character)
        local _, layout, text = Lore.mediaTexts(val, name, realGetText)
        getText = function(key, ...)
            if key == val.text then return text end
            if key == val.info then return layout end
            return realGetText(key, ...)
        end
        local ok, err = pcall(original, self)
        getText = realGetText
        if not ok then error(err) end
    end
    return true
end

Lore.wrapReader()
