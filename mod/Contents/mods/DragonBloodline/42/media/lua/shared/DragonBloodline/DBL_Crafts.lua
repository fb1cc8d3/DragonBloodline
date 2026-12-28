-- Dragon Bloodline : ce que le dragon fait et ce qu'il laisse (0.9.0, « Le souffle qui cuit ») — fichier partagé.
--
-- Le serveur décide de tout (DBL_Server.lua) ; le jeu du joueur se sert des mêmes valeurs pour griser une entrée du
-- menu avec la bonne raison (DBL_Care.lua, DBL_Client.lua). Ici : les valeurs et les petites vérifications communes.
--
--   Souffle de cokerie : 8 charbons de bois (Base.Charcoal ou Base.CharcoalCrafted) → 4 cokes (Base.Coke), le
--     rendement du four à dôme du jeu (MakeCoke, entity_dome_kiln_craftRecipe.txt) ; une charge de souffle, 5 %
--     d'endurance, la faim d'un souffle ; palier 2 de la compétence (le souffle).
--   Écaille de mue : une par robe (DBL_MoltScaleR/N/G/P). Votre dragon en perd une quand vous le caressez, s'il a un
--     lien d'au moins 40 et une santé d'au moins 0,5 : 1 fois sur 5, une par jour de jeu au plus (deux avec un lien de
--     80). Aussi, très rarement, à la cueillette (DBL_Forage.lua) et aux reposoirs des sauvages (DBL_Server.lua).
--   Onguents du Creux : cataplasme d'argile (+0,25 de santé), onguent au saindoux (+0,15, 3 usages), fumée de
--     camomille (humeur -20, nervosité deux fois plus courte) ; un soin qui guérit toutes les 2 heures de jeu, une
--     fumée par heure ; chaque soin : lien +1, +1 XP de Dressage.
--   Sifflet du Creux : celui de la famille. Le Dragonnier s'en sert pour appeler son dragon ; un survivant qui n'a
--     jamais été présenté attire un sauvage (option « Le sifflet attire les sauvages », coupée par défaut en
--     multijoueur), une fois par jour de jeu au plus.
--   Saut en parachute : avec Knox Parachute, un cavalier qui porte un parachute plié peut sauter de son dragon en vol
--     (3 étages au moins au-dessus du sol) ; la voile s'ouvre comme pour toute chute (Knox Parachute).
--   Tertre : option « Le dragon peut mourir » : six pierres en tertre (le cairn du jeu) à moins de 3 cases de là où il
--     est tombé, dans les 30 jours ; le dragon suivant commence au lien 40 au lieu de 30.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Lore"

local DBL = DragonBloodline
DBL.Crafts = DBL.Crafts or {}
local Crafts = DBL.Crafts

-- ---------------------------------------------------------------- souffle de cokerie
Crafts.CHARCOAL = { ["Base.Charcoal"] = true, ["Base.CharcoalCrafted"] = true }
Crafts.COKE_IN = 8
Crafts.COKE_OUT = 4
Crafts.COKE_TYPE = "Base.Coke"
Crafts.COKE_XP = 2              -- comme une caresse
Crafts.COKE_EVERY_MS = 2500     -- serveur : une cuisson toutes les 2,5 s par joueur en moyenne (l'action dure ≈ 3 s)

-- ---------------------------------------------------------------- écaille de mue
Crafts.MOLT_BOND = 40
Crafts.MOLT_HEALTH = 0.5
Crafts.MOLT_CHANCE = 20         -- % par caresse (une caresse par heure de jeu au plus)
Crafts.MOLT_EVERY_H = 24        -- une par jour de jeu...
Crafts.MOLT_EVERY_H_BOND80 = 12 -- ... deux avec un lien de 80

-- ---------------------------------------------------------------- onguents du Creux
Crafts.SALVES = {
    ["DragonBloodline.DBL_ClayPoultice"] = { heal = 0.25 },
    ["DragonBloodline.DBL_LardSalve"] = { heal = 0.15, uses = true },
    ["DragonBloodline.DBL_ChamomileSmoke"] = { calm = 20 },
}
Crafts.HEAL_EVERY_H = 2         -- un soin qui guérit toutes les 2 heures de jeu
Crafts.CALM_EVERY_H = 1         -- une fumée par heure de jeu
Crafts.SALVE_BOND = 1
Crafts.SALVE_XP = 1
Crafts.SALVE_STRESS = 5         -- un soin qui guérit calme aussi un peu
Crafts.HEAL_EVERY_MS = 2500

-- ---------------------------------------------------------------- sifflet du Creux
Crafts.WHISTLE = "DragonBloodline.DBL_HollowWhistle"
Crafts.LURE_EVERY_H = 24        -- un survivant non présenté : un sauvage attiré par jour de jeu au plus
Crafts.LURE_NEVER, Crafts.LURE_SOLO, Crafts.LURE_ALWAYS = 1, 2, 3

-- ---------------------------------------------------------------- saut en parachute (Knox Parachute)
Crafts.KP_MOD = "KnoxParachute"
Crafts.KP_PACKED = "KnoxParachute.Parachute"
Crafts.JUMP_MIN_H = 3           -- étages de vide sous la selle, au moins (Knox Parachute s'ouvre seul à 2)

-- ---------------------------------------------------------------- reposoirs des sauvages
Crafts.TRACE_CHANCE = 33        -- % des sauvages qui se sont posés et repartent calmement
Crafts.TRACE_SCALE = 25         -- % de ces traces qui ont une écaille de mue
Crafts.TRACE_MAX = 12           -- traces gardées en mémoire (les plus anciennes sont oubliées)
Crafts.TRACE_GAP = 40           -- jamais deux traces à moins de 40 cases...
Crafts.TRACE_GAP_H = 72         -- ... en 3 jours de jeu
Crafts.TRACE_BONES = { "Base.DeerStag_Skull", "Base.LargeAnimalBone", "Base.LargeAnimalBone", "Base.Cow_Skull" }
Crafts.TRACE_NOT_IN = { TownZone = true, TrailerPark = true }

-- ---------------------------------------------------------------- tertre
Crafts.CAIRN_SPRITE = "location_community_cemetary_01_30"   -- le cairn de pierres du jeu (entity_stone_cairn.txt)
Crafts.CAIRN_DIST = 3
Crafts.CAIRN_BOND = 40
Crafts.GRAVE_H = 30 * 24        -- 30 jours de jeu

-- ---------------------------------------------------------------- options
function Crafts.cokeOn() return DBL.sandbox("CokeBreath", true) == true end
function Crafts.moltOn() return DBL.sandbox("MoltScales", true) == true end
function Crafts.tracesOn() return DBL.sandbox("RestingTraces", true) == true end
function Crafts.jumpOn() return DBL.sandbox("ParachuteJump", true) == true end

-- Le sifflet attire-t-il un sauvage pour un survivant non présenté ? (1 jamais, 2 en solo seulement, 3 toujours)
function Crafts.lureOn()
    local v = DBL.sandbox("WhistleLure", Crafts.LURE_SOLO)
    if v == Crafts.LURE_ALWAYS then return true end
    if v == Crafts.LURE_SOLO then return DBL.mode() == "sp" end
    return false
end

-- ---------------------------------------------------------------- petits outils
-- Un mod est-il actif ? (même fonction que pour Knox Visitor : DBL_Lore.lua, Lore.modActive)
function Crafts.modActive(id)
    return DBL.Lore and DBL.Lore.modActive and DBL.Lore.modActive(id) or false
end

local function fullType(item)
    local ok, t = pcall(function() return item:getFullType() end)
    return ok and t or nil
end
Crafts.fullType = fullType

-- Les objets de l'inventaire de ce joueur (sacs compris) dont le type est dans `types`, dans l'ordre du jeu.
function Crafts.itemsOf(player, types)
    local out = {}
    if not player then return out end
    local ok, list = pcall(function()
        return player:getInventory():getAllEvalRecurse(function(it) return types[fullType(it)] == true end)
    end)
    if not ok or not list then return out end
    for i = 0, list:size() - 1 do table.insert(out, list:get(i)) end
    return out
end

-- Les charbons que le dragon peut cuire : jamais ceux mis en favori (étoile), comme dans les recettes du jeu. Le joueur ne
-- les choisit pas ; le serveur connaît l'étoile (InventoryItem.setFavorite(fav, true)). 0.10.26
function Crafts.charcoalOf(player)
    local out = {}
    for _, it in ipairs(Crafts.itemsOf(player, Crafts.CHARCOAL)) do
        if not it:isFavorite() then table.insert(out, it) end
    end
    return out
end

local SALVE_TYPES = {}
for t, _ in pairs(Crafts.SALVES) do SALVE_TYPES[t] = true end
function Crafts.salvesOf(player)
    return Crafts.itemsOf(player, SALVE_TYPES)
end

function Crafts.salveOf(item)
    local t = item and fullType(item)
    return t and Crafts.SALVES[t] or nil
end

-- Un soin peut-il être donné maintenant ? (dragon ou sa description « dst », objet) → ok, clé du refus
function Crafts.salveReady(info, item, nowH)
    local s = Crafts.salveOf(item)
    if not s then return false, "IGUI_DBL_NotASalve" end
    if s.heal then
        if (info.health or 1) >= 0.999 then return false, "IGUI_DBL_NotHurt" end
        if info.healAt and nowH - info.healAt < Crafts.HEAL_EVERY_H then return false, "IGUI_DBL_HealTooSoon" end
    elseif s.calm then
        if (info.stress or 0) < 1 and not info.nervous then return false, "IGUI_DBL_AlreadyCalm" end
        if info.calmAt and nowH - info.calmAt < Crafts.CALM_EVERY_H then return false, "IGUI_DBL_HealTooSoon" end
    end
    return true, nil
end

-- Porte-t-il un parachute plié de Knox Parachute ? (objets portés : IsoGameCharacter.getWornItems)
function Crafts.wearsParachute(player)
    if not player then return false end
    local ok, worn = pcall(function() return player:getWornItems() end)
    if not ok or not worn then return false end
    for i = 0, worn:size() - 1 do
        local w = worn:get(i)
        local it = w and w:getItem()
        if it and fullType(it) == Crafts.KP_PACKED then return true end
    end
    return false
end

-- Le saut est-il possible pour ce joueur (sans regarder la hauteur) ? → ok, clé du refus
function Crafts.canJump(player)
    if not Crafts.jumpOn() or not Crafts.modActive(Crafts.KP_MOD) then return false, "IGUI_DBL_LandFirst" end
    if not Crafts.wearsParachute(player) then return false, "IGUI_DBL_LandFirst" end
    return true, nil
end

-- Une écaille de mue est-elle due à cette caresse ? (serveur ; d : le vrai dragon) → true si oui
function Crafts.moltDue(d, bond, nowH, roll)
    if not Crafts.moltOn() then return false end
    if bond < Crafts.MOLT_BOND or (d.health or 1) < Crafts.MOLT_HEALTH then return false end
    local every = bond >= 80 and Crafts.MOLT_EVERY_H_BOND80 or Crafts.MOLT_EVERY_H
    if d.moltAt and nowH - d.moltAt < every then return false end
    return roll < Crafts.MOLT_CHANCE
end

-- Ce sol est-il loin des villes ? (zones de la carte : getWorld():getMetaGrid():getZonesAt, comme la cueillette du jeu)
function Crafts.wildGround(x, y)
    local ok, zones = pcall(function() return getWorld():getMetaGrid():getZonesAt(math.floor(x), math.floor(y), 0) end)
    if not ok or not zones then return false end
    for i = 0, zones:size() - 1 do
        local z = zones:get(i)
        local okt, t = pcall(function() return z:getType() end)
        if okt and t and Crafts.TRACE_NOT_IN[t] then return false end
    end
    return true
end
