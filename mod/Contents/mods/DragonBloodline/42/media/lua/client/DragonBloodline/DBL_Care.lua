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
-- La fiche : la fenêtre la plus simple possible en attendant que le joueur choisisse son aspect sur une page de
-- variantes (lignes « nom : valeur », comme ISAnimalUI). Ses données viennent de Dragon.sheetData (DBL_Dragon.lua).

require "DragonBloodline/DBL_Core"
require "DragonBloodline/DBL_Net"
require "DragonBloodline/DBL_Dragon"
require "DragonBloodline/DBL_Needs"
require "DragonBloodline/DBL_Skill"
require "DragonBloodline/DBL_Robes"

local DBL = DragonBloodline
DBL.Care = DBL.Care or {}
local Care = DBL.Care
local Dragon = DBL.Dragon
local Needs = DBL.Needs
local Skill = DBL.Skill

Care.ACTION_TIME = 150          -- durée des actions (comme ISFeedAnimalFromHand : 150, ≈ 3 s)
Care.SHEET_MAX_DIST = 30        -- la fiche se ferme quand le dragon n'est plus à 30 cases (ou plus affiché)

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
    end

    function A:stop()
        ISBaseTimedAction.stop(self)
    end

    function A:perform()
        if self.kind == "pet" then
            DBL.toServer("pet", { i = self.dragonId })
        elseif self.kind == "feed" and self.item then
            DBL.toServer("feed", { i = self.dragonId, it = self.item:getID() })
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

-- ---------------------------------------------------------------- fiche du dragon
local function sheetClass()
    if Care.Sheet then return Care.Sheet end
    if not ISCollapsableWindow then return nil end
    local S = ISCollapsableWindow:derive("DBLDragonSheet")

    function S:createChildren()
        ISCollapsableWindow.createChildren(self)
    end

    -- Les lignes de la fiche (Dragon.sheetData), ou nil si le dragon n'est plus là.
    function S:data()
        local d = DBL.viewDragon(self.dragonId)
        local info = d and Dragon.info(d)
        if not info then return nil end
        return Dragon.sheetData(info, Skill.tier(self.player))
    end

    function S:prerender()
        local d = DBL.viewDragon(self.dragonId)
        local p = self.player
        if not d or not p or p:isDead() or DBL.dist2(p:getX(), p:getY(), d.x, d.y) > Care.SHEET_MAX_DIST then
            self:close()
            return
        end
        ISCollapsableWindow.prerender(self)
    end

    function S:render()
        ISCollapsableWindow.render(self)
        if self.isCollapsed then return end
        local data = self:data()
        if not data then return end
        local tm = getTextManager()
        local fh = tm:getFontHeight(UIFont.Small)
        local labelW = 0
        for _, r in ipairs(data.rows) do labelW = math.max(labelW, tm:MeasureStringX(UIFont.Small, r.label)) end
        local x = 12 + labelW
        local y = self:titleBarHeight() + 10
        local valueW = 0
        for _, r in ipairs(data.rows) do
            self:drawTextRight(r.label, x, y, 1, 1, 1, 1, UIFont.Small)
            if r.alert then
                self:drawText(r.value, x + 10, y, 1, 0.2, 0.2, 1, UIFont.Small)
            else
                self:drawText(r.value, x + 10, y, 1, 1, 1, 0.5, UIFont.Small)
            end
            valueW = math.max(valueW, tm:MeasureStringX(UIFont.Small, r.value))
            y = y + fh + 4
        end
        -- la fenêtre suit son contenu (comme ISAnimalUI)
        local w, h = math.max(220, x + 10 + valueW + 14), y + 8
        if self:getWidth() ~= w then self:setWidth(w) end
        if self:getHeight() ~= h then self:setHeight(h) end
    end

    function S:close()
        Care.sheet = nil
        ISCollapsableWindow.close(self)
        self:removeFromUIManager()
    end

    function S:new(x, y, player, id)
        local o = ISCollapsableWindow.new(self, x, y, 260, 240)
        o.player = player
        o.dragonId = id
        o.resizable = false
        o:setTitle(getText("IGUI_DBL_SheetTitle"))
        return o
    end

    Care.Sheet = S
    return S
end

function Care.openSheet(player, id)
    local S = sheetClass()
    if not S then return nil end
    if Care.sheet then Care.sheet:close() end
    local w = S:new(getCore():getScreenWidth() / 2 - 130, getCore():getScreenHeight() / 2 - 160, player, id)
    w:initialise()
    w:addToUIManager()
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

-- Pourquoi on ne peut pas s'occuper de ce dragon maintenant (clé du texte), ou nil.
function Care.careBlock(player, d)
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
    sub:addOption(getText("ContextMenu_DBL_Info"), player, Care.openSheet, own.id)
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
        for _, it in ipairs(meats) do
            fsub:addOption(it:getDisplayName(), player, Care.feed, own.id, it)
        end
    end
    local ren = sub:addOption(getText("ContextMenu_DBL_RenameRobe", DBL.Robes.displayName(info)), player, onRename, own.id)
    if own.state ~= "landed" then gray(ren, "IGUI_DBL_CareFlying") end
    return sub
end
