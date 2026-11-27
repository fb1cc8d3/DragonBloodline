-- Données d'essai pour tests/sim_dbl.lua (même forme que le DBL_SpriteData.lua généré par make_dragon.py) :
-- images 2D de secours, 8 directions (0 = est, sens horaire), point d'ancrage (ax, ay) = la selle.
DragonBloodline = DragonBloodline or {}
local S = { pxPerMeter = 48, wingspan = 8.0, anims = {} }
for _, a in ipairs({ { "fly", 6 }, { "glide", 1 }, { "idle", 1 }, { "takeoff", 1 } }) do
    local frames = {}
    for i = 1, a[2] do
        frames[i] = {}
        for dir = 0, 7 do
            frames[i][dir] = { w = 320, h = 220, ax = 150 + dir, ay = 100 + i }
        end
    end
    S.anims[a[1]] = frames
end
DragonBloodline.SPRITES = S
