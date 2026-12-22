-- Dragon Bloodline : dessin des dragons (modèle 3D ou images 2D) et de leur ombre.
--
-- 1. En 3D (option du jeu « Affichage des objets 3D » cochée, getCore():isOption3DGroundItem()) :
--    le dragon est un vrai modèle 3D, dessiné par Render3DItem dans Events.RenderOpaqueObjectsInWorld,
--    pendant le dessin du monde (avant les personnages, le brouillard et les objets translucides). Il a
--    donc la profondeur (le cavalier et le dragon se cachent l'un l'autre comme il faut), la lumière de
--    sa case (nuit) et le brouillard. Chaque image de l'animation est un objet 3D à part
--    (DBL_ModelData.lua : MODEL.anims, une liste de noms d'objets par animation) ; on dessine celle
--    que DBL_World.lua a choisie (World.pose). Render3DItem(objet, case, x, y, z, angle) : x, y, z
--    absolus (z en étages), la case donne la lumière (elle ne doit pas être nil), angle >= 0 = dessin
--    en 3D direct, autour de la verticale seulement.
-- 2. Sinon (option décochée) : images 2D pré-rendues (DBL_SpriteData.lua : SPRITES.anims, 8 directions)
--    dessinées par-dessus la carte dans Events.OnPreUIDraw, assombries la nuit et pâlies dans le
--    brouillard. Elles servent aussi de secours tant que les modèles 3D se chargent.
-- 3. L'ombre au sol (OnPreUIDraw) : seulement quand le dragon vole à plus d'un étage du sol.
-- Les flammes sont dessinées par DBL_Fire.lua (DBL.Fire.draw), juste après le dragon.
-- Les dragons dessinés sont ceux de DBL.viewDragons() : les vrais en solo, les copies reçues du serveur en
-- multijoueur (DBL_NetClient.lua).
--
-- Position : (d.x, d.y, d.z) est la selle moyenne de l'animation en cours. L'origine du modèle s'en
-- déduit : origine = selle - R(cap) · selle de référence de l'animation (points en cases : x vers
-- l'avant, y vers la gauche du dragon ; z en étages). La selle de l'image affichée bouge donc un peu
-- autour de (d.x, d.y, d.z) (Render.saddleWorld) et le cavalier y est posé (DBL_Ride.lua).
--
-- Robes (0.4.2, DBL_Robes.lua) : même objet caché par image, mais un exemplaire par (image, robe), dont le modèle est
-- changé par item:setWorldStaticModel("<image>_<lettre>") (InventoryItem.getWorldStaticItem lit d'abord
-- modData.worldStaticModel ; le modèle de la robe a la même maillage et une autre texture, DBL_Models3D.txt).
-- Toutes les robes sont préchargées (sinon un dragon d'une robe pas encore chargée serait invisible un moment :
-- Render3DItem ne dessine rien tant que le modèle charge). Les points (selle, gueule), l'échelle et les images 2D
-- viennent de la forme de la robe (aujourd'hui une seule : le modèle actuel). Images 2D de secours : la Rouille
-- pour toutes les robes.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_World"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.Render = DBL.Render or {}
local Render = DBL.Render

local SQ2 = math.sqrt(0.5)
local COS30 = math.sqrt(3) / 2
local TEXDIR = "media/textures/DragonBloodline/"
local RECENT_MS = 250       -- un dragon dessiné en 3D il y a moins de 250 ms n'est pas redessiné en 2D
local WARM_MS = 4000        -- préchargement des modèles 3D : au moins 4 s...
local WARM_PER_FRAME = 8    -- ... à raison de 8 objets par image du jeu
local WARM_OFFSET = 500     -- dessinés à 500 cases du joueur (hors de l'écran à tous les zooms)

-- Animations dont les pieds restent au sol : l'origine du modèle est au niveau du sol, la selle respire.
local ANCHORED = { idle = true, walk = true }
-- Animation dont la selle suit exactement la position du dragon (sa montée vient de d.z, pas des images).
local TRACKED = { takeoff = true }
-- Images 2D à utiliser pour chaque animation 3D.
local SPRITE_ANIM = { fly = "fly", glide = "glide", idle = "idle", takeoff = "takeoff", walk = "idle", attack = "fly" }

Render.calibrated = false
Render.drawn3D = {}          -- [id du dragon] = heure (ms) du dernier dessin en 3D

local function model() return DragonBloodline.MODEL end
local function sprites() return DragonBloodline.SPRITES end
local Robes = DBL.Robes
-- Les données de la forme de ce dragon (sa robe), et son échelle.
local function modelOf(d) return Robes.model(d) end
local function spritesOf(d) return Robes.sprites(d) end

local logged = {}
local function logOnce(key, msg)
    if not logged[key] then
        logged[key] = true
        DBL.log(msg)
    end
end

-- ---------------------------------------------------------------- géométrie
-- Cap du dragon (vecteur unité ; est = (1, 0), sud = (0, 1)).
local function heading(d)
    local hx, hy = d.hx or 1, d.hy or 0
    local l = math.sqrt(hx * hx + hy * hy)
    if l < 1e-6 then return 1, 0 end
    return hx / l, hy / l
end

-- Selle de référence d'une animation : la moyenne des selles de ses images (calculée une fois par forme).
-- Points de la forme (avant l'échelle de la forme).
local refCaches = {}
local function refOf(anim, M, d)
    local key = M or "none"
    local refCache = refCaches[key]
    if not refCache then
        refCache = { list = {} }
        refCaches[key] = refCache
    end
    local r = refCache.list[anim]
    if r then return r end
    r = { x = 0, y = 0, z = 0 }
    local a = M and M.anims and M.anims[anim]
    local n = 0
    for _, key in ipairs((a and a.frames) or {}) do
        local p = M.points and M.points[key]
        if p and p.saddle then
            r.x, r.y, r.z = r.x + p.saddle.x, r.y + p.saddle.y, r.z + p.saddle.z
            n = n + 1
        end
    end
    if n > 0 then r.x, r.y, r.z = r.x / n, r.y / n, r.z / n
    else r.z = DBL.saddleLevels(d) / Robes.scale(d) end
    refCache.list[anim] = r
    return r
end

-- Tout ce qu'il faut pour dessiner le dragon à cette image :
--   anim, frame, n, key (objet 3D), progress, hx, hy (cap),
--   ox, oy, oz (origine du modèle), sx, sy, sz (selle de l'image affichée), pts (points de l'image).
local geo = {}
function Render.geometry(d)
    local g = geo[d.id]
    if not g then g = {}; geo[d.id] = g end
    local pose = DBL.World.pose(d)
    local hx, hy = heading(d)
    g.anim, g.frame, g.n, g.key, g.progress = pose.anim, pose.frame, pose.n or 1, pose.key, pose.progress
    g.hx, g.hy = hx, hy
    local M = modelOf(d)
    local k = Robes.scale(d)
    g.scale = k
    local pts = M and M.points and pose.key and M.points[pose.key]
    local sd0 = pts and pts.saddle
    g.pts = pts
    if not sd0 then
        g.ox, g.oy, g.oz = d.x, d.y, d.z
        g.sx, g.sy, g.sz = d.x, d.y, d.z
        return g
    end
    local sd = { x = sd0.x * k, y = sd0.y * k, z = sd0.z * k }     -- points × échelle de la forme
    local rx, ry, rz
    if TRACKED[pose.anim] then
        rx, ry, rz = sd.x, sd.y, sd.z
    else
        local ref = refOf(pose.anim, M, d)
        rx, ry, rz = ref.x * k, ref.y * k, ref.z * k
        if ANCHORED[pose.anim] then rz = DBL.saddleLevels(d) end
    end
    -- avant = (hx, hy), gauche = (hy, -hx)
    g.ox = d.x - (hx * rx + hy * ry)
    g.oy = d.y - (hy * rx - hx * ry)
    g.oz = d.z - rz
    g.sx = g.ox + hx * sd.x + hy * sd.y
    g.sy = g.oy + hy * sd.x - hx * sd.y
    g.sz = g.oz + sd.z
    return g
end

-- Selle de l'image affichée, dans le monde (x, y en cases, z en étages) : là où s'assoit le cavalier (+ la hauteur
-- du cavalier de la forme, 0 aujourd'hui).
function Render.saddleWorld(d)
    local g = Render.geometry(d)
    return { x = g.sx, y = g.sy, z = g.sz + Robes.riderLift(d) }
end

-- Siège du passager de l'image affichée, dans le monde, pour une forme qui a un point « passenger » par image
-- (0.4.3 : massif, elance, belier ; assis sur le dos, pas à la hauteur de la selle) ; nil sinon (forme actuelle :
-- DBL_Ride.lua recule la selle).
function Render.passengerWorld(d)
    local g = Render.geometry(d)
    local p0 = g.pts and g.pts.passenger
    if not p0 then return nil end
    local k = g.scale or 1.0
    local p = { x = p0.x * k, y = p0.y * k, z = p0.z * k }
    return { x = g.ox + g.hx * p.x + g.hy * p.y, y = g.oy + g.hy * p.x - g.hx * p.y, z = g.oz + p.z + Robes.riderLift(d) }
end

-- Gueule de l'image affichée, dans le monde (x, y en cases, z en étages) : d'où part le feu.
function Render.mouthWorld(d)
    local g = Render.geometry(d)
    local m0 = g.pts and g.pts.mouth
    if not m0 then
        return { x = d.x + g.hx * 3.0, y = d.y + g.hy * 3.0, z = d.z }
    end
    local k = g.scale or 1.0
    local m = { x = m0.x * k, y = m0.y * k, z = m0.z * k }
    return { x = g.ox + g.hx * m.x + g.hy * m.y, y = g.oy + g.hy * m.x - g.hx * m.y, z = g.oz + m.z }
end

-- Angle donné à Render3DItem : MODEL.yawOffsetDeg + MODEL.yawSign * cap (en degrés), ramené dans [0, 360)
-- (un angle négatif ferait passer le jeu par une image en cache au lieu du dessin 3D direct).
function Render.rotation(d)
    local M = modelOf(d) or {}
    local hx, hy = heading(d)
    local r = (M.yawOffsetDeg or 0) + (M.yawSign or 1) * math.deg(math.atan2(hy, hx))
    r = DBL.wrap(r, 360)              -- (« % » du jeu garde le signe : DBL.wrap, DBL_Core.lua)
    if r >= 360 then r = 0 end        -- (un cap de -1e-14 degré donne 360 après l'arrondi)
    return r
end

-- Souffle de feu : dessiné par DBL_Fire.lua (compatibilité avec les appels de la v0.1).
function Render.breath(...)
    if DBL.Fire and DBL.Fire.breath then
        return DBL.Fire.breath(...)
    end
end

-- ---------------------------------------------------------------- écran
-- Pixels d'écran par mètre au zoom actuel, mesurés autour du joueur.
local function screenScale(player)
    local px, py = player:getX(), player:getY()
    local ppm = (isoToScreenX(0, px + 1, py, 0) - isoToScreenX(0, px, py, 0)) / SQ2
    if not ppm or ppm <= 0 then return nil end
    if not Render.calibrated then
        Render.calibrated = true
        local mpl = (isoToScreenY(0, px, py, 0) - isoToScreenY(0, px, py, 1)) / (COS30 * ppm)
        if mpl > 1.0 and mpl < 5.0 then DBL.metersPerLevel = mpl end
        DBL.log(string.format("screen: %.1f px per meter at this zoom, one level = %.2f m (measured %.2f)",
            ppm, DBL.metersPerLevel, mpl))
    end
    return ppm
end

local function onScreen(x, y, z, r, sw, sh)
    local sx, sy = isoToScreenX(0, x, y, z), isoToScreenY(0, x, y, z)
    return sx + r > 0 and sx - r < sw and sy + r > 0 and sy - r < sh
end

local function wingspan(d)
    local M, S
    if d then M, S = modelOf(d), spritesOf(d) else M, S = model(), sprites() end
    return ((M and M.wingspan) or (S and S.wingspan) or 8.0) * (d and Robes.scale(d) or 1.0)
end

-- ---------------------------------------------------------------- 3D
-- Un exemplaire de l'objet caché de l'image key pour la robe robe (forme M, échelle scale) : son modèle est celui
-- de la robe (« <image>_<lettre> »). Un exemplaire par nom de modèle.
local items = {}
local function itemFor(key, robe, M, scale)
    robe = robe or "R"
    local name = Robes.modelName(key, robe, M)
    local it = items[name]
    if it == nil then
        local ok, res = pcall(function()
            local o = instanceItem(key)
            if o and name ~= key then o:setWorldStaticModel(name) end
            if o and scale and scale ~= 1.0 then o:setWorldScale(scale) end
            return o
        end)
        it = (ok and res) or false
        items[name] = it
        if not it then DBL.log("3D model item missing: " .. tostring(name)) end
    end
    return it or nil
end

-- Le jeu charge le modèle 3D d'un objet la première fois qu'on le dessine, en arrière-plan
-- (ModelManager.loadAdditionalModel -> FileSystem.runAsync) ; tant qu'il n'est pas prêt, Render3DItem
-- ne dessine rien. Sans préchargement, chaque image de l'animation clignoterait à sa première
-- apparition. On dessine donc toutes les images une à une, loin hors de l'écran, pendant les premières
-- secondes ; d'ici là, le dragon est dessiné en 2D.
local warm = { model = nil, done = false, list = nil, i = 0, calls = 0, untilMs = nil }
local function warmup(player, square)
    local M0 = model()
    if warm.model ~= M0 then
        warm = { model = M0, done = false, list = nil, i = 0, calls = 0, untilMs = nil }
    end
    if warm.done then return true end
    if not warm.list then
        -- toutes les images de toutes les robes (chaque robe dans sa forme)
        warm.list = {}
        local seen = {}
        for _, robe in ipairs(Robes.ORDER) do
            local sh = Robes.shapeOfRobe(robe)
            local M = sh.model()
            for _, a in pairs((M and M.anims) or {}) do
                for _, key in ipairs(a.frames or {}) do
                    local name = Robes.modelName(key, robe, M)
                    if not seen[name] then
                        seen[name] = true
                        local it = itemFor(key, robe, M, sh.scale)
                        if it then table.insert(warm.list, it) end
                    end
                end
            end
        end
        warm.startMs = getTimestampMs()
        DBL.log("3D: preloading " .. #warm.list .. " dragon model frames (all robes)")
    end
    local list = warm.list
    if #list == 0 then
        warm.done = true
        return true
    end
    local now = getTimestampMs()
    warm.untilMs = warm.untilMs or (now + WARM_MS)
    local sq = player:getCurrentSquare() or square
    if sq then
        local x, y, z = player:getX() + WARM_OFFSET, player:getY() + WARM_OFFSET, player:getZ()
        for _ = 1, math.min(WARM_PER_FRAME, #list) do
            warm.i = warm.i % #list + 1
            Render3DItem(list[warm.i], sq, x, y, z, 0)
            warm.calls = warm.calls + 1
        end
    end
    if now >= warm.untilMs and warm.calls >= #list * 3 then
        warm.done = true
        DBL.log(string.format("3D: model frames preloaded (%d draws in %.1f s)", warm.calls, (now - warm.startMs) / 1000))
    end
    return warm.done
end

-- Case qui éclaire le dragon : le sol (ou le toit) juste sous lui.
-- 0.10.21 : ou, plus haut, la case d'air de son étage quand elle existe et qu'elle est éclairée comme le sol (celle
-- du cavalier). Le jeu dessine le modèle avec l'étage de cette case : les étages au-dessus d'elle passent par-dessus.
-- Essai du 2026-12-22 (partie hébergée, montée le long de la façade nord de la tour de 29 étages, au-dessus d'un socle
-- de 3 étages) : avec la case du socle, le dragon devenait noir puis invisible de l'étage 11 à l'étage 18, le
-- dragonnier assis dans le vide ; avec la case de son étage, il se voit. Une case d'air créée par un mod n'est pas
-- toujours éclairée par le jeu (lumière 0,00 à quatre cases du cavalier, contre le socle, et le reste ; rien ne la
-- fait recalculer) : avec elle, le dragon était noir. Une case moins éclairée que le sol n'est donc pas prise.
-- 0.10.21 encore : une case que le joueur de ce jeu n'a jamais vue a une lumière de 0,00, même dehors en plein jour (le
-- toit d'un bâtiment plus haut que lui, la colonne d'air au-dessus) : un dragon d'un autre joueur ou un sauvage qui
-- passe au-dessus était dessiné tout noir sur un parc ensoleillé (partie hébergée du 2026-12-22, vu par le second
-- joueur). Le jeu remet ces cases « pas vues » à chaque image, et la lumière écrite dans leur ColorInfo ne change pas
-- le dessin du modèle. Quand rien n'est éclairé dans sa colonne, le dragon prend donc la case du joueur (la lumière
-- là où il se tient) : essayé en jeu, le dragon est éclairé et entier, même quand le joueur est plus bas que le toit.
local LIGHT_SLACK = 0.05
local LIGHT_MIN = 0.01
local function lit(sq) return sq ~= nil and sq:getLightLevel(0) >= LIGHT_MIN end
local function lightSquare(d)
    local cell = getCell()
    if not cell then return nil end
    local fx, fy = math.floor(d.x), math.floor(d.y)
    -- 0.10.19 : jusqu'au toit d'une tour (au-dessus de l'étage 7, le dragon était éclairé par une pièce de l'étage 7)
    local z = DBL.floorZ(d.x, d.y, d.z, true)
    local base = cell:getGridSquare(fx, fy, z) or (z ~= 0 and cell:getGridSquare(fx, fy, 0)) or nil
    local baseLit, own = lit(base), nil
    for lz = math.min(DBL.TOP_LEVEL, math.floor(d.z - 0.5)), z + 1, -1 do
        own = cell:getGridSquare(fx, fy, lz)
        if own then
            if lit(own) and (not baseLit or own:getLightLevel(0) >= base:getLightLevel(0) - LIGHT_SLACK) then
                return own
            end
            break
        end
    end
    if baseLit then return base end
    local player = getSpecificPlayer(0)
    local here = player and player:getCurrentSquare()
    if lit(here) then return here end
    return base or own
end
Render.lightSquare = lightSquare      -- (bancs)

-- Events.RenderOpaqueObjectsInWorld (playerIndex, x, y, z, case) : une fois par image et par joueur,
-- pendant le dessin du monde.
function Render.drawWorld(playerIndex, x, y, z, square)
    if playerIndex ~= 0 then return end
    local core = getCore()
    if not (core and core:isOption3DGroundItem()) then return end
    local M = model()
    if not (M and M.anims and M.points) then
        logOnce("nomodel", "3D: no model data (DBL_ModelData.lua), drawing 2D images")
        return
    end
    local player = getSpecificPlayer(0)
    if not player then return end
    if not warmup(player, square) then return end
    local ppm = screenScale(player)
    if not ppm then return end
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    local now = getTimestampMs()
    for _, d in ipairs(DBL.viewDragons()) do
        local drawn = false
        if d.state ~= "away" then
            local g = Render.geometry(d)
            local margin = wingspan(d) * ppm * 1.5
            local item = g.key and itemFor(g.key, Robes.of(d), modelOf(d), Robes.scale(d))
            if item and onScreen(g.ox, g.oy, g.oz, margin, sw, sh) then
                local sq = lightSquare(d)
                if sq then
                    Render3DItem(item, sq, g.ox, g.oy, g.oz, Render.rotation(d))
                    drawn = true
                end
            end
        end
        -- pas dessiné en 3D à cette image : OnPreUIDraw le dessinera en 2D
        Render.drawn3D[d.id] = drawn and now or nil
    end
end

-- ---------------------------------------------------------------- 2D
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

-- Le 2D est dessiné après le monde, donc sans la nuit ni le brouillard du jeu : on l'assombrit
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
Render.weather = weather

-- Images 2D de l'animation 3D choisie : nom, liste des images (ou nil). S : les images de la forme du dragon.
local function spriteFrames(anim, S)
    S = S or sprites()
    if not (S and S.anims) then return nil end
    local name = SPRITE_ANIM[anim] or "fly"
    if S.anims[name] and #S.anims[name] > 0 then return name, S.anims[name] end
    if S.anims.fly and #S.anims.fly > 0 then return "fly", S.anims.fly end
    return nil
end

local function draw2D(d, g, scale, light, alpha, sw, sh)
    local S = spritesOf(d)
    local name, frames = spriteFrames(g.anim, S)
    if not frames then
        logOnce("nosprites", "2D: no sprite data (DBL_SpriteData.lua)")
        return
    end
    local n2 = #frames
    local i
    if g.progress then
        i = math.floor(g.progress * (n2 - 1) + 0.5) + 1
    else
        i = math.floor(((g.frame or 1) - 0.5) / math.max(1, g.n or 1) * n2) + 1   -- image la plus proche
    end
    i = math.max(1, math.min(n2, i))
    local dir = DBL.dirIndex(g.hx, g.hy)
    local info = frames[i] and frames[i][dir]
    local t = info and tex(((S and S.folder) or "") .. "DBL_" .. name .. "_" .. i .. "_" .. dir)   -- (dossier de la forme)
    if not t then return end
    -- le point d'ancrage de l'image est la selle : on le pose sur la selle de l'image 3D (là où est le cavalier)
    local sx, sy = isoToScreenX(0, g.sx, g.sy, g.sz), isoToScreenY(0, g.sx, g.sy, g.sz)
    local w, h = info.w * scale, info.h * scale
    local left, top = sx - info.ax * scale, sy - info.ay * scale
    if left < sw and top < sh and left + w > 0 and top + h > 0 then
        drawTex(t, left, top, w, h, alpha, light)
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

-- Events.OnPreUIDraw : ombres, puis dragons en 2D (ceux qui n'ont pas été dessinés en 3D).
function Render.draw()
    local player = getSpecificPlayer(0)
    if not player then return end
    local list = {}
    for _, d in ipairs(DBL.viewDragons()) do
        if d.state ~= "away" then table.insert(list, d) end
    end
    if #list == 0 then return end
    local ppm = screenScale(player)
    if not ppm then return end
    local core = getCore()
    local sw, sh = core:getScreenWidth(), core:getScreenHeight()
    local light, fogAlpha = weather()

    -- ombres au sol : seulement en vol à plus d'un étage du sol (dessinées par-dessus tout, donc jamais
    -- sous un dragon posé), de plus en plus visibles en montant, puis de plus en plus pâles très haut
    local shadow = tex("DBL_Shadow")
    if shadow then
        for _, d in ipairs(list) do
            -- 0.10.19 : sur le toit d'une tour (au-dessus de l'étage 7, l'ombre tombait à l'étage 7, sur la façade)
            local g = DBL.floorZ(d.x, d.y, d.z, true)
            local h = d.z - DBL.saddleLevels(d) - g
            local span = wingspan(d)
            local fade = math.max(0, math.min(1, h - 1.0))
            if fade > 0 then
                local a = 0.45 * fade * math.max(0.2, 1 - h / 9) * fogAlpha * light
                local w = span * 0.7 * ppm
                local sx, sy = isoToScreenX(0, d.x, d.y, g), isoToScreenY(0, d.x, d.y, g)
                if sx + w > 0 and sx - w < sw and sy + w > 0 and sy - w < sh then
                    drawTex(shadow, sx - w / 2, sy - w / 4, w, w / 2, a)
                end
            end
        end
    end

    -- dragons en 2D : option 3D décochée, modèle absent ou pas encore chargé, dragon pas dessiné en 3D
    local now = getTimestampMs()
    local use3D = core:isOption3DGroundItem()
    depthSort(list)
    for _, d in ipairs(list) do
        local t3 = use3D and Render.drawn3D[d.id]
        if not (t3 and now - t3 < RECENT_MS) then
            local S = spritesOf(d)
            local scale = ppm / ((S and S.pxPerMeter) or 48) * Robes.scale(d)
            draw2D(d, Render.geometry(d), scale, light, fogAlpha, sw, sh)
        end
    end
end

-- (0.6 : dessins protégés ; une erreur à chaque image empêchait aussi le dessin du feu, sans trace sans -debug)
local function onPreUIDraw()
    local ok, err = pcall(Render.draw)
    if not ok then DBL.logError("render2d", "render error: " .. tostring(err)) end
    -- le feu se dessine après le dragon
    if DBL.Fire and DBL.Fire.draw then DBL.Fire.draw() end
end

local function onRenderWorld(...)
    local ok, err = pcall(Render.drawWorld, ...)
    if not ok then DBL.logError("render3d", "3D render error: " .. tostring(err)) end
end

Events.RenderOpaqueObjectsInWorld.Add(onRenderWorld)
Events.OnPreUIDraw.Add(onPreUIDraw)
