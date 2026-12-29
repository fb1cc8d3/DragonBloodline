-- Dragon Bloodline : la vie des dragons non montés (fichier partagé).
--
-- Cette simulation tourne là où sont les vrais dragons : en solo sur la machine du joueur (comme en 0.2),
-- en multijoueur sur le serveur seulement. server/DragonBloodline/DBL_Server.lua la fait avancer à chaque
-- tic (Server.onTick). Elle ne joue aucun son, n'affiche aucun texte et ne dessine rien : le serveur n'a
-- ni haut-parleurs ni écran. Elle annonce ce qui se passe par Sim.listener (des « événements » : un
-- rugissement, une attaque...), que DBL_Server.lua envoie aux joueurs ; leur jeu les joue
-- (client/DragonBloodline/DBL_NetClient.lua).
--
-- États d'un dragon (d.state) :
--   away     : loin, hors de la carte visible ; revient survoler la région à d.returnAt (heure de jeu)
--   pass     : survole la région en ligne droite (de d.x, d.y vers d.ex, d.ey), à 11-15 m de haut
--   dive     : pique sur un personnage repéré (pas de la lignée, dehors)
--   climb    : remonte après une attaque
--   called   : vient vers le dragonnier qui l'a appelé, puis se pose près de lui
--   landing  : descend se poser (repos en chemin, appel, ou cavalier parti avec un passager à bord)
--   landed   : posé au sol ; repart à d.restUntil
--   takeoff  : décolle
--   mounted  : monté (piloté par le jeu de son cavalier, DBL_Ride.lua ; pas simulé ici)
--
-- Ton dragon (0.4, DBL_Dragon.lua) : un dragon de dragonnier (d.owner) ne disparaît plus. Quand il repart, il
-- rentre à son nid (état « away », position du nid gardée) et n'en bouge plus jusqu'au prochain appel de son
-- propriétaire. Seul son propriétaire le monte ; les dragons sauvages ne se montent plus.
--
-- Plusieurs joueurs : pour chaque dragon, le « joueur » est celui en ligne le plus proche et vivant (sauf
-- le dragonnier qui l'a appelé, pour un dragon appelé, et la victime choisie, pendant un piqué). Un passage
-- commence au-dessus d'un joueur tiré au hasard. En solo, c'est toujours le joueur.
--
-- « Si le dragon te croise, il peut t'attaquer » : à chaque passage, la première fois qu'un dragon
-- voit un personnage à découvert à moins de 30 cases, il tente sa chance (option « chance d'attaque »).
-- Se mettre à l'abri dans un bâtiment ou un véhicule fait renoncer le dragon.
--
-- Le serveur n'a les cases de la carte qu'autour des joueurs : DBL.floorZ, findLandingSpot et isExposed
-- acceptent une case absente (nil).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Needs"

local DBL = DragonBloodline
DBL.Sim = DBL.Sim or {}
local Sim = DBL.Sim
local Skill = DBL.Skill
local Dragon = DBL.Dragon
local Needs = DBL.Needs

local CRUISE = 6.5          -- vitesse de croisière (cases par seconde)
local DIVE_SPEED = 11.0
local CALL_SPEED = 9.0
local PASS_RADIUS = 90      -- un passage commence et finit à 90 cases du joueur
local DETECT = 30           -- distance à laquelle un dragon repère quelqu'un
local STRIKE_DIST = 1.8
local REST_CHANCE = 25      -- % de chances qu'un dragon de passage se pose un moment
local WAKE_DIST = 6         -- un dragon posé attaque qui s'approche à moins de 6 cases (sauf lignée)
local CALLED_WAIT_H = 2.0   -- un dragon appelé attend 2 heures de jeu qu'on le monte
Sim.CALLED_WAIT_S = 60      -- (0.10.28) et au moins 60 s réelles, posé : 2 heures ne durent que 5 s avec un jour d'une minute
local SOFT_DESCENT = 1.5    -- étages par seconde au plus quand le dragon se pose avec un passager seul
-- 0.10.16 : et 12 cases par seconde au plus à l'horizontale quand il va se poser plus loin (sur la rive) : un joueur porté
-- ne doit pas dépasser 15 cases/s (anti-triche de vitesse du serveur : 20 ; docs/recherche/06 § 4.3). À la vitesse
-- d'un appel avec un lien fort (18), le serveur comptait « speed=20.8 > limit=20 » pour le passager (banc, 2026-12-21).
local PASSENGER_SPEED = 12.0
local MOUNT_DIST = 4.5      -- on monte sur un dragon (ou derrière le dragonnier) à 4,5 cases au plus
local LURE_FROM = 60        -- (0.9.0) un sauvage attiré par un sifflet arrive de 60 cases (≈ 5,5 s de piqué)

Sim.MOUNT_DIST = MOUNT_DIST

-- Qui écoute la simulation (DBL_Server.lua). Toutes ses fonctions sont facultatives :
--   event(d, e, x, y, z, target) : un son ou un texte à faire jouer chez les joueurs proches
--   strike(d, player, kind, hits) : le dragon vient de blesser ce joueur (kind = "claw" ou "fire")
--   changed(d) : l'état du dragon a changé (à envoyer tout de suite aux joueurs)
--   removed(d) : le dragon n'existe plus
--   tookOff(d) : (0.9.0) un dragon posé repart calmement (pas réveillé) ; le serveur y pose parfois une trace
Sim.listener = Sim.listener or {}

local function emit(d, e, x, y, z, target)
    local L = Sim.listener
    if L.event then L.event(d, e, x, y, z, target) end
end

local function cruiseAlt()
    return ZombRandFloat(4.5, 6.0)
end

-- ---------------------------------------------------------------- déplacements
-- Tourne progressivement le cap du dragon vers (tx, ty) et avance. Renvoie la distance restante.
function Sim.steer(d, tx, ty, speed, turn, dt)
    local dx, dy = tx - d.x, ty - d.y
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 0.01 then return 0 end
    local nx, ny = dx / dist, dy / dist
    -- 0.10.6 : cible derrière lui. Le mélange de deux caps presque opposés ne tourne presque pas, et pas du tout s'ils
    -- sont exactement opposés : un piqué sur un joueur pile derrière le dragon filait tout droit 15 s (vu en jeu en
    -- solo, 42.23.0). Il vire d'abord à gauche, jusqu'à ce que la cible ne soit plus derrière.
    if d.hx * nx + d.hy * ny < -0.95 then nx, ny = -d.hy, d.hx end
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
local steer = Sim.steer

function Sim.forward(d, speed, dt)
    d.x = d.x + d.hx * speed * dt
    d.y = d.y + d.hy * speed * dt
end
local forward = Sim.forward

function Sim.setState(d, state)
    local changed = d.state ~= state
    if changed then
        DBL.log("dragon #" .. d.id .. " " .. tostring(d.state) .. " -> " .. state
            .. string.format(" at %.0f,%.0f z=%.1f", d.x, d.y, d.z))
    end
    d.state = state
    d.t = 0
    if changed and Sim.listener.changed then Sim.listener.changed(d) end
end
local setState = Sim.setState

function Sim.removeDragon(d)
    DBL.removeDragon(d)
    if Sim.listener.removed then Sim.listener.removed(d) end
end

-- Part au loin et reviendra plus tard (option « heures entre deux passages »).
-- Ton dragon (d.owner) rentre à son nid et y reste jusqu'au prochain appel ; un dragon de la famille sans
-- propriétaire (partie 0.3) repart chez lui et disparaît, comme en 0.3, sauf s'il attend le compte qui le
-- montait (d.legacyRider, multijoueur : DBL_Server.lua, Server.startCleanup) : il reste là où il est.
local function goAway(d)
    if d.owner ~= nil or d.legacyRider ~= nil then
        Sim.sendHome(d)
        return
    end
    if not d.wild then
        Sim.removeDragon(d)    -- un dragon de la famille repart chez lui
        return
    end
    local h = DBL.sandbox("PassHours", 4.0)
    d.returnAt = DBL.hours() + h * ZombRandFloat(0.6, 1.4)
    setState(d, "away")
end

-- Ton dragon rentre à son nid, tout de suite (il part, ou il s'enfuit blessé, 0.5 : DBL_Server.lua).
function Sim.sendHome(d)
    d.x, d.y = d.homeX or d.x, d.homeY or d.y
    d.z, d.ground = 0, 0
    d.called, d.caller, d.callern, d.lx, d.ly = false, nil, nil, nil, nil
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
    d.tgt, d.tgtn = nil, nil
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
function Sim.findLandingSpot(x, y, z, hx, hy, radii)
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

-- ---------------------------------------------------------------- toits sous le dragon et devant lui
-- Étage où doivent passer les pieds d'un dragon en (x, y) qui vole à la vitesse (vx, vy), au-dessus de son sol
-- `ground` : un au-dessus du plus haut étage occupé (toit, mur d'étage) sous lui et sur la route de la prochaine
-- seconde, ou nil. Même idée que Ride.clearance chez le cavalier ; le serveur s'en sert pour permettre de monter
-- au-dessus des toits plus haut que le palier de la compétence.
function Sim.feetNeeded(x, y, vx, vy, ground)
    local function feetAt(px, py)
        local top = DBL.occupiedTop(px, py, (ground or 0) + 1, DBL.SCAN_TOP)
        return top and (top + 1) or nil
    end
    local best = feetAt(x, y)
    local v = math.sqrt(vx * vx + vy * vy)
    if v > 0.5 then
        local ux, uy = vx / v, vy / v
        for _, dist in ipairs({ 1.5, 3.0, 3.0 + v * 0.45, 3.0 + v * 0.9 }) do
            local f = feetAt(x + ux * dist, y + uy * dist)
            if f and (best == nil or f > best) then best = f end
        end
    end
    return best
end

-- 0.10.21 : un dragon qui vole seul (passage d'un sauvage, appel, piqué, remontée, décollage, pose) passe lui aussi
-- au-dessus des toits. Avant, il volait à son altitude de croisière (4,5 à 6 étages) à travers tout bâtiment plus haut
-- (essai du 2026-12-22, 42.23.0, solo : un sauvage à z 5 au-dessus du parking de Louisville, toit à l'étage 9, son
-- modèle dans le bâtiment). Étages où doivent passer ses pieds, comme Ride.clearance : sous lui et à 1,5 case devant
-- (hard), puis sur la route de la prochaine seconde (ahead) ; pas au-delà de reach cases (sa cible : une case où se
-- poser, un piqué), pour que le bâtiment derrière sa cible ne l'empêche pas d'y descendre. Chaque valeur : étage, ou nil.
local CLEAR_EVERY = 0.25        -- secondes entre deux recherches (11 cases/s au plus : 2,75 cases)
local CLIMB_OVER = 5.0          -- étages par seconde (la montée automatique du dragon monté)
local FLYING = { pass = true, dive = true, climb = true, called = true, landing = true, takeoff = true }
function Sim.feetAhead(d, speed, reach)
    local function feetAt(px, py)
        local top = DBL.occupiedTop(px, py, 1, DBL.SCAN_TOP)
        return top and (top + 1) or nil
    end
    local function maxOf(a, b) if a == nil then return b elseif b == nil then return a end return math.max(a, b) end
    local hard, ahead = feetAt(d.x, d.y), nil
    for i, dist in ipairs({ 1.5, 3.0, 3.0 + speed * 0.45, 3.0 + speed * 0.9 }) do
        if reach and dist > reach then break end
        local f = feetAt(d.x + (d.hx or 0) * dist, d.y + (d.hy or 0) * dist)
        if i == 1 then hard = maxOf(hard, f) else ahead = maxOf(ahead, f) end
    end
    return hard, ahead
end

-- Après le pas de la simulation (x0, y0, z0 : où il était) : il monte au-dessus des toits trouvés (5 étages/s), sur
-- place tant qu'un toit est déjà sous lui ou tout près ; jamais au-dessus de l'étage 31 (DBL.skyCap).
function Sim.overRoofs(d, dt, x0, y0, z0, player)
    local reach = nil
    if d.state == "dive" and player then
        reach = DBL.dist2(d.x, d.y, player:getX(), player:getY())
    elseif (d.state == "called" or d.state == "landing") and d.lx then
        reach = DBL.dist2(d.x, d.y, d.lx, d.ly)
    end
    if d.state == "landing" and reach and reach < 2 then return end     -- au-dessus de sa case : il descend dessus
    d.clrT = (d.clrT or 0) - dt
    if d.clrT <= 0 then
        d.clrT = CLEAR_EVERY
        local v = dt > 0 and DBL.dist2(x0, y0, d.x, d.y) / dt or 0
        d.clrHard, d.clrAhead = Sim.feetAhead(d, v, reach)
    end
    local need = math.max(d.clrHard or -1, d.clrAhead or -1)
    if need < 0 then return end
    local saddle = DBL.saddleLevels(d)
    local needZ = DBL.skyCap(need + saddle)
    if d.z < needZ then
        d.z = math.min(needZ, math.max(d.z, z0) + CLIMB_OVER * dt)
        if d.clrHard and d.z < DBL.skyCap(d.clrHard + saddle) - 0.05 then d.x, d.y = x0, y0 end
    end
end

-- ---------------------------------------------------------------- sièges
-- Le dragon sur lequel ce joueur est assis (cavalier ou passager), parmi les vrais dragons, ou nil.
function Sim.seatedOn(player)
    return DBL.seatOf(DBL.netId(player), DBL.dragons())
end

-- Le dragon est-il posé (selle à hauteur du sol) ? tol : marge en étages.
function Sim.isGrounded(d, tol)
    return d ~= nil and d.z <= (d.ground or 0) + DBL.saddleLevels(d) + (tol or 0.02)
end

-- Ce dragon est-il celui de ce joueur ? Sur le serveur et en solo : son propriétaire (d.owner) est le compte du
-- joueur. Chez un joueur en multijoueur : c'est le dragon que le serveur lui a décrit (« dst », NetClient.mine).
function Sim.isOwner(player, d)
    if not d or not player then return false end
    if DBL.mode() == "client" then
        local m = DBL.NetClient and DBL.NetClient.mine
        return m ~= nil and m.id == d.id
    end
    return d.owner ~= nil and d.owner == DBL.account(player)
end

-- Le cavalier de ce dragon peut-il emmener un passager ? (palier 4 de sa compétence ; 0.5 : et lien >= 60 avec
-- son dragon) Sur le serveur et en solo : son vrai niveau et le vrai lien ; chez un joueur : ce que le serveur
-- envoie avec l'état du dragon (champ cp ; cr : la raison d'un refus). Renvoie ok, clé du message d'un refus.
function Sim.passengerAllowed(d)
    if not d or d.r == nil then return false, "IGUI_DBL_NoRider" end
    if DBL.mode() == "client" then
        if d.cp == false then return false, (type(d.cr) == "string" and d.cr) or "IGUI_DBL_NoPassengerYet" end
        return true, nil
    end
    if not Skill.canCarry(Skill.tier(DBL.playerByNetId(d.r))) then return false, "IGUI_DBL_NoPassengerYet" end
    if not Needs.passengerOK(d) then return false, "IGUI_DBL_NoPassengerBond" end
    return true, nil
end

-- Vitesse d'un dragon qui répond à l'appel (0.5 : lien >= 80 × 2, stress > 60 × 0,5, DBL_Needs.lua).
function Sim.callSpeed(d)
    return CALL_SPEED * Needs.callSpeedMult(d)
end

-- 0.10.25 : sous une voile de Knox Parachute encore ouverte ? Monter en selle avant de toucher le sol la gardait
-- ouverte pendant tout le vol : ce mod ne la ferme qu'au ras du sol.
local function underCanopy(player)
    return KnoxParachute ~= nil and KnoxParachute.wearsOpen ~= nil and KnoxParachute.wearsOpen(player) == true
end
Sim.underCanopy = underCanopy

-- 0.10.26 : à cheval (Horse Mod) ? Ce mod pose la variable chez le joueur et sur le serveur, et tient lui aussi son
-- cavalier image par image : les deux selles se disputaient le personnage. Fausse sans lui.
function Sim.onHorse(player)
    return player:getVariableBoolean("HorseRiding")
end

-- Peut-on monter ce dragon (siège du dragonnier) ? Renvoie ok, clé du message d'erreur.
-- slack : marge de distance en cases (sur le serveur en multijoueur, la position du joueur a un peu de retard).
function Sim.canMount(player, d, slack)
    if not d or d.state ~= "landed" then return false, "IGUI_DBL_NotLanded" end
    if not DBL.isRider(player) then return false, "IGUI_DBL_NotBloodline" end
    if not Sim.isOwner(player, d) then
        return false, d.wild and "IGUI_DBL_WildNoMount" or "IGUI_DBL_NotYourDragon"
    end
    if player:getVehicle() then return false, "IGUI_DBL_InVehicle" end
    -- 0.10.26 : en traînant un corps, le jeu n'accepte pas la pose de selle : le vol se faisait debout, penché sur le corps
    if player:isDraggingCorpse() then return false, "IGUI_CantDoWhileDragging" end      -- texte du jeu
    if Sim.onHorse(player) then return false, "IGUI_DBL_OnHorse" end
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > MOUNT_DIST + (slack or 0) then return false, "IGUI_DBL_TooFar" end
    if math.abs(math.floor(player:getZ()) - (d.ground or 0)) > 0 or underCanopy(player) then
        return false, "IGUI_DBL_TooFar"
    end
    -- 0.5 : trop nerveux (stress > 80), il ne se laisse pas monter pendant 10 minutes de jeu
    if Needs.isNervous(Dragon.info(d) or d) then return false, "IGUI_DBL_TooNervous" end
    return true, nil
end

-- Peut-on monter derrière le dragonnier (siège du passager, n'importe quel joueur) ? ok, clé du message.
function Sim.canBoard(player, d, slack)
    if not d or d.state ~= "mounted" or d.r == nil then return false, "IGUI_DBL_NoRider" end
    if d.r == DBL.netId(player) then return false, "IGUI_DBL_NoRider" end
    if d.p ~= nil then return false, "IGUI_DBL_SeatTaken" end
    local allowed, why = Sim.passengerAllowed(d)
    if not allowed then return false, why end
    if not Sim.isGrounded(d, 0.05) then return false, "IGUI_DBL_NotLanded" end
    if player:getVehicle() then return false, "IGUI_DBL_InVehicle" end
    if player:isDraggingCorpse() then return false, "IGUI_CantDoWhileDragging" end      -- (0.10.26) comme devant
    if Sim.onHorse(player) then return false, "IGUI_DBL_OnHorse" end                    -- (0.10.26) comme devant
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > MOUNT_DIST + (slack or 0) then return false, "IGUI_DBL_TooFar" end
    if math.abs(math.floor(player:getZ()) - (d.ground or 0)) > 0 or underCanopy(player) then
        return false, "IGUI_DBL_TooFar"
    end
    return true, nil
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

-- Un sauvage peut-il s'en prendre à ce joueur ? À découvert, et ni invisible ni fantôme (0.10.26 : les zombies du jeu
-- ignorent un administrateur invisible, un dragon l'attaquait).
local function isPrey(player)
    return DBL.isExposed(player) and not player:isInvisible() and not player:isGhostMode()
end

-- Le dragon frappe : griffes (55 %) ou souffle de feu (45 %). Les griffes du dragon ne transmettent
-- pas l'infection des zombies. Les blessures sont posées ici, là où tourne la simulation : en multijoueur
-- c'est le serveur qui décide des blessures (il renvoie tout le corps du joueur toutes les 2 s, recherche
-- 07 § 3.1). Le renversement, le texte et le jet de flammes se font chez la victime (message « struck »).
function Sim.strike(d, player)
    local mult = DBL.sandbox("AttackDamage", 1.0)
    local kind, hits = nil, {}
    if ZombRand(100) < 55 then
        kind = "claw"
        for _ = 1, ZombRand(1, 3) do
            local part, name = randomPart(player, CLAW_PARTS)
            if part and mult > 0 then
                part:AddDamage(14 * mult)
                if ZombRand(100) < 45 then part:setCut(true, true) else part:setScratched(true, true) end
                table.insert(hits, name)
            end
        end
        DBL.log("dragon #" .. d.id .. " CLAWS player: " .. table.concat(hits, ", "))
    else
        kind = "fire"
        for _ = 1, ZombRand(1, 4) do
            local part, name = randomPart(player, FIRE_PARTS)
            if part and mult > 0 then
                part:setBurned()
                part:AddDamage(9 * mult)
                table.insert(hits, name)
            end
        end
        DBL.log("dragon #" .. d.id .. " FIRE on player: " .. table.concat(hits, ", "))
    end
    d.lastAttack = DBL.hours()
    if Sim.listener.strike then Sim.listener.strike(d, player, kind, hits) end
end

local function startDive(d, player)
    d.target = true
    d.tgt = DBL.netId(player)           -- la victime choisie (le dragon ne change pas de cible en route)
    d.tgtn = DBL.userName(player)       -- 0.10.5 : et son compte (un nouveau venu peut reprendre le numéro)
    emit(d, "dive", d.x, d.y, 0, player) -- rugissement chez tous, « Un dragon fond sur toi ! » chez la victime
    setState(d, "dive")
end

-- (0.9.0) Un survivant qui n'a jamais été présenté siffle dans un sifflet du Creux (DBL_Server.lua, H.whistle) : un
-- sauvage libre (au loin, ou de passage) vient droit sur lui et pique. Un sauvage de passage à moins de 100 cases part
-- de là où il est ; sinon il arrive de 60 cases, d'une direction au hasard. Renvoie le dragon, ou nil.
function Sim.lure(player)
    local pick = nil
    for _, d in ipairs(DBL.dragons()) do
        if d.wild and (d.state == "away" or d.state == "pass") then
            pick = d
            break
        end
    end
    if not pick then return nil end
    local px, py = player:getX(), player:getY()
    if pick.state ~= "pass" or DBL.dist2(px, py, pick.x, pick.y) > 100 then
        local a = ZombRandFloat(0, 2 * math.pi)
        pick.x, pick.y = px + math.cos(a) * LURE_FROM, py + math.sin(a) * LURE_FROM
        pick.hx, pick.hy = -math.cos(a), -math.sin(a)
        pick.ground = 0
        pick.z = cruiseAlt()
        pick.cruise = pick.z
    end
    pick.rolled = true
    pick.rest = false
    startDive(pick, player)
    DBL.log(string.format("lure: wild dragon #%d dives on a whistler from %.0f tiles", pick.id, DBL.dist2(px, py, pick.x, pick.y)))
    return pick
end

-- ---------------------------------------------------------------- appel d'un dragon par un dragonnier
-- Le dragonnier appelle SON dragon (d, celui de son compte, DBL_Server.lua le crée au besoin). Renvoie true si
-- le dragon arrive, false s'il est déjà là (posé, appelé, en train de se poser à moins de 60 cases) ou monté.
-- Au nid ou très loin, il part au plus de 100 cases du dragonnier (Dragon.CALL_MAX : le trajet dure ≈ 11 s).
-- 0.10.24 : un deuxième résultat, la clé du message quand ce n'est pas « déjà là ».
-- 0.10.24 : posé à un autre étage que le sol sous le dragonnier (sur un toit, lui dans la rue) : il ne pouvait ni le monter
-- (« Approche-toi du dragon ») ni le rappeler (« Un dragon est déjà là »), pendant 2 h de jeu.
function Sim.otherLevel(player, d)
    return d.state == "landed" and (d.ground or 0) ~= DBL.floorZ(player:getX(), player:getY(), player:getZ(), true)
end

function Sim.call(player, d)
    if not d then return false end
    local px, py = player:getX(), player:getY()
    if d.state == "mounted" then return false end
    -- 0.10.24 : son cavalier parti ou mort, il pose d'abord son passager (Sim.landWithPassenger). Rappelé pendant cette
    -- descente par le cavalier revenu, il l'emportait (relecture du 2026-12-26, banc : 1 031 cases d'un coup).
    if d.p ~= nil then return false, "IGUI_DBL_DropsPassenger" end
    if d.state == "landed" or d.state == "called" or d.state == "landing" then
        local dist = DBL.dist2(px, py, d.x, d.y)
        -- 0.10.16 : sauf un dragon posé sur l'eau, que son dragonnier, mené à la rive, ne peut plus rejoindre à pied
        -- (relecture du 2026-12-21 : il attendait là 2 h de jeu, appel refusé)
        local onWater = d.state == "landed" and (d.ground or 0) <= 0 and Sim.isWater(d.x, d.y)
        local otherLevel = Sim.otherLevel(player, d)
        if dist < 60 and not onWater and not otherLevel then
            DBL.log("call: dragon #" .. d.id .. " already " .. d.state)
            return false
        end
    end
    local from = DBL.dist2(px, py, d.x, d.y)
    if d.state == "away" or from > Dragon.CALL_MAX then
        -- du nid (ou de très loin) : il arrive par la direction de son nid, à 100 cases au plus
        local hx, hy = d.x - px, d.y - py
        local l = math.sqrt(hx * hx + hy * hy)
        if l < 1 then
            local a = ZombRandFloat(0, 2 * math.pi)
            hx, hy, l = math.cos(a), math.sin(a), 1
        end
        local k = math.min(Dragon.CALL_MAX, l) / l
        d.x, d.y = px + hx * k, py + hy * k
        d.hx, d.hy = -hx / l, -hy / l
        if d.state == "away" or d.state == "landed" then
            d.ground = 0
            d.z = cruiseAlt()
        end
    end
    d.cruise = math.max(d.z, 4.5)
    d.rest = false
    d.rolled = true
    d.lx, d.ly = nil, nil
    d.caller = DBL.netId(player)
    d.callern = DBL.userName(player)    -- 0.10.5 : et son compte (un nouveau venu peut reprendre le numéro)
    setState(d, "called")
    d.t = 2                         -- un endroit cherché tout de suite, puis une fois par seconde
    DBL.log(string.format("call: dragon #%d comes from %.0f tiles", d.id, DBL.dist2(px, py, d.x, d.y)))
    return true
end

-- 0.10.24 : où poser un dragon appelé. Près du dragonnier, à l'étage du sol sous lui (DBL.floorZ), pas à l'étage où il
-- est : appelé pendant une descente en parachute, le dragon se « posait » en plein ciel à cet étage (banc : z 7,76, le
-- sol à 0). Le dragonnier entré dans un bâtiment entre-temps : le dragon garde l'endroit déjà choisi dehors, ou un
-- endroit du rez-de-chaussée dehors plus près s'il est loin ; il se posait à l'étage de la maison, dans la chambre, et
-- ne pouvait plus être monté ni rappelé (vu en jeu le 2026-12-26, 42.23.0, solo). Rend x, y, étage, ou nil : rien où
-- se poser pour l'instant (Sim.update cherche encore, une fois par seconde).
Sim.CALL_RADII = { 3, 4, 2, 5 }
Sim.CALL_WIDE = { 3, 4, 2, 5, 8, 12, 16 }
Sim.CALL_KEEP = 30              -- cases ; dragonnier à l'abri plus loin que cela de l'endroit choisi : on en cherche un autre
function Sim.callSpot(player, d)
    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local fx, fy = player:getForwardDirection():getX(), player:getForwardDirection():getY()
    local sq = player:getCurrentSquare()
    -- en voiture aussi (DBL.isExposed dit non) : le dragon suit la voiture, comme avant
    local outside = sq ~= nil and sq:isOutside() and sq:getBuilding() == nil
    if not outside then
        if d.lx and DBL.dist2(px, py, d.lx, d.ly) <= Sim.CALL_KEEP then return d.lx, d.ly, d.ground end
        return Sim.findLandingSpot(px, py, 0, fx, fy, Sim.CALL_WIDE)
    end
    local g = DBL.floorZ(px, py, pz, true)
    local tx, ty = Sim.findLandingSpot(px, py, g, fx, fy, Sim.CALL_RADII)
    if tx then return tx, ty, g end
    if pz <= g + 0.3 then
        -- rien de dégagé autour (forêt dense, toit étroit) : à ses pieds, là où il tient debout
        if not (g <= 0 and Sim.isWater(px, py)) then return px, py, g end
    end
    tx, ty = Sim.findLandingSpot(px, py, 0, fx, fy, Sim.CALL_WIDE)
    if not tx and Sim.isWater(px, py) then tx, ty = Sim.nearestDry(px, py, Sim.SHORE_RADIUS) end
    if tx then return tx, ty, 0 end
    return nil
end

-- 0.10.15 : où poser un passager, qui n'a pas forcément de dragon à appeler pour redescendre. Le sol trouvé par
-- floorZ au-dessus de l'étage 0 est un toit plat (ou un étage) : il y restait coincé, sans escalier (essai du
-- 2026-12-21 sur un serveur dédié, cavalier parti au-dessus d'un toit plat). On cherche d'abord une case au sol,
-- dehors et dégagée, à 16 cases au plus ; le toit seulement si rien n'est dégagé. Rend x, y, étage.
Sim.PASSENGER_RADII = { 4, 8, 12, 16 }
function Sim.passengerGround(x, y, z, hx, hy)
    local g = DBL.floorZ(x, y, z, true)     -- 0.10.18 : le toit d'une tour au-dessus de l'étage 7 aussi (relecture)
    if g <= 0 then return x, y, g end
    local tx, ty, tz = Sim.findLandingSpot(x, y, 0, hx or 1, hy or 0, Sim.PASSENGER_RADII)
    if tx then return tx, ty, tz end
    return x, y, g
end

-- 0.10.16 : jamais laissé sur l'eau. Un personnage posé au milieu d'un lac ou d'une rivière ne peut plus bouger : le
-- jeu voit une collision vers chaque case d'eau voisine (IsoGridSquare.testCollideAdjacent vrai dans les quatre
-- directions) et ne trouve aucun chemin, même vers la rive (essai du 2026-12-21, 42.23.0, serveur dédié : passager
-- libéré au milieu de l'Ohio, au nord de West Point, après la coupure du cavalier). Une case d'eau n'est pas « libre »
-- (isFree faux) : findLandingSpot ne la choisit jamais, mais floorZ rend 0 au-dessus de l'eau.
Sim.SHORE_RADIUS = 45           -- cases ; le jeu d'un joueur n'a la carte que sur 46 cases environ autour de lui
Sim.SHORE_FAR = 100             -- 0.10.16 : sur le serveur, qui a les cases à plus de 100 cases autour de chaque joueur

-- La case (x, y) de l'étage 0 est-elle de l'eau ? (faux si la carte n'y est pas chargée)
-- 0.10.36 : un ponton, un plancher bâti sur l'eau, est pour le jeu de l'eau ET un sol (hasFloorOverWater) : on y marche, ce n'est
-- pas de l'eau (essai du 2026-12-28 : objet lâché à ses pieds parti à 14 cases). Un rocher seul au milieu de l'eau a la même marque,
-- mais aucune case à côté où aller : on y serait coincé, il compte comme de l'eau.
function Sim.isWater(x, y)
    local cell, fx, fy = getCell(), math.floor(x), math.floor(y)
    local sq = cell and cell:getGridSquare(fx, fy, 0)
    if sq == nil then return false end
    local ok, w = pcall(function() return sq:has(IsoFlagType.water) end)
    if not (ok and w == true) then return false end
    if not sq:hasFloorOverWater() then return true end
    for i = 0, 3 do
        local near = cell:getGridSquare(fx + (i == 0 and 1 or i == 1 and -1 or 0), fy + (i == 2 and 1 or i == 3 and -1 or 0), 0)
        if near and near:TreatAsSolidFloor() and (near:hasFloorOverWater() or not near:has(IsoFlagType.water)) then return false end
    end
    return true
end

-- Une case sèche où poser quelqu'un : dehors, hors bâtiment, un sol, rien qui gêne, pas d'eau.
-- 0.10.18 : isFree d'abord, faux sur l'eau : une case d'eau ne coûte plus que deux appels au jeu au lieu de cinq (au
-- milieu de l'Ohio, une recherche à 100 cases coûtait 71 ms au serveur dédié, et 13,5 ms à 45 cases au jeu en solo :
-- mesuré le 2026-12-22).
local function dryOutdoor(sq)
    if sq == nil or not sq:isFree(false) or not sq:isOutside() or sq:getBuilding() ~= nil or not sq:TreatAsSolidFloor() then
        return false
    end
    local ok, w = pcall(function() return sq:has(IsoFlagType.water) end)
    return not (ok and w == true)
end

-- La case sèche de l'étage 0 la plus proche de (x, y), à maxR cases au plus (anneaux carrés, la plus proche du
-- premier anneau qui en a une) : centre de la case, ou nil.
function Sim.nearestDry(x, y, maxR)
    local cell = getCell()
    if not cell then return nil end
    local cx, cy = math.floor(x), math.floor(y)
    local best, bestD = nil, nil
    local function try(dx, dy)
        local sq = cell:getGridSquare(cx + dx, cy + dy, 0)
        if dryOutdoor(sq) then
            local dd = dx * dx + dy * dy
            if bestD == nil or dd < bestD then best, bestD = sq, dd end
        end
    end
    for r = 1, maxR or Sim.SHORE_RADIUS do
        for i = -r, r do
            try(i, -r); try(i, r)
            if i > -r and i < r then try(-r, i); try(r, i) end
        end
        if best then return best:getX() + 0.5, best:getY() + 0.5 end
    end
    return nil
end

-- Où poser quelqu'un dont le sol trouvé est (x, y, z) : sur l'eau (étage 0), la rive la plus proche ; sinon là.
-- Rend x, y, étage.
function Sim.offWater(x, y, z)
    if (z or 0) > 0 or not Sim.isWater(x, y) then return x, y, z end
    local tx, ty = Sim.nearestDry(x, y, Sim.SHORE_RADIUS)
    if tx then return tx, ty, 0 end
    return x, y, z
end

-- 0.10.26 : où poser le corps d'un mort en selle : sur le sol sous lui, au sec si c'est de l'eau ; aucune rive en vue : au
-- dernier endroit sec survolé (fx, fy), s'il y en a un. Le même calcul chez le joueur (DBL_Ride.lua, layDead) et sur le
-- serveur (DBL_Server.lua, layBodies).
function Sim.bodySpot(x, y, z, fx, fy)
    local gz = DBL.floorZ(x, y, z, true)
    local tx, ty, tz = Sim.offWater(x, y, gz)
    if fx and tx == x and ty == y and (gz or 0) <= 0 and Sim.isWater(x, y) then return fx, fy, 0 end
    return tx, ty, tz
end

-- Le cavalier n'est plus là (parti, mort) et un passager est à bord : le dragon se pose doucement, à la
-- verticale si c'est possible (sinon à côté, sur une case dégagée), avant de libérer le passager.
-- Au-dessus d'un toit en pente, le sol trouvé par floorZ serait DANS le bâtiment : on cherche alors à côté ; au-dessus
-- d'un toit plat aussi (0.10.15, Sim.passengerGround), et au-dessus de l'eau (0.10.16, la rive la plus proche).
function Sim.landWithPassenger(d)
    local now = DBL.hours()
    local g = DBL.floorZ(d.x, d.y, d.z, true)   -- 0.10.18 : sur le toit plat d'une tour, pas un étage au-dessus (relecture)
    local top = DBL.occupiedTop(d.x, d.y, g + 1, math.floor(d.z))
    if top or g > 0 then
        local tx, ty, tz = Sim.findLandingSpot(d.x, d.y, 0, d.hx or 1, d.hy or 0, Sim.PASSENGER_RADII)
        if tx then
            d.lx, d.ly, d.ground = tx, ty, tz
        elseif top then
            d.lx, d.ly, d.ground = d.x, d.y, top + 1      -- rien de dégagé : sur le toit
        else
            d.lx, d.ly, d.ground = d.x, d.y, g            -- rien de dégagé : sur le toit plat
        end
    else
        -- 0.10.16 : au-dessus de l'eau, il va se poser sur la rive la plus proche, en volant (le passager ne pourrait
        -- pas bouger sur l'eau) ; rien de sec en vue : sur l'eau, et le jeu du passager le mène à la rive
        local tx, ty = nil, nil
        if Sim.isWater(d.x, d.y) then tx, ty = Sim.nearestDry(d.x, d.y, Sim.SHORE_FAR) end
        if tx then
            d.lx, d.ly, d.ground = tx, ty, 0
            DBL.log(string.format("dragon #%s lands with its passenger off the water, at %.1f,%.1f (%.1f tiles)",
                tostring(d.id), tx, ty, DBL.dist2(d.x, d.y, tx, ty)))
        else
            d.lx, d.ly, d.ground = d.x, d.y, g
        end
    end
    d.soft = true
    d.called = true                 -- posé, il n'attaque pas le passager qui descend
    d.restUntil, d.stay = now + 0.05, nil   -- puis repart (environ 3 minutes de jeu)
    setState(d, "landing")
end

-- Le dragon d attend qu'on le monte : appelé, ou son dragonnier vient d'en descendre (Server.standDown).
function Sim.waitForRider(d, now)
    d.restUntil = now + CALLED_WAIT_H
    d.stay = true
end

-- ---------------------------------------------------------------- mise à jour de chaque dragon
-- player : le joueur que ce dragon « regarde » (voir l'en-tête) ; now : heure de jeu.
local move
function Sim.update(d, dt, player, now)
    local x0, y0, z0, s0 = d.x, d.y, d.z, d.state
    move(d, dt, player, now)
    -- (0.10.21) même état qu'avant le pas : un début de passage part de loin, sans rien à freiner
    if FLYING[d.state] and d.state == s0 then Sim.overRoofs(d, dt, x0, y0, z0, player) end
end

move = function(d, dt, player, now)
    d.t = (d.t or 0) + dt
    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local hdist = DBL.dist2(d.x, d.y, px, py)
    local rider = DBL.isRider(player)
    local safe = rider and DBL.sandbox("RidersAreSafe", true)
    local mounted = Sim.seatedOn(player) ~= nil      -- le joueur est sur un dragon : on ne l'attaque pas

    if d.state == "away" then
        -- ton dragon reste au nid jusqu'au prochain appel ; un sauvage revient survoler la région
        if d.owner == nil and d.legacyRider == nil and now >= (d.returnAt or 0) then startPass(d, player) end
        return
    end

    if d.state == "pass" then
        steer(d, d.ex, d.ey, CRUISE, 0.5, dt)
        d.z = DBL.approach(d.z, d.cruise or 5, 1.0 * dt)
        -- repère quelqu'un ?
        if not d.rolled and hdist < DETECT and isPrey(player) and not mounted then
            d.rolled = true
            if safe then
                emit(d, "growl", d.x, d.y, 0, player)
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
            local tx, ty, tz = Sim.findLandingSpot(d.x + d.hx * 25, d.y + d.hy * 25, 0, d.hx, d.hy, { 0, 3, 6, 9 })
            if tx and DBL.dist2(tx, ty, px, py) > 10 then
                d.lx, d.ly, d.ground = tx, ty, tz
                d.restUntil, d.stay = now + ZombRandFloat(0.5, 1.5), nil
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
        if not isPrey(player) or mounted or (safe) then
            emit(d, "roar", d.x, d.y, 0, nil)
            DBL.log("dragon #" .. d.id .. " gives up: target sheltered")
            setState(d, "climb")
            return
        end
        local targetZ = pz + 0.9
        -- 0.10.26 : tout près, il vire plus serré. Réveillé à moins de 6 cases d'un joueur immobile, il tournait autour de lui
        -- (cercle de 3,7 cases, il frappe à 1,8) pendant 15 s, puis repartait sans l'avoir touché
        steer(d, px, py, DIVE_SPEED, hdist < WAKE_DIST and 6.0 or 3.0, dt)
        local eta = math.max(0.3, hdist / DIVE_SPEED)
        d.z = DBL.approach(d.z, targetZ, math.max(1.0, (d.z - targetZ) / eta) * dt)
        if hdist < STRIKE_DIST and math.abs(d.z - targetZ) < 1.0 then
            Sim.strike(d, player)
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
        -- 0.10.24 : et tant que le sol sous lui change d'étage (parachute au-dessus des toits) : Sim.callSpot
        -- 0.10.26 : une fois par seconde aussi quand il n'y a rien où se poser (parachute au-dessus d'un large fleuve) ;
        -- c'était à chaque image, jusqu'à 45 cases autour
        if d.t > 1 then
            d.t = 0
            if not d.lx or hdist > 15 or DBL.floorZ(px, py, pz, true) ~= d.ground then
                local tx, ty, tz = Sim.callSpot(player, d)
                if tx then d.lx, d.ly, d.ground = tx, ty, tz end
            end
        end
        if not d.lx then
            -- rien où se poser pour l'instant (en parachute au-dessus d'un toit en pente…) : il vient au-dessus de lui
            steer(d, px, py, Sim.callSpeed(d), 2.0, dt)
            d.z = DBL.approach(d.z, d.cruise or 5, 1.0 * dt)
            return
        end
        local rest = steer(d, d.lx, d.ly, Sim.callSpeed(d), 2.0, dt)
        if rest < 20 then
            setState(d, "landing")
            Sim.waitForRider(d, now)
            d.called = true
        else
            d.z = DBL.approach(d.z, d.cruise or 5, 1.0 * dt)
        end
        return
    end

    if d.state == "landing" then
        local v = math.max(2.5, math.min(Sim.callSpeed(d), DBL.dist2(d.x, d.y, d.lx, d.ly)))
        if d.soft then v = math.min(v, PASSENGER_SPEED) end
        local rest = steer(d, d.lx, d.ly, v, 3.0, dt)
        local groundZ = (d.ground or 0) + DBL.saddleLevels(d)
        local eta = math.max(0.4, rest / 6)
        if d.soft then eta = math.max(eta, (d.z - groundZ) / SOFT_DESCENT) end   -- passager à bord : en douceur
        d.z = DBL.approach(d.z, groundZ, math.max(0.6, (d.z - groundZ) / eta) * dt)
        if rest < 0.05 and math.abs(d.z - groundZ) < 0.02 then
            d.z = groundZ
            emit(d, "land", d.x, d.y, d.ground, nil)
            setState(d, "landed")
        elseif d.t > 25 then
            d.x, d.y, d.z = d.lx, d.ly, groundZ
            setState(d, "landed")
        end
        return
    end

    if d.state == "landed" then
        d.z = (d.ground or 0) + DBL.saddleLevels(d)
        if not d.called and not safe and not mounted and hdist < WAKE_DIST and isPrey(player)
            and DBL.sandbox("AttackChance", 35) > 0 then
            DBL.log("dragon #" .. d.id .. " woken up by a stranger at " .. string.format("%.1f", hdist) .. " tiles")
            startDive(d, player)
            return
        end
        if now >= (d.restUntil or 0) and d.p == nil and (not d.stay or d.t >= Sim.CALLED_WAIT_S) then
            if Sim.listener.tookOff then Sim.listener.tookOff(d) end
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

-- ---------------------------------------------------------------- quel joueur pour quel dragon
local function alive(players)
    local out = {}
    for _, p in ipairs(players) do
        if p and not p:isDead() then table.insert(out, p) end
    end
    return out
end

-- Les joueurs à découvert (dehors, à pied, visibles) de la liste.
local function exposed(list)
    local out = {}
    for _, p in ipairs(list) do
        if isPrey(p) then table.insert(out, p) end
    end
    return out
end

-- Un joueur vivant au hasard (début d'un passage), de préférence à découvert, ou nil. Un passage au-dessus d'un
-- joueur à l'abri (dans un bâtiment ou une voiture) ne mène à rien.
function Sim.randomPlayer(players)
    local list = alive(players)
    if #list <= 1 then return list[1] end
    local out = exposed(list)
    if #out == 0 then out = list end
    return out[ZombRand(#out) + 1]
end

-- Le joueur que ce dragon regarde : la victime d'un piqué, le dragonnier qui l'a appelé, sinon le plus
-- proche (vivant). nil si personne.
function Sim.focus(d, players)
    local list = alive(players)
    if #list == 0 then return nil end
    if d.state == "away" then return Sim.randomPlayer(list) end
    local want, wantName = nil, nil
    if d.state == "dive" or d.state == "climb" then
        want, wantName = d.tgt, d.tgtn
    elseif d.state == "called" or (d.state == "landing" and d.called) then
        want, wantName = d.caller, d.callern   -- (d.called ne devient vrai qu'à l'approche, en passant à landing)
    end
    if want ~= nil or wantName ~= nil then
        -- 0.10.5 : le numéro ET le compte (un nouveau venu qui reprend le numéro d'un joueur parti n'est pas lui) ;
        -- 0.10.6 : le compte seul quand le numéro n'est plus connu (redémarrage du serveur : appelant revenu)
        for _, p in ipairs(list) do
            if (want == nil or DBL.netId(p) == want) and (wantName == nil or DBL.userName(p) == wantName) then
                return p
            end
        end
    end
    if d.state == "called" and wantName ~= nil then
        -- 0.10.15 : l'appelant revenu après une coupure a un nouveau numéro en ligne ; son compte suffit (un compte
        -- n'est qu'à une personne). Parti ou mort, le dragon ne va plus se poser près du joueur le plus proche, qui
        -- n'en peut rien faire, pour l'y attendre 2 heures : il rentre au nid (relecture du 2026-12-21).
        for _, p in ipairs(list) do
            if DBL.userName(p) == wantName then
                d.caller = DBL.netId(p)
                return p
            end
        end
        DBL.log("dragon #" .. tostring(d.id) .. " called by " .. tostring(wantName) .. ", who left: back to its nest")
        Sim.sendHome(d)
        return nil
    end
    if d.state == "dive" then
        -- la victime d'un piqué a quitté la partie ou est morte, ou n'est plus connue (0.10.6 : piqué sans victime) :
        -- le dragon renonce et remonte. Sinon il frapperait le joueur le plus proche, qui n'a eu ni le tirage de la
        -- chance d'attaque, ni l'alerte.
        d.tgt, d.tgtn = nil, nil
        DBL.log("dragon #" .. d.id .. " gives up: dive target left")
        Sim.setState(d, "climb")
    end
    if #list == 1 then return list[1] end
    -- le plus proche à découvert : un joueur à l'abri tout près (en voiture, dans une maison) ne doit pas
    -- cacher au dragon un autre joueur dehors (banc multijoueur, scénario b) ; sinon le plus proche
    local out = exposed(list)
    if #out == 0 then out = list end
    local best, bestDist = nil, 1e18
    for _, p in ipairs(out) do
        local dist = DBL.dist2(d.x, d.y, p:getX(), p:getY())
        if dist < bestDist then best, bestDist = p, dist end
    end
    return best
end

-- ---------------------------------------------------------------- nombre de dragons sauvages
-- Garde le bon nombre de dragons sauvages (option « nombre de dragons »).
function Sim.census()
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
        if wild[i].state == "away" then Sim.removeDragon(wild[i]) end
    end
end
