-- Mod de RÉFÉRENCE du banc multijoueur (pas le vrai mod) : une version minimale de Dragon Bloodline en
-- multijoueur, écrite d'après docs/multijoueur.md, pour prouver que les scénarios de tests/sim_mp.lua peuvent
-- passer et que le banc n'a pas de faux échecs. Pas d'animation, pas de vrai souffle : le strict nécessaire.
-- Fichier partagé : constantes, géométrie, outils.
require "DragonBloodline/DBL_ModelData"

DragonBloodline = DragonBloodline or {}
local D = DragonBloodline

D.NET = "DragonBloodline"
D.MAX_ALT = 7
D.SADDLE = (D.MODEL and D.MODEL.saddleHeightIdle) or 0.76
D.BACK = 0.6                    -- siège du passager : 0,6 case derrière la selle
D.REACH = 8

function D.dist(ax, ay, bx, by)
    local dx, dy = bx - ax, by - ay
    return math.sqrt(dx * dx + dy * dy)
end

function D.approach(v, target, step)
    if v < target then return math.min(target, v + step) end
    return math.max(target, v - step)
end

function D.isRider(p)
    if p == nil then return false end
    local t = CharacterTrait.get(ResourceLocation.of("dragonbloodline:dragonrider"))
    return t ~= nil and p:hasTrait(t)
end

function D.isExposed(p)
    if p == nil or p:isDead() or p:getVehicle() then return false end
    local sq = p:getCurrentSquare()
    return sq ~= nil and sq:isOutside() and sq:getBuilding() == nil
end

function D.grounded(d)
    return d.z <= (d.g or 0) + D.SADDLE + 0.03
end

-- Image du modèle 3D : la première de l'animation (idle au sol, fly en l'air).
function D.frameKey(d)
    local M = D.MODEL
    local anim = D.grounded(d) and "idle" or "fly"
    local a = M and M.anims and M.anims[anim]
    return a and a.frames[1] or nil
end

-- Origine du modèle telle que la selle de l'image soit exactement en (d.x, d.y, d.z).
function D.origin(d, key)
    local s = D.MODEL.points[key].saddle
    local hx, hy = d.hx, d.hy
    return d.x - (hx * s.x + hy * s.y), d.y - (hy * s.x - hx * s.y), d.z - s.z
end

function D.rotation(d)
    local M = D.MODEL
    local r = (M.yawOffsetDeg or 0) + (M.yawSign or 1) * math.deg(math.atan2(d.hy, d.hx))
    r = r % 360
    if r < 0 then r = r + 360 end
    return r
end

-- Siège : selle (back = 0) ou siège arrière (back = D.BACK).
function D.seat(d, back)
    return d.x - d.hx * back, d.y - d.hy * back, d.z
end

-- Dans le cône du souffle ?
function D.inCone(d, x, y, reach)
    local dx, dy = x - d.x, y - d.y
    local dist = math.sqrt(dx * dx + dy * dy)
    return dist > 0.3 and dist <= reach and (dx * d.hx + dy * d.hy) / dist >= math.cos(math.rad(32))
end

function D.floorZ(x, y, maxZ)
    local cell = getCell()
    for z = math.min(D.MAX_ALT, math.floor(maxZ)), 1, -1 do
        local sq = cell:getGridSquare(math.floor(x), math.floor(y), z)
        if sq and sq:TreatAsSolidFloor() then return z end
    end
    return 0
end
