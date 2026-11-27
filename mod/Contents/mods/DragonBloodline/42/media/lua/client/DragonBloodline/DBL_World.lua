-- Dragon Bloodline : la vie des dragons (en solo, tout se passe ici, chez le joueur).
--
-- États d'un dragon (d.state) :
--   away     : loin, hors de la carte visible ; revient survoler la région à d.returnAt (heure de jeu)
--   pass     : survole la région en ligne droite (de d.x, d.y vers d.ex, d.ey), à 11-15 m de haut
--   dive     : pique sur un personnage repéré (pas de la lignée, dehors)
--   climb    : remonte après une attaque
--   called   : vient vers le dragonnier qui l'a appelé, puis se pose près de lui
--   landing  : descend se poser (repos en chemin, ou appel)
--   landed   : posé au sol ; repart à d.restUntil
--   takeoff  : décolle
--   mounted  : monté par le joueur (géré par DBL_Ride.lua)
--
-- Animation : World.animate choisit à chaque image du jeu l'animation et l'image du modèle 3D à afficher
-- (World.pose), d'après l'état du dragon ; DBL_Render.lua la dessine, DBL_Ride.lua y pose le cavalier.
--
-- « Si le dragon te croise, il peut t'attaquer » : à chaque passage, la première fois qu'un dragon
-- voit un personnage à découvert à moins de 30 cases, il tente sa chance (option « chance d'attaque »).
-- Se mettre à l'abri dans un bâtiment ou un véhicule fait renoncer le dragon.

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.World = DBL.World or {}
local World = DBL.World

local CRUISE = 6.5          -- vitesse de croisière (cases par seconde)
local DIVE_SPEED = 11.0
local CALL_SPEED = 9.0
local PASS_RADIUS = 90      -- un passage commence et finit à 90 cases du joueur
local DETECT = 30           -- distance à laquelle un dragon repère quelqu'un
local STRIKE_DIST = 1.8
local REST_CHANCE = 25      -- % de chances qu'un dragon de passage se pose un moment
local WAKE_DIST = 6         -- un dragon posé attaque qui s'approche à moins de 6 cases (sauf lignée)
local CALLED_WAIT_H = 2.0   -- un dragon appelé attend 2 heures de jeu qu'on le monte

World.anim = {}             -- horloge d'animation de chaque dragon (pas sauvegardée)
World.LIFT = 1.0            -- hauteur (étages) sur laquelle se joue l'animation de décollage / d'atterrissage

local function cruiseAlt()
    return ZombRandFloat(4.5, 6.0)
end

-- ---------------------------------------------------------------- déplacements
-- Tourne progressivement le cap du dragon vers (tx, ty) et avance. Renvoie la distance restante.
local function steer(d, tx, ty, speed, turn, dt)
    local dx, dy = tx - d.x, ty - d.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 0.01 then return 0 end
    local nx, ny = dx / dist, dy / dist
    local k = math.min(1, turn * dt)
    local hx, hy = d.hx + (nx - d.hx) * k, d.hy + (ny - d.hy) * k
    local l = math.sqrt(hx * hx + hy * hy)
    if l > 0.001 then d.hx, d.hy = hx / l, hy / l end
    local step = speed * dt
    if dist <= step * 1.5 then
        d.x, d.y = tx, ty
        return 0
    end
    d.x = d.x + d.hx * step
    d.y = d.y + d.hy * step
    return dist - step
end

local function forward(d, speed, dt)
    d.x = d.x + d.hx * speed * dt
    d.y = d.y + d.hy * speed * dt
end

local function setState(d, state)
    if d.state ~= state then
        DBL.log("dragon #" .. d.id .. " " .. tostring(d.state) .. " -> " .. state
            .. string.format(" at %.0f,%.0f z=%.1f", d.x, d.y, d.z))
    end
    d.state = state
    d.t = 0
end

-- Part au loin et reviendra plus tard (option « heures entre deux passages »).
local function goAway(d)
    if not d.wild then
        DBL.removeDragon(d)    -- un dragon de la famille repart chez lui
        return
    end
    local h = DBL.sandbox("PassHours", 4.0)
    d.returnAt = DBL.hours() + h * ZombRandFloat(0.6, 1.4)
    setState(d, "away")
end

-- Commence un passage au-dessus de la région du joueur : ligne droite qui passe à moins de 18 cases de lui.
local function startPass(d, player)
    local px, py = player:getX(), player:getY()
    local a = ZombRandFloat(0, 2 * math.pi)
    local dx, dy = math.cos(a), math.sin(a)
    local off = ZombRandFloat(-18, 18)
    local cx, cy = px - dy * off, py + dx * off
    d.x, d.y = cx - dx * PASS_RADIUS, cy - dy * PASS_RADIUS
    d.ex, d.ey = cx + dx * PASS_RADIUS, cy + dy * PASS_RADIUS
    d.hx, d.hy = dx, dy
    d.ground = 0
    d.z = cruiseAlt()
    d.cruise = d.z
    d.rolled = false
    d.rest = ZombRand(100) < REST_CHANCE
    setState(d, "pass")
end

-- Continue tout droit en remontant, puis repart en passage vers le lointain.
local function passAhead(d)
    d.ex, d.ey = d.x + d.hx * PASS_RADIUS, d.y + d.hy * PASS_RADIUS
    d.rolled = true
    d.rest = false
    setState(d, "pass")
end

-- ---------------------------------------------------------------- choix d'un endroit où se poser
-- Une case dehors, avec un sol, sans obstacle, à l'étage z, autour de (x, y) dans la direction (hx, hy).
function World.findLandingSpot(x, y, z, hx, hy, radii)
    local cell = getCell()
    local angles = { 0, 45, -45, 90, -90, 135, -135, 180 }
    for _, r in ipairs(radii or { 3, 4, 2, 5 }) do
        for _, deg in ipairs(angles) do
            local a = math.rad(deg)
            local dx = hx * math.cos(a) - hy * math.sin(a)
            local dy = hx * math.sin(a) + hy * math.cos(a)
            local tx, ty = math.floor(x + dx * r) + 0.5, math.floor(y + dy * r) + 0.5
            local sq = cell and cell:getGridSquare(math.floor(tx), math.floor(ty), z)
            if sq and sq:isOutside() and sq:getBuilding() == nil and sq:TreatAsSolidFloor() and sq:isFree(false) then
                return tx, ty, z
            end
        end
    end
    return nil
end

-- ---------------------------------------------------------------- attaque
local CLAW_PARTS = { "Hand_L", "Hand_R", "ForeArm_L", "ForeArm_R", "UpperArm_L", "UpperArm_R", "Torso_Upper",
                     "Torso_Lower", "Neck", "Head", "UpperLeg_L", "UpperLeg_R", "LowerLeg_L", "LowerLeg_R" }
local FIRE_PARTS = { "Hand_L", "Hand_R", "ForeArm_L", "ForeArm_R", "UpperArm_L", "UpperArm_R", "Torso_Upper",
                     "Head", "Neck" }

local function randomPart(player, list)
    local name = list[ZombRand(#list) + 1]
    local bpt = BodyPartType[name]
    return bpt and player:getBodyDamage():getBodyPart(bpt), name
end

-- Le dragon frappe : griffes (55 %) ou souffle de feu (45 %). Les griffes du dragon ne transmettent
-- pas l'infection des zombies.
function World.strike(d, player)
    local mult = DBL.sandbox("AttackDamage", 1.0)
    local px, py, pz = player:getX(), player:getY(), player:getZ()
    if ZombRand(100) < 55 then
        local hits = {}
        for _ = 1, ZombRand(1, 3) do
            local part, name = randomPart(player, CLAW_PARTS)
            if part and mult > 0 then
                part:AddDamage(14 * mult)
                if ZombRand(100) < 45 then part:setCut(true, true) else part:setScratched(true, true) end
                table.insert(hits, name)
            end
        end
        if not player:isSitOnGround() then
            player:setBumpType("stagger")
            player:setVariable("BumpDone", false)
            player:setVariable("BumpFall", true)
            player:setVariable("BumpFallType", "pushedFront")
        end
        DBL.playAt("DBL_Claw", px, py, pz)
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_Clawed"))
        DBL.log("dragon #" .. d.id .. " CLAWS player: " .. table.concat(hits, ", "))
    else
        local hits = {}
        for _ = 1, ZombRand(1, 4) do
            local part, name = randomPart(player, FIRE_PARTS)
            if part and mult > 0 then
                part:setBurned()
                part:AddDamage(9 * mult)
                table.insert(hits, name)
            end
        end
        -- jet de flammes de la gueule sur le personnage (suivi), sons compris : DBL_Fire.lua
        if DBL.Fire then
            DBL.Fire.breath(d, px, py, math.floor(pz), 1.0, { attack = true, target = player })
        end
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_Burned"))
        DBL.log("dragon #" .. d.id .. " FIRE on player: " .. table.concat(hits, ", "))
    end
    d.lastAttack = DBL.hours()
end

local function startDive(d, player)
    d.target = true
    DBL.playAt("DBL_Roar", d.x, d.y, 0)
    HaloTextHelper.addBadText(player, getText("IGUI_DBL_DragonDives"))
    setState(d, "dive")
end

-- ---------------------------------------------------------------- appel d'un dragon par un dragonnier
-- Renvoie true si un dragon arrive.
function World.call(player)
    local px, py = player:getX(), player:getY()
    local best, bestDist = nil, 1e9
    for _, d in ipairs(DBL.dragons()) do
        if d.state == "landed" or d.state == "called" or d.state == "landing" then
            local dist = DBL.dist2(px, py, d.x, d.y)
            if dist < 60 then
                DBL.log("call: dragon #" .. d.id .. " already " .. d.state)
                return false
            end
        end
        if d.state == "pass" or d.state == "climb" or d.state == "takeoff" then
            local dist = DBL.dist2(px, py, d.x, d.y)
            if dist < bestDist and dist < 150 then best, bestDist = d, dist end
        end
    end
    if not best then
        for _, d in ipairs(DBL.dragons()) do
            if d.state == "away" then best = d; break end
        end
    end
    if not best then
        best = DBL.newDragon(false)
    end
    if best.state == "away" then
        local a = ZombRandFloat(0, 2 * math.pi)
        best.x, best.y = px + math.cos(a) * 70, py + math.sin(a) * 70
        best.hx, best.hy = -math.cos(a), -math.sin(a)
        best.ground = 0
        best.z = cruiseAlt()
    end
    best.cruise = best.z
    best.rest = false
    best.rolled = true
    setState(best, "called")
    DBL.log(string.format("call: dragon #%d comes from %.0f tiles", best.id, DBL.dist2(px, py, best.x, best.y)))
    return true
end

-- ---------------------------------------------------------------- mise à jour de chaque dragon
local function update(d, dt, player, now)
    d.t = (d.t or 0) + dt
    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local hdist = DBL.dist2(d.x, d.y, px, py)
    local rider = DBL.isRider(player)
    local safe = rider and DBL.sandbox("RidersAreSafe", true)
    local mounted = DBL.Ride and DBL.Ride.dragonId ~= nil

    if d.state == "away" then
        if now >= (d.returnAt or 0) then startPass(d, player) end
        return
    end

    if d.state == "pass" then
        steer(d, d.ex, d.ey, CRUISE, 0.5, dt)
        d.z = DBL.approach(d.z, d.cruise or 5, 1.0 * dt)
        -- repère quelqu'un ?
        if not d.rolled and hdist < DETECT and DBL.isExposed(player) and not mounted then
            d.rolled = true
            if safe then
                DBL.playAt("DBL_Growl", d.x, d.y, 0)
                DBL.log("dragon #" .. d.id .. " sees a dragon rider and greets them")
            else
                local chance = DBL.sandbox("AttackChance", 35)
                local roll = ZombRand(100)
                DBL.log("dragon #" .. d.id .. " spots player at " .. math.floor(hdist) .. " tiles, roll " .. roll .. " < " .. chance .. " ?")
                if roll < chance then
                    startDive(d, player)
                    return
                end
            end
        end
        -- se pose un moment ?
        if d.rest and hdist < 40 then
            d.rest = false
            local tx, ty, tz = World.findLandingSpot(d.x + d.hx * 25, d.y + d.hy * 25, 0, d.hx, d.hy, { 0, 3, 6, 9 })
            if tx and DBL.dist2(tx, ty, px, py) > 10 then
                d.lx, d.ly, d.ground = tx, ty, tz
                d.restUntil = now + ZombRandFloat(0.5, 1.5)
                d.called = false
                setState(d, "landing")
                return
            end
        end
        if DBL.dist2(d.x, d.y, d.ex, d.ey) < 4 or hdist > PASS_RADIUS * 1.7 then
            goAway(d)
        end
        return
    end

    if d.state == "dive" then
        if not DBL.isExposed(player) or mounted or (safe) then
            DBL.playAt("DBL_Roar", d.x, d.y, 0)
            DBL.log("dragon #" .. d.id .. " gives up: target sheltered")
            setState(d, "climb")
            return
        end
        local targetZ = pz + 0.9
        steer(d, px, py, DIVE_SPEED, 3.0, dt)
        local eta = math.max(0.3, hdist / DIVE_SPEED)
        d.z = DBL.approach(d.z, targetZ, math.max(1.0, (d.z - targetZ) / eta) * dt)
        if hdist < STRIKE_DIST and math.abs(d.z - targetZ) < 1.0 then
            World.playOnce(d, "attack")
            World.strike(d, player)
            setState(d, "climb")
        elseif d.t > 15 then
            setState(d, "climb")
        end
        return
    end

    if d.state == "climb" then
        forward(d, 9.0, dt)
        d.z = DBL.approach(d.z, d.cruise or 5, 1.5 * dt)
        if d.t > 6 then passAhead(d) end
        return
    end

    if d.state == "called" then
        -- vise un endroit libre près du dragonnier (recalculé tant qu'il est loin, le joueur bouge)
        if not d.lx or (d.t > 1 and hdist > 15) then
            d.t = 0
            local fx, fy = player:getForwardDirection():getX(), player:getForwardDirection():getY()
            local tz = math.floor(pz)
            local tx, ty = World.findLandingSpot(px, py, tz, fx, fy)
            if not tx then tx, ty = px + fx * 3, py + fy * 3 end
            d.lx, d.ly, d.ground = tx, ty, tz
        end
        local rest = steer(d, d.lx, d.ly, CALL_SPEED, 2.0, dt)
        if rest < 20 then
            setState(d, "landing")
            d.restUntil = now + CALLED_WAIT_H
            d.called = true
        else
            d.z = DBL.approach(d.z, d.cruise or 5, 1.0 * dt)
        end
        return
    end

    if d.state == "landing" then
        local rest = steer(d, d.lx, d.ly, math.max(2.5, math.min(CALL_SPEED, DBL.dist2(d.x, d.y, d.lx, d.ly))), 3.0, dt)
        local groundZ = (d.ground or 0) + DBL.saddleLevels()
        local eta = math.max(0.4, rest / 6)
        d.z = DBL.approach(d.z, groundZ, math.max(0.6, (d.z - groundZ) / eta) * dt)
        if rest < 0.05 and math.abs(d.z - groundZ) < 0.02 then
            d.z = groundZ
            DBL.playAt("DBL_Growl", d.x, d.y, d.ground)
            setState(d, "landed")
        elseif d.t > 25 then
            d.x, d.y, d.z = d.lx, d.ly, groundZ
            setState(d, "landed")
        end
        return
    end

    if d.state == "landed" then
        d.z = (d.ground or 0) + DBL.saddleLevels()
        if not d.called and not safe and not mounted and hdist < WAKE_DIST and DBL.isExposed(player)
            and DBL.sandbox("AttackChance", 35) > 0 then
            DBL.log("dragon #" .. d.id .. " woken up by a stranger at " .. string.format("%.1f", hdist) .. " tiles")
            startDive(d, player)
            return
        end
        if now >= (d.restUntil or 0) then
            setState(d, "takeoff")
        end
        return
    end

    if d.state == "takeoff" then
        forward(d, math.min(6.0, 1.5 + d.t * 1.5), dt)
        d.cruise = d.cruise or cruiseAlt()
        d.z = DBL.approach(d.z, d.cruise, 1.2 * dt)
        if d.z >= d.cruise - 0.05 or d.t > 8 then passAhead(d) end
        return
    end
end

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
local infoCache = { model = nil, sprites = nil, list = {} }

-- { n = nombre d'images, fps, loop, frames = noms des objets 3D (ou nil), beat = image du coup d'aile }
function World.animInfo(name)
    local M, S = DragonBloodline.MODEL, DragonBloodline.SPRITES
    if infoCache.model ~= M or infoCache.sprites ~= S then
        infoCache.model, infoCache.sprites, infoCache.list = M, S, {}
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

-- L'animation demandée, ou la plus proche qui existe.
local function resolve(name)
    local info = World.animInfo(name)
    local tries = 0
    while not info and FALLBACK[name] and tries < 4 do
        name = FALLBACK[name]
        info = World.animInfo(name)
        tries = tries + 1
    end
    return name, info
end

-- Hauteur de la selle au-dessus de sa position « posé », en étages (0 = pieds au sol).
local function heightAbove(d)
    return d.z - ((d.ground or 0) + DBL.saddleLevels())
end

local function lift(d)
    return math.max(0, math.min(1, heightAbove(d) / World.LIFT))
end

-- Animation voulue pour l'état du dragon : nom, vitesse (1 = normale), avancement 0..1 (ou nil = d'après le temps).
local function target(d)
    if d.state == "mounted" then
        local Ride = DBL.Ride
        local m = (Ride and Ride.dragonId == d.id and Ride.motion) or "ground"
        if m == "ground" then return "idle", 1 end
        if m == "takeoff" or m == "land" then return "takeoff", 1, lift(d) end
        if m == "glide" then return "glide", 1 end
        local rate = Ride.flapRate or 1.0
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
    local name, info = resolve((target(d)))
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
    local name, info = resolve(wanted)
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
            frame = math.floor(a.t * info.fps) % info.n + 1
        else
            frame = math.min(info.n, math.floor(a.t * info.fps) + 1)
        end
    end
    local shown, shownInfo = name, info
    if a.once then
        a.once.t = a.once.t + dt
        local oname, oinfo = resolve(a.once.name)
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
local lastCheck = -1

-- Garde le bon nombre de dragons sauvages (option « nombre de dragons »).
local function census()
    local want = DBL.sandbox("WildDragons", 1)
    local wild = {}
    for _, d in ipairs(DBL.dragons()) do
        if d.wild then table.insert(wild, d) end
    end
    local now = DBL.hours()
    for _ = #wild + 1, want do
        local d = DBL.newDragon(true)
        d.returnAt = now + DBL.sandbox("PassHours", 4.0) * ZombRandFloat(0.05, 0.5)   -- premier passage assez vite
    end
    for i = want + 1, #wild do
        if wild[i].state == "away" then DBL.removeDragon(wild[i]) end
    end
end

function World.onTick()
    local player = getSpecificPlayer(0)
    if not player then return end
    local ms = getTimestampMs()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    lastMs = ms
    if dt <= 0 or isGamePaused() then return end
    dt = math.min(dt, 0.25)
    local now = DBL.hours()
    if math.floor(now * 60) ~= lastCheck then          -- une fois par minute de jeu
        lastCheck = math.floor(now * 60)
        census()
    end
    if player:isDead() then return end
    for _, d in ipairs(DBL.dragons()) do
        if d.state ~= "mounted" then
            update(d, dt, player, now)
        end
        -- le dragon monté est animé par DBL_Ride.lua (après son déplacement, juste avant d'y poser le cavalier)
        local ridden = d.state == "mounted" and DBL.Ride and DBL.Ride.dragonId == d.id
        if d.state ~= "away" and not ridden and DBL.store().dragons["d" .. tostring(d.id)] then
            World.animate(d, dt, player)
        end
    end
end

Events.OnTick.Add(World.onTick)
