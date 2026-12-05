-- Mod d'essai du banc multijoueur : côté client.
if not isClient() then return end

ST.clientLoaded = true

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= ST.NET then return end
    ST.rec(command, args)
end)

Events.OnReceiveGlobalModData.Add(function(tag, t)
    if tag == "STsrv" then ST.mdGot = t end
end)

Events.OnCreatePlayer.Add(function(index, player)
    if index ~= 0 then return end
    ST.player = player
    sendClientCommand(player, ST.NET, "early", { v = "1" })   -- perdue (comme dans le vrai jeu)
end)

local helloSent = false
ST.cticks = 0
Events.OnTick.Add(function()
    ST.cticks = ST.cticks + 1
    if helloSent or ST.player == nil then return end
    helloSent = true
    local player = ST.player
    sendClientCommand(player, ST.NET, "hello", { v = "1", f = function() end, nested = { a = 1, e = {} },
                                                 [true] = 1, list = { 10, 20, 30 } })
    sendClientCommand(player, ST.NET, "empty", {})
end)

local function hold(p, x, y, z)
    p:setX(x); p:setY(y); p:setZ(z)
    p:setLastX(x); p:setLastY(y); p:setLastZ(z)
    p:setFallTime(0)
    p:setLastFallSpeed(0)
    p:setbFalling(false)
end

-- ST.fly = { x, y, z } : le joueur local est tenu en l'air (comme un cavalier)
Events.OnPlayerUpdate.Add(function(p)
    if ST.fly and p == ST.player then hold(p, ST.fly.x, ST.fly.y, ST.fly.z) end
end)

-- ST.watch = { id, x, y, z } : la copie d'un autre joueur est épinglée là (ST.pinRemote), avec des cases
-- créées autour (ST.makeSquares), comme le plan le prévoit pour les joueurs montés vus par les autres
Events.OnTick.Add(function()
    if ST.fly and ST.player then hold(ST.player, ST.fly.x, ST.fly.y, ST.fly.z) end
    local w = ST.watch
    if w then
        local r = getPlayerByOnlineID(w.id)
        if r and ST.makeSquares then
            local cell = getCell()
            for dx = -1, 1 do
                for dy = -1, 1 do
                    local x, y, z = math.floor(w.x) + dx, math.floor(w.y) + dy, math.floor(w.z)
                    if not cell:getGridSquare(x, y, z) then cell:createNewGridSquare(x, y, z, true) end
                end
            end
        end
        if r and ST.pinRemote then hold(r, w.x, w.y, w.z) end
    end
end)
