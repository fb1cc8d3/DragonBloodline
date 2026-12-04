-- Fichier généré par formes_dragon.py : ne pas modifier à la main.
-- Forme « Vieux bélier » (belier) du dragon, pour la robe P : même contrat que DragonBloodline.MODEL
-- (DBL_ModelData.lua) ; points relatifs à l'origine du modèle (x avant, y gauche en cases, z en étages).
-- passenger = siège du passager : PASSENGER_BACK case derrière la selle, à la hauteur du dos (ou de la
-- couverture) à cet endroit. L'échelle de la forme est déjà dans les .glb et dans ces points : scale = 1.
DragonBloodline = DragonBloodline or {}
DragonBloodline.SHAPES_DATA = DragonBloodline.SHAPES_DATA or {}
DragonBloodline.SHAPES_DATA.belier = {
    anims = {  -- each: fps, loop, frames = list of item full types in play order
        fly = { fps = 12.00, loop = true, frames = { "DragonBloodline.DBLF_fly_00", "DragonBloodline.DBLF_fly_01", "DragonBloodline.DBLF_fly_02", "DragonBloodline.DBLF_fly_03", "DragonBloodline.DBLF_fly_04", "DragonBloodline.DBLF_fly_05", "DragonBloodline.DBLF_fly_06", "DragonBloodline.DBLF_fly_07", "DragonBloodline.DBLF_fly_08", "DragonBloodline.DBLF_fly_09", "DragonBloodline.DBLF_fly_10", "DragonBloodline.DBLF_fly_11", "DragonBloodline.DBLF_fly_12", "DragonBloodline.DBLF_fly_13", "DragonBloodline.DBLF_fly_14", "DragonBloodline.DBLF_fly_15", "DragonBloodline.DBLF_fly_16", "DragonBloodline.DBLF_fly_17", "DragonBloodline.DBLF_fly_18", "DragonBloodline.DBLF_fly_19" } },
        glide = { fps = 1.00, loop = true, frames = { "DragonBloodline.DBLF_glide_00", "DragonBloodline.DBLF_glide_01" } },
        takeoff = { fps = 10.80, loop = false, frames = { "DragonBloodline.DBLF_takeoff_00", "DragonBloodline.DBLF_takeoff_01", "DragonBloodline.DBLF_takeoff_02", "DragonBloodline.DBLF_takeoff_03", "DragonBloodline.DBLF_takeoff_04", "DragonBloodline.DBLF_takeoff_05", "DragonBloodline.DBLF_takeoff_06", "DragonBloodline.DBLF_takeoff_07", "DragonBloodline.DBLF_takeoff_08", "DragonBloodline.DBLF_takeoff_09" } },
        idle = { fps = 1.60, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07" } },
        attack = { fps = 7.64, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.026, y = 0.000, z = 0.812 }, mouth = { x = 2.906, y = 0.073, z = 0.580 }, passenger = { x = -0.574, y = 0.000, z = 0.768 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.026, y = -0.001, z = 0.807 }, mouth = { x = 2.908, y = 0.068, z = 0.568 }, passenger = { x = -0.574, y = -0.001, z = 0.761 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.025, y = -0.003, z = 0.801 }, mouth = { x = 2.911, y = 0.054, z = 0.544 }, passenger = { x = -0.575, y = -0.003, z = 0.751 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.024, y = -0.007, z = 0.794 }, mouth = { x = 2.913, y = 0.036, z = 0.510 }, passenger = { x = -0.576, y = -0.007, z = 0.739 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.022, y = -0.011, z = 0.786 }, mouth = { x = 2.911, y = 0.020, z = 0.470 }, passenger = { x = -0.578, y = -0.011, z = 0.727 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.021, y = -0.016, z = 0.779 }, mouth = { x = 2.903, y = 0.008, z = 0.427 }, passenger = { x = -0.579, y = -0.016, z = 0.714 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.020, y = -0.021, z = 0.774 }, mouth = { x = 2.890, y = 0.002, z = 0.385 }, passenger = { x = -0.580, y = -0.021, z = 0.704 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.020, y = -0.026, z = 0.770 }, mouth = { x = 2.873, y = 0.001, z = 0.349 }, passenger = { x = -0.580, y = -0.026, z = 0.695 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.019, y = -0.030, z = 0.768 }, mouth = { x = 2.857, y = 0.004, z = 0.320 }, passenger = { x = -0.581, y = -0.030, z = 0.690 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.019, y = -0.032, z = 0.769 }, mouth = { x = 2.844, y = 0.008, z = 0.304 }, passenger = { x = -0.581, y = -0.032, z = 0.688 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.019, y = -0.033, z = 0.772 }, mouth = { x = 2.838, y = 0.010, z = 0.301 }, passenger = { x = -0.581, y = -0.033, z = 0.691 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.019, y = -0.032, z = 0.778 }, mouth = { x = 2.844, y = 0.008, z = 0.313 }, passenger = { x = -0.581, y = -0.032, z = 0.697 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.019, y = -0.030, z = 0.785 }, mouth = { x = 2.857, y = 0.004, z = 0.337 }, passenger = { x = -0.581, y = -0.030, z = 0.707 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.020, y = -0.026, z = 0.793 }, mouth = { x = 2.873, y = 0.001, z = 0.372 }, passenger = { x = -0.580, y = -0.026, z = 0.719 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.020, y = -0.021, z = 0.801 }, mouth = { x = 2.890, y = 0.002, z = 0.413 }, passenger = { x = -0.580, y = -0.021, z = 0.731 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.021, y = -0.016, z = 0.808 }, mouth = { x = 2.903, y = 0.008, z = 0.456 }, passenger = { x = -0.579, y = -0.016, z = 0.744 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.022, y = -0.011, z = 0.814 }, mouth = { x = 2.911, y = 0.020, z = 0.497 }, passenger = { x = -0.578, y = -0.011, z = 0.755 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.024, y = -0.007, z = 0.817 }, mouth = { x = 2.913, y = 0.036, z = 0.534 }, passenger = { x = -0.576, y = -0.007, z = 0.763 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.025, y = -0.003, z = 0.818 }, mouth = { x = 2.911, y = 0.054, z = 0.561 }, passenger = { x = -0.575, y = -0.003, z = 0.769 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.026, y = -0.001, z = 0.816 }, mouth = { x = 2.908, y = 0.068, z = 0.577 }, passenger = { x = -0.574, y = -0.001, z = 0.770 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.026, y = 0.001, z = 0.793 }, mouth = { x = 2.900, y = 0.153, z = 0.558 }, passenger = { x = -0.574, y = 0.001, z = 0.748 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.026, y = -0.001, z = 0.793 }, mouth = { x = 2.908, y = -0.007, z = 0.560 }, passenger = { x = -0.574, y = -0.001, z = 0.748 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.003, y = 0.000, z = 0.826 }, mouth = { x = 2.445, y = 0.000, z = 0.717 }, passenger = { x = -0.603, y = 0.000, z = 0.806 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.002, y = 0.000, z = 0.826 }, mouth = { x = 2.464, y = 0.004, z = 0.715 }, passenger = { x = -0.602, y = 0.000, z = 0.806 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = -0.001, y = 0.000, z = 0.828 }, mouth = { x = 2.512, y = 0.015, z = 0.710 }, passenger = { x = -0.601, y = 0.000, z = 0.805 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.002, y = 0.000, z = 0.831 }, mouth = { x = 2.581, y = 0.029, z = 0.700 }, passenger = { x = -0.598, y = 0.000, z = 0.804 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.006, y = 0.000, z = 0.834 }, mouth = { x = 2.659, y = 0.043, z = 0.685 }, passenger = { x = -0.594, y = 0.000, z = 0.803 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.011, y = 0.000, z = 0.836 }, mouth = { x = 2.737, y = 0.055, z = 0.667 }, passenger = { x = -0.589, y = 0.000, z = 0.802 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.016, y = 0.000, z = 0.839 }, mouth = { x = 2.806, y = 0.064, z = 0.647 }, passenger = { x = -0.584, y = 0.000, z = 0.800 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.021, y = 0.000, z = 0.841 }, mouth = { x = 2.859, y = 0.070, z = 0.629 }, passenger = { x = -0.579, y = 0.000, z = 0.799 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.025, y = 0.000, z = 0.842 }, mouth = { x = 2.894, y = 0.072, z = 0.615 }, passenger = { x = -0.575, y = 0.000, z = 0.798 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.026, y = 0.000, z = 0.843 }, mouth = { x = 2.906, y = 0.073, z = 0.610 }, passenger = { x = -0.574, y = 0.000, z = 0.798 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.779 }, mouth = { x = 2.523, y = 0.099, z = 0.652 }, passenger = { x = -0.600, y = 0.002, z = 0.755 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = -0.001, y = 0.002, z = 0.778 }, mouth = { x = 2.525, y = 0.092, z = 0.673 }, passenger = { x = -0.601, y = 0.002, z = 0.755 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.002, y = 0.001, z = 0.777 }, mouth = { x = 2.527, y = 0.041, z = 0.696 }, passenger = { x = -0.602, y = 0.001, z = 0.754 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = -0.001, z = 0.778 }, mouth = { x = 2.528, y = -0.024, z = 0.677 }, passenger = { x = -0.601, y = -0.001, z = 0.754 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = 0.000, y = -0.002, z = 0.779 }, mouth = { x = 2.526, y = -0.064, z = 0.655 }, passenger = { x = -0.600, y = -0.002, z = 0.755 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = -0.002, z = 0.778 }, mouth = { x = 2.527, y = -0.056, z = 0.675 }, passenger = { x = -0.601, y = -0.002, z = 0.755 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.002, y = -0.001, z = 0.777 }, mouth = { x = 2.528, y = -0.005, z = 0.697 }, passenger = { x = -0.602, y = -0.001, z = 0.754 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = -0.001, y = 0.001, z = 0.778 }, mouth = { x = 2.527, y = 0.060, z = 0.675 }, passenger = { x = -0.601, y = 0.001, z = 0.755 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.055, y = 0.001, z = 0.893 }, mouth = { x = 3.167, y = 0.000, z = 0.833 }, passenger = { x = -0.545, y = 0.001, z = 0.816 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = -0.005, y = 0.001, z = 0.892 }, mouth = { x = 3.095, y = 0.000, z = 0.846 }, passenger = { x = -0.605, y = 0.001, z = 0.807 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.206, y = 0.001, z = 0.881 }, mouth = { x = 2.846, y = 0.000, z = 0.890 }, passenger = { x = -0.806, y = 0.001, z = 0.771 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.354, y = 0.001, z = 0.867 }, mouth = { x = 2.647, y = 0.000, z = 0.934 }, passenger = { x = -0.954, y = 0.001, z = 0.738 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.380, y = 0.069, z = 0.852 }, mouth = { x = 2.549, y = -0.017, z = 1.091 }, passenger = { x = -0.980, y = 0.069, z = 0.701 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.332, y = 0.085, z = 0.853 }, mouth = { x = 2.597, y = 0.043, z = 1.109 }, passenger = { x = -0.932, y = 0.085, z = 0.701 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.101, y = 0.035, z = 0.883 }, mouth = { x = 2.965, y = 0.024, z = 0.947 }, passenger = { x = -0.701, y = 0.035, z = 0.782 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = 0.055, y = 0.001, z = 0.893 }, mouth = { x = 3.167, y = 0.000, z = 0.833 }, passenger = { x = -0.545, y = 0.001, z = 0.816 } },
    },
    robeModels = { P = "_Pbelier" },  -- model name = frame item name .. suffix (DBL_Models3D_belier.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.0,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.779,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.058,  -- levels: mean saddle z - passenger z
    shape = "belier", scale = 1.0,
}
