-- Dragon Bloodline : l'animation des dragons affichés (et le son de leurs ailes).
--
-- La vie des dragons (voler, repérer, attaquer, se poser) est dans shared/DragonBloodline/DBL_Sim.lua : en
-- solo elle tourne ici même, au début de chaque image (World.onTick appelle DBL.Server.onTick) ; en
-- multijoueur, sur le serveur, et ce jeu-ci n'affiche que des copies (DBL.view, DBL_NetClient.lua).
-- Ce fichier choisit à chaque image l'animation et l'image du modèle 3D à afficher pour chaque dragon
-- (World.pose), d'après son état ; DBL_Render.lua la dessine, DBL_Ride.lua y pose le cavalier.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Sim"
require "DragonBloodline/DBL_NetClient"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.World = DBL.World or {}
local World = DBL.World

World.anim = {}             -- horloge d'animation de chaque dragon (pas sauvegardée)
World.LIFT = 1.0            -- hauteur (étages) sur laquelle se joue l'animation de décollage / d'atterrissage

-- Choix d'un endroit où se poser (utilisé aussi pour descendre du dragon) : dans DBL_Sim.lua.
World.findLandingSpot = DBL.Sim.findLandingSpot

-- ---------------------------------------------------------------- animation et sons d'ailes
-- Animations du modèle 3D (DBL_ModelData.lua, DragonBloodline.MODEL.anims) : fly, glide, takeoff, idle,
-- walk, attack. Choix d'après l'état :
--   pass, called, climb, takeoff en l'air  -> fly (battements plus rapides en montée)
--   dive, landing encore haut              -> glide (plane)
--   takeoff / landing près du sol          -> takeoff, image choisie d'après la hauteur au-dessus du sol :
--                                             jouée à l'endroit au décollage, à l'envers à l'atterrissage
--   landed                                 -> idle
--   coup de griffes ou de feu              -> attack, une fois, par-dessus le reste
--   monté                                  -> d'après Ride.motion (ground, takeoff, land, glide, fly) ;
--                                             vitesse des battements = Ride.flapRate
-- Sans modèle 3D, le nombre d'images vient des images 2D (DBL_SpriteData.lua, SPRITES.anims).
local LOOPED = { fly = true, glide = true, idle = true, walk = true }
local FALLBACK = { takeoff = "fly", glide = "fly", attack = "fly", walk = "idle", idle = "fly" }
local infoCaches = {}       -- une liste par forme (table des images 3D), refaite si ses données changent

-- { n = nombre d'images, fps, loop, frames = noms des objets 3D (ou nil), beat = image du coup d'aile }
-- d : le dragon (sa robe donne sa forme, DBL_Robes.lua) ; sans : la forme actuelle.
function World.animInfo(name, d)
    local M, S
    if d ~= nil and DBL.Robes then
        M, S = DBL.Robes.model(d), DBL.Robes.sprites(d)
    else
        M, S = DragonBloodline.MODEL, DragonBloodline.SPRITES
    end
    local shapeKey = (d ~= nil and DBL.Robes) and DBL.Robes.LIST[DBL.Robes.of(d)].shape or "base"
    local infoCache = infoCaches[shapeKey]
    if not infoCache or infoCache.model ~= M or infoCache.sprites ~= S then
        infoCache = { model = M, sprites = S, list = {} }
        infoCaches[shapeKey] = infoCache
    end
    local info = infoCache.list[name]
    if info == nil then
        info = false
        local m = M and M.anims and M.anims[name]
        local s = S and S.anims and S.anims[name]
        if m and m.frames and #m.frames > 0 then
            local loop = m.loop
            if loop == nil then loop = LOOPED[name] or false end
            info = { n = #m.frames, fps = m.fps or 12, loop = loop, frames = m.frames, beat = m.beatFrame }
        elseif s and #s > 0 then
            info = { n = #s, fps = 12, loop = LOOPED[name] or false }
        end
        infoCache.list[name] = info
    end
    return info or nil
end

-- L'animation demandée, ou la plus proche qui existe (dans la forme du dragon d).
local function resolve(name, d)
    local info = World.animInfo(name, d)
    local tries = 0
    while not info and FALLBACK[name] and tries < 4 do
        name = FALLBACK[name]
        info = World.animInfo(name, d)
        tries = tries + 1
    end
    return name, info
end

-- Hauteur de la selle au-dessus de sa position « posé », en étages (0 = pieds au sol).
local function heightAbove(d)
    return d.z - ((d.ground or 0) + DBL.saddleLevels(d))
end

local function lift(d)
    return math.max(0, math.min(1, heightAbove(d) / World.LIFT))
end

-- Animation voulue pour l'état du dragon : nom, vitesse (1 = normale), avancement 0..1 (ou nil = d'après le temps).
local function target(d)
    if d.state == "mounted" then
        -- monté par le joueur de cette machine : DBL_Ride.lua (Ride.motion, Ride.flapRate) ; monté par un
        -- autre joueur : ce que son jeu a envoyé (d.motion, d.flap, message « rs »)
        local Ride = DBL.Ride
        local mine = Ride and Ride.dragonId == d.id
        local m, rate
        if mine then
            m, rate = Ride.motion or "ground", Ride.flapRate
        else
            m, rate = d.motion or "ground", d.flap
        end
        if m == "ground" then return "idle", 1 end
        if m == "takeoff" or m == "land" then return "takeoff", 1, lift(d) end
        if m == "glide" then return "glide", 1 end
        rate = rate or 1.0
        if rate <= 0 then return "glide", 1 end
        return "fly", rate
    end
    local s = d.state
    if s == "landed" then return "idle", 1 end
    if s == "takeoff" then
        if heightAbove(d) < World.LIFT then return "takeoff", 1, lift(d) end
        return "fly", 1.7
    end
    if s == "landing" then
        if heightAbove(d) < World.LIFT then return "takeoff", 1, lift(d) end
        return "glide", 1
    end
    if s == "dive" then return "glide", 1 end
    if s == "climb" then return "fly", 1.7 end
    return "fly", 1.0                              -- pass, called
end

-- Joue une animation une fois (par ex. « attack ») par-dessus l'animation d'état.
function World.playOnce(d, name)
    local a = World.anim[d.id]
    if not a then
        a = { t = 0 }
        World.anim[d.id] = a
    end
    a.once = { name = name, t = 0 }
end

-- L'image à afficher : { anim, frame (1..n), n, key = nom complet de l'objet 3D (ou nil), progress }.
function World.pose(d)
    local a = World.anim[d.id]
    if a and a.pose then return a.pose end
    local name, info = resolve((target(d)), d)
    return { anim = name, frame = 1, n = info and info.n or 1, key = info and info.frames and info.frames[1] or nil }
end

-- Avance l'horloge d'animation du dragon de dt secondes et retient l'image à afficher.
-- Son d'aile à chaque passage sur l'image du coup d'aile vers le bas (MODEL.anims.fly.beatFrame, 1 par défaut).
function World.animate(d, dt, player)
    local a = World.anim[d.id]
    if not a then
        a = { t = 0 }
        World.anim[d.id] = a
    end
    local wanted, rate, progress = target(d)
    local name, info = resolve(wanted, d)
    if name ~= a.name then
        -- premier choix : un départ au hasard dans le cycle, pour que deux dragons ne battent pas ensemble
        a.t = (a.name == nil and info and info.loop) and ZombRandFloat(0, info.n / info.fps) or 0
        a.name = name
    end
    local before = a.t
    a.t = a.t + dt * (rate or 1)
    local frame = 1
    if info then
        if progress then
            frame = math.floor(progress * (info.n - 1) + 0.5) + 1
        elseif info.loop then
            -- pz-modkit: ignore kahlua-modulo -- a.t ne fait qu'avancer (dt et la vitesse de target() sont positifs)
            frame = math.floor(a.t * info.fps) % info.n + 1
        else
            frame = math.min(info.n, math.floor(a.t * info.fps) + 1)
        end
    end
    local shown, shownInfo = name, info
    if a.once then
        a.once.t = a.once.t + dt
        local oname, oinfo = resolve(a.once.name, d)
        if oinfo and a.once.t * oinfo.fps < oinfo.n then
            shown, shownInfo = oname, oinfo
            frame = math.floor(a.once.t * oinfo.fps) + 1
        else
            a.once = nil
        end
    end
    local p = a.pose or {}
    a.pose = p
    p.anim, p.frame, p.progress = shown, frame, progress
    p.n = shownInfo and shownInfo.n or 1
    p.key = shownInfo and shownInfo.frames and shownInfo.frames[frame] or nil
    -- coup d'aile vers le bas : un son, si le dragon est proche
    if name == "fly" and shown == "fly" and info and info.loop and not progress and player and dt > 0 then
        local beat = (info.beat or 1) - 1
        local k0 = math.floor((math.floor(before * info.fps) - beat) / info.n)
        local k1 = math.floor((math.floor(a.t * info.fps) - beat) / info.n)
        if k1 > k0 and DBL.dist2(d.x, d.y, player:getX(), player:getY()) < 45 then
            DBL.playAt("DBL_Wing", d.x, d.y, math.floor(d.z))
        end
    end
    return p
end

-- ---------------------------------------------------------------- boucle principale
local lastMs = nil

-- À chaque image : en solo, la vie des dragons d'abord (DBL_Server.lua, chargé après ce fichier), puis
-- l'animation de chaque dragon affiché (aussi derrière l'écran de mort : ils avançaient les ailes figées).
function World.onTick()
    local player = getSpecificPlayer(0)
    if not player then return end
    if DBL.mode() == "sp" and DBL.Server and DBL.Server.onTick then
        DBL.Server.onTick()
    end
    local ms = getTimestampMs()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    lastMs = ms
    if dt <= 0 or isGamePaused() then return end
    dt = math.min(dt, 0.25)
    local Ride = DBL.Ride
    for _, d in ipairs(DBL.viewDragons()) do
        -- le dragon monté par ce joueur est animé par DBL_Ride.lua (après son déplacement, juste avant d'y
        -- poser le cavalier)
        local ridden = Ride and Ride.dragonId == d.id
        if d.state ~= "away" and not ridden then
            World.animate(d, dt, player)
        end
    end
end

Events.OnTick.Add(World.onTick)
