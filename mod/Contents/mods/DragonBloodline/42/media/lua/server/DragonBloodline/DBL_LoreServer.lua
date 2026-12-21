-- Les fichiers de media/lua/server tournent aussi chez chaque joueur en multijoueur (recherche 05 § 1.1) :
-- chez un joueur, ce fichier s'arrête ici. Il tourne sur le serveur, et en solo.
if isClient() then return end

-- Dragon Bloodline : la Lettre de Mémé, objet de départ du Dragonnier (histoire de la 0.4).
--
-- Comme le kit de départ du jeu (shared/Items/SpawnItems.lua, SpawnItems.OnNewGame) : à la création du
-- personnage, l'événement OnNewGame part sur le serveur (CreatePlayerPacket.processServer, après que ses traits
-- sont posés) ou, en solo, sur la machine du joueur ; on ajoute la lettre à son inventaire, et le jeu l'envoie au
-- joueur avec le reste de son personnage (le jeu ne fait rien de plus pour sa carte d'identité ou son porte-clés).
-- Qui la reçoit : le métier « Dragonnier » (dragonbloodline:dragonrider_job), ou le trait
-- dragonbloodline:dragonrider (personnage fait comme en 0.3).
--
-- Personnages d'avant la 0.4 (déjà créés, ils n'auront plus d'OnNewGame) : un dragonnier (le trait) qui n'a
-- jamais reçu la lettre la reçoit une fois, dans la minute de jeu qui suit sa connexion (EveryOneMinute) ; en
-- multijoueur, le serveur prévient alors son jeu (sendAddItemToContainer, comme le jeu dans server/ClientCommands.lua).
--
-- Une seule fois par personnage : marque sur le personnage (ModData du joueur, DBL_letter) et liste des
-- personnages servis dans les données de la partie du serveur (ModData « DragonBloodlineLore », sauvegardée avec
-- le monde : en multijoueur, la copie du personnage sur le serveur n'est pas forcément celle qui est sauvegardée).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Lore"

local DBL = DragonBloodline
local Lore = DBL.Lore

Lore.STORE = "DragonBloodlineLore"

local function store()
    local md = ModData.getOrCreate(Lore.STORE)
    if not md.letters then md.letters = {} end
    return md
end

-- Un personnage : nom du compte (multijoueur) et nom du personnage. Un nouveau personnage du même compte a un
-- autre nom (et, de toute façon, il reçoit sa lettre par OnNewGame).
function Lore.characterKey(player)
    local user = DBL.userName(player) or "solo"
    local name = player:getFullName() or "?"
    return user .. "|" .. name
end

function Lore.letterGiven(player)
    if player:getModData().DBL_letter then return true end
    return store().letters[Lore.characterKey(player)] == true
end

-- Ajoute la lettre à l'inventaire. lateDelivery : en cours de partie (personnage d'avant la 0.4), il faut alors
-- envoyer l'objet au jeu du joueur. Renvoie l'objet, ou nil.
function Lore.giveLetter(player, lateDelivery)
    local inv = player:getInventory()
    local item = inv and inv:AddItem(Lore.LETTER)
    if item == nil then
        DBL.log("lore: could not create " .. Lore.LETTER)
        return nil
    end
    -- le dragon du compte d'abord (créé à son nid s'il n'existe pas encore, DBL_Server.lua) : la lettre le nomme.
    -- On garde son nom tel quel : un nom donné par le joueur, ou la clé de traduction d'un nom tiré au hasard
    -- (IGUI_DBL_DragonName…), que le jeu du lecteur traduit dans sa langue (Lore.letterName) ; sinon le nom connu.
    local d = DBL.Server and DBL.Server.ensureDragon and DBL.Server.ensureDragon(player) or nil
    local name = Lore.storedName(d) or Lore.familyName(player)
    if name then item:getModData().DBL_dragon = name end
    player:getModData().DBL_letter = true
    store().letters[Lore.characterKey(player)] = true
    if lateDelivery and DBL.mode() == "server" then
        sendAddItemToContainer(inv, item)
    end
    DBL.log("lore: letter given to " .. Lore.characterKey(player) .. (lateDelivery and " (character from before 0.4)" or "")
        .. ", dragon " .. tostring(name))
    return item
end

-- 0.9.0 : le Sifflet du Creux, celui de la famille (« Un seul par génération reçoit le sifflet de la famille »). Donné
-- avec la lettre, et une fois aux dragonniers d'avant la 0.9.0 (même marque, même liste que la lettre).
Lore.WHISTLE = "DragonBloodline.DBL_HollowWhistle"

function Lore.whistleGiven(player)
    if player:getModData().DBL_whistle then return true end
    -- 0.10.15 : en solo, la marque suffit (le jeu ne l'efface jamais) : la liste, par nom complet, pouvait venir d'un
    -- mort du même nom. Un personnage recréé sous ce nom en 0.9.0 à 0.10.5 n'avait jamais reçu le sifflet, et la
    -- liste l'en privait pour toujours (relecture des vieilles sauvegardes du 2026-12-21). En multijoueur, la marque
    -- peut être effacée par le jeu du joueur (DBL_Server.lua setFlags) : la liste reste nécessaire.
    if DBL.mode() == "sp" then return false end
    local st = store()
    return st.whistles ~= nil and st.whistles[Lore.characterKey(player)] == true
end

-- 0.10.15 : livraison tardive (personnage d'avant la 0.4 ou la 0.9.0) d'un objet qu'il a déjà dans son inventaire,
-- sacs compris : les listes d'une vieille partie peuvent porter un ancien nom du personnage (renommé par un
-- administrateur avant la 0.10.10), et le jeu efface ses marques en multijoueur ; il recevait alors une seconde
-- lettre et un second sifflet. On ne note que la marque et la liste, sous son nom actuel.
local function alreadyHas(player, fullType)
    local inv = player:getInventory()
    local ok, has = pcall(function() return inv ~= nil and inv:containsTypeRecurse(fullType) end)
    return ok and has == true
end

function Lore.noteGiven(player, listName, mark)
    player:getModData()[mark] = true
    local st = store()
    st[listName] = st[listName] or {}
    st[listName][Lore.characterKey(player)] = true
    DBL.log("lore: " .. Lore.characterKey(player) .. " already carries it (" .. listName .. "), noted without a second one")
end

function Lore.giveWhistle(player, lateDelivery)
    local inv = player:getInventory()
    local item = inv and inv:AddItem(Lore.WHISTLE)
    if item == nil then
        DBL.log("lore: could not create " .. Lore.WHISTLE)
        return nil
    end
    player:getModData().DBL_whistle = true
    local st = store()
    st.whistles = st.whistles or {}
    st.whistles[Lore.characterKey(player)] = true
    if lateDelivery and DBL.mode() == "server" then
        sendAddItemToContainer(inv, item)
    end
    DBL.log("lore: Hollow whistle given to " .. Lore.characterKey(player) .. (lateDelivery and " (character from before 0.9.0)" or ""))
    return item
end

-- À la création du personnage (serveur ou solo).
function Lore.onNewGame(player, square)
    if isClient() or player == nil then return end
    if player:getModData().DBL_letter then return end            -- événement reçu deux fois : rien de plus
    if not Lore.isRiderAtCreation(player) then return end
    Lore.giveLetter(player, false)
    -- 0.10.6 : un personnage qui vient d'être créé n'a jamais reçu le sifflet. Lore.whistleGiven lit aussi la liste de
    -- la partie, par compte et nom complet : un nouveau personnage qui reprend le nom d'un mort (même compte) recevait
    -- la lettre mais pas le sifflet (relecture du 2026-12-18). La liste ne sert qu'aux personnages d'avant la 0.9.0.
    if not player:getModData().DBL_whistle then Lore.giveWhistle(player, false) end
end

-- 0.10.10 : un personnage renommé par un administrateur (DBL.Skill.followName) : ses marques dans les listes suivent son
-- nouveau nom. Jusqu'à la 0.10.9, il recevait une seconde lettre et un second sifflet : ses marques DBL_letter et
-- DBL_whistle sont effacées par le jeu du joueur au premier vêtement changé (la barre d'accès rapide renvoie toute sa
-- copie, DBL_Server.lua setFlags), et les listes ne connaissaient que l'ancien nom.
function Lore.renamed(player, old, new)
    if isClient() or not player or old == nil or new == nil or old == new then return end
    local user = DBL.userName(player) or "solo"
    local a, b = user .. "|" .. old, user .. "|" .. new
    local st = store()
    for _, list in ipairs({ st.letters, st.whistles }) do
        if list and list[a] ~= nil then
            if list[b] == nil then list[b] = list[a] end
            list[a] = nil
        end
    end
end

-- Personnages d'avant la 0.4 (lettre) ou la 0.9.0 (sifflet) : une fois par minute de jeu, les dragonniers en ligne qui
-- ne les ont jamais reçus.
function Lore.checkLegacy()
    if isClient() then return end
    for _, p in ipairs(DBL.onlinePlayers()) do
        if not p:isDead() and DBL.Skill and DBL.Skill.followName then DBL.Skill.followName(p) end   -- 0.10.10
        if not p:isDead() and DBL.isRider(p) then
            if not Lore.letterGiven(p) then
                if alreadyHas(p, Lore.LETTER) then Lore.noteGiven(p, "letters", "DBL_letter")
                else Lore.giveLetter(p, true) end
            end
            if not Lore.whistleGiven(p) then
                if alreadyHas(p, Lore.WHISTLE) then Lore.noteGiven(p, "whistles", "DBL_whistle")
                else Lore.giveWhistle(p, true) end
            end
        end
    end
end

Events.OnNewGame.Add(Lore.onNewGame)
Events.EveryOneMinute.Add(Lore.checkLegacy)
