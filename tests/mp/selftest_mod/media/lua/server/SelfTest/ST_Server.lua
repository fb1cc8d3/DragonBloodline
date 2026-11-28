-- Mod d'essai du banc multijoueur : côté serveur (sort tout de suite sur un client, comme le jeu le demande).
if isClient() then return end

ST.serverLoaded = true
ST.ticks = 0

Events.OnTick.Add(function()
    ST.ticks = ST.ticks + 1
    if ST.resetFall then
        local list = getOnlinePlayers()
        for i = 0, list:size() - 1 do
            local p = list:get(i)
            p:setFallTime(0)
            p:setLastFallSpeed(0)
            p:setbFalling(false)
        end
    end
end)

Events.OnReceiveGlobalModData.Add(function(tag, t)
    if tag == "STmd" then ST.mdGot = t end
end)

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= ST.NET then return end
    ST.rec(command, args, player:getUsername())
    if command == "hello" then
        sendServerCommand(player, ST.NET, "welcome", { id = player:getOnlineID(), echo = args })
        sendServerCommand(ST.NET, "joined", { u = player:getUsername() })
    elseif command == "fire" then
        local sq = getCell():getGridSquare(args.x, args.y, 0)
        if sq then IsoFireManager.StartFire(getCell(), sq, true, 100, 500) end
    elseif command == "hurt" then
        local part = player:getBodyDamage():getBodyPart(BodyPartType.Hand_L)
        part:AddDamage(10)
        part:setCut(true, true)
        sendDamage(player)
    elseif command == "mutate" then
        args.mutated = true
    end
end)
