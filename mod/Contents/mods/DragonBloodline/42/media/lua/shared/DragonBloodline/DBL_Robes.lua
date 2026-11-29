-- Dragon Bloodline : les robes des dragons (0.4.2) — couleurs, caractéristiques et formes (0.4.3) (fichier partagé).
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
-- Formes (0.4.3) : chaque robe pointe vers une forme (Robes.SHAPES) : son jeu d'images 3D (une table au contrat
-- de DBL_ModelData.lua : animations, points de selle, de gueule et du passager de chaque image, suffixes des
-- modèles par robe), ses images 2D, son échelle, la hauteur du cavalier et le recul du passager. Rouille : la forme
-- actuelle (« base ») ; Noir : « massif » (Massif des gouffres, 12 % plus grand, déjà dans ses fichiers) ; Gris :
-- « elance » (Élancé) ; Pie : « belier » (Vieux bélier). Données des formes : DBL_ModelData_<forme>.lua,
-- DBL_SpriteData_<forme>.lua, DBL_Models3D_<forme>.txt, models_X/DragonBloodline/<forme>/, générés par
-- docs/outils/formes_dragon.py. Le dessin (3D et 2D), les sièges du cavalier et du passager, la gueule et la
-- portée du souffle et la hauteur de selle (aussi sur le serveur : posé, plafond, descente, toits) passent tous par
-- ces fonctions. Option décochée : tous Rouille, forme actuelle.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_ModelData"
require "DragonBloodline/DBL_SpriteData"
require "DragonBloodline/DBL_ModelData_massif"
require "DragonBloodline/DBL_ModelData_elance"
require "DragonBloodline/DBL_ModelData_belier"
require "DragonBloodline/DBL_SpriteData_massif"
require "DragonBloodline/DBL_SpriteData_elance"
require "DragonBloodline/DBL_SpriteData_belier"

local DBL = DragonBloodline
DBL.Robes = DBL.Robes or {}
local Robes = DBL.Robes

Robes.ORDER = { "R", "N", "G", "P" }

-- weight : chance au tirage (sur 100) ; stamina : multiplie la consommation d'endurance en vol ; speed : la
-- vitesse de vol ; reach : la portée du souffle ; zombies : zombies en plus par souffle ; charges : charges de
-- souffle en plus ; shape : forme (Robes.SHAPES).
-- Caractère (0.5, DBL_Needs.lua) : temper (clé du mot affiché), stressMult (hausses du stress), stressNight (la
-- nuit, à la place de stressMult), bondMult (lien gagné), healMult (santé regagnée).
Robes.LIST = {
    R = { id = "R", weight = 40, stamina = 0.8, speed = 1.0, reach = 1.0, zombies = 0, charges = 0, shape = "base",
          temper = "calm", stressMult = 0.7, bondMult = 1.0, healMult = 1.0 },
    N = { id = "N", weight = 30, stamina = 1 / 0.9, speed = 1.0, reach = 1.15, zombies = 1, charges = 0, shape = "massif",
          temper = "moody", stressMult = 1.5, stressNight = 0.8, bondMult = 1.0, healMult = 1.0 },
    G = { id = "G", weight = 25, stamina = 1 / 0.9, speed = 1.15, reach = 1.0, zombies = 0, charges = 0, shape = "elance",
          temper = "docile", stressMult = 1.0, bondMult = 1.5, healMult = 1.0 },
    P = { id = "P", weight = 5, stamina = 1.0, speed = 1.0, reach = 1.0, zombies = 0, charges = 1, shape = "belier",
          temper = "hardy", stressMult = 1.0, bondMult = 1.0, healMult = 2.0 },
}

-- Option décochée : aucune caractéristique ni aucun caractère de robe (comme en 0.4.1).
Robes.NEUTRAL = { id = "R", weight = 0, stamina = 1.0, speed = 1.0, reach = 1.0, zombies = 0, charges = 0, shape = "base",
                  temper = nil, stressMult = 1.0, bondMult = 1.0, healMult = 1.0 }

-- Formes : model() = la table des images 3D (comme DragonBloodline.MODEL), sprites() = les images 2D de secours
-- (folder : sous-dossier de media/textures/DragonBloodline/), scale = échelle du dessin (item:setWorldScale ;
-- points × scale ; 1 pour les trois formes : leur taille est déjà dans leurs fichiers), riderLift = étages ajoutés
-- au siège du cavalier, passengerBack = recul du siège du passager (cases ; nil : celui du modèle, sinon 0,6 ;
-- une forme qui a un point « passenger » par image s'en sert, Render.passengerWorld).
local function shapeData(name)
    return function() return DragonBloodline.SHAPES_DATA and DragonBloodline.SHAPES_DATA[name] end
end
local function shapeSprites(name)
    return function() return DragonBloodline.SHAPES_SPRITES and DragonBloodline.SHAPES_SPRITES[name] end
end
Robes.SHAPES = {
    base = {
        model = function() return DragonBloodline.MODEL end,
        sprites = function() return DragonBloodline.SPRITES end,
        scale = 1.0, riderLift = 0.0, passengerBack = nil,
    },
    massif = { model = shapeData("massif"), sprites = shapeSprites("massif"), scale = 1.0, riderLift = 0.0, passengerBack = nil },
    elance = { model = shapeData("elance"), sprites = shapeSprites("elance"), scale = 1.0, riderLift = 0.0, passengerBack = nil },
    belier = { model = shapeData("belier"), sprites = shapeSprites("belier"), scale = 1.0, riderLift = 0.0, passengerBack = nil },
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
-- La forme d'une robe (« R », « N »…) ; la forme actuelle si celle de la robe n'a pas de données (fichier absent).
function Robes.shapeOfRobe(id)
    local r = Robes.LIST[id] or Robes.LIST.R
    local s = Robes.SHAPES[r.shape]
    if s and s ~= Robes.SHAPES.base and not s.model() then s = nil end
    return s or Robes.SHAPES.base
end

-- La forme de ce dragon (celle de sa robe ; option décochée : la forme actuelle).
function Robes.shapeOf(d)
    return Robes.shapeOfRobe(Robes.of(d))
end

-- Nom de la forme de ce dragon (« base », « massif »…).
function Robes.shapeName(d)
    local sh = Robes.shapeOf(d)
    for name, s in pairs(Robes.SHAPES) do
        if s == sh then return name end
    end
    return "base"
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

-- Gueule moyenne d'une animation (cases devant l'origine du modèle), mise en cache par table.
local mouthCache = {}
local function meanMouth(M, anim)
    if not (M and M.anims and M.points) then return nil end
    local c = mouthCache[M]
    if not c then c = {}; mouthCache[M] = c end
    if c[anim] == nil then
        local a = M.anims[anim]
        local sum, n = 0, 0
        for _, key in ipairs((a and a.frames) or {}) do
            local p = M.points[key]
            if p and p.mouth then sum = sum + p.mouth.x; n = n + 1 end
        end
        c[anim] = (n > 0) and (sum / n) or false
    end
    return c[anim] or nil
end

-- Avance de la gueule de la forme de ce dragon sur celle de la forme actuelle (cases ; posé : image de repos,
-- sinon de vol) : le souffle part d'autant plus loin devant (origine du cône des zombies, chez le joueur et sur
-- le serveur), sa portée se compte depuis là. 0 pour la forme actuelle (Élancé, au long cou : + 0,64 en vol).
function Robes.mouthShift(d)
    local sh = Robes.shapeOf(d)
    if sh == Robes.SHAPES.base or type(d) ~= "table" then return 0 end
    local grounded = (d.z or 0) <= (d.ground or 0) + Robes.saddleLevels(d) + 0.1
    local anim = grounded and "idle" or "fly"
    local m = meanMouth(sh.model(), anim)
    local m0 = meanMouth(Robes.SHAPES.base.model(), anim)
    if not (m and m0) then return 0 end
    return m * (sh.scale or 1.0) - m0
end
