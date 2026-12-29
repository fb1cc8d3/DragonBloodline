-- La carte du banc multijoueur : une « vérité » commune (sol, bâtiment, arbres, zombies) et, pour chaque
-- processus, SA copie (IsoCell, cases, objets posés, feux). Rien n'est partagé entre deux processus : un
-- objet ajouté sur la case d'un client n'existe que chez lui (R3 §5.1).
--
-- Carte : sol à z = 0 partout (0..1000) ; un bâtiment de 2 étages en 120..125 × 100..105 (pièces aux étages 0
-- et 1, toit en pente à l'étage 2 : un objet, pas un sol) ; un arbre en 130,102 (comme tests/sim_dbl.lua).
-- En hauteur, une case n'existe que si le morceau de carte (8 × 8 cases) a un bâtiment à ce niveau (R2 §2 :
-- IsoChunk.getGridSquare renvoie nil au-dessus de maxLevel) ou si le processus l'a créée
-- (getCell():createNewGridSquare). Les cases à côté d'un bâtiment, dans le même morceau, sont des cases d'air
-- sans sol. Une case hors des morceaux chargés du processus n'existe pas (getGridSquare → nil).
local Strict = require("strict")

local W = {}
W.__index = W

local CHUNK = 8
W.CHUNK = CHUNK

-- ---------------------------------------------------------------- classes communes
local ArrayList = Strict.class("ArrayList")
function ArrayList.m:size() return #self._list end
function ArrayList.m:get(i)
    if type(i) ~= "number" or i < 0 or i >= #self._list then
        error(string.format("ArrayList.get(%s) hors de la liste (taille %d) : IndexOutOfBoundsException", tostring(i), #self._list), 2)
    end
    return self._list[i + 1]
end
function ArrayList.m:isEmpty() return #self._list == 0 end
function ArrayList.m:contains(o) for _, v in ipairs(self._list) do if v == o then return true end end return false end
function ArrayList.m:indexOf(o) for i, v in ipairs(self._list) do if v == o then return i - 1 end end return -1 end
function ArrayList.m:add(o) table.insert(self._list, o); return true end
W.ArrayList = ArrayList
function W.list(proc, t) return ArrayList.new({ _proc = proc, _list = t or {} }) end

local IsoObject = Strict.class("IsoObject")
local IsoMovingObject = Strict.class("IsoMovingObject", IsoObject)
local IsoGameCharacter = Strict.class("IsoGameCharacter", IsoMovingObject)
local IsoTree = Strict.class("IsoTree", IsoObject)
local IsoFire = Strict.class("IsoFire", IsoObject)
local WorldItem = Strict.class("IsoWorldInventoryObject", IsoObject)     -- (0.10.30) objet au sol
local GroundItem = Strict.class("InventoryItemAuSol")                    -- (0.10.30) ce que rend AddWorldInventoryItem
local IsoZombie = Strict.class("IsoZombie", IsoGameCharacter)
W.IsoObject, W.IsoMovingObject, W.IsoGameCharacter = IsoObject, IsoMovingObject, IsoGameCharacter
W.IsoTree, W.IsoFire, W.IsoZombie = IsoTree, IsoFire, IsoZombie

local Room = Strict.class("IsoRoom")
function Room.m:getName() return "room" end
function Room.m:getBuilding() return self._building end
local Building = Strict.class("IsoBuilding")
function Building.m:getID() return self._id end
local Chunk = Strict.class("IsoChunk")
local Props = Strict.class("PropertyContainer")
function Props.m:set(f) assert(f ~= nil, "PropertyContainer.set(nil)"); self._sq._flags[f] = true end
function Props.m:unset(f) assert(f ~= nil, "PropertyContainer.unset(nil)"); self._sq._flags[f] = nil end
function Props.m:Is(f) return self._sq._flags[f] == true end
function Props.m:has(f) return self._sq._flags[f] == true end

-- objets : données de mod, case
function IsoObject.m:getSquare() return self._square end
-- (0.9.0) sprite d'un objet (IsoObject.getSprite → IsoSprite.getName ; nil pour un objet sans sprite) : le tertre se
-- reconnaît au sprite du cairn du jeu
local IsoSprite = Strict.class("IsoSprite")
function IsoSprite.m:getName() return self._name end
-- (0.10.5) propriétés d'une tuile : celles que le banc connaît (W.SPRITE_PROPS), aucune pour les autres
local SpriteProps = Strict.class("SpritePropertyContainer")
function SpriteProps.m:has(k) assert(k ~= nil, "PropertyContainer.has(nil)"); return self._p[k] == true end
W.SPRITE_PROPS = { appliances_com_01_108 = { BlocksPlacement = true }, lighting_outdoor_01_9 = { BlocksPlacement = true, streetlight = true } }
function IsoSprite.m:getProperties() return SpriteProps.new({ _proc = self._proc, _p = W.SPRITE_PROPS[self._name] or {} }) end
function IsoObject.m:getSprite() return self._sprite and IsoSprite.new({ _proc = self._proc, _name = self._sprite }) or nil end
function IsoObject.m:getModData() self._md = self._md or {}; return self._md end
function IsoObject.m:hasModData()
    if not self._md then return false end
    for _ in pairs(self._md) do return true end
    return false
end
function IsoObject.m:getX() return self._square and self._square._x or 0 end
function IsoObject.m:getY() return self._square and self._square._y or 0 end
function IsoObject.m:getZ() return self._square and self._square._z or 0 end
-- envoie l'objet aux clients proches : seulement sur le serveur (transmitCompleteItemToClients, R3 §5.1)
function IsoObject.m:transmitCompleteItemToClients()
    local p = self._proc
    if not p.isServer then return end
    local sq = self._square
    if not sq then return end
    p.H:replicateObject(sq, self)
end

-- feu (IsoFire.new + AddTileObject = feu « permanent » du mod ; StartFire = vrai feu)
function IsoFire.m:setLifeStage(n) assert(n == 0 or n == 1 or n == 2 or n == 4, "IsoFire.setLifeStage " .. tostring(n)); self._stage = n end
function IsoFire.m:setLightRadius(r) self._radius = r end
function IsoFire.m:isPermanent() return self._perm == true end
function IsoFire.m:getLife() return self._life or 0 end

-- ---------------------------------------------------------------- la vérité commune
function W.new(H)
    local w = setmetatable({}, W)
    w.H = H
    w.size = 1000
    w.buildings = { { id = 1, x1 = 120, x2 = 125, y1 = 100, y2 = 105, floors = 2 },
        -- (0.10.15) un magasin à toit plat, loin des autres scénarios : on peut marcher sur son toit (dehors, un sol)
        { id = 2, x1 = 400, x2 = 409, y1 = 400, y2 = 409, floors = 2, flat = true },
        -- (0.10.20) une tour à toit plat à l'étage 9, plus haut que DBL.MAX_ALT, loin des autres scénarios
        { id = 3, x1 = 460, x2 = 465, y1 = 460, y2 = 465, floors = 9, flat = true },
        -- (0.10.21) une tour de 29 étages, comme la plus haute de Louisville (plus haut que l'étage 15 d'avant)
        { id = 4, x1 = 480, x2 = 489, y1 = 460, y2 = 469, floors = 29, flat = true } }
    w.trees = { ["130,102"] = true }
    -- (0.10.16) un lac de 60 × 60 cases : cases d'eau à l'étage 0 (drapeau water, pas libres, comme dans le jeu 42.23)
    -- 0.10.16 : un lac de 60 cases (rive à 31 cases du milieu) et un de 120 (rive à 60 : plus loin que ce qu'un jeu
    -- cherche, Sim.SHORE_RADIUS ; le serveur, lui, cherche à Sim.SHORE_FAR)
    w.lakes = { { x1 = 600, x2 = 659, y1 = 600, y2 = 659 }, { x1 = 820, x2 = 939, y1 = 820, y2 = 939 } }
    w.zombies = {}              -- { id, x, y, z, owner = nom du client propriétaire }
    w.nextZombie = 1
    w.chunkTop = {}
    for _, b in ipairs(w.buildings) do
        for cx = b.x1 // CHUNK, b.x2 // CHUNK do
            for cy = b.y1 // CHUNK, b.y2 // CHUNK do
                local k = cx .. "," .. cy
                w.chunkTop[k] = math.max(w.chunkTop[k] or 0, b.floors)
            end
        end
    end
    return w
end

function W:buildingAt(x, y)
    for _, b in ipairs(self.buildings) do
        if x >= b.x1 and x <= b.x2 and y >= b.y1 and y <= b.y2 then return b end
    end
    return nil
end

-- Genre de la case (x, y, z) de la carte, sans les cases créées : "ground", "room", "roof", "air" ou nil.
function W:baseKind(x, y, z)
    if x < 0 or y < 0 or x >= self.size or y >= self.size or z < 0 or z > 31 then return nil end
    local b = self:buildingAt(x, y)
    if z == 0 then return b and "room" or "ground" end
    if b and z < b.floors then return "room" end
    if b and z == b.floors then return b.flat and "flatroof" or "roof" end
    local top = self.chunkTop[(x // CHUNK) .. "," .. (y // CHUNK)]
    if top and z <= top then return "air" end
    return nil
end

function W:isLake(x, y)
    for _, l in ipairs(self.lakes or {}) do
        if x >= l.x1 and x <= l.x2 and y >= l.y1 and y <= l.y2 then return true end
    end
    return false
end

-- Ajoute un arbre à la carte (toutes les copies, y compris les cases déjà construites).
function W:addTree(x, y)
    local k = x .. "," .. y
    if self.trees[k] then return end
    self.trees[k] = true
    for _, p in ipairs(self.H.procs) do
        local sq = p.cell and p.cell._squares[x .. "," .. y .. ",0"]
        if sq then table.insert(sq._objs, IsoTree.new({ _proc = p, _square = sq })) end
    end
end

-- ---------------------------------------------------------------- cases d'un processus
local Square = Strict.class("IsoGridSquare")
W.Square = Square

local function newSquare(cell, x, y, z, kind)
    local p = cell._proc
    local sq = Square.new({ _proc = p, _cell = cell, _x = x, _y = y, _z = z, _kind = kind, _objs = {}, _flags = {} })
    local w = cell._world
    local b = (kind == "room" or kind == "roof") and w:buildingAt(x, y) or nil
    if b then
        cell._buildings[b.id] = cell._buildings[b.id] or Building.new({ _proc = p, _id = b.id })
        sq._building = cell._buildings[b.id]
        if kind == "room" then sq._room = Room.new({ _proc = p, _building = sq._building }) end
    end
    if kind == "room" and z > 0 then table.insert(sq._objs, IsoObject.new({ _proc = p, _square = sq, _what = "floor" })) end
    if kind == "roof" then table.insert(sq._objs, IsoObject.new({ _proc = p, _square = sq, _what = "roof" })) end
    if z == 0 and w.trees[x .. "," .. y] then table.insert(sq._objs, IsoTree.new({ _proc = p, _square = sq })) end
    if z == 0 and kind == "ground" and w:isLake(x, y) then sq._flags.water = true end
    return sq
end

function Square.m:getX() return self._x end
function Square.m:getY() return self._y end
function Square.m:getZ() return self._z end
function Square.m:getCell() return self._cell end
function Square.m:getChunk() return Chunk.new({ _proc = self._proc }) end
function Square.m:TreatAsSolidFloor() return self._kind == "ground" or self._kind == "room" or self._kind == "flatroof" end
function Square.m:isSolidFloor() return self._kind == "ground" or self._kind == "room" or self._kind == "flatroof" end
function Square.m:getFloor()
    if self._kind ~= "ground" and self._kind ~= "room" and self._kind ~= "flatroof" then return nil end
    self._floorObj = self._floorObj or IsoObject.new({ _proc = self._proc, _square = self, _what = "floor" })
    return self._floorObj
end
function Square.m:getRoom() return self._room end
function Square.m:getBuilding() return self._building end
function Square.m:getTree()
    for _, o in ipairs(self._objs) do if Strict.instanceof(o, "IsoTree") then return o end end
    return nil
end
function Square.m:getWall() return nil end
function Square.m:isOutside() return self._building == nil end
-- IsoGridSquare.getLightLevel(joueur) : 1 (plein jour) ; _light pour une case moins éclairée (0.10.21)
function Square.m:getLightLevel(i) return self._light or 1 end
-- une case d'eau n'est pas libre (42.23.0 : isFree(false) faux au milieu de l'Ohio)
function Square.m:isFree() return self:getTree() == nil and (not self._flags.water or self._flags.deck == true) end
-- (0.10.36) ponton, plancher bâti sur l'eau : de l'eau ET un sol, on y marche (mesuré en jeu, 42.23.0)
function Square.m:hasFloorOverWater() return self._flags.water == true and self._flags.deck == true end
function Square.m:has(f)
    if f == nil then error("IsoGridSquare.has(nil) : drapeau inconnu (IsoFlagType ?)", 2) end
    return self._flags[f] == true
end
function Square.m:Is(f) return self:has(f) end
function Square.m:getProperties() return Props.new({ _proc = self._proc, _sq = self }) end
function Square.m:getObjects() return W.list(self._proc, self._objs) end
-- (0.10.34) ce qui bouge sur cette case : ici, les zombies (morts compris, tant qu'ils ne sont pas des corps)
function Square.m:getMovingObjects()
    local out = {}
    for _, z in ipairs(self._proc.zombies) do
        if math.floor(z._x) == self._x and math.floor(z._y) == self._y and math.floor(z._z) == self._z then table.insert(out, z) end
    end
    return W.list(self._proc, out)
end
function Square.m:getModData() self._md = self._md or {}; return self._md end
-- ajout local (aucun réseau, R3 §5.1)
-- (0.9.0) objet posé au sol (IsoGridSquare.AddWorldInventoryItem) : seulement par le serveur, qui l'envoie lui-même aux
-- joueurs (transmitCompleteItemToClients) ; noté dans H.worldItems
function Square.m:AddWorldInventoryItem(ft, xo, yo, zo)
    if type(ft) ~= "string" or not ft:find(".", 1, true) or type(xo) ~= "number" or type(yo) ~= "number" or type(zo) ~= "number" then
        error("AddWorldInventoryItem(nom complet, x, y, z)", 2)
    end
    if not self._proc.isServer then error("AddWorldInventoryItem chez un joueur : les autres ne verraient pas l'objet", 2) end
    local H = self._proc.H
    H.worldItems = H.worldItems or {}
    local note = { t = H.now, ft = ft, x = self._x, y = self._y, z = self._z, kept = false }
    table.insert(H.worldItems, note)
    -- (0.10.30) le jeu rend l'objet d'inventaire ; getWorldItem rend l'objet du monde, que le mod peut garder du nettoyage
    return GroundItem.new({ _proc = self._proc, _ft = ft, _world = WorldItem.new({ _proc = self._proc, _square = self, _note = note }) })
end
function GroundItem.m:getFullType() return self._ft end
function GroundItem.m:getWorldItem() return self._world end
function WorldItem.m:setIgnoreRemoveSandbox(on)
    if type(on) ~= "boolean" then error("setIgnoreRemoveSandbox(booléen)", 2) end
    self._note.kept = on
end
function Square.m:AddTileObject(o)
    assert(Strict.isGameObject(o) and o._proc == self._proc, "AddTileObject : objet d'un autre processus ou pas un objet du jeu")
    table.insert(self._objs, o)
    o._square = self
    if Strict.instanceof(o, "IsoFire") then self._flags.burning = true end
    local p = self._proc
    if p.isClient and not o._replicated then
        o._localOnly = true
        p.stats.localObjects = p.stats.localObjects + 1
        if Strict.instanceof(o, "IsoFire") then p.stats.localFires = p.stats.localFires + 1 end
    end
end
function Square.m:RemoveTileObject(o)
    for i, v in ipairs(self._objs) do
        if v == o then table.remove(self._objs, i); o._square = nil; return true end
    end
    return false
end
-- sur un client : retrait local seulement ; sur le serveur : retrait chez les clients aussi (R3 §5.1)
function Square.m:transmitRemoveItemFromSquare(o)
    local ok = self:RemoveTileObject(o)
    if ok and self._proc.isServer and o._netKey then self._proc.H:replicateRemove(self, o) end
    return ok and 1 or 0
end

-- ---------------------------------------------------------------- IsoCell d'un processus
local Cell = Strict.class("IsoCell")
W.Cell = Cell

function W:newCell(proc)
    local cell = Cell.new({ _proc = proc, _world = self, _squares = {}, _buildings = {}, _lamps = {} })
    cell._lampList = W.list(proc, cell._lamps)
    return cell
end

local function fl(v) return math.floor(v) end

function Cell.m:getGridSquare(x, y, z)
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
        error("getGridSquare(" .. tostring(x) .. ", " .. tostring(y) .. ", " .. tostring(z) .. ") : nombres attendus", 2)
    end
    x, y, z = fl(x), fl(y), fl(z)
    if not self._proc:isLoaded(x, y) then return nil end
    local key = x .. "," .. y .. "," .. z
    local sq = self._squares[key]
    if sq then return sq end
    local kind = self._world:baseKind(x, y, z)
    if not kind then return nil end
    sq = newSquare(self, x, y, z, kind)
    self._squares[key] = sq
    return sq
end

-- Crée une case vide (même appel que ISBuildingObject.lua:111) ; nil si le morceau n'est pas chargé.
function Cell.m:createNewGridSquare(x, y, z, recalc)
    x, y, z = fl(x), fl(y), fl(z)
    if not self._proc:isLoaded(x, y) or z < 0 or z > 31 then return nil end
    local key = x .. "," .. y .. "," .. z
    local existing = self:getGridSquare(x, y, z)
    if existing then
        self._proc.stats.createExisting = self._proc.stats.createExisting + 1
        return existing
    end
    local sq = newSquare(self, x, y, z, "created")
    self._squares[key] = sq
    self._proc.stats.created = self._proc.stats.created + 1
    return sq
end

function Cell.m:getOrCreateGridSquare(x, y, z)
    return self:getGridSquare(x, y, z) or self:createNewGridSquare(x, y, z, true)
end

function Cell.m:getZombieList()
    self._proc.stats.zombieLists = (self._proc.stats.zombieLists or 0) + 1      -- (0.10.34) lectures de la liste entière
    local out = {}
    for _, z in ipairs(self._proc.zombies) do
        if not z:isDead() and self._proc:isLoaded(fl(z._x), fl(z._y)) then table.insert(out, z) end
    end
    return W.list(self._proc, out)
end

function Cell.m:getAnimals() return W.list(self._proc, {}) end

function Cell.m:getLamppostPositions() return self._lampList end

-- ---------------------------------------------------------------- zombies
function W:addZombie(x, y, z, owner)
    local id = self.nextZombie
    self.nextZombie = id + 1
    local t = { id = id, x = x, y = y, z = z or 0, owner = owner }
    self.zombies[id] = t
    for _, p in ipairs(self.H.procs) do p:addZombieCopy(t) end
    return t
end

function IsoZombie.m:getX() return self._x end
function IsoZombie.m:getY() return self._y end
function IsoZombie.m:getZ() return self._z end
function IsoZombie.m:isDead()
    -- mort chez son propriétaire, mais le serveur ne le sait qu'au bout de H.deathLagMs (vu en jeu : 3 à 7 s)
    if self._deadAt and self._proc.H.now >= self._deadAt then self._dead, self._deadAt = true, nil end
    return self._dead == true
end
function IsoZombie.m:isZombie() return true end
function IsoZombie.m:getOnlineID() return self._zid end
function IsoZombie.m:getCurrentSquare() return self._proc.cell:getGridSquare(self._x, self._y, self._z) end
-- distant = pas simulé par ce client (R3 §2.1) ; la copie du serveur n'est pas « distante » ici (⏳)
function IsoZombie.m:isRemoteZombie()
    local p = self._proc
    return p.isClient and self._owner ~= p.name
end
function IsoZombie.m:SetOnFire()
    self._onFire = true
    table.insert(self._proc.H.fireLog, { t = self._proc.H.now, proc = self._proc.name, zid = self._zid, on = true })
end
function IsoZombie.m:StopBurning() self._onFire = false end
-- 0.5 : tué (griffé par un dragon). Seul le jeu qui contrôle le zombie le tue pour de bon (sa mort part aux autres) :
-- ailleurs, il revivrait au paquet suivant de son propriétaire. Noté dans H.killLog.
function IsoZombie.m:Kill(killer)
    local p = self._proc
    local H = p.H
    H.killLog = H.killLog or {}
    local owner = p.isClient and not self:isRemoteZombie()
    table.insert(H.killLog, { t = H.now, proc = p.name, zid = self._zid, owner = owner })
    if owner then
        for _, q in ipairs(H.procs) do
            local zc = q.zombieById[self._zid]
            if zc and q.isServer and (H.deathLagMs or 0) > 0 then
                zc._deadAt = zc._deadAt or (H.now + H.deathLagMs)   -- (0.10.15) le serveur l'apprend plus tard
            elseif zc then
                zc._dead = true
            end
        end
    end
end
function IsoZombie.m:isOnFire() return self._onFire == true end
function IsoZombie.m:getFireSpreadProbability() return self._spread end
function IsoZombie.m:setFireSpreadProbability(v) self._spread = v end
function IsoZombie.m:getModData() self._md = self._md or {}; return self._md end

return W
