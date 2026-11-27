-- Dragon Bloodline : touches (Options > Mods > Lignée du dragon), menu clic droit, messages.
--
-- Touches par défaut (modifiables) : flèche haut = monter, flèche bas = descendre,
-- flèche droite = souffle de feu, flèche gauche = action (appeler un dragon / monter / descendre du dragon).

require "PZAPI/ModOptions"
require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_World"
require "DragonBloodline/DBL_Ride"
require "DragonBloodline/DBL_Render"

local DBL = DragonBloodline
local Ride = DBL.Ride

local CALL_COOLDOWN = 10.0   -- secondes réelles entre deux appels

local options = PZAPI.ModOptions:create("DragonBloodline", getText("UI_DBL_ModOptions"))
Ride.keyUp = options:addKeyBind("up", getText("UI_DBL_KeyUp"), Keyboard.KEY_UP, getText("UI_DBL_KeyUp_tooltip"))
Ride.keyDown = options:addKeyBind("down", getText("UI_DBL_KeyDown"), Keyboard.KEY_DOWN, getText("UI_DBL_KeyDown_tooltip"))
Ride.keyFire = options:addKeyBind("fire", getText("UI_DBL_KeyFire"), Keyboard.KEY_RIGHT, getText("UI_DBL_KeyFire_tooltip"))
Ride.keyAction = options:addKeyBind("action", getText("UI_DBL_KeyAction"), Keyboard.KEY_LEFT, getText("UI_DBL_KeyAction_tooltip"))

local lastCall = -1e9

-- Appeler un dragon (dragonniers seulement, dehors).
local function callDragon(player)
    if not DBL.isRider(player) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_NotBloodline"))
        return
    end
    if not DBL.isExposed(player) then
        HaloTextHelper.addBadText(player, getText("IGUI_DBL_GoOutside"))
        return
    end
    local now = getTimestampMs() / 1000
    if now - lastCall < CALL_COOLDOWN then return end
    lastCall = now
    DBL.playAt("DBL_Call", player:getX(), player:getY(), player:getZ())
    if DBL.World.call(player) then
        HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Calling"))
    else
        HaloTextHelper.addText(player, getText("IGUI_DBL_AlreadyHere"))
    end
end

-- Touche « action » : descendre si on est monté, sinon monter sur le dragon posé tout près, sinon l'appeler.
local function action(player)
    if Ride.isMounted() then
        Ride.dismount(player)
        return
    end
    local d = Ride.nearestLanded(player, 4.5)
    if d then
        Ride.mount(player, d)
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
    Ride.mount(player, DBL.getDragon(id))
end

local function onFillWorldMenu(playerNum, context, worldobjects, test)
    if playerNum ~= 0 then return end
    local player = getSpecificPlayer(playerNum)
    if not player or player:isDead() then return end
    if Ride.isMounted() then
        if test then return ISWorldObjectContextMenu.setTest() end
        local opt = context:addOption(getText("ContextMenu_DBL_Dismount"), player, Ride.dismount)
        if not Ride.isGrounded(Ride.getDragon()) then
            opt.notAvailable = true
            tooltip(opt, "IGUI_DBL_LandFirst")
        end
        context:addOption(getText("ContextMenu_DBL_Breathe"), player, Ride.breathe)
        return
    end
    local d = Ride.nearestLanded(player, 6)
    local rider = DBL.isRider(player)
    if not d and not rider then return end
    if test then return ISWorldObjectContextMenu.setTest() end
    if d then
        local opt = context:addOption(getText("ContextMenu_DBL_Mount"), player, onMount, d.id)
        local ok, why = Ride.canMount(player, d)
        if not ok then
            opt.notAvailable = true
            tooltip(opt, why)
        end
    end
    if rider and not d then
        local opt = context:addOption(getText("ContextMenu_DBL_Call"), player, callDragon)
        if not DBL.isExposed(player) then
            opt.notAvailable = true
            tooltip(opt, "IGUI_DBL_GoOutside")
        end
    end
end

-- ---------------------------------------------------------------- début de partie
local hintAt = nil

local function onCreatePlayer(playerIndex, player)
    if playerIndex ~= 0 then return end
    Ride.resume(player)
    DBL.log("player created: dragon rider = " .. tostring(DBL.isRider(player)))
    if DBL.isRider(player) and not player:getModData().DBL_hinted then
        hintAt = getTimestampMs() + 4000
    end
end

local function onTick()
    if hintAt and getTimestampMs() >= hintAt then
        hintAt = nil
        local player = getSpecificPlayer(0)
        if player and not player:isDead() then
            player:getModData().DBL_hinted = true
            HaloTextHelper.addGoodText(player, getText("IGUI_DBL_Hint"))
        end
    end
end

Events.OnKeyPressed.Add(onKeyPressed)
Events.OnFillWorldObjectContextMenu.Add(onFillWorldMenu)
Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnTick.Add(onTick)
