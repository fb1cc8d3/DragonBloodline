-- Fichier généré par formes_dragon.py : ne pas modifier à la main.
-- Forme « Élancé » (elance) du dragon, pour la robe G : même contrat que DragonBloodline.MODEL
-- (DBL_ModelData.lua) ; points relatifs à l'origine du modèle (x avant, y gauche en cases, z en étages).
-- passenger = siège du passager : PASSENGER_BACK case derrière la selle, à la hauteur du dos (ou de la
-- couverture) à cet endroit. L'échelle de la forme est déjà dans les .glb et dans ces points : scale = 1.
DragonBloodline = DragonBloodline or {}
DragonBloodline.SHAPES_DATA = DragonBloodline.SHAPES_DATA or {}
DragonBloodline.SHAPES_DATA.elance = {
    anims = {  -- each: fps, loop, frames = list of item full types in play order
        fly = { fps = 12.00, loop = true, frames = { "DragonBloodline.DBLF_fly_00", "DragonBloodline.DBLF_fly_01", "DragonBloodline.DBLF_fly_02", "DragonBloodline.DBLF_fly_03", "DragonBloodline.DBLF_fly_04", "DragonBloodline.DBLF_fly_05", "DragonBloodline.DBLF_fly_06", "DragonBloodline.DBLF_fly_07", "DragonBloodline.DBLF_fly_08", "DragonBloodline.DBLF_fly_09", "DragonBloodline.DBLF_fly_10", "DragonBloodline.DBLF_fly_11", "DragonBloodline.DBLF_fly_12", "DragonBloodline.DBLF_fly_13", "DragonBloodline.DBLF_fly_14", "DragonBloodline.DBLF_fly_15", "DragonBloodline.DBLF_fly_16", "DragonBloodline.DBLF_fly_17", "DragonBloodline.DBLF_fly_18", "DragonBloodline.DBLF_fly_19" } },
        glide = { fps = 1.00, loop = true, frames = { "DragonBloodline.DBLF_glide_00", "DragonBloodline.DBLF_glide_01" } },
        takeoff = { fps = 10.80, loop = false, frames = { "DragonBloodline.DBLF_takeoff_00", "DragonBloodline.DBLF_takeoff_01", "DragonBloodline.DBLF_takeoff_02", "DragonBloodline.DBLF_takeoff_03", "DragonBloodline.DBLF_takeoff_04", "DragonBloodline.DBLF_takeoff_05", "DragonBloodline.DBLF_takeoff_06", "DragonBloodline.DBLF_takeoff_07", "DragonBloodline.DBLF_takeoff_08", "DragonBloodline.DBLF_takeoff_09" } },
        idle = { fps = 3.20, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07", "DragonBloodline.DBLF_idle_08", "DragonBloodline.DBLF_idle_09", "DragonBloodline.DBLF_idle_10", "DragonBloodline.DBLF_idle_11", "DragonBloodline.DBLF_idle_12", "DragonBloodline.DBLF_idle_13", "DragonBloodline.DBLF_idle_14", "DragonBloodline.DBLF_idle_15" } },
        attack = { fps = 10.91, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07", "DragonBloodline.DBLF_attack_08", "DragonBloodline.DBLF_attack_09", "DragonBloodline.DBLF_attack_10" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.020, y = 0.000, z = 0.873 }, mouth = { x = 3.507, y = 0.082, z = 0.775 }, passenger = { x = -0.580, y = 0.000, z = 0.801 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.019, y = -0.001, z = 0.868 }, mouth = { x = 3.513, y = 0.074, z = 0.760 }, passenger = { x = -0.581, y = -0.001, z = 0.795 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.018, y = -0.002, z = 0.861 }, mouth = { x = 3.527, y = 0.055, z = 0.728 }, passenger = { x = -0.582, y = -0.002, z = 0.786 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.015, y = -0.005, z = 0.853 }, mouth = { x = 3.543, y = 0.030, z = 0.681 }, passenger = { x = -0.585, y = -0.005, z = 0.774 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.013, y = -0.008, z = 0.845 }, mouth = { x = 3.557, y = 0.007, z = 0.625 }, passenger = { x = -0.587, y = -0.008, z = 0.763 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.011, y = -0.011, z = 0.838 }, mouth = { x = 3.563, y = -0.009, z = 0.564 }, passenger = { x = -0.589, y = -0.011, z = 0.751 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.008, y = -0.014, z = 0.832 }, mouth = { x = 3.561, y = -0.017, z = 0.504 }, passenger = { x = -0.592, y = -0.014, z = 0.741 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.006, y = -0.017, z = 0.828 }, mouth = { x = 3.552, y = -0.017, z = 0.450 }, passenger = { x = -0.594, y = -0.017, z = 0.733 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.005, y = -0.019, z = 0.826 }, mouth = { x = 3.539, y = -0.012, z = 0.408 }, passenger = { x = -0.595, y = -0.019, z = 0.729 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.003, y = -0.021, z = 0.826 }, mouth = { x = 3.528, y = -0.005, z = 0.382 }, passenger = { x = -0.597, y = -0.021, z = 0.727 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.003, y = -0.021, z = 0.829 }, mouth = { x = 3.523, y = -0.002, z = 0.375 }, passenger = { x = -0.597, y = -0.021, z = 0.730 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.003, y = -0.021, z = 0.835 }, mouth = { x = 3.528, y = -0.005, z = 0.391 }, passenger = { x = -0.597, y = -0.021, z = 0.736 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.005, y = -0.019, z = 0.843 }, mouth = { x = 3.539, y = -0.012, z = 0.425 }, passenger = { x = -0.595, y = -0.019, z = 0.746 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.006, y = -0.017, z = 0.851 }, mouth = { x = 3.552, y = -0.017, z = 0.474 }, passenger = { x = -0.594, y = -0.017, z = 0.757 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.008, y = -0.014, z = 0.859 }, mouth = { x = 3.561, y = -0.017, z = 0.531 }, passenger = { x = -0.592, y = -0.014, z = 0.769 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.011, y = -0.011, z = 0.867 }, mouth = { x = 3.563, y = -0.009, z = 0.593 }, passenger = { x = -0.589, y = -0.011, z = 0.780 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.013, y = -0.008, z = 0.873 }, mouth = { x = 3.557, y = 0.007, z = 0.653 }, passenger = { x = -0.587, y = -0.008, z = 0.790 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.015, y = -0.005, z = 0.877 }, mouth = { x = 3.543, y = 0.030, z = 0.705 }, passenger = { x = -0.585, y = -0.005, z = 0.798 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.018, y = -0.002, z = 0.878 }, mouth = { x = 3.527, y = 0.055, z = 0.745 }, passenger = { x = -0.582, y = -0.002, z = 0.803 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.019, y = -0.001, z = 0.877 }, mouth = { x = 3.513, y = 0.074, z = 0.769 }, passenger = { x = -0.581, y = -0.001, z = 0.804 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.020, y = 0.001, z = 0.854 }, mouth = { x = 3.500, y = 0.193, z = 0.753 }, passenger = { x = -0.580, y = 0.001, z = 0.781 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.020, y = -0.001, z = 0.854 }, mouth = { x = 3.509, y = -0.030, z = 0.755 }, passenger = { x = -0.580, y = -0.001, z = 0.781 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.002, y = 0.000, z = 0.922 }, mouth = { x = 2.757, y = 0.000, z = 1.027 }, passenger = { x = -0.602, y = 0.000, z = 0.869 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.002, y = 0.000, z = 0.922 }, mouth = { x = 2.787, y = 0.005, z = 1.023 }, passenger = { x = -0.602, y = 0.000, z = 0.869 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = 0.000, y = 0.000, z = 0.923 }, mouth = { x = 2.867, y = 0.016, z = 1.012 }, passenger = { x = -0.600, y = 0.000, z = 0.868 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.002, y = 0.000, z = 0.925 }, mouth = { x = 2.979, y = 0.032, z = 0.993 }, passenger = { x = -0.598, y = 0.000, z = 0.867 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.005, y = 0.000, z = 0.926 }, mouth = { x = 3.107, y = 0.048, z = 0.967 }, passenger = { x = -0.595, y = 0.000, z = 0.865 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.009, y = 0.000, z = 0.928 }, mouth = { x = 3.234, y = 0.062, z = 0.934 }, passenger = { x = -0.591, y = 0.000, z = 0.863 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.013, y = 0.000, z = 0.929 }, mouth = { x = 3.346, y = 0.072, z = 0.898 }, passenger = { x = -0.587, y = 0.000, z = 0.862 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.016, y = 0.000, z = 0.930 }, mouth = { x = 3.432, y = 0.078, z = 0.866 }, passenger = { x = -0.584, y = 0.000, z = 0.860 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.019, y = 0.000, z = 0.931 }, mouth = { x = 3.487, y = 0.081, z = 0.842 }, passenger = { x = -0.581, y = 0.000, z = 0.859 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.020, y = 0.000, z = 0.931 }, mouth = { x = 3.507, y = 0.082, z = 0.832 }, passenger = { x = -0.580, y = 0.000, z = 0.859 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.846 }, mouth = { x = 2.885, y = 0.185, z = 0.922 }, passenger = { x = -0.600, y = 0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = 0.000, y = 0.002, z = 0.846 }, mouth = { x = 2.881, y = 0.190, z = 0.929 }, passenger = { x = -0.600, y = 0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.001, y = 0.002, z = 0.845 }, mouth = { x = 2.873, y = 0.169, z = 0.948 }, passenger = { x = -0.601, y = 0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = 0.001, z = 0.845 }, mouth = { x = 2.866, y = 0.126, z = 0.967 }, passenger = { x = -0.601, y = 0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = -0.002, y = 0.001, z = 0.845 }, mouth = { x = 2.863, y = 0.066, z = 0.978 }, passenger = { x = -0.602, y = 0.001, z = 0.788 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = 0.000, z = 0.845 }, mouth = { x = 2.868, y = -0.001, z = 0.971 }, passenger = { x = -0.601, y = 0.000, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.001, y = -0.001, z = 0.845 }, mouth = { x = 2.878, y = -0.065, z = 0.954 }, passenger = { x = -0.601, y = -0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = 0.000, y = -0.002, z = 0.846 }, mouth = { x = 2.886, y = -0.116, z = 0.935 }, passenger = { x = -0.600, y = -0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_08"] = { saddle = { x = 0.000, y = -0.002, z = 0.846 }, mouth = { x = 2.888, y = -0.146, z = 0.925 }, passenger = { x = -0.600, y = -0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_09"] = { saddle = { x = 0.000, y = -0.002, z = 0.846 }, mouth = { x = 2.884, y = -0.151, z = 0.932 }, passenger = { x = -0.600, y = -0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_10"] = { saddle = { x = -0.001, y = -0.002, z = 0.845 }, mouth = { x = 2.876, y = -0.130, z = 0.950 }, passenger = { x = -0.601, y = -0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_idle_11"] = { saddle = { x = -0.001, y = -0.001, z = 0.845 }, mouth = { x = 2.867, y = -0.086, z = 0.969 }, passenger = { x = -0.601, y = -0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_12"] = { saddle = { x = -0.002, y = -0.001, z = 0.845 }, mouth = { x = 2.863, y = -0.026, z = 0.978 }, passenger = { x = -0.602, y = -0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_13"] = { saddle = { x = -0.001, y = 0.000, z = 0.845 }, mouth = { x = 2.868, y = 0.041, z = 0.971 }, passenger = { x = -0.601, y = 0.000, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_14"] = { saddle = { x = -0.001, y = 0.001, z = 0.845 }, mouth = { x = 2.876, y = 0.105, z = 0.952 }, passenger = { x = -0.601, y = 0.001, z = 0.789 } },
        ["DragonBloodline.DBLF_idle_15"] = { saddle = { x = 0.000, y = 0.002, z = 0.846 }, mouth = { x = 2.883, y = 0.155, z = 0.933 }, passenger = { x = -0.600, y = 0.002, z = 0.790 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.045, y = 0.001, z = 0.937 }, mouth = { x = 3.754, y = 0.000, z = 1.029 }, passenger = { x = -0.555, y = 0.001, z = 0.835 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = 0.023, y = 0.001, z = 0.936 }, mouth = { x = 3.724, y = 0.000, z = 1.035 }, passenger = { x = -0.577, y = 0.001, z = 0.832 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.087, y = 0.001, z = 0.932 }, mouth = { x = 3.566, y = 0.000, z = 1.066 }, passenger = { x = -0.687, y = 0.001, z = 0.812 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.232, y = 0.001, z = 0.923 }, mouth = { x = 3.348, y = 0.000, z = 1.107 }, passenger = { x = -0.832, y = 0.001, z = 0.780 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.342, y = 0.001, z = 0.913 }, mouth = { x = 3.168, y = 0.000, z = 1.145 }, passenger = { x = -0.942, y = 0.001, z = 0.752 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.369, y = 0.013, z = 0.909 }, mouth = { x = 3.091, y = -0.001, z = 1.211 }, passenger = { x = -0.969, y = 0.013, z = 0.740 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.384, y = 0.064, z = 0.896 }, mouth = { x = 2.933, y = 0.173, z = 1.370 }, passenger = { x = -0.984, y = 0.064, z = 0.703 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = -0.349, y = 0.066, z = 0.900 }, mouth = { x = 2.988, y = 0.213, z = 1.364 }, passenger = { x = -0.949, y = 0.066, z = 0.712 } },
        ["DragonBloodline.DBLF_attack_08"] = { saddle = { x = -0.207, y = 0.043, z = 0.918 }, mouth = { x = 3.295, y = 0.143, z = 1.254 }, passenger = { x = -0.807, y = 0.043, z = 0.765 } },
        ["DragonBloodline.DBLF_attack_09"] = { saddle = { x = -0.039, y = 0.015, z = 0.933 }, mouth = { x = 3.613, y = 0.050, z = 1.109 }, passenger = { x = -0.639, y = 0.015, z = 0.816 } },
        ["DragonBloodline.DBLF_attack_10"] = { saddle = { x = 0.045, y = 0.001, z = 0.937 }, mouth = { x = 3.754, y = 0.000, z = 1.029 }, passenger = { x = -0.555, y = 0.001, z = 0.835 } },
    },
    robeModels = { G = "_Gelance" },  -- model name = frame item name .. suffix (DBL_Models3D_elance.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 9.1,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.846,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.084,  -- levels: mean saddle z - passenger z
    shape = "elance", scale = 1.0,
}
