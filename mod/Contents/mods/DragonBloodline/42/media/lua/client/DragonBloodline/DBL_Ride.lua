-- Dragon Bloodline : monter un dragon et voler (et monter derrière le dragonnier).
--
-- Monté, le personnage est assis et maintenu en l'air sur la selle de l'image du dragon affichée (il suit
-- donc le léger mouvement de la selle pendant l'animation, Render.saddleWorld), comme le fait l'outil de
-- déplacement du mode debug du jeu
-- (ISFastTeleportMove : setZ + setLastZ dans Events.OnTick). OnTick passe APRÈS la mise à jour des
-- personnages (IngameState : IsoWorld.update, puis onTick, puis le dessin) : la chute que le jeu applique
-- pendant sa mise à jour est donc annulée avant l'affichage (v0.1.0 le faisait dans OnPlayerUpdate,
-- AVANT la chute : posé, le cavalier était dessiné environ 1 m trop bas). On remet aussi à zéro le temps
-- et la vitesse de chute à chaque image, sinon il se blesserait en touchant le sol.
-- Il traverse murs et arbres : no-clip forcé (debug, multijoueur) et collisions du jeu coupées (0.6, solo sans
-- debug : voir gameCollisions) ; ses touches de déplacement dirigent le dragon :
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
--
-- Multijoueur (docs/multijoueur.md) :
--   - monter, descendre, monter derrière : ce jeu DEMANDE au serveur (DBL.toServer) ; le serveur vérifie
--     et répond « seat » (Ride.onSeat fait alors monter ou descendre le personnage) ou « res » (refus). En
--     solo, la réponse arrive tout de suite (même machine) : rien ne change par rapport à la 0.2 ;
--   - le dragon monté est piloté ICI, sans attendre le réseau : ce jeu envoie son état au serveur
--     (« ride », 10 fois par seconde en vol, 2 fois posé), qui le relaie aux autres joueurs ;
--   - passager (n'importe quel joueur, sans le trait) : assis derrière la selle de la copie du dragon qu'il
--     voit, épinglé comme le cavalier ; il ne pilote pas et ne crache pas de feu ;
--   - les autres joueurs montés : leur copie (chez nous) est épinglée sur le dragon que nous voyons, avec la
--     pose de cavalier, et les cases manquantes en l'air sont créées (sinon le jeu les retire du monde :
--     un joueur au-dessus d'une case qui n'existe pas devient invisible, recherche 06 § 2).
--
-- 0.4 (docs/plan_0.4.md) : les paliers de la compétence « Dressage de dragon » (DBL_Skill.lua) donnent ici le
-- ressenti tout de suite — altitude au-dessus du sol, vitesse, course, souffle et son délai, vrais incendies —
-- et le serveur revérifie avec le niveau qu'il connaît (DBL_Server.lua). L'endurance et les charges du souffle
-- sont décidées par le serveur (DBL_Dragon.lua) : épuisé, le dragon descend se poser tout seul ; sous 30 %, il
-- ne décolle pas. Un petit texte au-dessus du cavalier donne le nom du dragon, son endurance et ses charges.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Sim"
require "DragonBloodline/DBL_Render"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Robes"
require "DragonBloodline/DBL_Needs"
require "DragonBloodline/DBL_Crafts"

local DBL = DragonBloodline
DBL.Ride = DBL.Ride or {}
local Ride = DBL.Ride
local Skill = DBL.Skill
local Dragon = DBL.Dragon
local Robes = DBL.Robes
local Needs = DBL.Needs

local SPEED = DBL.FLIGHT_SPEED          -- 7 cases par seconde en vol (× palier de la compétence)
local RUN_BOOST = DBL.RUN_BOOST         -- × 1,8 avec la touche de course (palier 3)
local MP_SPEED_MAX = DBL.MP_SPEED_MAX   -- en multijoueur : l'anti-triche « Speed » du jeu expulse au-delà de 20 cases/s
                            -- à l'horizontale (AntiCheatSpeed.validate, 42.22.2) ; l'option « Vitesse de vol » va
                            -- jusqu'à 3 (21 cases/s, 37,8 avec la course) : on plafonne avec de la marge
local CLIMB_RATE = 1.8      -- étages par seconde
local TAKEOFF_ALT = 0.9     -- au décollage, le dragon monte au moins de 0,9 étage
local HINT_MS = 2500        -- un même texte de refus (souffle, fatigue) au plus toutes les 2,5 s
local PREDICT_MS = 2000     -- charge retirée à l'avance (multijoueur) : rendue sans réponse du serveur en 2 s
local POSE_CLEAR_DELAY = 1.0 -- après la descente, la pose de cavalier reste 1 s (le temps de se relever)
local AUTO_CLIMB = 5.0      -- étages par seconde quand le dragon monte tout seul au-dessus d'un toit
local BURN_MAX = 4          -- vrais feux allumés au plus par souffle (option « Le souffle brûle »)
local RIDE_FLY_MS = 100     -- état du dragon monté envoyé au serveur toutes les 100 ms en vol...
local RIDE_GROUND_MS = 500  -- ... et toutes les 500 ms posé
local PENDING_MS = 3000     -- une demande sans réponse du serveur est oubliée après 3 s
local LATE_MS = 15000       -- 0.10.5 : la réponse « seat » d'une descente ou d'un saut oubliés compte encore 15 s
local PASSENGER_BACK = 0.6  -- le passager est assis 0,6 case derrière la selle (MODEL.passengerBack sinon)
local PIN_RADIUS = 1        -- cases créées autour d'un joueur monté distant : 3 × 3 (voir ensureSquares)
local PIN_AHEAD = 0.25      -- ... et 3 × 3 autour du point où il sera dans 0,25 s (vitesse en x, y et z)
local PIN_MARGIN = 0.15     -- ... à 0,15 étage près
local RESEAT_MS = 500       -- 0.10.22 : copie d'un monté debout depuis 0,5 s : rassise chez nous (voir keepSeated)
local GETUP_MS = 3000       -- 0.10.22 : copie rassise par nous, relevée à la descente : forceGetUp tenu 3 s au plus
local SEAT_MAX_DIST = 8     -- le serveur nous donne un siège sur un dragon à plus de 8 cases : on refuse
local REJOIN_MS = 10000     -- après la connexion, 10 s pour reposer au sol un personnage resté en l'air
local REJOIN_TRY_MS = 500   -- 0.10.16 : revenu sur l'eau, rive cherchée toutes les 0,5 s (elle se charge peut-être)
-- 0.10.16 : un personnage posé sur l'eau est mené à la rive par bonds de SHORE_STEP cases toutes les SHORE_MS : un saut
-- de plus de 20 cases en une seconde est compté par l'anti-triche du serveur (AntiCheatSpeed : « speed=32.9 >
-- limit=20 », vu au banc le 2026-12-21 ; au 4e, le joueur est exclu)
local SHORE_STEP = 10
local SHORE_MS = 1500
local SHORE_ASK_MS = 3000     -- 0.10.16 : sans rive vue ici, le serveur est interrogé au plus toutes les 3 s
-- 0.10.18 : en marche lointaine, le serveur (qui voit à Sim.SHORE_FAR cases) est redemandé toutes les FAR_ASK_TILES cases
-- parcourues, si ce jeu ne voit toujours pas de rive : chaque demande lui coûte une recherche sur 100 cases (71 ms
-- mesurés sur le serveur dédié au milieu de l'Ohio, le 2026-12-22) ; à chaque bond, ce serait toutes les 3 s pendant
-- toute la marche. 0.10.36 : à une case près : trois bonds de 10 font souvent 29,9999, et la demande partait un bond trop tard
local FAR_ASK_TILES = 30
local MOVED_TILES = 2         -- 0.10.16 : déplacé de plus que cela entre deux bonds : par un autre, la marche s'arrête
-- 0.10.17 : après un saut en parachute, l'atterrissage est guetté (JUMP_WATCH_MS au plus, comme la plus longue descente
-- prévue par Knox Parachute) ; posé depuis JUMP_SETTLE_MS (la voile retombe), un personnage sur l'eau est mené à la rive ;
-- sans rive ni endroit sec connu, nouvel essai toutes les JUMP_RETRY_MS
local JUMP_WATCH_MS = 160000
local JUMP_SETTLE_MS = 1000
local JUMP_RETRY_MS = 2000
-- 0.10.17 : le guet du saut et le retour en jeu comptent le temps des images du jeu (Ride.now) : pendant une pause en
-- solo, la descente sous la voile s'arrête, pas l'horloge du système (relecture du 2026-12-22 : une pause d'une minute
-- pendant la descente finissait le guet). Une image de plus de TICK_GAP_MS (pause, chargement) compte pour TICK_GAP_MS.
local TICK_GAP_MS = 250
-- 0.10.17 : l'endroit sec survolé, noté toutes les DRY_NOTE_MS en selle ; envoyé au serveur en quittant la terre (une fois
-- par traversée, s'il est à plus de DRY_RESEND cases du dernier envoyé)
local DRY_NOTE_MS = 500
local DRY_RESEND = 30

Ride.dragonId = nil         -- dragon dont ce joueur est le cavalier
Ride.passengerOf = nil      -- dragon dont ce joueur est le passager
Ride.vx, Ride.vy = 0.0, 0.0
Ride.vz = 0.0               -- vitesse verticale (étages par seconde), pour les cases créées chez les autres
Ride.flapRate = 1.0
Ride.lastMs = nil
Ride.breathReady = 0
Ride.wasNoClip = false
Ride.motion = "ground"      -- pour l'animation du dragon : ground, takeoff, land, glide, fly
Ride.seat = nil             -- { x, y, z } : selle (ou siège arrière) de l'image affichée, où le joueur est posé
Ride.poseClearAt = nil      -- heure (ms) où retirer la pose de cavalier
Ride.pending = nil          -- demande en attente de réponse : { c = "mount" / "dismount" / "board" / "leave", at }
Ride.late = nil             -- 0.10.5 : la dernière demande oubliée sans réponse (même forme), voir lateIs
Ride.q = 0                  -- numéro des messages « ride »
Ride.sendAt = 0
Ride.remote = {}            -- [numéro en ligne] = true : joueurs distants montés, épinglés chez nous
Ride.standing = {}          -- 0.10.22 : [numéro en ligne] = heure (ms) depuis laquelle sa copie n'est plus assise
Ride.reseated = {}          -- 0.10.22 : [numéro en ligne] = true : sa copie a été rassise par nous pendant ce vol
Ride.gettingUp = {}         -- 0.10.22 : [numéro en ligne] = heure (ms) : copie relevée par nous (forceGetUp vrai)
Ride.squaresMade = 0        -- cases créées en l'air pour eux (journal)

function Ride.getDragon()
    return DBL.viewDragon(Ride.dragonId)
end

function Ride.isMounted()
    return Ride.dragonId ~= nil and Ride.getDragon() ~= nil
end

function Ride.getPassengerDragon()
    return DBL.viewDragon(Ride.passengerOf)
end

function Ride.isPassenger()
    return Ride.passengerOf ~= nil and Ride.getPassengerDragon() ~= nil
end

-- En multijoueur, les données du personnage (getModData) ont une copie dans ce jeu et une sur le serveur, et c'est
-- celle du serveur qui revient après une reconnexion (42.22.2, banc de pz-modkit) : DBL_mounted et DBL_passenger, qui
-- protègent un cavalier revenu en plein vol (Ride.resume), sont donc envoyés au serveur à chaque changement.
-- 0.10.5 : ces deux clés seulement, par une commande (le serveur les recopie dans sa copie, DBL_Server.lua H.flags).
-- La 0.10.4 envoyait toute la copie de ce jeu (transmitModData), qui remplaçait celle du serveur : une clé écrite
-- par le serveur seul (par ce mod : DBL_letter, DBL_whistle ; par un autre mod) disparaissait à chaque montée et à
-- chaque descente (vu en jeu 42.23.0 sur le banc de pz-modkit). Le serveur ne les déduit pas des sièges : il libère
-- le siège d'un cavalier muet depuis 9 s avant de voir son départ, et « en selle » doit rester pour son retour.
-- h : l'aide a été vue (DBL_Client.lua, Ride.keepFlags) ; 0.10.16 : par le même envoi, sinon son message, sans a ni
-- numéro, effaçait la marche vers la rive dans la copie du serveur
local function keepFlags(player, h)
    if not isClient() then return end
    local md = player:getModData()
    -- 0.10.16 : a = mené à la rive (DBL_ashore) ; la copie du serveur revient à la reconnexion (relecture du 2026-12-21 :
    -- sans elle, un joueur coupé en chemin revenait sur l'eau, marque perdue)
    -- s, q : session de ce jeu et numéro du message ; deux « flags » envoyés dans la même image (descente, puis marche
    -- vers la rive) arrivent dans n'importe quel ordre (commandes fiables mais non ordonnées) : le serveur garde le dernier
    Ride.flagsS = Ride.flagsS or getTimestampMs()
    Ride.flagsQ = (Ride.flagsQ or 0) + 1
    -- 0.10.17 : dx, dy = le dernier endroit sec survolé (Ride.noteDry), pour le retour sur l'eau loin de toute rive
    DBL.toServer("flags", { m = md.DBL_mounted, p = md.DBL_passenger, a = md.DBL_ashore == true or nil,
        h = h or nil, s = Ride.flagsS, q = Ride.flagsQ, dx = md.DBL_dryX, dy = md.DBL_dryY })
end
Ride.keepFlags = keepFlags

-- 0.10.17 : horloge des guets (voir TICK_GAP_MS) ; avance à chaque image (onTick), pas pendant la pause.
local tickMs, tickReal = 0, nil
function Ride.now() return tickMs end
local function tickClock()
    local real = DBL.ms()
    if tickReal and real > tickReal and not isGamePaused() then
        tickMs = tickMs + math.min(real - tickReal, TICK_GAP_MS)
    end
    tickReal = real
end

-- Texte de refus au-dessus du personnage, au plus toutes les 2,5 s pour une même clé (touche gardée enfoncée).
local hintAt = {}
local function hint(player, key)
    local now = DBL.ms()
    if hintAt[key] and now < hintAt[key] then return end
    hintAt[key] = now + HINT_MS
    HaloTextHelper.addBadText(player, getText(key))
end

-- Maintient le personnage à une position, sans chute. heldX, heldY : la dernière du joueur de cette machine, et le dragon où
-- il était assis (heldId ; movedAway). Les copies des autres cavaliers passent aussi par ici (pinRemote).
local heldX, heldY, heldId = 0, 0, nil
local function hold(player, x, y, z)
    if player == getSpecificPlayer(0) then heldX, heldY, heldId = x, y, Ride.dragonId or Ride.passengerOf end
    player:setX(x); player:setY(y); player:setZ(z)
    player:setLastX(x); player:setLastY(y); player:setLastZ(z)
    player:setFallTime(0)
    player:setLastFallSpeed(0)
    if player:isbFalling() then player:setbFalling(false) end
end

-- 0.10.16 : marche vers la rive notée dans le personnage (et sa copie du serveur, qui revient à la reconnexion) :
-- coupé ou sauvegardé en chemin, il y est mené de nouveau à son retour (Ride.resume, Ride.rejoinStep).
local function markAshore(player, on)
    local md = player:getModData()
    if (md.DBL_ashore == true) == (on == true) then return end
    md.DBL_ashore = on or nil
    keepFlags(player)
end

-- Fin de la marche vers la rive (arrivé, mort, remonté, déplacé par un autre).
local function ashoreDone(player)
    Ride.ashore = nil
    markAshore(player, false)
end

-- Lance la marche de (x, y) vers la rive (tx, ty). still : le personnage était immobile (dragon posé, retour en jeu) ;
-- à SHORE_STEP cases au plus, il y est alors posé tout de suite. Sinon (lâché en plein vol), le premier bond attend
-- SHORE_MS : dans la même seconde que le vol (jusqu'à 15 cases/s), un bond de 10 cases ferait plus de 20 cases en une
-- seconde pour l'anti-triche du serveur (relecture du 2026-12-21).
-- far (0.10.17) : (tx, ty) n'est pas la rive mais le dernier endroit sec survolé ; la rive est cherchée à chaque bond.
local function leadAshore(player, x, y, gz, tx, ty, tz, still, far)
    local dist = DBL.dist2(x, y, tx, ty)
    if still and dist <= SHORE_STEP then
        hold(player, tx, ty, tz)
        ashoreDone(player)
    else
        hold(player, x, y, gz)
        Ride.ashore = { x = tx, y = ty, z = tz, at = DBL.ms() + SHORE_MS, lx = x, ly = y, far = far or nil,
                        ax = x, ay = y }      -- 0.10.18 : (ax, ay) : où le serveur a été demandé (setDown) en dernier
        markAshore(player, true)
    end
    DBL.log(string.format("put down on water at %.1f,%.1f: led ashore to %.1f,%.1f (%.1f tiles)", x, y, tx, ty, dist))
end

-- 0.10.16 : sur l'eau sans rive à Sim.SHORE_RADIUS cases dans ce jeu (il n'a qu'environ 46 cases autour du joueur) : le
-- serveur, qui a les cases plus loin, cherche à Sim.SHORE_FAR cases et répond « shore » (Ride.onShore).
function Ride.askShore(player)
    if DBL.mode() ~= "client" then return false end
    local now = DBL.ms()
    if Ride.shoreAskAt and now < Ride.shoreAskAt then return false end
    Ride.shoreAskAt = now + SHORE_ASK_MS
    DBL.toServer("shore", {})
    DBL.log(string.format("no bank within %d tiles here: asking the server", DBL.Sim.SHORE_RADIUS))
    return true
end

-- Réponse du serveur : la rive (x, y) pour ce joueur, s'il est encore sur l'eau, à pied et pas déjà en chemin.
-- 0.10.17 : elle remplace une marche vers le dernier endroit sec survolé (far), si la rive est plus près.
function Ride.onShore(player, tx, ty)
    -- 0.10.18 : ni dans un véhicule (le bateau d'un autre mod), comme Ride.ashoreStep (relecture du 2026-12-22)
    if not player or player:isDead() or Ride.dragonId or Ride.passengerOf or player:getVehicle() then return end
    local a = Ride.ashore
    if a and not a.far then return end
    local x, y, z = player:getX(), player:getY(), player:getZ()
    if z > 0.3 or not DBL.Sim.isWater(x, y) or DBL.dist2(x, y, tx, ty) > DBL.Sim.SHORE_FAR + 2 then return end
    if a and DBL.dist2(x, y, tx, ty) >= DBL.dist2(x, y, a.x, a.y) then return end
    leadAshore(player, x, y, 0, tx, ty, 0, true)
end

-- 0.10.16 : pose le personnage descendu de son dragon (ou libéré sans lui) en (x, y, gz), son sol. Sur l'eau, il ne
-- pourrait plus bouger (DBL_Sim.lua, Sim.offWater) : posé à la verticale, puis mené à la rive la plus proche
-- (leadAshore, Ride.ashoreStep). still : voir leadAshore. Rend l'endroit où il finira.
-- 0.10.17 : le dernier endroit sec survolé (Ride.noteDry) : celui de ce jeu, sinon celui de la copie du serveur (revenu
-- dans la partie), ou nil.
local function lastDry(player)
    local d = Ride.lastDry
    if d then return d.x, d.y end
    local md = player:getModData()
    if type(md.DBL_dryX) == "number" and type(md.DBL_dryY) == "number" then return md.DBL_dryX, md.DBL_dryY end
    return nil
end
local function setDown(player, x, y, gz, still)
    local tx, ty, tz = DBL.Sim.offWater(x, y, gz)
    if tx == x and ty == y then
        hold(player, x, y, gz)
        if (gz or 0) <= 0 and DBL.Sim.isWater(x, y) then
            Ride.askShore(player)
            -- 0.10.17 : aucune rive à SHORE_RADIUS cases (l'Ohio fait près de 300 cases de large au nord de West Point :
            -- rive à 145 cases du milieu, plus loin que ce que voient ce jeu et le serveur) : en route vers le dernier
            -- endroit sec survolé ; la rive est cherchée à chaque bond (Ride.ashoreStep), la carte se charge en chemin
            local fx, fy = lastDry(player)
            if fx then
                leadAshore(player, x, y, gz, fx, fy, 0, still, true)
                return fx, fy, 0
            end
        end
        return x, y, gz
    end
    leadAshore(player, x, y, gz, tx, ty, tz, still)
    return tx, ty, tz
end

-- 0.10.26 : mort en vol (cavalier ou passager). Le jeu ne fait plus tomber un mort : son corps, créé environ 2 s plus tard
-- là où il est, restait suspendu dans le ciel avec tout ce qu'il portait. Posé tout de suite sur le sol, ou au sec si c'est
-- de l'eau (un corps dans l'Ohio ne se fouille pas), en une fois : un mort ne marche pas vers la rive.
local function layDead(player)
    local x, y, z = player:getX(), player:getY(), player:getZ()
    local tx, ty, tz = DBL.Sim.bodySpot(x, y, z, lastDry(player))
    hold(player, tx, ty, tz)
    DBL.log(string.format("died in the saddle at %.1f,%.1f z=%.2f: body laid at %.1f,%.1f z=%d", x, y, z, tx, ty, tz))
end

-- Un bond vers la rive (Ride.ashore, voir setDown) toutes les SHORE_MS ; rien ne bouge entre deux (le jeu ne laisse pas
-- marcher sur l'eau). Annulé par la mort ou une nouvelle montée ; arrêté si le personnage a été déplacé par un autre
-- (administrateur, autre mod) ou si un bond l'a posé au sec avant la rive visée (un arbre, une maison au bord de l'eau :
-- il peut y marcher ; plus loin, il aurait été tiré à travers les murs).
local function dryAt(x, y)
    local cell = getCell()
    local sq = cell and cell:getGridSquare(math.floor(x), math.floor(y), 0)
    return sq ~= nil and not DBL.Sim.isWater(x, y)
end
function Ride.ashoreStep(player)
    local a = Ride.ashore
    if not a then return end
    -- 0.10.17 : ni mort, ni assis dans un véhicule (le bateau d'un autre mod : il ne serait pas tiré hors de lui)
    if player:isDead() or player:getVehicle() then
        ashoreDone(player)
        return
    end
    player:setFallTime(0)
    player:setLastFallSpeed(0)
    local x, y = player:getX(), player:getY()
    if a.lx and DBL.dist2(x, y, a.lx, a.ly) > MOVED_TILES then
        ashoreDone(player)
        DBL.log(string.format("walk ashore stopped: moved to %.1f,%.1f by something else", x, y))
        return
    end
    local now = DBL.ms()
    if now < a.at then return end
    local dist = DBL.dist2(x, y, a.x, a.y)
    if dist <= SHORE_STEP then
        hold(player, a.x, a.y, a.z)
        ashoreDone(player)
        DBL.log(string.format("ashore at %.1f,%.1f", a.x, a.y))
        return
    end
    local k = SHORE_STEP / dist
    local nx, ny = x + (a.x - x) * k, y + (a.y - y) * k
    hold(player, nx, ny, player:getZ())
    a.lx, a.ly = nx, ny
    a.at = now + SHORE_MS
    if dryAt(nx, ny) then
        ashoreDone(player)
        DBL.log(string.format("ashore early at %.1f,%.1f (dry ground before the bank)", nx, ny))
        return
    end
    -- 0.10.17 : en route vers le dernier endroit sec survolé : une rive en vue (la carte s'est chargée autour) et plus
    -- près, on y va
    if a.far then
        local sx, sy = DBL.Sim.offWater(nx, ny, 0)
        if (sx ~= nx or sy ~= ny) and DBL.dist2(nx, ny, sx, sy) < DBL.dist2(nx, ny, a.x, a.y) then
            a.x, a.y, a.z, a.far = sx, sy, 0, nil
            DBL.log(string.format("walk ashore: bank in view at %.1f,%.1f", sx, sy))
        elseif (sx == nx and sy == ny) and DBL.dist2(nx, ny, a.ax or nx, a.ay or ny) >= FAR_ASK_TILES - 1
            and Ride.askShore(player) then
            a.ax, a.ay = nx, ny     -- 0.10.18 : le serveur voit plus loin (Sim.SHORE_FAR) : redemandé d'ici
        end
    end
end

-- 0.10.17 : en selle (cavalier ou passager), l'endroit sec survolé, toutes les DRY_NOTE_MS : une case dehors, sèche et
-- libre à 2 cases au plus sous lui (Sim.nearestDry). Au-dessus de l'eau, le dernier noté est gardé dans les données du
-- personnage et part au serveur (keepFlags) : coupé, sauvegardé ou lâché au milieu d'un grand fleuve, il est mené de là
-- vers la terre (setDown).
function Ride.noteDry(player)
    local now = DBL.ms()
    if Ride.dryNoteAt and now < Ride.dryNoteAt then return end
    Ride.dryNoteAt = now + DRY_NOTE_MS
    local x, y = player:getX(), player:getY()
    local cell = getCell()
    if not (cell and cell:getGridSquare(math.floor(x), math.floor(y), 0)) then return end
    if DBL.Sim.isWater(x, y) then
        local d = Ride.lastDry
        if not d then return end
        local md = player:getModData()
        if type(md.DBL_dryX) == "number" and type(md.DBL_dryY) == "number"
            and DBL.dist2(d.x, d.y, md.DBL_dryX, md.DBL_dryY) <= DRY_RESEND then return end
        md.DBL_dryX, md.DBL_dryY = d.x, d.y
        keepFlags(player)
        return
    end
    local tx, ty = DBL.Sim.nearestDry(x, y, 2)
    if tx then Ride.lastDry = { x = tx, y = ty } end
end

-- Collisions du jeu coupées pour le personnage en selle (cavalier ou passager), 0.6. Le no-clip forcé
-- (setNoClip(true, true)) n'agit qu'en mode debug ou en multijoueur (PlayerCheats.set/isSet → isCheatAllowed :
-- Core.debug, GameClient.client ou GameServer.server) : en solo normal, isNoClip() répond faux. Le jeu fait alors
-- tourner ses collisions sur le cavalier (IsoMovingObject.postupdate @667 → DoCollide → IsoGridSquare.
-- testCollideAdjacent, que seul le no-clip saute @15 ; postupdate @489 : poussée par les véhicules). Elles ne le
-- déplacent pas (il est reposé sur la selle avec lastX/lastY, et OnTick le replace avant le dessin), mais elles ont
-- des effets : collideWith (porte, fenêtre), RecalcAllWithNeighbours, et checkHitWall → saut de clôture
-- (checkVaultOver @454) ou choc contre un mur (@292) si le jeu le croit en train de courir. setCollidable(false)
-- n'est pas une triche (champ IsoMovingObject.collidable) : postupdate saute alors ces deux blocs (@478, @667,
-- @901) ; rien d'autre du jeu ne le lit pour un joueur (zombies, attaques, chute inchangés). Le jeu le remet à vrai à
-- chaque image quand les déplacements ne sont pas ignorés (IsoPlayer.updateInternal2 @1425) : on le recoupe à chaque
-- remise en selle.
local function gameCollisions(player, on)
    if player.setCollidable then player:setCollidable(on) end
end

-- 0.10.5 : no-clip du personnage en selle. Le jeu 42.23 n'a plus la forme forcée setNoClip(on, true) : il n'a que
-- setNoClip(boolean), et l'appel à deux arguments levait « expected 1 argument, got 2 » à la montée et à chaque
-- image du vol en multijoueur (vu en jeu 42.23.0 sur le banc de pz-modkit : le cavalier n'était jamais en selle).
-- En 42.23, la forme à un argument ne donne le no-clip qu'à un rôle qui en a le droit (mesuré : un joueur sans
-- droits garde isNoClip() faux, setCheat(CheatType.NO_CLIP, true) aussi) ; le vol tient sans lui (collisions
-- coupées par gameCollisions, cavalier reposé sur la selle à chaque image). La forme se choisit d'après la version du
-- jeu, sans essai : un appel raté laisse une trace d'erreur dans la console, même sous pcall.
-- Un refus n'est demandé qu'une fois : le vol le redemandait à chaque image en multijoueur.
local noClipForced, noClipRefused = nil, false
local function setNoClip(player, on)
    if noClipForced == nil then
        local v = getCore():getGameVersion()
        noClipForced = v ~= nil and v:getMajor() == 42 and v:getMinor() < 23
        DBL.log("no-clip: " .. (noClipForced and "forced form (game before 42.23)" or "one-argument form (42.23 on)"))
    end
    if noClipForced then
        pcall(player.setNoClip, player, on, true)
        return
    end
    if on and noClipRefused then return end
    player:setNoClip(on)
    if on and not player:isNoClip() then
        noClipRefused = true
        DBL.log("no-clip: refused by the game for this player (no right to it): riding without it")
    end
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

-- Ce qui empêche un personnage de rester assis (jeu 42.22.2) : la transition sitonground -> getup part si
-- forceGetUp OU isMoving est vrai (media/actiongroups/player/sitonground/to_getup.xml), et le jeu n'assoit qu'un
-- personnage à l'état « idle » (ISSitOnGround.waitToStart). isMoving est mis par la marche automatique du jeu
-- (recherche de chemin : PathFindBehavior2.update, IsoGameCharacter.pathToAux) et n'est pas remis à faux quand on
-- l'annule. Test en jeu de la 0.5.1 : descendu puis remonté une seconde plus tard, le cavalier se relevait sans fin
-- (« rider was standing » x40) et « marchait » sur le dragon. Avant de faire asseoir : chemin annulé, marche
-- automatique coupée (comme ISSitOnGround : setAutoWalk(false)), isMoving et forceGetUp remis à faux.
local function stopMoving(player)
    local pf = player:getPathFindBehavior2()
    if pf then pf:cancel() end
    player:setPath2(nil)
    player:setAutoWalk(false)
    player:setMoving(false)
    player:setVariable("forceGetUp", false)
end

-- 0.10.26 : assis sur un banc ou couché sur un lit, le jeu refuse la pose de selle (sitonfurniture et onbed ne mènent qu'à
-- getup) : le cavalier volait assis sur son banc. Il se lève d'abord ; sit, rappelée toutes les 0,5 s, l'assoit ensuite.
-- De même en traînant un corps, pris entre la demande et la réponse du serveur : il le lâche d'abord.
-- Et en visant : les commandes coupées, le jeu ne lit plus la touche, la visée restait figée tout le vol, et son état
-- refuse la pose de selle. Relâchée d'abord, comme le jeu avant de monter en voiture (ISEnterVehicle.waitToStart).
local function sit(player)
    if player:isAiming() then player:nullifyAiming() end
    if player:isGrappling() then
        setRidingPose(player, true)
        player:setDoGrappleLetGo()
    elseif player:isSittingOnFurniture() or player:isOnBed() then
        setRidingPose(player, true)
        player:setVariable("forceGetUp", true)
    elseif not player:isSitOnGround() then
        stopMoving(player)
        setRidingPose(player, true)
        player:reportEvent("EventSitOnGround")
    end
end

-- Pour le journal : où en est le personnage quand il ne s'assoit pas.
local function standingInfo(player)
    local ok, st = pcall(function() return player:getCurrentActionContextStateName() end)
    return string.format("state %s, moving %s, forceGetUp %s", tostring(ok and st or "?"), tostring(player:isMoving()),
        tostring(player:getVariableBoolean("forceGetUp")))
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

-- 0.10.26 : « Marcher ici », ou tout menu qui fait d'abord marcher, demandé en selle : le personnage est tenu sur le
-- dragon, la marche ne finit ni n'échoue, et rien d'autre ne démarrait plus (manger, se bander) jusqu'à la descente, où
-- il partait seul. La file est vidée, comme avec Échap. Le jeu (isCurrentActionPathfinding) ne reconnaît que ses propres
-- marches : celles qu'un autre mod en dérive (aller au cheval, Horse Mod) se retrouvent par leur classe mère (SuperType,
-- posé par derive). HorseMod_MountAction : le cheval collé au dragon, la marche déjà finie, on serait en selle sur les deux.
local WALKS = { ISWalkToTimedAction = true, ISWalkToTimedActionF = true, ISPathFindAction = true, HorseMod_MountAction = true }
local function dropWalk(player)
    local walks = player:isCurrentActionPathfinding()
    local class = ISTimedActionQueue.getTimedActionQueue(player).queue[1]
    while class ~= nil and not walks do
        walks = WALKS[class.Type] == true
        class = class.SuperType
    end
    if walks then ISTimedActionQueue.clear(player) end
end

-- 0.10.26 : la barre rapide (et « Lâcher ») passe par dropItem : retirer l'objet lourd des mains, puis le poser au sol, ce que
-- le jeu refuse au joueur en l'air, sur une case vide ; le refus vidait la file, l'arme demandée ne venait pas et l'objet
-- restait dans l'inventaire. Retiré des mains sans raison, il tombe (DBL_Server.lua, Server.installFalls).
local function overAir(player)
    if not (Ride.dragonId or Ride.passengerOf) or player ~= getSpecificPlayer(0) then return false end
    local sq = player:getCurrentSquare()
    return sq ~= nil and not sq:TreatAsSolidFloor() and sq:getFloor() == nil
end

function Ride.installHeavy()
    local dropItem = ISInventoryPaneContextMenu.dropItem
    ISInventoryPaneContextMenu.dropItem = function(item, player)
        local chr = getSpecificPlayer(player)
        if chr and isForceDropHeavyItem(item) and chr:isHandItem(item) and overAir(chr) then
            ISTimedActionQueue.add(ISUnequipAction:new(chr, item, 50))
            return
        end
        return dropItem(item, player)
    end
end
if ISUnequipAction and isForceDropHeavyItem and ISInventoryPaneContextMenu then Ride.installHeavy() end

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
    gameCollisions(player, false)
    face(player, d)
end

-- Siège du passager : le point « passenger » de l'image affichée pour une forme qui en a (0.4.3 : assis sur le dos
-- du massif, de l'élancé, du bélier) ; sinon la selle de l'image, reculée de 0,6 case le long du dragon (recul de
-- la forme de la robe, DBL_Robes.lua), même hauteur (forme actuelle, comme avant).
function Ride.passengerSeat(d)
    local pw = DBL.Render.passengerWorld and DBL.Render.passengerWorld(d)
    if pw then return pw end
    local s = DBL.Render.saddleWorld(d)
    local back = Robes.passengerBack(d) or PASSENGER_BACK
    local hx, hy = d.hx or 1, d.hy or 0
    local l = math.sqrt(hx * hx + hy * hy)
    if l < 1e-6 then hx, hy, l = 1, 0, 1 end
    return { x = s.x - hx / l * back, y = s.y - hy / l * back, z = s.z }
end

-- Pose le passager sur son siège (le dragon est déjà animé : il n'est pas piloté ici, DBL_World.lua).
local function seatPassenger(player, d)
    local s = Ride.passengerSeat(d)
    Ride.seat = s
    hold(player, s.x, s.y, s.z)
    gameCollisions(player, false)
    face(player, d)
end

-- Peut-on monter ce dragon ? Renvoie ok, clé du message d'erreur. (Mêmes règles sur le serveur, DBL_Sim.lua.)
function Ride.canMount(player, d)
    return DBL.Sim.canMount(player, d, 0)
end

-- Peut-on monter derrière le dragonnier ? Renvoie ok, clé du message d'erreur.
function Ride.canBoard(player, d)
    return DBL.Sim.canBoard(player, d, 0)
end

-- Le dragon posé le plus proche (à moins de maxDist cases), ou nil. filter(d) : seulement ceux-là (ex. le sien).
function Ride.nearestLanded(player, maxDist, filter)
    local best, bestDist = nil, maxDist or 6
    for _, d in ipairs(DBL.viewDragons()) do
        if d.state == "landed" and (filter == nil or filter(d)) then
            local dist = DBL.dist2(player:getX(), player:getY(), d.x, d.y)
            if dist < bestDist then best, bestDist = d, dist end
        end
    end
    return best
end

-- Le dragon monté par un autre joueur, posé, le plus proche (à moins de maxDist cases), ou nil.
function Ride.nearestBoardable(player, maxDist)
    local me = DBL.netId(player)
    local best, bestDist = nil, maxDist or 6
    for _, d in ipairs(DBL.viewDragons()) do
        if d.state == "mounted" and d.r ~= nil and d.r ~= me and Ride.isGrounded(d) then
            local dist = DBL.dist2(player:getX(), player:getY(), d.x, d.y)
            if dist < bestDist then best, bestDist = d, dist end
        end
    end
    return best
end

local function setPending(c)
    Ride.pending = { c = c, at = DBL.ms() }
end

local function pendingIs(c)
    return Ride.pending ~= nil and Ride.pending.c == c
end

-- 0.10.5 : une descente ou un saut oubliés au bout de PENDING_MS (réseau lent) dont la réponse « seat » arrive ensuite :
-- c'est bien la réponse à notre demande. Jusqu'à la 0.10.4, la selle rendue tard passait pour reprise par le serveur
-- (Ride.forcedOff) : posé au sol à la verticale au lieu de sauter en parachute.
local function lateIs(c)
    local l = Ride.late
    return l ~= nil and l.c == c and DBL.ms() - l.at <= LATE_MS
end

-- Demande à monter (le serveur répond « seat », et Ride.onSeat fait monter le personnage).
function Ride.mount(player, d)
    local ok, why = Ride.canMount(player, d)
    if not ok then
        HaloTextHelper.addBadText(player, getText(why))
        DBL.log("cannot mount: " .. tostring(why))
        return false
    end
    if pendingIs("mount") then return false end
    setPending("mount")
    DBL.toServer("mount", { i = d.id })
    return true
end

-- 0.10.37 : une touche du jeu est-elle enfoncée ? Options > Touches en permet deux par action (getAltKey, 0 = aucune) ; avant,
-- la seconde faisait marcher à pied et ne dirigeait pas le dragon. Si c'est aussi une touche du dragon (les flèches, d'origine),
-- celle du dragon l'emporte : la flèche haut fait monter, sans avancer.
local function isDragonKey(k)
    for _, option in ipairs({ Ride.keyUp, Ride.keyDown, Ride.keyFire, Ride.keyAction }) do
        if option:getValue() == k then return true end
    end
    return false
end
local function gameKeyDown(core, name)
    if isKeyDown(core:getKey(name)) then return true end
    local alt = core:getAltKey(name)
    return alt ~= nil and alt ~= 0 and isKeyDown(alt) and not isDragonKey(alt)
end

-- 0.10.32 : courir en vol. Les options du jeu « bascule pour courir » et « pour sprinter » (la seconde cochée d'origine) : un
-- appui lance la course, un second l'arrête. Le jeu garde lui-même cet état, commandes coupées ou non ; avant, le dragon
-- n'allait plus vite que la touche tenue. Remis à zéro à la montée et à la descente.
function Ride.running(player)
    local core = getCore()
    return gameKeyDown(core, "Run") or gameKeyDown(core, "Sprint") or player:isForceRun() or player:isForceSprint()
end
local function stopRunning(player)
    player:setForceRun(false)
    player:setForceSprint(false)
end

-- 0.10.18 : à la montée (cavalier ou passager), la marche vers la rive n'a plus lieu d'être : arrêtée, et la marque
-- retirée (elle part avec la montée, keepFlags) ; l'endroit sec repart d'ici, pas d'un vol d'avant (peut-être à des
-- kilomètres : relecture du 2026-12-22).
local function freshMount(player)
    -- 0.10.26 : la pêche tourne hors de la file d'actions, et le jeu n'y accepte pas la pose de selle
    if player:getCurrentActionContextStateName() == "fishing" then player:setVariable("FishingFinished", true) end
    stopRunning(player)
    Ride.ashore = nil
    player:getModData().DBL_ashore = nil
    local tx, ty = DBL.Sim.nearestDry(player:getX(), player:getY(), DBL.Sim.SHORE_RADIUS)
    Ride.lastDry = tx and { x = tx, y = ty } or nil
    Ride.dryNoteAt = nil
end

-- Le serveur a donné le siège du dragonnier à ce joueur : en selle.
function Ride.begin(player, d)
    player:StopAllActionQueue()
    freshMount(player)
    Ride.dragonId = d.id
    Ride.vx, Ride.vy = 0.0, 0.0
    Ride.lastMs = nil
    Ride.wasNoClip = player:isNoClip()
    d.state = "mounted"            -- (en multijoueur, la copie n'attend pas le prochain état du serveur)
    d.called = true
    -- 0.10.20 : à hauteur de selle. Relecture du 2026-12-22, vu sur un serveur dédié : monté dès l'arrivée du dragon
    -- appelé, sa copie avait encore 0,03 étage de retard sur sa pose ; il n'était pas « posé » (0,02 de marge) et la
    -- descente de selle était refusée (« Posez-vous d'abord ») jusqu'à un appui sur la touche pour descendre.
    local seatZ = DBL.floorZ(d.x, d.y, d.z, true) + DBL.saddleLevels(d)
    if d.z > seatZ and d.z < seatZ + 0.25 then d.z = seatZ end
    Ride.motion = "ground"
    Ride.sendAt = 0
    Ride.sentGrounded = nil
    setNoClip(player, true)
    lockControls(player, true)
    seat(player, d, 0)
    setRidingPose(player, true)
    sit(player)
    player:getModData().DBL_mounted = d.id
    keepFlags(player)
    DBL.playAt("DBL_Growl", d.x, d.y, d.ground or 0)
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Mounted"))
    DBL.log(string.format("mounted dragon #%d at %.1f,%.1f z=%.2f (noclip was %s)", d.id, d.x, d.y, d.z, tostring(Ride.wasNoClip)))
end

-- Le dragon est-il posé (selle à hauteur du sol) ?
function Ride.isGrounded(d)
    return DBL.Sim.isGrounded(d, 0.02)
end

-- Rend au personnage ses commandes normales (sans le déplacer). Cavalier ou passager.
local function release(player)
    Ride.dragonId = nil
    Ride.passengerOf = nil
    Ride.seat = nil
    player:getModData().DBL_mounted = nil
    player:getModData().DBL_passenger = nil
    keepFlags(player)
    lockControls(player, false)
    stopRunning(player)
    setNoClip(player, Ride.wasNoClip)
    gameCollisions(player, true)
    player:setVariable("forceGetUp", true)
    player:setFallTime(0)
    -- la pose de cavalier est retirée un peu plus tard, une fois le personnage en train de se relever
    Ride.poseClearAt = DBL.ms() + POSE_CLEAR_DELAY * 1000
end

-- Multijoueur : quand ce jeu cesse de piloter sa copie du dragon, elle repart de là où elle est (sans cela,
-- elle glisserait vers le dernier état du serveur reçu AVANT la montée, en attendant le suivant).
local function settleCopy(d)
    if not d or DBL.mode() == "sp" then return end
    d.sx, d.sy, d.sz = d.x, d.y, d.z
    d.shx, d.shy = d.hx, d.hy
    d.svx, d.svy, d.predict = 0, 0, 0
    d.snaps = nil
end

-- Pose le personnage à côté du dragon posé (side = 1 : à sa gauche, -1 : à sa droite), sur une case libre
-- si possible.
local function placeBeside(player, d, side)
    local gz = d.ground or 0
    local x, y = d.x, d.y
    local tx, ty = DBL.Sim.findLandingSpot(d.x, d.y, gz, d.hy * side, -d.hx * side, { 1.5, 2.5 })
    if tx then
        x, y = tx, ty
        hold(player, x, y, gz)
        return x, y, gz
    end
    return setDown(player, x, y, gz, true)    -- 0.10.16 : dragon posé sur l'eau, rien de sec à côté
end

-- (0.9.0) Sauter en parachute (Knox Parachute) : pourquoi pas maintenant (clé du texte), ou nil. En vol, avec un
-- parachute plié sur le dos, 3 étages de vide au moins sous le dragon (DBL_Crafts.lua).
function Ride.jumpBlock(player, d)
    local ok, why = DBL.Crafts.canJump(player)
    if not ok then return why end
    -- 0.10.18 : le vrai sol (toit d'une tour au-dessus de l'étage 7, toit en pente : DBL.jumpGround)
    if not d or d.z - DBL.jumpGround(d.x, d.y, d.z) < DBL.Crafts.JUMP_MIN_H then return "IGUI_DBL_TooLowToJump" end
    return nil
end

-- Demande à sauter. Le serveur libère la selle et répond « seat » : Ride.finishJump.
function Ride.jump(player)
    local d = Ride.getDragon()
    if not d then return false end
    local why = Ride.jumpBlock(player, d)
    if why then
        HaloTextHelper.addBadText(player, getText(why))
        return false
    end
    if pendingIs("jump") then return false end
    setPending("jump")
    DBL.toServer("jump", { i = d.id, x = d.x, y = d.y, z = d.z, g = DBL.jumpGround(d.x, d.y, d.z) })
    return true
end

-- Le serveur a libéré la selle : le cavalier lâche tout et tombe. Knox Parachute ouvre la voile comme pour toute chute
-- (ouverture automatique à 2 étages de vide, ou sa touche) ; ce mod ne touche plus au personnage.
function Ride.finishJump(player, d)
    -- 0.10.17 : Knox Parachute ne cherche la terre qu'à 8 cases sous la voile : au milieu de l'Ohio, le personnage se
    -- posait sur l'eau et n'en bougeait plus (vu en jeu le 2026-12-22, solo). L'atterrissage est guetté
    -- (Ride.jumpStep) ; la marque part au serveur avec les autres (release) : coupé ou sauvegardé pendant la descente,
    -- il est reposé, et mené à la rive s'il revient sur l'eau (Ride.resume, Ride.rejoinStep).
    local md = player:getModData()
    md.DBL_ashore = true
    local dry = Ride.lastDry
    if dry then md.DBL_dryX, md.DBL_dryY = dry.x, dry.y end
    Ride.jumpWatch = { untilMs = Ride.now() + JUMP_WATCH_MS }
    release(player)
    settleCopy(d)
    DBL.log(string.format("jumped from dragon #%d at %.1f,%.1f z=%.2f (ground %d)", d.id, player:getX(), player:getY(),
        player:getZ(), DBL.jumpGround(player:getX(), player:getY(), player:getZ())))   -- 0.10.18 : le vrai sol
end

-- 0.10.17 : après un saut, une fois posé (JUMP_SETTLE_MS au sol) : sur l'eau à l'étage 0, mené à la rive (sans rive ni
-- endroit sec connu : nouvel essai toutes les JUMP_RETRY_MS) ; ailleurs, la marque est retirée. Mené à la rive, remonté,
-- mort, dans un véhicule ou guet trop long : fin du guet (la marque reste à un personnage encore sur l'eau : son retour
-- dans la partie le mènera à la rive).
function Ride.jumpStep(player)
    local w = Ride.jumpWatch
    local now = Ride.now()
    local x, y, z = player:getX(), player:getY(), player:getZ()
    if player:isDead() or Ride.ashore or Ride.dragonId or Ride.passengerOf or player:getVehicle() or now > w.untilMs then
        Ride.jumpWatch = nil
        if not player:isDead() and not Ride.ashore and not DBL.Sim.isWater(x, y) then markAshore(player, false) end
        return
    end
    -- le sol au-dessus de l'étage 7 aussi (toit d'une tour de Louisville : le dragon vole au-dessus des toits)
    local gz = DBL.floorZ(x, y, z, true)
    if z > gz + 0.05 then
        w.groundAt = nil
        return
    end
    if not w.groundAt then
        w.groundAt = now
        return
    end
    if now - w.groundAt < JUMP_SETTLE_MS then return end
    if gz <= 0 and DBL.Sim.isWater(x, y) then
        if now < (w.tryAt or 0) then return end
        w.tryAt = now + JUMP_RETRY_MS
        if not w.wet then
            w.wet = true
            DBL.log(string.format("landed by parachute on water at %.1f,%.1f", x, y))
        end
        setDown(player, x, y, gz)
        return
    end
    Ride.jumpWatch = nil
    markAshore(player, false)
end

-- Demande à descendre (dragon posé). Le serveur répond « seat » : Ride.finishDismount. (0.9.0 : en vol, avec un
-- parachute de Knox Parachute sur le dos, la même touche fait sauter.)
-- 0.10.26 : le menu clic droit resté ouvert garde son option : descendu entre-temps, elle ne fait plus rien (« dragon
-- disparu » menait le joueur au sol, au pied du toit où il était).
function Ride.dismount(player)
    if Ride.dragonId == nil then return false end
    local d = Ride.getDragon()
    if d and not Ride.isGrounded(d) then
        if DBL.Crafts.canJump(player) then return Ride.jump(player) end
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_LandFirst"))
        return false
    end
    if not d then
        -- 0.10.16 : comme un dragon disparu en vol (posé au sol, ou mené à la rive), plus seulement lâché sur place
        Ride.abort(player, "dragon missing at dismount")
        HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Dismounted"))
        return true
    end
    if pendingIs("dismount") then return false end
    setPending("dismount")
    DBL.toServer("dismount", { i = d.id, x = d.x, y = d.y, z = d.z, g = d.ground or 0 })
    return true
end

-- Le serveur a accepté la descente : à côté du dragon (à sa gauche).
function Ride.finishDismount(player, d)
    release(player)
    local x, y, gz = placeBeside(player, d, 1)
    if DBL.mode() ~= "sp" then
        d.state = "landed"
        d.z = gz + DBL.saddleLevels(d)
        settleCopy(d)
    end
    DBL.log(string.format("dismounted dragon #%d at %.1f,%.1f z=%d", d.id, x, y, gz))
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Dismounted"))
end

-- Le serveur a retiré le siège sans qu'on le demande (il nous a cru partis) : on descend, posé à la
-- verticale sur le sol, sans dégâts.
function Ride.forcedOff(player, d, why)
    release(player)
    local x, y, z = player:getX(), player:getY(), player:getZ()
    local gz = DBL.floorZ(x, y, z, true)      -- 0.10.18 : le toit d'une tour au-dessus de l'étage 7 aussi
    setDown(player, x, y, gz)                 -- 0.10.16 : à la rive au-dessus de l'eau
    settleCopy(d)
    DBL.log(string.format("seat on dragon #%d removed by the server (%s): put down at z=%d", d.id, why, gz))
end

-- Mort, ou dragon disparu : le dragon repart seul (le serveur le fait repartir, ou se poser s'il porte un
-- passager).
function Ride.abort(player, reason)
    local d = Ride.getDragon()
    local id = Ride.dragonId
    DBL.log("ride aborted: " .. tostring(reason))
    if player then
        release(player)
        -- (0.6) dragon disparu en plein vol : posé au sol à la verticale, sans dégâts (comme Ride.forcedOff)
        if not player:isDead() then
            local x, y, z = player:getX(), player:getY(), player:getZ()
            local gz = DBL.floorZ(x, y, z, true)  -- 0.10.18 : le toit d'une tour au-dessus de l'étage 7 aussi
            -- 0.10.16 : et à la rive s'il est sur l'eau (dragon posé sur l'eau, disparu)
            if z > gz + 0.05 or DBL.Sim.isWater(x, y) then setDown(player, x, y, gz) end
        end
    end
    Ride.dragonId = nil
    settleCopy(d)
    if id ~= nil then DBL.toServer("abort", { i = id, why = tostring(reason) }) end
end

-- ---------------------------------------------------------------- passager
-- Demande à monter derrière le dragonnier.
function Ride.board(player, d)
    local ok, why = Ride.canBoard(player, d)
    if not ok then
        HaloTextHelper.addBadText(player, getText(why))
        DBL.log("cannot board: " .. tostring(why))
        return false
    end
    if pendingIs("board") then return false end
    setPending("board")
    DBL.toServer("board", { i = d.id })
    return true
end

-- Le serveur a donné le siège arrière à ce joueur.
function Ride.boardBegin(player, d)
    player:StopAllActionQueue()
    freshMount(player)
    Ride.passengerOf = d.id
    Ride.lastMs = nil
    Ride.wasNoClip = player:isNoClip()
    setNoClip(player, true)
    lockControls(player, true)
    seatPassenger(player, d)
    setRidingPose(player, true)
    sit(player)
    player:getModData().DBL_passenger = d.id
    keepFlags(player)
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Boarded"))
    DBL.log(string.format("boarded dragon #%d behind rider #%s", d.id, tostring(d.r)))
end

-- Demande à descendre (passager, dragon posé).
function Ride.leave(player)
    if Ride.passengerOf == nil then return false end      -- 0.10.26 : comme Ride.dismount
    local d = Ride.getPassengerDragon()
    if not d then
        Ride.dropPassenger(player, "dragon missing")
        return true
    end
    if not (d.state == "landed" or Ride.isGrounded(d)) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_LandFirst"))
        return false
    end
    if pendingIs("leave") then return false end
    setPending("leave")
    DBL.toServer("leave", { i = d.id })
    return true
end

-- Le passager n'a plus de siège (il est descendu, le cavalier aussi, ou le dragon s'est posé sans
-- cavalier) : à côté du dragon, à sa droite.
function Ride.leaveDone(player, d)
    release(player)
    local x, y, gz = placeBeside(player, d, -1)
    DBL.log(string.format("passenger got off dragon #%d at %.1f,%.1f z=%d", d.id, x, y, gz))
    HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Dismounted"))
end

-- Le dragon du passager a disparu de notre vue : il descend, posé au sol à la verticale.
function Ride.dropPassenger(player, why)
    local id = Ride.passengerOf
    release(player)
    local x, y, z = player:getX(), player:getY(), player:getZ()
    local px, py, pz = DBL.Sim.passengerGround(x, y, z)   -- 0.10.15 : au sol, pas sur un toit plat
    setDown(player, px, py, pz)                           -- 0.10.16 : ni sur l'eau
    DBL.log("passenger seat dropped: " .. tostring(why))
    if id ~= nil then DBL.toServer("abort", { i = id, why = tostring(why) }) end
end

-- ---------------------------------------------------------------- réponses du serveur
-- Les sièges du dragon d ont changé (message « seat », ou état plus récent) : ce joueur monte ou descend.
-- 0.10.26 : pas en voiture non plus. Le serveur le contrôle quand il lit la demande (Sim.canMount, canBoard), mais un serveur
-- figé peut la lire avant l'entrée en voiture, faite entre-temps chez le joueur : il se retrouvait en selle et au volant.
-- Ni à cheval (Sim.onHorse).
local function canSit(player)
    return Ride.dragonId == nil and Ride.passengerOf == nil and not player:isDead() and not player:getVehicle()
        and not DBL.Sim.onHorse(player)
end

function Ride.onSeat(d)
    local player = DBL.me()
    if not player or not d then return end
    local me = DBL.netId(player)
    local free = canSit(player)
    local near = DBL.dist2(player:getX(), player:getY(), d.x, d.y) <= SEAT_MAX_DIST
    -- siège du dragonnier
    if Ride.dragonId == d.id and d.r ~= me then
        if pendingIs("dismount") or lateIs("dismount") then
            Ride.pending, Ride.late = nil, nil
            Ride.finishDismount(player, d)
        elseif pendingIs("jump") or lateIs("jump") then
            Ride.pending, Ride.late = nil, nil
            Ride.finishJump(player, d)
        else
            Ride.forcedOff(player, d, "rider seat taken back")
        end
    elseif d.r ~= nil and d.r == me and Ride.dragonId ~= d.id then
        if pendingIs("mount") then Ride.pending = nil end
        if free and near then
            Ride.begin(player, d)
        else
            DBL.log(string.format("rider seat on dragon #%d refused here (busy or %.0f tiles away)", d.id,
                DBL.dist2(player:getX(), player:getY(), d.x, d.y)))
            DBL.toServer("abort", { i = d.id, why = DBL.Net.SEAT_REFUSED })
        end
    end
    -- siège du passager
    if Ride.passengerOf == d.id and d.p ~= me then
        if pendingIs("leave") then Ride.pending = nil end
        Ride.leaveDone(player, d)
    elseif d.p ~= nil and d.p == me and Ride.passengerOf ~= d.id then
        if pendingIs("board") then Ride.pending = nil end
        if canSit(player) and near then
            Ride.boardBegin(player, d)
        else
            DBL.toServer("abort", { i = d.id, why = DBL.Net.SEAT_REFUSED })
        end
    end
end

-- Refus du serveur : la demande en attente est oubliée.
-- 0.10.14 : un refus arrivé après les PENDING_MS d'attente est celui de la demande déjà oubliée (Ride.late, la plus
-- ancienne : le serveur répond dans l'ordre). Jusqu'à la 0.10.13 elle restait « en retard » 15 s, et une selle reprise
-- par le serveur dans ce délai passait pour la réponse au saut refusé : le cavalier était lâché en l'air.
function Ride.onAnswer(c, ok)
    if ok then return end
    if Ride.late ~= nil and Ride.late.c == c then
        Ride.late = nil
    elseif pendingIs(c) then
        Ride.pending = nil
    end
end

-- ---------------------------------------------------------------- souffle de feu
-- 0.4 : le souffle demande le palier 2 de la compétence, attend le délai du palier (6, 4 ou 3 s) et une charge.
-- Ce jeu montre tout de suite les flammes (DBL_Fire.lua) ; le serveur vérifie, choisit les zombies touchés et
-- répond (« bres » au cavalier, « breathFx » aux autres) : chaque jeu enflamme ceux qu'il contrôle. En solo, le
-- serveur est ici et les enflamme tout de suite. Vrais incendies : palier 5 (et l'option « Le souffle brûle »).
function Ride.breathe(player)
    local d = Ride.getDragon()
    if not d then return end
    local t = Skill.tier(player)
    if not Skill.canBreathe(t) then
        hint(player, "IGUI_DBL_BreathLocked")
        return
    end
    local now = DBL.ms() / 1000
    if now < Ride.breathReady then
        -- 0.10.27 : trop tôt, rien ne le disait. Pas pendant le jet lui-même (une touche appuyée deux fois).
        if Ride.breathReady - now < Skill.breathCooldown(t) - 1.2 then hint(player, "IGUI_DBL_BreathTooSoon") end
        return
    end
    local info = Dragon.info(d)
    if info and (info.charges or 1) < 1 then
        hint(player, "IGUI_DBL_NoCharge")
        return
    end
    local fed, why = Needs.canBreathe(info)                 -- 0.5 : affamé (faim > 0,8), il ne souffle plus
    if not fed then
        hint(player, why)
        return
    end
    Ride.breathReady = now + Skill.breathCooldown(t)
    -- multijoueur : la charge est retirée tout de suite à l'écran ; le serveur renvoie le vrai nombre (« bres »,
    -- « dst ») ; sans réponse (message perdu, souffle ignoré), elle est rendue après 2 s (Ride.checkPrediction)
    if info and DBL.mode() == "client" then
        info.charges = math.max(0, (info.charges or 1) - 1)
        Ride.predicted = { id = d.id, at = DBL.ms() }
    end
    local alt = d.z
    local reach = Dragon.breathReach(d, alt - (d.ground or 0))      -- (8 + 0,8 par étage) × robe (Noir + 15 %)
    -- le cône part de la gueule de la forme : la forme actuelle part du dragon (0), l'Élancé 0,64 case plus loin
    local shift = Robes.mouthShift(d)
    local ox, oy = d.x + d.hx * shift, d.y + d.hy * shift
    local gx, gy = ox + d.hx * reach * 0.75, oy + d.hy * reach * 0.75
    local gz = DBL.floorZ(gx, gy, alt, true)      -- 0.10.20 : sur le toit d'une tour au-dessus de l'étage 7 aussi
    -- flammes, lumières, sons, feux au sol (option) : DBL_Fire.lua ; le jet suit la gueule et le dragon
    local fx = DBL.Fire and DBL.Fire.breath(d, gx, gy, gz, 1.2, {}) or nil
    -- vrais feux du jeu sur les bâtiments, arbres, clôtures et herbes touchés (palier 5 et option) : ce jeu
    -- choisit les cases (il connaît la carte autour du cavalier), le serveur vérifie et les allume
    local targets = {}
    if Skill.realFires(t) and DBL.sandbox("BreathBurns", true) then
        for _, tg in ipairs(Ride.burnTargets(player, d, alt, reach)) do
            table.insert(targets, { x = tg.x, y = tg.y, z = tg.z, k = tg.kind, d = tg.dist })
        end
    end
    Ride.lastBreathN = nil
    DBL.toServer("breath", { i = d.id, x = gx, y = gy, z = gz, a = d.hx, b = d.hy, r = reach, t = targets,
                             ox = ox, oy = oy })
    -- solo : la réponse du serveur (même machine) est déjà là ; les petites flammes au sol de ce souffle comptent
    -- dans la même limite de zombies que le souffle (DBL_Fire.lua, Fire.capGroundFires)
    if fx then
        local maxZ = Dragon.breathMaxZombies(d)
        fx.zombieBudget = math.max(0, maxZ - (Ride.lastBreathN or maxZ))
    end
    DBL.log(string.format("fire breath: reach %.1f, level %s, %d real fire target(s)", reach, tostring(t), #targets))
end

-- Charge retirée à l'avance sans réponse du serveur depuis 2 s : rendue (le serveur a ignoré le souffle, ou le
-- message s'est perdu ; sinon le joueur se verrait refuser sa dernière vraie charge).
function Ride.checkPrediction()
    local pr = Ride.predicted
    if not pr or DBL.ms() - pr.at < PREDICT_MS then return end
    Ride.predicted = nil
    local info = DBL.NetClient and DBL.NetClient.mine
    if info and info.id == pr.id then
        info.charges = math.min(info.chargesMax or Dragon.chargesMax(info), (info.charges or 0) + 1)
        DBL.log("fire breath: no answer from the server, predicted charge given back")
    end
end

-- Réponse du serveur au souffle de ce cavalier : les zombies qu'il a choisis (multijoueur : ce jeu enflamme ceux
-- qu'il contrôle) et les charges qui restent.
function Ride.onBreathResult(args)
    local d = Ride.getDragon()
    local info = d and Dragon.info(d)
    local ch = DBL.Net.num(args.ch)
    if info and ch and DBL.mode() == "client" then info.charges = ch end
    Ride.predicted = nil
    Ride.lastBreathN = DBL.Net.num(args.n)
    local burned = 0
    if DBL.NetClient and DBL.NetClient.igniteIds then burned = DBL.NetClient.igniteIds(args.zs) end
    DBL.log(string.format("fire breath accepted: %s zombie(s) chosen by the server, %d set on fire here, %s charge(s) left",
        tostring(args.n), burned, tostring(ch)))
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
    -- chaque case dont le centre est dans le cône (±28°, de 1,5 case à la portée) ; dist = distance le long du
    -- jet. (Jusqu'en 0.3, le cône était parcouru par pas d'une case le long du jet et en travers : avec un cap en
    -- diagonale, des cases étaient sautées, par exemple un arbre droit devant ; banc multijoueur 0.4, graine 7.)
    local cosA = math.cos(math.rad(28))
    local r = math.ceil(reach)
    local shift = Robes.mouthShift(d)                      -- (le cône part de la gueule de la forme, 0.4.3)
    local ox, oy = d.x + d.hx * shift, d.y + d.hy * shift
    local cx, cy = math.floor(ox), math.floor(oy)
    for x = cx - r, cx + r do
        for y = cy - r, cy + r do
            local dx, dy = x + 0.5 - ox, y + 0.5 - oy
            local l = math.sqrt(dx * dx + dy * dy)
            local dist = dx * d.hx + dy * d.hy
            if dist >= 1.5 and l <= reach and dist >= l * cosA then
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
        end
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

-- ---------------------------------------------------------------- toits
-- Étage où doivent passer les pieds du dragon : un au-dessus du plus haut étage occupé (toit, mur d'étage)
-- sous lui, au-dessus de son sol `ground`. Renvoie deux valeurs (ou nil) : sous le cavalier et la tête du
-- dragon (obligatoire), et sur le trajet de la prochaine seconde (pour monter avant d'arriver). Test 0.2.2 :
-- à hauteur d'un toit, le jeu croit le cavalier dans le bâtiment (toit retiré, ou dessiné par-dessus lui).
-- 0.10.21 : à l'arrêt, devant lui = la direction des touches (ix, iy) ; sinon, arrêté contre un mur (Ride.update), il
-- ne le voyait plus et repartait dedans. 0.10.23 : underOnly, la colonne sous la selle seulement (dragon retenu au sol,
-- Ride.update).
function Ride.clearance(d, ground, ix, iy, underOnly)
    local s = Ride.seat or d
    local scanTo = math.max(math.floor(d.z) + 6, DBL.MAX_ALT + 1)
    local function feetAt(x, y)
        local top = DBL.occupiedTop(x, y, ground + 1, scanTo)
        return top and (top + 1) or nil
    end
    local function maxOf(a, b) if a == nil then return b elseif b == nil then return a end return math.max(a, b) end
    local hard = feetAt(s.x, s.y)
    if underOnly then return hard, nil end
    local ahead = nil
    local vx, vy = Ride.vx or 0, Ride.vy or 0
    local v = math.sqrt(vx * vx + vy * vy)
    local ux, uy = nil, nil
    if v > 0.5 then
        ux, uy = vx / v, vy / v
    elseif ix and iy and (ix ~= 0 or iy ~= 0) then
        local l = math.sqrt(ix * ix + iy * iy)
        ux, uy = ix / l, iy / l
    end
    if ux then
        hard = maxOf(hard, feetAt(d.x + ux * 1.5, d.y + uy * 1.5))
        for _, dist in ipairs({ 3.0, 3.0 + v * 0.45, 3.0 + v * 0.9 }) do
            ahead = maxOf(ahead, feetAt(d.x + ux * dist, d.y + uy * dist))
        end
    end
    return hard, ahead
end

-- ---------------------------------------------------------------- état du dragon monté vers le serveur
-- Multijoueur seulement (en solo, le serveur lit directement le dragon). 10 fois par seconde en vol, 2 fois
-- posé, et tout de suite quand le dragon se pose ou décolle. Numéro q croissant : le serveur ignore un
-- message arrivé après un plus récent.
Ride.sent = { n = 0, since = 0 }
function Ride.sendRide(d, grounded)
    if DBL.mode() ~= "client" then return end
    local now = DBL.ms()
    local changed = Ride.sentGrounded ~= grounded
    if not changed and now < Ride.sendAt then return end
    Ride.sentGrounded = grounded
    -- prochain envoi : 100 ms après le précédent PRÉVU (pas après cette image), pour tenir 10 par seconde
    -- quelle que soit la cadence des images ; recalé si on a pris du retard (pause, image très lente)
    local period = grounded and RIDE_GROUND_MS or RIDE_FLY_MS
    if changed or now - Ride.sendAt > period then Ride.sendAt = now end
    Ride.sendAt = Ride.sendAt + period
    Ride.q = Ride.q + 1
    DBL.toServer("ride", { i = d.id, q = Ride.q, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy,
                           u = Ride.vx, w = Ride.vy, m = Ride.motion, f = Ride.flapRate, g = d.ground or 0 })
    local s = Ride.sent
    if s.since == 0 then s.since = now end
    s.n = s.n + 1
    if now - s.since >= 5000 then
        DBL.log(string.format("ride sent: %d message(s) in %.1f s (%.1f/s), dragon #%d z=%.2f %s",
            s.n, (now - s.since) / 1000, s.n * 1000 / (now - s.since), d.id, d.z, grounded and "landed" or "flying"))
        s.n, s.since = 0, now
    end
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
    if player:isDead() then
        layDead(player)
        Ride.abort(nil, "rider dead")
        return
    end

    -- test en jeu : de combien le jeu a fait descendre le cavalier pendant sa mise à jour (journal toutes les 5 s)
    local drop = (Ride.seat and Ride.seat.z or d.z) - player:getZ()
    Ride.maxDrop = math.max(Ride.maxDrop or 0, drop)
    Ride.dropLog = (Ride.dropLog or 0) + 1
    if Ride.dropLog >= 300 then
        DBL.log(string.format("rider pinned: game fall drop max %.3f levels over the last %d frames (z=%.2f)",
            Ride.maxDrop, Ride.dropLog, d.z))
        Ride.dropLog, Ride.maxDrop = 0, 0
    end

    local ms = DBL.ms()
    local dt = Ride.lastMs and (ms - Ride.lastMs) / 1000 or 0
    Ride.lastMs = ms
    dt = math.min(math.max(dt, 0), 0.1)
    if isGamePaused() then dt = 0 end

    -- touches de déplacement du jeu : avant = haut de l'écran (nord-ouest), etc.
    local core = getCore()
    local ix, iy = 0, 0
    -- 0.10.24 : un cavalier endormi ne pilote pas (les touches du dragon l'étaient déjà, DBL_Client.lua)
    local awake = not player:isAsleep()
    if awake and gameKeyDown(core, "Forward") then ix, iy = ix - 1, iy - 1 end
    if awake and gameKeyDown(core, "Backward") then ix, iy = ix + 1, iy + 1 end
    if awake and gameKeyDown(core, "Left") then ix, iy = ix - 1, iy + 1 end
    if awake and gameKeyDown(core, "Right") then ix, iy = ix + 1, iy - 1 end
    local il = math.sqrt(ix * ix + iy * iy)
    local moving = il > 0.01
    if moving then ix, iy = ix / il, iy / il end

    local saddle = DBL.saddleLevels(d)
    local up, down = awake and keyDown(Ride.keyUp), awake and keyDown(Ride.keyDown)
    -- descente demandée au serveur (multijoueur) : le dragon reste posé en attendant la réponse
    if pendingIs("dismount") then moving, up, down = false, false, false end
    -- 0.10.20 : jusqu'en haut des tours (floorZ high), pas seulement l'étage 7. Relecture du 2026-12-22, vu en jeu
    -- au-dessus du parking de Louisville (toit plat à l'étage 9) : le sol était l'étage 7, le toit un obstacle (pieds à
    -- l'étage 10) ; le dragon ne s'y posait jamais (pas de descente de selle : « Posez-vous d'abord ») et son plafond
    -- de vol se comptait depuis l'étage 7 (au palier 1, il ne montait plus du tout au-dessus du toit).
    local ground = DBL.floorZ(d.x, d.y, d.z, true)
    d.ground = ground
    local minAlt = ground + saddle
    local t = Skill.tier(player)                    -- palier de la compétence (10 : progression désactivée)

    -- endurance (décidée par le serveur) : épuisé, il descend se poser tout seul ; sous 30 %, il ne décolle pas ;
    -- 0.5 : affamé (faim > 0,8, DBL_Needs.lua), il ne décolle pas non plus
    local info = Dragon.info(d)
    local tired = info ~= nil and info.tired == true
    local block = Dragon.takeOffBlock(info)

    -- toits sous le dragon et sur son chemin : il passe au-dessus (voir Ride.clearance). 0.10.23 : posé et retenu au sol
    -- (ci-dessus), seule compte la colonne sous la selle. Le regard à 1,5 case dans la direction des touches (0.10.21)
    -- comptait une façade proche comme sous lui : il n'était plus « posé », la montée automatique le hissait sur le toit,
    -- et un dragon qui ne peut pas décoller y grimpait (relecture du 2026-12-22, banc hors jeu : endurance 20 %, touches
    -- vers une tour de 29 étages à 1,4 case, z 25,56 en 5 s). Il ne bouge pas au sol : rien devant ne compte.
    local held = (block ~= nil or tired) and d.z <= minAlt + 0.02
    local hardFeet, aheadFeet
    if held then
        hardFeet, aheadFeet = Ride.clearance(d, ground, 0, 0, true)
        -- (relecture de la 0.10.23) encore lancé en se posant, il glissait jusqu'au-dessus de la façade, puis la montée
        -- automatique le hissait sur le toit (banc hors jeu : élan de 6 cases/s, z 29,81). Comme en 0.10.22, son élan
        -- s'arrête devant elle (regard à 1,5 case dans le sens de l'élan), sans qu'elle compte sous lui.
        local wall = Ride.clearance(d, ground, 0, 0)
        if wall ~= nil and (hardFeet == nil or wall > hardFeet) then Ride.vx, Ride.vy = 0, 0 end
    else
        hardFeet, aheadFeet = Ride.clearance(d, ground, moving and ix or 0, moving and iy or 0)
    end
    local overRoof = hardFeet ~= nil and hardFeet + saddle > minAlt + 0.01
    local roofAlt = DBL.skyCap(math.max(minAlt, (hardFeet or 0) + saddle, (aheadFeet or 0) + saddle))
    if block and not overRoof and d.z <= minAlt + 0.02 and (moving or up) then
        moving, up = false, false
        hint(player, block)
    end
    if tired then up, down = false, true end

    -- décollage automatique quand on avance au sol ; 0.10.9 : pas pour un dragon épuisé, qui descend se poser.
    -- Jusqu'à la 0.10.8, la touche « avancer » tenue le faisait remonter dès qu'il descendait sous TAKEOFF_ALT : il
    -- volait sans fin à 0,9 étage au-dessus de la selle sans jamais se poser (le serveur, lui, croyait sa copie posée
    -- et rendait l'endurance ; relecture du 2026-12-18, vu en jeu 42.23.0).
    local alt = d.z
    local liftingOff = (moving or up) and not tired and not overRoof and alt < minAlt + TAKEOFF_ALT
    if liftingOff then
        alt = math.min(minAlt + TAKEOFF_ALT, alt + CLIMB_RATE * 1.2 * dt)
    elseif up then
        alt = alt + CLIMB_RATE * dt
    elseif down then
        alt = alt - CLIMB_RATE * dt
    end
    -- plafond : le palier au-dessus du sol, ou ce qu'il faut pour les toits ;
    -- au-dessus (le sol vient de baisser, ou le palier est plus bas), il redescend doucement
    local maxAlt = Skill.maxAlt(t)
    local cap = math.max(ground + maxAlt + saddle, roofAlt)
    if alt > cap then alt = math.max(cap, math.min(alt, d.z) - CLIMB_RATE * dt) end
    -- 0.10.21 : jamais au-dessus de l'étage 31, où le jeu laisse le cavalier (DBL.skyCap)
    alt = DBL.skyCap(math.max(minAlt, alt))
    -- montée automatique (plus rapide que la descente : on ne peut pas descendre dans un toit)
    local autoClimb = alt < roofAlt - 0.01
    if autoClimb then
        alt = math.min(roofAlt, alt + AUTO_CLIMB * dt)
        Ride.roofLogAt = Ride.roofLogAt or 0
        if DBL.ms() >= Ride.roofLogAt then
            Ride.roofLogAt = DBL.ms() + 2000
            DBL.log(string.format("roof ahead or below: feet must clear level %d, climbing from z=%.2f",
                math.max(hardFeet or 0, aheadFeet or 0), d.z))
        end
    end
    local grounded = not overRoof and alt <= minAlt + 0.02

    -- vitesse (avec inertie) : × palier ; la course en vol vient au palier 3
    local speed = SPEED * DBL.sandbox("FlightSpeed", 1.0) * Skill.speedMult(t) * Robes.stats(d).speed   -- Gris + 15 %
        * Needs.speedMult(info)                                                          -- 0.5 : blessé × 0,8
    if Skill.canRun(t) and Ride.running(player) then
        speed = speed * RUN_BOOST
    end
    if DBL.mode() ~= "sp" then speed = math.min(speed, MP_SPEED_MAX) end
    local tvx, tvy = 0, 0
    if moving and not grounded then tvx, tvy = ix * speed, iy * speed end
    -- 0.10.21 : un toit sous lui ou à 1,5 case devant, plus haut que ses pieds : il s'arrête et monte (avant : 30 % de
    -- sa vitesse ; contre la façade d'une tour de 29 étages, il y entrait en montant : banc multijoueur, scénario tt)
    if hardFeet and alt < DBL.skyCap(hardFeet + saddle) - 0.05 then
        tvx, tvy = 0, 0
        Ride.vx, Ride.vy = 0, 0
    end
    local k = math.min(1, dt * 2.2)
    Ride.vx = Ride.vx + (tvx - Ride.vx) * k
    Ride.vy = Ride.vy + (tvy - Ride.vy) * k
    local v = math.sqrt(Ride.vx * Ride.vx + Ride.vy * Ride.vy)
    if v > 0.4 then d.hx, d.hy = Ride.vx / v, Ride.vy / v
    elseif moving then d.hx, d.hy = ix, iy end

    d.x = d.x + Ride.vx * dt
    d.y = d.y + Ride.vy * dt
    if dt > 0 then Ride.vz = (alt - d.z) / dt end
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
    -- multijoueur : le serveur peut couper le no-clip (ExtraInfo, changement de rôle, recherche 06 § 5)
    if DBL.mode() == "client" then setNoClip(player, true) end
    if player:isSneaking() then player:setSneaking(false) end
    Ride.sendRide(d, grounded)
    Ride.sitCheck = (Ride.sitCheck or 0) + dt
    if Ride.sitCheck > 0.5 then
        Ride.sitCheck = 0
        -- test en jeu : le cavalier s'est-il relevé en vol ? (journal limité)
        if not player:isSitOnGround() then
            Ride.stoodUp = (Ride.stoodUp or 0) + 1
            if Ride.stoodUp == 1 or Ride.stoodUp % 20 == 0 then
                DBL.log(string.format("rider was standing: sat down again (x%d ; %s)", Ride.stoodUp, standingInfo(player)))
            end
        end
        lockControls(player, true)
        dropWalk(player)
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

-- Le passager, à chaque image : sur son siège, assis, commandes coupées.
function Ride.updatePassenger(player)
    if not player or not Ride.passengerOf then return end
    local d = Ride.getPassengerDragon()
    if not d then Ride.dropPassenger(player, "dragon missing"); return end
    if player:isDead() then                       -- OnPlayerDeath rend le siège
        if not Ride.laid then layDead(player) end
        Ride.laid = true
        return
    end
    Ride.laid = nil
    local ms = DBL.ms()
    local dt = Ride.lastMs and (ms - Ride.lastMs) / 1000 or 0
    Ride.lastMs = ms
    dt = math.min(math.max(dt, 0), 0.1)
    if isGamePaused() then dt = 0 end
    seatPassenger(player, d)
    if DBL.mode() == "client" then setNoClip(player, true) end
    if player:isSneaking() then player:setSneaking(false) end
    Ride.sitCheck = (Ride.sitCheck or 0) + dt
    if Ride.sitCheck > 0.5 then
        Ride.sitCheck = 0
        lockControls(player, true)
        dropWalk(player)
        sit(player)
    end
end

-- ---------------------------------------------------------------- les autres joueurs montés (multijoueur)
-- Cases manquantes à l'étage zi autour de (x, y). Le jeu retire du monde un joueur distant dont la case
-- (x, y, étage) n'existe pas (PlayerPacket.processClient) : au-dessus d'un champ, un cavalier serait
-- invisible. createNewGridSquare crée la case si son morceau de carte est chargé (sinon nil), comme le jeu
-- quand on construit à l'étage (ISBuildingObject.lua).
-- (0.6.1) Sous chaque case d'air, les cases manquantes jusqu'à l'étage 1. Le jeu (42.22.2,
-- FBORenderCutaways$ChunkLevelData.calculateOccludingSquares) prend une case d'étage pour un plancher qui cache
-- le sol vu derrière elle si elle bloque la vue vers le bas (getVisionMatrix(0, 0, -1)) OU si la case juste en
-- dessous n'existe pas ; le sol caché n'est plus dessiné (FBORenderOcclusion.isOccluded) et reste noir. À
-- l'étage 1, la case d'en dessous est le sol : rien. À partir de l'étage 2, au-dessus d'une rue, nos cases
-- vides faisaient une traînée de taches noires au sol (essai en jeu du 2026-12-04, vidéo du joueur). Une seule
-- lecture de plus par case quand la colonne est déjà faite ; une colonne laissée incomplète (0.6.0) est
-- complétée au passage.
local function fillBelow(cell, x, y, zi)
    local made = 0
    for z = zi - 1, 1, -1 do
        if cell:getGridSquare(x, y, z) == nil then
            if cell:createNewGridSquare(x, y, z, true) then made = made + 1 end
        end
    end
    return made
end

local function squaresAround(cell, x, y, zi)
    if zi < 1 then return 0 end
    local fx, fy = math.floor(x), math.floor(y)
    local made = 0
    for dx = -PIN_RADIUS, PIN_RADIUS do
        for dy = -PIN_RADIUS, PIN_RADIUS do
            local sx, sy = fx + dx, fy + dy
            local sq = cell:getGridSquare(sx, sy, zi)
            if sq == nil then
                sq = cell:createNewGridSquare(sx, sy, zi, true)
                if sq then made = made + 1 end
            end
            if sq and zi >= 2 and cell:getGridSquare(sx, sy, zi - 1) == nil then
                made = made + fillBelow(cell, sx, sy, zi)
            end
        end
    end
    return made
end

-- Où le jeu peut recevoir la position d'un joueur monté :
--   - autour du siège affiché. Les cases créées restent : tout le chemin déjà parcouru, à ses étages, est
--     couvert, ce qui suffit pour un joueur dont la position arrive EN RETARD sur notre dragon (passager) ;
--   - un peu devant : la position d'un cavalier arrive jusqu'à 150 ms EN AVANCE sur notre dragon (montré avec
--     150 ms de retard), plus haut s'il monte, plus bas s'il descend. Point visé : siège + vitesse × 0,25 s
--     (en x, y et z), à l'étage de ce point et à celui du siège ;
--   - dragon posé ou qui décolle : aussi l'étage au-dessus (un décollage monte tout de suite de 0,9 étage).
-- Test (banc privé, 100 ms de latence) : sans la vitesse verticale, le cavalier était retiré du monde
-- chez les autres à chaque montée ou descente. Environ 3 à 5 cases créées par case parcourue.
local VZ_SQUARES_MAX = AUTO_CLIMB + 1     -- (0.6) étages/s au plus pour viser les cases d'en haut ou d'en bas
local function ensureSquares(s, vx, vy, vz, lifting)
    local cell = getCell()
    if not cell then return 0 end
    -- (0.6) un sol qui monte d'un coup (alt = minAlt) donne une vitesse verticale d'une image de 30 à 60 étages/s : des
    -- cases étaient créées jusqu'à 15 étages trop haut (et l'étage le plus haut de ce morceau de carte gardé)
    vz = math.max(-VZ_SQUARES_MAX, math.min(VZ_SQUARES_MAX, vz or 0))
    local zi = math.floor(s.z)
    local made = squaresAround(cell, s.x, s.y, zi)
    local ax, ay, az = s.x + vx * PIN_AHEAD, s.y + vy * PIN_AHEAD, s.z + vz * PIN_AHEAD
    local levels = { [zi] = true }
    levels[math.floor(az - PIN_MARGIN)] = true
    levels[math.floor(az + PIN_MARGIN)] = true
    if lifting then levels[zi + 1] = true end
    local moving = vx * vx + vy * vy > 0.25
    for z in pairs(levels) do
        if z ~= zi then made = made + squaresAround(cell, s.x, s.y, z) end
        if moving then made = made + squaresAround(cell, ax, ay, z) end
    end
    return made
end

-- Vitesse affichée du dragon (cases et étages par seconde) : la nôtre si nous le pilotons, sinon celle de
-- la copie ; et s'il est posé ou décolle (motion du cavalier).
local function velocityOf(d)
    if Ride.dragonId == d.id then
        return Ride.vx or 0, Ride.vy or 0, Ride.vz or 0, Ride.motion == "ground" or Ride.motion == "takeoff"
    end
    return d.vx or 0, d.vy or 0, d.vz or 0, d.motion == "ground" or d.motion == "takeoff"
end

-- 0.10.22 : la copie d'un autre joueur monté reste assise. Le jeu envoie l'état assis quand le joueur s'assoit ou se
-- relève, pas ensuite : une copie remise à zéro (resetState : gel du serveur, image très lente chez nous, copie retirée
-- du monde puis revenue) restait debout sur le dragon tant que son joueur ne changeait pas d'état, et « marchait » vers
-- sa position du réseau pendant le vol (état « movement », bruits de pas dans le ciel). Essai en partie hébergée
-- (42.23.0, 2026-12-22) : après un gel de 9,5 s du serveur, les deux copies debout (Bob_Idle, Bob_Walk en vol) plus de
-- 15 minutes, leurs joueurs assis.
-- Deux parades. 1) La pose : la variable DBL_RideCopy, posée sur ces copies seulement, choisit Bob_IdleDriving dans les
-- états idle, movement, run, sprint et de virage (media/AnimSets/player/*/DBL_RideCopy_*.xml) : la copie paraît assise
-- quel que soit son état. 2) L'état : une copie qui n'est plus assise depuis RESEAT_MS est rassise chez nous par
-- EventSitOnGround. Le jeu ne l'assoit que depuis « idle » (actiongroups/player/idle/to_sitonground.xml ;
-- movement/to_idle.xml demande isMoving faux) ; setMoving(false) n'y change rien en vol : mesuré image par image, le
-- jeu reprend isMoving du réseau à chaque position reçue, la copie reste en « movement » jusqu'à l'arrêt du dragon,
-- puis elle s'assoit (5 à 9 s d'un vol en ligne droite) ; dragon immobile, en 0,6 s. Une descente n'attend pas
-- RESEAT_MS : le serveur envoie « seat » à tous dès qu'il l'accepte (seatChanged), et le joueur ne se relève qu'après
-- l'avoir reçu ; son état fait un trajet de plus jusqu'à nous. Mais les commandes du mod et les paquets du jeu ne
-- prennent pas le même chemin : si « seat » arrive plus de RESEAT_MS après l'état « relevé » (paquet perdu, renvoyé),
-- ou si le jeu du joueur a refusé le siège (il ne s'est jamais assis), la copie est rassise ici et aucun état
-- « relevé » ne viendra plus : elle restait assise à l'endroit de la selle (relecture de la 0.10.22, banc). Une copie
-- rassise par nous est donc relevée par nous quand son joueur n'est plus sur un dragon (forceGetUp, comme le jeu pour
-- son propre joueur : ISSitOnGround.lua), et DBL_RideCopy est remise à faux (Ride.pinRemotes).
local function keepSeated(p, id, now)
    if p:isSitOnGround() then
        Ride.standing[id] = nil
        return
    end
    local since = Ride.standing[id]
    if not since then
        Ride.standing[id] = now
        return
    end
    if now - since < RESEAT_MS then return end
    p:setMoving(false)
    p:setVariable("forceGetUp", false)
    p:reportEvent("EventSitOnGround")
    Ride.reseated[id] = true
    if DBL.logOn() then
        DBL.logEvery("reseat" .. tostring(id), 5000, string.format(
            "remote player #%s standing on a dragon for %.1f s: sit event sent (it sits once its dragon stops; "
            .. "pose kept by DBL_RideCopy)", tostring(id), (now - since) / 1000))
    end
end

-- 0.10.22 : copies relevées par nous (voir keepSeated) : forceGetUp remis à faux une fois debout, ou après GETUP_MS
-- (resté vrai, il relèverait la copie à la prochaine montée de son joueur).
local function endGetUps(now)
    local done = {}
    for id, t in pairs(Ride.gettingUp) do
        local p = DBL.playerByNetId(id)
        if not p or not p:isSitOnGround() or now - t > GETUP_MS or Ride.remote[id] then table.insert(done, id) end
    end
    for _, id in ipairs(done) do
        Ride.gettingUp[id] = nil
        local p = DBL.playerByNetId(id)
        if p then p:setVariable("forceGetUp", false) end
    end
end

-- La copie d'un autre joueur monté est posée sur le siège du dragon que NOUS voyons, à la bonne hauteur
-- (le jeu ne reçoit que l'étage entier, et avec retard), tournée comme lui, avec la pose de cavalier (la
-- variable DBL_Riding n'est pas transmise par le jeu : chacun la pose lui-même, recherche 06 § 6).
local function pinRemote(id, d, role, seen)
    local p = DBL.playerByNetId(id)
    if not p or p:isLocalPlayer() then return end
    seen[id] = true
    local s
    if role == "rider" then s = DBL.Render.saddleWorld(d) else s = Ride.passengerSeat(d) end
    local vx, vy, vz, lifting = velocityOf(d)
    local made = ensureSquares(s, vx, vy, vz, lifting)
    Ride.squaresMade = Ride.squaresMade + made
    hold(p, s.x, s.y, s.z)
    face(p, d)
    p:setVariable("DBL_Riding", true)
    p:setVariable("DBL_RideCopy", true)      -- 0.10.22 : la pose dans tous les états (voir keepSeated)
    if not Ride.remote[id] then
        Ride.remote[id] = true
        DBL.log(string.format("remote %s #%d seen on dragon #%d", role, id, d.id))
    end
    keepSeated(p, id, DBL.ms())     -- 0.10.22
    if DBL.logOn() then                       -- (0.6 : le texte n'est plus fabriqué à chaque image sans journal)
        DBL.logEvery("remotepin" .. tostring(id), 5000, string.format(
            "remote %s #%d pinned on dragon #%d at %.1f,%.1f z=%.2f (squares created so far: %d)",
            role, id, d.id, s.x, s.y, s.z, Ride.squaresMade))
    end
end

function Ride.pinRemotes()
    local me = DBL.myId()
    local seen = {}
    for _, d in ipairs(DBL.viewDragons()) do
        if d.state ~= "away" then
            if d.r ~= nil and d.r ~= me then pinRemote(d.r, d, "rider", seen) end
            if d.p ~= nil and d.p ~= me then pinRemote(d.p, d, "passenger", seen) end
        end
    end
    local gone = {}
    for id in pairs(Ride.remote) do
        if not seen[id] then table.insert(gone, id) end
    end
    local now = DBL.ms()
    endGetUps(now)
    for _, id in ipairs(gone) do
        Ride.remote[id] = nil
        local p = DBL.playerByNetId(id)
        Ride.standing[id] = nil
        -- clearVariable n'est pas transmis : on remet false (recherche 06 § 6)
        if p then
            p:setVariable("DBL_Riding", false)
            p:setVariable("DBL_RideCopy", false)
            -- 0.10.22 : rassise par nous, encore assise : son joueur est debout, aucun état « relevé » ne viendra plus
            if Ride.reseated[id] and p:isSitOnGround() then
                p:setVariable("forceGetUp", true)
                Ride.gettingUp[id] = now
                DBL.log("remote player #" .. tostring(id) .. " seated by us, off the dragon: getting it up")
            end
        end
        Ride.reseated[id] = nil
        DBL.log("remote player #" .. tostring(id) .. " no longer on a dragon")
    end
end

-- ---------------------------------------------------------------- le joueur de CE jeu, visible en vol
-- Le jeu ne dessine un personnage que si SA CASE est à l'écran (FBORenderCell.renderPlayer, jeu 42.22.2 :
-- getCurrentSquare() non nil, isOnScreen() → IsoGridSquare.IsOnScreen, calculé à l'étage de la CASE et pas à
-- celui du personnage, puis getLightInfo non nil). Au-dessus d'un champ ou d'une rue, il n'y a pas de case à
-- l'étage du cavalier : sa case est celle du sol (IsoMovingObject.setCurrentSquareFromPosition descend jusqu'à
-- la première case qui existe), placée à l'écran autant d'étages plus bas. La caméra suit le cavalier : haut
-- dans le ciel (4 étages environ, selon le zoom), la case du sol sort de l'écran et le jeu ne dessine plus le
-- cavalier, seulement le dragon (trouvé avec Knox Parachute, test en jeu du 2026-11-29 : parachutiste invisible
-- au-dessus de la rue de z = 8,6 à 4 environ). Et près d'un toit, la case descendue peut être celle d'une
-- pièce sous le toit : le jeu croit alors le cavalier dans le bâtiment (0.2.3).
-- On crée donc les cases vides autour du siège, à son étage et sur sa route, comme pour les montés des autres
-- joueurs (ensureSquares) ; une case sans sol ne change rien au vol (le cavalier est tenu sur la selle).
function Ride.keepVisible(player)
    if not player or player:isDead() then return end
    local d
    if Ride.dragonId then d = Ride.getDragon() elseif Ride.passengerOf then d = Ride.getPassengerDragon() end
    if not d then return end
    local s = { x = player:getX(), y = player:getY(), z = player:getZ() }
    if s.z < 1 then return end
    local vx, vy, vz, lifting = velocityOf(d)
    local made = ensureSquares(s, vx, vy, vz, lifting)
    if made > 0 then
        Ride.ownSquares = (Ride.ownSquares or 0) + made
        DBL.logEvery("ownsquares", 10000, string.format("air squares created around this player in flight: %d (z=%.2f)",
            Ride.ownSquares, s.z))
    end
end

-- ---------------------------------------------------------------- chargement, retour en jeu
-- Solo : après le chargement d'une partie sauvegardée en plein vol, on remonte en selle.
-- Multijoueur : on ne remonte pas (le serveur a posé le dragon et libéré le siège) ; si le personnage
-- revient en l'air (sauvegardé en vol), il est reposé au sol à la verticale, sans dégâts (Ride.rejoinStep).
-- 0.10.16 : revenu sur l'eau (coupé en vol au-dessus d'un fleuve, ou pendant qu'il était mené à la rive, solo
-- compris), il est mené à la rive (Ride.rejoinStep).
function Ride.resume(player)
    -- un nouveau personnage (multijoueur : réapparu après une mort, dans la même partie Lua) : la marche vers la rive
    -- du précédent n'est pas la sienne (relecture du 2026-12-21 : il aurait été tiré vers l'ancienne rive)
    Ride.ashore, Ride.rejoinUntil, Ride.rejoinTryAt, Ride.jumpWatch, Ride.lastDry = nil, nil, nil, nil, nil
    local md = player:getModData()
    local wasAshore = md.DBL_ashore == true
    md.DBL_ashore = nil
    if DBL.mode() ~= "sp" then
        Ride.rejoinFrom = md.DBL_mounted or md.DBL_passenger
        Ride.rejoinPassenger = md.DBL_mounted == nil and md.DBL_passenger ~= nil   -- 0.10.15 (Ride.rejoinStep)
        md.DBL_mounted, md.DBL_passenger = nil, nil
        -- envoyé à la première image (onTick) : un envoi fait pendant OnCreatePlayer n'arrive jamais au serveur
        -- (42.22.2, banc de pz-modkit : la copie du serveur gardait l'ancien dragon)
        Ride.keepLater = true
        -- seulement pour un personnage sauvegardé sur un dragon : les autres gardent leurs chutes normales
        -- (escaliers, cordes, saut d'une fenêtre juste après la connexion)
        if Ride.rejoinFrom ~= nil or wasAshore then Ride.rejoinUntil = Ride.now() + REJOIN_MS end
        return
    end
    -- 0.10.24, solo : le jeu écrit le personnage (players.db) et les données du monde à des moments différents. Après un
    -- plantage, l'un peut dater de plusieurs minutes avant l'autre (relecture du 2026-12-26) :
    --   le monde garde un dragon monté que ce personnage ne monte plus : personne ne le libérait (il restait en l'air,
    --     « Un dragon est déjà là », pour toujours) : il repart, comme au démarrage d'un serveur (Server.startCleanup) ;
    --   le personnage était en selle, mais son dragon est au nid, posé, plus loin que SEAT_MAX_DIST, ou inconnu : il était
    --     emmené à l'ancienne place du dragon, ou tombait du ciel ; il est reposé au sol, là où il est (Ride.rejoinStep).
    local id = md.DBL_mounted
    local d = id and DBL.getDragon(id) or nil
    local back = d ~= nil and d.state == "mounted"
        and DBL.dist2(player:getX(), player:getY(), d.x, d.y) <= SEAT_MAX_DIST
    for _, o in ipairs(DBL.dragons()) do
        if (o.state == "mounted" or o.r ~= nil or o.p ~= nil) and not (back and o == d) then
            o.r, o.rn, o.p, o.pn, o.soft = nil, nil, nil, nil, nil
            if o.state == "mounted" then
                o.called = false
                DBL.Sim.setState(o, "takeoff")
            end
            DBL.log(string.format("resume: dragon #%s was still ridden in the saved world: released", tostring(o.id)))
        end
    end
    if not back then
        if id ~= nil or wasAshore then Ride.rejoinUntil = Ride.now() + REJOIN_MS end
        if id ~= nil then
            DBL.log(string.format("resume: saved on dragon #%s, which is %s: set down on foot", tostring(id),
                d and (tostring(d.state) .. string.format(" at %.0f,%.0f", d.x, d.y)) or "unknown"))
        end
        md.DBL_mounted = nil
        return
    end
    Ride.dragonId = d.id
    Ride.wasNoClip = false
    d.state = "mounted"
    d.r = DBL.netId(player)          -- siège du cavalier (en solo, le serveur est cette machine)
    Ride.motion = Ride.isGrounded(d) and "ground" or "fly"
    setNoClip(player, true)
    lockControls(player, true)
    seat(player, d, 0)
    setRidingPose(player, true)
    sit(player)
    DBL.log(string.format("ride resumed on dragon #%d at z=%.2f", d.id, d.z))
end

-- Multijoueur, dans les secondes qui suivent la connexion : personnage en l'air et sur aucun dragon → posé
-- au sol (dès que la carte sous lui est chargée) ; en attendant, sa chute est remise à zéro. 0.10.16 : sur l'eau, mené
-- à la rive (solo compris, après une partie sauvegardée en chemin).
function Ride.rejoinStep(player)
    -- 0.10.17 : temps des images du jeu (Ride.now : pas pendant la pause), et pas dans un véhicule
    if Ride.now() > Ride.rejoinUntil or Ride.dragonId or Ride.passengerOf or player:isDead() or player:getVehicle() then
        Ride.rejoinUntil, Ride.rejoinTryAt = nil, nil
        return
    end
    local x, y, z = player:getX(), player:getY(), player:getZ()
    local cell = getCell()
    local loaded = cell and cell:getGridSquare(math.floor(x), math.floor(y), 0) ~= nil
    -- 0.10.18 : le sol jusqu'en haut des tours (relecture du 2026-12-22 : un parachutiste coupé pendant sa descente
    -- au-dessus d'un toit à l'étage 10 revenait marqué, et était reposé à l'étage 7, dans la tour)
    local gz = DBL.floorZ(x, y, z, true)
    if z <= gz + 0.3 then
        if not loaded then return end
        -- 0.10.16 : revenu au niveau de l'eau, où il ne pourrait plus bouger (vu en jeu, 42.23.0 : cavalier coupé en vol
        -- au-dessus de l'Ohio, revenu à z 0 sur l'eau ; jusque-là, seul un personnage revenu en l'air était reposé).
        -- La rive n'est peut-être pas encore chargée : nouvel essai toutes les REJOIN_TRY_MS, pendant REJOIN_MS.
        if gz <= 0 and DBL.Sim.isWater(x, y) and not Ride.ashore then
            local now = Ride.now()
            if now < (Ride.rejoinTryAt or 0) then return end
            Ride.rejoinTryAt = now + REJOIN_TRY_MS
            local tx, ty = setDown(player, x, y, gz, true)
            if tx == x and ty == y then return end
            DBL.log(string.format("rejoined on water at %.1f,%.1f (was on dragon #%s): led ashore", x, y,
                tostring(Ride.rejoinFrom)))
        end
        Ride.rejoinUntil, Ride.rejoinTryAt = nil, nil
        return
    end
    player:setFallTime(0)
    player:setLastFallSpeed(0)
    if loaded then
        -- 0.10.15 : un passager (sans dragon à appeler, peut-être) au sol plutôt que sur un toit plat
        local px, py = x, y
        if Ride.rejoinPassenger and gz > 0 then px, py, gz = DBL.Sim.passengerGround(x, y, z) end
        local tx, ty = setDown(player, px, py, gz, true)   -- 0.10.16 : à la rive au-dessus de l'eau
        lockControls(player, false)
        DBL.log(string.format("rejoined in the air at z=%.2f (was on dragon #%s): put down on level %d",
            z, tostring(Ride.rejoinFrom), gz))
        -- sur l'eau sans rive chargée encore : posé à la verticale, la rive est cherchée aux images suivantes
        if not (tx == px and ty == py and gz <= 0 and DBL.Sim.isWater(px, py)) then Ride.rejoinUntil = nil end
    end
end

-- 0.10.26 : cavalier ou passager téléporté (administrateur, mode debug) : jusqu'ici remis en selle à l'image suivante, la
-- téléportation n'avait aucun effet. En selle, il ne bouge que par hold : à plus de MOVED_DIST cases, un autre l'a déplacé.
-- Il quitte la selle et reste où on l'a mis (posé au sol une fois la carte chargée : Ride.rejoinStep) ; le dragon repart,
-- comme pour un cavalier parti.
local MOVED_DIST = 10
local EVICT_MARGIN = 30     -- le renvoi arrive un peu tard : le dragon a pu sortir de l'abri de quelques cases

-- Pas un administrateur : quand les intrus sont interdits (SafehouseAllowTrepass = false), le jeu renvoie qui se trouve
-- dans l'abri d'un autre au coin nord-ouest de celui-ci (x - 1, y - 1), sans regarder l'étage. Le survol reste permis :
-- hold annule ce renvoi, comme avant la 0.10.26. Posé dans l'abri, c'est Server.checkSeats qui met à pied.
local function sentOutOfSafehouse(player)
    if SafeHouse == nil then return false end
    local x, y, m, list = player:getX(), player:getY(), EVICT_MARGIN, SafeHouse.getSafehouseList()
    for i = 0, list:size() - 1 do
        local s = list:get(i)
        if math.abs(x - s:getX() + 1) <= 2 and math.abs(y - s:getY() + 1) <= 2 and heldX > s:getX() - m
            and heldX < s:getX2() + m and heldY > s:getY() - m and heldY < s:getY2() + m then return true end
    end
    return false
end

local function movedAway(player)
    local id = Ride.dragonId or Ride.passengerOf
    if id == nil or id ~= heldId or player:isDead()
        or DBL.dist2(player:getX(), player:getY(), heldX, heldY) <= MOVED_DIST
        or sentOutOfSafehouse(player) then return false end
    local d, passenger = Ride.getDragon(), Ride.dragonId == nil
    DBL.log(string.format("moved from %.0f,%.0f to %.0f,%.0f by someone else: off dragon #%s", heldX, heldY,
        player:getX(), player:getY(), tostring(id)))
    release(player)
    heldId = nil
    if not passenger then settleCopy(d) end
    Ride.rejoinFrom, Ride.rejoinPassenger = id, passenger
    Ride.rejoinUntil = Ride.now() + REJOIN_MS
    DBL.toServer("abort", { i = id, why = "moved away" })
    return true
end

-- Avant la mise à jour du personnage : on le remet sur la selle (la chute calculée par le jeu part de là).
local function pin(player)
    -- 0.10.13 : le joueur de cette machine seulement (un personnage non joueur d'un autre mod a aussi le numéro 0)
    if player ~= getSpecificPlayer(0) then return end
    movedAway(player)
    if Ride.dragonId then
        if Ride.ashore then ashoreDone(player) end
        local d = Ride.getDragon()
        if d then
            local s = Ride.seat or d
            hold(player, s.x, s.y, s.z)
            gameCollisions(player, false)
        end
    elseif Ride.passengerOf then
        if Ride.ashore then ashoreDone(player) end
        local s = Ride.seat
        if s then hold(player, s.x, s.y, s.z); gameCollisions(player, false) end
    elseif Ride.rejoinUntil then
        player:setFallTime(0)
        player:setLastFallSpeed(0)
    end
    if Ride.ashore and not Ride.dragonId and not Ride.passengerOf then Ride.ashoreStep(player) end
end

-- Après la mise à jour de tous les personnages, juste avant l'affichage : vol, puis position finale.
local function onTick()
    tickClock()                                                   -- 0.10.17
    if Ride.predicted then Ride.checkPrediction() end
    if Ride.pending and DBL.ms() - Ride.pending.at > PENDING_MS then
        DBL.log("no answer from the server to " .. Ride.pending.c)
        Ride.late = Ride.pending
        Ride.pending = nil
    end
    local player = getSpecificPlayer(0)
    if player then movedAway(player) end                                 -- 0.10.26
    Ride.hookZombies(Ride.dragonId ~= nil or Ride.passengerOf ~= nil)    -- (0.6 : zombies écoutés seulement en selle)
    if Ride.dragonId then
        Ride.update(player)
        Ride.keepVisible(player)
        if Ride.dragonId and player then Ride.noteDry(player) end           -- 0.10.17
    elseif Ride.passengerOf then
        Ride.updatePassenger(player)
        Ride.keepVisible(player)
        if Ride.passengerOf and player then Ride.noteDry(player) end        -- 0.10.17
    elseif Ride.poseClearAt and DBL.ms() >= Ride.poseClearAt then
        Ride.poseClearAt = nil
        if player then
            setRidingPose(player, false)
            -- 0.10.26 : descendu avant d'avoir pu s'asseoir, personne n'efface forceGetUp : il se relevait aussitôt la
            -- prochaine fois qu'il s'asseyait par terre
            if not (player:isSitOnGround() or player:isSittingOnFurniture() or player:isOnBed()) then
                player:setVariable("forceGetUp", false)
            end
        end
    end
    if DBL.mode() == "client" then
        if Ride.keepLater and player then
            Ride.keepLater = nil
            keepFlags(player)
        end
        local ok, err = pcall(Ride.pinRemotes)
        if not ok then DBL.logError("pinerr", "remote pin error: " .. tostring(err)) end
    end
    -- 0.10.16 : en solo aussi (partie sauvegardée pendant que le personnage était mené à la rive)
    if Ride.rejoinUntil and player then Ride.rejoinStep(player) end
    if Ride.jumpWatch and player then Ride.jumpStep(player) end      -- 0.10.17 : atterrissage d'un saut en parachute
end

-- ---------------------------------------------------------------- texte du dragon monté (0.4)
-- « Vieille-Rouille  -  endurance 73 %  -  feu 2/3 » au-dessus du cavalier, tant qu'il est en selle. nil si ce jeu ne
-- connaît pas encore son dragon. 0.5 : et ce qui ne va pas (« a faim » / « affamé », « blessé », « nerveux »),
-- d'après Dragon.sheetData (morceaux et alertes : ligne A, dessinée par Ride.drawLabel).
-- Séparateur en ASCII : un caractère non ASCII écrit dans le code Lua (« · ») s'affichait « ? » en jeu (test de
-- la 0.4.0) ; les textes avec accents passent par les traductions (JSON), qui, elles, s'affichent bien.
function Ride.label(d)
    local info = Dragon.info(d)
    if not info then return nil end
    local data = Dragon.sheetData(info, 0)
    local parts, alert = {}, false
    for _, p in ipairs(data.label) do
        table.insert(parts, p.text)
        alert = alert or p.alert
    end
    return table.concat(parts, "  -  "), info, alert, data.label
end

-- Ligne A (choisie par le joueur) : un morceau par chose, chacun sa couleur (parchemin ; rouge orangé ce qui est grave :
-- endurance basse ou épuisé, « pas de feu », affamé, blessé, très nerveux), avec une ombre noire. Pour chaque joueur
-- local en selle (aujourd'hui le joueur 0 : un seul cavalier par ordinateur).
Ride.LABEL_SEP = "  -  "
-- 0.10.19 : le texte refait au plus toutes les 250 ms (Dragon.sheetData : 0,14 ms mesurées en jeu le 2026-12-22), pas à
-- chaque image du vol.
local LABEL_MS = 250
local ALERT = { 1.0, 0.45, 0.3 }        -- (la couleur « mauvais » du joueur s'il l'a changée : DBL.Moodles.chosen)
function Ride.drawLabel()
    if not Ride.dragonId then return end
    -- 0.10.32 : interface masquée (touche du jeu, pour une capture) ou menu pause : cette ligne aussi. OnPreUIDraw part quand même
    if ISUIHandler and #ISUIHandler.visibleUI > 0 then return end
    local player = getSpecificPlayer(0)
    local d = Ride.getDragon()
    if not player or not d or player:isDead() then return end
    local now = DBL.ms()
    local lc = Ride.labelCache
    if not lc or lc.id ~= d.id or now < lc.at or now - lc.at >= LABEL_MS then
        local text, _, _, pieces = Ride.label(d)
        lc = { id = d.id, at = now, text = text, pieces = pieces }
        Ride.labelCache = lc
    end
    local text, pieces = lc.text, lc.pieces
    if not text then return end
    local x, y, z = player:getX(), player:getY(), player:getZ()
    local sx = isoToScreenX(0, x, y, z)
    local sy = isoToScreenY(0, x, y, z + 1.2) - 20
    local tm = getTextManager()
    local total = 0
    for k, p in ipairs(pieces) do
        total = total + tm:MeasureStringX(UIFont.Small, p.text)
        if k > 1 then total = total + tm:MeasureStringX(UIFont.Small, Ride.LABEL_SEP) end
    end
    local cx = sx - total / 2
    local function put(s, r, g, b)
        tm:DrawString(UIFont.Small, cx + 1, sy + 1, s, 0, 0, 0, 0.8)
        tm:DrawString(UIFont.Small, cx, sy, s, r, g, b, 0.9)
        cx = cx + tm:MeasureStringX(UIFont.Small, s)
    end
    local bad = DBL.Moodles and DBL.Moodles.chosen("bad") or ALERT
    for k, p in ipairs(pieces) do
        if k > 1 then put(Ride.LABEL_SEP, 1.0, 0.92, 0.75) end
        if p.alert then put(p.text, bad[1], bad[2], bad[3]) else put(p.text, 1.0, 0.92, 0.75) end
    end
end

-- Zombies collés au cavalier (0.5.3). Le cavalier n'a pas de collision (no-clip, pour voler à travers tout) : posé, un
-- zombie qui l'attaque peut arriver exactement sur sa position (x, y). L'état « lunge » du jeu le tourne alors vers un
-- vecteur nul et le jeu lève une erreur à chaque image (LungeState.execute -> setForwardDirection : « Forward Direction
-- cannot be zero length vector » ; test en jeu de la 0.5.2 : 27 fois). Un zombie de ce jeu (pas une copie distante :
-- seul le jeu qui le contrôle fait son état) à moins de 5 cm du cavalier ou du passager est décalé de 15 cm sur le
-- côté du dragon. OnZombieUpdate part avant l'état du zombie (IsoZombie.updateInternal : l'événement @724, puis
-- IsoGameCharacter.update @912, qui fait tourner LungeState) : corrigé pour la même image.
-- 0.6 : le jeu déclenche OnZombieUpdate pour CHAQUE zombie à chaque image, et un appel Lua par zombie dès que quelqu'un
-- écoute (le Lua du jeu ne l'écoute pas) : le mod ne l'écoute plus qu'en selle (Ride.hookZombies, depuis onTick).
-- 0.10.3 : en solo, isRemoteZombie() vaut true pour TOUS les zombies (personne n'en a la main : IsoZombie.isRemoteZombie
-- -> IsoGameCharacter.isRemote -> NetworkComponent) : la garde « pas une copie distante » ne vaut qu'en multijoueur.
-- Avant, aucun zombie n'était décalé en solo. Trouvé par pz-modkit 0.4.3 (lint_mod, contrôle multiplayer).
local NUDGE_D2, NUDGE_STEP = 0.05 * 0.05, 0.15
function Ride.nudgeZombie(z)
    if not (Ride.dragonId or Ride.passengerOf) or z == nil or (isClient() and z:isRemoteZombie()) then return false end
    local p = getSpecificPlayer(0)
    if not p or p:isDead() then return false end
    local px, py = p:getX(), p:getY()
    local dx, dy = z:getX() - px, z:getY() - py
    if dx * dx + dy * dy > NUDGE_D2 or math.abs(z:getZ() - p:getZ()) > 1.5 then return false end
    local d = Ride.getDragon() or Ride.getPassengerDragon()
    local sx, sy = 0, 1
    if d and d.hx and d.hy and d.hx * d.hx + d.hy * d.hy > 1e-6 then sx, sy = -d.hy, d.hx end
    z:setX(px + sx * NUDGE_STEP)
    z:setY(py + sy * NUDGE_STEP)
    Ride.nudged = (Ride.nudged or 0) + 1
    DBL.logEvery("nudge", 10000, string.format("zombie stuck on the rider moved aside (x%d)", Ride.nudged))
    return true
end

local function onZombieUpdate(z)
    if not (Ride.dragonId or Ride.passengerOf) then return end
    local ok, err = pcall(Ride.nudgeZombie, z)
    if not ok then DBL.logError("nudgeerr", "zombie nudge: " .. tostring(err)) end
end
local zombieHook = false
function Ride.hookZombies(on)
    if on and not zombieHook then
        Events.OnZombieUpdate.Add(onZombieUpdate)
        zombieHook = true
    elseif not on and zombieHook then
        Events.OnZombieUpdate.Remove(onZombieUpdate)
        zombieHook = false
    end
end

Events.OnPlayerUpdate.Add(pin)
Events.OnTick.Add(onTick)
Events.OnPreUIDraw.Add(function()
    local ok, err = pcall(Ride.drawLabel)
    if not ok then DBL.logError("labelerr", "ride label error: " .. tostring(err)) end
end)
Events.OnPlayerDeath.Add(function(player)
    if player ~= getSpecificPlayer(0) then return end   -- 0.10.13 : comme pin
    Ride.ashore = nil                                   -- 0.10.16 : plus de marche vers la rive pour un mort
    Ride.jumpWatch = nil                                -- 0.10.17 : ni d'atterrissage guetté
    -- 0.10.26 : le corps d'abord (le jeu annonce la mort avant OnTick, dans la même image : Ride.update ne la voit pas)
    if Ride.dragonId or (Ride.passengerOf and not Ride.laid) then layDead(player) end
    if Ride.dragonId then
        Ride.abort(nil, "rider died")
        player:clearVariable("DBL_Riding")
    elseif Ride.passengerOf then
        local id = Ride.passengerOf
        Ride.passengerOf = nil
        Ride.seat, Ride.laid = nil, nil
        player:getModData().DBL_passenger = nil
        keepFlags(player)
        player:clearVariable("DBL_Riding")
        DBL.toServer("abort", { i = id, why = "passenger died" })
    end
end)
