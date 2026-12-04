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
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.042, y = 0.000, z = 1.006 }, mouth = { x = 2.817, y = 0.067, z = 0.656 }, passenger = { x = -0.558, y = 0.000, z = 0.928 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.042, y = -0.002, z = 1.001 }, mouth = { x = 2.817, y = 0.062, z = 0.645 }, passenger = { x = -0.558, y = -0.002, z = 0.921 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.041, y = -0.006, z = 0.996 }, mouth = { x = 2.818, y = 0.050, z = 0.623 }, passenger = { x = -0.559, y = -0.006, z = 0.912 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.040, y = -0.013, z = 0.990 }, mouth = { x = 2.817, y = 0.034, z = 0.592 }, passenger = { x = -0.560, y = -0.013, z = 0.901 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.040, y = -0.021, z = 0.985 }, mouth = { x = 2.813, y = 0.020, z = 0.556 }, passenger = { x = -0.560, y = -0.021, z = 0.890 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.040, y = -0.030, z = 0.980 }, mouth = { x = 2.802, y = 0.009, z = 0.517 }, passenger = { x = -0.560, y = -0.030, z = 0.878 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.040, y = -0.040, z = 0.976 }, mouth = { x = 2.787, y = 0.004, z = 0.480 }, passenger = { x = -0.560, y = -0.040, z = 0.869 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.041, y = -0.049, z = 0.974 }, mouth = { x = 2.770, y = 0.004, z = 0.448 }, passenger = { x = -0.559, y = -0.049, z = 0.862 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.041, y = -0.056, z = 0.973 }, mouth = { x = 2.752, y = 0.007, z = 0.423 }, passenger = { x = -0.559, y = -0.056, z = 0.857 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.042, y = -0.061, z = 0.975 }, mouth = { x = 2.739, y = 0.011, z = 0.408 }, passenger = { x = -0.558, y = -0.061, z = 0.857 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.042, y = -0.062, z = 0.978 }, mouth = { x = 2.734, y = 0.013, z = 0.406 }, passenger = { x = -0.558, y = -0.062, z = 0.859 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.042, y = -0.061, z = 0.984 }, mouth = { x = 2.739, y = 0.011, z = 0.417 }, passenger = { x = -0.558, y = -0.061, z = 0.865 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.041, y = -0.056, z = 0.990 }, mouth = { x = 2.752, y = 0.007, z = 0.440 }, passenger = { x = -0.559, y = -0.056, z = 0.874 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.041, y = -0.049, z = 0.997 }, mouth = { x = 2.770, y = 0.004, z = 0.471 }, passenger = { x = -0.559, y = -0.049, z = 0.885 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.040, y = -0.040, z = 1.004 }, mouth = { x = 2.787, y = 0.004, z = 0.507 }, passenger = { x = -0.560, y = -0.040, z = 0.896 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.040, y = -0.030, z = 1.009 }, mouth = { x = 2.802, y = 0.009, z = 0.546 }, passenger = { x = -0.560, y = -0.030, z = 0.907 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.040, y = -0.021, z = 1.012 }, mouth = { x = 2.813, y = 0.020, z = 0.583 }, passenger = { x = -0.560, y = -0.021, z = 0.917 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.040, y = -0.013, z = 1.014 }, mouth = { x = 2.817, y = 0.034, z = 0.616 }, passenger = { x = -0.560, y = -0.013, z = 0.925 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.041, y = -0.006, z = 1.013 }, mouth = { x = 2.818, y = 0.050, z = 0.640 }, passenger = { x = -0.559, y = -0.006, z = 0.929 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.042, y = -0.002, z = 1.010 }, mouth = { x = 2.817, y = 0.062, z = 0.654 }, passenger = { x = -0.558, y = -0.002, z = 0.930 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.042, y = 0.001, z = 0.986 }, mouth = { x = 2.811, y = 0.141, z = 0.634 }, passenger = { x = -0.558, y = 0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.042, y = -0.001, z = 0.986 }, mouth = { x = 2.818, y = -0.007, z = 0.636 }, passenger = { x = -0.558, y = -0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.003, y = 0.000, z = 1.001 }, mouth = { x = 2.422, y = 0.000, z = 0.775 }, passenger = { x = -0.603, y = 0.000, z = 0.959 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.003, y = 0.000, z = 1.003 }, mouth = { x = 2.438, y = 0.004, z = 0.773 }, passenger = { x = -0.603, y = 0.000, z = 0.959 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = -0.001, y = 0.000, z = 1.006 }, mouth = { x = 2.479, y = 0.014, z = 0.768 }, passenger = { x = -0.601, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.003, y = 0.000, z = 1.011 }, mouth = { x = 2.538, y = 0.027, z = 0.760 }, passenger = { x = -0.597, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.009, y = 0.000, z = 1.017 }, mouth = { x = 2.605, y = 0.040, z = 0.748 }, passenger = { x = -0.591, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.017, y = 0.000, z = 1.023 }, mouth = { x = 2.672, y = 0.052, z = 0.734 }, passenger = { x = -0.583, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.026, y = 0.000, z = 1.029 }, mouth = { x = 2.731, y = 0.060, z = 0.717 }, passenger = { x = -0.574, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.034, y = 0.000, z = 1.033 }, mouth = { x = 2.777, y = 0.064, z = 0.702 }, passenger = { x = -0.566, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.040, y = 0.000, z = 1.035 }, mouth = { x = 2.806, y = 0.066, z = 0.691 }, passenger = { x = -0.560, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.042, y = 0.000, z = 1.036 }, mouth = { x = 2.817, y = 0.067, z = 0.687 }, passenger = { x = -0.558, y = 0.000, z = 0.958 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.002, z = 0.957 }, mouth = { x = 2.488, y = 0.085, z = 0.711 }, passenger = { x = -0.600, y = 0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = 0.000, y = 0.002, z = 0.956 }, mouth = { x = 2.489, y = 0.087, z = 0.717 }, passenger = { x = -0.600, y = 0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.001, y = 0.002, z = 0.955 }, mouth = { x = 2.492, y = 0.079, z = 0.731 }, passenger = { x = -0.601, y = 0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.002, y = 0.001, z = 0.954 }, mouth = { x = 2.495, y = 0.061, z = 0.745 }, passenger = { x = -0.602, y = 0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = -0.002, y = 0.001, z = 0.953 }, mouth = { x = 2.496, y = 0.036, z = 0.753 }, passenger = { x = -0.602, y = 0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.002, y = 0.000, z = 0.954 }, mouth = { x = 2.497, y = 0.008, z = 0.748 }, passenger = { x = -0.602, y = 0.000, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.001, y = -0.001, z = 0.955 }, mouth = { x = 2.495, y = -0.019, z = 0.734 }, passenger = { x = -0.601, y = -0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = 0.000, y = -0.002, z = 0.956 }, mouth = { x = 2.493, y = -0.040, z = 0.721 }, passenger = { x = -0.600, y = -0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_08"] = { saddle = { x = 0.000, y = -0.002, z = 0.957 }, mouth = { x = 2.491, y = -0.052, z = 0.714 }, passenger = { x = -0.600, y = -0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_09"] = { saddle = { x = 0.000, y = -0.002, z = 0.956 }, mouth = { x = 2.492, y = -0.055, z = 0.719 }, passenger = { x = -0.600, y = -0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_10"] = { saddle = { x = -0.001, y = -0.002, z = 0.955 }, mouth = { x = 2.494, y = -0.046, z = 0.733 }, passenger = { x = -0.601, y = -0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_11"] = { saddle = { x = -0.002, y = -0.001, z = 0.954 }, mouth = { x = 2.496, y = -0.028, z = 0.747 }, passenger = { x = -0.602, y = -0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_12"] = { saddle = { x = -0.002, y = -0.001, z = 0.953 }, mouth = { x = 2.497, y = -0.003, z = 0.753 }, passenger = { x = -0.602, y = -0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_13"] = { saddle = { x = -0.002, y = 0.000, z = 0.954 }, mouth = { x = 2.496, y = 0.026, z = 0.747 }, passenger = { x = -0.602, y = 0.000, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_14"] = { saddle = { x = -0.001, y = 0.001, z = 0.955 }, mouth = { x = 2.494, y = 0.052, z = 0.733 }, passenger = { x = -0.601, y = 0.001, z = 0.908 } },
        ["DragonBloodline.DBLF_idle_15"] = { saddle = { x = 0.000, y = 0.002, z = 0.956 }, mouth = { x = 2.490, y = 0.073, z = 0.719 }, passenger = { x = -0.600, y = 0.002, z = 0.908 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.074, y = 0.001, z = 1.106 }, mouth = { x = 3.076, y = 0.000, z = 0.916 }, passenger = { x = -0.526, y = 0.001, z = 1.015 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = 0.047, y = 0.001, z = 1.106 }, mouth = { x = 3.049, y = 0.000, z = 0.921 }, passenger = { x = -0.553, y = 0.001, z = 1.011 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.094, y = 0.001, z = 1.104 }, mouth = { x = 2.908, y = 0.000, z = 0.947 }, passenger = { x = -0.694, y = 0.001, z = 0.990 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.281, y = 0.001, z = 1.095 }, mouth = { x = 2.712, y = 0.000, z = 0.982 }, passenger = { x = -0.881, y = 0.001, z = 0.954 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.424, y = 0.001, z = 1.084 }, mouth = { x = 2.554, y = 0.000, z = 1.015 }, passenger = { x = -1.024, y = 0.001, z = 0.921 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.464, y = 0.029, z = 1.077 }, mouth = { x = 2.503, y = -0.025, z = 1.067 }, passenger = { x = -1.064, y = 0.029, z = 0.903 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.484, y = 0.148, z = 1.053 }, mouth = { x = 2.420, y = -0.005, z = 1.204 }, passenger = { x = -1.084, y = 0.148, z = 0.848 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = -0.440, y = 0.153, z = 1.056 }, mouth = { x = 2.471, y = 0.021, z = 1.199 }, passenger = { x = -1.040, y = 0.153, z = 0.858 } },
        ["DragonBloodline.DBLF_attack_08"] = { saddle = { x = -0.256, y = 0.101, z = 1.082 }, mouth = { x = 2.718, y = 0.021, z = 1.100 }, passenger = { x = -0.856, y = 0.101, z = 0.928 } },
        ["DragonBloodline.DBLF_attack_09"] = { saddle = { x = -0.036, y = 0.035, z = 1.102 }, mouth = { x = 2.967, y = 0.010, z = 0.979 }, passenger = { x = -0.636, y = 0.035, z = 0.991 } },
        ["DragonBloodline.DBLF_attack_10"] = { saddle = { x = 0.074, y = 0.001, z = 1.106 }, mouth = { x = 3.076, y = 0.000, z = 0.916 }, passenger = { x = -0.526, y = 0.001, z = 1.015 } },
    },
    robeModels = { N = "_Nmassif" },  -- model name = frame item name .. suffix (DBL_Models3D_massif.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 8.8,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.957,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.086,  -- levels: mean saddle z - passenger z
    shape = "massif", scale = 1.0,
}
