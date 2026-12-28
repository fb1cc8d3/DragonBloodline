-- Dragon Bloodline : les moodles du dragon (jauges C, choisies par le joueur) — une colonne d'icônes à gauche de
-- celles du cavalier, avec le nom du dragon au-dessus, une bulle d'aide au survol (et 4 s d'office quand un moodle
-- apparaît ou empire, utile à la manette). Spécification : dragon_ui/INTEGRATION.md § 3 ; icônes : style 3
-- « Écailles » (media/ui/DragonBloodline/Moodles/<taille>/, 3 couches comme les moodles du jeu : un fond blanc
-- teinté par l'état, un cadre, un motif).
--
-- Les moodles du jeu sont dessinés en Java (MoodlesUI) et rien en Lua ne règle le niveau d'un moodle : d'où cet
-- élément d'interface, sans fond, **de la taille de la colonne seulement** : il se place autour de ses icônes à chaque
-- image, et se range hors de l'écran (1 × 1) quand il n'a rien à montrer. En 0.5.0 il couvrait tout l'écran du joueur :
-- le jeu donne un clic d'abord à l'élément sous la souris (UIManager.updateMouseButtons → isOverElement →
-- onConsumeMouseButtonDown), si bien que le clic gauche dans le monde ne marchait plus (test en jeu du 2026-11-29). La
-- bulle d'aide et le nom sont dessinés hors de ce cadre (rien ne coupe le dessin), le survol est calculé à la main
-- (getMouseX / getMouseY). Quand il se montre : en
-- selle (cavalier) ; à pied, seulement si un moodle est grave (rouge) ou si le dragon s'est enfui au nid ; jamais pour
-- un passager. Les données viennent de Dragon.sheetData (moodles, dans un ordre fixe : on apprend leur place).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.Moodles = DBL.Moodles or {}
local M = DBL.Moodles
local Dragon = DBL.Dragon
local Skill = DBL.Skill

M.SIZES = { 32, 48, 64, 80, 96, 128 }       -- option du jeu « taille des moodles » 1 à 6 (7 : selon la police)
M.DIRS = { 32, 48, 64, 96, 128 }            -- tailles des icônes du mod
M.TONES = {                                 -- fonds teintés (styles 1 et 3 ; à revoir après une capture en jeu)
    neutral = { 0.33, 0.31, 0.30 }, good = { 0.36, 0.59, 0.23 }, bad1 = { 0.83, 0.67, 0.20 },
    bad2 = { 0.78, 0.51, 0.11 }, bad3 = { 0.75, 0.26, 0.13 }, bad4 = { 0.51, 0.09, 0.08 },
}
M.HEAD = { R = { 0.61, 0.27, 0.17 }, N = { 0.27, 0.25, 0.24 }, G = { 0.38, 0.42, 0.48 }, P = { 0.70, 0.67, 0.61 } }
M.RANK = { neutral = 0, good = 0, bad1 = 1, bad2 = 2, bad3 = 3, bad4 = 4 }
M.TEX = { head = "tete", stamina = "endurance", hunger = "faim", hurt = "blesse", nervous = "nerveux",
          too_nervous = "trop_nerveux", fled = "nid", bond = "lien" }
M.SHAKE_MS, M.ARROW_MS, M.BUBBLE_MS = 1000, 3000, 4000
M.TIP_CHARS = 28                            -- bulle : lignes de 28 caractères environ
-- Cadre de l'élément : flèche à gauche, onglet des charges à droite (il dépasse de 10 px). 0.10.19 : 12 à droite, pas
-- 44 : le cadre couvrait 32 px de la colonne des moodles du personnage (relecture du 2026-12-22).
M.PAD_LEFT, M.PAD_RIGHT = 16, 12
-- 0.10.19 : la fiche du dragon (Dragon.sheetData : 0,14 ms mesurées en jeu le 2026-12-22) refaite au plus toutes les
-- 250 ms, pas à chaque image (même colonne cachée, toute la partie).
M.CACHE_MS = 250
M.HIDDEN_X, M.HIDDEN_Y = -10, -10           -- cadre rangé hors de l'écran quand la colonne est cachée

-- 0.10.32 : les couleurs « bon » et « mauvais » des options d'accessibilité du jeu (daltoniens). Aux couleurs d'origine, nos
-- fonds gardent leurs teintes ; changées, ils les suivent, du gris vers la couleur choisie, un quart par degré comme ceux du
-- jeu. M.chosen rend la couleur choisie, ou nil à l'origine.
M.GAME = { good = { 0, 1, 0 }, bad = { 1, 0, 0 } }
M.ARROW = { 0.9, 0.24, 0.16 }
function M.chosen(kind)
    local core = getCore()
    local c = kind == "good" and core:getGoodHighlitedColor() or core:getBadHighlitedColor()
    local r, g, b, o = c:getR(), c:getG(), c:getB(), M.GAME[kind]
    if math.abs(r - o[1]) + math.abs(g - o[2]) + math.abs(b - o[3]) < 0.05 then return nil end
    return { r, g, b }
end
function M.tone(name)
    local base = M.TONES[name] or M.TONES.neutral
    if base == M.TONES.neutral then return base end
    local c = M.chosen(name == "good" and "good" or "bad")
    if not c then return base end
    local n, k = M.TONES.neutral, name == "good" and 0.5 or M.RANK[name] / 4
    return { n[1] + (c[1] - n[1]) * k, n[2] + (c[2] - n[2]) * k, n[3] + (c[3] - n[3]) * k }
end

-- ---------------------------------------------------------------- logique (testée par les bancs)
-- Taille des moodles du jeu : l'option 1 à 6, ou selon la police (7 ; hypothèse à vérifier en jeu).
function M.moodleSize(option, fontH)
    if type(option) == "number" and option >= 1 and option <= 6 then return M.SIZES[math.floor(option)] end
    fontH = fontH or 19
    if fontH <= 16 then return 32 end
    if fontH <= 19 then return 48 end
    if fontH <= 26 then return 64 end
    if fontH <= 33 then return 80 end
    return 96
end

-- Dossier d'icônes pour cette taille : la taille exacte, sinon la suivante (80 → 96, réduite au dessin).
function M.texDir(ms)
    for _, s in ipairs(M.DIRS) do if s >= ms then return s end end
    return M.DIRS[#M.DIRS]
end

-- Chemin de la texture d'un moodle (couche « motif »), du fond et du cadre.
function M.texPath(dir, id, robe)
    local base = "media/ui/DragonBloodline/Moodles/" .. tostring(dir) .. "/"
    if id == "head" then return base .. "DBL_Moodle_tete_" .. (robe or "R") .. ".png" end
    return base .. "DBL_Moodle_" .. (M.TEX[id] or id) .. ".png"
end
function M.layerPath(dir, layer) return "media/ui/DragonBloodline/Moodles/" .. tostring(dir) .. "/DBL_Moodle" .. layer .. ".png" end

-- Les moodles à montrer, ou nil (colonne cachée). mounted : ce joueur est le cavalier ; passenger : passager.
function M.visible(data, mounted, passenger)
    if passenger or type(data) ~= "table" or data.foreign or type(data.moodles) ~= "table" then return nil end
    if mounted then return data.moodles end
    for _, m in ipairs(data.moodles) do
        if m.id == "fled" or (M.RANK[m.tone] or 0) >= 3 then return data.moodles end
    end
    return nil
end

-- Suit les moodles d'une image à l'autre : un moodle qui apparaît ou empire tremble 1 s, a une flèche 3 s et sa bulle
-- 4 s. state : table gardée par l'élément ; renvoie la liste des ids qui viennent d'apparaître ou d'empirer.
function M.track(state, list, nowMs)
    state.prev = state.prev or {}
    state.fx = state.fx or {}
    local seen, news = {}, {}
    for _, m in ipairs(list or {}) do
        seen[m.id] = true
        local before = state.prev[m.id]
        local r = M.RANK[m.tone] or 0
        if m.id ~= "head" and (before == nil or r > before) and r >= 1 then
            state.fx[m.id] = { shakeUntil = nowMs + M.SHAKE_MS, arrowUntil = nowMs + M.ARROW_MS, bubbleUntil = nowMs + M.BUBBLE_MS }
            table.insert(news, m.id)
        end
        state.prev[m.id] = r
    end
    for id in pairs(state.prev) do
        if not seen[id] then state.prev[id] = nil; state.fx[id] = nil end
    end
    return news
end

-- Le texte d'une bulle : titre (avant le premier « / ») et lignes de description d'environ 28 caractères.
function M.splitTip(text)
    text = tostring(text or "")
    local title, desc = text, ""
    local a = string.find(text, " / ", 1, true)
    if a then title, desc = string.sub(text, 1, a - 1), string.sub(text, a + 3) end
    local lines, cur = {}, ""
    for w in string.gmatch(desc, "%S+") do
        if cur ~= "" and #cur + 1 + #w > M.TIP_CHARS then
            table.insert(lines, cur)
            cur = w
        else
            cur = (cur == "") and w or (cur .. " " .. w)
        end
    end
    if cur ~= "" then table.insert(lines, cur) end
    return title, lines
end

-- Le texte traduit d'une bulle (avec ses arguments, seulement ceux qu'il a : pas de nil passé au jeu).
function M.tipText(m)
    local a = m.args or {}
    if a[2] ~= nil then return getText(m.tip, a[1], a[2]) end
    if a[1] ~= nil then return getText(m.tip, a[1]) end
    return getText(m.tip)
end

-- ---------------------------------------------------------------- l'élément d'interface
local function fontH()
    local ok, h = pcall(function() return getTextManager():getFontHeight(UIFont.Small) end)
    if ok and type(h) == "number" and h > 0 then return h end
    return 19
end

local function elementClass()
    if M.Element then return M.Element end
    if not ISUIElement then return nil end
    local E = ISUIElement:derive("DBLDragonMoodles")

    function E:instantiate()
        ISUIElement.instantiate(self)
        if self.javaObject and self.javaObject.setConsumeMouseEvents then self.javaObject:setConsumeMouseEvents(false) end
    end

    -- Ce que la colonne montre maintenant (données, liste, cavalier), ou nil. La fiche du dragon est gardée M.CACHE_MS
    -- (0.10.19) ; le reste (joueur, métier, montée) est relu à chaque image.
    function E:current()
        local p = getSpecificPlayer(self.pn)
        if not p or p:isDead() then return nil end
        -- (0.6) le premier joueur seulement (Dragon.mine est le dragon du joueur 0), et un dragonnier : en solo, un
        -- nouveau personnage sans le métier voyait sinon les moodles du dragon de l'ancien (même compte « sp »)
        if self.pn ~= 0 or not DBL.isRider(p) then return nil end
        local Ride = DBL.Ride
        local passenger = Ride and Ride.passengerOf ~= nil and self.pn == 0
        local d = Dragon.mine and Dragon.mine()
        if type(d) ~= "table" then return nil end
        local view = DBL.viewDragon(d.id)
        local info = view and Dragon.info(view) or d
        local now = DBL.ms()
        local c = self.cache
        local data
        if c and c.id == d.id and now >= c.at and now - c.at < M.CACHE_MS then
            data = c.data
        else
            data = Dragon.sheetData(info, Skill.tier(p))
            self.cache = { id = d.id, at = now, data = data }
        end
        local mounted = Ride and Ride.dragonId ~= nil and Ride.dragonId == d.id and self.pn == 0
        return data, M.visible(data, mounted, passenger), info, p
    end

    function E:render()
        local ok, err = pcall(self.draw, self)
        if not ok then DBL.logError("moodleserr", "dragon moodles: " .. tostring(err)) end
    end

    -- Cadre de l'élément : autour de la colonne (x, y, largeur, hauteur, en coordonnées de l'écran), ou rangé hors de
    -- l'écran. Les dessins se font ensuite par rapport à ce cadre (ox, oy).
    function E:place(x, y, w, h)
        x, y, w, h = math.floor(x), math.floor(y), math.max(1, math.floor(w)), math.max(1, math.floor(h))
        if self.x ~= x then self:setX(x) end
        if self.y ~= y then self:setY(y) end
        if self.width ~= w then self:setWidth(w) end
        if self.height ~= h then self:setHeight(h) end
        return self:getAbsoluteX(), self:getAbsoluteY()
    end
    function E:hide() self:place(M.HIDDEN_X, M.HIDDEN_Y, 1, 1) end

    function E:draw()
        local data, list, info = self:current()
        local now = DBL.ms()
        if not list then
            if self.state then self.state.prev = {} end
            self:hide()
            return
        end
        self.state = self.state or {}
        M.track(self.state, list, now)
        local fh = fontH()
        local okS, opt = pcall(function() return getCore():getOptionMoodleSize() end)
        local ms = M.moodleSize(okS and opt or 7, fh)
        local dir = M.texDir(ms)
        -- position : 12 px à gauche de la colonne du cavalier (à défaut, en haut à droite de son écran)
        local colX, topY
        local okU, mu = pcall(function() return UIManager.getMoodleUI(self.pn) end)
        if okU and mu and mu:isVisible() then
            colX, topY = mu:getAbsoluteX() - 12 - ms, mu:getAbsoluteY()
        else
            colX = getPlayerScreenLeft(self.pn) + getPlayerScreenWidth(self.pn) - 20 - ms - 12 - ms
            topY = getPlayerScreenTop(self.pn) + 100
        end
        local step = ms + math.floor(ms / 8)
        -- le cadre : la colonne, sa flèche à gauche, l'onglet des charges à droite, le nom au-dessus
        local ox, oy = self:place(colX - M.PAD_LEFT, topY - fh - 3, ms + M.PAD_LEFT + M.PAD_RIGHT, #list * step + fh + 3)
        -- le nom du dragon au-dessus, parchemin avec une ombre
        if data.name then
            local tm = getTextManager()
            tm:DrawStringCentre(UIFont.Small, colX + ms / 2 + 1, topY - fh - 2, data.name, 0, 0, 0, 0.8)
            tm:DrawStringCentre(UIFont.Small, colX + ms / 2, topY - fh - 3, data.name, 1, 0.92, 0.75, 0.9)
        end
        local mx, my = getMouseX(), getMouseY()
        local hover, tip = nil, nil
        for k, m in ipairs(list) do
            local y = topY + (k - 1) * step
            local fx = self.state.fx[m.id]
            local x = colX
            if fx and now < fx.shakeUntil then
                local t = 1 - (fx.shakeUntil - now) / M.SHAKE_MS
                x = x + math.sin(t * 30) * 3 * (1 - t)
            end
            local a = 1
            if (M.RANK[m.tone] or 0) >= 3 then a = 0.875 + 0.125 * math.sin(now / 1000 * 2 * math.pi) end
            local col = M.tone(m.tone)
            if m.id == "head" then col = M.HEAD[DBL.Robes.of(info)] or col end
            local fond, cadre = getTexture(M.layerPath(dir, "Fond")), getTexture(M.layerPath(dir, "Cadre"))
            local motif = getTexture(M.texPath(dir, m.id, DBL.Robes.of(info)))
            if fond then self:drawTextureScaled(fond, x - ox, y - oy, ms, ms, a, col[1], col[2], col[3]) end
            if cadre then self:drawTextureScaled(cadre, x - ox, y - oy, ms, ms, a, 1, 1, 1) end
            if motif then self:drawTextureScaled(motif, x - ox, y - oy, ms, ms, a, 1, 1, 1) end
            -- onglet des charges sur la tête
            if m.id == "head" and data.breath then
                local br = data.breath
                local txt = tostring(br.n or 0) .. "/" .. tostring(br.max or 0)
                local tw = getTextManager():MeasureStringX(UIFont.Small, txt) + 8
                -- 0.10.32 : au-dessus du moodle suivant (ms / 8 plus bas), qui rognait l'onglet en grande police
                local tx, ty = colX + ms - tw + 10, y + ms - math.max(14, fh - math.floor(ms / 8))
                self:drawRect(tx - ox, ty - oy, tw, fh, 0.8, 0, 0, 0)
                self:drawRectBorder(tx - ox, ty - oy, tw, fh, 1, 0.4, 0.4, 0.4)
                local grey = br.blocked or not br.on
                self:drawText(txt, tx + 4 - ox, ty - oy, grey and 0.6 or 1, grey and 0.6 or 1, grey and 0.6 or 1, 1, UIFont.Small)
            end
            -- flèche rouge : il vient d'apparaître ou d'empirer
            if fx and now < fx.arrowUntil then
                local c = M.chosen("bad") or M.ARROW
                self:drawRect(colX - 14 - ox, y + ms / 2 - 2 - oy, 10, 5, 1, c[1], c[2], c[3])
            end
            if mx >= colX and mx < colX + ms and my >= y and my < y + ms then hover = m end
            if fx and now < fx.bubbleUntil and not tip then tip = { m = m, y = y } end
        end
        if hover then
            for k, m in ipairs(list) do if m == hover then tip = { m = m, y = topY + (k - 1) * step } end end
        end
        if tip then self:bubble(tip.m, colX - ox, tip.y - oy, fh) end
    end

    -- La bulle : titre blanc, description grise ; bord droit 24 px à gauche de la colonne (colX, y : dans le cadre).
    function E:bubble(m, colX, y, fh)
        local title, lines = M.splitTip(M.tipText(m))
        local tm = getTextManager()
        local w = tm:MeasureStringX(UIFont.Small, title)
        for _, l in ipairs(lines) do w = math.max(w, tm:MeasureStringX(UIFont.Small, l)) end
        w = w + 16
        local h = (#lines + 1) * fh + 10
        local bx, by = colX - 24 - w, y + 4
        self:drawRect(bx, by, w, h, 0.75, 0, 0, 0)
        self:drawText(title, bx + 8, by + 5, 1, 1, 1, 1, UIFont.Small)
        for k, l in ipairs(lines) do self:drawText(l, bx + 8, by + 5 + k * fh, 0.8, 0.8, 0.8, 1, UIFont.Small) end
    end

    function E:new(pn)
        local o = ISUIElement.new(self, M.HIDDEN_X, M.HIDDEN_Y, 1, 1)       -- rangé hors de l'écran (voir l'en-tête)
        o.pn = pn
        o.anchorLeft, o.anchorTop = true, true
        return o
    end

    M.Element = E
    return E
end

M.elements = M.elements or {}

function M.create(pn)
    local E = elementClass()
    if not E then return nil end
    if M.elements[pn] then M.elements[pn]:removeFromUIManager() end
    local e = E:new(pn)
    e:initialise()
    e:instantiate()
    e:addToUIManager()
    e:setAlwaysOnTop(false)
    M.elements[pn] = e
    return e
end

function M.remove(pn)
    if M.elements[pn] then
        M.elements[pn]:removeFromUIManager()
        M.elements[pn] = nil
    end
end

Events.OnCreatePlayer.Add(function(pn, player)
    local ok, err = pcall(M.create, pn)
    if not ok then DBL.logError("moodlesinit", "dragon moodles: " .. tostring(err)) end
end)
Events.OnPlayerDeath.Add(function(player)
    local ok, pn = pcall(function() return player:getPlayerNum() end)
    if ok then M.remove(pn) end
end)
