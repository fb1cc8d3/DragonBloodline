-- Dragon Bloodline : le cœur du mod (fichier partagé, chargé avant les fichiers client et serveur).
--
-- Les dragons ne sont pas des objets du jeu : ce sont des tables Lua gardées dans les données de la
-- partie (ModData « DragonBloodline », sauvegardées avec le monde). DBL_Sim.lua les fait voler (en solo
-- sur la machine du joueur, en multijoueur sur le serveur), DBL_Ride.lua gère le dragon monté,
-- DBL_Render.lua les dessine. En multijoueur, chaque joueur dessine des COPIES des dragons du serveur
-- (DBL.view, remplies par DBL_NetClient.lua) : seul le serveur garde les vrais (docs/multijoueur.md).
--
-- Positions : x, y en cases (1 case = 1 m environ), z en étages du jeu (nombre à virgule).
-- Pour un dragon, (x, y, z) est la position de la SELLE (le creux du dos où s'assoit le cavalier),
-- en moyenne sur l'animation en cours : la selle de chaque image de l'animation bouge un peu autour
-- (DBL_Render.lua, Render.saddleWorld), et le cavalier suit ce mouvement.
--
-- Données générées (make_dragon3d.py) : DBL_ModelData.lua (DragonBloodline.MODEL : images 3D, points
-- selle / gueule de chaque image) et DBL_SpriteData.lua (DragonBloodline.SPRITES : images 2D de secours).
-- Si un fichier manque, le require du jeu écrit un avertissement et continue ; le mod s'en passe.

require "DragonBloodline/DBL_ModelData"
require "DragonBloodline/DBL_SpriteData"

DragonBloodline = DragonBloodline or {}
local DBL = DragonBloodline

DBL.VERSION = "0.10.31"          -- version du mod, envoyée au serveur dans « hello »
DBL.TRAIT_ID = "dragonbloodline:dragonrider"

-- 0.10.27 : l'heure du mod, en millisecondes ; elle ne recule jamais. L'horloge de l'ordinateur peut reculer (heure remise à
-- la main, ou par le système après un autre système d'exploitation) : tout ce qui attendait « dans 10 s » attendait alors
-- le temps du recul. En vol sur un serveur, plus rien n'était envoyé : posé au sol 9 s plus tard, dragon parti ; à terre,
-- l'appel et le souffle restaient muets. Une avance ne gêne pas. À prendre partout à la place de getTimestampMs, sauf pour un
-- nombre qui doit différer d'un lancement à l'autre (Ride.flagsS).
local lastMs, shift = nil, 0
function DBL.ms()
    local t = getTimestampMs()
    if lastMs ~= nil and t < lastMs then shift = shift + lastMs - t end
    lastMs = t
    return t + shift
end

DBL.MODDATA = "DragonBloodline"
DBL.NET = "DragonBloodline"     -- nom de « module » de nos messages réseau (le jeu les mélange avec ceux des autres mods)
DBL.MAX_ALT = 7                 -- étage le plus haut où DBL.floorZ cherche un sol (le plafond de vol est le palier : DBL_Skill.lua)
DBL.FLIGHT_SPEED = 7.0          -- vitesse du dragon monté, en cases par seconde (× option « Vitesse de vol », × palier)
DBL.RUN_BOOST = 1.8             -- avec la touche de course (palier 3 de la compétence)
DBL.MP_SPEED_MAX = 15.0         -- en multijoueur : plafond, sous l'anti-triche « Speed » du jeu (20 cases/s)
DBL.metersPerLevel = 2.46       -- hauteur d'un étage du jeu en mètres (mesurée à l'écran par DBL_Render)

-- Où tourne ce code ?
--   "sp"     : solo, tout se passe sur la machine du joueur (comme en 0.2) ;
--   "client" : le jeu d'un joueur en multijoueur (y compris celui qui « héberge » : son serveur est un
--              autre programme, sans rien de commun avec son jeu, recherche 05 § 1.2) ;
--   "server" : le serveur (dédié, ou lancé par « Héberger »).
function DBL.mode()
    if isServer() then return "server" end
    if isClient() then return "client" end
    return "sp"
end

-- Lignes de test dans ~/Zomboid/console.txt : quand le jeu est lancé avec -debug, ou (0.6) quand le joueur a coché
-- l'option « Journal de test (console.txt) » (Options > Mods > Lignée du dragon, DBL_Client.lua : DBL.testLogOption).
-- Sur un serveur (dédié, ou lancé par « Héberger »), les options du joueur n'existent pas (fichiers client non
-- chargés) : seul -debug compte. En solo, le « serveur » est ce jeu : l'option vaut aussi pour lui.
function DBL.logOn()
    if getDebug() then return true end
    local o = DBL.testLogOption
    return o ~= nil and o.getValue ~= nil and o:getValue() == true
end

function DBL.log(msg)
    if DBL.logOn() then
        print("[DragonBloodline] " .. msg)
    end
end

-- Même chose, mais une ligne au plus toutes les `ms` millisecondes pour une même clé : pour les choses qui
-- arrivent 10 fois par seconde (messages de vol, joueurs épinglés), sans remplir le journal.
local logAt = {}
function DBL.logEvery(key, ms, msg)
    if not DBL.logOn() then return end
    local now = DBL.ms()
    if logAt[key] and now < logAt[key] then return end
    logAt[key] = now + ms
    DBL.log(msg)
end

-- Erreur rattrapée (pcall) : écrite dans console.txt même sans -debug ni l'option (0.6 : sans cela, une erreur
-- d'un joueur sans -debug ne laissait aucune trace), une fois au plus toutes les 10 s pour une même clé.
local errAt = {}
function DBL.logError(key, msg)
    local now = DBL.ms()
    if errAt[key] and now < errAt[key] then return end
    errAt[key] = now + 10000
    print("[DragonBloodline] ERROR " .. tostring(msg))
end

-- Reste de la division ramené dans [0, n) (0.6). Piège du Lua du jeu (Kahlua) : son « % » garde le signe du nombre
-- divisé (KahluaThread.primitiveMath : a - (int)(a / b) * b), -1 % 8 y vaut -1 et pas 7 comme en Lua 5. Pour un
-- nombre qui peut être négatif (cap, heure rattrapée), utiliser DBL.wrap, jamais « % ».
function DBL.wrap(v, n)
    return v - math.floor(v / n) * n
end

-- Lit une option de partie (page « Lignée du dragon »), avec une valeur par défaut.
function DBL.sandbox(name, default)
    local vars = SandboxVars and SandboxVars.DragonBloodline
    if vars and vars[name] ~= nil then return vars[name] end
    return default
end

-- ---------------------------------------------------------------- le trait « Lignée de dragonniers »
local traitCache = nil

function DBL.getTrait()
    if traitCache == nil then
        local ok, t = pcall(function() return CharacterTrait.get(ResourceLocation.of(DBL.TRAIT_ID)) end)
        traitCache = (ok and t) or false
        DBL.log("trait " .. DBL.TRAIT_ID .. " found: " .. tostring(traitCache ~= false))
    end
    return traitCache or nil
end

-- Le personnage est-il de la lignée des dragonniers ?
function DBL.isRider(player)
    local t = DBL.getTrait()
    return t ~= nil and player ~= nil and player:hasTrait(t)
end

-- ---------------------------------------------------------------- les dragons (données de la partie)
function DBL.store()
    local md = ModData.getOrCreate(DBL.MODDATA)
    if not md.dragons then md.dragons = {} end
    if not md.nextId then md.nextId = 1 end
    return md
end

function DBL.getDragon(id)
    if id == nil then return nil end
    return DBL.store().dragons["d" .. tostring(id)]
end

-- wild = true : dragon sauvage (compté dans l'option « nombre de dragons »).
-- wild = false : dragon de la famille, venu à l'appel d'un dragonnier.
function DBL.newDragon(wild)
    local md = DBL.store()
    local id = md.nextId
    md.nextId = id + 1
    local d = { id = id, wild = wild and true or false, state = "away", x = 0, y = 0, z = 0, ground = 0,
                hx = 1, hy = 0, t = 0, returnAt = 0 }
    -- robe (0.4.2) : tirée au hasard ici, là où vivent les vrais dragons (serveur, ou solo) ; DBL_Robes.lua
    d.robe = (DBL.Robes and DBL.Robes.roll) and DBL.Robes.roll() or "R"
    md.dragons["d" .. tostring(id)] = d
    DBL.log("new dragon #" .. id .. " wild=" .. tostring(d.wild) .. " robe=" .. tostring(d.robe))
    return d
end

function DBL.removeDragon(d)
    DBL.store().dragons["d" .. tostring(d.id)] = nil
    DBL.log("dragon #" .. d.id .. " removed")
end

-- Liste (copie) des dragons, pour pouvoir en retirer pendant le parcours.
function DBL.dragons()
    local out = {}
    for _, d in pairs(DBL.store().dragons) do
        table.insert(out, d)
    end
    return out
end

-- ---------------------------------------------------------------- outils
function DBL.hours()
    return getGameTime():getWorldAgeHours()
end

-- Hauteur de la selle, en étages, quand le dragon est posé (pieds au sol, animation « idle »). Avec un dragon :
-- celle de la forme de sa robe (DBL_Robes.lua) ; sans : celle du modèle actuel.
function DBL.saddleLevels(d)
    if d ~= nil and DBL.Robes and DBL.Robes.saddleLevels then return DBL.Robes.saddleLevels(d) end
    local M = DragonBloodline.MODEL
    if M and M.saddleHeightIdle then return M.saddleHeightIdle end
    local S = DragonBloodline.SPRITES
    if S and S.saddleHeight then return S.saddleHeight / DBL.metersPerLevel end   -- anciennes données (v0.1)
    return 0.75
end

function DBL.dist2(ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    return math.sqrt(dx * dx + dy * dy)
end

function DBL.approach(v, target, step)
    if v < target then return math.min(target, v + step) end
    return math.max(target, v - step)
end

-- Le plus haut étage, au plus maxZ, qui a un sol (ou un toit) sous (x, y). 0 par défaut.
-- high (0.10.17) : jusqu'à DBL.TOP_LEVEL, pas DBL.MAX_ALT (un personnage posé sur le toit d'une tour).
DBL.TOP_LEVEL = 31              -- étage le plus haut d'une carte du jeu 42
-- 0.10.21 : et la plus haute selle. Le jeu ne met jamais un personnage plus haut que l'étage 31 (z 31,00) : au-dessus
-- du toit de la tour de 29 étages de Louisville, le plafond (le sol, l'étage 28, + 7 + la selle) menait le dragon à
-- z 35,81 et laissait son dragonnier assis dans le vide à 31,00 (essai du 2026-12-22, 42.23.0, solo).
function DBL.skyCap(z) return math.min(z, DBL.TOP_LEVEL) end
function DBL.floorZ(x, y, maxZ, high)
    local cell = getCell()
    if not cell then return 0 end
    local fx, fy = math.floor(x), math.floor(y)
    for z = math.min(high and DBL.TOP_LEVEL or DBL.MAX_ALT, math.floor(maxZ)), 1, -1 do
        local sq = cell:getGridSquare(fx, fy, z)
        if sq and (sq:TreatAsSolidFloor() or sq:getFloor() ~= nil) then
            return z
        end
    end
    return 0
end

-- 0.10.18 : le vrai sol sous (x, y), au plus l'étage z, pour un saut en parachute : le toit d'une tour au-dessus de
-- l'étage 7 (floorZ high) ; sous un toit en pente (rien de plat où se poser), l'étage au-dessus de lui. Relecture du
-- 2026-12-22 : au-dessus d'un toit plat à l'étage 10, le saut était compté depuis l'étage 7 (4,75 étages de vide pour
-- 1,75 en vrai) ; Knox Parachute ne s'ouvre seul qu'à 2 étages de vide : le cavalier tombait sur le toit.
function DBL.jumpGround(x, y, z)
    local g = DBL.floorZ(x, y, z, true)
    local top = DBL.occupiedTop(x, y, g + 1, z)
    if top then return top + 1 end
    return g
end

-- Le plus haut étage occupé (toit, mur, étage d'un bâtiment) entre fromZ et toZ sous la case (x, y), ou nil.
-- Une case vide (l'air au-dessus d'une rue, ou la case créée par le jeu sous un cavalier) ne compte pas ;
-- les personnages ne sont pas dans getObjects(). Sert à faire passer le dragon au-dessus des toits : un
-- cavalier à hauteur d'un toit est vu par le jeu comme dans le bâtiment (toit retiré, cavalier caché).
-- 0.10.21 : jusqu'au plus haut étage d'une carte (DBL.TOP_LEVEL), plus seulement jusqu'à l'étage 15. Le centre de Louisville a cinq tours de
-- plus de 15 étages (18, 20, 24, 25 et 29, lues dans les fichiers de la carte du jeu 42.23.0) : un dragon y entrait
-- (essai du 2026-12-22 : dragonnier passé dans la tour de 29 étages, un bureau de l'étage 26 à l'écran, son « sol »
-- pris aux étages de la tour : 14, 21, 24, 26). Coût mesuré sur un serveur dédié : 0,07 ms par Sim.feetNeeded (5
-- colonnes) au lieu de 0,04.
DBL.SCAN_TOP = DBL.TOP_LEVEL    -- étage le plus haut examiné

-- 0.10.5 : les fils aériens, le haut des poteaux (tuiles appliances_com_01_*) et les têtes de lampadaires (propriété
-- streetlight) ne comptent pas. Vu en jeu (42.23.0, banc de pz-modkit, 18/12/2026) : un dragon posé sous une ligne
-- électrique (appliances_com_01_96 à 135, aux niveaux 2 et 3 au-dessus des rues) s'élevait tout seul dès qu'on montait
-- en selle, ne pouvait plus se poser là, et personne ne pouvait monter derrière ; un zombie dessous était « à l'abri »
-- du souffle. Les autres objets comptent : les « accents » des toits (roofs_accents_*) n'ont aucune propriété, on ne
-- peut pas reconnaître un toit aux siennes.
local WIRES = "appliances_com_01_"
local function thinOverhead(o)
    local sp = o:getSprite()
    if sp == nil then return false end
    local n = sp:getName()
    if n ~= nil and string.sub(n, 1, #WIRES) == WIRES then return true end
    local props = sp:getProperties()
    return props ~= nil and props:has("streetlight")
end

function DBL.occupiedTop(x, y, fromZ, toZ)
    local cell = getCell()
    if not cell then return nil end
    local fx, fy = math.floor(x), math.floor(y)
    for z = math.min(DBL.SCAN_TOP, math.floor(toZ)), math.max(0, fromZ), -1 do
        local sq = cell:getGridSquare(fx, fy, z)
        if sq then
            local objs = sq:getObjects()
            if objs then
                for i = 0, objs:size() - 1 do
                    if not thinOverhead(objs:get(i)) then return z end
                end
            end
        end
    end
    return nil
end

-- Le personnage est-il à découvert (dehors, à pied) ? Un dragon ne peut pas l'atteindre sinon.
function DBL.isExposed(player)
    if player == nil or player:isDead() or player:getVehicle() then return false end
    local sq = player:getCurrentSquare()
    return sq ~= nil and sq:isOutside() and sq:getBuilding() == nil
end

-- Joue un son du mod à une position (sons définis dans scripts/DragonBloodline/DBL_Sounds.txt).
-- En multijoueur, chaque joueur joue lui-même les sons des dragons qu'il voit (à partir de leur état et des
-- événements du serveur) : playSound serait en plus envoyé aux voisins par le jeu (FMODSoundEmitter.playSound
-- → PlayWorldSound, recherche 07 § 4.1), qui l'entendraient deux fois. playSoundImpl(nom, false, nil) le
-- joue seulement ici. Le serveur, lui, ne joue aucun son.
function DBL.playAt(name, x, y, z)
    local mode = DBL.mode()
    if mode == "server" then return 0 end
    local world = getWorld()
    local emitter = world and world:getFreeEmitter(x, y, z)
    if not emitter then return 0 end
    if mode == "client" then
        return emitter:playSoundImpl(name, false, nil)
    end
    return emitter:playSound(name)
end

-- Direction (0 = est, 1 = sud-est, 2 = sud, ... 7 = nord-est) la plus proche d'un cap (hx, hy).
-- (0.6 : « i % 8 » donnait -1 à -4 dans le jeu pour un cap vers le nord (i négatif, voir DBL.wrap) : en images 2D,
-- le dragon n'était pas dessiné dans la moitié des directions.)
function DBL.dirIndex(hx, hy)
    local a = math.atan2(hy, hx)
    local i = math.floor(a / (math.pi / 4) + 0.5)
    return DBL.wrap(i, 8)
end
