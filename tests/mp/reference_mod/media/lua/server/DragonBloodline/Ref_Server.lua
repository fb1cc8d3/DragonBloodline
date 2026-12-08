-- Mod de RÉFÉRENCE du banc multijoueur : le serveur (simulation des dragons non montés, vérification des
-- commandes, sièges, vrais feux, blessures). Voir Ref_Core.lua.
if isClient() then return end
require "DragonBloodline/Ref_Core"

local D = DragonBloodline
local NET = D.NET
local S = {}
D.Server = S

local function store()
    local md = ModData.getOrCreate("DragonBloodline")
    md.dragons = md.dragons or {}
    md.nextId = md.nextId or 1
    return md
end

local function hours() return getGameTime():getWorldAgeHours() end
local function nowS() return getTimestampMs() / 1000 end
local function opt(k, def)
    local v = SandboxVars.DragonBloodline and SandboxVars.DragonBloodline[k]
    if v == nil then return def end
    return v
end

local function players()
    local out = {}
    local l = getOnlinePlayers()
    for i = 0, l:size() - 1 do table.insert(out, l:get(i)) end
    return out
end

local function state(d)
    return { i = d.id, s = d.state, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, sp = d.sp or 0, g = d.g or 0,
             wd = d.wild, r = d.rider, p = d.pass, sq = d.sq or 0 }
end

local function setState(d, s)
    d.state = s
    d.t = 0
    d.dirty = true
end

local function newDragon(wild)
    local md = store()
    local id = md.nextId
    md.nextId = id + 1
    local d = { id = id, wild = wild, state = "away", x = 0, y = 0, z = 0, hx = 1, hy = 0, sp = 0, g = 0, t = 0,
                q = 0, returnAt = 0 }
    md.dragons["d" .. id] = d
    return d
end

local function dragons()
    local out = {}
    for _, d in pairs(store().dragons) do table.insert(out, d) end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end

local function byId(i)
    if type(i) ~= "number" then return nil end
    return store().dragons["d" .. i]
end

local function seatMsg(d)
    d.sq = (d.sq or 0) + 1          -- numéro de séquence : les messages ne sont pas ordonnés
    sendServerCommand(NET, "seat", { i = d.id, r = d.rider, p = d.pass, q = d.sq })
end

local function refuse(player, c, w)
    sendServerCommand(player, NET, "res", { c = c, k = false, w = w })
end

-- ---------------------------------------------------------------- mouvement
local function steer(d, tx, ty, speed, turn, dt)
    local dx, dy = tx - d.x, ty - d.y
    local dist = math.sqrt(dx * dx + dy * dy)
    d.sp = speed
    if dist < 0.01 then d.sp = 0; return 0 end
    local k = math.min(1, turn * dt)
    local hx, hy = d.hx + (dx / dist - d.hx) * k, d.hy + (dy / dist - d.hy) * k
    local l = math.sqrt(hx * hx + hy * hy)
    if l > 0.001 then d.hx, d.hy = hx / l, hy / l end
    local step = speed * dt
    if dist <= step * 1.5 then d.x, d.y = tx, ty; d.sp = 0; return 0 end
    d.x, d.y = d.x + d.hx * step, d.y + d.hy * step
    return dist - step
end

local function forward(d, speed, dt)
    d.sp = speed
    d.x, d.y = d.x + d.hx * speed * dt, d.y + d.hy * speed * dt
end

local function nearestPlayer(d)
    local best, bd = nil, 1e9
    for _, p in ipairs(players()) do
        if not p:isDead() and not p:getVehicle() then
            local dd = D.dist(d.x, d.y, p:getX(), p:getY())
            if dd < bd then best, bd = p, dd end
        end
    end
    return best, bd
end

local function startPass(d)
    local list = players()
    if #list == 0 then return end
    local p = list[ZombRand(#list) + 1]
    local a = ZombRandFloat(0, 2 * math.pi)
    local dx, dy = math.cos(a), math.sin(a)
    local off = ZombRandFloat(-12, 12)
    local cx, cy = p:getX() - dy * off, p:getY() + dx * off
    d.x, d.y = cx - dx * 90, cy - dy * 90
    d.ex, d.ey = cx + dx * 90, cy + dy * 90
    d.hx, d.hy = dx, dy
    d.z = ZombRandFloat(4.5, 6.0)
    d.cruise = d.z
    d.g = 0
    d.rolled = false
    setState(d, "pass")
end

local function goAway(d)
    if not d.wild then store().dragons["d" .. d.id] = nil; sendServerCommand(NET, "st", { d = { { i = d.id, s = "away" } } }); return end
    d.returnAt = hours() + opt("PassHours", 4.0) * ZombRandFloat(0.6, 1.4)
    setState(d, "away")
end

-- ---------------------------------------------------------------- attaque (blessures sur le serveur)
local CLAW = { "Hand_L", "Hand_R", "ForeArm_L", "UpperArm_R", "Torso_Upper", "UpperLeg_L" }
local FIRE = { "Hand_L", "Hand_R", "ForeArm_R", "Head", "Neck" }
local function strike(d, victim)
    local claw = ZombRand(100) < 55
    local list = claw and CLAW or FIRE
    local parts = {}
    for _ = 1, ZombRand(1, 3) do
        local name = list[ZombRand(#list) + 1]
        local part = victim:getBodyDamage():getBodyPart(BodyPartType[name])
        if claw then
            part:AddDamage(14)
            if ZombRand(100) < 45 then part:setCut(true, true) else part:setScratched(true, true) end
        else
            part:setBurned()
            part:AddDamage(9)
        end
        table.insert(parts, name)
    end
    sendDamage(victim)
    sendServerCommand(victim, NET, "struck", { i = d.id, k = claw and "claw" or "fire", p = parts })
    for _, p in ipairs(players()) do
        if p ~= victim then
            sendServerCommand(p, NET, "ev", { i = d.id, e = "attack", x = d.x, y = d.y, z = d.z, t = victim:getOnlineID() })
        end
    end
end

-- ---------------------------------------------------------------- simulation d'un dragon non monté
local function update(d, dt)
    d.t = (d.t or 0) + dt
    local s = d.state
    if s == "away" then
        if hours() >= (d.returnAt or 0) and #players() > 0 then startPass(d) end
        return
    end
    local p, pd = nearestPlayer(d)
    if s == "pass" then
        steer(d, d.ex, d.ey, 6.5, 0.5, dt)
        d.z = D.approach(d.z, d.cruise or 5, dt)
        if p and not d.rolled and pd < 30 and D.isExposed(p) then
            d.rolled = true
            if D.isRider(p) and opt("RidersAreSafe", true) then
                sendServerCommand(NET, "ev", { i = d.id, e = "growl", x = d.x, y = d.y, z = d.z })
            elseif ZombRand(100) < opt("AttackChance", 35) then
                d.target = p:getOnlineID()
                sendServerCommand(NET, "ev", { i = d.id, e = "roar", x = d.x, y = d.y, z = d.z, t = d.target })
                setState(d, "dive")
                return
            end
        end
        if D.dist(d.x, d.y, d.ex, d.ey) < 4 or not p or pd > 160 then goAway(d) end
        return
    end
    if s == "dive" then
        local v = getPlayerByOnlineID(d.target or -1)
        if not v or not D.isExposed(v) or d.t > 15 then setState(d, "climb"); return end
        local hd = D.dist(d.x, d.y, v:getX(), v:getY())
        local tz = v:getZ() + 0.9
        steer(d, v:getX(), v:getY(), 11, 3.0, dt)
        d.z = D.approach(d.z, tz, math.max(1.0, (d.z - tz) / math.max(0.3, hd / 11)) * dt)
        if hd < 1.8 and math.abs(d.z - tz) < 1.0 then
            strike(d, v)
            setState(d, "climb")
        end
        return
    end
    if s == "climb" then
        forward(d, 9, dt)
        d.z = D.approach(d.z, d.cruise or 5, 1.5 * dt)
        if d.t > 6 then d.ex, d.ey = d.x + d.hx * 90, d.y + d.hy * 90; setState(d, "pass"); d.rolled = true end
        return
    end
    if s == "called" then
        local rest = steer(d, d.lx, d.ly, 9, 2.0, dt)
        d.z = D.approach(d.z, 5, dt)
        if rest < 20 then setState(d, "landing") end
        return
    end
    if s == "landing" then
        local rest = steer(d, d.lx, d.ly, math.max(2.5, math.min(9, D.dist(d.x, d.y, d.lx, d.ly))), 3.0, dt)
        local gz = (d.g or 0) + D.SADDLE
        d.z = D.approach(d.z, gz, math.max(0.6, (d.z - gz) / math.max(0.4, rest / 6)) * dt)
        if rest < 0.05 and math.abs(d.z - gz) < 0.02 then
            d.z = gz
            d.sp = 0
            d.restUntil = hours() + 2.0
            setState(d, "landed")
            if d.pass and not d.rider then       -- posé après la déconnexion du cavalier : le passager descend
                d.pass = nil
                seatMsg(d)
                d.restUntil = hours()
            end
        end
        return
    end
    if s == "landed" then
        d.sp = 0
        d.z = (d.g or 0) + D.SADDLE
        if hours() >= (d.restUntil or 0) then setState(d, "takeoff") end
        return
    end
    if s == "takeoff" then
        forward(d, math.min(6, 1.5 + d.t * 1.5), dt)
        d.z = D.approach(d.z, 5, 1.2 * dt)
        if d.z >= 4.95 or d.t > 8 then d.ex, d.ey = d.x + d.hx * 90, d.y + d.hy * 90; d.rolled = true; setState(d, "pass") end
        return
    end
end

-- ---------------------------------------------------------------- commandes des clients
local lastRide = {}
local H = {}

function H.hello(player)
    local list = {}
    for _, d in ipairs(dragons()) do if d.state ~= "away" then table.insert(list, state(d)) end end
    sendServerCommand(player, NET, "snap", { d = list })
end

function H.call(player)
    if not D.isRider(player) then refuse(player, "call", "IGUI_DBL_NotBloodline"); return end
    if not D.isExposed(player) then refuse(player, "call", "IGUI_DBL_GoOutside"); return end
    for _, d in ipairs(dragons()) do
        if (d.state == "called" or d.state == "landing" or (d.state == "landed" and not d.wild))
            and D.dist(d.x, d.y, player:getX(), player:getY()) < 60 then
            refuse(player, "call", "IGUI_DBL_AlreadyHere")
            return
        end
    end
    local d = newDragon(false)
    local fx, fy = player:getForwardDirection():getX(), player:getForwardDirection():getY()
    d.lx, d.ly = math.floor(player:getX() + fx * 3) + 0.5, math.floor(player:getY() + fy * 3) + 0.5
    d.g = 0
    local a = ZombRandFloat(0, 2 * math.pi)
    d.x, d.y, d.z = player:getX() + math.cos(a) * 50, player:getY() + math.sin(a) * 50, 5
    d.hx, d.hy = -math.cos(a), -math.sin(a)
    setState(d, "called")
end

function H.mount(player, args)
    local d = byId(args.i)
    if not d or d.state ~= "landed" or d.rider then refuse(player, "mount", "IGUI_DBL_NotLanded"); return end
    if not D.isRider(player) then refuse(player, "mount", "IGUI_DBL_NotBloodline"); return end
    if D.dist(player:getX(), player:getY(), d.x, d.y) > 4.5 then refuse(player, "mount", "IGUI_DBL_TooFar"); return end
    d.rider = player:getOnlineID()
    d.q = 0
    setState(d, "mounted")
    seatMsg(d)
    -- 0.10.4 : la copie du serveur des données du joueur est celle qui revient après une reconnexion (42.22.2)
    player:getModData().DBL_mounted = d.id
end

function H.board(player, args)
    local d = byId(args.i)
    local id = player:getOnlineID()
    if not d or d.state ~= "mounted" or not d.rider or d.pass or d.rider == id or not D.grounded(d) then
        refuse(player, "board", "IGUI_DBL_CannotBoard"); return
    end
    if D.dist(player:getX(), player:getY(), d.x, d.y) > 4.5 then refuse(player, "board", "IGUI_DBL_TooFar"); return end
    d.pass = id
    seatMsg(d)
    player:getModData().DBL_passenger = d.id
end

function H.dismount(player, args)
    local d = byId(args.i)
    if not d or d.rider ~= player:getOnlineID() then return end
    -- les paquets ne sont pas ordonnés : le dernier « ride » (posé) peut arriver après ce « dismount » ; on prend
    -- la position du message si elle est plausible (près du dernier état, au sol)
    if type(args.x) == "number" and type(args.y) == "number" and type(args.z) == "number"
        and D.dist(d.x, d.y, args.x, args.y) <= 3 and args.z >= 0 and args.z <= D.MAX_ALT then
        local g = D.floorZ(args.x, args.y, args.z)
        if math.abs(args.z - g) < 0.05 and math.abs(d.z - (g + D.SADDLE)) < 1.0 then d.z, d.g = g + D.SADDLE, g end
    end
    if not D.grounded(d) then return end
    d.rider, d.pass = nil, nil
    d.restUntil = hours() + 2.0
    setState(d, "landed")
    seatMsg(d)
end

function H.leave(player, args)
    local d = byId(args.i)
    if not d or d.pass ~= player:getOnlineID() or not D.grounded(d) then return end
    d.pass = nil
    seatMsg(d)
end

function H.ride(player, args)
    local d = byId(args.i)
    local id = player:getOnlineID()
    if not d or d.rider ~= id then return end
    for _, k in ipairs({ "q", "x", "y", "z", "a", "b" }) do if type(args[k]) ~= "number" then return end end
    local now = getTimestampMs()
    if lastRide[id] and now - lastRide[id] < 80 then return end
    if args.q <= (d.q or 0) then return end
    if D.dist(d.x, d.y, args.x, args.y) > 8 or args.z < 0 or args.z > D.MAX_ALT + D.SADDLE + 3 then return end
    lastRide[id] = now
    d.q = args.q
    d.x, d.y, d.z = args.x, args.y, args.z
    local l = math.sqrt(args.a * args.a + args.b * args.b)
    if l > 0.01 then d.hx, d.hy = args.a / l, args.b / l end
    d.g = D.floorZ(d.x, d.y, d.z)
    local out = { i = d.id, q = args.q, x = args.x, y = args.y, z = args.z, a = d.hx, b = d.hy,
                  u = type(args.u) == "number" and args.u or 0, w = type(args.w) == "number" and args.w or 0 }
    for _, p in ipairs(players()) do
        if p ~= player and D.dist(p:getX(), p:getY(), d.x, d.y) < 200 then sendServerCommand(p, NET, "rs", out) end
    end
end

local fires = {}
function H.breath(player, args)
    local d = byId(args.i)
    if not d or d.rider ~= player:getOnlineID() then return end
    if type(args.t) ~= "table" then return end
    local now = nowS()
    if now - (d.lastBreath or -100) < 3 then return end
    local list = {}
    for _, t in pairs(args.t) do table.insert(list, t) end
    if #list > 4 then return end
    local reach = math.min(type(args.r) == "number" and args.r or D.REACH, D.REACH + D.MAX_ALT)
    d.lastBreath = now
    if opt("BreathBurns", true) then
        for _, t in ipairs(list) do
            if type(t) == "table" and type(t.x) == "number" and type(t.y) == "number" and type(t.z) == "number"
                and D.dist(d.x, d.y, t.x, t.y) <= reach + 2 then
                table.insert(fires, { at = now + 0.35, x = math.floor(t.x), y = math.floor(t.y), z = math.floor(t.z) })
            end
        end
    end
    local fx = { i = d.id, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, r = reach }
    for _, p in ipairs(players()) do
        if p ~= player and D.dist(p:getX(), p:getY(), d.x, d.y) < 100 then sendServerCommand(p, NET, "breathFx", fx) end
    end
end

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= NET then return end
    local f = H[command]
    if not f then return end
    if command ~= "hello" and command ~= "call" and type(args) ~= "table" then return end
    f(player, args or {})
end)

-- ---------------------------------------------------------------- OnTick du serveur (10 Hz)
local lastMs, lastSt, lastCheck, lastCensus = nil, 0, 0, -1
Events.OnTick.Add(function()
    local ms = getTimestampMs()
    local dt = lastMs and (ms - lastMs) / 1000 or 0
    lastMs = ms
    if dt <= 0 then return end
    dt = math.min(dt, 0.25)
    local m = math.floor(hours() * 60)
    if m ~= lastCensus then
        lastCensus = m
        local wild = {}
        for _, d in ipairs(dragons()) do if d.wild then table.insert(wild, d) end end
        for _ = #wild + 1, opt("WildDragons", 1) do
            local d = newDragon(true)
            d.returnAt = hours() + opt("PassHours", 4.0) * ZombRandFloat(0.05, 0.5)
        end
        for i = opt("WildDragons", 1) + 1, #wild do if wild[i].state == "away" then store().dragons["d" .. wild[i].id] = nil end end
    end
    -- cavaliers encore en ligne ? (toutes les secondes)
    local check = ms - lastCheck >= 1000
    if check then lastCheck = ms end
    for _, d in ipairs(dragons()) do
        if d.state == "mounted" then
            if check and (not getPlayerByOnlineID(d.rider) or getPlayerByOnlineID(d.rider):isDead()) then
                d.rider = nil
                d.lx, d.ly = d.x, d.y
                d.g = D.floorZ(d.x, d.y, d.z)
                setState(d, "landing")
                seatMsg(d)
            end
        else
            update(d, dt)
        end
        -- chute des montés remise à zéro sur le serveur (R2 §3)
        for _, id in ipairs({ d.rider or -1, d.pass or -1 }) do
            local p = getPlayerByOnlineID(id)
            if p then p:setFallTime(0); p:setLastFallSpeed(0); p:setbFalling(false) end
        end
    end
    -- vrais feux
    local now = nowS()
    for i = #fires, 1, -1 do
        local f = fires[i]
        if now >= f.at then
            table.remove(fires, i)
            local sq = getCell():getGridSquare(f.x, f.y, f.z)
            if sq and IsoFire.CanAddFire(sq, true) then IsoFireManager.StartFire(getCell(), sq, true, 100, 500) end
        end
    end
    -- états envoyés : 4 Hz, et tout de suite à chaque changement
    local periodic = ms - lastSt >= 250
    if periodic then lastSt = ms end
    for _, p in ipairs(players()) do
        local list = {}
        for _, d in ipairs(dragons()) do
            if d.state ~= "away" and (periodic or d.dirty) and D.dist(p:getX(), p:getY(), d.x, d.y) < 200 then
                table.insert(list, state(d))
            end
        end
        if #list > 0 then sendServerCommand(p, NET, "st", { d = list }) end
    end
    for _, d in ipairs(dragons()) do d.dirty = false end
end)
