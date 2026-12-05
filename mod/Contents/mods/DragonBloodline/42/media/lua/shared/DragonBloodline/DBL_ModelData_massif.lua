-- Fichier généré par formes_dragon.py : ne pas modifier à la main.
-- Forme « Massif des gouffres » (massif) du dragon, pour la robe N : même contrat que DragonBloodline.MODEL
-- (DBL_ModelData.lua) ; points relatifs à l'origine du modèle (x avant, y gauche en cases, z en étages).
-- passenger = siège du passager : PASSENGER_BACK case derrière la selle, à la hauteur du dos (ou de la
-- couverture) à cet endroit. L'échelle de la forme est déjà dans les .glb et dans ces points : scale = 1.
DragonBloodline = DragonBloodline or {}
DragonBloodline.SHAPES_DATA = DragonBloodline.SHAPES_DATA or {}
DragonBloodline.SHAPES_DATA.massif = {
    anims = {  -- each: fps, loop, frames = list of item full types in play order
        fly = { fps = 12.00, loop = true, frames = { "DragonBloodline.DBLF_fly_00", "DragonBloodline.DBLF_fly_01", "DragonBloodline.DBLF_fly_02", "DragonBloodline.DBLF_fly_03", "DragonBloodline.DBLF_fly_04", "DragonBloodline.DBLF_fly_05", "DragonBloodline.DBLF_fly_06", "DragonBloodline.DBLF_fly_07", "DragonBloodline.DBLF_fly_08", "DragonBloodline.DBLF_fly_09", "DragonBloodline.DBLF_fly_10", "DragonBloodline.DBLF_fly_11", "DragonBloodline.DBLF_fly_12", "DragonBloodline.DBLF_fly_13", "DragonBloodline.DBLF_fly_14", "DragonBloodline.DBLF_fly_15", "DragonBloodline.DBLF_fly_16", "DragonBloodline.DBLF_fly_17", "DragonBloodline.DBLF_fly_18", "DragonBloodline.DBLF_fly_19" } },
        glide = { fps = 1.00, loop = true, frames = { "DragonBloodline.DBLF_glide_00", "DragonBloodline.DBLF_glide_01" } },
        takeoff = { fps = 10.80, loop = false, frames = { "DragonBloodline.DBLF_takeoff_00", "DragonBloodline.DBLF_takeoff_01", "DragonBloodline.DBLF_takeoff_02", "DragonBloodline.DBLF_takeoff_03", "DragonBloodline.DBLF_takeoff_04", "DragonBloodline.DBLF_takeoff_05", "DragonBloodline.DBLF_takeoff_06", "DragonBloodline.DBLF_takeoff_07", "DragonBloodline.DBLF_takeoff_08", "DragonBloodline.DBLF_takeoff_09" } },
        idle = { fps = 3.20, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07", "DragonBloodline.DBLF_idle_08", "DragonBloodline.DBLF_idle_09", "DragonBloodline.DBLF_idle_10", "DragonBloodline.DBLF_idle_11", "DragonBloodline.DBLF_idle_12", "DragonBloodline.DBLF_idle_13", "DragonBloodline.DBLF_idle_14", "DragonBloodline.DBLF_idle_15" } },
        attack = { fps = 10.91, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07", "DragonBloodline.DBLF_attack_08", "DragonBloodline.DBLF_attack_09", "DragonBloodline.DBLF_attack_10" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.035, y = 0.000, z = 1.023 }, mouth = { x = 2.848, y = 0.067, z = 0.679 }, passenger = { x = -0.565, y = 0.000, z = 0.927 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.035, y = -0.001, z = 1.018 }, mouth = { x = 2.849, y = 0.063, z = 0.668 }, passenger = { x = -0.565, y = -0.001, z = 0.920 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.033, y = -0.005, z = 1.013 }, mouth = { x = 2.850, y = 0.050, z = 0.646 }, passenger = { x = -0.567, y = -0.005, z = 0.912 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.031, y = -0.011, z = 1.007 }, mouth = { x = 2.849, y = 0.035, z = 0.614 }, passenger = { x = -0.569, y = -0.011, z = 0.901 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.028, y = -0.018, z = 1.001 }, mouth = { x = 2.845, y = 0.020, z = 0.578 }, passenger = { x = -0.572, y = -0.018, z = 0.890 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.026, y = -0.026, z = 0.996 }, mouth = { x = 2.835, y = 0.009, z = 0.538 }, passenger = { x = -0.574, y = -0.026, z = 0.879 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.024, y = -0.033, z = 0.992 }, mouth = { x = 2.820, y = 0.004, z = 0.500 }, passenger = { x = -0.576, y = -0.033, z = 0.870 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.023, y = -0.041, z = 0.989 }, mouth = { x = 2.802, y = 0.004, z = 0.467 }, passenger = { x = -0.577, y = -0.041, z = 0.863 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.022, y = -0.047, z = 0.989 }, mouth = { x = 2.784, y = 0.008, z = 0.442 }, passenger = { x = -0.578, y = -0.047, z = 0.859 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.021, y = -0.051, z = 0.990 }, mouth = { x = 2.771, y = 0.012, z = 0.427 }, passenger = { x = -0.579, y = -0.051, z = 0.859 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.021, y = -0.052, z = 0.993 }, mouth = { x = 2.766, y = 0.014, z = 0.425 }, passenger = { x = -0.579, y = -0.052, z = 0.861 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.021, y = -0.051, z = 0.999 }, mouth = { x = 2.771, y = 0.012, z = 0.436 }, passenger = { x = -0.579, y = -0.051, z = 0.867 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.022, y = -0.047, z = 1.005 }, mouth = { x = 2.784, y = 0.008, z = 0.459 }, passenger = { x = -0.578, y = -0.047, z = 0.876 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.023, y = -0.041, z = 1.013 }, mouth = { x = 2.802, y = 0.004, z = 0.491 }, passenger = { x = -0.577, y = -0.041, z = 0.887 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.024, y = -0.033, z = 1.019 }, mouth = { x = 2.820, y = 0.004, z = 0.528 }, passenger = { x = -0.576, y = -0.033, z = 0.898 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.026, y = -0.026, z = 1.025 }, mouth = { x = 2.835, y = 0.009, z = 0.567 }, passenger = { x = -0.574, y = -0.026, z = 0.908 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.028, y = -0.018, z = 1.029 }, mouth = { x = 2.845, y = 0.020, z = 0.605 }, passenger = { x = -0.572, y = -0.018, z = 0.917 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.031, y = -0.011, z = 1.030 }, mouth = { x = 2.849, y = 0.035, z = 0.638 }, passenger = { x = -0.569, y = -0.011, z = 0.924 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.033, y = -0.005, z = 1.029 }, mouth = { x = 2.850, y = 0.050, z = 0.662 }, passenger = { x = -0.567, y = -0.005, z = 0.929 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.035, y = -0.001, z = 1.027 }, mouth = { x = 2.849, y = 0.063, z = 0.677 }, passenger = { x = -0.565, y = -0.001, z = 0.929 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.035, y = 0.001, z = 1.003 }, mouth = { x = 2.842, y = 0.143, z = 0.658 }, passenger = { x = -0.565, y = 0.001, z = 0.907 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.035, y = -0.001, z = 1.003 }, mouth = { x = 2.849, y = -0.008, z = 0.659 }, passenger = { x = -0.565, y = -0.001, z = 0.907 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.003, y = 0.000, z = 1.026 }, mouth = { x = 2.442, y = 0.000, z = 0.802 }, passenger = { x = -0.603, y = 0.000, z = 0.966 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.002, y = 0.000, z = 1.027 }, mouth = { x = 2.459, y = 0.004, z = 0.800 }, passenger = { x = -0.602, y = 0.000, z = 0.966 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = -0.001, y = 0.000, z = 1.030 }, mouth = { x = 2.502, y = 0.014, z = 0.795 }, passenger = { x = -0.601, y = 0.000, z = 0.965 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.003, y = 0.000, z = 1.034 }, mouth = { x = 2.562, y = 0.027, z = 0.787 }, passenger = { x = -0.597, y = 0.000, z = 0.964 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.008, y = 0.000, z = 1.039 }, mouth = { x = 2.631, y = 0.041, z = 0.775 }, passenger = { x = -0.592, y = 0.000, z = 0.963 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.014, y = 0.000, z = 1.044 }, mouth = { x = 2.699, y = 0.052, z = 0.759 }, passenger = { x = -0.586, y = 0.000, z = 0.961 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.021, y = 0.000, z = 1.048 }, mouth = { x = 2.760, y = 0.060, z = 0.743 }, passenger = { x = -0.579, y = 0.000, z = 0.960 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.028, y = 0.000, z = 1.052 }, mouth = { x = 2.807, y = 0.065, z = 0.727 }, passenger = { x = -0.572, y = 0.000, z = 0.959 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.033, y = 0.000, z = 1.054 }, mouth = { x = 2.837, y = 0.067, z = 0.716 }, passenger = { x = -0.567, y = 0.000, z = 0.959 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.035, y = 0.000, z = 1.055 }, mouth = { x = 2.848, y = 0.067, z = 0.711 }, passenger = { x = -0.565, y = 0.000, z = 0.959 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.979 }, mouth = { x = 2.511, y = 0.088, z = 0.737 }, passenger = { x = -0.600, y = 0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = 0.000, y = 0.002, z = 0.978 }, mouth = { x = 2.511, y = 0.091, z = 0.743 }, passenger = { x = -0.600, y = 0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.001, y = 0.002, z = 0.977 }, mouth = { x = 2.514, y = 0.082, z = 0.756 }, passenger = { x = -0.601, y = 0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.002, y = 0.001, z = 0.976 }, mouth = { x = 2.517, y = 0.063, z = 0.771 }, passenger = { x = -0.602, y = 0.001, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = -0.002, y = 0.001, z = 0.975 }, mouth = { x = 2.518, y = 0.037, z = 0.779 }, passenger = { x = -0.602, y = 0.001, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.002, y = 0.000, z = 0.976 }, mouth = { x = 2.519, y = 0.008, z = 0.774 }, passenger = { x = -0.602, y = 0.000, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.001, y = -0.001, z = 0.977 }, mouth = { x = 2.518, y = -0.020, z = 0.760 }, passenger = { x = -0.601, y = -0.001, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = 0.000, y = -0.002, z = 0.978 }, mouth = { x = 2.515, y = -0.042, z = 0.746 }, passenger = { x = -0.600, y = -0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_08"] = { saddle = { x = 0.000, y = -0.002, z = 0.979 }, mouth = { x = 2.513, y = -0.055, z = 0.739 }, passenger = { x = -0.600, y = -0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_09"] = { saddle = { x = 0.000, y = -0.002, z = 0.978 }, mouth = { x = 2.514, y = -0.057, z = 0.745 }, passenger = { x = -0.600, y = -0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_10"] = { saddle = { x = -0.001, y = -0.002, z = 0.977 }, mouth = { x = 2.516, y = -0.048, z = 0.759 }, passenger = { x = -0.601, y = -0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_11"] = { saddle = { x = -0.002, y = -0.001, z = 0.976 }, mouth = { x = 2.518, y = -0.029, z = 0.773 }, passenger = { x = -0.602, y = -0.001, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_12"] = { saddle = { x = -0.002, y = -0.001, z = 0.976 }, mouth = { x = 2.519, y = -0.003, z = 0.780 }, passenger = { x = -0.602, y = -0.001, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_13"] = { saddle = { x = -0.002, y = 0.000, z = 0.976 }, mouth = { x = 2.518, y = 0.026, z = 0.773 }, passenger = { x = -0.602, y = 0.000, z = 0.913 } },
        ["DragonBloodline.DBLF_idle_14"] = { saddle = { x = -0.001, y = 0.001, z = 0.977 }, mouth = { x = 2.516, y = 0.054, z = 0.759 }, passenger = { x = -0.601, y = 0.001, z = 0.914 } },
        ["DragonBloodline.DBLF_idle_15"] = { saddle = { x = 0.000, y = 0.002, z = 0.978 }, mouth = { x = 2.513, y = 0.076, z = 0.744 }, passenger = { x = -0.600, y = 0.002, z = 0.914 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.058, y = 0.001, z = 1.123 }, mouth = { x = 3.110, y = 0.000, z = 0.936 }, passenger = { x = -0.542, y = 0.001, z = 1.010 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = 0.030, y = 0.001, z = 1.123 }, mouth = { x = 3.082, y = 0.000, z = 0.941 }, passenger = { x = -0.570, y = 0.001, z = 1.006 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.113, y = 0.001, z = 1.120 }, mouth = { x = 2.938, y = 0.000, z = 0.969 }, passenger = { x = -0.713, y = 0.001, z = 0.987 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.301, y = 0.001, z = 1.111 }, mouth = { x = 2.737, y = 0.000, z = 1.005 }, passenger = { x = -0.901, y = 0.001, z = 0.954 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.445, y = 0.001, z = 1.101 }, mouth = { x = 2.574, y = 0.000, z = 1.038 }, passenger = { x = -1.045, y = 0.001, z = 0.922 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.485, y = 0.026, z = 1.094 }, mouth = { x = 2.521, y = -0.025, z = 1.091 }, passenger = { x = -1.085, y = 0.026, z = 0.905 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.508, y = 0.133, z = 1.073 }, mouth = { x = 2.436, y = -0.001, z = 1.230 }, passenger = { x = -1.108, y = 0.133, z = 0.859 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = -0.463, y = 0.137, z = 1.076 }, mouth = { x = 2.489, y = 0.026, z = 1.225 }, passenger = { x = -1.063, y = 0.137, z = 0.870 } },
        ["DragonBloodline.DBLF_attack_08"] = { saddle = { x = -0.276, y = 0.090, z = 1.101 }, mouth = { x = 2.742, y = 0.023, z = 1.124 }, passenger = { x = -0.876, y = 0.090, z = 0.939 } },
        ["DragonBloodline.DBLF_attack_09"] = { saddle = { x = -0.053, y = 0.031, z = 1.119 }, mouth = { x = 2.998, y = 0.011, z = 1.000 }, passenger = { x = -0.653, y = 0.031, z = 0.990 } },
        ["DragonBloodline.DBLF_attack_10"] = { saddle = { x = 0.058, y = 0.001, z = 1.123 }, mouth = { x = 3.110, y = 0.000, z = 0.936 }, passenger = { x = -0.542, y = 0.001, z = 1.010 } },
    },
    robeModels = { N = "_Nmassif" },  -- model name = frame item name .. suffix (DBL_Models3D_massif.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.8,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.979,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.102,  -- levels: mean saddle z - passenger z
    shape = "massif", scale = 1.0,
}
