-- Dragon Bloodline : dessin des dragons, de leur ombre et des flammes, par-dessus la carte.
--
-- Les images (media/textures/DragonBloodline/) sont rendues par make_dragon.py depuis un modèle 3D,
-- avec la caméra du jeu. Chaque image est placée pour que la selle du dragon tombe sur sa position
-- (DBL_SpriteData.lua donne la taille et le point d'ancrage de chaque image).
-- L'échelle suit le zoom : on mesure à chaque image combien de pixels d'écran fait un mètre.
--
-- Dessin dans Events.OnPreUIDraw : après le monde, avant les fenêtres (inventaire, carte…).
-- Le dragon passe donc toujours devant le décor ; quand il est monté, l'image « _M » est trouée là
-- où se trouve le cavalier, pour que le personnage dessiné par le jeu reste visible.

require "DragonBloodline/DBL_Core"

local DBL = DragonBloodline
DBL.Render = DBL.Render or {}
local Render = DBL.Render
local SPR = DragonBloodline.SPRITES

local SQ2 = math.sqrt(0.5)
local COS30 = math.sqrt(3) / 2
local TEXDIR = "media/textures/DragonBloodline/"

Render.emitters = {}   -- souffles en cours
Render.parts = {}      -- particules de feu et de fumée
Render.calibrated = false

local textures = {}
local function tex(name)
    local t = textures[name]
    if t == nil then
        t = getTexture(TEXDIR .. name .. ".png") or false
        textures[name] = t
        if not t then DBL.log("texture missing: " .. name) end
    end
    return t or nil
end

local function drawTex(t, x, y, w, h, a, k)
    k = k or 1
    getRenderer():render(t, x, y, w, h, k, k, k, a, nil)
end

-- Le dragon est dessiné après le monde, donc sans la nuit ni le brouillard du jeu : on l'assombrit
-- la nuit et on le rend un peu transparent dans le brouillard (v0.1.1).
local lastWeatherLog = -1
local function weather()
    local cm = getClimateManager and getClimateManager()
    if not cm then return 1, 1 end
    local day = cm:getDayLightStrength() or 1
    local fog = cm:getFogIntensity() or 0
    local light = math.max(0.3, math.min(1, 0.3 + 0.7 * day))
    local alpha = math.max(0.45, 1 - 0.55 * math.max(0, math.min(1, fog)))
    local h = math.floor(DBL.hours())
    if h ~= lastWeatherLog then
        lastWeatherLog = h
        DBL.log(string.format("weather: daylight %.2f fog %.2f ambient %.2f -> dragon light %.2f alpha %.2f",
            day, fog, cm:getAmbient() or -1, light, alpha))
    end
    return light, alpha
end

local function poseOf(d)
    if d.state == "landed" then return "land" end
    if d.state == "mounted" and DBL.Ride and DBL.Ride.isGrounded(d) then return "land" end
    return "fly"
end

-- Position de la gueule dans le monde (x, y en cases, z en étages), d'après l'image affichée.
function Render.mouthWorld(d)
    local m = SPR.mouth[poseOf(d)]
    local a = math.rad(DBL.dirIndex(d.hx, d.hy) * 45)
    return { x = d.x + math.cos(a) * m.x, y = d.y + math.sin(a) * m.x, z = d.z + m.z / DBL.metersPerLevel }
end

-- Un jet de flammes de (x0, y0, z0) vers (x1, y1, z1) pendant dur secondes.
function Render.breath(x0, y0, z0, x1, y1, z1, dur)
    table.insert(Render.emitters, { x0 = x0, y0 = y0, z0 = z0, x1 = x1, y1 = y1, z1 = z1, dur = dur, t = 0, acc = 0 })
end

local function spawn(e)
    local life = ZombRandFloat(0.35, 0.55)
    local j = 0.6
    table.insert(Render.parts, {
        x0 = e.x0, y0 = e.y0, z0 = e.z0,
        x1 = e.x1 + ZombRandFloat(-j, j), y1 = e.y1 + ZombRandFloat(-j, j), z1 = e.z1,
        age = 0, life = life, size = ZombRandFloat(0.5, 0.8), smoke = ZombRand(100) < 25,
    })
end

local function updateParticles(dt)
    for i = #Render.emitters, 1, -1 do
        local e = Render.emitters[i]
        e.t = e.t + dt
        e.acc = e.acc + dt * 70          -- 70 particules par seconde
        while e.acc >= 1 do e.acc = e.acc - 1; spawn(e) end
        if e.t >= e.dur then table.remove(Render.emitters, i) end
    end
    for i = #Render.parts, 1, -1 do
        local p = Render.parts[i]
        p.age = p.age + dt
        if p.age >= p.life + (p.smoke and 0.6 or 0.15) then table.remove(Render.parts, i) end
    end
end

-- Tri par profondeur (du plus loin au plus proche de la caméra) ; peu de dragons : tri par insertion.
local function depthSort(list)
    for i = 2, #list do
        local v = list[i]
        local k = v.x + v.y + v.z * 3
        local j = i - 1
        while j >= 1 and (list[j].x + list[j].y + list[j].z * 3) > k do
            list[j + 1] = list[j]
            j = j - 1
        end
        list[j + 1] = v
    end
end

local lastMs = nil

function Render.draw()
    local player = getSpecificPlayer(0)
    if not player then return end
    local ms = getTimestampMs()
    local dt = lastMs and math.min(0.1, math.max(0, (ms - lastMs) / 1000)) or 0
    lastMs = ms
    if isGamePaused() then dt = 0 end
    updateParticles(dt)

    local list = {}
    for _, d in ipairs(DBL.dragons()) do
        if d.state ~= "away" then table.insert(list, d) end
    end
    if #list == 0 and #Render.parts == 0 then return end

    -- échelle : pixels d'écran par mètre (le zoom change tout le temps)
    local px, py = player:getX(), player:getY()
    local ppm = (isoToScreenX(0, px + 1, py, 0) - isoToScreenX(0, px, py, 0)) / SQ2
    if not ppm or ppm <= 0 then return end
    if not Render.calibrated then
        Render.calibrated = true
        local mpl = (isoToScreenY(0, px, py, 0) - isoToScreenY(0, px, py, 1)) / (COS30 * ppm)
        if mpl > 1.0 and mpl < 5.0 then DBL.metersPerLevel = mpl end
        DBL.log(string.format("screen: %.1f px per meter at this zoom, one level = %.2f m (measured %.2f)",
            ppm, DBL.metersPerLevel, mpl))
    end
    local scale = ppm / SPR.pxPerMeter
    local sw, sh = getCore():getScreenWidth(), getCore():getScreenHeight()
    local light, fogAlpha = weather()

    -- ombres au sol
    local shadow = tex("DBL_Shadow")
    if shadow then
        for _, d in ipairs(list) do
            local g = d.ground or 0
            local h = math.max(0, d.z - g)
            local a = 0.45 * math.max(0.2, 1 - h / 9) * fogAlpha * light
            local w = SPR.wingspan * 0.7 * ppm
            local sx, sy = isoToScreenX(0, d.x, d.y, g), isoToScreenY(0, d.x, d.y, g)
            if sx + w > 0 and sx - w < sw and sy + w > 0 and sy - w < sh then
                drawTex(shadow, sx - w / 2, sy - w / 4, w, w / 2, a)
            end
        end
    end

    -- dragons
    depthSort(list)
    for _, d in ipairs(list) do
        local pose = poseOf(d)
        local frame = pose == "land" and "land" or DBL.World.frameOf(d)
        if frame == "land" and pose == "fly" then frame = "fly1" end
        local mounted = d.state == "mounted"
        local key = frame .. (mounted and "_M" or "")
        local dir = DBL.dirIndex(d.hx, d.hy)
        local info = SPR.frames[key] and SPR.frames[key][dir]
        local t = info and tex("DBL_" .. frame .. "_" .. dir .. (mounted and "_M" or ""))
        if t then
            local sx, sy = isoToScreenX(0, d.x, d.y, d.z), isoToScreenY(0, d.x, d.y, d.z)
            local w, h = info.w * scale, info.h * scale
            local left, top = sx - info.ax * scale, sy - info.ay * scale
            if left < sw and top < sh and left + w > 0 and top + h > 0 then
                drawTex(t, left, top, w, h, fogAlpha, light)
            end
        end
    end

    -- flammes et fumée
    local flame, smoke = tex("DBL_Flame"), tex("DBL_Smoke")
    for _, p in ipairs(Render.parts) do
        local k = math.min(1, p.age / p.life)
        local x = p.x0 + (p.x1 - p.x0) * k
        local y = p.y0 + (p.y1 - p.y0) * k
        local z = p.z0 + (p.z1 - p.z0) * k
        local sx, sy = isoToScreenX(0, x, y, z), isoToScreenY(0, x, y, z)
        if p.age < p.life then
            local s = p.size * (0.4 + 1.4 * k) * ppm
            if flame then drawTex(flame, sx - s / 2, sy - s / 2, s, s, 0.9 * (1 - 0.5 * k)) end
        elseif p.smoke and smoke then
            local f = (p.age - p.life) / 0.6
            local s = p.size * (1.8 + f) * ppm
            drawTex(smoke, sx - s / 2, sy - s / 2 - f * ppm, s, s, 0.5 * (1 - f))
        end
    end
end

Events.OnPreUIDraw.Add(Render.draw)
