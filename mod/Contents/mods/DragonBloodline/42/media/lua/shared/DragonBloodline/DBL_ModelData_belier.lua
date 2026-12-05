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
        idle = { fps = 3.20, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07", "DragonBloodline.DBLF_idle_08", "DragonBloodline.DBLF_idle_09", "DragonBloodline.DBLF_idle_10", "DragonBloodline.DBLF_idle_11", "DragonBloodline.DBLF_idle_12", "DragonBloodline.DBLF_idle_13", "DragonBloodline.DBLF_idle_14", "DragonBloodline.DBLF_idle_15" } },
        attack = { fps = 10.91, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07", "DragonBloodline.DBLF_attack_08", "DragonBloodline.DBLF_attack_09", "DragonBloodline.DBLF_attack_10" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.018, y = 0.000, z = 0.816 }, mouth = { x = 2.936, y = 0.074, z = 0.602 }, passenger = { x = -0.582, y = 0.000, z = 0.741 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.017, y = -0.001, z = 0.811 }, mouth = { x = 2.937, y = 0.068, z = 0.590 }, passenger = { x = -0.583, y = -0.001, z = 0.734 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.015, y = -0.002, z = 0.804 }, mouth = { x = 2.941, y = 0.054, z = 0.566 }, passenger = { x = -0.585, y = -0.002, z = 0.725 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.013, y = -0.005, z = 0.797 }, mouth = { x = 2.943, y = 0.037, z = 0.531 }, passenger = { x = -0.587, y = -0.005, z = 0.714 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.010, y = -0.008, z = 0.789 }, mouth = { x = 2.942, y = 0.020, z = 0.490 }, passenger = { x = -0.590, y = -0.008, z = 0.702 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.007, y = -0.012, z = 0.782 }, mouth = { x = 2.934, y = 0.008, z = 0.447 }, passenger = { x = -0.593, y = -0.012, z = 0.691 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.005, y = -0.015, z = 0.777 }, mouth = { x = 2.922, y = 0.001, z = 0.404 }, passenger = { x = -0.595, y = -0.015, z = 0.681 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.002, y = -0.018, z = 0.773 }, mouth = { x = 2.905, y = 0.001, z = 0.367 }, passenger = { x = -0.598, y = -0.018, z = 0.673 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.000, y = -0.021, z = 0.771 }, mouth = { x = 2.888, y = 0.005, z = 0.338 }, passenger = { x = -0.600, y = -0.021, z = 0.668 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = -0.001, y = -0.023, z = 0.772 }, mouth = { x = 2.875, y = 0.009, z = 0.321 }, passenger = { x = -0.601, y = -0.023, z = 0.667 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = -0.001, y = -0.023, z = 0.775 }, mouth = { x = 2.870, y = 0.011, z = 0.318 }, passenger = { x = -0.601, y = -0.023, z = 0.670 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = -0.001, y = -0.023, z = 0.781 }, mouth = { x = 2.875, y = 0.009, z = 0.330 }, passenger = { x = -0.601, y = -0.023, z = 0.676 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.000, y = -0.021, z = 0.788 }, mouth = { x = 2.888, y = 0.005, z = 0.355 }, passenger = { x = -0.600, y = -0.021, z = 0.685 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.002, y = -0.018, z = 0.796 }, mouth = { x = 2.905, y = 0.001, z = 0.390 }, passenger = { x = -0.598, y = -0.018, z = 0.696 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.005, y = -0.015, z = 0.804 }, mouth = { x = 2.922, y = 0.001, z = 0.432 }, passenger = { x = -0.595, y = -0.015, z = 0.708 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.007, y = -0.012, z = 0.811 }, mouth = { x = 2.934, y = 0.008, z = 0.476 }, passenger = { x = -0.593, y = -0.012, z = 0.720 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.010, y = -0.008, z = 0.817 }, mouth = { x = 2.942, y = 0.020, z = 0.518 }, passenger = { x = -0.590, y = -0.008, z = 0.730 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.013, y = -0.005, z = 0.820 }, mouth = { x = 2.943, y = 0.037, z = 0.555 }, passenger = { x = -0.587, y = -0.005, z = 0.737 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.015, y = -0.002, z = 0.821 }, mouth = { x = 2.941, y = 0.054, z = 0.583 }, passenger = { x = -0.585, y = -0.002, z = 0.742 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.017, y = -0.001, z = 0.820 }, mouth = { x = 2.937, y = 0.068, z = 0.599 }, passenger = { x = -0.583, y = -0.001, z = 0.743 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.018, y = 0.000, z = 0.797 }, mouth = { x = 2.930, y = 0.155, z = 0.580 }, passenger = { x = -0.582, y = 0.000, z = 0.721 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.018, y = 0.000, z = 0.797 }, mouth = { x = 2.938, y = -0.008, z = 0.582 }, passenger = { x = -0.582, y = 0.000, z = 0.721 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.002, y = 0.000, z = 0.836 }, mouth = { x = 2.463, y = 0.000, z = 0.744 }, passenger = { x = -0.602, y = 0.000, z = 0.781 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.001, y = 0.000, z = 0.836 }, mouth = { x = 2.482, y = 0.004, z = 0.742 }, passenger = { x = -0.601, y = 0.000, z = 0.781 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = 0.000, y = 0.000, z = 0.837 }, mouth = { x = 2.532, y = 0.015, z = 0.736 }, passenger = { x = -0.600, y = 0.000, z = 0.780 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.001, y = 0.000, z = 0.839 }, mouth = { x = 2.602, y = 0.029, z = 0.725 }, passenger = { x = -0.599, y = 0.000, z = 0.779 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.004, y = 0.000, z = 0.841 }, mouth = { x = 2.683, y = 0.043, z = 0.710 }, passenger = { x = -0.596, y = 0.000, z = 0.777 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.007, y = 0.000, z = 0.843 }, mouth = { x = 2.763, y = 0.056, z = 0.692 }, passenger = { x = -0.593, y = 0.000, z = 0.776 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.011, y = 0.000, z = 0.845 }, mouth = { x = 2.833, y = 0.065, z = 0.671 }, passenger = { x = -0.589, y = 0.000, z = 0.774 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.014, y = 0.000, z = 0.846 }, mouth = { x = 2.888, y = 0.070, z = 0.652 }, passenger = { x = -0.586, y = 0.000, z = 0.773 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.017, y = 0.000, z = 0.847 }, mouth = { x = 2.923, y = 0.073, z = 0.639 }, passenger = { x = -0.583, y = 0.000, z = 0.772 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.018, y = 0.000, z = 0.848 }, mouth = { x = 2.936, y = 0.074, z = 0.633 }, passenger = { x = -0.582, y = 0.000, z = 0.772 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.001, z = 0.787 }, mouth = { x = 2.543, y = 0.103, z = 0.677 }, passenger = { x = -0.600, y = 0.001, z = 0.730 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = 0.000, y = 0.001, z = 0.787 }, mouth = { x = 2.543, y = 0.105, z = 0.683 }, passenger = { x = -0.600, y = 0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.001, y = 0.001, z = 0.786 }, mouth = { x = 2.544, y = 0.095, z = 0.698 }, passenger = { x = -0.601, y = 0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = 0.001, z = 0.786 }, mouth = { x = 2.545, y = 0.073, z = 0.714 }, passenger = { x = -0.601, y = 0.001, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = -0.001, y = 0.000, z = 0.785 }, mouth = { x = 2.546, y = 0.042, z = 0.722 }, passenger = { x = -0.601, y = 0.000, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = 0.000, z = 0.786 }, mouth = { x = 2.547, y = 0.007, z = 0.716 }, passenger = { x = -0.601, y = 0.000, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.001, y = -0.001, z = 0.786 }, mouth = { x = 2.548, y = -0.026, z = 0.702 }, passenger = { x = -0.601, y = -0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = 0.000, y = -0.001, z = 0.787 }, mouth = { x = 2.547, y = -0.052, z = 0.687 }, passenger = { x = -0.600, y = -0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_08"] = { saddle = { x = 0.000, y = -0.001, z = 0.787 }, mouth = { x = 2.546, y = -0.067, z = 0.680 }, passenger = { x = -0.600, y = -0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_09"] = { saddle = { x = 0.000, y = -0.001, z = 0.787 }, mouth = { x = 2.546, y = -0.070, z = 0.686 }, passenger = { x = -0.600, y = -0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_10"] = { saddle = { x = -0.001, y = -0.001, z = 0.786 }, mouth = { x = 2.546, y = -0.059, z = 0.700 }, passenger = { x = -0.601, y = -0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_11"] = { saddle = { x = -0.001, y = -0.001, z = 0.786 }, mouth = { x = 2.547, y = -0.037, z = 0.715 }, passenger = { x = -0.601, y = -0.001, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_12"] = { saddle = { x = -0.001, y = 0.000, z = 0.785 }, mouth = { x = 2.547, y = -0.006, z = 0.722 }, passenger = { x = -0.601, y = 0.000, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_13"] = { saddle = { x = -0.001, y = 0.000, z = 0.786 }, mouth = { x = 2.547, y = 0.029, z = 0.716 }, passenger = { x = -0.601, y = 0.000, z = 0.728 } },
        ["DragonBloodline.DBLF_idle_14"] = { saddle = { x = -0.001, y = 0.001, z = 0.786 }, mouth = { x = 2.546, y = 0.062, z = 0.701 }, passenger = { x = -0.601, y = 0.001, z = 0.729 } },
        ["DragonBloodline.DBLF_idle_15"] = { saddle = { x = 0.000, y = 0.001, z = 0.787 }, mouth = { x = 2.544, y = 0.088, z = 0.685 }, passenger = { x = -0.600, y = 0.001, z = 0.730 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.041, y = 0.001, z = 0.897 }, mouth = { x = 3.199, y = 0.000, z = 0.852 }, passenger = { x = -0.559, y = 0.001, z = 0.793 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = 0.019, y = 0.001, z = 0.896 }, mouth = { x = 3.172, y = 0.000, z = 0.857 }, passenger = { x = -0.581, y = 0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.093, y = 0.001, z = 0.892 }, mouth = { x = 3.034, y = 0.000, z = 0.883 }, passenger = { x = -0.693, y = 0.001, z = 0.769 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.240, y = 0.001, z = 0.883 }, mouth = { x = 2.843, y = 0.000, z = 0.917 }, passenger = { x = -0.840, y = 0.001, z = 0.736 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.352, y = 0.001, z = 0.873 }, mouth = { x = 2.687, y = 0.000, z = 0.950 }, passenger = { x = -0.952, y = 0.001, z = 0.708 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.380, y = 0.013, z = 0.868 }, mouth = { x = 2.634, y = -0.023, z = 1.004 }, passenger = { x = -0.980, y = 0.013, z = 0.696 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.395, y = 0.066, z = 0.856 }, mouth = { x = 2.537, y = 0.020, z = 1.149 }, passenger = { x = -0.995, y = 0.066, z = 0.659 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = -0.360, y = 0.069, z = 0.859 }, mouth = { x = 2.586, y = 0.049, z = 1.144 }, passenger = { x = -0.960, y = 0.069, z = 0.667 } },
        ["DragonBloodline.DBLF_attack_08"] = { saddle = { x = -0.215, y = 0.045, z = 0.878 }, mouth = { x = 2.836, y = 0.038, z = 1.043 }, passenger = { x = -0.815, y = 0.045, z = 0.721 } },
        ["DragonBloodline.DBLF_attack_09"] = { saddle = { x = -0.044, y = 0.016, z = 0.893 }, mouth = { x = 3.088, y = 0.016, z = 0.918 }, passenger = { x = -0.644, y = 0.016, z = 0.773 } },
        ["DragonBloodline.DBLF_attack_10"] = { saddle = { x = 0.041, y = 0.001, z = 0.897 }, mouth = { x = 3.199, y = 0.000, z = 0.852 }, passenger = { x = -0.559, y = 0.001, z = 0.793 } },
    },
    robeModels = { P = "_Pbelier" },  -- model name = frame item name .. suffix (DBL_Models3D_belier.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.0,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.787,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.087,  -- levels: mean saddle z - passenger z
    shape = "belier", scale = 1.0,
}
