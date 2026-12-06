-- Dragon Bloodline : l'écaille de mue à la cueillette (0.9.0) — fichier partagé.
--
-- « En fouillant les bois et les champs, très rarement : une écaille de mue. » Comme les objets anciens du jeu
-- (shared/Foraging/Categories/Artifacts.lua : pièce d'or, chance 1), dans la catégorie « Artifacts », dans les bois et
-- les champs, jamais en ville. Rouille, Noir et Gris seulement : la Pie calcaire est trop rare pour traîner dans les
-- bois (on ne la trouve qu'à son propre dragon ou au reposoir d'un sauvage de cette robe).
--
-- Quand : le jeu prépare ses tables de cueillette au chargement de la carte (forageSystem.init, OnLoadedMapZones) et
-- prévient les mods juste avant d'y mettre les objets (événement du jeu preAddItemDefs, forageSystem.lua l. 725 ; le
-- jeu conseille ces événements en tête du fichier). Les options de la partie sont alors connues : pas d'écaille si
-- l'option « Écailles de mue » est décochée ou s'il n'y a aucun dragon sauvage (option « Nombre de dragons sauvages »).
-- Multijoueur : le serveur et chaque joueur font les mêmes tables ; c'est le serveur qui donne l'objet ramassé
-- (forageServer.onPickup).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_API"
require "DragonBloodline/DBL_Crafts"

local DBL = DragonBloodline

DBL.Forage = DBL.Forage or {}
local Forage = DBL.Forage

Forage.CHANCE = 1               -- comme la pièce d'or du jeu
Forage.ROBES = { "R", "N", "G" }
Forage.ZONES = { "Forest", "DeepForest", "PHForest", "PRForest", "BirchForest", "OrganicForest", "Vegitation", "FarmLand" }

function Forage.enabled()
    return DBL.Crafts.moltOn() and (tonumber(DBL.sandbox("WildDragons", 1)) or 1) > 0
end

-- Les définitions (une par robe), pour forageSystem.addForageDef.
function Forage.defs()
    local out = {}
    for _, r in ipairs(Forage.ROBES) do
        local zones = {}
        for _, z in ipairs(Forage.ZONES) do zones[z] = Forage.CHANCE end
        out["DBL_MoltScale" .. r] = {
            type = DBL.API.scaleType(r),
            skill = 3,
            xp = 20,
            categories = { "Artifacts" },
            zones = zones,
            spawnFuncs = forageSystem and { forageSystem.doGenericItemSpawn } or nil,
            forceOutside = true,
            canBeAboveFloor = false,
            itemSizeModifier = 0.5,
            isItemOverrideSize = true,
        }
    end
    return out
end

function Forage.onPreAddItemDefs(fs)
    fs = fs or forageSystem
    if not fs or not fs.addForageDef then return end
    if not Forage.enabled() then
        DBL.log("forage: no molt scales (option off or no wild dragon)")
        return
    end
    local n = 0
    for name, def in pairs(Forage.defs()) do
        def.spawnFuncs = { fs.doGenericItemSpawn }
        fs.addForageDef(name, def)
        n = n + 1
    end
    DBL.log("forage: " .. n .. " molt scale definitions added")
end

if Events and Events.preAddItemDefs then
    Events.preAddItemDefs.Add(Forage.onPreAddItemDefs)
end
