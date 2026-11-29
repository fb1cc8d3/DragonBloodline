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

-- À la création du personnage (serveur ou solo).
function Lore.onNewGame(player, square)
    if isClient() or player == nil then return end
    if player:getModData().DBL_letter then return end            -- événement reçu deux fois : rien de plus
    if not Lore.isRiderAtCreation(player) then return end
    Lore.giveLetter(player, false)
end

-- Personnages d'avant la 0.4 : une fois par minute de jeu, les dragonniers en ligne qui ne l'ont jamais reçue.
function Lore.checkLegacy()
    if isClient() then return end
    for _, p in ipairs(DBL.onlinePlayers()) do
        if not p:isDead() and DBL.isRider(p) and not Lore.letterGiven(p) then
            Lore.giveLetter(p, true)
        end
    end
end

Events.OnNewGame.Add(Lore.onNewGame)
Events.EveryOneMinute.Add(Lore.checkLegacy)
