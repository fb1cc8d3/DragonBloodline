-- Dragon Bloodline : touches (Options > Mods > Lignée du dragon), menu clic droit, messages.
--
-- Touches par défaut (modifiables) : flèche haut = monter, flèche bas = descendre,
-- flèche droite = souffle de feu, flèche gauche = action (appeler un dragon / monter / descendre du dragon /
-- monter derrière le dragonnier, pour n'importe quel joueur, en multijoueur).
-- 0.4 : chaque dragonnier a SON dragon (DBL_Dragon.lua) : la touche d'action monte sur le sien, sinon l'appelle ;
-- clic droit sur son dragon posé > « Renommer ».
-- 0.5 : clic droit près de son dragon > un sous-menu à son nom : Info (la fiche), Caresser, Nourrir, Renommer
-- (DBL_Care.lua) ; en selle : Info.
-- 0.9.0 : en vol, avec un parachute de Knox Parachute sur le dos, « Sauter » (et la touche d'action) ; clic droit sur
-- un Sifflet du Creux dans l'inventaire > « Siffler » (le Dragonnier appelle son dragon ; un autre attire un sauvage,
-- si l'option le permet : le serveur décide, DBL_Server.lua, H.whistle) ; « Soigner » et « Faire cuire du coke » dans
-- le sous-menu du dragon (DBL_Care.lua).

require "PZAPI/ModOptions"
require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_World"
require "DragonBloodline/DBL_Ride"
require "DragonBloodline/DBL_Render"
require "DragonBloodline/DBL_NetClient"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Care"
require "DragonBloodline/DBL_Crafts"

local DBL = DragonBloodline
local Ride = DBL.Ride
local Dragon = DBL.Dragon
local Care = DBL.Care

local CALL_COOLDOWN = 10.0   -- secondes réelles entre deux appels

-- 0.10.27 : le jeu (42.23) perd les réglages des mods qui ne sont pas actifs quand on accepte ses Options. ModOptions.ini est vidé
-- si aucun mod actif n'a de réglages (MainOptions ne l'a alors pas lu) ; sinon leurs lignes sont collées en une seule, qu'il
-- ne sait plus relire. Le mod garde donc sa copie. Il relit les deux avant le jeu ; une ligne saine, que le jeu lit ensuite,
-- l'emporte.
local OWN_FILE = "DragonBloodline_options.ini"

local function optionHead(options, option)
    return option.type .. "|" .. options.modOptionsID .. "|" .. option.id .. "|"
end

local function readOptions(options)
    for _, name in ipairs({ "ModOptions.ini", OWN_FILE }) do
        local file = getFileReader(name, false)
        local line = file and file:readLine()
        local found = {}
        while line do
            for _, option in ipairs(options.data or {}) do
                local _, last = string.find(line, optionHead(options, option), 1, true)
                local rest = last and not found[option.id] and string.sub(line, last + 1)
                local digits = rest and string.match(rest, "^%d+")
                if rest and option.type == "tickbox" then
                    found[option.id] = true
                    option.value = string.sub(rest, 1, 4) == "true"
                elseif digits then
                    found[option.id] = true
                    option.key = tonumber(digits)
                end
            end
            line = file:readLine()
        end
        if file then file:close() end
    end
end

-- La copie : à chaque « Accepter », et au début d'une partie ou au menu, une fois ModOptions.ini lu par le jeu.
local function keepOptions(options)
    local file = getFileWriter(OWN_FILE, true, false)
    if not file then return end
    for _, option in ipairs(options.data or {}) do
        local value = option.value
        if option.type == "keybind" then value = option.element and option.element.keyCode or option.key end
        file:write(optionHead(options, option) .. tostring(value) .. "\r\n")
    end
    file:close()
end

local options = PZAPI.ModOptions:create("DragonBloodline", getText("UI_DBL_ModOptions"))
Ride.keyUp = options:addKeyBind("up", getText("UI_DBL_KeyUp"), Keyboard.KEY_UP, getText("UI_DBL_KeyUp_tooltip"))
Ride.keyDown = options:addKeyBind("down", getText("UI_DBL_KeyDown"), Keyboard.KEY_DOWN, getText("UI_DBL_KeyDown_tooltip"))
Ride.keyFire = options:addKeyBind("fire", getText("UI_DBL_KeyFire"), Keyboard.KEY_RIGHT, getText("UI_DBL_KeyFire_tooltip"))
Ride.keyAction = options:addKeyBind("action", getText("UI_DBL_KeyAction"), Keyboard.KEY_LEFT, getText("UI_DBL_KeyAction_tooltip"))
-- 0.6 : « Journal de test (console.txt) », décochée par défaut : les lignes [DragonBloodline] sont écrites même sans
-- -debug (DBL.logOn, DBL_Core.lua). Un serveur n'a pas cette option : il n'écrit ses lignes qu'avec -debug.
DBL.testLogOption = options:addTickBox("testlog", getText("UI_DBL_TestLog"), false, getText("UI_DBL_TestLog_tooltip"))
readOptions(options)
options.apply = keepOptions
local function keepNow() keepOptions(options) end
Events.OnMainMenuEnter.Add(keepNow)
Events.OnGameStart.Add(keepNow)

local lastCall = -1e9

-- Appeler un dragon (dragonniers seulement, dehors). Le sifflet se joue tout de suite ; c'est le serveur qui
-- envoie un dragon et répond (« Tu siffles : un dragon arrive » ou « Un dragon est déjà là », message res).
local function callDragon(player)
    if not DBL.isRider(player) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_NotBloodline"))
        return
    end
    if not DBL.isExposed(player) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_GoOutside"))
        return
    end
    local now = DBL.ms() / 1000
    if now - lastCall < CALL_COOLDOWN then return end
    lastCall = now
    DBL.playAt("DBL_Call", player:getX(), player:getY(), player:getZ())
    DBL.toServer("call", {})
end

-- Son propre dragon posé tout près (à moins de maxDist cases), ou nil.
local function ownLanded(player, maxDist)
    -- 0.10.24 : au même étage ; posé sur le toit juste au-dessus, la touche et le menu proposent de l'appeler
    return Ride.nearestLanded(player, maxDist, function(d)
        return DBL.Sim.isOwner(player, d) and not DBL.Sim.otherLevel(player, d)
    end)
end

-- Son propre dragon affiché à moins de maxDist cases, posé ou en vol (pas au nid), ou nil.
local function ownNear(player, maxDist)
    for _, d in ipairs(DBL.viewDragons()) do
        if d.state ~= "away" and d.state ~= "mounted" and DBL.Sim.isOwner(player, d)
            and DBL.dist2(player:getX(), player:getY(), d.x, d.y) <= maxDist then
            return d
        end
    end
    return nil
end

-- Touche « action » : descendre si on est monté (cavalier ou passager), sinon monter sur SON dragon posé tout
-- près, sinon monter derrière le dragonnier d'un dragon posé tout près, sinon appeler son dragon.
local function action(player)
    if Ride.isMounted() then
        Ride.dismount(player)
        return
    end
    if Ride.isPassenger() then
        Ride.leave(player)
        return
    end
    local rider = DBL.isRider(player)
    local own = rider and ownLanded(player, 4.5) or nil
    if own then
        Ride.mount(player, own)
        return
    end
    -- n'importe qui peut monter derrière un dragonnier (avant d'essayer un dragon posé sans cavalier, qui
    -- répondrait « pas de la lignée » et l'empêcherait de monter en passager)
    local b = Ride.nearestBoardable(player, 4.5)
    if b then
        Ride.board(player, b)
        return
    end
    -- un dragonnier appelle son dragon, même si un dragon sauvage (ou celui d'un autre) est posé à côté
    if rider then
        callDragon(player)
        return
    end
    local d = Ride.nearestLanded(player, 4.5)
    if d then
        Ride.mount(player, d)          -- refusé, avec la raison affichée
        return
    end
    callDragon(player)
end

local function onKeyPressed(key)
    if key == nil or key == 0 then return end
    local player = getSpecificPlayer(0)
    if not player or player:isDead() or player:isAsleep() then return end
    if Ride.keyAction and key == Ride.keyAction:getValue() then
        action(player)
    elseif Ride.keyFire and key == Ride.keyFire:getValue() and Ride.isMounted() then
        Ride.breathe(player)
    end
end

-- ---------------------------------------------------------------- menu clic droit (dans le monde)
local function tooltip(option, key)
    local tip = ISWorldObjectContextMenu.addToolTip()
    tip.description = getText(key)
    option.toolTip = tip
end

local function onMount(player, id)
    local d = DBL.viewDragon(id)
    if d then Ride.mount(player, d) end
end

local function onBoard(player, id)
    local d = DBL.viewDragon(id)
    if d then Ride.board(player, d) end
end

-- Renommer son dragon (comme les animaux du jeu, ISAnimalUI.renameAnimal : boîte de texte, 30 caractères au plus).
-- Le serveur vérifie et répond (texte au-dessus du personnage).
local function onRenameClick(target, button, id)
    if not button or button.internal ~= "OK" then return end
    local player = DBL.me()
    local text = button.parent and button.parent.entry and button.parent.entry:getText() or nil
    local name, why = Dragon.cleanName(text)
    if not name then
        if player then HaloTextHelper.addBadText(player, getText(why)) end
        return
    end
    DBL.toServer("name", { i = id, n = name })
end

local function onRename(player, id)
    local d = DBL.viewDragon(id)
    if not d then return end
    local current = Dragon.displayName(Dragon.info(d)) or ""
    -- titre : « Renommer ton dragon (Noir de gouffre) », la robe traduite (DBL_Robes.lua)
    local robe = DBL.Robes.displayName(Dragon.info(d) or d)
    local modal = ISTextBox:new(0, 0, 280, 180, getText("IGUI_DBL_RenameRobe", robe), current, nil, onRenameClick,
        player:getPlayerNum(), id)
    modal:initialise()
    modal:addToUIManager()
    modal.maxChars = Dragon.NAME_MAX
    modal.noEmpty = true
    -- (0.10.26) manette : la boîte la reçoit, et la rend à la fiche. Ouverte par le menu du monde, il n'y a personne à qui la
    -- rendre (le jeu a déjà fermé le menu) : c'est la manette qu'il faut regarder, pas qui l'a (comme ISAnimalContextMenu)
    local pn = player:getPlayerNum()
    if getJoypadData and getJoypadData(pn) then
        modal:centerOnScreen(pn)
        modal.prevFocus = getJoypadFocus(pn)
        setJoypadFocus(pn, modal)
    end
end
Care.onRename = onRename      -- le bouton de la fiche ; jusqu'à la 0.10.26, muet tant que le menu à pied n'avait pas servi

local function onFillWorldMenu(playerNum, context, worldobjects, test)
    if playerNum ~= 0 then return end
    local player = getSpecificPlayer(playerNum)
    if not player or player:isDead() then return end
    if Ride.isMounted() then
        if test then return ISWorldObjectContextMenu.setTest() end
        local rd = Ride.getDragon()
        if not Ride.isGrounded(rd) and DBL.Crafts.canJump(player) then
            -- (0.9.0) parachute de Knox Parachute sur le dos : sauter (3 étages de vide au moins)
            local jump = context:addOption(getText("ContextMenu_DBL_Jump"), player, Ride.jump)
            local why = Ride.jumpBlock(player, rd)
            if why then
                jump.notAvailable = true
                tooltip(jump, why)
            end
        else
            local opt = context:addOption(getText("ContextMenu_DBL_Dismount"), player, Ride.dismount)
            if not Ride.isGrounded(rd) then
                opt.notAvailable = true
                tooltip(opt, "IGUI_DBL_LandFirst")
            end
        end
        context:addOption(getText("ContextMenu_DBL_Breathe"), player, Ride.breathe)
        context:addOption(getText("ContextMenu_DBL_Info"), player, Care.openSheet, Ride.dragonId)
        return
    end
    if Ride.isPassenger() then
        if test then return ISWorldObjectContextMenu.setTest() end
        local pd = Ride.getPassengerDragon()
        local opt = context:addOption(getText("ContextMenu_DBL_Leave"), player, Ride.leave)
        if not (pd.state == "landed" or Ride.isGrounded(pd)) then
            opt.notAvailable = true
            tooltip(opt, "IGUI_DBL_LandFirst")
        end
        return
    end
    local rider = DBL.isRider(player)
    local own = rider and ownLanded(player, 6) or nil
    local mine = rider and ownNear(player, 12) or nil
    local d = own or Ride.nearestLanded(player, 6)
    local b = Ride.nearestBoardable(player, 6)
    -- option « Nourrir le dragon d'un autre » : le dragon posé d'un autre dragonnier (relecture 0.5, point 4)
    local other = nil
    if DBL.sandbox("FeedOthers", false) == true then
        other = Ride.nearestLanded(player, 12, function(o) return not DBL.Sim.isOwner(player, o) and not o.wild end)
    end
    if not d and not b and not rider and not other then return end
    if test then return ISWorldObjectContextMenu.setTest() end
    if d then
        local opt = context:addOption(getText("ContextMenu_DBL_Mount"), player, onMount, d.id)
        local ok, why = Ride.canMount(player, d)
        if not ok then
            opt.notAvailable = true
            tooltip(opt, why)
        end
    end
    -- son dragon : sous-menu à son nom (Info, Caresser, Nourrir, Renommer), entrées grisées avec la raison
    if mine then Care.fillMenu(player, context, mine, onRename) end
    -- le dragon d'un autre (option) : sous-menu réduit, Info et Nourrir
    if other then Care.fillOthersMenu(player, context, other) end
    if b then
        -- n'importe quel joueur peut monter derrière le dragonnier (sans le trait)
        local opt = context:addOption(getText("ContextMenu_DBL_Board"), player, onBoard, b.id)
        local ok, why = Ride.canBoard(player, b)
        if not ok then
            opt.notAvailable = true
            tooltip(opt, why)
        end
    end
    if rider and not own then
        local opt = context:addOption(getText("ContextMenu_DBL_Call"), player, callDragon)
        if not DBL.isExposed(player) then
            opt.notAvailable = true
            tooltip(opt, "IGUI_DBL_GoOutside")
        end
    end
end

-- ---------------------------------------------------------------- sifflet du Creux (0.9.0)
local lastWhistle = -1e9

-- Siffler : le son part tout de suite chez ce joueur (deux notes, le sifflet du mod), le serveur fait le reste.
local function onWhistle(player, item)
    if not player or not item then return end
    local now = DBL.ms() / 1000
    if now - lastWhistle < 5 then return end
    if DBL.isRider(player) then
        if not DBL.isExposed(player) then
            HaloTextHelper.addBadText(player, getText("IGUI_DBL_GoOutside"))
            return
        end
        if now - lastCall < CALL_COOLDOWN then return end
        lastCall = now
    end
    lastWhistle = now
    DBL.playAt("DBL_Call", player:getX(), player:getY(), player:getZ())
    DBL.toServer("whistle", { it = item:getID() })
end

local function onFillInventoryMenu(playerNum, context, items)
    if playerNum ~= 0 then return end
    local player = getSpecificPlayer(playerNum)
    if not player or player:isDead() then return end
    for _, v in ipairs(items) do
        local it = v
        if type(v) == "table" and v.items then it = v.items[1] end
        if it and it.getFullType and it:getFullType() == DBL.Crafts.WHISTLE then
            local opt = context:addOption(getText("ContextMenu_DBL_Whistle"), player, onWhistle, it)
            -- 0.10.24 : un sifflet resté dans une caisse ou au sol : le serveur le refuse, après le son et 10 s d'attente
            if not player:getInventory():getItemWithIDRecursiv(it:getID()) then
                opt.notAvailable = true
                tooltip(opt, "IGUI_DBL_NoWhistle")
            elseif DBL.isRider(player) and not DBL.isExposed(player) then
                opt.notAvailable = true
                tooltip(opt, "IGUI_DBL_GoOutside")
            end
            return
        end
    end
end

-- ---------------------------------------------------------------- début de partie
local hintAt = nil

local function onCreatePlayer(playerIndex, player)
    if playerIndex ~= 0 then return end
    Ride.resume(player)
    DBL.NetClient.hello()        -- multijoueur seulement : le serveur envoie l'état des dragons
    DBL.log("player created: dragon rider = " .. tostring(DBL.isRider(player)))
    if DBL.isRider(player) and not player:getModData().DBL_hinted then
        hintAt = DBL.ms() + 4000
    end
end

local function onTick()
    if hintAt and DBL.ms() >= hintAt then
        hintAt = nil
        local player = getSpecificPlayer(0)
        if player and not player:isDead() then
            player:getModData().DBL_hinted = true
            -- la copie du serveur revient à la reconnexion (42.22.2) : sans l'envoi, l'aide revenait à chaque connexion.
            -- 0.10.5 : la marque seule, par la commande « flags » (DBL_Server.lua) ; la 0.10.4 envoyait toute la copie
            -- de ce jeu (transmitModData), qui remplaçait celle du serveur et effaçait les clés qu'il avait écrites ;
            -- 0.10.16 : par Ride.keepFlags (toutes les marques, numérotées), plus par un envoi à part
            Ride.keepFlags(player, true)
            -- 0.10.28 : la touche choisie dans les Options, pas toujours la flèche gauche
            local key = Ride.keyAction and Ride.keyAction:getValue() or Keyboard.KEY_LEFT
            HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Hint",
                key == Keyboard.KEY_LEFT and getText("IGUI_DBL_LeftArrow") or getKeyName(key)))
        end
    end
end

Events.OnKeyPressed.Add(onKeyPressed)
Events.OnFillWorldObjectContextMenu.Add(onFillWorldMenu)
Events.OnFillInventoryObjectContextMenu.Add(onFillInventoryMenu)
Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnTick.Add(onTick)
