-- Dragon Bloodline : s'occuper de son dragon (0.5) — menu clic droit, actions chronométrées, fiche du dragon.
--
-- Comme le menu des animaux du jeu (ISAnimalContextMenu, recherche 08 § 5.4) : clic droit près de son dragon >
-- un sous-menu au nom du dragon : Info (la fiche), Caresser, Nourrir > les viandes de l'inventaire, Renommer. Une
-- entrée impossible est grisée avec la raison (trop loin, il vole, pas de viande, il n'a pas faim, déjà caressé).
-- Caresser et nourrir sont des actions chronométrées de ce jeu (≈ 3 s, comme ISFeedAnimalFromHand) ; à la fin, la
-- demande part au serveur (« pet », « feed ») qui vérifie tout, retire la viande et applique lien, faim, humeur et
-- XP (DBL_Server.lua). Ces actions n'ont pas de « complete » : le jeu ne les rejoue pas sur le serveur (40 actions
-- du jeu font de même, par exemple ISPlantInfoAction) ; c'est notre message qui porte la demande.
--
-- 0.9.0 : « Soigner » > les onguents du Creux de l'inventaire, et « Faire cuire du coke » (8 charbons de bois → 4 cokes,
-- une charge de souffle) : mêmes actions de 3 s, demandes « heal » et « coke » (DBL_Server.lua ; valeurs : DBL_Crafts.lua).
--
-- La fiche : la fiche B choisie par le joueur (comme ISAnimalUI, avec des barres) ; ses données viennent de
-- Dragon.sheetData (DBL_Dragon.lua). Les moodles du dragon (jauges C) sont dans DBL_Moodles.lua.

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Needs"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Robes"
require "DragonBloodline/DBL_Crafts"

local DBL = DragonBloodline
DBL.Care = DBL.Care or {}
local Care = DBL.Care
local Dragon = DBL.Dragon
local Needs = DBL.Needs
local Skill = DBL.Skill
local Crafts = DBL.Crafts

Care.ACTION_TIME = 150          -- durée des actions (comme ISFeedAnimalFromHand : 150, ≈ 3 s)

-- ---------------------------------------------------------------- actions chronométrées
local function dragonNear(id)
    return DBL.viewDragon(id)
end

local function actionClass()
    if Care.Action then return Care.Action end
    if not ISBaseTimedAction then return nil end
    local A = ISBaseTimedAction:derive("DBLCareAction")

    function A:isValid()
        local d = dragonNear(self.dragonId)
        if not d or d.state ~= "landed" then return false end
        if DBL.dist2(self.character:getX(), self.character:getY(), d.x, d.y) > Needs.CARE_DIST + 0.5 then return false end
        if self.item and not self.character:getInventory():contains(self.item, true) then return false end
        return true
    end

    function A:waitToStart()
        local d = dragonNear(self.dragonId)
        if d then self.character:faceLocation(d.x, d.y) end
        return self.character:shouldBeTurning()
    end

    function A:update()
        local d = dragonNear(self.dragonId)
        if d then self.character:faceLocation(d.x, d.y) end
    end

    function A:start()
        self:setActionAnim("Loot")
        if self.item then self:setOverrideHandModels(self.item, nil) end
        -- (0.10.35) le bruit du jeu quand on nourrit une bête à la main (ISFeedAnimalFromHand), entendu aussi autour
        if self.kind == "feed" then self.sound = self.character:playSound("GiveFoodAnimal") end
    end

    function A:stopSound()
        local s = self.sound
        self.sound = nil
        if s and self.character:getEmitter():isPlaying(s) then self.character:getEmitter():stopOrTriggerSound(s) end
    end

    function A:stop()
        self:stopSound()
        ISBaseTimedAction.stop(self)
    end

    function A:perform()
        self:stopSound()
        if self.kind == "pet" then
            DBL.toServer("pet", { i = self.dragonId })
        elseif self.kind == "feed" and self.item then
            DBL.toServer("feed", { i = self.dragonId, it = self.item:getID() })
        elseif self.kind == "heal" and self.item then
            DBL.toServer("heal", { i = self.dragonId, it = self.item:getID() })
        elseif self.kind == "coke" then
            DBL.toServer("coke", { i = self.dragonId })
        end
        ISBaseTimedAction.perform(self)
    end

    function A:new(character, d, kind, item)
        local o = ISBaseTimedAction.new(self, character)
        o.dragonId = d.id
        o.kind = kind
        o.item = item
        o.maxTime = Care.ACTION_TIME
        o.stopOnWalk = true
        o.stopOnRun = true
        return o
    end

    Care.Action = A
    return A
end

function Care.pet(player, id)
    local d = DBL.viewDragon(id)
    local A = actionClass()
    if not d or not A then return end
    ISTimedActionQueue.add(A:new(player, d, "pet", nil))
end

function Care.feed(player, id, item)
    local d = DBL.viewDragon(id)
    local A = actionClass()
    if not d or not A or not item then return end
    ISTimedActionQueue.add(A:new(player, d, "feed", item))
end

-- (0.9.0) soigner avec un onguent du Creux ; faire cuire du coke (le serveur prend lui-même les charbons)
function Care.heal(player, id, item)
    local d = DBL.viewDragon(id)
    local A = actionClass()
    if not d or not A or not item then return end
    ISTimedActionQueue.add(A:new(player, d, "heal", item))
end

function Care.coke(player, id)
    local d = DBL.viewDragon(id)
    local A = actionClass()
    if not d or not A then return end
    ISTimedActionQueue.add(A:new(player, d, "coke", nil))
end

-- ---------------------------------------------------------------- fiche du dragon (fiche B, choisie par le joueur)
-- Comme la fiche des animaux du jeu (ISAnimalUI) avec les barres du poulailler (ISHutchUI) : l'image du dragon à
-- gauche, son nom souligné, puis des lignes « étiquette : valeur » (Robe, Forme), des barres (Lien, Satiété, Santé,
-- Calme, Endurance), les cases du souffle, le niveau du cavalier, le caractère (niveau 5), l'état en rouge ; boutons
-- Renommer et Nourrir. Mesures et couleurs du jeu : dragon_ui/INTEGRATION.md § 1-2. Tout vient de Dragon.sheetData
-- (aucun seuil calculé ici) ; les tailles suivent la police (FONT_HGT_SMALL / FONT_HGT_MEDIUM).
Care.AV_W, Care.AV_H = 220, 140             -- avatar (taille fixe, comme la maquette)
Care.BAR_W = 200                            -- barre : ISHutchUI PROGRESS_WIDTH (au moins : Care.barWidth)
Care.SHEET_MAX_DIST = 5                     -- comme ISAnimalUI.maxDist
Care.TONES = {                              -- couleurs des barres (ISHutchUI fgBar, fgBarOrange, fgBarRed) et du souffle
    ok = { r = 0, g = 0.6, b = 0, a = 0.7 }, warn = { r = 1, g = 0.3, b = 0, a = 0.7 }, bad = { r = 1, g = 0, b = 0, a = 0.7 },
    fire = { r = 1, g = 0.62, b = 0.12, a = 0.8 }, ash = { r = 0.45, g = 0.43, b = 0.42, a = 0.8 },
}
Care.sheets = Care.sheets or {}             -- une fiche par joueur local (écran partagé)

-- 0.10.28 : largeur des barres : celle du jeu, ou plus si un mot n'y tient pas. Les textes suivent la taille de police
-- choisie dans les options, pas les 200 pixels : en français, dès 1080p, « ce n'est pas ton dragon… » sortait du cadre
-- et le mot de la satiété passait sous le bouton Nourrir (relecture du 2026-12-28).
Care.TEXT_X = 7                             -- le texte commence à 7 pixels du bord de sa barre
function Care.barWidth(tm, texts)
    local w = Care.BAR_W
    for _, t in ipairs(texts) do w = math.max(w, tm:MeasureStringX(UIFont.Small, t) + 2 * Care.TEXT_X) end
    return w
end

local function fontH(font)
    local ok, h = pcall(function() return getTextManager():getFontHeight(font) end)
    if ok and type(h) == "number" and h > 0 then return h end
    return (font == UIFont.Medium) and 29 or 19
end

-- L'image 2D du dragon à l'arrêt pour l'avatar (celle de sa forme).
function Care.avatarPath(info)
    local sn = DBL.Robes.shapeName(info)
    if sn == "base" then return "media/textures/DragonBloodline/DBL_idle_1_0.png" end
    return "media/textures/DragonBloodline/" .. sn .. "/DBL_idle_1_0.png"
end

local function sheetClass()
    if Care.Sheet then return Care.Sheet end
    local base = ISCollapsableWindowJoypad or ISCollapsableWindow
    if not base then return nil end
    local S = base:derive("DBLDragonSheet")

    -- les données de la fiche (Dragon.sheetData), ou nil si le dragon n'est plus là
    function S:data()
        local d = DBL.viewDragon(self.dragonId)
        if not d then return nil end
        local info = Dragon.info(d) or d
        -- le dragon d'un autre (option « Nourrir le dragon d'un autre ») : seulement sa robe et sa forme, comme en
        -- multijoueur où ses besoins ne vont qu'à son dragonnier (en solo, la table du dragon les a tous)
        if not DBL.Sim.isOwner(self.player, d) then info = { id = d.id, robe = info.robe, state = d.state } end
        return Dragon.sheetData(info, Skill.tier(self.player)), d
    end

    function S:createChildren()
        base.createChildren(self)
        local fh = fontH(UIFont.Small)
        self.renameBtn = ISButton:new(0, 0, 70, fh, getText("ContextMenu_RenameBag"), self, S.onRename)
        self.feedBtn = ISButton:new(0, 0, 70, fh, getText("ContextMenu_Feed"), self, S.onFeed)
        for _, b in ipairs({ self.renameBtn, self.feedBtn }) do
            b:initialise()
            b.backgroundColor = { r = 0, g = 0, b = 0, a = 1 }
            b.borderColor = { r = 1, g = 1, b = 1, a = 0.1 }
            self:addChild(b)
        end
        if self.insertNewLineOfButtons then
            self:insertNewLineOfButtons(self.renameBtn)
            self:insertNewLineOfButtons(self.feedBtn)
        end
    end

    function S:onRename()
        if Care.onRename then Care.onRename(self.player, self.dragonId) end
    end

    -- Nourrir : un petit menu sous le bouton, une entrée par sorte de viande
    function S:onFeed()
        local d = DBL.viewDragon(self.dragonId)
        if not d then return end
        local pn = self.player:getPlayerNum()
        local menu = ISContextMenu.get(pn, self.feedBtn:getAbsoluteX(), self.feedBtn:getAbsoluteY() + self.feedBtn:getHeight())
        Care.addMeats(self.player, menu, d.id, Needs.meatsOf(self.player))
        -- (0.10.26) manette : le menu la reçoit, et la rend à la fiche (comme ISButcherHookUI du jeu)
        if getJoypadData and getJoypadData(pn) then
            menu.mouseOver = 1
            menu.origin = self
            setJoypadFocus(pn, menu)
        end
    end

    -- boutons grisés avec la même raison que le menu clic droit
    function S:updateButtons(data, d)
        local block = Care.careBlock(self.player, d)
        self.renameBtn.enable = d.state == "landed"
        self.renameBtn:setTooltip(d.state ~= "landed" and getText(block or "IGUI_DBL_CareFlying") or nil)
        local why = block
        if not why and #Needs.meatsOf(self.player) == 0 then why = "IGUI_DBL_NoMeat" end
        if not why and not data.foreign and (data.values.hunger or 0) < Needs.HUNGER_MIN_FEED then why = "IGUI_DBL_NotHungry" end
        self.feedBtn.enable = why == nil
        self.feedBtn:setTooltip(why and getText(why) or nil)
        self.renameBtn:setVisible(not data.foreign)
    end

    function S:prerender()
        local d = DBL.viewDragon(self.dragonId)
        local p = self.player
        -- 0.10.37 : en selle maintenant, pas « en selle quand la fiche s'est ouverte » : après la descente, elle restait jusqu'à 35 cases
        local far = Care.SHEET_MAX_DIST + (DBL.Ride and DBL.Ride.dragonId == self.dragonId and 30 or 0)
        if not d or not p or p:isDead() or DBL.dist2(p:getX(), p:getY(), d.x, d.y) > far then
            self:close()
            return
        end
        base.prerender(self)
        if self.isCollapsed then return end
        -- avatar : cadre gris, fond de l'avatar du jeu teinté 0,4, puis l'image du dragon à l'arrêt
        local th = self:titleBarHeight()
        local avX, avY = 25, th + 10
        self:drawRectBorder(avX - 2, avY - 2, Care.AV_W + 4, Care.AV_H + 4, 1, 0.3, 0.3, 0.3)
        local bg = getTexture("media/ui/avatarBackgroundWhite.png")
        if bg then self:drawTextureScaled(bg, avX, avY, Care.AV_W, Care.AV_H, 1, 0.4, 0.4, 0.4) end
        local info = Dragon.info(d) or d
        local tex = getTexture(Care.avatarPath(info))
        if tex then self:drawTextureScaledAspect(tex, avX + 3, avY + 3, Care.AV_W - 6, Care.AV_H - 6, 1, 1, 1, 1) end
    end

    function S:render()
        base.render(self)
        if self.isCollapsed then return end
        local data, d = self:data()
        if not data then return end
        self.lastData = data
        local tm = getTextManager()
        local fhS, fhM = fontH(UIFont.Small), fontH(UIFont.Medium)
        local th = self:titleBarHeight()
        local avX, avY = 25, th + 10
        local nx = avX + Care.AV_W + 30
        -- le nom, souligné
        -- 0.10.28 : le dragon d'un autre s'appelait « Ton dragon » (vu en jeu le 2026-12-28) ; son nom, seul son
        -- dragonnier le connaît : le même texte qu'au menu
        local name = data.foreign and getText("IGUI_DBL_OtherDragon", data.robe) or data.name or getText("IGUI_DBL_YourDragon")
        self:drawText(name, nx, avY, 1, 1, 1, 1, UIFont.Medium)
        self:drawRect(nx, avY + fhM, tm:MeasureStringX(UIFont.Medium, name) + 2, 1, 1, 0.4, 0.4, 0.4)
        -- lignes : texte (Robe, Forme), barres, souffle, cavalier, caractère, état
        local lines = {}
        local function rowOf(key) for _, r in ipairs(data.rows) do if r.key == key then return r end end end
        for _, k in ipairs({ "Robe", "Shape" }) do
            local r = rowOf(k)
            if r then table.insert(lines, { label = getText("IGUI_DBL_Bar_" .. (k == "Shape" and "Shape" or "Robe")), text = r.value }) end
        end
        for _, b in ipairs(data.bars) do table.insert(lines, { label = b.label, bar = b }) end
        if not data.foreign then
            table.insert(lines, { label = getText("IGUI_DBL_Bar_Breath"), breath = data.breath })
            table.insert(lines, { label = getText("IGUI_DBL_Bar_Rider"), text = getText("IGUI_DBL_Bar_RiderLevel", tostring(data.level)) })
            local t = rowOf("Temper")
            if t then table.insert(lines, { label = getText("IGUI_DBL_Bar_Temper"), text = t.value }) end
        end
        local state = rowOf("State")
        if state then table.insert(lines, { label = getText("IGUI_DBL_Bar_State"), text = state.value, alert = state.alert }) end
        local labelW, textW, inBars = 0, 0, {}
        for _, l in ipairs(lines) do
            labelW = math.max(labelW, tm:MeasureStringX(UIFont.Small, l.label))
            if l.bar then
                table.insert(inBars, l.bar.text)
            elseif l.breath then
                local br = l.breath
                l.text = not br.on and getText("IGUI_DBL_Bar_NoBreathYet") or br.blocked and getText("IGUI_DBL_LabelNoFire")
                    or (tostring(br.n) .. " / " .. tostring(math.max(1, br.max or 1)))
                table.insert(inBars, l.text)
            else
                textW = math.max(textW, tm:MeasureStringX(UIFont.Small, l.text))
            end
        end
        local xOff = avX + Care.AV_W + 37 + labelW
        -- (elle ne rétrécit pas tant que la fiche est ouverte : les boutons ne bougent pas à chaque mot)
        self.barW = math.max(self.barW or 0, Care.barWidth(tm, inBars))
        local barW = self.barW
        local y = avY + fhM + 10
        local satietyY = y
        for _, l in ipairs(lines) do
            self:drawTextRight(l.label, xOff, y, 1, 1, 1, 1, UIFont.Small)
            local bx = xOff + 10
            if l.bar then
                if l.bar.key == "Satiety" then satietyY = y end
                self:drawProgressBar(bx, y, barW, fhS, l.bar.frac, Care.TONES[l.bar.tone] or Care.TONES.ok)
                for _, t in ipairs(l.bar.ticks or {}) do
                    local tx = math.floor(bx + barW * t + 0.5)
                    self:drawRect(tx, y, 1, 4, 0.7, 1, 1, 1)
                    self:drawRect(tx, y + fhS - 4, 1, 4, 0.7, 1, 1, 1)
                end
                self:drawText(l.bar.text, bx + Care.TEXT_X, y, 1, 1, 1, 1, UIFont.Small)
            elseif l.breath then
                local br = l.breath
                if not br.on then
                    self:drawProgressBar(bx, y, barW, fhS, 0, Care.TONES.fire)
                    self:drawText(l.text, bx + Care.TEXT_X, y, 1, 1, 1, 0.5, UIFont.Small)
                else
                    local max = math.max(1, br.max or 1)
                    local cw = math.floor((barW - 4 * (max - 1)) / max)
                    for k = 1, max do
                        local cx = bx + (k - 1) * (cw + 4)
                        self:drawProgressBar(cx, y, cw, fhS, (k <= (br.n or 0)) and 1 or 0, br.blocked and Care.TONES.ash or Care.TONES.fire)
                    end
                    self:drawText(l.text, bx + Care.TEXT_X, y, 1, 1, 1, 1, UIFont.Small)
                end
            elseif l.alert then
                self:drawText(l.text, bx, y, 1, 0.2, 0.2, 1, UIFont.Small)
            else
                self:drawText(l.text, bx, y, 1, 1, 1, 0.5, UIFont.Small)
            end
            y = y + fhS + 4
        end
        -- boutons, à droite des barres ; la fenêtre suit son contenu (setWidth / setHeight seulement si ça change)
        local nameR = nx + tm:MeasureStringX(UIFont.Medium, name) + 2
        local bx = math.max(xOff + barW + 20, nameR + 10)
        self.renameBtn:setX(bx); self.renameBtn:setY(avY + 4)
        self.feedBtn:setX(bx); self.feedBtn:setY(satietyY)
        if d then self:updateButtons(data, d) end
        local w = math.max(680, bx + math.max(self.renameBtn:getWidth(), self.feedBtn:getWidth()) + 10, xOff + 10 + textW + 10)
        local h = math.max(avY + Care.AV_H + 30, y + 30)
        if self:getWidth() ~= w then self:setWidth(w) end
        if self:getHeight() ~= h then self:setHeight(h) end
    end

    function S:onJoypadDown(button, joypadData)
        -- B ferme toujours (0.10.26) : dès qu'un bouton était choisi à la croix, il ne fermait plus rien, et en selle la
        -- fiche gardait la manette sans fin
        if button == Joypad.BButton then
            self:close()
            return
        end
        if base.onJoypadDown then base.onJoypadDown(self, button, joypadData) end
    end

    function S:onGainJoypadFocus(joypadData)
        -- 0.10.26 : « Renommer » ou le menu « Nourrir » rend la manette à une fiche fermée entre-temps (dragon parti trop
        -- loin) : personne ne la garde, elle revient au personnage
        local pn = self.player and self.player:getPlayerNum() or 0
        if Care.sheets[pn] ~= self then
            setJoypadFocus(pn, nil)
            return
        end
        if base.onGainJoypadFocus then base.onGainJoypadFocus(self, joypadData) end
        if self.restoreJoypadFocus then self:restoreJoypadFocus() end
    end

    function S:close()
        local pn = self.player and self.player:getPlayerNum() or 0
        Care.sheets[pn] = nil
        -- manette : rendre la main (0.6). prevFocus est presque toujours nil (le menu clic droit a rendu le focus avant
        -- d'appeler l'option) : l'ancien test « prevFocus ~= nil » laissait le focus sur la fiche fermée, et tous les
        -- boutons de la manette partaient vers elle (JoyPadSetup.lua). Comme ISAnimalUI:close : setJoypadFocus.
        if getJoypadData and getJoypadData(pn) and getJoypadFocus(pn) == self then setJoypadFocus(pn, self.prevFocus) end
        base.close(self)
        self:removeFromUIManager()
    end

    function S:new(x, y, player, id)
        local o = base.new(self, x, y, 680, 500)
        o.player = player
        o.dragonId = id
        o.title = nil
        if o.setResizable then o:setResizable(false) end
        o.resizable = false
        return o
    end

    Care.Sheet = S
    return S
end

function Care.openSheet(player, id)
    local S = sheetClass()
    if not S or not player then return nil end
    local pn = player:getPlayerNum()
    if Care.sheets[pn] then Care.sheets[pn]:close() end
    local x = (getPlayerScreenLeft and getPlayerScreenLeft(pn) or 0) + 100
    local y = (getPlayerScreenTop and getPlayerScreenTop(pn) or 0) + 100
    local w = S:new(x, y, player, id)
    w:initialise()
    w:addToUIManager()
    if w.setInfo then w:setInfo(getText("IGUI_DBL_SheetInfo")) end
    Care.sheets[pn] = w
    if getJoypadData and getJoypadData(pn) then
        w.prevFocus = getJoypadFocus(pn)
        setJoypadFocus(pn, w)
    end
    Care.sheet = w
    return w
end

-- ---------------------------------------------------------------- menu clic droit
local function tooltip(option, key)
    local tip = ISWorldObjectContextMenu.addToolTip()
    tip.description = getText(key)
    option.toolTip = tip
end

local function gray(option, key)
    option.notAvailable = true
    tooltip(option, key)
end

-- (0.10.35) Une ligne par sorte de viande, favoris en dernier. Le nom est celui de l'inventaire (getName), qui dit frais, cuit ou
-- congelé : getDisplayName rend « Steak » pour tous, alors qu'un steak cuit nourrit plus.
function Care.addMeats(player, menu, id, meats)
    table.sort(meats, function(a, b) return not a:isFavorite() and b:isFavorite() end)
    local seen = {}
    for _, it in ipairs(meats) do
        local name = it:getName(player)
        if not seen[name] then
            seen[name] = true
            menu:addOption(name, player, Care.feed, id, it)
        end
    end
end

-- Sous-menu « Soigner » : les onguents de l'inventaire, grisés avec la raison (pas blessé, trop tôt, déjà calme). info :
-- ce que ce jeu sait du dragon (nil pour le dragon d'un autre : le serveur répond).
function Care.addHealMenu(player, sub, d, info, block)
    local heal = sub:addOption(getText("ContextMenu_DBL_Heal"), nil, nil)
    local salves = Crafts.salvesOf(player)
    if block then gray(heal, block)
    elseif #salves == 0 then gray(heal, "IGUI_DBL_NoSalve")
    else
        local hsub = ISContextMenu:getNew(sub)
        sub:addSubMenu(heal, hsub)
        local seen = {}
        table.sort(salves, function(a, b) return not a:isFavorite() and b:isFavorite() end)   -- (0.10.26) les favoris en dernier
        for _, it in ipairs(salves) do
            local t = it:getFullType()
            if not seen[t] then                  -- une ligne par sorte d'onguent
                seen[t] = true
                local o = hsub:addOption(it:getDisplayName(), player, Care.heal, d.id, it)
                if info then
                    local ok, why = Crafts.salveReady(info, it, DBL.hours())
                    if not ok then gray(o, why) end
                end
            end
        end
    end
    return heal
end

-- « Faire cuire du coke » : grisé sans 8 charbons, sans souffle (palier 2), option coupée, ou affamé.
function Care.addCokeMenu(player, sub, d, info, block)
    if not Crafts.cokeOn() then return nil end
    local o = sub:addOption(getText("ContextMenu_DBL_Coke", Crafts.COKE_IN, Crafts.COKE_OUT), player, Care.coke, d.id)
    if block then gray(o, block)
    elseif #Crafts.charcoalOf(player) < Crafts.COKE_IN then gray(o, "IGUI_DBL_NoCharcoal")
    elseif not Skill.canBreathe(Skill.tier(player)) then gray(o, "IGUI_DBL_BreathLocked")
    elseif info and not Needs.canBreathe(info) then gray(o, "IGUI_DBL_TooHungryBreath") end
    return o
end

-- Pourquoi on ne peut pas s'occuper de ce dragon maintenant (clé du texte), ou nil.
function Care.careBlock(player, d)
    -- (0.6) en selle (fiche ouverte depuis le dragon posé) : « mets pied à terre », pas « ton dragon doit être posé »
    if d.state == "mounted" and DBL.Ride and DBL.Ride.dragonId == d.id then return "IGUI_DBL_OnFoot" end
    if d.state ~= "landed" then return "IGUI_DBL_CareFlying" end
    if player:getVehicle() then return "IGUI_DBL_OnFoot" end
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Needs.CARE_DIST then return "IGUI_DBL_CareTooFar" end
    if math.abs(math.floor(player:getZ()) - (d.ground or 0)) > 0 then return "IGUI_DBL_CareTooFar" end
    return nil
end

-- Sous-menu « <nom du dragon> » : Info, Caresser, Nourrir > viandes, Renommer. own : son dragon (affiché, pas au
-- nid) ; onRename : la fonction « Renommer » de DBL_Client.lua. Renvoie le sous-menu.
function Care.fillMenu(player, context, own, onRename)
    local info = Dragon.info(own) or own
    local name = Dragon.displayName(info) or getText("IGUI_DBL_YourDragon")
    local top = context:addOption(name, nil, nil)
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(top, sub)
    local inf = sub:addOption(getText("ContextMenu_DBL_Info"), player, Care.openSheet, own.id)
    -- (0.6) la fiche se ferme au-delà de Care.SHEET_MAX_DIST : grisée plus loin (le menu montre ton dragon à 12 cases)
    if DBL.dist2(player:getX(), player:getY(), own.x, own.y) > Care.SHEET_MAX_DIST then gray(inf, "IGUI_DBL_TooFar") end
    local block = Care.careBlock(player, own)
    -- caresser : une fois par heure de jeu
    local pet = sub:addOption(getText("ContextMenu_DBL_Pet"), player, Care.pet, own.id)
    if block then gray(pet, block)
    elseif not Needs.petReady(info, DBL.hours()) then gray(pet, "IGUI_DBL_PetTooSoon") end
    -- nourrir : les viandes de l'inventaire (sacs compris), crues ou cuites, pas pourries
    local feed = sub:addOption(getText("ContextMenu_DBL_Feed"), nil, nil)
    local meats = Needs.meatsOf(player)
    if block then gray(feed, block)
    elseif #meats == 0 then gray(feed, "IGUI_DBL_NoMeat")
    elseif (info.hunger or 0) < Needs.HUNGER_MIN_FEED then gray(feed, "IGUI_DBL_NotHungry")
    else
        local fsub = ISContextMenu:getNew(sub)
        sub:addSubMenu(feed, fsub)
        Care.addMeats(player, fsub, own.id, meats)
    end
    -- (0.9.0) soigner, faire cuire du coke
    Care.addHealMenu(player, sub, own, info, block)
    Care.addCokeMenu(player, sub, own, info, block)
    local ren = sub:addOption(getText("ContextMenu_DBL_RenameRobe", DBL.Robes.displayName(info)), player, onRename, own.id)
    if own.state ~= "landed" then gray(ren, "IGUI_DBL_CareFlying")
    elseif DBL.dist2(player:getX(), player:getY(), own.x, own.y) > Dragon.RENAME_DIST then gray(ren, "IGUI_DBL_TooFar") end
    return sub
end

-- Option « Nourrir le dragon d'un autre » : le dragon posé d'un autre dragonnier, sous-menu réduit (Info, Nourrir).
-- Ce joueur ne connaît pas sa faim (« dst » va au propriétaire seul) : « il n'a pas faim » vient du serveur.
function Care.fillOthersMenu(player, context, d)
    local top = context:addOption(getText("IGUI_DBL_OtherDragon", DBL.Robes.displayName(d)), nil, nil)
    local sub = ISContextMenu:getNew(context)
    context:addSubMenu(top, sub)
    local inf = sub:addOption(getText("ContextMenu_DBL_Info"), player, Care.openSheet, d.id)
    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Care.SHEET_MAX_DIST then gray(inf, "IGUI_DBL_TooFar") end
    local feed = sub:addOption(getText("ContextMenu_DBL_Feed"), nil, nil)
    local block = Care.careBlock(player, d)
    local meats = Needs.meatsOf(player)
    if block then gray(feed, block)
    elseif #meats == 0 then gray(feed, "IGUI_DBL_NoMeat")
    else
        local fsub = ISContextMenu:getNew(sub)
        sub:addSubMenu(feed, fsub)
        Care.addMeats(player, fsub, d.id, meats)
    end
    Care.addHealMenu(player, sub, d, nil, block)       -- (0.9.0) l'option « Nourrir le dragon d'un autre » vaut aussi pour les soins
    return sub
end
