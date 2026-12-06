-- Dragon Bloodline : la petite API publique (0.9.0, « Le souffle qui cuit »), pour les autres mods.
--
-- Pourquoi : les commandes du serveur sont privées (DBL_Server.lua, local H) et changent d'une version à l'autre. Un
-- mod qui veut se servir du feu d'un dragon (verrerie, forge, la série « Hollow Kin » prévue) passe par ici, et
-- seulement par ici. Rien n'est obligatoire : sans Dragon Bloodline, DragonBloodline.API n'existe pas, et un mod
-- frère vérifie simplement `DragonBloodline and DragonBloodline.API`.
--
-- Où ça tourne : là où sont les vrais dragons, c'est-à-dire sur le serveur en multijoueur (dédié ou partie hébergée),
-- et sur la machine du joueur en solo. Chez un joueur en multijoueur, les fonctions du serveur répondent nil ou false.
--
--   DragonBloodline.API.VERSION                    numéro de l'API (1 en 0.9.0) ; il ne monte que si une fonction change
--   DragonBloodline.API.onBreath(fn)               fn(info) après chaque souffle de feu d'un dragon à soi (voir plus bas)
--   Events.OnDragonBreath.Add(fn)                  la même chose, à la façon des événements du jeu
--   DragonBloodline.API.addBurnFilter(fn)          fn(x, y, z) → true : pas de vrai feu du souffle sur cette case
--   DragonBloodline.API.dragonOf(player)           le dragon de ce joueur (copie en lecture seule), ou nil
--   DragonBloodline.API.useBreath(player, why)     ok, raison : le dragon posé à côté du joueur souffle pour un mod
--   DragonBloodline.API.giveItem(player, type, n)  donne n objets (le serveur décide, le jeu du joueur est prévenu)
--   DragonBloodline.API.scaleType(robe)            l'écaille de mue d'une robe ("R", "N", "G", "P")
--
-- info (souffle) : { kind = "breath" (souffle en vol) ou la raison de useBreath (« coke » pour la cokerie du mod),
--   dragon = numéro, owner = compte, robe = "R"/"N"/"G"/"P", player = le cavalier (IsoPlayer), x, y, z = point visé,
--   ox, oy = départ du jet, hx, hy = direction, reach = portée (cases), zombies = nombre de zombies touchés,
--   burns = { { x, y, z }, ... } (cases où un vrai feu va prendre, peut être vide) }.
-- Les fonctions écoutées tournent dans un pcall : une erreur d'un autre mod ne casse pas le souffle (elle est écrite
-- dans le journal du jeu).

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.API = DBL.API or {}
local API = DBL.API

API.VERSION = 1
API.listeners = API.listeners or {}
API.burnFilters = API.burnFilters or {}

-- Un événement du jeu de plus (comme le jeu pour OnUseVehicle, server/Vehicles/Vehicles.lua) : Events.OnDragonBreath.
if LuaEventManager and LuaEventManager.AddEvent then
    pcall(LuaEventManager.AddEvent, "OnDragonBreath")
end

function API.onBreath(fn)
    if type(fn) == "function" then table.insert(API.listeners, fn) end
end

function API.addBurnFilter(fn)
    if type(fn) == "function" then table.insert(API.burnFilters, fn) end
end

-- La case est-elle protégée des vrais feux par un autre mod ? (DBL_Server.lua, avant chaque feu)
function API.isProtected(x, y, z)
    for _, fn in ipairs(API.burnFilters) do
        local ok, res = pcall(fn, x, y, z)
        if ok and res == true then return true end
        if not ok then DBL.logError("burnFilter", "API burn filter error: " .. tostring(res)) end
    end
    return false
end

-- Après un souffle (appelé par DBL_Server.lua) : les fonctions écoutées, puis l'événement du jeu.
function API.emitBreath(info)
    for _, fn in ipairs(API.listeners) do
        local ok, err = pcall(fn, info)
        if not ok then DBL.logError("breathListener", "API onBreath listener error: " .. tostring(err)) end
    end
    if triggerEvent then
        local ok, err = pcall(triggerEvent, "OnDragonBreath", info)
        if not ok then DBL.logError("breathEvent", "OnDragonBreath error: " .. tostring(err)) end
    end
end

-- Les écailles de mue, une par robe (objets de scripts/DragonBloodline/DBL_Crafts.txt).
API.SCALES = { R = "DragonBloodline.DBL_MoltScaleR", N = "DragonBloodline.DBL_MoltScaleN",
               G = "DragonBloodline.DBL_MoltScaleG", P = "DragonBloodline.DBL_MoltScaleP" }

function API.scaleType(robe)
    return API.SCALES[robe] or API.SCALES.R
end

-- Fonctions du serveur : remplacées par DBL_Server.lua là où il tourne. Ailleurs (chez un joueur en multijoueur),
-- elles ne font rien.
API.dragonOf = API.dragonOf or function() return nil end
API.useBreath = API.useBreath or function() return false, "IGUI_DBL_ServerOnly" end
API.giveItem = API.giveItem or function() return {} end
