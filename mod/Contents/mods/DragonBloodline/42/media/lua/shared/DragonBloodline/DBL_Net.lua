-- Dragon Bloodline : les messages entre les joueurs et le serveur (fichier partagé).
--
-- En multijoueur, le serveur fait voler les dragons non montés (DBL_Sim.lua, piloté par
-- server/DragonBloodline/DBL_Server.lua) et chaque joueur affiche des copies (DBL.view,
-- client/DragonBloodline/DBL_NetClient.lua). Ils se parlent par les commandes du jeu :
--   joueur → serveur : sendClientCommand(joueur, module, commande, table) → Events.OnClientCommand
--   serveur → joueur : sendServerCommand([joueur,] module, commande, table) → Events.OnServerCommand
-- Règles du jeu (recherche 05 § 2) : une table vide arrive comme nil ; seuls les nombres, chaînes,
-- booléens et tables passent (pas un IsoPlayer : on envoie son numéro en ligne, getOnlineID) ; les
-- messages arrivent tous, mais pas forcément dans l'ordre (d'où les numéros de séquence q et n).
--
-- En solo, sendServerCommand ne fait rien et OnServerCommand ne se déclenche jamais : DBL.toServer et
-- DBL.toClients appellent alors directement le code du serveur ou du joueur, sur la même machine, tout de
-- suite. C'est ce qui garde le solo identique à la 0.2.
--
-- La liste des messages est dans docs/multijoueur.md (§ 4).

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Net = DBL.Net or {}
local Net = DBL.Net

Net.SEAT_REFUSED = "seat refused by the client"   -- 0.10.26 : « abort » d'un joueur qui n'a pas pu s'asseoir
Net.NEAR = 200              -- un joueur reçoit l'état des dragons à moins de 200 cases de lui

-- ---------------------------------------------------------------- qui est qui
-- Numéro d'un joueur connu de tous (serveur et autres joueurs). En solo, il n'y a qu'un joueur : 0.
function DBL.netId(player)
    if player == nil then return nil end
    if DBL.mode() == "sp" then return 0 end
    return player:getOnlineID()
end

-- Nom du compte du joueur (ne change pas d'une connexion à l'autre, contrairement au numéro en ligne).
-- En solo : nil (inutile).
function DBL.userName(player)
    if player == nil or DBL.mode() == "sp" then return nil end
    return player:getUsername()
end

-- Le compte du joueur, à qui appartient son dragon (0.4) : le nom du compte en multijoueur (jamais le numéro
-- en ligne, qui change à chaque connexion) ; "sp" en solo (un seul joueur, le dragon de la partie).
function DBL.account(player)
    if player == nil then return nil end
    if DBL.mode() == "sp" then return "sp" end
    if not instanceof(player, "IsoPlayer") then return nil end   -- 0.10.26 : l'API d'un autre mod avec un texte ou un nombre
    return player:getUsername()
end

-- 0.10.34 : pendant un pas du serveur, la liste des comptes n'est lue qu'une fois (needsTick et sendStats la relisaient
-- pour chaque dragon au nid, joueur par joueur : 300 comptes et 60 joueurs en ligne prenaient 13 % du serveur).
local byAccount = nil
function DBL.holdAccounts(players)
    byAccount = {}
    for _, p in ipairs(players) do
        local account = DBL.account(p)
        if account ~= nil and byAccount[account] == nil then byAccount[account] = p end
    end
end
function DBL.releaseAccounts() byAccount = nil end

-- Le joueur en ligne de ce compte (serveur ou solo), ou nil.
function DBL.playerByAccount(account)
    if account == nil then return nil end
    if byAccount ~= nil then return byAccount[account] end
    for _, p in ipairs(DBL.onlinePlayers()) do
        if DBL.account(p) == account then return p end
    end
    return nil
end

-- Le joueur qui a ce numéro (sur le serveur : sa copie ; chez un joueur : lui-même ou la copie d'un autre).
function DBL.playerByNetId(id)
    if id == nil then return nil end
    if DBL.mode() == "sp" then
        if id == 0 then return getSpecificPlayer(0) end
        return nil
    end
    return getPlayerByOnlineID(id)
end

-- Le joueur de cette machine (écran partagé : seul le premier compte pour le mod).
function DBL.me()
    return getSpecificPlayer(0)
end

-- Numéro du joueur de cette machine.
function DBL.myId()
    return DBL.netId(getSpecificPlayer(0))
end

-- Les joueurs en ligne (en solo, getOnlinePlayers() est vide : le joueur seul).
function DBL.onlinePlayers()
    local out = {}
    if DBL.mode() == "sp" then
        local p = getSpecificPlayer(0)
        if p then out[1] = p end
        return out
    end
    local list = getOnlinePlayers()
    if not list then return out end
    for i = 0, list:size() - 1 do
        local p = list:get(i)
        if p then table.insert(out, p) end
    end
    return out
end

-- ---------------------------------------------------------------- vérifier ce qui arrive du réseau
-- Un message peut être forgé : on n'accepte que des nombres finis et raisonnables.
function Net.num(v)
    if type(v) ~= "number" or v ~= v then return nil end           -- v ~= v : NaN
    if v > 1e7 or v < -1e7 then return nil end
    return v
end

-- Un numéro d'ordre de message, ou nil. Il grandit tant que le serveur tourne : 1 par joueur et par envoi. Avec la limite de
-- Net.num, passé 10 millions (9 jours à 4 joueurs près d'un dragon, un peu plus d'un à 30), il valait 0 chez les joueurs : tous
-- les messages jetés, tous les dragons figés jusqu'au redémarrage du serveur (0.10.27).
function Net.seq(v)
    if type(v) ~= "number" or v ~= v or v < 0 or v > 1e15 then return nil end
    return v
end

-- Un numéro de dragon (entier >= 1), ou nil. Le réseau transporte les nombres en Double : 3 peut arriver 3.0.
function Net.id(v)
    v = Net.num(v)
    if v == nil then return nil end
    local i = math.floor(v)
    if i ~= v or i < 1 then return nil end
    return i
end

-- Un numéro d'objet du jeu (InventoryItem.getID), ou nil : un entier de 32 bits, souvent bien au-delà de 1e7
-- (InventoryItemFactory.CreateItem : Rand.Next(2146250223) + 1233423 ; relecture 0.5, point 1). Un Double transporte
-- exactement un entier de 32 bits.
function Net.itemId(v)
    if type(v) ~= "number" or v ~= v then return nil end
    if v ~= math.floor(v) or v < -2147483648 or v > 2147483647 then return nil end
    return v
end

-- ---------------------------------------------------------------- envoyer
-- Du joueur vers le serveur. En solo : appel direct du serveur (même machine), avec le joueur.
function DBL.toServer(cmd, args)
    local mode = DBL.mode()
    if mode == "client" then
        local player = getSpecificPlayer(0)
        if player then sendClientCommand(player, DBL.NET, cmd, args or {}) end
    elseif mode == "sp" then
        if DBL.Server and DBL.Server.handle then
            DBL.Server.handle(cmd, getSpecificPlayer(0), args)
        else
            DBL.log("toServer " .. tostring(cmd) .. ": server code not loaded")
        end
    end
end

-- Du serveur vers un joueur (player), ou vers tous (player = nil). En solo : appel direct du joueur.
function DBL.toClients(cmd, args, player)
    local mode = DBL.mode()
    if mode == "server" then
        if player then
            sendServerCommand(player, DBL.NET, cmd, args)
        else
            sendServerCommand(DBL.NET, cmd, args)
        end
    elseif mode == "sp" then
        if DBL.NetClient and DBL.NetClient.handle then DBL.NetClient.handle(cmd, args) end
    end
end

-- Du serveur vers les joueurs à moins de `radius` cases de (x, y), sauf `except` (un joueur, ou nil).
-- Renvoie le nombre de joueurs servis.
function DBL.toNear(cmd, args, x, y, radius, except)
    local n = 0
    for _, p in ipairs(DBL.onlinePlayers()) do
        if p ~= except and DBL.dist2(x, y, p:getX(), p:getY()) <= radius then
            DBL.toClients(cmd, args, p)
            n = n + 1
        end
    end
    return n
end

-- ---------------------------------------------------------------- les dragons affichés
-- En solo, ce sont les vrais dragons (ceux des données de la partie). En multijoueur, chez un joueur, ce
-- sont les copies reçues du serveur (DBL.view), avec leur position lissée ; une copie n'est montrée qu'une
-- fois sa position connue (placed).
DBL.view = DBL.view or {}

function DBL.viewDragons()
    if DBL.mode() == "sp" then return DBL.dragons() end
    local out = {}
    for _, d in pairs(DBL.view) do
        if d.placed then table.insert(out, d) end
    end
    return out
end

function DBL.viewDragon(id)
    if id == nil then return nil end
    if DBL.mode() == "sp" then return DBL.getDragon(id) end
    local d = DBL.view["d" .. tostring(id)]
    if d and d.placed then return d end
    return nil
end

-- Le dragon (affiché) sur lequel ce joueur est assis : dragon, "rider" ou "passenger" ; sinon nil.
-- d.r et d.p sont les numéros du cavalier et du passager (mêmes noms dans les vrais dragons et les copies).
function DBL.seatOf(id, list)
    if id == nil then return nil end
    for _, d in ipairs(list or DBL.viewDragons()) do
        if d.r ~= nil and d.r == id then return d, "rider" end
        if d.p ~= nil and d.p == id then return d, "passenger" end
    end
    return nil
end
