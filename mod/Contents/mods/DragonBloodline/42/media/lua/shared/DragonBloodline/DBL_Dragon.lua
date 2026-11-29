-- Dragon Bloodline : « ton dragon » (0.4) — propriétaire, nom, nid, endurance en vol, charges du souffle
-- (fichier partagé : les règles servent au serveur pour décider et au jeu du joueur pour le ressenti).
--
-- Un dragon par compte (d.owner = nom du compte en multijoueur, "sp" en solo ; DBL.account). Il est créé à la
-- première demande du compte (bonjour d'un dragonnier, ou premier appel). Il ne disparaît plus : quand il
-- repart, il rentre à son nid (d.homeX, d.homeY), à l'état « away », et l'appel le fait venir de là. Seul son
-- propriétaire le monte ; un passager (n'importe qui) monte derrière lui comme en 0.3. Les dragons sauvages
-- (d.wild) ne se montent plus.
--
-- Champs ajoutés aux dragons (ModData du serveur, valeurs par défaut posées par Dragon.defaults pour les
-- dragons des parties d'avant la 0.4) :
--   owner, nameId (numéro du nom tiré au hasard, traduit chez chaque joueur), name (nom choisi, ou nil),
--   homeX, homeY (le nid), stamina (0 à 1), tired (épuisé : ne redécolle qu'à 30 %), charges (souffles
--   disponibles), chargeAt (heure de jeu où la recharge en cours a commencé), callXpAt (dernière XP d'appel).
--
-- Chez un joueur en multijoueur, les vrais dragons sont sur le serveur : le sien lui est décrit par le message
-- « dst » (DBL_NetClient.lua, NetClient.mine), avec les mêmes noms de champs. Dragon.info(d) donne ces
-- valeurs pour un dragon affiché (le vrai en solo, la description reçue en multijoueur).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.Dragon = DBL.Dragon or {}
local Dragon = DBL.Dragon
local Skill = DBL.Skill
local Robes = DBL.Robes

Dragon.NAMES = 30               -- noms IGUI_DBL_DragonName1 à 30 (Translate/*/IG_UI.json), rapport 11 § 6
Dragon.NAME_MAX = 30            -- caractères au plus pour un nom choisi
Dragon.HOME_DIST = 100          -- un nouveau dragon a son nid à 100 cases du dragonnier
Dragon.CALL_MAX = 100           -- l'appel le fait venir de 100 cases au plus (≈ 11 s de vol), même de très loin

Dragon.FLIGHT_S = 300           -- endurance : plein → vide en 5 minutes réelles de vol de croisière, au niveau 0
Dragon.HARD_MULT = 2            -- montée et course : consommation × 2
Dragon.REST_S = 120             -- vide → plein en 2 minutes réelles, posé ou au nid
Dragon.BREATH_COST = 0.05       -- chaque souffle coûte 5 % d'endurance
Dragon.LOW = 0.25               -- avertissement à 25 %
Dragon.TAKEOFF_MIN = 0.30       -- pas de décollage sous 30 % (et un dragon épuisé ne redécolle qu'à 30 %)

Dragon.BREATH_ANGLE = math.cos(math.rad(32))   -- cône du souffle (même angle qu'en 0.3)

-- ---------------------------------------------------------------- propriétaire
-- Le dragon de ce compte (vrais dragons : serveur ou solo), ou nil.
function Dragon.ofAccount(account)
    if account == nil then return nil end
    for _, d in pairs(DBL.store().dragons) do
        if d.owner == account then return d end
    end
    return nil
end

-- Valeurs par défaut (dragons des parties d'avant la 0.4, ou option changée en cours de partie).
function Dragon.defaults(d)
    if d.stamina == nil then d.stamina = 1 end
    Robes.ensure(d)
    local max = Dragon.chargesMax(d)
    if d.charges == nil or d.charges > max then d.charges = max end
end

-- Le dragon devient celui de ce compte (nouveau, ou dragon d'une partie 0.3). Son nid : à 100 cases du joueur.
function Dragon.adopt(d, account, player)
    d.owner = account
    d.wild = false
    if d.nameId == nil and d.name == nil then d.nameId = ZombRand(Dragon.NAMES) + 1 end
    if d.homeX == nil and player then
        local a = ZombRandFloat(0, 2 * math.pi)
        d.homeX = player:getX() + math.cos(a) * Dragon.HOME_DIST
        d.homeY = player:getY() + math.sin(a) * Dragon.HOME_DIST
    end
    Dragon.defaults(d)
    DBL.log(string.format("dragon #%d now belongs to %s (name %s)", d.id, tostring(account),
        tostring(d.name or d.nameId)))
end

-- Un nouveau dragon pour ce compte, à son nid (état « away »).
function Dragon.create(account, player)
    local d = DBL.newDragon(false)
    Dragon.adopt(d, account, player)
    d.x, d.y = d.homeX or d.x, d.homeY or d.y
    d.z = 0
    d.state = "away"
    return d
end

-- ---------------------------------------------------------------- nom
-- Nom affiché (dans la langue de ce jeu) d'un dragon ou de sa description, ou nil.
function Dragon.displayName(info)
    if not info then return nil end
    if type(info.name) == "string" and info.name ~= "" then return info.name end
    local k = tonumber(info.nameId)
    if k == nil or k < 1 or k > Dragon.NAMES then k = 1 end
    return getText("IGUI_DBL_DragonName" .. tostring(math.floor(k)))
end

-- Nombre de caractères d'un texte UTF-8 (les octets 128 à 191 continuent un caractère).
local function utf8Len(s)
    local n = 0
    for i = 1, #s do
        local b = string.byte(s, i)
        if b < 128 or b >= 192 then n = n + 1 end
    end
    return n
end

-- Un nom choisi par un joueur : sans caractère de contrôle ni « < > » (balises du texte du jeu), sans espaces
-- au début et à la fin, 1 à 30 caractères. Renvoie le nom, ou nil et la clé du message d'erreur.
function Dragon.cleanName(s)
    if type(s) ~= "string" then return nil, "IGUI_DBL_NameBad" end
    local out = {}
    for i = 1, #s do
        local b = string.byte(s, i)
        if b >= 32 and b ~= 127 and b ~= 60 and b ~= 62 then table.insert(out, string.sub(s, i, i)) end
    end
    s = table.concat(out)
    while #s > 0 and string.sub(s, 1, 1) == " " do s = string.sub(s, 2) end
    while #s > 0 and string.sub(s, -1) == " " do s = string.sub(s, 1, -2) end
    local n = utf8Len(s)
    if n < 1 or n > Dragon.NAME_MAX then return nil, "IGUI_DBL_NameBad" end
    return s, nil
end

-- Nom du dragon de la famille du personnage (dans la langue de ce jeu), ou nil s'il n'en a pas encore.
-- Pour les textes de l'histoire. Sur le serveur et en solo : le vrai dragon du compte ; chez un joueur en
-- multijoueur : seulement pour son propre personnage (la description reçue du serveur).
function DBL.familyDragonName(player)
    if player == nil then return nil end
    if DBL.mode() == "client" then
        local me = getSpecificPlayer(0)
        if me == nil or player ~= me then return nil end
        return Dragon.displayName(DBL.NetClient and DBL.NetClient.mine)
    end
    return Dragon.displayName(Dragon.ofAccount(DBL.account(player)))
end

-- ---------------------------------------------------------------- ce que ce jeu sait d'un dragon
-- Endurance, charges, nom… d'un dragon affiché : le vrai dragon en solo (et sur le serveur), la description
-- « dst » chez son propriétaire en multijoueur ; nil pour un dragon qui n'est pas le nôtre.
function Dragon.info(d)
    if d == nil then return nil end
    if DBL.mode() ~= "client" then return d end
    local m = DBL.NetClient and DBL.NetClient.mine
    if m and m.id == d.id then return m end
    return nil
end

-- Le dragon (ou sa description) du joueur de ce jeu, ou nil.
function Dragon.mine()
    if DBL.mode() == "client" then return DBL.NetClient and DBL.NetClient.mine end
    return Dragon.ofAccount(DBL.account(getSpecificPlayer(0)))
end

-- ---------------------------------------------------------------- endurance
-- Le vol vide l'endurance (plus vite en montée et en course) ; posé ou au nid, elle remonte.
-- t : palier du cavalier (Skill.tier) ; hard : montée ou course. La robe change la consommation (Rouille × 0,8,
-- Noir et Gris : endurance 10 % plus courte).
function Dragon.drain(d, dt, t, hard)
    local rate = Skill.staminaMult(t) * Robes.stats(d).stamina / Dragon.FLIGHT_S
    if hard then rate = rate * Dragon.HARD_MULT end
    d.stamina = math.max(0, (d.stamina or 1) - rate * dt)
end

function Dragon.rest(d, dt)
    d.stamina = math.min(1, (d.stamina or 1) + dt / Dragon.REST_S)
end

-- Peut-il décoller ? (pas sous 30 %, ni épuisé tant qu'il n'est pas revenu à 30 %)
function Dragon.canTakeOff(info)
    if not info then return true end
    return not info.tired and (info.stamina or 1) >= Dragon.TAKEOFF_MIN
end

-- ---------------------------------------------------------------- charges du souffle
-- Charges au plus : l'option, + 1 pour la Pie calcaire (d : le dragon ou sa description ; nil : sans robe).
function Dragon.chargesMax(d)
    local n = math.max(1, math.min(10, math.floor(DBL.sandbox("BreathCharges", 3) + 0.5)))
    if d ~= nil then n = n + Robes.stats(d).charges end
    return n
end

-- Heures de jeu pour regagner une charge.
function Dragon.rechargeHours()
    return math.max(1, DBL.sandbox("BreathRechargeMinutes", 20)) / 60
end

-- +1 charge toutes les 20 minutes de jeu (option), jusqu'au maximum. Renvoie true si une charge est revenue.
function Dragon.recharge(d, nowH)
    local max = Dragon.chargesMax(d)
    if d.charges == nil or d.charges > max then d.charges = max end
    if d.charges >= max then
        d.chargeAt = nil
        return false
    end
    if d.chargeAt == nil then d.chargeAt = nowH; return false end
    local period = Dragon.rechargeHours()
    local changed = false
    while d.charges < max and nowH - d.chargeAt >= period do
        d.charges = d.charges + 1
        d.chargeAt = d.chargeAt + period
        changed = true
    end
    if d.charges >= max then d.chargeAt = nil end
    return changed
end

-- Un souffle utilise une charge (le minuteur de recharge part du premier souffle après le plein).
function Dragon.useCharge(d, nowH)
    local max = Dragon.chargesMax(d)
    if (d.charges or max) >= max then d.chargeAt = nowH end
    d.charges = math.max(0, (d.charges or max) - 1)
end

-- ---------------------------------------------------------------- zombies touchés par le souffle
-- Un zombie à l'abri : dans un bâtiment, ou sous un toit, un auvent, un étage (quelque chose au-dessus de lui).
-- Une case absente (carte pas chargée ici) : on ne peut pas savoir, il n'est pas touché.
function Dragon.underCover(cell, x, y, z)
    local zi = math.floor(z)
    local sq = cell:getGridSquare(math.floor(x), math.floor(y), zi)
    if sq == nil then return true end
    if not sq:isOutside() or sq:getBuilding() ~= nil or sq:getRoom() ~= nil then return true end
    return DBL.occupiedTop(x, y, zi + 1, DBL.SCAN_TOP) ~= nil
end

-- Les zombies que ce souffle enflamme : dans le cône devant le dragon (origine ox, oy ; altitude alt ; portée
-- reach ; cap hx, hy), pas plus haut que le dragon, jamais à l'abri ; les plus proches d'abord, maxN au plus
-- (option « Zombies par souffle »). Liste d'objets zombies de ce jeu (le serveur en multijoueur, qui les voit
-- tous ; chaque joueur enflamme ensuite les siens, DBL_NetClient.lua).
function Dragon.breathZombies(ox, oy, alt, reach, hx, hy, maxN)
    local cell = getCell()
    if not cell or not maxN or maxN <= 0 then return {} end
    local list = cell:getZombieList()
    local cands = {}
    for i = 0, list:size() - 1 do
        local z = list:get(i)
        if z and not z:isDead() and z:getZ() <= alt + 0.5 then
            local dx, dy = z:getX() - ox, z:getY() - oy
            local dist = math.sqrt(dx * dx + dy * dy)
            if dist > 0.3 and dist <= reach and (dx * hx + dy * hy) / dist >= Dragon.BREATH_ANGLE
                and not Dragon.underCover(cell, z:getX(), z:getY(), z:getZ()) then
                table.insert(cands, { z = z, d = dist })
            end
        end
    end
    table.sort(cands, function(a, b) return a.d < b.d end)
    local out = {}
    for i = 1, math.min(maxN, #cands) do out[i] = cands[i].z end
    return out
end

-- Zombies par souffle (option), + 1 pour le Noir de gouffre (sauf si l'option est à 0 : aucun zombie).
function Dragon.breathMaxZombies(d)
    local n = math.max(0, math.floor(DBL.sandbox("BreathMaxZombies", 6) + 0.5))
    if d ~= nil and n > 0 then n = n + Robes.stats(d).zombies end
    return n
end

-- Portée du souffle selon la hauteur au-dessus du sol (8 cases + 0,8 par étage), × celle de la robe (Noir + 15 %).
function Dragon.breathReach(d, height)
    return (8.0 + math.max(0, height or 0) * 0.8) * Robes.stats(d).reach
end

-- Enflamme un zombie (sur le jeu qui le contrôle) ; son feu ne se propage pas (pas de feu de broussailles).
-- Le zombie est noté (Dragon.ignited : zombie -> heure en ms) : choisi par le serveur, il ne compte pas dans la
-- limite d'un souffle précédent dont il foule une petite flamme (DBL_Fire.lua, Fire.capGroundFires ; la note est
-- oubliée après Dragon.IGNITED_MS).
Dragon.IGNITED_MS = 30000
Dragon.ignited = Dragon.ignited or {}
function Dragon.ignite(z)
    z:SetOnFire()
    z:setFireSpreadProbability(0)
    Dragon.ignited[z] = getTimestampMs()
end
