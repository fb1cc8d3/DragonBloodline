-- Dragon Bloodline : la compétence « Dressage de dragon » (DBL_DragonHandling) et ce que chaque niveau débloque
-- (fichier partagé : le jeu du joueur s'en sert pour le ressenti, le serveur pour la vérité).
--
-- La compétence est déclarée dans media/perks.txt : le jeu la crée au démarrage, chez le joueur ET sur le
-- serveur (CustomPerks.init, recherche 09 § A.1), la range dans la fenêtre des compétences (catégorie
-- « Activités agricoles », à côté de l'Élevage) et la sauvegarde avec le personnage. Le métier « Dragonnier »
-- donne +2 au départ (scripts/DragonBloodline/DBL_Professions.txt).
--
-- Paliers (docs/plan_0.4.md) — option de partie « Progression » ; désactivée, tout est débloqué comme au niveau 10
-- (l'endurance du dragon et les charges du souffle restent : ce ne sont pas des paliers) :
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
-- 10 quand elle est désactivée (Skill.tier) ; nil vaut aussi 10.
--
-- L'XP : seul le serveur la donne (addXp, recherche 09 § A.6 et A.9) ; le jeu la renvoie au joueur une fois par
-- seconde. En solo, le même appel donne l'XP sur place. Le jeu d'un joueur en multijoueur n'appelle jamais
-- Skill.addXp (il ne ferait rien : addXp est sans effet chez un joueur).
-- Piège du jeu : addXp ne fait rien si le personnage n'est pas « dans le monde » (isExistInTheWorld, testé en
-- premier par LuaManager$GlobalObject.addXp). Sur le serveur, la copie d'un cavalier en plein air n'a pas de case
-- (IsoPlayer.updateRemotePlayer : removeFromSquare, puis ensureOnTile aux étages zi et zi+1 seulement) : elle
-- n'est dans le monde qu'au sol ou près d'un bâtiment. L'XP gagnée en vol est donc mise en réserve et versée dès que
-- le personnage est de nouveau dans le monde (Skill.payBank, appelé chaque seconde par le serveur ; au plus tard à
-- l'atterrissage).
-- 0.10.8 : la réserve (DBL_xpKept) et la marque « niveau de départ donné » (DBL_startGiven) sont rangées dans les
-- données du personnage, dans la copie du serveur (comme DBL_whistle ; le jeu du joueur ne l'écrase plus depuis la
-- 0.10.5) : elles disparaissent avec lui. Jusqu'à la 0.10.7, elles l'étaient par compte, dans les données de la
-- partie : un dragonnier mort en plein vol laissait sa réserve au personnage suivant du même compte, et un
-- personnage recréé à qui un administrateur donnait le trait n'avait pas son niveau de départ (relecture du
-- 2026-12-18).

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
Skill.XP_PET = 2                -- 0.5 : caresser son dragon (une fois par heure de jeu, DBL_Needs.lua)
Skill.XP_FEED = 2               -- 0.5 : le nourrir de viande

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

-- Le palier qui s'applique : le niveau, ou 10 si la progression est désactivée (tout débloqué).
function Skill.tier(player)
    if not Skill.on() then return 10 end
    return Skill.level(player)
end

-- ---------------------------------------------------------------- les paliers
-- Étages permis au-dessus du sol.
function Skill.maxAlt(t)
    t = t or 10
    if t >= 7 then return 7 end
    if t >= 4 then return 5 end
    if t >= 1 then return 3 end
    return 2
end

-- Multiplicateur de la vitesse de vol.
function Skill.speedMult(t)
    t = t or 10
    if t >= 10 then return 1.1 end
    if t >= 6 then return 1.0 end
    if t >= 3 then return 0.85 end
    return 0.7
end

function Skill.canRun(t) return (t or 10) >= 3 end
function Skill.canBreathe(t) return (t or 10) >= 2 end
function Skill.realFires(t) return (t or 10) >= 5 end
function Skill.canCarry(t) return (t or 10) >= 4 end

-- Secondes entre deux souffles.
function Skill.breathCooldown(t)
    t = t or 10
    if t >= 8 then return 3.0 end
    if t >= 5 then return 4.0 end
    return 6.0
end

-- Multiplicateur de la consommation d'endurance en vol : −4 % par niveau, et −10 % de plus au palier 9
-- (t = palier : le niveau, ou 10 sans progression).
function Skill.staminaMult(t)
    t = math.max(0, math.min(10, t or 10))
    local m = 1 - 0.04 * t
    if t >= 9 then m = m * 0.9 end
    return m
end

-- ---------------------------------------------------------------- l'XP (serveur, ou solo)
-- Donne `amount` XP (avant les multiplicateurs du jeu) au personnage. Le jeu applique ensuite le bonus de
-- départ, Surdoué / Lent d'esprit, les livres et le multiplicateur de partie (recherche 09 § A.7).
-- Un personnage sans bonus de départ dans la compétence (trait d'une partie 0.3, ou donné par un
-- administrateur) n'en recevrait que 25 % : on compense (× 4), pour qu'il apprenne comme les autres.
-- Pas dans le monde (voir l'en-tête), l'XP va en réserve. Renvoie l'XP donnée tout de suite (0 si elle est
-- en réserve ou s'il n'y a rien à donner).
function Skill.inWorld(player)
    local ok, v = pcall(function() return player:isExistInTheWorld() end)
    return not ok or v == true
end

-- La réserve d'une partie de la 0.10.7 au plus tard (par compte, données de la partie) : versée une fois, comme avant.
local function oldBank(account)
    local st = DBL.store()
    local n = account and st.xpBank and tonumber(st.xpBank[account])
    return st, (n and n > 0) and n or nil
end

function Skill.addXp(player, amount, why)
    if DBL.mode() == "client" then return 0 end
    local p = Skill.perk()
    if not p or not player or not amount or amount <= 0 then return 0 end
    local n = amount * DBL.sandbox("SkillXP", 1.0)
    if n <= 0 then return 0 end
    local okb, boost = pcall(function() return player:getXp():getPerkBoost(p) end)
    if okb and boost == 0 then n = n * 4 end
    local account = DBL.account(player)
    if not Skill.inWorld(player) then
        local md = player:getModData()
        md.DBL_xpKept = (tonumber(md.DBL_xpKept) or 0) + n
        DBL.log(string.format("skill XP +%.2f (%s) kept for %s: not in the world (%.2f kept)", n, tostring(why),
            tostring(account), md.DBL_xpKept))
        return 0
    end
    local ok, err = pcall(addXp, player, p, n)
    if not ok then
        DBL.log("addXp error: " .. tostring(err))
        return 0
    end
    DBL.log(string.format("skill XP +%.2f (%s) to %s", n, tostring(why), tostring(account)))
    return n
end

-- La réserve d'XP de ce personnage, versée s'il est dans le monde et toujours de la lignée. Renvoie l'XP versée.
function Skill.payBank(player)
    if DBL.mode() == "client" or not player then return 0 end
    local account = DBL.account(player)
    local md = player:getModData()
    local st, old = oldBank(account)
    local n = (tonumber(md.DBL_xpKept) or 0) + (old or 0)
    if n <= 0 then return 0 end
    local p = Skill.perk()
    if not p or not DBL.isRider(player) or not Skill.inWorld(player) then return 0 end
    local ok, err = pcall(addXp, player, p, n)
    if not ok then
        DBL.log("addXp error (kept XP): " .. tostring(err))
        return 0
    end
    md.DBL_xpKept = nil
    if old then st.xpBank[account] = nil end
    DBL.log(string.format("skill XP +%.2f kept in flight, given to %s", n, tostring(account)))
    return n
end

-- Personnage dragonnier sans bonus de départ et encore au niveau 0 (partie 0.3, ou trait donné en cours de
-- partie) : il reçoit une fois le niveau de départ du métier (2), sans multiplicateur. Une fois par personnage
-- (0.10.8 ; par compte avant : voir l'en-tête). Une marque par compte d'une partie plus ancienne n'est plus lue : un
-- personnage déjà servi est au niveau 2 au moins, et le test du niveau le laisse de côté.
-- Renvoie true si l'XP a été donnée.
function Skill.grantStart(player, account)
    if DBL.mode() == "client" or not player or not account then return false end
    local p = Skill.perk()
    if not p or not DBL.isRider(player) then return false end
    local md = player:getModData()
    if md.DBL_startGiven then return false end
    local okb, boost = pcall(function() return player:getXp():getPerkBoost(p) end)
    if not okb or boost ~= 0 or Skill.level(player) > 0 then
        md.DBL_startGiven = true                 -- personnage du métier (bonus 2) ou déjà formé : rien à faire
        return false
    end
    -- addXpNoMultiplier ne ferait rien hors du monde (même piège que addXp) : on réessaiera (Server.payXp)
    if not Skill.inWorld(player) then return false end
    local okt, total = pcall(function() return p:getTotalXpForLevel(Skill.START_LEVEL) end)
    if not okt or type(total) ~= "number" or total <= 0 then total = 150 end   -- (40 + 60) × 1,5
    local ok, err = pcall(addXpNoMultiplier, player, p, total)
    if not ok then
        DBL.log("addXpNoMultiplier error: " .. tostring(err))
        return false
    end
    -- marqué « donné » seulement si le niveau est vraiment monté
    if Skill.level(player) < Skill.START_LEVEL then
        DBL.log("skill: start level for " .. tostring(account) .. " not given yet (will try again)")
        return false
    end
    md.DBL_startGiven = true
    DBL.log(string.format("skill: %s had the trait without the profession boost: %.0f XP given (level %d)",
        tostring(account), total, Skill.START_LEVEL))
    return true
end
