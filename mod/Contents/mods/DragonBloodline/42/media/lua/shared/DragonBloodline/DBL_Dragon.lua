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
require "DragonBloodline/DBL_Needs"

local DBL = DragonBloodline
DBL.Dragon = DBL.Dragon or {}
local Dragon = DBL.Dragon
local Skill = DBL.Skill
local Robes = DBL.Robes
local Needs = DBL.Needs

Dragon.NAMES = 30               -- noms IGUI_DBL_DragonName1 à 30 (Translate/*/IG_UI.json), rapport 11 § 6
Dragon.NAME_MAX = 30            -- caractères au plus pour un nom choisi
Dragon.RENAME_DIST = 8          -- renommer : à 8 cases au plus de son dragon posé (serveur ; le menu grise au-delà)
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

-- Valeurs par défaut (dragons des parties d'avant la 0.4, ou option changée en cours de partie). 0.5 : besoins
-- (lien 60 pour un dragon d'avant la 0.5, DBL_Needs.lua).
function Dragon.defaults(d)
    if d.stamina == nil then d.stamina = 1 end
    Robes.ensure(d)
    Needs.ensure(d)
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

-- Un nouveau dragon pour ce compte, à son nid (état « away »). 0.5 : lien de départ 30 (il « t'a senti le soir de
-- ta Présentation »), avant Dragon.adopt (qui donnerait 60, la valeur des dragons d'avant la 0.5).
function Dragon.create(account, player)
    local d = DBL.newDragon(false)
    d.owner = account
    Needs.init(d, account, Needs.BOND_START)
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
-- (0.6 : dans le jeu, une chaîne est en UTF-16 et string.byte rend le caractère, pas l'octet : utf8Len ne compte pas
-- les caractères 128 à 191 (« · », « ° »…). Un nom forgé de centaines de « · » passait ; borné à 2 unités par
-- caractère, ce qu'il faut à un nom tapé de 30 caractères, même avec des émojis.)
function Dragon.cleanName(s)
    if type(s) ~= "string" or #s > Dragon.NAME_MAX * 2 then return nil, "IGUI_DBL_NameBad" end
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
-- 0.5 : × besoins (lien >= 40 : × 0,9 ; santé < 0,5 : endurance 20 % plus courte, DBL_Needs.lua).
function Dragon.drain(d, dt, t, hard)
    local rate = Skill.staminaMult(t) * Robes.stats(d).stamina * Needs.staminaMult(d) / Dragon.FLIGHT_S
    if hard then rate = rate * Dragon.HARD_MULT end
    d.stamina = math.max(0, (d.stamina or 1) - rate * dt)
end

-- 0.5 : un dragon qui a faim (> 0,5) ne remonte qu'à 75 % (et redescend tout de suite à 75 % s'il était plus haut).
function Dragon.rest(d, dt)
    local max = Needs.maxStamina(d)
    d.stamina = math.min(max, (d.stamina or 1) + dt / Dragon.REST_S)
end

-- Peut-il décoller ? (pas sous 30 %, ni épuisé tant qu'il n'est pas revenu à 30 % ; 0.5 : ni affamé, > 0,8)
function Dragon.canTakeOff(info)
    return Dragon.takeOffBlock(info) == nil
end

-- Pourquoi il ne décolle pas (clé du texte), ou nil.
function Dragon.takeOffBlock(info)
    if not info then return nil end
    -- chez le joueur en multijoueur : l'état calculé par le serveur (relecture 0.5, point 7)
    if type(info.srv) == "table" and info.srv.canFly ~= nil then
        if info.srv.canFly then return nil end
        if info.srv.starving then return "IGUI_DBL_TooHungryFly" end
        return "IGUI_DBL_TooTired"
    end
    if info.tired or (info.stamina or 1) < Dragon.TAKEOFF_MIN then return "IGUI_DBL_TooTired" end
    local ok, why = Needs.canTakeOff(info)
    if not ok then return why end
    return nil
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
-- Oublie les notes de plus de Dragon.IGNITED_MS (0.6 : fait aussi ici ; seul Fire.capGroundFires le faisait, et il ne
-- tourne pas en multijoueur ni sans petites flammes : la table gardait chaque zombie enflammé de la partie).
function Dragon.forgetIgnited(now)
    local old = {}
    for z, ms in pairs(Dragon.ignited) do
        if now - ms > Dragon.IGNITED_MS then table.insert(old, z) end
    end
    for _, z in ipairs(old) do Dragon.ignited[z] = nil end
end
-- 0.10.26 : un zombie qui brûle de notre feu ne le propage pas (valeur du jeu : 6, chez nous 0), et sa valeur lui est
-- rendue ensuite. Elle ne l'était jamais : les zombies du cône restés debout ne propageaient plus aucun feu, et le jeu ne
-- la remet pas à neuf quand il se sert du même objet pour un autre zombie (IsoZombie.resetForReuse, essayée hors jeu ;
-- isOnFire, elle, y repasse à faux). On attend HUSH_MS : le feu des autres joueurs arrive au serveur un peu après, et le sol brûle
-- encore.
Dragon.HUSH_MS = 30000
Dragon.hushed = Dragon.hushed or {}                  -- zombie -> { v = valeur du jeu, ms = heure }
function Dragon.hush(z)
    local h = Dragon.hushed[z]
    if h == nil then
        h = { v = z:getFireSpreadProbability() }
        Dragon.hushed[z] = h
    end
    h.ms = getTimestampMs()
    z:setFireSpreadProbability(0)
end
-- Rend sa valeur à chaque zombie qui ne brûle plus (une fois par seconde : Server.step et Fire.update).
function Dragon.unhush()
    local now, done = getTimestampMs(), {}
    for z, h in pairs(Dragon.hushed) do
        if now - h.ms > Dragon.HUSH_MS and not z:isOnFire() then table.insert(done, z) end
    end
    for _, z in ipairs(done) do
        z:setFireSpreadProbability(Dragon.hushed[z].v)
        Dragon.hushed[z] = nil
    end
    return #done
end

function Dragon.ignite(z)
    z:SetOnFire()
    Dragon.hush(z)
    local now = getTimestampMs()
    Dragon.forgetIgnited(now)
    Dragon.ignited[z] = now
end

-- ---------------------------------------------------------------- fiche du dragon (0.5)
-- Tout ce que montrent la fiche du dragon (B, DBL_Care.lua), ses moodles (C, DBL_Moodles.lua) et la ligne au-dessus
-- du cavalier (A, DBL_Ride.lua), calculé ici une seule fois : l'interface ne calcule aucun seuil, et les bancs
-- d'essai vérifient ces listes (interface choisie par le joueur, spécification dragon_ui/INTEGRATION.md).
-- info : le dragon (solo, serveur) ou sa description « dst » (multijoueur) ; level : niveau de Dressage du lecteur
-- (le palier : 10 si la progression est désactivée). Comme la fiche des animaux du jeu (ISAnimalUI), le détail
-- dépend du niveau : < 3 des mots (« affamé », « nerveux »), >= 3 des chiffres, >= 5 le caractère de la robe.
-- Renvoie une table :
--   name, robe (nom traduit), shape (nom traduit de la forme), level ;
--   values = { bond (0-100), hunger (0-1), health (0-1), stress (0-100), stamina (0-1), charges, chargesMax } ;
--   flags = { hungry, starving, hurt, restless, nervous, fled, tired } ;
--   rows = liste de { key, label, value, alert } dans l'ordre d'affichage (label et value déjà traduits) ;
--   0.5 (interface choisie par le joueur : fiche B, moodles C, ligne A ; spécification dragon_ui/INTEGRATION.md) :
--   bars = barres de la fiche { key, label, frac, tone (ok, warn, bad), text, ticks } ; breath = { n, max, on, blocked } ;
--   moodles = moodles du dragon dans l'ordre { id, tone (neutral, good, bad1-4), tip, args } ;
--   label = morceaux de la ligne au-dessus du cavalier { text, alert } ;
--   foreign = true pour le dragon d'un autre (on n'en connaît que la robe et la forme).
Dragon.SHEET_WORDS_LEVEL = 3
Dragon.SHEET_TEMPER_LEVEL = 5

local function word(v, steps)
    for _, s in ipairs(steps) do
        if v < s[1] then return getText(s[2]) end
    end
    return getText(steps[#steps][2])
end

local function pct(v) return tostring(math.floor(v * 100 + 0.5)) end

function Dragon.sheetData(info, level)
    if type(info) ~= "table" then return nil end
    level = level or 0
    -- le dragon d'un autre (option « Nourrir le dragon d'un autre ») : seul son dragonnier connaît ses besoins
    if info.bond == nil and info.hunger == nil then
        local out = { foreign = true, name = nil, robe = Robes.displayName(info),
                      shape = getText("IGUI_DBL_Shape_" .. Robes.shapeName(info)), level = level, rows = {}, bars = {},
                      moodles = {}, label = {}, values = {}, flags = {} }
        table.insert(out.rows, { key = "Robe", label = getText("IGUI_DBL_Sheet_Robe"), value = out.robe, alert = false })
        table.insert(out.rows, { key = "Shape", label = getText("IGUI_DBL_Sheet_Shape"), value = out.shape, alert = false })
        table.insert(out.rows, { key = "State", label = getText("IGUI_DBL_Sheet_State"), value = getText("IGUI_DBL_SheetForeign"),
                                 alert = false })
        return out
    end
    local numbers = level >= Dragon.SHEET_WORDS_LEVEL
    local bond = Needs.bondOf(info)
    local hunger, health, stress = info.hunger or 0, info.health or 1, info.stress or 0
    local out = {
        name = Dragon.displayName(info), robe = Robes.displayName(info),
        shape = getText("IGUI_DBL_Shape_" .. Robes.shapeName(info)), level = level,
        values = { bond = bond, hunger = hunger, health = health, stress = stress, stamina = info.stamina or 1,
                   charges = info.charges or 0, chargesMax = info.chargesMax or Dragon.chargesMax(info) },
        flags = { hungry = Needs.isHungry(info), starving = Needs.isStarving(info), hurt = Needs.isHurt(info),
                  restless = Needs.isRestless(info), nervous = Needs.isNervous(info), fled = info.fled == true,
                  tired = info.tired == true },
        rows = {},
    }
    local f = out.flags
    local function row(key, value, alert)
        table.insert(out.rows, { key = key, label = getText("IGUI_DBL_Sheet_" .. key), value = value, alert = alert == true })
    end
    row("Name", out.name or "")
    row("Robe", out.robe)
    row("Shape", out.shape)
    if numbers then
        row("Bond", getText("IGUI_DBL_SheetOutOf100", tostring(math.floor(bond + 0.5))), bond < Needs.BOND_FICKLE)
        row("Hunger", getText("IGUI_DBL_SheetPercent", pct(hunger)), f.hungry)
        row("Health", getText("IGUI_DBL_SheetPercent", pct(health)), f.hurt)
        if Needs.moodOn() then row("Mood", getText("IGUI_DBL_SheetOutOf100", tostring(math.floor(stress + 0.5))), f.restless) end
    else
        row("Bond", word(bond, { { 20, "IGUI_DBL_Bond_Wary" }, { 40, "IGUI_DBL_Bond_Familiar" }, { 60, "IGUI_DBL_Bond_Attached" },
            { 80, "IGUI_DBL_Bond_Loyal" }, { 101, "IGUI_DBL_Bond_Inseparable" } }), bond < Needs.BOND_FICKLE)
        row("Hunger", word(hunger, { { Needs.HUNGER_FED, "IGUI_DBL_Hunger_Full" }, { Needs.HUNGER_LOW + 1e-9, "IGUI_DBL_Hunger_Peckish" },
            { Needs.HUNGER_STARVING + 1e-9, "IGUI_DBL_Hunger_Hungry" }, { 2, "IGUI_DBL_Hunger_Starving" } }), f.hungry)
        row("Health", word(health, { { 0.2, "IGUI_DBL_Health_Bad" }, { Needs.HEALTH_LOW, "IGUI_DBL_Health_Hurt" },
            { 0.8, "IGUI_DBL_Health_Scratched" }, { 2, "IGUI_DBL_Health_Fine" } }), f.hurt)
        if Needs.moodOn() then
            row("Mood", word(stress, { { 30, "IGUI_DBL_Mood_Calm" }, { Needs.STRESS_SLOW + 1e-9, "IGUI_DBL_Mood_Uneasy" },
                { Needs.STRESS_NERVOUS + 1e-9, "IGUI_DBL_Mood_Nervous" }, { 101, "IGUI_DBL_Mood_Frantic" } }), f.restless)
        end
    end
    row("Stamina", getText("IGUI_DBL_SheetPercent", pct(out.values.stamina)), f.tired or out.values.stamina <= Dragon.LOW)
    row("Charges", tostring(out.values.charges) .. " / " .. tostring(out.values.chargesMax))
    row("Skill", tostring(level))
    local temper = Robes.stats(info).temper
    if level >= Dragon.SHEET_TEMPER_LEVEL and temper then row("Temper", getText("IGUI_DBL_Temper_" .. temper)) end
    if f.fled then row("State", getText("IGUI_DBL_SheetFled"), true)
    elseif f.nervous then row("State", getText("IGUI_DBL_SheetNervous"), true) end
    -- ---- fiche B : barres (seuils de DBL_Needs et de Dragon, une seule source)
    local quarter = not numbers                    -- sous le niveau 3, les barres vont par quarts (comme des mots)
    local ticks = level >= Dragon.SHEET_TEMPER_LEVEL
    local function bar(key, frac, tone, word, num, tk)
        frac = math.max(0, math.min(1, frac))
        if quarter then frac = math.floor(frac * 4 + 0.5) / 4 end
        local text = numbers and (word .. "  " .. num) or word
        table.insert(out.bars, { key = key, label = getText("IGUI_DBL_Bar_" .. key), frac = frac, tone = tone, text = text,
                                 ticks = ticks and tk or {} })
    end
    out.bars = {}
    local v = out.values
    local tone = function(bad, warn) return bad and "bad" or (warn and "warn" or "ok") end
    bar("Bond", bond / 100, tone(bond < Needs.BOND_FICKLE, bond < Needs.BOND_STAMINA),
        word(bond, { { 20, "IGUI_DBL_Bond_Wary" }, { 40, "IGUI_DBL_Bond_Familiar" }, { 60, "IGUI_DBL_Bond_Attached" },
            { 80, "IGUI_DBL_Bond_Loyal" }, { 101, "IGUI_DBL_Bond_Inseparable" } }),
        tostring(math.floor(bond + 0.5)), { 0.2, 0.4, 0.6, 0.8 })
    bar("Satiety", 1 - hunger, tone(f.starving, f.hungry),
        word(hunger, { { Needs.HUNGER_FED, "IGUI_DBL_Hunger_Full" }, { Needs.HUNGER_LOW + 1e-9, "IGUI_DBL_Hunger_Peckish" },
            { Needs.HUNGER_STARVING + 1e-9, "IGUI_DBL_Hunger_Hungry" }, { 2, "IGUI_DBL_Hunger_Starving" } }),
        getText("IGUI_DBL_SheetPercent", pct(1 - hunger)), { 1 - Needs.HUNGER_STARVING, 1 - Needs.HUNGER_LOW })
    bar("Health", health, tone(health < 0.2, f.hurt),
        word(health, { { 0.2, "IGUI_DBL_Health_Bad" }, { Needs.HEALTH_LOW, "IGUI_DBL_Health_Hurt" },
            { 0.8, "IGUI_DBL_Health_Scratched" }, { 2, "IGUI_DBL_Health_Fine" } }),
        getText("IGUI_DBL_SheetPercent", pct(health)), { Needs.HEALTH_LOW })
    if Needs.moodOn() then
        bar("Calm", 1 - stress / 100, tone(stress > Needs.STRESS_NERVOUS or f.nervous, f.restless),
            word(stress, { { 30, "IGUI_DBL_Mood_Calm" }, { Needs.STRESS_SLOW + 1e-9, "IGUI_DBL_Mood_Uneasy" },
                { Needs.STRESS_NERVOUS + 1e-9, "IGUI_DBL_Mood_Nervous" }, { 101, "IGUI_DBL_Mood_Frantic" } }),
            getText("IGUI_DBL_SheetPercent", pct(1 - stress / 100)),
            { 1 - Needs.STRESS_NERVOUS / 100, 1 - Needs.STRESS_SLOW / 100 })
    end
    local st = v.stamina
    local spent = st <= Dragon.LOW or f.tired
    bar("Stamina", st, tone(spent, st < 0.5),
        getText(spent and "IGUI_DBL_Stamina_Spent" or (st < 0.5 and "IGUI_DBL_Stamina_VeryWinded")
            or (st < 0.75 and "IGUI_DBL_Stamina_Winded") or "IGUI_DBL_Stamina_Rested"),
        getText("IGUI_DBL_SheetPercent", pct(st)), { Dragon.LOW, Dragon.TAKEOFF_MIN })
    local breathOk = Needs.canBreathe(info)
    out.breath = { n = v.charges, max = v.chargesMax, on = level >= 2 or not Skill.on(), blocked = not breathOk }
    -- ---- moodles C : dans un ordre fixe (on apprend leur place), seulement ceux qui posent problème, et la tête
    out.moodles = {}
    local function moodle(id, mt, tip, args) table.insert(out.moodles, { id = id, tone = mt, tip = tip, args = args }) end
    moodle("head", "neutral", "IGUI_DBL_Moodle_Head", { tostring(v.charges), tostring(v.chargesMax) })
    if f.fled then
        local left = info.fledUntil and math.max(1, math.ceil(info.fledUntil - DBL.hours())) or Needs.FLEE_H
        moodle("fled", "bad4", "IGUI_DBL_Moodle_Fled", { tostring(left) })
    else
        if f.tired then moodle("stamina", "bad3", "IGUI_DBL_Moodle_Tired")
        elseif st <= Dragon.LOW then moodle("stamina", "bad3", "IGUI_DBL_Moodle_Stamina_3")
        elseif st < 0.5 then moodle("stamina", "bad2", "IGUI_DBL_Moodle_Stamina_2")
        elseif st < 0.75 then moodle("stamina", "bad1", "IGUI_DBL_Moodle_Stamina_1") end
        if f.starving then moodle("hunger", "bad4", "IGUI_DBL_Moodle_Hunger_2")
        elseif f.hungry then moodle("hunger", "bad2", "IGUI_DBL_Moodle_Hunger_1") end
        if f.hurt then
            if health < 0.1 then moodle("hurt", "bad4", "IGUI_DBL_Moodle_Hurt_3")
            elseif health < 0.25 then moodle("hurt", "bad3", "IGUI_DBL_Moodle_Hurt_2")
            else moodle("hurt", "bad2", "IGUI_DBL_Moodle_Hurt_1") end
        end
        if Needs.moodOn() then
            if f.nervous then moodle("too_nervous", "bad3", "IGUI_DBL_Moodle_TooNervous")
            elseif f.restless then moodle("nervous", stress > Needs.STRESS_NERVOUS and "bad2" or "bad1", "IGUI_DBL_Moodle_Nervous") end
        end
        if bond >= Needs.BOND_DEFEND then moodle("bond", "good", "IGUI_DBL_Moodle_Bond_Inseparable")
        elseif bond >= Needs.BOND_PASSENGER then moodle("bond", "good", "IGUI_DBL_Moodle_Bond_Loyal")
        elseif bond < Needs.BOND_FICKLE then moodle("bond", "bad1", "IGUI_DBL_Moodle_Bond_Wary") end
    end
    -- ---- ligne A au-dessus du cavalier : un morceau par chose, en rouge orangé seulement ce qui est grave
    out.label = {}
    local function piece(text, alert) table.insert(out.label, { text = text, alert = alert == true }) end
    if out.name then piece(getText("IGUI_DBL_LabelName", out.name, out.robe)) end
    piece(getText("IGUI_DBL_LabelStamina", tostring(math.floor(st * 100 + 0.5))), spent)
    if out.breath.blocked then piece(getText("IGUI_DBL_LabelNoFire"), true)
    else piece(getText("IGUI_DBL_LabelCharges", tostring(v.charges), tostring(v.chargesMax))) end
    if f.tired then piece(getText("IGUI_DBL_LabelTired"), true) end
    if f.starving then piece(getText("IGUI_DBL_LabelStarving"), true)
    elseif f.hungry then piece(getText("IGUI_DBL_LabelHungry")) end
    if f.hurt then piece(getText("IGUI_DBL_LabelHurt"), true) end
    if Needs.moodOn() and (f.nervous or f.restless) then
        piece(getText("IGUI_DBL_LabelNervous"), f.nervous or stress > Needs.STRESS_NERVOUS)
    end
    return out
end
