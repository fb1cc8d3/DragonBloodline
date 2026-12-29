-- API du jeu simulée, pour UN processus (serveur ou client) : fonctions globales, IsoPlayer, BodyDamage,
-- émetteurs de sons, dessin. Repris de tests/sim_dbl.lua et complété avec les appels du multijoueur.
--
-- Ajouter un stub :
--   - une méthode d'objet : function Player.m:nomDeLaMethode(...) ... end (ou W.Square.m, W.Cell.m, Emitter.m…) ;
--   - une fonction globale : dans Stubs.install, g.nomDeLaFonction = function(...) ... end ;
--   - une fonction d'une table statique (HaloTextHelper, IsoFireManager…) : dans la table correspondante.
-- Une méthode absente plante avec son nom (strict.lua) ; une globale absente vaut nil, comme dans le jeu.
local Strict = require("strict")
local U = require("util")
local W = require("world")

local Stubs = {}

-- 0.10.36 : le jeu garde les nombres en « float ». F32 : santé, étages, angles ; Q32 : x et y, au pas du bord est de la carte (x > 16 384,
-- 1/512 de case) : un calcul du mod qui tombe juste en Lua n'y tombe plus juste.
local function F32(v, ...)
    if type(v) ~= "number" or v ~= v or math.type(v) == "integer" then return v, ... end
    return (string.unpack("f", string.pack("f", v))), ...
end
local function Q32(v, ...)
    if type(v) ~= "number" or v ~= v or math.type(v) == "integer" then return v, ... end
    return math.floor(v * 512 + 0.5) / 512, ...
end

local G = 4.0                 -- gravité en étages par seconde² (9,8 m/s² ÷ 2,46 m par étage)
Stubs.G = G

-- ---------------------------------------------------------------- vecteurs, véhicule, traits
local Vector2 = Strict.class("Vector2")
function Vector2.m:getX() return (F32(self._x)) end
function Vector2.m:getY() return (F32(self._y)) end
function Vector2.m:getLength() return math.sqrt(self._x * self._x + self._y * self._y) end

local Vehicle = Strict.class("BaseVehicle")
function Vehicle.m:getX() return (Q32(self._x)) end
function Vehicle.m:getY() return (Q32(self._y)) end
function Vehicle.m:getZ() return 0 end
function Vehicle.m:getId() return self._id end
Stubs.Vehicle = Vehicle

-- ---------------------------------------------------------------- compétence du mod et XP (recherche 09 § A)
-- media/perks.txt est lu au démarrage, chez chaque joueur et sur le serveur (CustomPerks.init) ; le jeu multiplie
-- chaque palier par 1,5 (PerkFactory.AddPerk). Perks.FromString d'un nom inconnu → Perks.MAX.
local PERK_XP = { 40, 60, 90, 130, 180, 240, 310, 390, 480, 580 }
local PERK_TOTAL = {}
do local t = 0; for i, v in ipairs(PERK_XP) do t = t + v * 1.5; PERK_TOTAL[i] = t end end
Stubs.PERK_TOTAL = PERK_TOTAL
local Perk = Strict.class("PerkFactory$Perk")
function Perk.m:getId() return self._name end
function Perk.m:getName() return self._name end
function Perk.m:getTotalXpForLevel(n) return n <= 0 and 0 or PERK_TOTAL[math.min(10, n)] end
-- bonus de départ (XPBoosts) : 0 → × 0,25 ; 1 → × 1 ; 2 → × 1,33 ; 3 et plus → × 1,66 (AddXP 490–509)
local BOOST_MULT = { [0] = 0.25, [1] = 1.0, [2] = 1.33, [3] = 1.66 }
local XPObj = Strict.class("IsoGameCharacter$XP")
local function checkPerk(xp, perk, what)
    if not (Strict.instanceof(perk, "PerkFactory$Perk") and perk._proc == xp._proc) then
        error(what .. " : compétence d'un autre processus ou invalide", 3)
    end
end
-- AddXP(perk, n [, sansMult [, halo]]) : seulement sur le joueur local (AddXP(Perk,F) 0–36) ; un client qui
-- s'ajoute de l'XP la voit effacée par la synchro du serveur (une fois par seconde, PlayerXpPacket)
function XPObj.m:AddXP(perk, n, noMult)
    checkPerk(self, perk, "AddXP")
    local p = self._player
    if p._kind ~= "local" then return end
    p._proc.stats.clientXp = (p._proc.stats.clientXp or 0) + 1
    p._xp = math.min(PERK_TOTAL[10], p._xp + (noMult == true and n or n * (BOOST_MULT[math.min(3, p._boost)] or 0.25)))
end
function XPObj.m:getXP(perk) checkPerk(self, perk, "getXP"); return self._player._xp end
function XPObj.m:getPerkBoost(perk) checkPerk(self, perk, "getPerkBoost"); return self._player._boost end
function XPObj.m:getMultiplier() return 0 end
Stubs.levelOf = function(xp)
    local lv = 0
    for i = 1, 10 do if xp >= PERK_TOTAL[i] - 1e-9 then lv = i end end
    return lv
end

local Trait = Strict.class("CharacterTrait")
function Trait.m:getName() return self._id end
local ResLoc = Strict.class("ResourceLocation")
function ResLoc.m:toString() return self._s end

-- ---------------------------------------------------------------- blessures (le serveur fait autorité, R3 §3.1)
local PARTS = { "Hand_L", "Hand_R", "ForeArm_L", "ForeArm_R", "UpperArm_L", "UpperArm_R", "Torso_Upper",
                "Torso_Lower", "Head", "Neck", "Groin", "UpperLeg_L", "UpperLeg_R", "LowerLeg_L", "LowerLeg_R",
                "Foot_L", "Foot_R" }
local BPT = {}
for _, n in ipairs(PARTS) do BPT[n] = "BPT_" .. n end
BPT.MAX = "BPT_MAX"
function BPT.ToString(b) return type(b) == "string" and b:gsub("^BPT_", "") or tostring(b) end
function BPT.FromString(s) return BPT[s] end
function BPT.FromIndex(i) local n = PARTS[(i or 0) + 1]; return n and BPT[n] or nil end
function BPT.ToIndex(b) for i, n in ipairs(PARTS) do if BPT[n] == b then return i - 1 end end return -1 end
Stubs.BodyPartType = BPT

local BodyDamage = Strict.class("BodyDamage")
local BodyPart = Strict.class("BodyPart")

local function partData(bd, t)
    local d = bd._parts[t]
    if not d then
        d = { damage = 0, cut = false, scratched = false, burned = false, health = 100 }
        bd._parts[t] = d
    end
    return d
end
function BodyDamage.m:getBodyPart(t)
    if type(t) ~= "string" or not t:match("^BPT_") or t == "BPT_MAX" then
        error("getBodyPart(" .. tostring(t) .. ") : BodyPartType attendu", 2)
    end
    return BodyPart.new({ _proc = self._proc, _bd = self, _type = t })
end
function BodyDamage.m:getOverallBodyHealth()
    local h = 100
    for _, d in pairs(self._parts) do h = h - d.damage / 4 end
    return math.max(0, h)
end
function BodyDamage.m:getHealth() return (F32(self:getOverallBodyHealth())) end
function BodyPart.m:getType() return self._type end
function BodyPart.m:AddDamage(v) local d = partData(self._bd, self._type); d.damage = d.damage + v; d.health = math.max(0, d.health - v) end
function BodyPart.m:setCut(b) partData(self._bd, self._type).cut = b == true end
function BodyPart.m:setScratched(b) partData(self._bd, self._type).scratched = b == true end
function BodyPart.m:setBurned() partData(self._bd, self._type).burned = true end
function BodyPart.m:isCut() return partData(self._bd, self._type).cut end
function BodyPart.m:scratched() return partData(self._bd, self._type).scratched end
function BodyPart.m:isBurnt() return partData(self._bd, self._type).burned end
function BodyPart.m:getHealth() return partData(self._bd, self._type).health end
function BodyPart.m:SetHealth(v) partData(self._bd, self._type).health = F32(v) end

-- Liste triée des blessures d'un joueur : { "Hand_L:cut", "Head:burned", … }.
function Stubs.wounds(player)
    local out = {}
    for t, d in pairs(player._bd._parts) do
        local n = t:gsub("^BPT_", "")
        if d.cut then table.insert(out, n .. ":cut") end
        if d.scratched then table.insert(out, n .. ":scratch") end
        if d.burned then table.insert(out, n .. ":burn") end
        if d.fall then table.insert(out, n .. ":fall") end
        if d.damage > 0 and not (d.cut or d.scratched or d.burned or d.fall) then table.insert(out, n .. ":dmg") end
    end
    table.sort(out)
    return out
end

-- ---------------------------------------------------------------- IsoPlayer
-- _kind : "local" (le joueur du client), "remote" (copie d'un autre joueur chez un client), "server" (copie
-- du serveur). Position, état assis, variables, blessures : chaque copie a les siennes (process.lua les
-- synchronise comme le jeu).
local Player = Strict.class("IsoPlayer", W.IsoGameCharacter)
Stubs.Player = Player

function Stubs.newPlayer(proc, spec, kind)
    local p = Player.new({
        _proc = proc, _id = spec.id, _user = spec.user, _kind = kind,
        _x = spec.x, _y = spec.y, _z = spec.z or 0, _lx = spec.x, _ly = spec.y, _lz = spec.z or 0,
        _dx = 1, _dy = 0, _sit = false, _noclip = false, _ignore = false, _block = false,
        _vars = {}, _md = spec.md and U.deepcopy(spec.md) or {}, _traits = {}, _dead = false, _fallTime = 0, _fallSpeed = 0, _falling = false,
        _inWorld = true, _bumpCount = 0, _bumpServer = 0, _bumpLocal = 0, _stoodUp = 0, _spread = 6,
        _realx = spec.x, _realy = spec.y, _realz = math.floor(spec.z or 0), _tx = spec.x, _ty = spec.y,
        _tz = math.floor(spec.z or 0), _maxFallSpeed = 0, _falls = {}, _removals = 0, _readds = 0,
    })
    p._bd = BodyDamage.new({ _proc = proc, _parts = {} })
    if spec.trait then p._traits["dragonbloodline:dragonrider"] = true end
    -- compétence du mod : XP totale et bonus de départ (métier Dragonnier : 2 ; sans métier : 0)
    p._xp = spec.level and PERK_TOTAL[spec.level] or 0
    p._boost = spec.boost or (spec.trait and 2 or 0)
    p._fullName, p._profession = spec.name, spec.profession          -- facultatifs (histoire de la 0.4)
    return p
end

function Player.m:getX() return (Q32(self._x)) end
function Player.m:getY() return (Q32(self._y)) end
function Player.m:getZ() return (F32(self._z)) end
function Player.m:setX(v) self._x = Q32(v) end
function Player.m:setY(v) self._y = Q32(v) end
function Player.m:setZ(v) self._z = F32(v) end
function Player.m:setLastX(v) self._lx = Q32(v) end
function Player.m:setLastY(v) self._ly = Q32(v) end
function Player.m:setLastZ(v) self._lz = F32(v) end
function Player.m:getLastX() return (Q32(self._lx)) end
function Player.m:getLastY() return (Q32(self._ly)) end
function Player.m:getLastZ() return (F32(self._lz)) end
function Player.m:setFallTime(v) self._fallTime = F32(v) end
function Player.m:getFallTime() return self._fallTime end
function Player.m:setLastFallSpeed(v) self._fallSpeed = F32(v) end
function Player.m:getLastFallSpeed() return self._fallSpeed end
function Player.m:isbFalling() return self._falling end
function Player.m:setbFalling(v) self._falling = v == true end
function Player.m:isFalling() return self._falling end
function Player.m:isDead() return self._dead end
function Player.m:isAlive() return not self._dead end
function Player.m:isZombie() return false end
function Player.m:getVehicle() return self._vehicle end
function Player.m:getOnlineID() return self._id end
function Player.m:getUsername() return self._user end
function Player.m:getDisplayName() return self._user end
function Player.m:isLocalPlayer() return self._kind == "local" end
function Player.m:isLocal() return self._kind == "local" end
function Player.m:isExistInTheWorld() return self._inWorld end
-- index du joueur local (0) ; les copies gardent la valeur par défaut 0 (⏳ non vérifié dans le jeu)
function Player.m:getPlayerNum() return 0 end
function Player.m:getModData() return self._md end
-- 42.22.2 (banc de pz-modkit, 08/12/2026) : les données du joueur ont une copie dans son jeu et une sur le serveur ;
-- ce qu'un côté écrit y reste, jusqu'à transmitModData(), qui envoie la table entière (du jeu au serveur, du serveur au
-- jeu du joueur) ; à la reconnexion, c'est la copie du serveur qui revient (H:serverPlayerModData la lit).
-- Un envoi fait pendant OnGameStart ou OnCreatePlayer n'arrive jamais au serveur (3 connexions sur 3, sonde du
-- 08/12/2026) : le banc le perd aussi.
function Player.m:transmitModData()
    local proc = self._proc
    local copy = U.netCopy(self._md)
    if proc.isClient and proc.creatingPlayer then
        proc.stats.mdLostAtCreate = (proc.stats.mdLostAtCreate or 0) + 1
        return
    end
    if proc.isClient then
        proc.H.net:post(proc, proc.H.server, "playermd", { id = self._id, t = copy })
    else
        for _, c in ipairs(proc.H.clients) do
            if c.connected and c.localPlayer and c.localPlayer._id == self._id then
                proc.H.net:post(proc, c, "playermd", { id = self._id, t = U.deepcopy(copy) })
            end
        end
    end
end
function Player.m:getPerkLevel(perk)
    if not (Strict.instanceof(perk, "PerkFactory$Perk") and perk._proc == self._proc) then
        error("getPerkLevel : compétence d'un autre processus ou invalide", 2)
    end
    return Stubs.levelOf(self._xp)
end
function Player.m:getXp() return XPObj.new({ _proc = self._proc, _player = self }) end
function Player.m:getBodyDamage() return self._bd end
function Player.m:StopAllActionQueue() end
function Player.m:isSneaking() return self._sneak == true end
function Player.m:setSneaking(v) self._sneak = v == true end
function Player.m:isAsleep() return self._asleep == true end
function Player.m:forceAwake() self._asleep = false end
function Player.m:isOnFire() return self._onFire == true end
function Player.m:getFireSpreadProbability() return self._spread end
function Player.m:setFireSpreadProbability(v) self._spread = v end
function Player.m:isInvisible() return self._invisible == true end
function Player.m:setInvisible(v) self._invisible = v == true end
function Player.m:setGhostMode(v) self._invisible = v == true end
function Player.m:isGhostMode() return self._invisible == true end
function Player.m:isGodMod() return self._god == true end

-- Case courante. Joueur local : la première case qui existe en dessous (setCurrentSquareFromPosition, R2 §2) ;
-- copie distante : la case du dernier paquet (nil si retirée du monde) ; copie du serveur : cases zi et zi+1.
function Player.m:getCurrentSquare()
    local cell = self._proc.cell
    local x, y, z = math.floor(self._x), math.floor(self._y), math.floor(self._z)
    if self._kind == "local" then
        for lz = z, 0, -1 do
            local sq = cell:getGridSquare(x, y, lz)
            if sq then return sq end
        end
        return nil
    elseif self._kind == "remote" then
        if not self._inWorld then return nil end
        return cell:getGridSquare(x, y, z)
    end
    return cell:getGridSquare(x, y, z) or cell:getGridSquare(x, y, z + 1)
end
function Player.m:getSquare() return self:getCurrentSquare() end

function Player.m:getForwardDirection() return Vector2.new({ _proc = self._proc, _x = self._dx, _y = self._dy }) end
function Player.m:setDirectionAngle(a)
    self._dx, self._dy = math.cos(math.rad(a)), math.sin(math.rad(a))
end
function Player.m:getDirectionAngle() return (F32(math.deg(math.atan(self._dy, self._dx)))) end
function Player.m:setTargetAndCurrentDirection(x, y)
    if not (type(x) == "number" and type(y) == "number") or x * x + y * y <= 1e-9 then
        error("setTargetAndCurrentDirection : direction nulle ou invalide", 2)
    end
    local l = math.sqrt(x * x + y * y)
    self._dx, self._dy = x / l, y / l
end

function Player.m:isSitOnGround() return self._sit end
-- assis sur un banc ou couché : le jeu n'accepte pas EventSitOnGround, il faut se lever (forceGetUp)
function Player.m:isDraggingCorpse() return self._corpse == true end
function Player.m:isGrappling() return self._corpse == true end
-- (0.10.26) viser : l'état « aim » refuse EventSitOnGround, la touche n'est plus lue une fois les commandes coupées
function Player.m:isAiming() return self._aim == true end
function Player.m:nullifyAiming() self._aim = false end
function Player.m:isForceRun() return self._forceRun == true end
function Player.m:isForceSprint() return self._forceSprint == true end
function Player.m:setForceRun(v) self._forceRun = v end
function Player.m:setForceSprint(v) self._forceSprint = v end
function Player.m:isCurrentActionPathfinding() return self._walkAct == true end
function Player.m:setDoGrappleLetGo() self._corpse = false end
function Player.m:isSittingOnFurniture() return self._furniture == "chair" end
function Player.m:isOnBed() return self._furniture == "bed" end
-- marche automatique du jeu (recherche de chemin) : isMoving vrai, pas remis à faux quand on l'annule ; un personnage
-- qui « bouge » ne reste pas assis (actiongroups/player/sitonground/to_getup.xml)
function Player.m:isMoving() return self._moving == true end
function Player.m:setMoving(v) self._moving = v == true end
function Player.m:getPathFindBehavior2() local me = self; return { cancel = function() me._path = nil end } end
function Player.m:setPath2(v) if v == nil then self._path = nil end end
function Player.m:setAutoWalk(v) self._autoWalk = v == true end
function Player.m:getCurrentActionContextStateName()
    return self._corpse and "draggingbody-legsend-onback" or self._sit and "sitonground" or "idle"
end
function Player.m:reportEvent(e)
    -- 0.10.22 : sur la copie d'un autre joueur, l'évènement est lu par le jeu à sa mise à jour suivante
    -- (Process:updateRemote), après isMoving tiré du réseau (essai en jeu du 2026-12-22)
    if e == "EventSitOnGround" and self._kind == "remote" then self._evSit = true; return end
    if e == "EventSitOnGround" and (self._moving or self._furniture or self._corpse or self._aim) then return end
    if e == "EventSitOnGround" and not self._sit then
        self._sit = true
        self._proc.H:playerStateChanged(self)
    end
end
function Player.m:setVariable(k, v)
    self._vars[k] = v
    if k == "forceGetUp" and v and self._furniture then self._furniture = nil; self._vars.forceGetUp = false end
    if k == "forceGetUp" and v and self._sit then
        self._sit = false
        self._vars.forceGetUp = false   -- 0.10.22 : le jeu la remet à faux en entrant dans « getup » (vu en jeu)
        self._proc.H:playerStateChanged(self)
    end
    self._proc.H:playerVariable(self, k, v)
end
function Player.m:clearVariable(k) self._vars[k] = nil end      -- jamais synchronisé (R2 §6)
function Player.m:getVariableBoolean(k) local v = self._vars[k]; return v == true or v == "true" end
function Player.m:getVariableString(k) local v = self._vars[k]; return v ~= nil and tostring(v) or "" end
function Player.m:setBumpType(t)
    self._bump = t
    if self._kind == "local" then
        self._bumpCount = self._bumpCount + 1
        self._proc.H:playerStateChanged(self, true)
    elseif self._kind == "server" then
        self._bumpServer = self._bumpServer + 1           -- le serveur ne joue pas d'animation (R3 §3.3)
    else
        self._bumpLocal = self._bumpLocal + 1
    end
end
function Player.m:getBumpType() return self._bump or "" end

function Player.m:isNoClip() return self._noclip end
-- forcé : marche pour tout joueur en MP, local seulement ; non forcé : refusé sans le rôle (R2 §5)
function Player.m:setNoClip(v, forced)
    if self._proc.H.game >= 23 then
        -- 42.23 : seule la forme à un argument existe (la forcée lève « expected 1 argument, got 2 », comme Kahlua) ;
        -- elle est refusée à un joueur sans le rôle (mesuré en jeu 42.23.0 : isNoClip() reste faux)
        if forced ~= nil then error("expected 1 argument, got 2") end
        self._noclip = false
        self._proc.stats.noclipRefused = self._proc.stats.noclipRefused + 1
        return
    end
    if forced == true then
        self._noclip = v == true
    else
        self._noclip = false
        self._proc.stats.noclipRefused = self._proc.stats.noclipRefused + 1
    end
end
-- collisions du jeu (champ IsoMovingObject.collidable, vrai au départ ; 0.6 : coupées en selle, DBL_Ride.lua)
function Player.m:setCollidable(v) self._collidable = v == true end
function Player.m:isCollidable() return self._collidable ~= false end
function Player.m:setIgnoreMovement(v) self._ignore = v == true end
function Player.m:isIgnoreMovement() return self._ignore end
function Player.m:setBlockMovement(v) self._block = v == true end
function Player.m:isBlockMovement() return self._block end

-- inventaire, nom et métier (histoire de la 0.4) ; spec.name, spec.profession : facultatifs
function Player.m:isHandItem(it) return it ~= nil and it == self._hand end
function Player.m:removeFromHands(it) if it == self._hand then self._hand = nil end end
function Player.m:getInventory()
    self._inv = self._inv or Stubs.ItemContainer.new({ _proc = self._proc, _owner = self, _items = {} })
    return self._inv
end
function Player.m:getFullName() return self._fullName or (tostring(self._user) .. " Smith") end
local SurvivorDesc = Strict.class("SurvivorDesc")
local Profession = Strict.class("CharacterProfession")
function Profession.m:toString() return self._s end
function Profession.m:getName() return (self._s:gsub("^[^:]*:", "")) end
function SurvivorDesc.m:getCharacterProfession()
    local s = self._player._profession
    if not s then return nil end
    return Profession.new({ _proc = self._proc, _s = s })
end
function Player.m:getDescriptor() return SurvivorDesc.new({ _proc = self._proc, _player = self }) end

-- (0.9.0) vêtements portés (IsoGameCharacter.getWornItems → WornItems, WornItem.getItem) : p._worn = { objets }
local WornItem = Strict.class("WornItem")
function WornItem.m:getItem() return self._item end
function Player.m:getWornItems()
    local out = {}
    for _, it in ipairs(self._worn or {}) do table.insert(out, WornItem.new({ _proc = self._proc, _item = it })) end
    return W.list(self._proc, out)
end

function Player.m:hasTrait(t)
    if not (Strict.isGameObject(t) and t._proc == self._proc) then
        error("hasTrait : objet trait d'un autre processus ou invalide", 2)
    end
    return self._traits[t._id] == true
end

-- interdits en MP (R2 §5) : expulsion ou triche
function Player.m:setGodMod(v)
    self._god = v == true
    if v then self._proc.H:violation(self._proc, "setGodMod(true) : expulsion immédiate par l'anti-triche Power (R2 §5)") end
end
function Player.m:teleportTo(x, y, z)
    self._proc.H:violation(self._proc, "teleportTo : arrondit à la case et passe par l'anti-triche (R2 §5)")
    self._x, self._y, self._z = math.floor(x), math.floor(y), math.floor(z or 0)
end

function Player.m:getEmitter()
    self._emitter = self._emitter or Stubs.newEmitter(self._proc, self._x, self._y, self._z, self)
    self._emitter._x, self._emitter._y, self._emitter._z = self._x, self._y, self._z
    return self._emitter
end
function Player.m:playSound(name) return self:getEmitter():playSound(name) end

-- ---------------------------------------------------------------- sons (R3 §4)
local Emitter = Strict.class("FMODSoundEmitter")
Stubs.Emitter = Emitter
local soundId = 0

function Stubs.newEmitter(proc, x, y, z, parent)
    return Emitter.new({ _proc = proc, _x = x or 0, _y = y or 0, _z = z or 0, _parent = parent, _playing = {} })
end

local function nextSound()
    soundId = soundId + 1
    return soundId
end

-- relayé aux autres clients à moins de 70 cases, et joué ici (sur le serveur : rien)
function Emitter.m:playSound(name)
    local p = self._proc
    if type(name) ~= "string" then error("playSound : nom de son attendu", 2) end
    if p.isServer then p.stats.serverSounds = p.stats.serverSounds + 1; return 0 end
    local x, y, z = self._x, self._y, self._z
    if self._parent then x, y, z = self._parent._x, self._parent._y, self._parent._z end
    p.H:soundPlayed(p, name, x, y, z, "local")
    p.H:relaySound(p, name, x, y, z, self._parent)
    local id = nextSound()
    self._playing[id] = name
    return id
end
-- local seulement (surcharge à 3 arguments, R3 §4.2)
function Emitter.m:playSoundImpl(name, a, b)
    local p = self._proc
    if type(name) ~= "string" then error("playSoundImpl : nom de son attendu", 2) end
    if p.isServer then return 0 end
    p.H:soundPlayed(p, name, self._x, self._y, self._z, "local")
    local id = nextSound()
    self._playing[id] = name
    return id
end
function Emitter.m:playClip(clip, parent) return self:playSoundImpl(tostring(clip), false, parent) end
function Emitter.m:setPos(x, y, z) self._x, self._y, self._z = x, y, z end
function Emitter.m:stopSound(id) self._playing[id] = nil; return 0 end
function Emitter.m:stopSoundByName(name)
    for id, n in pairs(self._playing) do if n == name then self._playing[id] = nil end end
    return 0
end
function Emitter.m:stopAll() self._playing = {} end
function Emitter.m:isPlaying(id) return self._playing[id] ~= nil end
function Emitter.m:isEmpty() for _ in pairs(self._playing) do return false end return true end
function Emitter.m:tick() end
function Emitter.m:setVolume() end
function Emitter.m:setVolumeAll() end

local World = Strict.class("IsoWorld")
function World.m:getFreeEmitter(x, y, z) return Stubs.newEmitter(self._proc, x, y, z, nil) end
function World.m:getCell() return self._proc.cell end
-- (0.9.0) zones de la carte (IsoWorld.getMetaGrid():getZonesAt, comme la cueillette du jeu) : H.zones = { { x1, y1, x2,
-- y2, "TownZone" }, ... } ; aucune par défaut (les bois). Les reposoirs des sauvages n'en laissent pas en ville.
local MetaGrid = Strict.class("IsoMetaGrid")
local Zone = Strict.class("Zone")
function Zone.m:getType() return self._type end
function MetaGrid.m:getZonesAt(x, y, z)
    local out = {}
    for _, zn in ipairs(self._proc.H.zones or {}) do
        if x >= zn[1] and x <= zn[3] and y >= zn[2] and y <= zn[4] then table.insert(out, Zone.new({ _proc = self._proc, _type = zn[5] })) end
    end
    return W.list(self._proc, out)
end
function World.m:getMetaGrid() return MetaGrid.new({ _proc = self._proc }) end
-- (0.10.20) cellules de la carte, comme le jeu 42.23.0 : la grille va de -250 à 250 (ici -10 à 10), seules les
-- cellules de la carte chargée ont des données (ici 0 à 3, de 250 cases : la carte de 1000 cases du banc)
function MetaGrid.m:getMinX() return -10 end
function MetaGrid.m:getMinY() return -10 end
function MetaGrid.m:getMaxX() return 10 end
function MetaGrid.m:getMaxY() return 10 end
function MetaGrid.m:getCellData(x, y)
    if x >= 0 and x <= 3 and y >= 0 and y <= 3 then return Strict.static("IsoMetaCell", {}, self._proc.name) end
    return nil
end

-- ---------------------------------------------------------------- dessin (clients ; repris de sim_dbl.lua)
local InventoryItem = Strict.class("InventoryItem")
function InventoryItem.m:isFavorite() return self._favorite == true end
function InventoryItem.m:getFullType() return self._ft end
-- modèle dessiné (InventoryItem.getWorldStaticItem : modData.worldStaticModel posé par setWorldStaticModel, sinon
-- celui du script de l'objet) ; échelle (setWorldScale, appliquée par ItemModelRenderer.renderMain)
function InventoryItem.m:setWorldStaticModel(name)
    if type(name) ~= "string" then error("setWorldStaticModel(nom)", 2) end
    self._wsm = name
end
function InventoryItem.m:getWorldStaticItem() return self._wsm or self._ft end
function InventoryItem.m:setWorldScale(k) self._scale = k end
Stubs.InventoryItem = InventoryItem

-- ---------------------------------------------------------------- inventaire (histoire de la 0.4 : la lettre de départ)
-- Un objet créé par ItemContainer:AddItem(nom) a sa ModData ; le jeu appelle alors la fonction OnCreate de son
-- script (Item.InstanceItem → InventoryItem.initialiseItem → LuaManager.getFunctionObject) : le banc le fait si
-- H.itemOnCreate[nom complet] donne le nom de la fonction (« Table.SousTable.fonction »).
function InventoryItem.m:getType() return (self._ft:gsub("^[^.]*%.", "")) end
function InventoryItem.m:getModData() self._md = self._md or {}; return self._md end
function InventoryItem.m:hasModData()
    if not self._md then return false end
    for _ in pairs(self._md) do return true end
    return false
end
function InventoryItem.m:getID() return self._uid end

local ItemContainer = Strict.class("ItemContainer")
Stubs.ItemContainer = ItemContainer
-- numéros d'objets réalistes (relecture 0.5, point 1) : le jeu les tire entre 1 233 423 et 2 147 483 645
-- (InventoryItemFactory.CreateItem), bien au-delà de ce que Net.num accepte (1e7)
local itemUid = 734512908
local ITEM_STEP = 104729
function Stubs.newItem(proc, ft, md)
    itemUid = itemUid + ITEM_STEP
    return InventoryItem.new({ _proc = proc, _ft = ft, _md = md, _uid = itemUid })
end
local function resolve(env, path)
    local v = env
    for part in string.gmatch(path, "[^.]+") do
        if type(v) ~= "table" then return nil end
        v = rawget(v, part)
    end
    return v
end
function ItemContainer.m:AddItem(x)
    local item = x
    if type(x) == "string" then
        if not x:find(".", 1, true) then error("AddItem : nom complet « Module.Objet » attendu, reçu " .. x, 2) end
        item = Stubs.newItem(self._proc, x)
        local fnName = self._proc.H.itemOnCreate and self._proc.H.itemOnCreate[x]
        if fnName then
            local fn = resolve(self._proc.env, fnName)
            if type(fn) ~= "function" then error("OnCreate " .. fnName .. " introuvable pour " .. x, 2) end
            local ok, err = xpcall(fn, debug.traceback, item)
            if not ok then self._proc:luaError("OnCreate de " .. x, err) end
        end
    elseif not Strict.instanceof(x, "InventoryItem") then
        error("AddItem : nom ou objet attendu", 2)
    end
    table.insert(self._items, item)
    item._container = self
    return item
end
function ItemContainer.m:getItems() return W.list(self._proc, self._items) end
function ItemContainer.m:getCountType(t)
    local n = 0
    for _, it in ipairs(self._items) do if it._ft == t or it:getType() == t then n = n + 1 end end
    return n
end
-- 0.10.15 : « Module.Objet » ou « Objet », sacs compris (le jeu : ItemContainer.containsTypeRecurse)
function ItemContainer.m:containsTypeRecurse(t)
    for _, it in ipairs(self._items) do
        if it._ft == t or it:getType() == t then return true end
        if it._inv and it._inv:containsTypeRecurse(t) then return true end
    end
    return false
end
function ItemContainer.m:contains(it, deep) for _, v in ipairs(self._items) do if v == it then return true end end return false end
-- 0.5 : chercher par numéro (ClientCommands.lua : getItemWithID), parcourir (getAllEvalRecurse), retirer (Remove)
function ItemContainer.m:getItemWithID(id)
    -- le jeu prend un int : un nombre à virgule venu de Lua y est tronqué (cast Java)
    if type(id) == "number" and id ~= math.floor(id) then id = (id >= 0) and math.floor(id) or -math.floor(-id) end
    for _, v in ipairs(self._items) do if v._uid == id then return v end end
    return nil
end
function ItemContainer.m:getItemWithIDRecursiv(id) return self:getItemWithID(id) end
function ItemContainer.m:getAllEvalRecurse(fn)
    if type(fn) ~= "function" then error("getAllEvalRecurse : fonction attendue", 2) end
    local out = {}
    for _, v in ipairs(self._items) do if fn(v) then table.insert(out, v) end end
    return W.list(self._proc, out)
end
function ItemContainer.m:Remove(it)
    for i, v in ipairs(self._items) do
        if v == it then table.remove(self._items, i); it._container = nil; return end
    end
    error("Remove : objet absent de ce conteneur", 2)
end
function InventoryItem.m:getContainer() return self._container end
-- (0.9.0) objets à usages (Drainable : UseDelta, ReplaceOnDeplete) : Use retire un usage ; au dernier, l'objet laisse sa
-- place à son remplaçant (la jarre vide). UseAndSync (serveur, comme server/BuildingObjects/ISBuildUtil.lua) fait de même
-- dans l'inventaire du propriétaire chez lui ; noté dans H.useLog.
local DRAIN = { ["DragonBloodline.DBL_LardSalve"] = { uses = 3, replace = "Base.ClayJar" } }
function InventoryItem.m:Use()
    local spec = DRAIN[self._ft]
    if not spec then error("Use : objet sans usages dans le banc (" .. tostring(self._ft) .. ")", 2) end
    self._uses = (self._uses or spec.uses) - 1
    if self._uses <= 0 and self._container then
        local c = self._container
        c:Remove(self)
        c:AddItem(spec.replace)
    end
end
function InventoryItem.m:UseAndSync()
    local proc = self._proc
    if not proc.isServer then error("UseAndSync chez un joueur : le serveur décide des usages", 2) end
    local owner = self._container and self._container._owner
    local uid = self._uid
    self:Use()
    proc.H.useLog = proc.H.useLog or {}
    table.insert(proc.H.useLog, { t = proc.H.now, uid = uid, user = owner and owner._user })
    local c = owner and proc.H:clientOf(owner)
    local inv = c and c.localPlayer and c.localPlayer:getInventory()
    local mine = inv and inv:getItemWithID(uid)
    if mine then mine:Use() end
end
function InventoryItem.m:getFullType() return self._ft end
function InventoryItem.m:getDisplayName() return "DisplayName_" .. self._ft end
-- 42.22 : hasTag prend un ItemTag (ItemTag.HAS_METAL) ; une chaîne plante dans le jeu (relecture 0.5, point 2)
function InventoryItem.m:hasTag(t)
    if type(t) ~= "table" or not t._itemTag then error("hasTag : ItemTag attendu (ItemTag.HAS_METAL), reçu " .. tostring(t), 2) end
    return (self._tags or {})[t.name] == true
end
-- nourriture (Food) : type d'aliment du script (FoodType), valeur nourrissante (HungerChange), pourri
local Food = Strict.class("Food", InventoryItem)
Stubs.Food = Food
function Food.m:getFoodType() return self._foodType end
function Food.m:getHungerChange() return self._hunger end
function Food.m:isRotten() return self._rotten == true end
-- Le même objet (même numéro) dans l'inventaire du joueur chez lui et dans sa copie du serveur (le jeu garde les
-- deux d'accord). spec : { ft, foodType, hunger, rotten, tags, class = "Food" ou "InventoryItem" }.
function Stubs.giveItem(H, client, spec)
    itemUid = itemUid + ITEM_STEP
    local made = {}
    for _, owner in ipairs({ client.localPlayer, H.server.players[client.spec.id] }) do
        local cls = (spec.class == "InventoryItem") and InventoryItem or Food
        local it = cls.new({ _proc = owner._proc, _ft = spec.ft, _uid = itemUid, _foodType = spec.foodType, _hunger = spec.hunger,
                             _rotten = spec.rotten == true, _tags = spec.tags or {} })
        local inv = owner:getInventory()
        table.insert(inv._items, it)
        it._container = inv
        table.insert(made, it)
    end
    return made[1], made[2], itemUid
end

local GameVersion = Strict.class("GameVersion")
function GameVersion.m:getMajor() return 42 end
function GameVersion.m:getMinor() return self._proc.H.game end

local Core = Strict.class("Core")
function Core.m:getGameVersion() return GameVersion.new({ _proc = self._proc }) end
local KEYMAP = { Forward = 17, Backward = 31, Left = 30, Right = 32, Run = 42, Sprint = 219 }
Stubs.KEYMAP = KEYMAP
function Core.m:getKey(n) return KEYMAP[n] or 0 end
function Core.m:getAltKey(n) return 0 end
function Core.m:getScreenWidth() return 1920 end
function Core.m:getScreenHeight() return 1080 end
function Core.m:getOptionSoundVolume() return 8 end
-- couleurs « bon » et « mauvais » d'origine (0.10.32)
local function color(r, g, b) return { getR = function() return r end, getG = function() return g end, getB = function() return b end } end
function Core.m:getGoodHighlitedColor() return color(0, 1, 0) end
function Core.m:getBadHighlitedColor() return color(1, 0, 0) end
function Core.m:isOption3DGroundItem() return self._proc.opt3D end

local Climate = Strict.class("ClimateManager")
function Climate.m:getDayLightStrength() return 0.8 end
function Climate.m:getFogIntensity() return 0.3 end
function Climate.m:getAmbient() return 0.7 end
function Climate.m:getWindAngleRadians() return 1.0 end
function Climate.m:getWindIntensity() return 0.4 end

local GameTime = Strict.class("GameTime")
function GameTime.m:getWorldAgeHours() return self._proc.H:worldHours() end
function GameTime.m:getTimeOfDay() return (self._proc.H:worldHours() + 9) % 24 end
function GameTime.m:getHour() return math.floor((self._proc.H:worldHours() + 9) % 24) end
function GameTime.m:getMinutes() return math.floor(self._proc.H:worldHours() * 60) % 60 end

local ServerOptions = Strict.class("ServerOptions")
function ServerOptions.m:getBoolean(n) return self._proc.H.serverOptions[n] == true end
function ServerOptions.m:getInteger(n) return self._proc.H.serverOptions[n] or 0 end

local function pngSize(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local head = f:read(24); f:close()
    if not head or #head < 24 then return nil end
    local function u32(i) local a, b, c, d = head:byte(i, i + 3); return ((a * 256 + b) * 256 + c) * 256 + d end
    return u32(17), u32(21)
end
local Texture = Strict.class("Texture")
function Texture.m:getXStart() return 0 end
function Texture.m:getXEnd() return 1 end
function Texture.m:getYStart() return 0 end
function Texture.m:getYEnd() return 1 end
function Texture.m:getWidth() return self._w end
function Texture.m:getHeight() return self._h end
function Texture.m:getWidthOrig() return self._wo or self._w end
function Texture.m:getHeightOrig() return self._ho or self._h end
function Texture.m:getOffsetX() return self._ox or 0 end
function Texture.m:getOffsetY() return self._oy or 0 end
function Texture.m:getName() return self._path end
local FIRE_TEX = { DBL_FlameAtlas = true, DBL_SmokeAtlas = true, DBL_Glow = true, DBL_Streak = true,
                   DBL_Ember = true, DBL_Scorch = true, DBL_Ring = true }

local Renderer = Strict.class("SpriteRenderer")
local function anomaly(p, msg)
    table.insert(p.anomalies, msg)
    error(msg, 3)
end
function Renderer.m:render(...)
    local p = self._proc
    local n = select("#", ...)
    if n ~= 10 and n ~= 21 then anomaly(p, "render : " .. n .. " arguments (10 ou 21 attendus)") end
    if n == 21 then
        if not p.additive then anomaly(p, "quad du feu dessiné hors du mode additif") end
        p.frame.quads21 = p.frame.quads21 + 1
    else
        if p.additive then anomaly(p, "image ordinaire dessinée en mode additif") end
        local t, x, y, w, h = ...
        table.insert(p.frame.draws2D, { path = t and t._path, x = x, y = y, w = w, h = h })
    end
end
function Renderer.m:setDoAdditive(v)
    local p = self._proc
    if type(v) ~= "boolean" then anomaly(p, "setDoAdditive(booléen)") end
    if v == p.additive then anomaly(p, "setDoAdditive(" .. tostring(v) .. ") deux fois de suite") end
    p.additive = v
end
function Renderer.m:getDoAdditive() return self._proc.additive end

local LightSource = Strict.class("IsoLightSource")
local LampList = W.ArrayList

-- ---------------------------------------------------------------- installation des globales
local EVENTS = {
    "OnTick", "OnTickEvenPaused", "OnRenderTick", "OnPlayerUpdate", "OnPlayerMove", "OnCreatePlayer",
    "OnPlayerDeath", "OnCharacterDeath", "OnZombieDead", "OnZombieUpdate", "OnKeyPressed", "OnKeyStartPressed",
    "OnKeyKeepPressed", "OnPreUIDraw", "OnPostUIDraw", "OnPostRender", "RenderOpaqueObjectsInWorld",
    "OnFillWorldObjectContextMenu", "OnFillInventoryObjectContextMenu", "OnSave", "OnPostSave", "OnGameStart",
    "OnLoad", "OnGameBoot", "OnInitGlobalModData", "OnReceiveGlobalModData", "OnClientCommand",
    "OnServerCommand", "OnServerStarted", "OnGameTimeLoaded", "OnConnected", "OnDisconnect", "OnConnectFailed",
    "EveryOneMinute", "EveryTenMinutes", "EveryHours", "EveryDays", "OnInitWorld", "OnNewGame", "OnPreMapLoad",
    "OnPostMapLoad", "OnMainMenuEnter", "OnResetLua", "OnWeaponSwing", "OnWeaponHitCharacter", "OnObjectAdded",
    "OnEnterVehicle", "OnExitVehicle", "OnDawn", "OnDusk", "LoadGridsquare", "ReuseGridsquare",
    "OnServerStartSaving", "OnServerFinishSaving", "OnClimateTick", "OnAIStateChange", "OnContainerUpdate",
}
Stubs.EVENTS = EVENTS
-- butin (IsoWorld.init, histoire de la 0.4 : DBL_LoreLoot.lua)
for _, e in ipairs({ "OnPreDistributionMerge", "OnDistributionMerge", "OnPostDistributionMerge" }) do table.insert(EVENTS, e) end
-- cueillette (0.9.0 : DBL_Forage.lua) : événements déclarés par le jeu (zombie/Lua/LuaEventManager.class, 42.22.2) et
-- déclenchés par forageSystem.init (shared/Foraging/forageSystem.lua l. 711-728)
for _, e in ipairs({ "OnLoadMapZones", "OnLoadedMapZones", "preAddForageDefs", "preAddSkillDefs", "preAddCatDefs",
                     "preAddZoneDefs", "preAddItemDefs", "onAddForageDefs" }) do table.insert(EVENTS, e) end
-- radio (0.10.0 : DBL_RadioServer.lua) : déclenché par ZomboidRadio.Init au chargement du monde (le serveur et le solo ;
-- media/lua/server/radio/ISDynamicRadio.lua l. 156, ISWeatherChannel.lua l. 98) ; cassettes : ISRecordedMedia.lua l. 31
for _, e in ipairs({ "OnLoadRadioScripts", "OnInitRecordedMedia" }) do table.insert(EVENTS, e) end

local function newEvents(proc)
    local known = {}
    for _, n in ipairs(EVENTS) do known[n] = true end
    local ev = {}
    return setmetatable(ev, { __index = function(t, k)
        if not known[k] then
            error("événement inconnu Events." .. tostring(k) .. " (le jeu n'a pas cet événement ; sinon l'ajouter à EVENTS dans tests/mp/pz_stubs.lua)", 2)
        end
        local e = {
            Add = function(f)
                if type(f) ~= "function" then error("Events." .. k .. ".Add : fonction attendue", 2) end
                proc.handlers[k] = proc.handlers[k] or {}
                table.insert(proc.handlers[k], f)
            end,
            Remove = function(f)
                local l = proc.handlers[k] or {}
                for i = #l, 1, -1 do if l[i] == f then table.remove(l, i) end end
            end,
        }
        rawset(t, k, e)
        return e
    end })
end

-- Fonction qui n'a pas de sens sur le serveur (rendu, touches…) : plante avec un message clair.
local function serverForbidden(name)
    return function()
        error(name .. " appelé sur le serveur (pas de rendu, de touches ni de texte au-dessus des têtes, R1 §8.12)", 2)
    end
end

local function ownSquare(proc, sq, what)
    if not (Strict.instanceof(sq, "IsoGridSquare") and sq._proc == proc) then
        error(what .. " : case invalide ou d'un autre processus (" .. tostring(sq) .. ")", 3)
    end
end

function Stubs.install(proc)
    local H = proc.H
    local g = proc.env
    local isServer, isClientP = proc.isServer, proc.isClient

    -- environnement de base (voir process.lua pour la bibliothèque Lua)
    g.Events = newEvents(proc)
    g.isClient = function() return isClientP end
    g.isServer = function() return isServer end
    g.isCoopHost = function() return proc.coopHost == true end
    g.isMultiplayer = function() return true end
    g.getDebug = function() return true end
    g.isGamePaused = function() return false end
    g.getText = function(k, ...) return k end
    -- étiquettes d'objets (42.22 : ItemTag.HAS_METAL, une table du jeu ; hasTag n'accepte qu'elles)
    g.ItemTag = { HAS_METAL = { _itemTag = true, name = "base:hasmetal" } }
    g.getTimestampMs = function() return math.floor(H.now + proc.clockOffset) end
    g.getTimestamp = function() return math.floor((H.now + proc.clockOffset) / 1000) end
    g.ZombRand = function(a, b)
        if b == nil then
            if a <= 0 then return 0 end
            return proc.rng.int(0, math.floor(a) - 1)
        end
        if b <= a then return math.floor(a) end
        return proc.rng.int(math.floor(a), math.floor(b) - 1)
    end
    g.ZombRandFloat = function(a, b) return a + (b - a) * proc.rng.float() end
    g.getGameTime = function() return GameTime.new({ _proc = proc }) end
    g.SandboxVars = proc.sandbox
    g.getServerOptions = function() return ServerOptions.new({ _proc = proc }) end
    g.getClimateManager = function() return Climate.new({ _proc = proc }) end
    g.getCore = function() return Core.new({ _proc = proc }) end
    -- volume par son (0.10.31) : aucun son dans ce banc, voir test_volume.lua
    g.GameSounds = { getCategories = function() return { size = function() return 0 end } end }
    g.SystemDisabler = { getEnableAdvancedSoundOptions = function() return true end }
    g.instanceof = function(o, c) return Strict.instanceof(o, c) end
    g.BodyPartType = BPT
    local perk = Perk.new({ _proc = proc, _name = "DBL_DragonHandling" })
    local perkMax = Perk.new({ _proc = proc, _name = "MAX" })
    g.Perks = Strict.static("Perks", {
        MAX = perkMax,
        FromString = function(id) if id == "DBL_DragonHandling" then return perk end return perkMax end,
    }, proc.name)
    -- addXp / addXpNoMultiplier (LuaManager$GlobalObject) : serveur → GameServer.addXp (XP posée sur sa copie,
    -- renvoyée au joueur chaque seconde) ; client en multijoueur → rien (recherche 09 § A.6)
    local function serverXp(player, pk, n, noMult, what)
        if not (Strict.instanceof(player, "IsoPlayer") and player._proc == proc) then error(what .. " : joueur invalide", 3) end
        if pk ~= perk then error(what .. " : compétence inconnue", 3) end
        if type(n) ~= "number" then error(what .. " : montant", 3) end
        if isClientP then
            proc.stats.clientAddXp = (proc.stats.clientAddXp or 0) + 1
            return
        end
        if not player._inWorld then
            -- isExistInTheWorld faux : le jeu ne fait rien (XP perdue), noté pour les scénarios
            table.insert(H.xpLost, { t = H.now, user = player._user, n = n, noMult = noMult == true })
            return
        end
        local final = noMult and n or n * (BOOST_MULT[math.min(3, player._boost)] or 0.25)
        player._xp = math.min(PERK_TOTAL[10], player._xp + final)
        table.insert(H.xpLog, { t = H.now, user = player._user, n = n, final = final, noMult = noMult == true })
    end
    g.addXp = function(player, pk, n) serverXp(player, pk, n, false, "addXp") end
    -- 0.5 : sendRemoveItemFromContainer (serveur seulement, comme ClientCommands.lua) : le jeu du joueur retire aussi
    -- l'objet (même numéro) de son inventaire ; noté dans H.itemRemovals
    g.sendRemoveItemFromContainer = function(container, item)
        if not isServer then error("sendRemoveItemFromContainer chez un joueur", 2) end
        if not (Strict.instanceof(container, "ItemContainer") and Strict.instanceof(item, "InventoryItem")) then
            error("sendRemoveItemFromContainer(conteneur, objet)", 2)
        end
        if container:contains(item) then error("sendRemoveItemFromContainer : objet encore dans le conteneur", 2) end
        local owner = container._owner
        H.itemRemovals = H.itemRemovals or {}
        table.insert(H.itemRemovals, { t = H.now, uid = item._uid, user = owner and owner._user })
        local c = owner and H.clientByUser[owner._user]
        local inv = c and c.localPlayer and c.localPlayer:getInventory()
        if inv then
            for i, v in ipairs(inv._items) do
                if v._uid == item._uid then table.remove(inv._items, i); v._container = nil; break end
            end
        end
    end
    -- 0.10.26 : mains envoyées aux jeux ; noté dans H.equips
    g.sendEquip = function(player)
        if not isServer then error("sendEquip chez un joueur", 2) end
        H.equips = H.equips or {}
        table.insert(H.equips, { t = H.now, user = player._user, hand = player._hand })
    end
    g.addXpNoMultiplier = function(player, pk, n) serverXp(player, pk, n, true, "addXpNoMultiplier") end
    g.Keyboard = { KEY_UP = 200, KEY_DOWN = 208, KEY_LEFT = 203, KEY_RIGHT = 205, KEY_SPACE = 57, KEY_E = 18,
                   KEY_F = 33, KEY_Q = 16, KEY_R = 19, KEY_ESCAPE = 1, KEY_RETURN = 28 }
    g.IsoFlagType = { burning = "burning", smoke = "smoke", water = "water", exterior = "exterior",
                      solidfloor = "solidfloor", solid = "solid", solidtrans = "solidtrans" }

    -- ModData : une copie par processus (R1 §3)
    local md = proc.modData
    g.ModData = Strict.static("ModData", {
        getOrCreate = function(tag) md[tag] = md[tag] or {}; return md[tag] end,
        get = function(tag) return md[tag] end,
        exists = function(tag) return md[tag] ~= nil end,
        create = function(tag) md[tag] = {}; return md[tag] end,
        add = function(tag, t) md[tag] = t end,
        remove = function(tag) md[tag] = nil end,
        getTableNames = function() local l = {}; for k in pairs(md) do table.insert(l, k) end; return W.list(proc, l) end,
        transmit = function(tag) H:transmitModData(proc, tag) end,
        request = function(tag)
            if isServer then error("ModData.request : can only request from Client", 2) end
            H:requestModData(proc, tag)
        end,
    }, proc.name)

    -- traits : objets propres à chaque processus (registres chargés des deux côtés, R1 §4)
    local traits = {}
    g.ResourceLocation = Strict.static("ResourceLocation", {
        of = function(s) return ResLoc.new({ _proc = proc, _s = s }) end }, proc.name)
    g.CharacterTrait = Strict.static("CharacterTrait", {
        get = function(rl)
            local id = Strict.isGameObject(rl) and rl._s or rl
            if type(id) ~= "string" then error("CharacterTrait.get : ResourceLocation attendue", 2) end
            if id ~= "dragonbloodline:dragonrider" then return nil end
            traits[id] = traits[id] or Trait.new({ _proc = proc, _id = id })
            return traits[id]
        end,
        register = function() end,
    }, proc.name)

    -- monde, cases, feux
    g.getCell = function() return proc.cell end
    -- (0.9.0) mods actifs (getActivatedMods) : H.activeMods = { "KnoxParachute", ... } ; aucun par défaut
    g.getActivatedMods = function() return W.list(proc, H.activeMods or {}) end
    g.getWorld = function() return World.new({ _proc = proc }) end
    -- (0.10.20) bornes de la grille comme le jeu 42.23.0 (tout le monde possible, pas la carte chargée)
    g.getCellMinX, g.getCellMinY = function() return -10 end, function() return -10 end
    g.getCellMaxX, g.getCellMaxY = function() return 10 end, function() return 10 end
    g.getCellSizeInSquares = function() return 250 end
    g.getSoundManager = function() return Strict.static("SoundManager", {}, proc.name) end
    g.IsoFire = Strict.static("IsoFire", {
        new = function(cell, sq)
            if cell ~= proc.cell then error("IsoFire.new : cellule d'un autre processus", 2) end
            ownSquare(proc, sq, "IsoFire.new")
            return W.IsoFire.new({ _proc = proc, _perm = true })
        end,
        -- IsoFire.CanAddFire : pas d'eau, pas déjà en feu, quelque chose dessus ; sans « n'importe où »,
        -- seulement ce qui brûle seul (les arbres) ; option serveur NoFire (R3 §1.4)
        CanAddFire = function(sq, anywhere)
            if sq == nil then return false end
            ownSquare(proc, sq, "CanAddFire")
            if H.serverOptions.NoFire then return false end
            if sq._flags.burning or sq._flags.water then return false end
            local something = #sq._objs > 0 or sq._z == 0
            if anywhere then return something end
            return sq:getTree() ~= nil
        end,
    }, proc.name)
    g.IsoFireManager = Strict.static("IsoFireManager", {
        -- R3 §1.1 : sur un client, StartFire ne fait rien (avertissement avec 5 arguments)
        StartFire = function(...)
            local n = select("#", ...)
            local cell, sq, ignite, fs, life = ...
            if n ~= 4 and n ~= 5 then error("IsoFireManager.StartFire : 4 ou 5 arguments, reçu " .. n, 2) end
            if cell ~= proc.cell then error("StartFire : cellule d'un autre processus ou nil", 2) end
            ownSquare(proc, sq, "StartFire")
            if type(ignite) ~= "boolean" or type(fs) ~= "number" or (n == 5 and type(life) ~= "number") then
                error("StartFire(cellule, case, booléen, nombre[, nombre]) : types", 2)
            end
            table.insert(H.startFireCalls, { t = H.now, proc = proc.name, x = sq._x, y = sq._y, z = sq._z, n = n })
            if isClientP then
                proc.stats.clientStartFire = proc.stats.clientStartFire + 1
                if n == 5 then proc:log("WARN : The StartFire function was called on Client") end
                return
            end
            H:serverStartFire(proc, sq, ignite, fs, n == 5 and life or 0)
        end,
    }, proc.name)

    g.IsoLightSource = Strict.static("IsoLightSource", { new = function(x, y, z, r, gg, b, radius, life)
        for _, v in ipairs({ x, y, z, radius, life }) do
            if v ~= math.floor(v) then error("IsoLightSource.new : entier attendu", 2) end
        end
        for _, v in ipairs({ r, gg, b }) do
            if v < 0 or v > 1 then error("IsoLightSource.new : couleur hors de 0..1", 2) end
        end
        if life <= 0 then error("IsoLightSource sans vie : lumière permanente", 2) end
        if isServer then proc.stats.serverLights = proc.stats.serverLights + 1 end
        return LightSource.new({ _proc = proc, _life = life })
    end }, proc.name)

    -- joueurs
    g.getSpecificPlayer = function(i) if i == 0 then return proc.localPlayer end return nil end
    g.getPlayer = function() return proc.localPlayer end
    g.getNumActivePlayers = function() return proc.localPlayer and 1 or 0 end
    g.IsoPlayer = Strict.static("IsoPlayer", {
        getPlayers = function() return W.list(proc, proc.localPlayer and { proc.localPlayer } or {}) end,
    }, proc.name)
    g.getOnlinePlayers = function()
        local l = {}
        for _, p in pairs(proc.players) do
            if not p._gone then table.insert(l, p) end
        end
        table.sort(l, function(a, b) return a._id < b._id end)
        return W.list(proc, l)
    end
    g.getPlayerByOnlineID = function(id)
        local p = proc.players[id]
        if p and not p._gone then return p end
        return nil
    end
    g.getPlayerFromUsername = function(u)
        for _, p in pairs(proc.players) do if p._user == u and not p._gone then return p end end
        return nil
    end

    -- réseau (R1 §2)
    g.sendClientCommand = function(a, b, c, d)
        local player, module, cmd, args
        if type(a) == "string" then
            module, cmd, args = a, b, c
            if isServer then error("sendClientCommand : IllegalStateException(\"can't call this function on the server\")", 2) end
            player = proc.localPlayer
        else
            player, module, cmd, args = a, b, c, d
            if isServer then
                -- sur le serveur, la version à 4 arguments déclenche OnClientCommand tout de suite
                local copy = U.netCopy(args)
                proc:fire("OnClientCommand", module, cmd, player, copy)
                return
            end
            if not (Strict.instanceof(player, "IsoPlayer") and player._proc == proc and player._kind == "local") then
                proc.stats.ccNotLocal = proc.stats.ccNotLocal + 1
                return                 -- joueur nil ou pas local : rien (R1 §2.1)
            end
        end
        if type(module) ~= "string" or type(cmd) ~= "string" then error("sendClientCommand : module et commande en chaînes", 2) end
        if not proc.connected then return end
        if proc.creatingPlayer then
            H.net:lostAtCreate(proc, module, cmd)   -- perdue, comme dans le vrai jeu (harness.lua, connexion)
            return
        end
        H.net:clientCommand(proc, player, module, cmd, args)
    end
    g.sendServerCommand = function(a, b, c, d)
        if not isServer then
            proc.stats.scOnClient = proc.stats.scOnClient + 1
            return                     -- seulement si GameServer.server (R1 §2.1)
        end
        if type(a) == "string" then
            H.net:serverCommand(proc, nil, a, b, c)
        else
            if not (Strict.instanceof(a, "IsoPlayer") and a._proc == proc) then
                error("sendServerCommand : joueur du serveur attendu", 2)
            end
            local target = H:clientOf(a)
            if target and not a._gone then H.net:serverCommand(proc, target, b, c, d) end
        end
    end
    local function vargs(...)
        local t, n = {}, select("#", ...)
        for i = 1, n, 2 do
            local k, v = select(i, ...)
            t[k] = v
        end
        return t
    end
    g.sendClientCommandV = function(player, module, cmd, ...) return g.sendClientCommand(player, module, cmd, vargs(...)) end
    g.sendServerCommandV = function(module, cmd, ...) return g.sendServerCommand(module, cmd, vargs(...)) end
    -- blessures envoyées par le serveur (R3 §3.2) ; sans effet ailleurs
    g.sendDamage = function(player)
        if not isServer then return end
        if Strict.instanceof(player, "IsoPlayer") and player._proc == proc then H:sendDamage(player, "sendDamage") end
    end
    g.syncBodyPart = function(part, mask)
        if not isServer then return end
        if Strict.instanceof(part, "BodyPart") and part._proc == proc then
            local owner = H:serverPlayerOfBodyDamage(part._bd)
            if owner then H:sendDamage(owner, "syncBodyPart") end
        end
    end
    g.sendPlayerExtraInfo = function()
        H:violation(proc, "sendPlayerExtraInfo : noclip envoyé au serveur → expulsion (R2 §5)")
    end
    g.addVariableToSyncList = function(k) proc.syncVars[k] = true end
    g.addSound = function(src, x, y, z, radius, volume)
        table.insert(H.noises, { t = H.now, proc = proc.name, x = x, y = y, radius = radius })
    end
    g.playServerSound = function(name, sq)
        if not isServer then return end
        H:relaySoundFromServer(name, sq._x, sq._y, sq._z, 10)
    end
    -- objet ajouté par le serveur à un conteneur (server/ClientCommands.lua) : le jeu du propriétaire reçoit une
    -- copie (ModData comprise) ; noté dans H.itemSends. Sur un client : noté aussi, sans effet.
    g.sendAddItemToContainer = function(container, item)
        if not (Strict.instanceof(container, "ItemContainer") and container._proc == proc) then
            error("sendAddItemToContainer : conteneur de ce processus attendu", 2)
        end
        if not (Strict.instanceof(item, "InventoryItem") and item._proc == proc) then
            error("sendAddItemToContainer : objet de ce processus attendu", 2)
        end
        H.itemSends = H.itemSends or {}
        table.insert(H.itemSends, { t = H.now, proc = proc.name, ft = item._ft,
                                    user = container._owner and container._owner._user })
        if not isServer then return end
        local owner = container._owner
        local c = owner and H:clientOf(owner)
        if c and c.localPlayer then
            c.localPlayer:getInventory():AddItem(Stubs.newItem(c, item._ft, U.deepcopy(item._md or {})))
        end
    end

    if isServer then
        -- pas de rendu, de touches, de texte au-dessus des têtes ni de menus sur le serveur
        g.isKeyDown = serverForbidden("isKeyDown")
        g.getRenderer = serverForbidden("getRenderer")
        g.getTexture = serverForbidden("getTexture")
        g.Render3DItem = serverForbidden("Render3DItem")
        g.instanceItem = serverForbidden("instanceItem")
        g.isoToScreenX = serverForbidden("isoToScreenX")
        g.isoToScreenY = serverForbidden("isoToScreenY")
        g.HaloTextHelper = setmetatable({}, { __index = function(_, k)
            return serverForbidden("HaloTextHelper." .. tostring(k)) end })
        return
    end

    -- ---------------------------------------------------------- client seulement
    g.isKeyDown = function(k) return proc.keys[k] == true end
    g.getFileReader = function() return nil end   -- ModOptions.ini : voir sim_reglages.lua
    g.getFileWriter = function() return nil end
    g.PZAPI = { ModOptions = Strict.static("ModOptions", { create = function(self, id, name)
        return Strict.static("ModOptions.options", {
            addKeyBind = function(_, kid, kname, key) return Strict.static("ModOptions.keyBind", {
                getValue = function() return key end }, proc.name) end,
            addTickBox = function(_, kid, kname, v) return Strict.static("ModOptions.tickBox", {
                getValue = function() return v end }, proc.name) end,
        }, proc.name)
    end }, proc.name) }
    g.UIFont = { Small = "Small", Medium = "Medium", Large = "Large" }
    g.getTextManager = function()
        return Strict.static("TextManager", {
            DrawStringCentre = function(_, font, x, y, text, r, gg, b, a)
                if font ~= "Small" or type(x) ~= "number" or type(y) ~= "number" or type(text) ~= "string" then
                    anomaly(proc, "DrawStringCentre(police, x, y, texte, r, g, b, a)")
                end
                proc.frame.labels = proc.frame.labels or {}
                table.insert(proc.frame.labels, text)
            end,
            -- ligne A au-dessus du cavalier (0.5) : morceaux colorés avec leur ombre noire
            DrawString = function(_, font, x, y, text, r, gg, b, a)
                if font ~= "Small" or type(x) ~= "number" or type(y) ~= "number" or type(text) ~= "string" then
                    anomaly(proc, "DrawString(police, x, y, texte, r, g, b, a)")
                end
                if r == 0 and gg == 0 and b == 0 then return end
                proc.frame.labelPieces = proc.frame.labelPieces or {}
                table.insert(proc.frame.labelPieces, { text = text, alert = gg < 0.6 })
            end,
            MeasureStringX = function() return 100 end,
            getFontHeight = function() return 14 end,
        }, proc.name)
    end
    g.HaloTextHelper = Strict.static("HaloTextHelper", {
        addText = function(p, t) H:halo(proc, p, t, "") end,
        addGoodText = function(p, t) H:halo(proc, p, t, "+") end,
        addBadText = function(p, t) H:halo(proc, p, t, "-") end,
        addTextWithArrow = function(p, t) H:halo(proc, p, t, ">") end,
    }, proc.name)
    -- file d'actions d'un joueur : celle du jeu (queue, clear), sans rien faire avancer
    g.ISTimedActionQueue = Strict.static("ISTimedActionQueue", {
        getTimedActionQueue = function(p) p._acts = p._acts or { queue = {} } return p._acts end,
        clear = function(p) p._walkAct, p._acts = false, nil end,
    }, proc.name)
    g.ISWorldObjectContextMenu = Strict.static("ISWorldObjectContextMenu", {
        addToolTip = function() return {} end,
        setTest = function() return true end,
    }, proc.name)
    g.isoToScreenX = function(i, x, y, z)
        local pl = proc.localPlayer
        return 960 + ((x - pl._x) - (y - pl._y)) * H.screenScale
    end
    g.isoToScreenY = function(i, x, y, z)
        local pl = proc.localPlayer
        return 540 + ((x - pl._x) + (y - pl._y)) * H.screenScale / 2 - (z - pl._z) * H.screenScale * 3
    end
    local renderer = Renderer.new({ _proc = proc })
    g.getRenderer = function() return renderer end
    local texCache = {}
    g.getTexture = function(path)
        if texCache[path] ~= nil then return texCache[path] or nil end
        local t
        if path:sub(1, 15) == "media/textures/" then
            local name = path:match("([^/]+)%.png$") or path
            local w, h = pngSize(H.modRoot .. "/../" .. path:sub(7))
            if w then
                if FIRE_TEX[name] and not (w & (w - 1) == 0 and h & (h - 1) == 0) then
                    table.insert(proc.anomalies, path .. " : taille pas en puissances de 2")
                end
                t = Texture.new({ _proc = proc, _path = path, _w = w, _h = h })
            elseif name:match("^DBL_%a+_%d+_%d$") or name == "DBL_Shadow" then
                t = Texture.new({ _proc = proc, _path = path, _w = 64, _h = 64 })
            end
        elseif path:match("^Fire_0[23]_%d+$") then
            t = Texture.new({ _proc = proc, _path = path, _w = 82, _h = 113, _wo = 128, _ho = 256, _ox = 28, _oy = 143 })
        else
            t = Texture.new({ _proc = proc, _path = path, _w = 64, _h = 64 })
        end
        texCache[path] = t or false
        return t
    end
    -- instanceItem crée un nouvel exemplaire à chaque appel (InventoryItemFactory.CreateItem)
    local items = setmetatable({}, { __mode = "k" })
    g.instanceItem = function(ft)
        if type(ft) ~= "string" then error("instanceItem : nom attendu", 2) end
        if not proc:modelFrames()[ft] then return nil end
        local it = InventoryItem.new({ _proc = proc, _ft = ft })
        items[it] = true
        return it
    end
    g.Render3DItem = function(...)
        local n = select("#", ...)
        local item, sq, x, y, z, rot = ...
        local bad
        if n ~= 6 then bad = "Render3DItem : " .. n .. " arguments"
        elseif not (Strict.instanceof(item, "InventoryItem") and item._proc == proc and items[item] == true) then
            bad = "Render3DItem : objet non créé par instanceItem dans ce processus"
        elseif H:modelScripts() and not H:modelScripts()[item:getWorldStaticItem()] then
            bad = "Render3DItem : modèle inconnu " .. tostring(item:getWorldStaticItem()) .. " (le jeu dessinerait l'icône)"
        elseif not (Strict.instanceof(sq, "IsoGridSquare") and sq._proc == proc) then bad = "Render3DItem : case nil ou étrangère"
        elseif type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then bad = "Render3DItem : position"
        elseif type(rot) ~= "number" or rot < 0 or rot >= 360 then bad = "Render3DItem : angle " .. tostring(rot) end
        if bad then anomaly(proc, bad) end
        local model = item:getWorldStaticItem()
        proc.modelsDrawn[model] = (proc.modelsDrawn[model] or 0) + 1
        table.insert(proc.frame.calls3D, { key = item._ft, model = model, x = x, y = y, z = z, rot = rot })
    end
end

return Stubs
