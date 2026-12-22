-- Mod de RÉFÉRENCE du banc multijoueur : le client (copies des dragons, vol du cavalier, passager, joueurs
-- montés vus par les autres, souffle, dessin). Voir Ref_Core.lua.
if not isClient() then return end
require "PZAPI/ModOptions"
require "DragonBloodline/Ref_Core"

local D = DragonBloodline
local NET = D.NET
local C = {}
D.Client = C

local view = {}            -- [id] = copie affichée d'un dragon
D.view = view
local me = { ride = nil, pass = nil, q = 0, vx = 0, vy = 0, lastSend = 0, poseClearAt = nil, lastBreath = -100,
             lastCall = -100 }
local fx = {}              -- flammes à dessiner : { untilMs }
local pinned = {}          -- joueurs distants épinglés (DBL_Riding posé)

local options = PZAPI.ModOptions:create("DragonBloodline", "Ref")
local keyUp = options:addKeyBind("up", "up", Keyboard.KEY_UP)
local keyDown = options:addKeyBind("down", "down", Keyboard.KEY_DOWN)
local keyFire = options:addKeyBind("fire", "fire", Keyboard.KEY_RIGHT)
local keyAction = options:addKeyBind("action", "action", Keyboard.KEY_LEFT)

local function player() return getSpecificPlayer(0) end
local function myId() local p = player(); return p and p:getOnlineID() end
local function nowMs() return getTimestampMs() end
local function send(cmd, args) sendClientCommand(player(), NET, cmd, args) end
local function play(name, x, y, z)
    local e = getWorld():getFreeEmitter(x, y, z)
    if e then e:playSoundImpl(name, false, nil) end
end
local function halo(t, good)
    local p = player()
    if good then HaloTextHelper.addGoodText(p, getText(t)) else HaloTextHelper.addBadText(p, getText(t)) end
end

-- ---------------------------------------------------------------- tenir un joueur sur un siège
local function hold(p, x, y, z, d)
    p:setX(x); p:setY(y); p:setZ(z)
    p:setLastX(x); p:setLastY(y); p:setLastZ(z)
    p:setFallTime(0); p:setLastFallSpeed(0)
    if p:isbFalling() then p:setbFalling(false) end
    if d and (d.hx * d.hx + d.hy * d.hy) > 1e-6 then p:setTargetAndCurrentDirection(d.hx, d.hy) end
end

local function sitOn(p)
    p:setVariable("DBL_Riding", true)
    if not p:isSitOnGround() then p:reportEvent("EventSitOnGround") end
    p:setBlockMovement(true)
    p:setIgnoreMovement(true)
end

local function release(p, d)
    p:setBlockMovement(false)
    p:setIgnoreMovement(false)
    p:setNoClip(false, true)
    if d then hold(p, p:getX(), p:getY(), d.g or 0) end
    p:setVariable("forceGetUp", true)
    me.poseClearAt = nowMs() + 1000
end

-- ---------------------------------------------------------------- copies des dragons
-- Sièges d'une copie (cavalier r, passager p), venus d'un « seat » ou d'un « st », avec leur numéro q : les
-- paquets ne sont pas ordonnés, un message plus ancien que le dernier appliqué est ignoré. Un nouveau cavalier
-- recommence ses numéros de « ride ». Le joueur local monte ou descend selon ce qui change.
local function applySeats(v, r, p, q)
    if q <= (v.sq or -1) then return end
    v.sq = q
    if v.r ~= r then v.rq, v.rat = nil, nil end
    v.r, v.p = r, p
    local pl = player()
    local id = pl:getOnlineID()
    if r == id and me.ride ~= v.i then
        me.ride, me.q, me.vx, me.vy = v.i, 0, 0, 0
        v.s = "mounted"
        sitOn(pl)
        pl:setNoClip(true, true)
        halo("IGUI_DBL_Mounted", true)
    elseif me.ride == v.i and r ~= id then
        me.ride = nil
        release(pl, v)
    end
    if p == id and me.pass ~= v.i then
        me.pass = v.i
        sitOn(pl)
    elseif me.pass == v.i and p ~= id then
        me.pass = nil
        release(pl, v)
    end
end

local function applyState(s)
    if type(s) ~= "table" or type(s.i) ~= "number" then return end
    if s.s == "away" then view[s.i] = nil; return end
    local v = view[s.i]
    if not v then
        v = { i = s.i, x = s.x, y = s.y, z = s.z, hx = s.a, hy = s.b }
        view[s.i] = v
    end
    applySeats(v, s.r, s.p, s.sq or 0)
    if me.ride == s.i then v.s = s.s; return end         -- mon dragon : c'est moi qui le fais voler
    v.s, v.g, v.sp = s.s, s.g or 0, s.sp or 0
    v.tx, v.ty, v.tz, v.ta, v.tb, v.at = s.x, s.y, s.z, s.a, s.b, nowMs()
    if D.dist(v.x, v.y, s.x, s.y) > 8 then v.x, v.y, v.z = s.x, s.y, s.z end
    v.seen = nowMs()
end

local function onSeat(a)
    local v = view[a.i]
    if v then applySeats(v, a.r, a.p, a.q or 0) end
end

local function startFx() table.insert(fx, nowMs() + 1500) end

local function igniteMine(d, reach)
    local l = getCell():getZombieList()
    for i = 0, l:size() - 1 do
        local z = l:get(i)
        if not z:isDead() and not z:isRemoteZombie() and D.inCone(d, z:getX(), z:getY(), reach) then
            z:SetOnFire()
            z:setFireSpreadProbability(0)
        end
    end
end

Events.OnServerCommand.Add(function(module, command, args)
    if module ~= NET then return end
    if command == "snap" or command == "st" then
        for _, s in ipairs((args and args.d) or {}) do applyState(s) end
    elseif command == "rs" then
        local v = view[args.i]
        if v and me.ride ~= args.i and args.q > (v.rq or 0) then
            v.rq = args.q
            v.rx, v.ry, v.rz, v.ra, v.rb, v.ru, v.rw, v.rat = args.x, args.y, args.z, args.a, args.b, args.u, args.w, nowMs()
        end
    elseif command == "seat" then
        onSeat(args)
    elseif command == "struck" then
        local p = player()
        if args.k == "claw" then
            p:setBumpType("stagger")
            p:setVariable("BumpFall", true)
            halo("IGUI_DBL_Clawed")
        else
            startFx()
            halo("IGUI_DBL_Burned")
        end
        play("DBL_Claw", p:getX(), p:getY(), p:getZ())
    elseif command == "ev" then
        play(args.e == "attack" and "DBL_Claw" or "DBL_Roar", args.x, args.y, args.z)
    elseif command == "breathFx" then
        startFx()
        play("DBL_Fire", args.x, args.y, args.z)
        igniteMine({ x = args.x, y = args.y, hx = args.a, hy = args.b }, args.r)
    elseif command == "res" then
        halo(args.w)
    end
end)

-- Le « hello » part au premier tick : envoyé pendant OnCreatePlayer, il n'arrive pas au serveur (essai réel du
-- 05/12/2026, voir harness.lua).
local helloSent = false
Events.OnTick.Add(function()
    if helloSent then return end
    local p = getSpecificPlayer(0)
    if p == nil then return end
    helloSent = true
    sendClientCommand(p, NET, "hello", { v = "ref" })
end)

-- ---------------------------------------------------------------- touches
local function nearestView(p, maxd)
    local best, bd = nil, maxd
    for _, v in pairs(view) do
        local dd = D.dist(p:getX(), p:getY(), v.x, v.y)
        if dd < bd then best, bd = v, dd end
    end
    return best
end

local function breathe(p)
    local d = view[me.ride]
    local now = nowMs() / 1000
    if not d or now - me.lastBreath < 3 then return end
    me.lastBreath = now
    local reach = D.REACH + math.max(0, d.z - (d.g or 0)) * 0.8
    local targets = {}
    local cell = getCell()
    for dist = 2, math.floor(reach) do
        for lat = -2, 2 do
            local x = math.floor(d.x + d.hx * dist - d.hy * lat)
            local y = math.floor(d.y + d.hy * dist + d.hx * lat)
            local sq = cell:getGridSquare(x, y, 0)
            if #targets < 4 and sq and sq:getTree() and D.inCone(d, x + 0.5, y + 0.5, reach) then
                table.insert(targets, { x = x, y = y, z = 0, k = "tree" })
            end
        end
    end
    send("breath", { i = d.i, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, r = reach, t = targets })
    startFx()
    play("DBL_Fire", d.x, d.y, d.z)
    igniteMine(d, reach)
end

Events.OnKeyPressed.Add(function(key)
    local p = player()
    if not p or p:isDead() then return end
    if key == keyFire:getValue() then
        if me.ride then breathe(p) end
        return
    end
    if key ~= keyAction:getValue() then return end
    if me.ride then
        local d = view[me.ride]
        if d and D.grounded(d) then send("dismount", { i = d.i, x = p:getX(), y = p:getY(), z = d.g or 0 }) end
        return
    end
    if me.pass then
        local d = view[me.pass]
        if d and D.grounded(d) then send("leave", { i = d.i }) end
        return
    end
    local d = nearestView(p, 4.5)
    if d and D.grounded(d) then
        if not d.r then
            if D.isRider(p) then send("mount", { i = d.i }) else halo("IGUI_DBL_NotBloodline") end
        elseif d.r ~= p:getOnlineID() and not d.p then
            send("board", { i = d.i })
        else
            halo("IGUI_DBL_SeatTaken")
        end
        return
    end
    if not D.isRider(p) then halo("IGUI_DBL_NotBloodline"); return end
    local now = nowMs() / 1000
    if now - me.lastCall < 10 then return end
    me.lastCall = now
    send("call", {})
    play("DBL_Call", p:getX(), p:getY(), p:getZ())
end)

-- ---------------------------------------------------------------- vol du cavalier (à chaque image)
local function fly(p, d, dt)
    local core = getCore()
    local ix, iy = 0, 0
    if isKeyDown(core:getKey("Forward")) then ix, iy = ix - 1, iy - 1 end
    if isKeyDown(core:getKey("Backward")) then ix, iy = ix + 1, iy + 1 end
    if isKeyDown(core:getKey("Left")) then ix, iy = ix - 1, iy + 1 end
    if isKeyDown(core:getKey("Right")) then ix, iy = ix + 1, iy - 1 end
    local il = math.sqrt(ix * ix + iy * iy)
    local moving = il > 0.01
    if moving then ix, iy = ix / il, iy / il end
    local up, down = isKeyDown(keyUp:getValue()), isKeyDown(keyDown:getValue())
    d.g = D.floorZ(d.x, d.y, d.z)
    local minZ = d.g + D.SADDLE
    local z = d.z
    if up or (moving and z < minZ + 0.9) then z = z + 1.8 * dt elseif down then z = z - 1.8 * dt end
    z = math.max(minZ, math.min(D.MAX_ALT + D.SADDLE, z))
    local grounded = z <= minZ + 0.02
    local tvx, tvy = 0, 0
    if moving and not grounded then tvx, tvy = ix * 7, iy * 7 end
    local k = math.min(1, dt * 2.2)
    me.vx, me.vy = me.vx + (tvx - me.vx) * k, me.vy + (tvy - me.vy) * k
    local v = math.sqrt(me.vx * me.vx + me.vy * me.vy)
    if v > 0.4 then d.hx, d.hy = me.vx / v, me.vy / v elseif moving then d.hx, d.hy = ix, iy end
    d.x, d.y, d.z = d.x + me.vx * dt, d.y + me.vy * dt, z
    local now = nowMs()
    -- 10 Hz en vol, 2 Hz posé, et tout de suite quand le dragon touche le sol ou décolle (sinon un « dismount »
    -- envoyé juste après l'atterrissage arrive à un serveur qui croit le dragon encore en l'air)
    if now - me.lastSend >= (grounded and 500 or 100) or grounded ~= me.wasGrounded then
        me.wasGrounded = grounded
        me.lastSend = now
        me.q = me.q + 1
        send("ride", { i = d.i, q = me.q, x = d.x, y = d.y, z = d.z, a = d.hx, b = d.hy, u = me.vx, w = me.vy })
    end
end

-- Position affichée d'un dragon qui n'est pas le mien.
local function follow(v, dt)
    local now = nowMs()
    if v.r and v.rat then
        -- monté par un autre : dernier état du cavalier prolongé avec sa vitesse (0,5 s au plus)
        local age = math.min(0.5, (now - v.rat) / 1000)
        v.x, v.y, v.z = v.rx + v.ru * age, v.ry + v.rw * age, v.rz
        v.hx, v.hy = v.ra, v.rb
        return
    end
    if not v.at then return end
    -- dragon du serveur : prédiction tout droit, puis rattrapage en 0,3 s
    local age = (now - v.at) / 1000
    v.hx, v.hy = v.ta, v.tb
    v.x, v.y = v.x + v.hx * v.sp * dt, v.y + v.hy * v.sp * dt
    local ex, ey = v.tx + v.ta * v.sp * age, v.ty + v.tb * v.sp * age
    local k = math.min(1, dt / 0.3)
    v.x, v.y, v.z = v.x + (ex - v.x) * k, v.y + (ey - v.y) * k, v.z + (v.tz - v.z) * k
end

-- Cases pour que le joueur distant ne soit pas retiré du monde : ses paquets de position (z arrondi, 200 ms
-- au plus, relayés par le serveur) tombent jusqu'à 2-3 cases DERRIÈRE le siège affiché, et un étage plus bas
-- ou plus haut en montée ou en descente. Le 3 × 3 du plan ne suffit pas (banc : A invisible jusqu'à 0,34 s) :
-- une traînée 3 × 3 le long de la vitesse sur 0,6 s, sur les étages z-1 à z+1.
local function ensureSquares(x, y, z, d)
    local cell = getCell()
    local vx, vy = d.ru or 0, d.rw or 0
    local v = math.sqrt(vx * vx + vy * vy)
    local steps = math.ceil(v * 0.6)
    for k = 0, steps do
        local px, py = x, y
        if v > 0.01 then px, py = x - vx / v * k, y - vy / v * k end
        for lz = math.max(1, math.floor(z) - 1), math.floor(z) + 1 do
            for dx = -1, 1 do
                for dy = -1, 1 do
                    local sx, sy = math.floor(px) + dx, math.floor(py) + dy
                    if not cell:getGridSquare(sx, sy, lz) then cell:createNewGridSquare(sx, sy, lz, true) end
                end
            end
        end
    end
end

-- Copie restée debout (resetState : retirée du monde puis revenue, gel du serveur ; le jeu ne renvoie pas l'état assis à
-- un joueur qui ne change pas d'état) : rassise ici après 0,5 s. En vol, le jeu la tient en « movement » tant que sa
-- position du réseau avance : elle ne se rassoit qu'à l'arrêt du dragon. D'ici là, DBL_RideCopy lui donne la pose de
-- cavalier dans les états idle et movement (nœuds d'animation du mod).
local standing = {}
local function keepSeated(r, id)
    if r:isSitOnGround() then standing[id] = nil; return end
    local ms = nowMs()
    standing[id] = standing[id] or ms
    if ms - standing[id] < 500 then return end
    r:setMoving(false)
    r:setVariable("forceGetUp", false)
    r:reportEvent("EventSitOnGround")
end

local function pinRemote(id, x, y, z, d)
    local r = getPlayerByOnlineID(id)
    if not r or r == player() then return end
    if z >= 1 then ensureSquares(x, y, z, d) end
    hold(r, x, y, z, d)
    r:setVariable("DBL_Riding", true)
    r:setVariable("DBL_RideCopy", true)
    keepSeated(r, id)
    pinned[id] = true
end

local lastMs = nil
local function update()
    local p = player()
    if not p then return end
    local ms = nowMs()
    local dt = lastMs and math.min(0.1, (ms - lastMs) / 1000) or 0
    lastMs = ms
    local mounted = {}
    for id, v in pairs(view) do
        if me.ride == id then fly(p, v, dt) else follow(v, dt) end
        if v.r then mounted[v.r] = { v = v, back = 0 } end
        if v.p then mounted[v.p] = { v = v, back = D.BACK } end
    end
    local myI = p:getOnlineID()
    for id, m in pairs(mounted) do
        local x, y, z = D.seat(m.v, m.back)
        if id == myI then
            -- le jeu ne dessine un joueur que si sa case est à l'écran, à l'étage de la case : sans case à son
            -- étage, c'est celle du sol, loin sous lui (FBORenderCell.renderPlayer, Knox Parachute 0.1.4)
            if z >= 1 then ensureSquares(x, y, z, m.v) end
            hold(p, x, y, z, m.v)
            if me.ride then p:setNoClip(true, true) end
            p:setBlockMovement(true)
            p:setIgnoreMovement(true)
            if not p:isSitOnGround() then p:reportEvent("EventSitOnGround") end
        else
            pinRemote(id, x, y, z, m.v)
        end
    end
    for id in pairs(pinned) do
        if not mounted[id] then
            local r = getPlayerByOnlineID(id)
            if r then
                r:setVariable("DBL_Riding", false)
                r:setVariable("DBL_RideCopy", false)
            end
            pinned[id], standing[id] = nil, nil
        end
    end
    if me.poseClearAt and ms >= me.poseClearAt then
        me.poseClearAt = nil
        p:setVariable("DBL_Riding", false)
    end
end

Events.OnPlayerUpdate.Add(function(p)
    local i = me.ride or me.pass
    local v = i and view[i]
    if v and p == player() then
        local x, y, z = D.seat(v, me.pass and D.BACK or 0)
        hold(p, x, y, z, v)
    end
end)
Events.OnTick.Add(update)

-- ---------------------------------------------------------------- dessin
local items = {}
Events.RenderOpaqueObjectsInWorld.Add(function(index)
    if index ~= 0 or not D.MODEL then return end
    local cell = getCell()
    for _, v in pairs(view) do
        local key = D.frameKey(v)
        if key then
            items[key] = items[key] or instanceItem(key)
            local sq = cell:getGridSquare(math.floor(v.x), math.floor(v.y), 0)
            if items[key] and sq then
                local ox, oy, oz = D.origin(v, key)
                Render3DItem(items[key], sq, ox, oy, oz, D.rotation(v))
            end
        end
    end
end)

local flame = nil
Events.OnPreUIDraw.Add(function()
    local now = nowMs()
    for i = #fx, 1, -1 do if fx[i] <= now then table.remove(fx, i) end end
    if #fx == 0 then return end
    flame = flame or getTexture("media/ui/RefFlame.png")
    local R = getRenderer()
    R:setDoAdditive(true)
    for k = 1, 8 do
        local x, y = 900 + k * 4, 500
        R:render(flame, x, y, x + 10, y, x + 10, y + 10, x, y + 10, 0, 0, 1, 0, 1, 1, 0, 1, 1, 0.6, 0.2, 0.02)
    end
    R:setDoAdditive(false)
end)
