-- Dragon Bloodline : monter un dragon et voler.
--
-- Monté, le personnage est assis et maintenu en l'air sur la selle de l'image du dragon affichée (il suit
-- donc le léger mouvement de la selle pendant l'animation, Render.saddleWorld), comme le fait l'outil de
-- déplacement du mode debug du jeu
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
--
-- Pose du cavalier : le jeu le fait asseoir (reportEvent("EventSitOnGround"), l'action « s'asseoir par
-- terre »), mais le mod remplace l'animation assise en tailleur par la pose du conducteur de voiture
-- (Bob_IdleDriving : assis bien droit, bassin au point de position, mains en avant comme sur des rênes).
-- Fichiers media/AnimSets/player/sitonground*/DBL_Ride*.xml : ces nœuds ne jouent que si la variable
-- d'animation DBL_Riding est vraie (priorité 10, au-dessus des nœuds du jeu). Le personnage regarde
-- dans la direction exacte du dragon (setTargetAndCurrentDirection : tourne tout de suite, sans pivoter).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Render"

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
local POSE_CLEAR_DELAY = 1.0 -- après la descente, la pose de cavalier reste 1 s (le temps de se relever)
local AUTO_CLIMB = 5.0      -- étages par seconde quand le dragon monte tout seul au-dessus d'un toit
local BURN_MAX = 4          -- vrais feux allumés au plus par souffle (option « Le souffle brûle »)
local BURN_DELAY = 0.35     -- secondes : le temps que le jet arrive

Ride.dragonId = nil
Ride.vx, Ride.vy = 0.0, 0.0
Ride.flapRate = 1.0
Ride.lastMs = nil
Ride.breathReady = 0
Ride.wasNoClip = false
Ride.motion = "ground"      -- pour l'animation du dragon : ground, takeoff, land, glide, fly
Ride.seat = nil             -- { x, y, z } : selle de l'image affichée, où le cavalier est posé
Ride.poseClearAt = nil      -- heure (ms) où retirer la pose de cavalier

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

-- Pose de cavalier (nœuds d'animation du mod, voir l'en-tête) : à mettre AVANT de faire asseoir.
local function setRidingPose(player, on)
    if on then
        Ride.poseClearAt = nil
        player:setVariable("DBL_Riding", true)
    else
        player:clearVariable("DBL_Riding")
    end
end

local function sit(player)
    if not player:isSitOnGround() then
        setRidingPose(player, true)
        player:reportEvent("EventSitOnGround")
    end
end

-- Commandes du personnage coupées pendant le vol. Les touches de déplacement dirigent le dragon (lues par
-- isKeyDown), mais le jeu les voit aussi : un personnage assis qui appuie sur une touche de déplacement se
-- relève (PlayerSitOnGroundState.execute : pressedMovement → forceGetUp). setBlockMovement(true) fait
-- répondre « non » à IsoPlayer.pressedMovement, donc le cavalier reste assis (test 0.2.1 : il se levait
-- par moments en plein vol). Le jeu remet aussi setIgnoreMovement à false quand le personnage se relève
-- (PlayerSitOnGroundState.exit) : les deux sont remis régulièrement pendant le vol.
local function lockControls(player, on)
    player:setIgnoreMovement(on)
    player:setBlockMovement(on)
end

-- Le cavalier regarde dans la direction du dragon (cap continu, pas seulement 8 directions).
local function face(player, d)
    local hx, hy = d.hx or 0, d.hy or 0
    if hx * hx + hy * hy > 1e-6 then          -- le jeu refuse une direction nulle
        player:setTargetAndCurrentDirection(hx, hy)
    end
end

-- Choisit l'image du dragon (DBL_World.lua) puis pose le cavalier sur sa selle.
local function seat(player, d, dt)
    DBL.World.animate(d, dt or 0, player)
    local s = DBL.Render.saddleWorld(d)
    Ride.seat = s
    hold(player, s.x, s.y, s.z)
    face(player, d)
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
    Ride.motion = "ground"
    player:setNoClip(true, true)
    lockControls(player, true)
    seat(player, d, 0)
    setRidingPose(player, true)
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
    Ride.seat = nil
    player:getModData().DBL_mounted = nil
    lockControls(player, false)
    player:setNoClip(Ride.wasNoClip, true)
    player:setVariable("forceGetUp", true)
    player:setFallTime(0)
    -- la pose de cavalier est retirée un peu plus tard, une fois le personnage en train de se relever
    Ride.poseClearAt = getTimestampMs() + POSE_CLEAR_DELAY * 1000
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
    -- vrais feux du jeu sur les bâtiments, arbres, clôtures et herbes touchés (option, activée par défaut)
    if DBL.sandbox("BreathBurns", true) then
        Ride.burnQueue = Ride.burnQueue or {}
        local targets = Ride.burnTargets(player, d, alt, reach)
        for _, t in ipairs(targets) do
            table.insert(Ride.burnQueue, { at = now + BURN_DELAY + t.dist * 0.02, x = t.x, y = t.y, z = t.z, kind = t.kind })
        end
    end
    DBL.log(string.format("fire breath: %d zombie(s) set on fire, reach %.1f", burned, reach))
end

-- Le plus haut étage occupé de la colonne (x, y), au plus maxZ : ce que le jet touche en premier.
local function columnTop(cell, x, y, maxZ)
    for z = math.min(maxZ, DBL.SCAN_TOP), 0, -1 do
        local sq = cell:getGridSquare(x, y, z)
        if sq and sq:getObjects():size() > 0 then return sq end
    end
    return nil
end

-- L'étage habitable le plus haut d'un bâtiment dans la colonne (x, y) (sous son toit), ou nil.
local function topRoom(cell, x, y, maxZ)
    for z = math.min(maxZ, DBL.SCAN_TOP), 0, -1 do
        local sq = cell:getGridSquare(x, y, z)
        if sq and sq:getRoom() ~= nil then return sq end
    end
    return nil
end

-- Cases à enflammer dans le cône du souffle : d'abord bâtiments (toit + étage sous le toit, pour que le
-- feu se voie et brûle l'intérieur), arbres et murs, puis ce qui brûle (herbe…). Jamais près du joueur.
-- Les dégâts sont ceux d'un vrai feu du jeu (IsoGridSquare.BurnWalls : murs, toits, sols, clôtures, arbres
-- calcinés) et il se propage selon l'option du jeu « Propagation du feu ».
function Ride.burnTargets(player, d, alt, reach)
    local cell = getCell()
    if not cell then return {} end
    local maxZ = math.floor(alt)
    local seen, cands = {}, {}
    local px, py, pz = player:getX(), player:getY(), math.floor(player:getZ())
    local function nearPlayer(sq)
        return math.abs(sq:getX() + 0.5 - px) < 2.5 and math.abs(sq:getY() + 0.5 - py) < 2.5
            and math.abs(sq:getZ() - pz) <= 1
    end
    local function add(sq, score, dist, kind)
        if not sq or nearPlayer(sq) then return end
        local key = sq:getX() .. "," .. sq:getY() .. "," .. sq:getZ()
        if seen[key] then return end
        if not IsoFire.CanAddFire(sq, true) then return end      -- eau, déjà en feu, déjà brûlé, case vide
        seen[key] = true
        table.insert(cands, { x = sq:getX(), y = sq:getY(), z = sq:getZ(), score = score, dist = dist, kind = kind })
    end
    local tan = math.tan(math.rad(28))
    local dist = 1.5
    while dist <= reach do
        local half = math.floor(dist * tan)
        for lat = -half, half do
            local x = math.floor(d.x + d.hx * dist - d.hy * lat)
            local y = math.floor(d.y + d.hy * dist + d.hx * lat)
            local top = columnTop(cell, x, y, maxZ)
            if top then
                local room = topRoom(cell, x, y, maxZ)
                if room or top:getBuilding() ~= nil then
                    add(top, 4, dist, "roof")
                    if room and room ~= top then add(room, 4, dist, "building") end
                elseif top:getTree() ~= nil then
                    add(top, 3, dist, "tree")
                elseif top:getWall() ~= nil then
                    add(top, 2, dist, "wall")
                elseif IsoFire.CanAddFire(top, false) then          -- ce qui brûle seul (herbe, bois…)
                    add(top, 1, dist, "flammable")
                end
            end
        end
        dist = dist + 1.0
    end
    local aim = reach * 0.75          -- le jet retombe là (même point que Ride.breathe)
    table.sort(cands, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return math.abs(a.dist - aim) < math.abs(b.dist - aim)    -- à score égal, au plus près de l'impact
    end)
    local out = {}
    for i = 1, math.min(BURN_MAX, #cands) do out[i] = cands[i] end
    return out
end

-- Allume les feux prévus quand le jet arrive.
function Ride.processBurns()
    local q = Ride.burnQueue
    if not q or #q == 0 then return end
    local now = getTimestampMs() / 1000
    local cell = getCell()
    local lit = {}
    for i = #q, 1, -1 do
        local t = q[i]
        if now >= t.at then
            table.remove(q, i)
            local sq = cell and cell:getGridSquare(t.x, t.y, t.z)
            if sq and IsoFire.CanAddFire(sq, true) then
                IsoFireManager.StartFire(cell, sq, true, 100)
                table.insert(lit, string.format("%s %d,%d,%d", t.kind, t.x, t.y, t.z))
            end
        end
    end
    if #lit > 0 then DBL.log("breath set real fires: " .. table.concat(lit, " ; ")) end
end

-- ---------------------------------------------------------------- toits
-- Étage où doivent passer les pieds du dragon : un au-dessus du plus haut étage occupé (toit, mur d'étage)
-- sous lui, au-dessus de son sol `ground`. Renvoie deux valeurs (ou nil) : sous le cavalier et la tête du
-- dragon (obligatoire), et sur le trajet de la prochaine seconde (pour monter avant d'arriver). Test 0.2.2 :
-- à hauteur d'un toit, le jeu croit le cavalier dans le bâtiment (toit retiré, ou dessiné par-dessus lui).
function Ride.clearance(d, ground)
    local s = Ride.seat or d
    local scanTo = math.max(math.floor(d.z) + 6, DBL.MAX_ALT + 1)
    local function feetAt(x, y)
        local top = DBL.occupiedTop(x, y, ground + 1, scanTo)
        return top and (top + 1) or nil
    end
    local function maxOf(a, b) if a == nil then return b elseif b == nil then return a end return math.max(a, b) end
    local hard = feetAt(s.x, s.y)
    local ahead = nil
    local vx, vy = Ride.vx or 0, Ride.vy or 0
    local v = math.sqrt(vx * vx + vy * vy)
    if v > 0.5 then
        local ux, uy = vx / v, vy / v
        hard = maxOf(hard, feetAt(d.x + ux * 1.5, d.y + uy * 1.5))
        for _, dist in ipairs({ 3.0, 3.0 + v * 0.45, 3.0 + v * 0.9 }) do
            ahead = maxOf(ahead, feetAt(d.x + ux * dist, d.y + uy * dist))
        end
    end
    return hard, ahead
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
    local drop = (Ride.seat and Ride.seat.z or d.z) - player:getZ()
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

    -- toits sous le dragon et sur son chemin : il passe au-dessus (voir Ride.clearance)
    local hardFeet, aheadFeet = Ride.clearance(d, ground)
    local overRoof = hardFeet ~= nil and hardFeet + saddle > minAlt + 0.01
    local roofAlt = math.max(minAlt, (hardFeet or 0) + saddle, (aheadFeet or 0) + saddle)

    -- décollage automatique quand on avance au sol
    local alt = d.z
    local liftingOff = (moving or up) and not overRoof and alt < minAlt + TAKEOFF_ALT
    if liftingOff then
        alt = math.min(minAlt + TAKEOFF_ALT, alt + CLIMB_RATE * 1.2 * dt)
    elseif up then
        alt = alt + CLIMB_RATE * dt
    elseif down then
        alt = alt - CLIMB_RATE * dt
    end
    alt = math.max(minAlt, math.min(math.max(DBL.MAX_ALT + saddle, roofAlt), alt))
    -- montée automatique (plus rapide que la descente : on ne peut pas descendre dans un toit)
    local autoClimb = alt < roofAlt - 0.01
    if autoClimb then
        alt = math.min(roofAlt, alt + AUTO_CLIMB * dt)
        Ride.roofLogAt = Ride.roofLogAt or 0
        if getTimestampMs() >= Ride.roofLogAt then
            Ride.roofLogAt = getTimestampMs() + 2000
            DBL.log(string.format("roof ahead or below: feet must clear level %d, climbing from z=%.2f",
                math.max(hardFeet or 0, aheadFeet or 0), d.z))
        end
    end
    local grounded = not overRoof and alt <= minAlt + 0.02

    -- vitesse (avec inertie)
    local speed = SPEED * DBL.sandbox("FlightSpeed", 1.0)
    if isKeyDown(core:getKey("Run")) or isKeyDown(core:getKey("Sprint")) then speed = speed * RUN_BOOST end
    local tvx, tvy = 0, 0
    if moving and not grounded then tvx, tvy = ix * speed, iy * speed end
    if hardFeet and alt < hardFeet + saddle - 0.05 then tvx, tvy = tvx * 0.3, tvy * 0.3 end   -- freine en montant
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
    elseif up or autoClimb or (moving and alt < minAlt + TAKEOFF_ALT) then Ride.flapRate = 1.8
    elseif down then Ride.flapRate = 0.0
    elseif v > speed * 0.9 then Ride.flapRate = 1.4
    else Ride.flapRate = 1.0 end

    -- animation du dragon : au sol, décollage, atterrissage (près du sol en descendant), plané, vol
    if grounded then Ride.motion = "ground"
    elseif liftingOff then Ride.motion = "takeoff"
    elseif down and not overRoof and alt < minAlt + DBL.World.LIFT then Ride.motion = "land"
    elseif down then Ride.motion = "glide"
    else Ride.motion = "fly" end

    -- image du dragon choisie, cavalier posé sur sa selle et tourné comme lui
    seat(player, d, dt)
    if player:isSneaking() then player:setSneaking(false) end
    Ride.sitCheck = (Ride.sitCheck or 0) + dt
    if Ride.sitCheck > 0.5 then
        Ride.sitCheck = 0
        -- test en jeu : le cavalier s'est-il relevé en vol ? (journal limité)
        if not player:isSitOnGround() then
            Ride.stoodUp = (Ride.stoodUp or 0) + 1
            if Ride.stoodUp == 1 or Ride.stoodUp % 20 == 0 then
                DBL.log(string.format("rider was standing: sat down again (x%d)", Ride.stoodUp))
            end
        end
        lockControls(player, true)
        sit(player)
        -- test en jeu : le jeu voit-il le cavalier dans un bâtiment ? (journal limité)
        local rsq = player:getCurrentSquare()
        if rsq and rsq:getRoom() ~= nil then
            Ride.inRoom = (Ride.inRoom or 0) + 1
            if Ride.inRoom == 1 or Ride.inRoom % 20 == 0 then
                DBL.log(string.format("rider square is inside a building at %d,%d z=%d (x%d)",
                    rsq:getX(), rsq:getY(), rsq:getZ(), Ride.inRoom))
            end
        end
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
    Ride.motion = Ride.isGrounded(d) and "ground" or "fly"
    player:setNoClip(true, true)
    lockControls(player, true)
    seat(player, d, 0)
    setRidingPose(player, true)
    sit(player)
    DBL.log(string.format("ride resumed on dragon #%d at z=%.2f", d.id, d.z))
end

-- Avant la mise à jour du personnage : on le remet sur la selle (la chute calculée par le jeu part de là).
local function pin(player)
    if not Ride.dragonId or player:getPlayerNum() ~= 0 then return end
    local d = Ride.getDragon()
    if d then
        local s = Ride.seat or d
        hold(player, s.x, s.y, s.z)
    end
end

-- Après la mise à jour de tous les personnages, juste avant l'affichage : vol, puis position finale.
local function onTick()
    if Ride.burnQueue and #Ride.burnQueue > 0 then
        local ok, err = pcall(Ride.processBurns)
        if not ok then Ride.burnQueue = nil; DBL.log("burn error: " .. tostring(err)) end
    end
    if Ride.dragonId then
        Ride.update(getSpecificPlayer(0))
    elseif Ride.poseClearAt and getTimestampMs() >= Ride.poseClearAt then
        Ride.poseClearAt = nil
        local player = getSpecificPlayer(0)
        if player then setRidingPose(player, false) end
    end
end

Events.OnPlayerUpdate.Add(pin)
Events.OnTick.Add(onTick)
Events.OnPlayerDeath.Add(function(player)
    if Ride.dragonId and player:getPlayerNum() == 0 then
        Ride.abort(nil, "rider died")
        player:clearVariable("DBL_Riding")
    end
end)
