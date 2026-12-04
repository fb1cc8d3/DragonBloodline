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
        idle = { fps = 1.60, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07" } },
        attack = { fps = 7.64, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.029, y = 0.000, z = 0.836 }, mouth = { x = 2.859, y = 0.065, z = 0.630 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.028, y = -0.001, z = 0.831 }, mouth = { x = 2.862, y = 0.060, z = 0.618 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.027, y = -0.004, z = 0.825 }, mouth = { x = 2.867, y = 0.046, z = 0.594 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.026, y = -0.008, z = 0.818 }, mouth = { x = 2.872, y = 0.029, z = 0.560 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.025, y = -0.013, z = 0.811 }, mouth = { x = 2.874, y = 0.013, z = 0.519 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.024, y = -0.018, z = 0.804 }, mouth = { x = 2.871, y = 0.002, z = 0.476 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.023, y = -0.024, z = 0.799 }, mouth = { x = 2.862, y = -0.004, z = 0.434 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.023, y = -0.029, z = 0.795 }, mouth = { x = 2.849, y = -0.004, z = 0.397 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.022, y = -0.033, z = 0.793 }, mouth = { x = 2.834, y = 0.000, z = 0.369 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.022, y = -0.036, z = 0.794 }, mouth = { x = 2.823, y = 0.004, z = 0.352 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.022, y = -0.037, z = 0.797 }, mouth = { x = 2.819, y = 0.006, z = 0.348 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.022, y = -0.036, z = 0.803 }, mouth = { x = 2.823, y = 0.004, z = 0.360 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.022, y = -0.033, z = 0.810 }, mouth = { x = 2.834, y = 0.000, z = 0.385 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.023, y = -0.029, z = 0.818 }, mouth = { x = 2.849, y = -0.004, z = 0.420 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.023, y = -0.024, z = 0.826 }, mouth = { x = 2.862, y = -0.004, z = 0.461 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.024, y = -0.018, z = 0.833 }, mouth = { x = 2.871, y = 0.002, z = 0.505 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.025, y = -0.013, z = 0.838 }, mouth = { x = 2.874, y = 0.013, z = 0.547 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.026, y = -0.008, z = 0.841 }, mouth = { x = 2.872, y = 0.029, z = 0.583 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.027, y = -0.004, z = 0.842 }, mouth = { x = 2.867, y = 0.046, z = 0.611 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.028, y = -0.001, z = 0.840 }, mouth = { x = 2.862, y = 0.060, z = 0.627 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.029, y = 0.001, z = 0.816 }, mouth = { x = 2.854, y = 0.145, z = 0.608 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.029, y = -0.001, z = 0.816 }, mouth = { x = 2.861, y = -0.015, z = 0.610 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.003, y = 0.000, z = 0.846 }, mouth = { x = 2.380, y = 0.000, z = 0.775 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.002, y = 0.000, z = 0.847 }, mouth = { x = 2.400, y = 0.004, z = 0.773 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = -0.001, y = 0.000, z = 0.849 }, mouth = { x = 2.450, y = 0.013, z = 0.766 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.002, y = 0.000, z = 0.852 }, mouth = { x = 2.522, y = 0.026, z = 0.755 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.007, y = 0.000, z = 0.855 }, mouth = { x = 2.603, y = 0.039, z = 0.740 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.012, y = 0.000, z = 0.858 }, mouth = { x = 2.684, y = 0.050, z = 0.720 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.018, y = 0.000, z = 0.861 }, mouth = { x = 2.756, y = 0.058, z = 0.699 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.023, y = 0.000, z = 0.864 }, mouth = { x = 2.811, y = 0.062, z = 0.679 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.027, y = 0.000, z = 0.865 }, mouth = { x = 2.846, y = 0.064, z = 0.664 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.029, y = 0.000, z = 0.865 }, mouth = { x = 2.859, y = 0.065, z = 0.659 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.800 }, mouth = { x = 2.461, y = 0.112, z = 0.709 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = -0.001, y = 0.002, z = 0.799 }, mouth = { x = 2.459, y = 0.103, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.002, y = 0.001, z = 0.798 }, mouth = { x = 2.458, y = 0.043, z = 0.752 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = -0.001, z = 0.799 }, mouth = { x = 2.463, y = -0.033, z = 0.733 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = 0.000, y = -0.002, z = 0.800 }, mouth = { x = 2.464, y = -0.081, z = 0.712 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = -0.002, z = 0.799 }, mouth = { x = 2.462, y = -0.071, z = 0.731 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.002, y = -0.001, z = 0.798 }, mouth = { x = 2.459, y = -0.011, z = 0.752 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = -0.001, y = 0.001, z = 0.799 }, mouth = { x = 2.462, y = 0.066, z = 0.732 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.055, y = 0.001, z = 0.917 }, mouth = { x = 3.089, y = 0.000, z = 0.866 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = -0.007, y = 0.001, z = 0.915 }, mouth = { x = 3.018, y = 0.000, z = 0.880 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.213, y = 0.001, z = 0.904 }, mouth = { x = 2.768, y = 0.000, z = 0.926 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.364, y = 0.001, z = 0.890 }, mouth = { x = 2.567, y = 0.000, z = 0.970 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.392, y = 0.076, z = 0.874 }, mouth = { x = 2.459, y = 0.020, z = 1.117 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.344, y = 0.093, z = 0.875 }, mouth = { x = 2.507, y = 0.085, z = 1.132 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.106, y = 0.039, z = 0.906 }, mouth = { x = 2.881, y = 0.040, z = 0.978 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = 0.055, y = 0.001, z = 0.917 }, mouth = { x = 3.089, y = 0.000, z = 0.866 } },
    },
    robeModels = { R = "", N = "_N", G = "_G", P = "_P" },  -- model name = frame item name .. suffix (DBL_Models3D.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.0,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.800,  -- levels above the ground, idle pose
}
