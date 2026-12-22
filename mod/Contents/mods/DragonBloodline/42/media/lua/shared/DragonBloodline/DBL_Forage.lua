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
--
-- 0.10.1 : « jamais en ville » est maintenant tenu. Le jeu ajoute de lui-même des zones à chaque objet : les zones
-- mélangées (forageSystem.addItemDef, l. 1274-1288 : toute zone qui « contient » d'autres biomes reçoit au moins 1,
-- même si l'objet n'est dans aucun de ces biomes ; ainsi « Nav », la route) ; et, relevé en jeu le 2026-12-06
-- (forageSystem.itemDefs), aussi TownZone, TrailerPark et ForagingNav, comme pour la pièce d'or du jeu (pas par ce
-- code Lua). Au signal suivant du jeu (onAddForageDefs, forageSystem.lua l. 729, juste avant generateLootTable), on
-- retire de nos trois écailles les zones de Forage.NOT_IN. Les objets du jeu ne sont pas touchés. Contrôle :
-- tests/sim_dbl.lua (cueillette).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_API"
require "DragonBloodline/DBL_Crafts"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline

DBL.Forage = DBL.Forage or {}
local Forage = DBL.Forage

Forage.CHANCE = 1               -- comme la pièce d'or du jeu
Forage.ROBES = { "R", "N", "G" }
Forage.ZONES = { "Forest", "DeepForest", "PHForest", "PRForest", "BirchForest", "OrganicForest", "Vegitation", "FarmLand" }
Forage.NOT_IN = { "TownZone", "TrailerPark", "Nav", "ForagingNav" }   -- ville, parc de mobil-homes, routes

function Forage.enabled()
    return DBL.Crafts.moltOn() and (tonumber(DBL.sandbox("WildDragons", 1)) or 1) > 0
end

-- 0.10.19 : les robes des sauvages, donc des écailles trouvées : la Rouille seule quand l'option des robes est décochée
-- (tous les dragons sont alors Rouille ; la cueillette donnait encore des écailles Noir de gouffre et Gris d'orage).
function Forage.robes()
    if DBL.Robes.on() then return Forage.ROBES end
    return { "R" }
end

-- Les définitions (une par robe), pour forageSystem.addForageDef.
function Forage.defs()
    local out = {}
    for _, r in ipairs(Forage.robes()) do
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

-- Après populateItemDefs (qui a ajouté les zones mélangées), avant generateLootTable : on retire les zones interdites.
function Forage.onAddForageDefs(fs)
    fs = fs or forageSystem
    if not fs or type(fs.itemDefs) ~= "table" then return 0 end
    local removed, names = 0, {}
    for _, r in ipairs(Forage.ROBES) do
        local def = fs.itemDefs[DBL.API.scaleType(r)]
        if def and type(def.zones) == "table" then
            for _, z in ipairs(Forage.NOT_IN) do
                if def.zones[z] ~= nil then
                    def.zones[z] = nil
                    removed = removed + 1
                    if not names[z] then names[z] = true; names[#names + 1] = z end
                end
            end
        end
    end
    if removed > 0 then
        DBL.log("forage: molt scales kept out of towns and roads (" .. removed .. " removed: " .. table.concat(names, ",") .. ")")
    end
    return removed
end

if Events and Events.preAddItemDefs then
    Events.preAddItemDefs.Add(Forage.onPreAddItemDefs)
end
if Events and Events.onAddForageDefs then
    Events.onAddForageDefs.Add(Forage.onAddForageDefs)
end
