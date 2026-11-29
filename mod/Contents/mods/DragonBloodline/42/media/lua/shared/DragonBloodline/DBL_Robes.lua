-- Dragon Bloodline : les robes des dragons (0.4.2) — couleurs et caractéristiques (fichier partagé).
--
-- Quatre robes de l'histoire (docs/recherche/11_univers_histoire.md § 4 B ; peintures : docs/recherche/13_robes.md),
-- tirées au hasard par le serveur à la création de chaque dragon (le sien comme les sauvages) et gardées dans le
-- dragon (d.robe = "R", "N", "G" ou "P"). Le serveur envoie la robe à tous avec l'état des dragons (champ ro) ; chaque
-- jeu dessine le dragon avec le modèle de sa robe (même maillage, autre texture : DBL_Models3D.txt, généré par
-- make_dragon3d.py). Option de partie « Robes des dragons » décochée : tous les dragons sont dessinés en Rouille et
-- n'ont aucune caractéristique de robe (Robes.NEUTRAL : exactement la 0.4.1). Dragon d'une partie d'avant la 0.4.2
-- (sans robe) : Rouille.
--
--   R  Rouille des collines  40 %  endurance qui baisse 20 % moins vite
--   N  Noir de gouffre       30 %  souffle : portée + 15 %, 1 zombie de plus ; endurance 10 % plus courte
--   G  Gris de rivière       25 %  vitesse + 15 % ; endurance 10 % plus courte
--   P  Pie calcaire           5 %  4 charges de souffle au lieu de 3 (une de plus que l'option)
--
-- Formes (à venir) : chaque robe pointe vers une forme (Robes.SHAPES) : son jeu d'images 3D (la table de
-- DBL_ModelData.lua : animations, points de selle et de gueule de chaque image, suffixes des modèles par robe), ses
-- images 2D, son échelle, la hauteur du cavalier et le recul du passager. Aujourd'hui une seule forme (« base » :
-- le modèle actuel) ; le dessin, les sièges du cavalier et du passager, la gueule du souffle et la hauteur de selle
-- (aussi sur le serveur : posé, plafond, descente) passent tous par ces fonctions.

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Robes = DBL.Robes or {}
local Robes = DBL.Robes

Robes.ORDER = { "R", "N", "G", "P" }

-- weight : chance au tirage (sur 100) ; stamina : multiplie la consommation d'endurance en vol ; speed : la
-- vitesse de vol ; reach : la portée du souffle ; zombies : zombies en plus par souffle ; charges : charges de
-- souffle en plus ; shape : forme (Robes.SHAPES).
Robes.LIST = {
    R = { id = "R", weight = 40, stamina = 0.8, speed = 1.0, reach = 1.0, zombies = 0, charges = 0, shape = "base" },
    N = { id = "N", weight = 30, stamina = 1 / 0.9, speed = 1.0, reach = 1.15, zombies = 1, charges = 0, shape = "base" },
    G = { id = "G", weight = 25, stamina = 1 / 0.9, speed = 1.15, reach = 1.0, zombies = 0, charges = 0, shape = "base" },
    P = { id = "P", weight = 5, stamina = 1.0, speed = 1.0, reach = 1.0, zombies = 0, charges = 1, shape = "base" },
}

-- Option décochée : aucune caractéristique de robe (comme en 0.4.1).
Robes.NEUTRAL = { id = "R", weight = 0, stamina = 1.0, speed = 1.0, reach = 1.0, zombies = 0, charges = 0, shape = "base" }

-- Formes : model() = la table des images 3D (comme DragonBloodline.MODEL), sprites() = les images 2D de secours,
-- scale = échelle du dessin (item:setWorldScale ; points × scale), riderLift = étages ajoutés au siège du
-- cavalier, passengerBack = recul du siège du passager (cases ; nil : celui du modèle, sinon 0,6).
Robes.SHAPES = {
    base = {
        model = function() return DragonBloodline.MODEL end,
        sprites = function() return DragonBloodline.SPRITES end,
        scale = 1.0, riderLift = 0.0, passengerBack = nil,
    },
}

-- La robe est-elle prise en compte ? (option de partie, cochée par défaut)
function Robes.on()
    return DBL.sandbox("Robes", true) == true
end

-- La robe qui s'applique à ce dragon (ou à sa description) : la sienne, ou « R » (option décochée, dragon
-- d'avant la 0.4.2, valeur inconnue).
function Robes.of(d)
    if not Robes.on() or type(d) ~= "table" then return "R" end
    local r = d.robe
    if type(r) == "string" and Robes.LIST[r] then return r end
    return "R"
end

-- Caractéristiques de la robe de ce dragon (option décochée : aucune).
function Robes.stats(d)
    if not Robes.on() then return Robes.NEUTRAL end
    return Robes.LIST[Robes.of(d)]
end

-- Tirage d'une robe (serveur, ou solo) : Rouille 40 %, Noir 30 %, Gris 25 %, Pie 5 %.
function Robes.roll()
    local x = ZombRand(100)
    local acc = 0
    for _, id in ipairs(Robes.ORDER) do
        acc = acc + Robes.LIST[id].weight
        if x < acc then return id end
    end
    return "R"
end

-- Dragon sans robe (partie d'avant la 0.4.2) : Rouille (le joueur garde le dragon qu'il connaît).
function Robes.ensure(d)
    if type(d) == "table" and not (type(d.robe) == "string" and Robes.LIST[d.robe]) then d.robe = "R" end
end

-- Nom de la robe dans la langue de ce jeu.
function Robes.displayName(d)
    return getText("IGUI_DBL_Robe_" .. Robes.of(d))
end

-- ---------------------------------------------------------------- forme
function Robes.shapeOf(d)
    local s = Robes.LIST[Robes.of(d)].shape
    return Robes.SHAPES[s] or Robes.SHAPES.base
end

-- La table des images 3D (animations et points) de la forme de ce dragon, ou nil sans données.
function Robes.model(d)
    return Robes.shapeOf(d).model()
end

function Robes.sprites(d)
    return Robes.shapeOf(d).sprites()
end

function Robes.scale(d)
    return Robes.shapeOf(d).scale or 1.0
end

-- Nom du modèle à dessiner pour une image (nom d'objet caché « DragonBloodline.DBLF_fly_00 ») et une robe :
-- l'image elle-même pour la Rouille, « <image>_<lettre> » sinon (suffixes de MODEL.robeModels ; une robe que les
-- données ne connaissent pas est dessinée en Rouille plutôt qu'avec un nom faux, qui dessinerait l'icône).
function Robes.modelName(key, robe, M)
    local suffix
    if M and M.robeModels then
        suffix = M.robeModels[robe] or ""
    else
        suffix = (robe == "R") and "" or ("_" .. robe)
    end
    return key .. suffix
end

-- Hauteur de la selle posé (étages) : celle de la forme × son échelle.
function Robes.saddleLevels(d)
    local M = Robes.model(d)
    local k = Robes.scale(d)
    if M and M.saddleHeightIdle then return M.saddleHeightIdle * k end
    local S = Robes.sprites(d)
    if S and S.saddleHeight then return S.saddleHeight / DBL.metersPerLevel * k end   -- anciennes données (v0.1)
    return 0.75 * k
end

-- Recul du siège du passager derrière la selle (cases).
function Robes.passengerBack(d)
    local sh = Robes.shapeOf(d)
    if sh.passengerBack then return sh.passengerBack * (sh.scale or 1.0) end
    local M = sh.model()
    return ((M and M.passengerBack) or 0.6) * (sh.scale or 1.0)
end

function Robes.riderLift(d)
    return Robes.shapeOf(d).riderLift or 0.0
end
