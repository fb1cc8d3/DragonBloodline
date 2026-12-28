-- Dragon Bloodline : les besoins de ton dragon (0.5) — lien, faim, santé, humeur (fichier partagé : le serveur
-- décide, le jeu du joueur s'en sert pour le ressenti et la fiche).
--
-- Plan : docs/plan_0.5.md ; comment le jeu fait pour ses animaux : docs/recherche/08_animaux_du_jeu.md § 2-4.
-- Seuls les dragons à soi (d.owner) ont des besoins ; les sauvages n'en ont pas. Champs du dragon (ModData du
-- serveur ; DBL_Server.lua les met à jour une fois par minute de jeu, et rattrape le temps passé au nid ou hors
-- ligne depuis d.needsAt, par tranches d'une heure de jeu au plus) :
--   bond[compte] (0-100, lien de CE compte : la clé est le nom du compte, jamais le numéro en ligne qui change à
--     chaque connexion, recherche 08 § 4) ; hunger (0 repu - 1) ; health (0-1) ; stress (0-100) ;
--   needsAt (heure de jeu de la dernière mise à jour) ; seenAt (dernière heure où son propriétaire était près de lui) ;
--   petAt (dernière caresse) ; nervousUntil / nervous (trop nerveux pour être monté) ; fledUntil / fled (blessé, il
--   s'est enfui au nid).
-- Chez un joueur en multijoueur, la description « dst » de son dragon donne les mêmes noms (bond est alors un
-- nombre : celui du propriétaire). Les fonctions qui lisent un dragon acceptent les deux.
--
-- Valeurs (plan 0.5, réglables par les options de partie Faim, Santé, Lien, Humeur) :
--   lien : départ 30 (dragons d'avant la 0.5 : 60) ; nourrir +3 (pour 0,1 de faim), caresser +2 (une fois par heure), 1 par
--     2 minutes de vol ensemble, +1 par souffle qui brûle des zombies ; affamé -1 par heure de jeu, jamais vu
--     depuis 3 jours de jeu -1 par jour, blessé par ses propres feux -2.
--     Paliers : < 20 il peut refuser le sifflet (1 fois sur 2) ; >= 40 endurance qui baisse 10 % moins vite ;
--     >= 60 il accepte un passager (en plus du palier 4) ; >= 80 il arrive 2 fois plus vite à l'appel et défend
--     son cavalier posé (griffe un zombie collé au cavalier toutes les 3 s).
--   faim : +0,33 par jour de jeu, +0,02 par minute de vol, +0,01 par souffle ; nourrir de viande : la valeur
--     nourrissante du jeu (HungerChange) / 10 ; > 0,5 endurance maximale 75 % ; > 0,8 ne souffle plus, ne décolle
--     plus, perd du lien et de la santé.
--   santé : repos (posé ou au nid) +0,1 par heure de jeu (× 1,5 repu) ; zombie collé -1/600 par seconde ; ses feux
--     sous lui -0,02 par seconde ; famine -0,05 par heure ; < 0,5 vitesse et endurance -20 % ; à 0 il s'enfuit
--     au nid pour 12 heures de jeu puis revient à 0,3 (option « Le dragon peut mourir » : il meurt).
--   humeur (stress) : zombies près de lui posé +0,04 par zombie par seconde réelle ; faim > 0,5 +1 par heure ; blessé
--     (+2 pour 0,05 de santé perdue) ; propriétaire absent depuis plus d'un jour +1 par heure ; repos -5 par
--     heure ; caresse -10 ; nourriture -5. > 60 il vient 2 fois moins vite ; > 80 il refuse d'être monté
--     (10 minutes de jeu).
-- Caractère des robes (DBL_Robes.lua) : Rouille calme (stress × 0,7), Noir ombrageux (× 1,5, × 0,8 la nuit),
-- Gris docile (lien gagné × 1,5), Pie robuste (santé regagnée × 2).
-- Relecture 0.5 : le temps de jeu sert à la faim, au repos et au rattrapage ; ce qui arrive à un dragon posé (zombies
-- autour et collés, feux) se compte en secondes réelles (une minute de jeu ne dure que 3,75 s). Propriétaire
-- déconnecté (multijoueur) : besoins figés. Au nid, il chasse un peu seul (faim au plus 0,5, pas de famine). Le jeu du
-- joueur reçoit les états calculés par le serveur (info.srv : hungry, starving, hurt, restless, canFly, canBreathe).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.Needs = DBL.Needs or {}
local Needs = DBL.Needs
local Robes = DBL.Robes

-- ---------------------------------------------------------------- valeurs
Needs.BOND_START = 30           -- « il t'a senti le soir de ta Présentation »
Needs.BOND_OLD = 60             -- dragon d'une partie d'avant la 0.5 : 60, pour qu'un cavalier de niveau 4 garde son
                                -- passager (relecture 0.5, point 12 ; un dragon neuf reste à 30)
Needs.BOND_FICKLE = 20          -- en dessous : il peut refuser le sifflet
Needs.BOND_STAMINA = 40         -- à partir de : endurance qui baisse 10 % moins vite
Needs.BOND_PASSENGER = 60       -- à partir de : il accepte un passager
Needs.BOND_DEFEND = 80          -- à partir de : il arrive 2 fois plus vite et défend son cavalier posé
Needs.BOND_FEED = 3             -- pour une viande qui retire 0,1 de faim (au prorata : Needs.FEED_FULL)
Needs.BOND_PET = 2
Needs.BOND_FLIGHT_S = 120       -- 1 point toutes les 2 minutes (réelles) de vol ensemble
Needs.BOND_BREATH = 1           -- souffle qui brûle au moins un zombie
Needs.BOND_STARVE_H = 1         -- affamé : -1 par heure de jeu
Needs.BOND_ABSENT_H = 72        -- jamais vu depuis 3 jours de jeu...
Needs.BOND_ABSENT_DAY = 1       -- ... -1 par jour
Needs.BOND_SELF_FIRE = 2        -- blessé par ses propres feux

Needs.HUNGER_DAY = 0.33         -- par jour de jeu
Needs.HUNGER_FLIGHT_MIN = 0.02  -- par minute (réelle) de vol
Needs.HUNGER_BREATH = 0.01      -- par souffle
Needs.HUNGER_LOW = 0.5          -- au-dessus : endurance maximale 75 %, stress
Needs.HUNGER_STARVING = 0.8     -- au-dessus : ne souffle plus, ne décolle plus, perd lien et santé
Needs.HUNGER_FED = 0.25         -- en dessous : « repu » (santé regagnée × 1,5)
Needs.HUNGER_MIN_FEED = 0.05    -- en dessous, il n'a pas faim : on ne gaspille pas la viande
Needs.FOOD_PER_HUNGER = 0.1     -- faim retirée par point de faim du jeu (steak -0,4 → -0,04 ; poulet entier -0,16)
Needs.STAMINA_HUNGRY = 0.75     -- endurance maximale d'un dragon qui a faim
Needs.FEED_FULL = 0.1           -- une viande qui retire 0,1 de faim donne le gain plein (lien, humeur, XP) ; moins, au
                                -- prorata (un lardon ≈ rien : relecture 0.5, point 3)
Needs.FEED_EVERY_MS = 2500      -- serveur : un repas toutes les 2,5 s par joueur en moyenne (l'action dure ≈ 3 s)
Needs.HUNGER_NEST = 0.5         -- au nid, il chasse un peu seul : sa faim ne dépasse pas 0,5 (et pas de famine)

Needs.HEAL_H = 0.1              -- santé regagnée au repos par heure de jeu
Needs.HEAL_FED = 1.5
Needs.ZOMBIE_HIT_S = 1 / 600    -- par zombie collé, par seconde réelle : 5 zombies collés → santé à 0 en 2 minutes
Needs.ZOMBIE_DIST = 1.2         -- « collé »
Needs.FIRE_HIT_S = 0.02         -- ses feux sous lui, par seconde
Needs.STARVE_HIT_H = 0.05
Needs.HEALTH_LOW = 0.5          -- en dessous : vitesse et endurance -20 %
Needs.FLEE_H = 12               -- à 0 : il reste au nid 12 heures de jeu...
Needs.FLEE_BACK = 0.3           -- ... puis revient à 0,3

Needs.STRESS_ZOMBIE_S = 0.04    -- par zombie à moins de 6 cases du dragon posé, par seconde réelle : 10 zombies →
                                -- nerveux (> 60) en 2 min 30 (relecture 0.5, point 6 : en minutes de jeu, 19 s)
Needs.STRESS_ZOMBIE_DIST = 6
Needs.STRESS_HUNGRY_H = 1
Needs.STRESS_PER_HURT = 40      -- 0,05 de santé perdue → +2 (5 zombies collés : nerveux en ≈ 1 min 50)
Needs.STRESS_ABSENT_H = 1       -- propriétaire absent depuis plus d'un jour de jeu
Needs.ABSENT_H = 24
Needs.STRESS_REST_H = 5
Needs.STRESS_PET = 10
Needs.STRESS_FEED = 5
Needs.STRESS_SLOW = 60          -- au-dessus : il vient 2 fois moins vite
Needs.STRESS_NERVOUS = 80       -- au-dessus : il refuse d'être monté...
Needs.NERVOUS_H = 10 / 60       -- ... pendant 10 minutes de jeu

Needs.PET_EVERY_H = 1           -- une caresse par heure de jeu (comme le minuteur de caresse du jeu)
Needs.CARE_DIST = 3             -- caresser, nourrir : à 3 cases au plus (ISPetAnimal : moins de 3)
Needs.SEEN_DIST = 30            -- « il l'a vu » : son propriétaire à moins de 30 cases
Needs.DEFEND_EVERY_S = 3
Needs.DEFEND_DIST = 1.2
Needs.DEFEND_OWNER_DIST = 2     -- il défend aussi son propriétaire à pied, à 2 cases au plus de lui posé
Needs.CATCHUP_MAX_H = 24 * 60   -- rattrapage : 60 jours de jeu au plus

-- Viandes que le dragon mange (FoodType des objets du jeu, scripts/generated/items) : crues ou cuites, pas les
-- boîtes ouvertes (étiquette base:hasmetal), jamais pourries.
Needs.MEAT_TYPES = { Meat = true, Beef = true, Poultry = true, Game = true, Venison = true, Sausage = true, Bacon = true }

-- ---------------------------------------------------------------- options
function Needs.hungerRate() return math.max(0, DBL.sandbox("HungerRate", 1.0)) end
function Needs.damageRate() return math.max(0, DBL.sandbox("DragonDamage", 1.0)) end
function Needs.bondRate() return math.max(0, DBL.sandbox("BondRate", 1.0)) end
function Needs.moodOn() return DBL.sandbox("Mood", true) == true end
function Needs.canDie() return DBL.sandbox("DragonCanDie", false) == true end
function Needs.feedOthers() return DBL.sandbox("FeedOthers", false) == true end

-- ---------------------------------------------------------------- données
-- Le dragon a-t-il des besoins ? (un dragon à soi ; pas les sauvages)
function Needs.has(d)
    return type(d) == "table" and d.owner ~= nil and not d.wild
end

-- Besoins d'un nouveau dragon (lien de départ pour ce compte).
function Needs.init(d, account, bond)
    local now = DBL.hours()
    d.bond = d.bond or {}
    if account ~= nil then d.bond[account] = bond or Needs.BOND_START end
    d.hunger, d.health, d.stress = 0, 1, 0
    d.needsAt, d.seenAt = now, now
    d.newborn = Needs.NEWBORN_MINUTES
end

-- 0.10.28 : les deux premières minutes de jeu d'un nouveau dragon donnent le départ de ses besoins. Une partie qui
-- commence à 7 h : l'âge du monde (GameTime.getWorldAgeHours) saute de 0 à 24 heures à la première image, après la
-- création du personnage et de son dragon ; il avait un tiers de faim et un jour d'absence dès la première minute
-- (relecture du 2026-12-28). Deux et non une : la première peut tomber juste avant le saut.
Needs.NEWBORN_MINUTES = 2
function Needs.newbornMinute(d, nowH)
    local left = tonumber(d.newborn)
    if left == nil then return end
    d.newborn = left > 1 and left - 1 or nil
    d.needsAt, d.seenAt = nowH, nowH
end

-- Dragon d'une partie d'avant la 0.5 (ou valeurs absentes) : lien 60, repu, en bonne santé, calme. Le temps passé
-- avant la 0.5 ne compte pas (needsAt = maintenant).
function Needs.ensure(d)
    if not Needs.has(d) then return end
    if d.needsAt == nil or type(d.bond) ~= "table" then
        local bonds = type(d.bond) == "table" and d.bond or {}
        Needs.init(d, nil)
        d.bond = bonds
        if d.bond[d.owner] == nil then d.bond[d.owner] = Needs.BOND_OLD end
        DBL.log(string.format("needs of dragon #%d: started (bond %d)", d.id, d.bond[d.owner]))
    end
    if d.bond[d.owner] == nil then d.bond[d.owner] = Needs.BOND_START end
    if d.hunger == nil then d.hunger = 0 end
    if d.health == nil then d.health = 1 end
    if d.stress == nil then d.stress = 0 end
end

-- Lien d'un compte avec ce dragon (le propriétaire si account est nil). Un dragon (table de liens) ou sa
-- description reçue (« dst » : le lien du propriétaire, un nombre).
function Needs.bondOf(info, account)
    if type(info) ~= "table" then return 0 end
    local b = info.bond
    if type(b) == "number" then return b end
    if type(b) ~= "table" then return 0 end
    return b[account or info.owner] or 0
end

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- La nuit (21 h - 6 h, heure du jeu) : le Noir de gouffre y est à l'aise.
function Needs.isNight()
    local ok, h = pcall(function() return getGameTime():getHour() end)
    if not ok or type(h) ~= "number" then return false end
    return h >= 21 or h < 6
end

-- ---------------------------------------------------------------- changer un besoin (serveur, ou solo)
-- Lien : gains × option × caractère (Gris docile × 1,5) ; pertes × option. Renvoie le changement appliqué.
function Needs.addBond(d, account, delta)
    if not Needs.has(d) or delta == 0 then return 0 end
    account = account or d.owner
    d.bond = d.bond or {}
    local v = delta * Needs.bondRate()
    if v > 0 then v = v * (Robes.stats(d).bondMult or 1) end
    local before = d.bond[account] or ((account == d.owner) and Needs.BOND_START or 0)   -- (un autre joueur part de 0)
    d.bond[account] = clamp(before + v, 0, 100)
    return d.bond[account] - before
end

-- Humeur : hausses × caractère (Rouille × 0,7 ; Noir × 1,5, × 0,8 la nuit) ; option « Humeur » décochée : 0.
function Needs.addStress(d, delta, night)
    if not Needs.has(d) then return 0 end
    if not Needs.moodOn() then d.stress = 0; return 0 end
    local v = delta
    if v > 0 then
        local st = Robes.stats(d)
        if night == nil then night = Needs.isNight() end
        v = v * ((night and st.stressNight) or st.stressMult or 1)
    end
    local before = d.stress or 0
    d.stress = clamp(before + v, 0, 100)
    return d.stress - before
end

-- Faim : × option (0 : jamais faim).
function Needs.addHunger(d, delta)
    if not Needs.has(d) then return 0 end
    local before = d.hunger or 0
    local v = delta
    if v > 0 then v = v * Needs.hungerRate() end
    d.hunger = clamp(before + v, 0, 1)
    if Needs.hungerRate() <= 0 then d.hunger = 0 end
    return d.hunger - before
end

-- Blessure : × option « Santé » (0 : invulnérable) ; le stress monte avec (+2 pour 0,05). Renvoie la santé perdue.
function Needs.hurt(d, amount, night)
    if not Needs.has(d) or amount <= 0 then return 0 end
    local v = amount * Needs.damageRate()
    if v <= 0 then return 0 end
    local before = d.health or 1
    d.health = clamp(before - v, 0, 1)
    local lost = before - d.health
    if lost > 0 then Needs.addStress(d, lost * Needs.STRESS_PER_HURT, night) end
    return lost
end

-- Soin : × caractère (Pie robuste × 2).
function Needs.heal(d, amount)
    if not Needs.has(d) or amount <= 0 then return 0 end
    local before = d.health or 1
    d.health = clamp(before + amount * (Robes.stats(d).healMult or 1), 0, 1)
    return d.health - before
end

-- Besoins figés pendant dt heures de jeu (propriétaire déconnecté, multijoueur) : rien ne change, et les horloges
-- (dernière fois vu, fuite, nervosité) avancent d'autant, pour que ce temps ne compte pas comme une absence.
function Needs.freezeFor(d, dtH)
    if not Needs.has(d) or not dtH or dtH <= 0 then return end
    if d.seenAt ~= nil then d.seenAt = d.seenAt + dtH end
    if d.fledUntil ~= nil then d.fledUntil = d.fledUntil + dtH end
    if d.nervousUntil ~= nil then d.nervousUntil = d.nervousUntil + dtH end
    if d.needsAt ~= nil then d.needsAt = d.needsAt + dtH end
end

-- ---------------------------------------------------------------- le temps qui passe
-- ctx : resting (posé ou au nid, sans zombie autour), zombies (zombies à moins de 6 cases, dragon posé : pas de repos),
-- night, atNest (au nid : il chasse un peu seul).
-- dtH : heures de jeu (une heure au plus : DBL_Server.lua découpe le rattrapage).
function Needs.pass(d, dtH, nowH, ctx)
    if not Needs.has(d) or dtH <= 0 then return end
    ctx = ctx or {}
    local night = ctx.night
    -- faim ; au nid, il chasse un peu seul : sa faim ne dépasse pas 0,5 (revenu affamé, il mange jusqu'à 0,5)
    local rise = Needs.HUNGER_DAY / 24 * dtH
    if ctx.atNest then
        local h0 = d.hunger or 0
        if h0 > Needs.HUNGER_NEST then
            d.hunger = math.max(Needs.HUNGER_NEST, h0 - rise * math.max(1, Needs.hungerRate()))
        else
            Needs.addHunger(d, rise)
            d.hunger = math.min(d.hunger, Needs.HUNGER_NEST)
        end
    else
        Needs.addHunger(d, rise)
    end
    local hunger = d.hunger or 0
    local starving = hunger > Needs.HUNGER_STARVING and not ctx.atNest
    -- santé
    if starving then
        Needs.hurt(d, Needs.STARVE_HIT_H * dtH, night)
    elseif ctx.resting and not d.fled and (d.health or 1) < 1 then    -- enfui, il ne guérit pas (mais il se calme, plus bas)
        local k = (hunger < Needs.HUNGER_FED) and Needs.HEAL_FED or 1
        Needs.heal(d, Needs.HEAL_H * k * dtH)
    end
    -- lien
    if starving then Needs.addBond(d, d.owner, -Needs.BOND_STARVE_H * dtH) end
    local unseen = nowH - (d.seenAt or nowH)
    if unseen > Needs.BOND_ABSENT_H then
        local over = math.min(dtH, unseen - Needs.BOND_ABSENT_H)
        Needs.addBond(d, d.owner, -Needs.BOND_ABSENT_DAY / 24 * over)
    end
    -- humeur
    if Needs.moodOn() then
        if hunger > Needs.HUNGER_LOW then Needs.addStress(d, Needs.STRESS_HUNGRY_H * dtH, night) end
        -- la part de ces heures où son propriétaire est absent depuis plus d'un jour : pas de repos, le stress monte
        local absentH = math.max(0, math.min(dtH, unseen - Needs.ABSENT_H))
        if absentH > 0 then Needs.addStress(d, Needs.STRESS_ABSENT_H * absentH, night) end
        if ctx.resting and (ctx.zombies or 0) == 0 and dtH - absentH > 0 then
            Needs.addStress(d, -Needs.STRESS_REST_H * (dtH - absentH), night)
        end
    else
        d.stress = 0
    end
end

-- États qui découlent des besoins, à l'heure nowH : nerveux (refuse d'être monté), enfui (blessé), revenu.
-- Renvoie « fled » si sa santé vient de tomber à 0 (DBL_Server.lua le renvoie au nid, ou il meurt), « back » s'il
-- revient de sa fuite, sinon nil.
function Needs.updateFlags(d, nowH)
    if not Needs.has(d) then return nil end
    local out = nil
    if Needs.moodOn() and (d.stress or 0) > Needs.STRESS_NERVOUS then
        d.nervousUntil = nowH + Needs.NERVOUS_H
    end
    if d.nervousUntil ~= nil and nowH >= d.nervousUntil then d.nervousUntil = nil end
    if not Needs.moodOn() then d.nervousUntil = nil end
    d.nervous = d.nervousUntil ~= nil
    if d.fledUntil ~= nil then
        if nowH >= d.fledUntil then
            d.fledUntil = nil
            d.health = math.max(d.health or 0, Needs.FLEE_BACK)
            out = "back"
        end
    elseif (d.health or 1) <= 0 then
        d.fledUntil = nowH + Needs.FLEE_H
        out = "fled"
    end
    d.fled = d.fledUntil ~= nil
    return out
end

-- ---------------------------------------------------------------- effets (le dragon, ou sa description)
-- Faim, santé, humeur d'un dragon ou de sa description, avec les valeurs neutres s'il n'en a pas.
local function vals(info)
    if type(info) ~= "table" then return 0, 1, 0 end
    return info.hunger or 0, info.health or 1, info.stress or 0
end

-- Les états que le serveur a calculés (description « dst » chez le joueur, champ srv), ou nil : le jeu du joueur ne
-- recompare pas des valeurs arrondies au centième (relecture 0.5, point 7).
local function srv(info)
    if type(info) == "table" and type(info.srv) == "table" then return info.srv end
    return nil
end

function Needs.isHungry(info)
    local f = srv(info); if f then return f.hungry == true end
    local h = vals(info); return h > Needs.HUNGER_LOW
end
function Needs.isStarving(info)
    local f = srv(info); if f then return f.starving == true end
    local h = vals(info); return h > Needs.HUNGER_STARVING
end
function Needs.isHurt(info)
    local f = srv(info); if f then return f.hurt == true end
    local _, he = vals(info); return he < Needs.HEALTH_LOW
end
function Needs.isNervous(info) return type(info) == "table" and info.nervous == true end
function Needs.isRestless(info)
    local f = srv(info); if f then return f.restless == true end
    local _, _, s = vals(info); return Needs.moodOn() and s > Needs.STRESS_SLOW
end

-- Les états à envoyer au propriétaire (serveur), calculés ici une seule fois.
function Needs.serverFlags(d)
    return { hungry = Needs.isHungry(d), starving = Needs.isStarving(d), hurt = Needs.isHurt(d),
             restless = Needs.isRestless(d) }
end

-- Endurance maximale (75 % s'il a faim).
function Needs.maxStamina(info)
    if Needs.isHungry(info) then return Needs.STAMINA_HUNGRY end
    return 1
end

-- Multiplicateur de la consommation d'endurance en vol : lien >= 40 × 0,9 ; santé < 0,5 : endurance 20 % plus
-- courte (× 1 / 0,8).
function Needs.staminaMult(info)
    local m = 1
    if Needs.bondOf(info) >= Needs.BOND_STAMINA then m = m * 0.9 end
    if Needs.isHurt(info) then m = m / 0.8 end
    return m
end

-- Multiplicateur de la vitesse de vol (santé < 0,5 : × 0,8).
function Needs.speedMult(info)
    if Needs.isHurt(info) then return 0.8 end
    return 1
end

-- Multiplicateur de la vitesse quand il répond à l'appel (lien >= 80 : × 2 ; stress > 60 : × 0,5).
function Needs.callSpeedMult(info)
    local m = 1
    if Needs.bondOf(info) >= Needs.BOND_DEFEND then m = m * 2 end
    if Needs.isRestless(info) then m = m * 0.5 end
    return m
end

-- Accepte-t-il un passager ? (lien du propriétaire >= 60 ; le palier 4 est vérifié à part)
function Needs.passengerOK(d)
    if not Needs.has(d) then return true end
    return Needs.bondOf(d) >= Needs.BOND_PASSENGER
end

-- Défend-il son cavalier posé ? (lien >= 80)
function Needs.defends(info)
    return Needs.bondOf(info) >= Needs.BOND_DEFEND
end

-- Peut-il souffler ? Renvoie ok, clé du message.
function Needs.canBreathe(info)
    local f = srv(info)
    if f and f.canBreathe ~= nil then
        if f.canBreathe then return true, nil end
        return false, "IGUI_DBL_TooHungryBreath"
    end
    if Needs.isStarving(info) then return false, "IGUI_DBL_TooHungryBreath" end
    return true, nil
end

-- Peut-il décoller (faim) ? Renvoie ok, clé du message.
function Needs.canTakeOff(info)
    if Needs.isStarving(info) then return false, "IGUI_DBL_TooHungryFly" end
    return true, nil
end

-- Peut-on le caresser à l'heure nowH ? (une fois par heure de jeu)
function Needs.petReady(info, nowH)
    if type(info) ~= "table" or info.petAt == nil then return true end
    return nowH - info.petAt >= Needs.PET_EVERY_H
end

-- ---------------------------------------------------------------- viande
-- Cet objet est-il une viande que le dragon mange ? (crue ou cuite, pas pourrie, pas en boîte) Renvoie ok, raison.
function Needs.isMeat(item)
    if item == nil then return false, "IGUI_DBL_NotMeat" end
    local ok, food = pcall(function() return instanceof(item, "Food") end)
    if not ok or not food then return false, "IGUI_DBL_NotMeat" end
    local okt, ft = pcall(function() return item:getFoodType() end)
    if not okt or type(ft) ~= "string" or not Needs.MEAT_TYPES[ft] then return false, "IGUI_DBL_NotMeat" end
    -- boîtes ouvertes : étiquette base:hasmetal. hasTag ne prend qu'un ItemTag (jar 42.22 : hasTag(ItemTag) et
    -- hasTag(ItemTag[]), pas de chaîne ; relecture 0.5, point 2) : appelé sans pcall, une erreur se verrait
    local metal = ItemTag and ItemTag.HAS_METAL
    if metal ~= nil and item:hasTag(metal) then return false, "IGUI_DBL_NotMeat" end
    local okh, hc = pcall(function() return item:getHungerChange() end)
    if not okh or type(hc) ~= "number" or hc >= 0 then return false, "IGUI_DBL_NotMeat" end
    local okr, rotten = pcall(function() return item:isRotten() end)
    if okr and rotten == true then return false, "IGUI_DBL_MeatRotten" end
    return true, nil
end

-- Faim retirée par cette viande (valeur nourrissante du jeu, qui suit ce qu'il reste d'un morceau entamé).
function Needs.feedValue(item)
    local ok, hc = pcall(function() return item:getHungerChange() end)
    if not ok or type(hc) ~= "number" then return 0 end
    return math.abs(hc) * Needs.FOOD_PER_HUNGER
end

-- Les viandes de l'inventaire de ce joueur (sacs compris), pour le menu « Nourrir ».
function Needs.meatsOf(player)
    local out = {}
    if not player then return out end
    local ok, list = pcall(function()
        return player:getInventory():getAllEvalRecurse(function(it) return Needs.isMeat(it) end)
    end)
    if not ok or not list then return out end
    for i = 0, list:size() - 1 do table.insert(out, list:get(i)) end
    return out
end
