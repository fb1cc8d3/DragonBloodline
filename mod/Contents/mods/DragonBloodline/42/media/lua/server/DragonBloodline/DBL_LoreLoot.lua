-- Dragon Bloodline : où trouver les objets de l'histoire, et les livres de la compétence « Dressage de dragon ».
--
-- Ce fichier tourne PARTOUT (serveur, solo, et chez chaque joueur en multijoueur, comme tout fichier de
-- media/lua/server, recherche 05 § 1.1) : il n'a pas la ligne « if isClient() then return end », parce que le
-- jeu du joueur a besoin de la table SkillBook pour lire les livres (shared/TimedActions/ISReadABook.lua) et pour
-- son menu clic droit (client/ISUI/ISInventoryPaneContextMenu.lua). Le butin, lui, n'est tiré que par le serveur
-- (ou en solo) : chez un joueur, les listes modifiées ne servent à rien et ne gênent pas.

require "Items/ProceduralDistributions"
require "XpSystem/XPSystem_SkillBook"
require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Lore"

local DBL = DragonBloodline
local Lore = DBL.Lore

-- ---------------------------------------------------------------- butin
-- Chaque ligne : { poids, "NomDeLaListe" } (media/lua/server/Items/ProceduralDistributions.lua du jeu). Le jeu
-- tire chaque objet d'une liste à part : chance ≈ poids % par tirage × réglage de rareté de la catégorie de
-- l'objet (options de partie), et un meuble fait « rolls » tirages (4 pour toutes ces listes). Pour comparer :
-- les livres d'élevage du jeu ont un poids de 10 (vol. 1), 8 et 6 dans les librairies ; une Bible a un poids de 1
-- sur les étagères des salons des parcs de mobile homes. Ces objets sont rares : poids de 0,05 à 2.
-- Chaque liste ci-dessous est vraiment tirée par des pièces de la carte du jeu 42.22.2 (vérifié avec l'outil
-- pz_where.py de l'auteur ; pièces, villes et adresses dans docs/ou-trouver.md du dépôt).
--
-- L'option de partie « Objets de l'histoire dans le butin » (DragonBloodline.LoreLoot) multiplie tous ces poids
-- (0 = jamais, 1 = normal). La Lettre de Mémé n'est pas du butin : elle est donnée au Dragonnier.
Lore.LOOT = {
    -- Feuillet du Registre du Creux (Page de Bible de famille avant la 0.8 ; quatre familles, Lore.VARIANTS) :
    -- souvenirs de famille des vieilles maisons de campagne.
    ["DragonBloodline.DBL_BiblePage"] = {
        { 1,   "Antiques" },               -- souvenirs de famille : cartons des greniers, placards, couloirs, salons
        { 2,   "WildWestLivingRoom" },     -- salons des vieilles maisons de bois près de Coalfield (la distillerie de 1882)
        { 0.5, "LivingRoomShelfRedneck" }, -- étagères des salons des parcs de mobile homes (avec les Bibles du jeu)
        { 0.5, "ChurchStorageMisc" },      -- réserves des églises, pleines de Bibles
    },
    -- Carnet du nid : granges, remises de ferme, affaires des chasseurs et cabanes.
    ["DragonBloodline.DBL_NestNotebook"] = {
        { 1,   "BarnTools" },              -- granges
        { 1,   "ToolCabinetFarming" },     -- armoires à outils des remises de ferme
        { 0.5, "Hunter" },                 -- affaires de chasse rangées dans les placards, greniers et garages
        { 0.5, "CrateCamping" },           -- caisses de camping des cabanes de jardin
    },
    -- Note du dossier BRAISE : l'original, « copie unique, à ne pas archiver à Fort Knox » (0.8 : seulement au
    -- bunker ; avant, aussi dans les bureaux de l'armée, où se trouve maintenant la fiche de renvoi).
    ["DragonBloodline.DBL_EmberNote"] = {
        { 2,   "ArmyBunkerStorage" },      -- le bunker de la guerre froide de March Ridge (fermé en 1991)
        { 1,   "ArmyBunkerLockers" },      -- ... et ses casiers
    },
    -- 0.8 : fiche de renvoi du dossier BRAISE (« dossier retiré »), là où la note était avant la 0.8.
    ["DragonBloodline.DBL_EmberCopy"] = {
        { 1,   "ControlRoomCounter" },     -- comptoirs des réserves de l'armée et des salles de contrôle
        { 0.5, "ArmySurplusLiterature" },  -- étagères de lecture des surplus de l'armée (vieux papiers déclassés)
    },
    -- 0.8 : copie d'un acte de 1789 (les papiers de terres se gardent chez soi, chez le maire ou chez le shérif).
    ["DragonBloodline.DBL_LandDeed"] = {
        { 2,   "MayorWestPointDesk" },     -- bureau du maire de West Point (une seule pièce)
        { 1,   "WildWestSheriffDesk" },    -- bureau du shérif, dans le vieux Coalfield
        { 0.5, "WildWestLivingRoom" },     -- salons des vieilles maisons de bois près de Coalfield
        { 0.3, "Antiques" },               -- souvenirs de famille : greniers, placards, couloirs, salons
    },
    -- 0.8 : lettre de refus de l'éditeur (les papiers d'Ada Pruitt, rangés avec ses livres).
    ["DragonBloodline.DBL_PublisherLetter"] = {
        { 0.3,  "CrateBooks" },            -- cartons de livres (greniers, réserves)
        { 0.2,  "Antiques" },
        { 0.05, "OfficeDeskHome" },        -- bureaux des chambres (très nombreux : poids très bas)
    },
    -- 0.8 : page du livre de comptes du maréchal-ferrant de Coalfield (1882).
    ["DragonBloodline.DBL_FarrierLedger"] = {
        { 3,   "WildWestBlacksmith" },     -- la forge du vieux Coalfield (comptoirs)
        { 1,   "BlacksmithLiterature" },   -- étagères de la forge d'aujourd'hui (une seule sur la carte)
        { 0.1, "Antiques" },
    },
    -- 0.8 : étiquette de sac de « Chaux du Creux ».
    ["DragonBloodline.DBL_LimeLabel"] = {
        { 1,   "BarnTools" },              -- granges
        { 0.5, "ToolCabinetFarming" },     -- armoires à outils des remises de ferme
        { 0.2, "CrateFarming" },           -- caisses de ferme (granges, remises, garages, placards)
    },
    -- 0.8 : courtepointe de Présentation (souvenir, sans texte à lire).
    ["DragonBloodline.DBL_ShowingQuilt"] = {
        { 1,   "WildWestBedroom" },        -- chambres des vieilles maisons de bois près de Coalfield
        { 0.2, "Antiques" },
        { 0.1, "CrateLinens" },            -- cartons de linge (chambres, placards, salles de bains, greniers)
    },
    -- 0.9.0 : sifflet du Creux (le Dragonnier a déjà celui de sa famille ; les autres sont restés dans les maisons des
    -- familles mortes ou tournées). Listes déjà vérifiées plus haut.
    ["DragonBloodline.DBL_HollowWhistle"] = {
        { 0.5, "WildWestLivingRoom" },     -- salons des vieilles maisons de bois près de Coalfield
        { 0.3, "Antiques" },               -- souvenirs de famille
        { 0.2, "BarnTools" },              -- granges (« le sifflet sur le clou »)
        { 0.2, "Hunter" },                 -- affaires de chasse
    },
    -- 0.10.0 : la cassette « Films de famille 1958-1966 » (DBL_Films.lua), dans les salons des familles, près des
    -- magnétoscopes. Listes déjà vérifiées plus haut.
    ["DragonBloodline.DBL_FamilyFilms"] = {
        { 0.3, "WildWestLivingRoom" },     -- salons des vieilles maisons de bois près de Coalfield
        { 0.1, "Antiques" },               -- souvenirs de famille
        { 0.1, "LivingRoomShelfRedneck" }, -- étagères des salons des parcs de mobile homes
    },
    -- Manuel du dragonnier : librairies, bibliothèques et vieilles maisons. Mêmes proportions entre les volumes que
    -- les livres du jeu (10 / 8 / 6), divisées par 10.
    ["DragonBloodline.DBL_RiderManual1"] = {
        { 1,   "BookstoreFarming" },       -- rayon « agriculture » des librairies (un par librairie)
        { 1,   "LibraryOutdoors" },        -- rayon « nature » des bibliothèques
        { 0.5, "WildWestShelves" },        -- étagères des chambres des vieilles maisons près de Coalfield
        { 0.2, "LivingRoomShelfRedneck" }, -- étagères des salons des parcs de mobile homes
        { 0.2, "CrateBooks" },             -- cartons de livres (greniers, réserves)
    },
    ["DragonBloodline.DBL_RiderManual2"] = {
        { 0.8, "BookstoreFarming" },
        { 0.8, "LibraryOutdoors" },
        { 0.3, "WildWestShelves" },
        { 0.1, "LivingRoomShelfRedneck" },
        { 0.1, "CrateBooks" },
    },
    ["DragonBloodline.DBL_RiderManual3"] = {
        { 0.6,  "BookstoreFarming" },
        { 0.6,  "LibraryOutdoors" },
        { 0.2,  "WildWestShelves" },
        { 0.05, "LivingRoomShelfRedneck" },
        { 0.05, "CrateBooks" },
    },
}

local PREFIX = "DragonBloodline."
local touched = {}
local appliedMultiplier = nil

function Lore.lootMultiplier()
    local m = tonumber(DBL.sandbox("LoreLoot", 1.0)) or 1.0
    if m < 0 then m = 0 end
    return m
end

local function insertLoot(multiplier)
    if multiplier <= 0 then return 0 end
    if not ProceduralDistributions or not ProceduralDistributions.list then return 0 end
    local n = 0
    for fullType, entries in pairs(Lore.LOOT) do
        for _, e in ipairs(entries) do
            local list = ProceduralDistributions.list[e[2]]
            if list and list.items then
                table.insert(list.items, fullType)
                table.insert(list.items, e[1] * multiplier)
                touched[list] = true
                n = n + 1
            else
                print("[DragonBloodline] loot list not found: " .. tostring(e[2]))
            end
        end
    end
    return n
end

-- Retire nos objets des listes (nom de l'objet suivi de son poids : on retire les deux).
local function removeLoot()
    for list in pairs(touched) do
        local items = list.items
        for i = #items - 1, 1, -1 do
            if type(items[i]) == "string" and string.sub(items[i], 1, #PREFIX) == PREFIX then
                table.remove(items, i + 1)
                table.remove(items, i)
            end
        end
    end
    touched = {}
end

-- Les listes sont remplies au chargement du jeu, avant que les options de la sauvegarde soient connues ; on les
-- remplit à nouveau quand elles le sont, si l'option a changé (même méthode que le Retro Ray Gun du même auteur,
-- RRG_Loot.lua, et le mod Legendary Tactical Weapons), puis le serveur relit les listes (ItemPickerJava.Parse).
function Lore.onPreDistributionMerge()
    appliedMultiplier = Lore.lootMultiplier()
    local n = insertLoot(appliedMultiplier)
    DBL.log("lore loot: " .. n .. " entries, multiplier " .. tostring(appliedMultiplier))
end

function Lore.onInitGlobalModData()
    Lore.registerSkillBook()
    if not ProceduralDistributions or not ProceduralDistributions.list then return end
    local m = Lore.lootMultiplier()
    if m == appliedMultiplier then return end
    removeLoot()
    appliedMultiplier = m
    insertLoot(m)
    if not isClient() and ItemPickerJava and ItemPickerJava.Parse then
        ItemPickerJava.Parse()
    end
    print("[DragonBloodline] lore loot multiplier from the save options: " .. tostring(m))
end

-- ---------------------------------------------------------------- livres de compétence
-- La lecture d'un livre cherche SkillBook[nom de la compétence du livre] (ISReadABook.lua, l. 38, 105, 337) ;
-- maxMultiplier1 sert au livre qui commence au niveau 1, maxMultiplier2 au niveau 3, maxMultiplier3 au niveau 5,
-- maxMultiplier4 au niveau 7 (ISReadABook:new, l. 491-503). Multiplicateurs de l'Élevage du jeu
-- (XPSystem_SkillBook.lua : 3, 5, 8, 12, 16) ; les Manuels commencent aux niveaux 3, 5 et 7 (un Dragonnier
-- commence au niveau 2) : × 5, × 8 et × 12, comme les volumes 2 à 4 du jeu.
-- Le multiplicateur s'applique à l'XP donnée avec addXp (par le serveur, partie « compétence » de la 0.4).
--
-- Si la compétence DBL_DragonHandling n'existe pas (media/perks.txt absent ou pas encore fusionné), les livres
-- prennent la compétence Élevage : le menu clic droit du jeu lit SkillBook[...].perk sans vérifier que l'entrée
-- existe (ISInventoryPaneContextMenu.lua, l. 1061, 1068, 2784) et la lecture appelle getPerkLevel(perk) : sans
-- entrée, ou avec une compétence nil, le jeu planterait sur nos livres. (Même parade que le mod Fletcher.)
Lore.SKILLBOOK = { maxMultiplier1 = 3, maxMultiplier2 = 5, maxMultiplier3 = 8, maxMultiplier4 = 12, maxMultiplier5 = 16 }

function Lore.registerSkillBook()
    if type(SkillBook) ~= "table" then return false end
    local perk = Lore.handlingPerk()
    local fallback = false
    if perk == nil and Perks ~= nil then
        perk = Perks[Lore.FALLBACK_PERK]
        fallback = true
    end
    if perk == nil then
        DBL.log("lore: no perk for the Dragon Rider's Manual (SkillBook entry not made)")
        return false
    end
    local entry = { perk = perk }
    for k, v in pairs(Lore.SKILLBOOK) do entry[k] = v end
    SkillBook[Lore.PERK_ID] = entry
    Lore.skillBookFallback = fallback
    if fallback then
        DBL.log("lore: perk " .. Lore.PERK_ID .. " not found (media/perks.txt): the manuals train " .. Lore.FALLBACK_PERK)
    end
    return true
end

Lore.registerSkillBook()
Events.OnPreDistributionMerge.Add(Lore.onPreDistributionMerge)
Events.OnInitGlobalModData.Add(Lore.onInitGlobalModData)
-- 0.10.26 : l'option changée sur un serveur en marche ne comptait qu'au redémarrage suivant : relue toutes les 10 minutes de jeu
if not isClient() then Events.EveryTenMinutes.Add(Lore.onInitGlobalModData) end
