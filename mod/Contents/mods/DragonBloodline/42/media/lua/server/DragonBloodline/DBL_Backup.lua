-- Les fichiers de media/lua/server tournent aussi chez chaque joueur en multijoueur (recherche 05 § 1.1) :
-- chez un joueur, ce fichier s'arrête ici. Il tourne sur le serveur, et en solo.
if isClient() then return end

-- Dragon Bloodline 0.10.25 : la copie de secours de « ton dragon ».
--
-- Les dragons vivent dans les données de la partie (DBL.store()). Un serveur dédié n'écrit ces données qu'à son arrêt
-- normal (SaveWorldEveryMinutes vaut 0 par défaut) : après un plantage, ou un serveur tué, elles reviennent à l'arrêt
-- normal d'avant, ou n'existent pas. Mesuré le 2026-12-27 (42.23.0, serveur tué pour de vrai) : le personnage, ses
-- objets et sa lignée revenaient, et son dragon était remplacé par un dragon tout neuf (autre nom, autre robe, lien 30).
-- Le personnage, lui, est écrit à sa connexion, toutes les 3 minutes environ et à son départ.
--
-- Le serveur recopie donc ce qui fait un dragon (FIELDS) dans les données du personnage de son maître
-- (player:getModData().DBL_backup), à la création du dragon puis toutes les EVERY_MS. Chaque copie a un numéro, gardé aussi
-- dans les données de la partie (store().backups[compte]). Au premier « bonjour » d'un compte depuis le démarrage :
-- une copie au numéro plus grand que celui de la partie veut dire que la partie a perdu du temps ; le dragon reprend
-- la copie. Après un arrêt normal, les deux numéros sont les mêmes : rien ne change.
--
-- Une copie n'est lue qu'une fois par compte et par démarrage, et chaque valeur est vérifiée : le jeu d'un joueur peut
-- remplacer les données de son personnage sur le serveur (transmitModData, la barre d'accès rapide du jeu le fait).
-- Il renvoie alors la copie reçue à la connexion, plus vieille : la suivante la remplace dans les EVERY_MS.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Sim"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Robes"
require "DragonBloodline/DBL_Needs"

local DBL = DragonBloodline
DBL.Backup = DBL.Backup or {}
local Backup = DBL.Backup
local Dragon = DBL.Dragon
local Robes = DBL.Robes
local Needs = DBL.Needs
local Sim = DBL.Sim

Backup.KEY = "DBL_backup"
Backup.EVERY_MS = 10000         -- une copie toutes les 10 secondes réelles
Backup.BONDS_MAX = 64           -- liens gardés au plus (le maître, puis les joueurs qui l'ont soigné)

-- Ce qui fait le dragon : bornes des nombres { min, max }. Sa place, son vol, ses sièges n'y sont pas : après une
-- reprise, il est à son nid et vient à l'appel.
local HUGE = 1e7
Backup.NUMBERS = {
    nameId = { 1, Dragon.NAMES }, homeX = { -HUGE, HUGE }, homeY = { -HUGE, HUGE },
    stamina = { 0, 1 }, charges = { 0, 99 },
    hunger = { 0, 1 }, health = { 0, 1 }, stress = { 0, 100 },
}
-- Heures du monde : décalées de l'écart entre maintenant et la copie. L'heure du monde recule avec la partie, et une
-- fuite de 12 h ne doit pas en durer 20 ; le temps passé sans son maître ne compte pas (Needs.freezeFor).
Backup.HOURS = { "chargeAt", "callXpAt", "needsAt", "seenAt", "nervousUntil", "fledUntil", "petAt", "moltAt", "healAt",
    "calmAt" }
Backup.FLAGS = { "tired", "nervous", "fled", "replaced" }

local seen = {}                 -- comptes déjà vus depuis le démarrage (ou le chargement, en solo)
local lastMs = nil

local function number(v)
    return type(v) == "number" and v == v and v > -1e12 and v < 1e12
end

local function counters()
    local st = DBL.store()
    if type(st.backups) ~= "table" then st.backups = {} end
    return st.backups
end

-- La copie du dragon d (table neuve, sans lien avec lui).
function Backup.copy(d)
    local c = { id = d.id, robe = d.robe, name = d.name, bond = {} }
    for k in pairs(Backup.NUMBERS) do c[k] = d[k] end
    for _, k in ipairs(Backup.HOURS) do c[k] = d[k] end
    for _, k in ipairs(Backup.FLAGS) do c[k] = d[k] end
    if type(d.bond) == "table" then
        local n = 0
        if d.owner ~= nil and d.bond[d.owner] ~= nil then c.bond[d.owner] = d.bond[d.owner]; n = 1 end
        for account, v in pairs(d.bond) do
            if account ~= d.owner and n < Backup.BONDS_MAX then
                c.bond[account] = v
                n = n + 1
            end
        end
    end
    return c
end

-- Écrit la copie du dragon de ce compte dans son personnage. Rien avant le premier « bonjour » de ce compte : une
-- copie plus récente que la partie serait perdue.
function Backup.write(player, account, d)
    if not seen[account] or not d or d.owner ~= account then return false end
    local n = counters()
    n[account] = (n[account] or 0) + 1
    -- Clé écrite par le serveur seul, comme prévu : effacée par player:transmitModData() du joueur, elle est réécrite dans
    -- les 10 s, et l'original vit dans les données de la partie.
    -- pz-modkit: ignore player-moddata-server-only
    player:getModData()[Backup.KEY] = { n = n[account], at = DBL.hours(), d = Backup.copy(d) }
    return true
end

-- La copie d'un dragon mort. Réécrite tant que le dragon suivant n'est pas venu (Backup.step) : changer un vêtement
-- suffit à la perdre, la barre d'accès rapide du jeu renvoyant alors la vieille copie, dragon vivant.
local function markDead(player, account)
    -- pz-modkit: ignore player-moddata-server-only
    player:getModData()[Backup.KEY] = { n = counters()[account] or 0, at = DBL.hours(), dead = true }
end

-- Le dragon de ce compte est mort : sa copie le dit, avec un numéro de plus. 0.10.26 : jusque-là elle était effacée, et
-- un plantage avant l'arrêt normal suivant rendait le dragon mort, la partie reprise étant celle d'avant sa mort.
-- Maître absent : la copie reste dans son personnage, mais son numéro n'est pas plus grand que celui de la partie : elle
-- n'est pas reprise, et dit la mort dans les EVERY_MS après son retour.
function Backup.forget(account)
    local n = counters()
    n[account] = (n[account] or 0) + 1
    local player = DBL.playerByAccount(account)
    if player then markDead(player, account) end
end

-- Les valeurs de la copie c, vérifiées, posées sur le dragon d ; dt : heures à ajouter à ses horloges. La robe toujours
-- (0.10.26) : les numéros de dragon reculent avec la partie, deux dragons d'un même compte peuvent avoir le même.
local function apply(c, d, account, dt)
    if type(c.robe) == "string" and Robes.LIST[c.robe] then d.robe = c.robe end
    d.name = c.name ~= nil and Dragon.cleanName(c.name) or nil
    for k, b in pairs(Backup.NUMBERS) do
        if number(c[k]) then d[k] = math.max(b[1], math.min(b[2], c[k])) end
    end
    if d.nameId ~= nil then d.nameId = math.floor(d.nameId) end
    if d.charges ~= nil then d.charges = math.floor(d.charges) end
    for _, k in ipairs(Backup.HOURS) do
        d[k] = number(c[k]) and c[k] + dt or nil
    end
    for _, k in ipairs(Backup.FLAGS) do d[k] = c[k] == true or nil end
    d.bond = {}
    local n = 0
    for who, v in pairs(type(c.bond) == "table" and c.bond or {}) do
        if type(who) == "string" and number(v) and (who == account or n < Backup.BONDS_MAX) then
            d.bond[who] = math.max(0, math.min(100, v))
            n = n + 1
        end
    end
end

-- Au premier « bonjour » d'un compte (Server.ensureDragon) : sa copie est-elle plus récente que la partie ? Rend le
-- dragon repris, ou nil (rien à reprendre : cas normal).
function Backup.restore(player, account)
    if account == nil or seen[account] then return nil end
    seen[account] = true
    local rec = player:getModData()[Backup.KEY]
    if type(rec) ~= "table" or not number(rec.n) or (type(rec.d) ~= "table" and rec.dead ~= true) then return nil end
    local n = counters()
    if rec.n <= (n[account] or 0) then return nil end
    n[account] = math.floor(rec.n)
    if rec.dead == true then
        -- mort depuis l'arrêt normal d'avant : la partie reprise l'a encore. Le suivant est « un autre dragon du Creux ».
        local old = Dragon.ofAccount(account)
        if old then Sim.removeDragon(old) end
        local st = DBL.store()
        st.lost = st.lost or {}
        st.lost[account] = true
        DBL.log(string.format("the dragon of %s had died (copy %d): the world data is older (crash?)", tostring(account),
            math.floor(rec.n)))
        return nil
    end
    local now = DBL.hours()
    local dt = now - (number(rec.at) and rec.at or now)
    local d = Dragon.ofAccount(account)
    local fresh = d == nil
    if fresh then
        d = DBL.newDragon(false)
        d.owner = account
    end
    apply(rec.d, d, account, dt)
    if fresh then Dragon.adopt(d, account, player) end      -- (un nid, un nom si la copie n'en a pas)
    Needs.ensure(d)
    -- en solo, le personnage peut être sur son dragon (Ride.resume) : il garde sa place
    if fresh or (d.state ~= "mounted" and d.r == nil and d.p == nil) then Sim.sendHome(d) end
    DBL.log(string.format("dragon #%d of %s taken back from its rider's save (copy %d, %s, clock moved by %.1f h): the world data "
        .. "is older (crash?)", d.id, tostring(account), math.floor(rec.n), fresh and "it was gone" or "it was older", dt))
    return d
end

-- Toutes les EVERY_MS (Server.onTick) : la copie de chaque dragonnier présent, ou la marque de son dragon mort.
function Backup.step(now, players)
    if lastMs ~= nil and now - lastMs < Backup.EVERY_MS and now >= lastMs then return end
    lastMs = now
    for _, p in ipairs(players) do
        local account = DBL.account(p)
        if account ~= nil and not p:isDead() then
            local d, lost = Dragon.ofAccount(account), DBL.store().lost
            if d then
                Backup.write(p, account, d)
            elseif seen[account] and lost and lost[account] then
                markDead(p, account)
            end
        end
    end
end
