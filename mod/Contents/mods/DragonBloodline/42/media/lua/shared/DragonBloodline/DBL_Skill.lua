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
-- La réserve appartient au personnage, pas au compte. Jusqu'à la 0.10.7, elle était rangée par compte : un dragonnier
-- mort en plein vol la laissait au personnage suivant du même compte (relecture du 2026-12-18).
-- 0.10.8 : rangée dans les données du personnage (getModData), copie du serveur. Mais le jeu du joueur y renvoie sa
-- propre copie entière (transmitModData), qui remplace celle du serveur : la barre d'accès rapide du jeu le fait à
-- chaque vêtement mis ou retiré (ISHotbar.savePosition), une recette mise en favori aussi (ISWidgetTitleHeader). La
-- réserve, que le jeu du joueur n'a pas, était perdue (vu en jeu 42.23.0 : une ceinture retirée) ; et une copie
-- périmée revenue au joueur à sa reconnexion pouvait la faire verser plusieurs fois.
-- 0.10.9 : gardée par le serveur seul, dans les données de la partie (xpKept[compte] = { n, who = nom du
-- personnage }) ; vidée à la mort du personnage (OnCharacterDeath, et isDead() vu chaque seconde par Server.payXp,
-- l'évènement pouvant manquer une mort) ; refusée à un personnage d'un autre nom (un nouveau personnage du compte).
-- La réserve de la 0.10.8 (DBL_xpKept, version jamais publiée) n'est pas lue : une copie périmée chez le joueur
-- la renverrait sans fin. Un nouveau personnage du même nom, quand la mort a échappé aux deux contrôles : sa création
-- (OnNewGame) vide la réserve du compte (0.10.11).
-- La marque « niveau de départ donné » (DBL_startGiven) reste dans les données du personnage (0.10.8 ; par compte
-- avant : un personnage recréé à qui un administrateur donnait le trait n'avait plus son niveau de départ). Le jeu du
-- joueur l'efface aussi, sans dégât : Skill.grantStart la repose seule, car un personnage servi est au niveau 2 au
-- moins et le test du niveau ne lui redonne rien.
-- 0.10.10 : un administrateur peut renommer un personnage (fenêtre Statistiques du joueur : setForename ou setSurname,
-- puis sendPlayerStatsChange, que le serveur applique à sa copie). Jusqu'à la 0.10.9, le personnage renommé perdait sa
-- réserve (« un autre nom ») et recevait une seconde lettre et un second sifflet (les listes de DBL_LoreServer.lua le
-- reconnaissent aussi à son nom ; relecture du tour 6, vu en jeu 42.23.0 en partie hébergée). Le serveur note le nom
-- du personnage de chaque compte (names[compte], Skill.followName, chaque seconde et avant la lettre) : un autre nom
-- sans mort entre les deux est un renommage, et la réserve et les listes suivent le nouveau nom. La mort efface la
-- note (Skill.forget), un nouveau personnage la refait (OnNewGame, Skill.newCharacter) : un personnage recréé n'est
-- jamais pris pour un renommé.
-- 0.10.11 : la 0.10.10 ne voyait le renommage qu'au passage suivant de Server.payXp (une fois par seconde) ; une XP
-- arrivée entre les deux (vol, atterrissage, souffle : Server.careStep passe avant) jetait encore la réserve sous
-- l'ancien nom, et une mort dans cette seconde la laissait sous l'ancien nom (relecture du tour 7). Skill.addXp et
-- Skill.forget suivent donc le nom d'abord. Et un nouveau personnage (OnNewGame) vide la réserve de son compte : elle ne
-- peut être qu'à un personnage d'avant, mort sans que le serveur l'ait vu.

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

-- Le nom du personnage (un nouveau personnage du compte en a un autre, le plus souvent).
local function who(player)
    local ok, v = pcall(function() return player:getFullName() end)
    return ok and v or "?"
end

-- 0.10.12 : le personnage vu en dernier pour chaque compte (Skill.followName, Skill.newCharacter), en mémoire seulement.
-- Une mort qui n'est pas la sienne (l'animal d'un champ, un personnage non joueur d'un autre mod : ce sont aussi des
-- IsoPlayer) n'est pas prise pour la sienne sous un autre nom.
local lastSeen = {}

-- 0.10.13 : ce personnage est-il un joueur en ligne (ou le joueur du solo) ? Un animal ou un personnage non joueur d'un
-- autre mod n'en est jamais un.
local function isOnline(player)
    for _, p in ipairs(DBL.onlinePlayers()) do
        if p == player then return true end
    end
    return false
end

-- 0.10.13 : lastSeen ne garde que des joueurs en ligne, pas l'objet d'un joueur parti (Server.payXp, chaque seconde).
function Skill.pruneSeen()
    local on, gone = {}, {}
    for _, p in ipairs(DBL.onlinePlayers()) do on[p] = true end
    for account, p in pairs(lastSeen) do
        if not on[p] then table.insert(gone, account) end
    end
    for _, account in ipairs(gone) do lastSeen[account] = nil end
end

-- Pour les bancs : le personnage vu en dernier pour ce compte, ou nil.
function Skill.seenBy(account)
    return lastSeen[account]
end

-- La réserve de ce personnage (0.10.9) : { n, who } dans les données de la partie, ou nil.
local function kept(account)
    local st = DBL.store()
    return st, account and st.xpKept and st.xpKept[account] or nil
end

-- Le personnage est mort : sa réserve part avec lui (OnCharacterDeath, et Server.payXp pour un mort que l'évènement a
-- manqué), et le nom noté pour son compte aussi (0.10.10 : le personnage suivant n'est pas un renommé). Renvoie l'XP
-- perdue.
function Skill.forget(player)
    if DBL.mode() == "client" or not player then return 0 end
    local account = DBL.account(player)
    -- 0.10.12 : lui seul ; 0.10.13 : personne de vu sur ce compte (démarrage, chargement) : un joueur en ligne seulement
    local seen = account and lastSeen[account]
    if account ~= nil and (seen == player or (seen == nil and isOnline(player))) then
        Skill.followName(player, true)      -- 0.10.11 : renommé dans la seconde avant sa mort
    end
    local st, e = kept(account)
    if account and st.names and st.names[account] == who(player) then st.names[account] = nil end
    if not e or e.who ~= who(player) then return 0 end
    st.xpKept[account] = nil
    DBL.log(string.format("skill XP kept for %s (%s) dropped: the character died (%.2f)", tostring(account),
        tostring(e.who), tonumber(e.n) or 0))
    return tonumber(e.n) or 0
end

-- 0.10.10 : le nom du personnage de ce compte, noté par le serveur. Un autre nom alors que le personnage noté n'est pas
-- mort (Skill.forget aurait effacé la note) est un renommage par un administrateur : la réserve et les listes de la
-- lettre et du sifflet (DBL.Lore.renamed) suivent le nouveau nom. Renvoie l'ancien nom après un renommage, sinon nil.
-- evenDead (0.10.11, Skill.forget) : aussi pour un personnage qui vient de mourir.
function Skill.followName(player, evenDead)
    if DBL.mode() == "client" or not player or (not evenDead and player:isDead()) then return nil end
    local account = DBL.account(player)
    local name = who(player)
    if not account or name == "?" then return nil end
    if not evenDead then lastSeen[account] = player end
    local st = DBL.store()
    st.names = st.names or {}
    local old = st.names[account]
    if old == name then return nil end
    st.names[account] = name
    if old == nil then return nil end
    local e = st.xpKept and st.xpKept[account]
    if e and e.who == old then e.who = name end
    if DBL.Lore and DBL.Lore.renamed then DBL.Lore.renamed(player, old, name) end
    DBL.log(string.format("character of %s renamed: %s -> %s", tostring(account), tostring(old), tostring(name)))
    return old
end

-- 0.10.10 : un nouveau personnage (OnNewGame, sur le serveur et en solo ; DBL_Server.lua) : son nom est noté pour le
-- compte, sans renommage (le personnage d'avant est mort, même si ni OnCharacterDeath ni isDead ne l'ont vu).
function Skill.newCharacter(player)
    if DBL.mode() == "client" or not player then return end
    local account = DBL.account(player)
    local name = who(player)
    if not account or name == "?" then return end
    local st = DBL.store()
    st.names = st.names or {}
    if st.names[account] ~= name then
        DBL.log(string.format("new character for %s: %s", tostring(account), tostring(name)))
    end
    st.names[account] = name
    lastSeen[account] = player
    -- 0.10.11 : une réserve du compte est celle d'un personnage d'avant (même s'il portait le même nom)
    local e = st.xpKept and st.xpKept[account]
    if e then
        st.xpKept[account] = nil
        DBL.log(string.format("skill XP kept for %s (%s) dropped: a new character (%.2f)", tostring(account),
            tostring(e.who), tonumber(e.n) or 0))
    end
    -- 0.10.12 : la réserve par compte d'une partie de la 0.10.7 aussi (elle n'a pas de nom : celle d'un mort)
    local old = st.xpBank and tonumber(st.xpBank[account])
    if old then
        st.xpBank[account] = nil
        DBL.log(string.format("skill XP kept for %s (0.10.7) dropped: a new character (%.2f)", tostring(account), old))
    end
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
    if not Skill.inWorld(player) and account then
        Skill.followName(player)            -- 0.10.11 : renommé depuis le dernier passage de Server.payXp
        local st, e = kept(account)
        local name = who(player)
        if e and e.who ~= name then
            DBL.log(string.format("skill XP kept for %s dropped: it was %s's, not %s's (%.2f)", tostring(account),
                tostring(e.who), tostring(name), tonumber(e.n) or 0))
            e = nil
        end
        e = e or { n = 0, who = name }
        e.n = (tonumber(e.n) or 0) + n
        st.xpKept = st.xpKept or {}
        st.xpKept[account] = e
        DBL.log(string.format("skill XP +%.2f (%s) kept for %s: not in the world (%.2f kept)", n, tostring(why),
            tostring(account), e.n))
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
    local st, old = oldBank(account)
    local _, e = kept(account)
    if e and e.who ~= who(player) then
        -- la réserve d'un autre personnage du compte (mort sans que le serveur l'ait vu) : pas pour celui-ci
        DBL.log(string.format("skill XP kept for %s dropped: it was %s's, not %s's (%.2f)", tostring(account),
            tostring(e.who), tostring(who(player)), tonumber(e.n) or 0))
        st.xpKept[account] = nil
        e = nil
    end
    local n = (e and tonumber(e.n) or 0) + (old or 0)
    if n <= 0 then return 0 end
    local p = Skill.perk()
    if not p or not DBL.isRider(player) or not Skill.inWorld(player) then return 0 end
    local ok, err = pcall(addXp, player, p, n)
    if not ok then
        DBL.log("addXp error (kept XP): " .. tostring(err))
        return 0
    end
    if e then st.xpKept[account] = nil end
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

-- 0.10.9 : à la mort d'un personnage (sur le serveur, et en solo), sa réserve d'XP part avec lui (Skill.forget).
-- 0.10.12 : pas pour un animal (IsoAnimal hérite d'IsoPlayer et lance aussi OnCharacterDeath).
Events.OnCharacterDeath.Add(function(character)
    if DBL.mode() == "client" or not instanceof(character, "IsoPlayer") then return end
    if instanceof(character, "IsoAnimal") then return end
    Skill.forget(character)
end)
