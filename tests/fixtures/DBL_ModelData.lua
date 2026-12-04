-- Données d'essai pour tests/sim_dbl.lua (même forme que le DBL_ModelData.lua généré par make_dragon.py) :
-- 5 animations, une liste de noms d'objets 3D par animation, points selle / gueule de chaque image
-- (x = cases vers l'avant, y = cases vers la gauche du dragon, z = étages ; par rapport à l'origine du modèle).
-- La selle bouge un peu d'une image à l'autre, pour vérifier que le cavalier la suit.
DragonBloodline = DragonBloodline or {}
local M = { anims = {}, points = {}, yawOffsetDeg = 90, yawSign = -1, wingspan = 8.0, saddleHeightIdle = 0.76 }
local list = {
    { "fly", 12, true, 8 }, { "glide", 6, true, 2 }, { "takeoff", 12, false, 6 },
    { "idle", 6, true, 4 }, { "attack", 12, false, 6 },   -- (0.6 : plus de marche, comme le mod)
}
for _, a in ipairs(list) do
    local name, fps, loop, n = a[1], a[2], a[3], a[4]
    local frames = {}
    for i = 0, n - 1 do
        local key = string.format("DragonBloodline.DBLF_%s_%02d", name, i)
        table.insert(frames, key)
        local ph = i / n * 2 * math.pi
        local z = name == "idle" and (0.76 + 0.01 * math.sin(ph)) or (0.80 + 0.06 * math.sin(ph))
        M.points[key] = { saddle = { x = -0.2 + 0.03 * math.cos(ph), y = 0.05, z = z },
                          mouth = { x = 3.4, y = 0.0, z = 0.35 + 0.05 * math.sin(ph) } }
    end
    M.anims[name] = { fps = fps, loop = loop, frames = frames }
end
DragonBloodline.MODEL = M
