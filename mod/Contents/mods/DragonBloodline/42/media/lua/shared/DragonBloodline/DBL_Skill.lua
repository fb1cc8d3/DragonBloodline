-- Dragon Bloodline : la compétence « Dressage de dragon » (DBL_DragonHandling) et ce que chaque niveau débloque
-- (fichier partagé : le jeu du joueur s'en sert pour le ressenti, le serveur pour la vérité).
--
-- La compétence est déclarée dans media/perks.txt : le jeu la crée au démarrage, chez le joueur ET sur le
-- serveur (CustomPerks.init, recherche 09 § A.1), la range dans la fenêtre des compétences (catégorie
-- « Activités agricoles », à côté de l'Élevage) et la sauvegarde avec le personnage. Le métier « Dragonnier »
-- donne +2 au départ (scripts/DragonBloodline/DBL_Professions.txt).
--
-- Paliers (docs/plan_0.4.md) — option de partie « Progression » ; désactivée, tout est permis comme en 0.3 :
--   0  appeler, monter ; 2 étages au-dessus du sol ; vitesse × 0,7 ; pas de course en vol
--   1  3 étages
--   2  le souffle (6 s entre deux souffles, enflamme les zombies, sans vrai incendie)
--   3  la course en vol ; vitesse × 0,85
--   4  5 étages ; un passager
--   5  le souffle allume de vrais incendies ; 4 s
--   6  vitesse × 1,0
--   7  7 étages
--   8  3 s entre deux souffles
--   9  endurance qui baisse 10 % moins vite
--   10 vitesse × 1,1
--
-- Toutes les fonctions de palier prennent un « palier » t : le niveau (0 à 10) quand la progression est active,
-- nil quand elle est désactivée (Skill.tier). nil donne toujours la valeur de la 0.3.
--
-- L'XP : seul le serveur la donne (addXp, recherche 09 § A.6 et A.9) ; le jeu la renvoie au joueur une fois par
-- seconde. En solo, le même appel donne l'XP sur place. Le jeu d'un joueur en multijoueur n'appelle jamais
-- Skill.addXp (il ne ferait rien : addXp est sans effet chez un joueur).

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Skill = DBL.Skill or {}
local Skill = DBL.Skill

Skill.PERK_ID = "DBL_DragonHandling"
Skill.START_LEVEL = 2           -- niveau de départ du métier (XPBoosts = DBL_DragonHandling=2)

-- XP données (avant les multiplicateurs du jeu et l'option « XP de la compétence »)
Skill.XP_FLIGHT_EVERY = 10      -- 1 XP toutes les 10 s de vol monté (le cavalier seulement)
Skill.XP_ZOMBIE = 1             -- +1 par zombie enflammé par le souffle...
Skill.XP_ZOMBIE_MAX = 4         -- ... 4 au plus par souffle
Skill.XP_LANDING = 3            -- atterrissage doux (le cavalier s'est posé lui-même après un vrai vol)
Skill.XP_LANDING_MIN_S = 15     -- ... après au moins 15 s en l'air (sinon décoller-se poser rapporterait trop)
Skill.XP_CALL = 2               -- appel réussi...
Skill.XP_CALL_EVERY_H = 1.0     -- ... au plus une fois par heure de jeu

-- ---------------------------------------------------------------- la compétence du jeu
local perkCache = nil

-- L'objet compétence du jeu, ou nil si media/perks.txt n'a pas été lu (le mod se comporte alors comme en 0.3).
-- Perks.FromString rend Perks.MAX pour un nom inconnu (PerkFactory$Perks.FromString, recherche 09 § A.1).
function Skill.perk()
    if perkCache == nil then
        local ok, p = pcall(function() return Perks.FromString(Skill.PERK_ID) end)
        if ok and p ~= nil and p ~= Perks.MAX then perkCache = p else perkCache = false end
        DBL.log("perk " .. Skill.PERK_ID .. " found: " .. tostring(perkCache ~= false))
    end
    return perkCache or nil
end

-- La progression est-elle active ? (option de partie, et compétence bien chargée)
function Skill.on()
    return DBL.sandbox("Progression", true) == true and Skill.perk() ~= nil
end

-- Niveau du personnage dans la compétence (0 à 10). Chez un joueur en multijoueur : la copie de son XP que le
-- serveur lui renvoie chaque seconde ; sur le serveur : la vraie.
function Skill.level(player)
    local p = Skill.perk()
    if not p or not player then return 0 end
    local ok, lv = pcall(function() return player:getPerkLevel(p) end)
    if ok and type(lv) == "number" then return math.max(0, math.min(10, lv)) end
    return 0
end

-- Le palier qui s'applique : le niveau, ou nil si la progression est désactivée (tout permis, comme en 0.3).
function Skill.tier(player)
    if not Skill.on() then return nil end
    return Skill.level(player)
end

-- ---------------------------------------------------------------- les paliers
-- Étages permis au-dessus du sol, ou nil (0.3 : DBL.MAX_ALT étages comptés depuis l'étage 0).
function Skill.maxAlt(t)
    if t == nil then return nil end
    if t >= 7 then return 7 end
    if t >= 4 then return 5 end
    if t >= 1 then return 3 end
    return 2
end

-- Multiplicateur de la vitesse de vol.
function Skill.speedMult(t)
    if t == nil then return 1.0 end
    if t >= 10 then return 1.1 end
    if t >= 6 then return 1.0 end
    if t >= 3 then return 0.85 end
    return 0.7
end

function Skill.canRun(t) return t == nil or t >= 3 end
function Skill.canBreathe(t) return t == nil or t >= 2 end
function Skill.realFires(t) return t == nil or t >= 5 end
function Skill.canCarry(t) return t == nil or t >= 4 end

-- Secondes entre deux souffles.
function Skill.breathCooldown(t)
    if t == nil or t >= 8 then return 3.0 end
    if t >= 5 then return 4.0 end
    return 6.0
end

-- Multiplicateur de la consommation d'endurance en vol : −4 % par niveau, et −10 % de plus au palier 9.
-- lv = niveau réel (la compétence joue même sans paliers), t = palier.
function Skill.staminaMult(lv, t)
    local m = 1 - 0.04 * math.max(0, math.min(10, lv or 0))
    if t == nil or t >= 9 then m = m * 0.9 end
    return m
end

-- ---------------------------------------------------------------- l'XP (serveur, ou solo)
-- Donne `amount` XP (avant les multiplicateurs du jeu) au personnage. Le jeu applique ensuite le bonus de
-- départ, Surdoué / Lent d'esprit, les livres et le multiplicateur de partie (recherche 09 § A.7).
-- Un personnage sans bonus de départ dans la compétence (trait d'une partie 0.3, ou donné par un
-- administrateur) n'en recevrait que 25 % : on compense (× 4), pour qu'il apprenne comme les autres.
function Skill.addXp(player, amount, why)
    if DBL.mode() == "client" then return 0 end
    local p = Skill.perk()
    if not p or not player or not amount or amount <= 0 then return 0 end
    local n = amount * DBL.sandbox("SkillXP", 1.0)
    if n <= 0 then return 0 end
    local okb, boost = pcall(function() return player:getXp():getPerkBoost(p) end)
    if okb and boost == 0 then n = n * 4 end
    local ok, err = pcall(addXp, player, p, n)
    if not ok then
        DBL.log("addXp error: " .. tostring(err))
        return 0
    end
    DBL.log(string.format("skill XP +%.2f (%s) to %s", n, tostring(why), tostring(DBL.account and DBL.account(player))))
    return n
end

-- Personnage dragonnier sans bonus de départ et encore au niveau 0 (partie 0.3, ou trait donné en cours de
-- partie) : il reçoit une fois le niveau de départ du métier (2), sans multiplicateur. Une fois par compte.
-- Renvoie true si l'XP a été donnée.
function Skill.grantStart(player, account)
    if DBL.mode() == "client" or not player or not account then return false end
    local p = Skill.perk()
    if not p or not DBL.isRider(player) then return false end
    local md = DBL.store()
    md.skillGranted = md.skillGranted or {}
    if md.skillGranted[account] then return false end
    local okb, boost = pcall(function() return player:getXp():getPerkBoost(p) end)
    if not okb or boost ~= 0 or Skill.level(player) > 0 then
        md.skillGranted[account] = true          -- personnage du métier (bonus 2) ou déjà formé : rien à faire
        return false
    end
    local okt, total = pcall(function() return p:getTotalXpForLevel(Skill.START_LEVEL) end)
    if not okt or type(total) ~= "number" or total <= 0 then total = 150 end   -- (40 + 60) × 1,5
    local ok, err = pcall(addXpNoMultiplier, player, p, total)
    if not ok then
        DBL.log("addXpNoMultiplier error: " .. tostring(err))
        return false
    end
    md.skillGranted[account] = true
    DBL.log(string.format("skill: %s had the trait without the profession boost: %.0f XP given (level %d)",
        tostring(account), total, Skill.START_LEVEL))
    return true
end
