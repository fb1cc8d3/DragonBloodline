-- Dragon Bloodline : monter un dragon et voler.
--
-- Monté, le personnage est assis (animation « s'asseoir par terre » du jeu) et maintenu en l'air à
-- la hauteur de la selle, comme le fait l'outil de déplacement du mode debug du jeu
-- (ISFastTeleportMove : setZ + setLastZ dans Events.OnTick). OnTick passe APRÈS la mise à jour des
-- personnages (IngameState : IsoWorld.update, puis onTick, puis le dessin) : la chute que le jeu applique
-- pendant sa mise à jour est donc annulée avant l'affichage (v0.1.0 le faisait dans OnPlayerUpdate,
-- AVANT la chute : posé, le cavalier était dessiné environ 1 m trop bas). On remet aussi à zéro le temps
-- et la vitesse de chute à chaque image, sinon il se blesserait en touchant le sol.
-- Il traverse murs et arbres (no-clip forcé) et ses touches de déplacement dirigent le dragon :
--   déplacement = touches habituelles (avant / arrière / gauche / droite), course = plus vite ;
--   monter / descendre = touches du mod (flèches haut / bas par défaut) ;
--   souffle de feu = touche du mod (flèche droite par défaut) ;
--   se poser : descendre jusqu'au sol ; descendre du dragon : touche « action » (flèche gauche) ou menu.

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Ride = DBL.Ride or {}
local Ride = DBL.Ride

local SPEED = 7.0           -- cases par seconde en vol
local RUN_BOOST = 1.8       -- avec la touche de course
local CLIMB_RATE = 1.8      -- étages par seconde
local TAKEOFF_ALT = 0.9     -- au décollage, le dragon monte au moins de 0,9 étage
local BREATH_COOLDOWN = 3.0 -- secondes entre deux souffles
local BREATH_REACH = 8.0    -- portée du souffle (cases)
local BREATH_ANGLE = math.cos(math.rad(32))

Ride.dragonId = nil
Ride.vx, Ride.vy = 0.0, 0.0
Ride.flapRate = 1.0
Ride.lastMs = nil
Ride.breathReady = 0
Ride.wasNoClip = false

function Ride.getDragon()
    return DBL.getDragon(Ride.dragonId)
end

function Ride.isMounted()
    return Ride.dragonId ~= nil and Ride.getDragon() ~= nil
end

-- Maintient le personnage à une position, sans chute.
local function hold(player, x, y, z)
    player:setX(x); player:setY(y); player:setZ(z)
    player:setLastX(x); player:setLastY(y); player:setLastZ(z)
    player:setFallTime(0)
    player:setLastFallSpeed(0)
    if player:isbFalling() then player:setbFalling(false) end
end

local function sit(player)
    if not player:isSitOnGround() then
        player:reportEvent("EventSitOnGround")
    end
end

-- Peut-on monter ce dragon ? Renvoie ok, clé du message d'erreur.
function Ride.canMount(player, d)
    if not d or d.state ~= "landed" then return false, "IGUI_DBL_NotLanded" end
    if not DBL.isRider(player) then return false, "IGUI_DBL_NotBloodline" end
    if player:getVehicle() then return false, "IGUI_DBL_InVehicle" end
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > 4.5 then return false, "IGUI_DBL_TooFar" end
    if math.abs(math.floor(player:getZ()) - (d.ground or 0)) > 0 then return false, "IGUI_DBL_TooFar" end
    return true, nil
end

-- Le dragon posé le plus proche (à moins de maxDist cases), ou nil.
function Ride.nearestLanded(player, maxDist)
    local best, bestDist = nil, maxDist or 6
    for _, d in ipairs(DBL.dragons()) do
        if d.state == "landed" then
            local dist = DBL.dist2(player:getX(), player:getY(), d.x, d.y)
            if dist < bestDist then best, bestDist = d, dist end
        end
    end
    return best
end

function Ride.mount(player, d)
    local ok, why = Ride.canMount(player, d)
    if not ok then
        HaloTextHelper.addBadText(player, getText(why))
        DBL.log("cannot mount: " .. tostring(why))
        return false
    end
    player:StopAllActionQueue()
    Ride.dragonId = d.id
    Ride.vx, Ride.vy = 0.0, 0.0
    Ride.lastMs = nil
    Ride.wasNoClip = player:isNoClip()
    d.state = "mounted"
    d.called = true
    player:setNoClip(true, true)
    player:setIgnoreMovement(true)
    hold(player, d.x, d.y, d.z)
    player:setDirectionAngle(math.deg(math.atan2(d.hy, d.hx)))
    sit(player)
    player:getModData().DBL_mounted = d.id
    DBL.playAt("DBL_Growl", d.x, d.y, d.ground or 0)
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Mounted"))
    DBL.log(string.format("mounted dragon #%d at %.1f,%.1f z=%.2f (noclip was %s)", d.id, d.x, d.y, d.z, tostring(Ride.wasNoClip)))
    return true
end

-- Le dragon est-il posé (selle à hauteur du sol) ?
function Ride.isGrounded(d)
    return d ~= nil and d.z <= (d.ground or 0) + DBL.saddleLevels() + 0.02
end

-- Rend au personnage ses commandes normales (sans le déplacer).
local function release(player)
    Ride.dragonId = nil
    player:getModData().DBL_mounted = nil
    player:setIgnoreMovement(false)
    player:setNoClip(Ride.wasNoClip, true)
    player:setVariable("forceGetUp", true)
    player:setFallTime(0)
end

function Ride.dismount(player)
    local d = Ride.getDragon()
    if d and not Ride.isGrounded(d) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_LandFirst"))
        return false
    end
    release(player)
    if d then
        -- à côté du dragon (à sa gauche), sur une case libre si possible
        local gz = d.ground or 0
        local x, y = d.x, d.y
        local tx, ty = DBL.World.findLandingSpot(d.x, d.y, gz, d.hy, -d.hx, { 1.5, 2.5 })
        if tx then x, y = tx, ty end
        hold(player, x, y, gz)
        d.state = "landed"
        d.z = gz + DBL.saddleLevels()
        d.restUntil = DBL.hours() + 2.0
        d.t = 0
        DBL.log(string.format("dismounted dragon #%d at %.1f,%.1f z=%d", d.id, x, y, gz))
    end
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Dismounted"))
    return true
end

-- Mort, ou dragon disparu : le dragon repart seul.
function Ride.abort(player, reason)
    local d = Ride.getDragon()
    DBL.log("ride aborted: " .. tostring(reason))
    if player then release(player) end
    Ride.dragonId = nil
    if d then
        d.state = "takeoff"
        d.t = 0
        d.called = false
    end
end

-- ---------------------------------------------------------------- souffle de feu
function Ride.breathe(player)
    local d = Ride.getDragon()
    if not d then return end
    local now = getTimestampMs() / 1000
    if now < Ride.breathReady then return end
    Ride.breathReady = now + BREATH_COOLDOWN
    local alt = d.z
    local reach = BREATH_REACH + math.max(0, alt - (d.ground or 0)) * 0.8
    local gx, gy = d.x + d.hx * reach * 0.75, d.y + d.hy * reach * 0.75
    local gz = DBL.floorZ(gx, gy, alt)
    -- flammes, lumières, sons, feux au sol (option) : DBL_Fire.lua ; le jet suit la gueule et le dragon
    if DBL.Fire then DBL.Fire.breath(d, gx, gy, gz, 1.2, {}) end
    -- les zombies dans le cône devant le dragon prennent feu
    local burned = 0
    local zombies = getCell():getZombieList()
    for i = 0, zombies:size() - 1 do
        local z = zombies:get(i)
        if z and not z:isDead() and z:getZ() <= alt + 0.5 then
            local dx, dy = z:getX() - d.x, z:getY() - d.y
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 0.3 and dist <= reach and (dx * d.hx + dy * d.hy) / dist >= BREATH_ANGLE then
                z:SetOnFire()
                z:setFireSpreadProbability(0)   -- un zombie en feu n'allume pas de feu de broussailles
                burned = burned + 1
            end
        end
    end
    -- le sol prend feu (option, désactivée par défaut)
    if DBL.sandbox("BreathSetsFires", false) then
        local sq = getCell():getGridSquare(math.floor(gx), math.floor(gy), gz)
        if sq and sq:isOutside() then
            IsoFireManager.StartFire(getCell(), sq, true, 100)
        end
    end
    DBL.log(string.format("fire breath: %d zombie(s) set on fire, reach %.1f", burned, reach))
end

-- ---------------------------------------------------------------- vol (à chaque image)
local function keyDown(option)
    local k = option and option:getValue()
    return k ~= nil and k ~= 0 and isKeyDown(k)
end

function Ride.update(player)
    if not player or not Ride.dragonId then return end
    local d = Ride.getDragon()
    if not d then Ride.abort(player, "dragon missing"); return end
    if player:isDead() then Ride.abort(nil, "rider dead"); return end

    -- test en jeu : de combien le jeu a fait descendre le cavalier pendant sa mise à jour (journal toutes les 5 s)
    local drop = d.z - player:getZ()
    Ride.maxDrop = math.max(Ride.maxDrop or 0, drop)
    Ride.dropLog = (Ride.dropLog or 0) + 1
    if Ride.dropLog >= 300 then
        DBL.log(string.format("rider pinned: game fall drop max %.3f levels over the last %d frames (z=%.2f)",
            Ride.maxDrop, Ride.dropLog, d.z))
        Ride.dropLog, Ride.maxDrop = 0, 0
    end

    local ms = getTimestampMs()
    local dt = Ride.lastMs and (ms - Ride.lastMs) / 1000 or 0
    Ride.lastMs = ms
    dt = math.min(math.max(dt, 0), 0.1)
    if isGamePaused() then dt = 0 end

    -- touches de déplacement du jeu : avant = haut de l'écran (nord-ouest), etc.
    local core = getCore()
    local ix, iy = 0, 0
    if isKeyDown(core:getKey("Forward")) then ix, iy = ix - 1, iy - 1 end
    if isKeyDown(core:getKey("Backward")) then ix, iy = ix + 1, iy + 1 end
    if isKeyDown(core:getKey("Left")) then ix, iy = ix - 1, iy + 1 end
    if isKeyDown(core:getKey("Right")) then ix, iy = ix + 1, iy - 1 end
    local il = math.sqrt(ix * ix + iy * iy)
    local moving = il > 0.01
    if moving then ix, iy = ix / il, iy / il end

    local saddle = DBL.saddleLevels()
    local up, down = keyDown(Ride.keyUp), keyDown(Ride.keyDown)
    local ground = DBL.floorZ(d.x, d.y, d.z)
    d.ground = ground
    local minAlt = ground + saddle

    -- décollage automatique quand on avance au sol
    local alt = d.z
    if (moving or up) and alt < minAlt + TAKEOFF_ALT then
        alt = math.min(minAlt + TAKEOFF_ALT, alt + CLIMB_RATE * 1.2 * dt)
    elseif up then
        alt = alt + CLIMB_RATE * dt
    elseif down then
        alt = alt - CLIMB_RATE * dt
    end
    alt = math.max(minAlt, math.min(DBL.MAX_ALT + saddle, alt))
    local grounded = alt <= minAlt + 0.02

    -- vitesse (avec inertie)
    local speed = SPEED * DBL.sandbox("FlightSpeed", 1.0)
    if isKeyDown(core:getKey("Run")) or isKeyDown(core:getKey("Sprint")) then speed = speed * RUN_BOOST end
    local tvx, tvy = 0, 0
    if moving and not grounded then tvx, tvy = ix * speed, iy * speed end
    local k = math.min(1, dt * 2.2)
    Ride.vx = Ride.vx + (tvx - Ride.vx) * k
    Ride.vy = Ride.vy + (tvy - Ride.vy) * k
    local v = math.sqrt(Ride.vx * Ride.vx + Ride.vy * Ride.vy)
    if v > 0.4 then d.hx, d.hy = Ride.vx / v, Ride.vy / v
    elseif moving then d.hx, d.hy = ix, iy end

    d.x = d.x + Ride.vx * dt
    d.y = d.y + Ride.vy * dt
    d.z = alt
    d.t = 0

    -- battements d'ailes : plus rapides en montant, plane en descendant, aucun au sol
    if grounded then Ride.flapRate = 0
    elseif up or (moving and alt < minAlt + TAKEOFF_ALT) then Ride.flapRate = 1.8
    elseif down then Ride.flapRate = 0.0
    elseif v > speed * 0.9 then Ride.flapRate = 1.4
    else Ride.flapRate = 1.0 end

    hold(player, d.x, d.y, d.z)
    -- le personnage regarde dans la même direction que l'image du dragon (8 directions)
    player:setDirectionAngle(DBL.dirIndex(d.hx, d.hy) * 45)
    if player:isSneaking() then player:setSneaking(false) end
    Ride.sitCheck = (Ride.sitCheck or 0) + dt
    if Ride.sitCheck > 0.5 then
        Ride.sitCheck = 0
        sit(player)
        -- test en jeu : le jeu a-t-il une case sous le personnage en l'air ? (journal limité)
        if not player:getCurrentSquare() then
            Ride.noSquare = (Ride.noSquare or 0) + 1
            if Ride.noSquare == 1 or Ride.noSquare % 40 == 0 then
                DBL.log(string.format("no square under rider at %.1f,%.1f z=%.2f (x%d)", d.x, d.y, d.z, Ride.noSquare))
            end
        end
    end
end

-- Après le chargement d'une partie sauvegardée en plein vol : on remonte en selle.
function Ride.resume(player)
    local id = player:getModData().DBL_mounted
    if not id then return end
    local d = DBL.getDragon(id)
    if not d then
        player:getModData().DBL_mounted = nil
        return
    end
    Ride.dragonId = d.id
    Ride.wasNoClip = false
    d.state = "mounted"
    player:setNoClip(true, true)
    player:setIgnoreMovement(true)
    hold(player, d.x, d.y, d.z)
    sit(player)
    DBL.log(string.format("ride resumed on dragon #%d at z=%.2f", d.id, d.z))
end

-- Avant la mise à jour du personnage : on le remet sur la selle (la chute calculée par le jeu part de là).
local function pin(player)
    if not Ride.dragonId or player:getPlayerNum() ~= 0 then return end
    local d = Ride.getDragon()
    if d then hold(player, d.x, d.y, d.z) end
end

-- Après la mise à jour de tous les personnages, juste avant l'affichage : vol, puis position finale.
local function onTick()
    if Ride.dragonId then Ride.update(getSpecificPlayer(0)) end
end

Events.OnPlayerUpdate.Add(pin)
Events.OnTick.Add(onTick)
Events.OnPlayerDeath.Add(function(player)
    if Ride.dragonId and player:getPlayerNum() == 0 then Ride.abort(nil, "rider died") end
end)
