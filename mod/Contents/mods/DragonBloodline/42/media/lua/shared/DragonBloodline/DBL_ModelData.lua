-- Fichier généré par make_dragon3d.py : ne pas modifier à la main.
-- Le dragon 3D : animations (une image = un objet caché dessiné par Render3DItem), et pour chaque
-- image la selle (hanches du cavalier = position du joueur) et la gueule (sortie du feu).
-- Points relatifs à l'ORIGINE du modèle telle que le jeu la dessine (Render3DItem x, y, z) :
--   x = cases vers l'avant (la tête), y = cases vers la GAUCHE du dragon, z = étages vers le haut
--   (1 étage = 2,449 cases). Origine : au sol, à la verticale de la selle au repos.
-- Rotation : rot = (yawOffsetDeg + yawSign * cap) ramené entre 0 et 360 (rot >= 0 obligatoire :
-- avec rot < 0 le jeu prend les rotations de l'objet), cap = math.deg(math.atan2(dy, dx)), monde du jeu
-- (x vers l'est, y vers le sud). Voir docs/modele3d.md.
DragonBloodline = DragonBloodline or {}
DragonBloodline.MODEL = {
    anims = {  -- each: fps, loop, frames = list of item full types in play order
        fly = { fps = 12.00, loop = true, frames = { "DragonBloodline.DBLF_fly_00", "DragonBloodline.DBLF_fly_01", "DragonBloodline.DBLF_fly_02", "DragonBloodline.DBLF_fly_03", "DragonBloodline.DBLF_fly_04", "DragonBloodline.DBLF_fly_05", "DragonBloodline.DBLF_fly_06", "DragonBloodline.DBLF_fly_07", "DragonBloodline.DBLF_fly_08", "DragonBloodline.DBLF_fly_09", "DragonBloodline.DBLF_fly_10", "DragonBloodline.DBLF_fly_11", "DragonBloodline.DBLF_fly_12", "DragonBloodline.DBLF_fly_13", "DragonBloodline.DBLF_fly_14", "DragonBloodline.DBLF_fly_15", "DragonBloodline.DBLF_fly_16", "DragonBloodline.DBLF_fly_17", "DragonBloodline.DBLF_fly_18", "DragonBloodline.DBLF_fly_19" } },
        glide = { fps = 1.00, loop = true, frames = { "DragonBloodline.DBLF_glide_00", "DragonBloodline.DBLF_glide_01" } },
        takeoff = { fps = 10.80, loop = false, frames = { "DragonBloodline.DBLF_takeoff_00", "DragonBloodline.DBLF_takeoff_01", "DragonBloodline.DBLF_takeoff_02", "DragonBloodline.DBLF_takeoff_03", "DragonBloodline.DBLF_takeoff_04", "DragonBloodline.DBLF_takeoff_05", "DragonBloodline.DBLF_takeoff_06", "DragonBloodline.DBLF_takeoff_07", "DragonBloodline.DBLF_takeoff_08", "DragonBloodline.DBLF_takeoff_09" } },
        idle = { fps = 3.20, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07", "DragonBloodline.DBLF_idle_08", "DragonBloodline.DBLF_idle_09", "DragonBloodline.DBLF_idle_10", "DragonBloodline.DBLF_idle_11", "DragonBloodline.DBLF_idle_12", "DragonBloodline.DBLF_idle_13", "DragonBloodline.DBLF_idle_14", "DragonBloodline.DBLF_idle_15" } },
        attack = { fps = 10.91, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07", "DragonBloodline.DBLF_attack_08", "DragonBloodline.DBLF_attack_09", "DragonBloodline.DBLF_attack_10" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.020, y = 0.000, z = 0.841 }, mouth = { x = 2.890, y = 0.066, z = 0.652 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.019, y = -0.001, z = 0.836 }, mouth = { x = 2.893, y = 0.060, z = 0.640 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.017, y = -0.003, z = 0.829 }, mouth = { x = 2.898, y = 0.047, z = 0.616 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.015, y = -0.005, z = 0.822 }, mouth = { x = 2.904, y = 0.029, z = 0.581 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.012, y = -0.009, z = 0.814 }, mouth = { x = 2.906, y = 0.013, z = 0.540 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.009, y = -0.013, z = 0.807 }, mouth = { x = 2.904, y = 0.001, z = 0.496 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.006, y = -0.017, z = 0.802 }, mouth = { x = 2.895, y = -0.004, z = 0.453 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.004, y = -0.020, z = 0.798 }, mouth = { x = 2.882, y = -0.004, z = 0.416 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.002, y = -0.023, z = 0.796 }, mouth = { x = 2.867, y = 0.000, z = 0.387 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.001, y = -0.025, z = 0.797 }, mouth = { x = 2.856, y = 0.005, z = 0.369 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.000, y = -0.026, z = 0.800 }, mouth = { x = 2.852, y = 0.007, z = 0.366 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.001, y = -0.025, z = 0.806 }, mouth = { x = 2.856, y = 0.005, z = 0.378 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.002, y = -0.023, z = 0.813 }, mouth = { x = 2.867, y = 0.000, z = 0.403 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.004, y = -0.020, z = 0.821 }, mouth = { x = 2.882, y = -0.004, z = 0.439 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.006, y = -0.017, z = 0.829 }, mouth = { x = 2.895, y = -0.004, z = 0.481 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.009, y = -0.013, z = 0.836 }, mouth = { x = 2.904, y = 0.001, z = 0.525 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.012, y = -0.009, z = 0.842 }, mouth = { x = 2.906, y = 0.013, z = 0.568 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.015, y = -0.005, z = 0.845 }, mouth = { x = 2.904, y = 0.029, z = 0.605 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.017, y = -0.003, z = 0.846 }, mouth = { x = 2.898, y = 0.047, z = 0.633 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.019, y = -0.001, z = 0.844 }, mouth = { x = 2.893, y = 0.060, z = 0.649 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.020, y = 0.000, z = 0.821 }, mouth = { x = 2.885, y = 0.147, z = 0.631 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.020, y = 0.000, z = 0.821 }, mouth = { x = 2.892, y = -0.016, z = 0.632 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.002, y = 0.000, z = 0.857 }, mouth = { x = 2.398, y = 0.000, z = 0.802 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.002, y = 0.000, z = 0.858 }, mouth = { x = 2.418, y = 0.004, z = 0.800 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = 0.000, y = 0.000, z = 0.859 }, mouth = { x = 2.470, y = 0.013, z = 0.793 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.002, y = 0.000, z = 0.861 }, mouth = { x = 2.544, y = 0.026, z = 0.782 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.005, y = 0.000, z = 0.864 }, mouth = { x = 2.627, y = 0.039, z = 0.766 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.008, y = 0.000, z = 0.866 }, mouth = { x = 2.711, y = 0.050, z = 0.746 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.012, y = 0.000, z = 0.868 }, mouth = { x = 2.784, y = 0.058, z = 0.724 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.016, y = 0.000, z = 0.870 }, mouth = { x = 2.841, y = 0.063, z = 0.703 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.019, y = 0.000, z = 0.871 }, mouth = { x = 2.877, y = 0.065, z = 0.688 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.020, y = 0.000, z = 0.871 }, mouth = { x = 2.890, y = 0.066, z = 0.683 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.810 }, mouth = { x = 2.482, y = 0.116, z = 0.735 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = 0.000, y = 0.002, z = 0.809 }, mouth = { x = 2.481, y = 0.119, z = 0.741 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.001, y = 0.001, z = 0.809 }, mouth = { x = 2.479, y = 0.107, z = 0.755 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = 0.001, z = 0.808 }, mouth = { x = 2.478, y = 0.080, z = 0.770 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = -0.001, y = 0.000, z = 0.808 }, mouth = { x = 2.477, y = 0.044, z = 0.778 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = 0.000, z = 0.808 }, mouth = { x = 2.480, y = 0.004, z = 0.773 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.001, y = -0.001, z = 0.809 }, mouth = { x = 2.483, y = -0.035, z = 0.759 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = 0.000, y = -0.001, z = 0.809 }, mouth = { x = 2.484, y = -0.066, z = 0.745 } },
        ["DragonBloodline.DBLF_idle_08"] = { saddle = { x = 0.000, y = -0.002, z = 0.810 }, mouth = { x = 2.484, y = -0.084, z = 0.737 } },
        ["DragonBloodline.DBLF_idle_09"] = { saddle = { x = 0.000, y = -0.002, z = 0.809 }, mouth = { x = 2.483, y = -0.087, z = 0.743 } },
        ["DragonBloodline.DBLF_idle_10"] = { saddle = { x = -0.001, y = -0.001, z = 0.809 }, mouth = { x = 2.481, y = -0.074, z = 0.757 } },
        ["DragonBloodline.DBLF_idle_11"] = { saddle = { x = -0.001, y = -0.001, z = 0.808 }, mouth = { x = 2.479, y = -0.048, z = 0.772 } },
        ["DragonBloodline.DBLF_idle_12"] = { saddle = { x = -0.001, y = 0.000, z = 0.808 }, mouth = { x = 2.478, y = -0.012, z = 0.779 } },
        ["DragonBloodline.DBLF_idle_13"] = { saddle = { x = -0.001, y = 0.000, z = 0.808 }, mouth = { x = 2.479, y = 0.029, z = 0.773 } },
        ["DragonBloodline.DBLF_idle_14"] = { saddle = { x = -0.001, y = 0.001, z = 0.809 }, mouth = { x = 2.481, y = 0.068, z = 0.758 } },
        ["DragonBloodline.DBLF_idle_15"] = { saddle = { x = 0.000, y = 0.001, z = 0.809 }, mouth = { x = 2.482, y = 0.098, z = 0.743 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.040, y = 0.001, z = 0.921 }, mouth = { x = 3.122, y = 0.000, z = 0.886 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = 0.017, y = 0.001, z = 0.921 }, mouth = { x = 3.096, y = 0.000, z = 0.891 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.098, y = 0.001, z = 0.917 }, mouth = { x = 2.957, y = 0.000, z = 0.918 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.248, y = 0.001, z = 0.907 }, mouth = { x = 2.765, y = 0.000, z = 0.954 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.363, y = 0.001, z = 0.897 }, mouth = { x = 2.608, y = 0.000, z = 0.986 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.392, y = 0.015, z = 0.892 }, mouth = { x = 2.551, y = -0.014, z = 1.039 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.408, y = 0.073, z = 0.878 }, mouth = { x = 2.447, y = 0.065, z = 1.172 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = -0.373, y = 0.076, z = 0.881 }, mouth = { x = 2.496, y = 0.094, z = 1.167 } },
        ["DragonBloodline.DBLF_attack_08"] = { saddle = { x = -0.224, y = 0.050, z = 0.901 }, mouth = { x = 2.749, y = 0.066, z = 1.072 } },
        ["DragonBloodline.DBLF_attack_09"] = { saddle = { x = -0.048, y = 0.017, z = 0.917 }, mouth = { x = 3.008, y = 0.025, z = 0.951 } },
        ["DragonBloodline.DBLF_attack_10"] = { saddle = { x = 0.040, y = 0.001, z = 0.921 }, mouth = { x = 3.122, y = 0.000, z = 0.886 } },
    },
    robeModels = { R = "", N = "_N", G = "_G", P = "_P" },  -- model name = frame item name .. suffix (DBL_Models3D.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.0,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.810,  -- levels above the ground, idle pose
}
