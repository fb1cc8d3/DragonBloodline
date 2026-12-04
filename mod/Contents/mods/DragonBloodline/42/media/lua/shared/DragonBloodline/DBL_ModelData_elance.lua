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
        idle = { fps = 1.60, loop = true, frames = { "DragonBloodline.DBLF_idle_00", "DragonBloodline.DBLF_idle_01", "DragonBloodline.DBLF_idle_02", "DragonBloodline.DBLF_idle_03", "DragonBloodline.DBLF_idle_04", "DragonBloodline.DBLF_idle_05", "DragonBloodline.DBLF_idle_06", "DragonBloodline.DBLF_idle_07" } },
        attack = { fps = 7.64, loop = false, frames = { "DragonBloodline.DBLF_attack_00", "DragonBloodline.DBLF_attack_01", "DragonBloodline.DBLF_attack_02", "DragonBloodline.DBLF_attack_03", "DragonBloodline.DBLF_attack_04", "DragonBloodline.DBLF_attack_05", "DragonBloodline.DBLF_attack_06", "DragonBloodline.DBLF_attack_07" } },
    },
    points = {
        ["DragonBloodline.DBLF_fly_00"] = { saddle = { x = 0.030, y = 0.000, z = 0.871 }, mouth = { x = 3.467, y = 0.081, z = 0.748 }, passenger = { x = -0.570, y = 0.000, z = 0.792 } },
        ["DragonBloodline.DBLF_fly_01"] = { saddle = { x = 0.030, y = -0.001, z = 0.866 }, mouth = { x = 3.472, y = 0.074, z = 0.734 }, passenger = { x = -0.570, y = -0.001, z = 0.785 } },
        ["DragonBloodline.DBLF_fly_02"] = { saddle = { x = 0.029, y = -0.003, z = 0.859 }, mouth = { x = 3.485, y = 0.055, z = 0.702 }, passenger = { x = -0.571, y = -0.003, z = 0.776 } },
        ["DragonBloodline.DBLF_fly_03"] = { saddle = { x = 0.028, y = -0.007, z = 0.852 }, mouth = { x = 3.501, y = 0.031, z = 0.656 }, passenger = { x = -0.572, y = -0.007, z = 0.765 } },
        ["DragonBloodline.DBLF_fly_04"] = { saddle = { x = 0.027, y = -0.011, z = 0.844 }, mouth = { x = 3.514, y = 0.008, z = 0.601 }, passenger = { x = -0.573, y = -0.011, z = 0.752 } },
        ["DragonBloodline.DBLF_fly_05"] = { saddle = { x = 0.027, y = -0.016, z = 0.836 }, mouth = { x = 3.520, y = -0.009, z = 0.541 }, passenger = { x = -0.573, y = -0.016, z = 0.741 } },
        ["DragonBloodline.DBLF_fly_06"] = { saddle = { x = 0.026, y = -0.020, z = 0.830 }, mouth = { x = 3.517, y = -0.017, z = 0.482 }, passenger = { x = -0.574, y = -0.020, z = 0.730 } },
        ["DragonBloodline.DBLF_fly_07"] = { saddle = { x = 0.026, y = -0.024, z = 0.826 }, mouth = { x = 3.507, y = -0.017, z = 0.430 }, passenger = { x = -0.574, y = -0.024, z = 0.722 } },
        ["DragonBloodline.DBLF_fly_08"] = { saddle = { x = 0.025, y = -0.028, z = 0.824 }, mouth = { x = 3.495, y = -0.011, z = 0.388 }, passenger = { x = -0.575, y = -0.028, z = 0.717 } },
        ["DragonBloodline.DBLF_fly_09"] = { saddle = { x = 0.025, y = -0.030, z = 0.824 }, mouth = { x = 3.483, y = -0.005, z = 0.363 }, passenger = { x = -0.575, y = -0.030, z = 0.716 } },
        ["DragonBloodline.DBLF_fly_10"] = { saddle = { x = 0.025, y = -0.031, z = 0.827 }, mouth = { x = 3.479, y = -0.003, z = 0.356 }, passenger = { x = -0.575, y = -0.031, z = 0.719 } },
        ["DragonBloodline.DBLF_fly_11"] = { saddle = { x = 0.025, y = -0.030, z = 0.833 }, mouth = { x = 3.483, y = -0.005, z = 0.372 }, passenger = { x = -0.575, y = -0.030, z = 0.725 } },
        ["DragonBloodline.DBLF_fly_12"] = { saddle = { x = 0.025, y = -0.028, z = 0.841 }, mouth = { x = 3.495, y = -0.011, z = 0.405 }, passenger = { x = -0.575, y = -0.028, z = 0.735 } },
        ["DragonBloodline.DBLF_fly_13"] = { saddle = { x = 0.026, y = -0.024, z = 0.849 }, mouth = { x = 3.507, y = -0.017, z = 0.453 }, passenger = { x = -0.574, y = -0.024, z = 0.746 } },
        ["DragonBloodline.DBLF_fly_14"] = { saddle = { x = 0.026, y = -0.020, z = 0.858 }, mouth = { x = 3.517, y = -0.017, z = 0.510 }, passenger = { x = -0.574, y = -0.020, z = 0.758 } },
        ["DragonBloodline.DBLF_fly_15"] = { saddle = { x = 0.027, y = -0.016, z = 0.865 }, mouth = { x = 3.520, y = -0.009, z = 0.570 }, passenger = { x = -0.573, y = -0.016, z = 0.770 } },
        ["DragonBloodline.DBLF_fly_16"] = { saddle = { x = 0.027, y = -0.011, z = 0.871 }, mouth = { x = 3.514, y = 0.008, z = 0.629 }, passenger = { x = -0.573, y = -0.011, z = 0.780 } },
        ["DragonBloodline.DBLF_fly_17"] = { saddle = { x = 0.028, y = -0.007, z = 0.875 }, mouth = { x = 3.501, y = 0.031, z = 0.680 }, passenger = { x = -0.572, y = -0.007, z = 0.788 } },
        ["DragonBloodline.DBLF_fly_18"] = { saddle = { x = 0.029, y = -0.003, z = 0.876 }, mouth = { x = 3.485, y = 0.055, z = 0.719 }, passenger = { x = -0.571, y = -0.003, z = 0.793 } },
        ["DragonBloodline.DBLF_fly_19"] = { saddle = { x = 0.030, y = -0.001, z = 0.875 }, mouth = { x = 3.472, y = 0.074, z = 0.743 }, passenger = { x = -0.570, y = -0.001, z = 0.794 } },
        ["DragonBloodline.DBLF_glide_00"] = { saddle = { x = 0.030, y = 0.001, z = 0.852 }, mouth = { x = 3.460, y = 0.190, z = 0.726 }, passenger = { x = -0.570, y = 0.001, z = 0.772 } },
        ["DragonBloodline.DBLF_glide_01"] = { saddle = { x = 0.030, y = -0.001, z = 0.852 }, mouth = { x = 3.469, y = -0.028, z = 0.729 }, passenger = { x = -0.570, y = -0.001, z = 0.772 } },
        ["DragonBloodline.DBLF_takeoff_00"] = { saddle = { x = -0.004, y = 0.000, z = 0.914 }, mouth = { x = 2.736, y = 0.000, z = 0.992 }, passenger = { x = -0.604, y = 0.000, z = 0.854 } },
        ["DragonBloodline.DBLF_takeoff_01"] = { saddle = { x = -0.003, y = 0.000, z = 0.914 }, mouth = { x = 2.766, y = 0.005, z = 0.989 }, passenger = { x = -0.603, y = 0.000, z = 0.854 } },
        ["DragonBloodline.DBLF_takeoff_02"] = { saddle = { x = -0.001, y = 0.000, z = 0.916 }, mouth = { x = 2.843, y = 0.016, z = 0.978 }, passenger = { x = -0.601, y = 0.000, z = 0.854 } },
        ["DragonBloodline.DBLF_takeoff_03"] = { saddle = { x = 0.003, y = 0.000, z = 0.918 }, mouth = { x = 2.952, y = 0.031, z = 0.960 }, passenger = { x = -0.597, y = 0.000, z = 0.853 } },
        ["DragonBloodline.DBLF_takeoff_04"] = { saddle = { x = 0.008, y = 0.000, z = 0.920 }, mouth = { x = 3.077, y = 0.047, z = 0.935 }, passenger = { x = -0.592, y = 0.000, z = 0.852 } },
        ["DragonBloodline.DBLF_takeoff_05"] = { saddle = { x = 0.013, y = 0.000, z = 0.923 }, mouth = { x = 3.201, y = 0.061, z = 0.903 }, passenger = { x = -0.587, y = 0.000, z = 0.851 } },
        ["DragonBloodline.DBLF_takeoff_06"] = { saddle = { x = 0.019, y = 0.000, z = 0.925 }, mouth = { x = 3.310, y = 0.071, z = 0.868 }, passenger = { x = -0.581, y = 0.000, z = 0.850 } },
        ["DragonBloodline.DBLF_takeoff_07"] = { saddle = { x = 0.025, y = 0.000, z = 0.926 }, mouth = { x = 3.394, y = 0.077, z = 0.836 }, passenger = { x = -0.575, y = 0.000, z = 0.849 } },
        ["DragonBloodline.DBLF_takeoff_08"] = { saddle = { x = 0.028, y = 0.000, z = 0.927 }, mouth = { x = 3.447, y = 0.080, z = 0.813 }, passenger = { x = -0.572, y = 0.000, z = 0.848 } },
        ["DragonBloodline.DBLF_takeoff_09"] = { saddle = { x = 0.030, y = 0.000, z = 0.927 }, mouth = { x = 3.467, y = 0.081, z = 0.804 }, passenger = { x = -0.570, y = 0.000, z = 0.848 } },
        ["DragonBloodline.DBLF_idle_00"] = { saddle = { x = 0.000, y = 0.004, z = 0.841 }, mouth = { x = 2.861, y = 0.179, z = 0.891 }, passenger = { x = -0.600, y = 0.004, z = 0.778 } },
        ["DragonBloodline.DBLF_idle_01"] = { saddle = { x = -0.001, y = 0.003, z = 0.840 }, mouth = { x = 2.850, y = 0.164, z = 0.916 }, passenger = { x = -0.601, y = 0.003, z = 0.777 } },
        ["DragonBloodline.DBLF_idle_02"] = { saddle = { x = -0.002, y = 0.001, z = 0.839 }, mouth = { x = 2.840, y = 0.064, z = 0.945 }, passenger = { x = -0.602, y = 0.001, z = 0.776 } },
        ["DragonBloodline.DBLF_idle_03"] = { saddle = { x = -0.001, y = -0.002, z = 0.840 }, mouth = { x = 2.854, y = -0.062, z = 0.922 }, passenger = { x = -0.601, y = -0.002, z = 0.777 } },
        ["DragonBloodline.DBLF_idle_04"] = { saddle = { x = 0.000, y = -0.004, z = 0.841 }, mouth = { x = 2.864, y = -0.140, z = 0.894 }, passenger = { x = -0.600, y = -0.004, z = 0.778 } },
        ["DragonBloodline.DBLF_idle_05"] = { saddle = { x = -0.001, y = -0.003, z = 0.840 }, mouth = { x = 2.853, y = -0.125, z = 0.918 }, passenger = { x = -0.601, y = -0.003, z = 0.777 } },
        ["DragonBloodline.DBLF_idle_06"] = { saddle = { x = -0.002, y = -0.001, z = 0.839 }, mouth = { x = 2.841, y = -0.025, z = 0.946 }, passenger = { x = -0.602, y = -0.001, z = 0.777 } },
        ["DragonBloodline.DBLF_idle_07"] = { saddle = { x = -0.001, y = 0.002, z = 0.840 }, mouth = { x = 2.853, y = 0.102, z = 0.920 }, passenger = { x = -0.601, y = 0.002, z = 0.777 } },
        ["DragonBloodline.DBLF_attack_00"] = { saddle = { x = 0.058, y = 0.001, z = 0.934 }, mouth = { x = 3.712, y = 0.000, z = 1.005 }, passenger = { x = -0.542, y = 0.001, z = 0.824 } },
        ["DragonBloodline.DBLF_attack_01"] = { saddle = { x = -0.001, y = 0.001, z = 0.933 }, mouth = { x = 3.631, y = 0.000, z = 1.020 }, passenger = { x = -0.601, y = 0.001, z = 0.814 } },
        ["DragonBloodline.DBLF_attack_02"] = { saddle = { x = -0.199, y = 0.001, z = 0.922 }, mouth = { x = 3.347, y = 0.000, z = 1.073 }, passenger = { x = -0.799, y = 0.001, z = 0.773 } },
        ["DragonBloodline.DBLF_attack_03"] = { saddle = { x = -0.344, y = 0.001, z = 0.908 }, mouth = { x = 3.117, y = 0.000, z = 1.125 }, passenger = { x = -0.944, y = 0.001, z = 0.735 } },
        ["DragonBloodline.DBLF_attack_04"] = { saddle = { x = -0.371, y = 0.069, z = 0.894 }, mouth = { x = 2.954, y = 0.096, z = 1.305 }, passenger = { x = -0.971, y = 0.069, z = 0.694 } },
        ["DragonBloodline.DBLF_attack_05"] = { saddle = { x = -0.325, y = 0.084, z = 0.895 }, mouth = { x = 2.999, y = 0.196, z = 1.322 }, passenger = { x = -0.925, y = 0.084, z = 0.698 } },
        ["DragonBloodline.DBLF_attack_06"] = { saddle = { x = -0.095, y = 0.035, z = 0.924 }, mouth = { x = 3.456, y = 0.085, z = 1.142 }, passenger = { x = -0.695, y = 0.035, z = 0.783 } },
        ["DragonBloodline.DBLF_attack_07"] = { saddle = { x = 0.058, y = 0.001, z = 0.934 }, mouth = { x = 3.712, y = 0.000, z = 1.005 }, passenger = { x = -0.542, y = 0.001, z = 0.824 } },
    },
    robeModels = { G = "_Gelance" },  -- model name = frame item name .. suffix (DBL_Models3D_elance.txt)
    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg
    wingspan = 9.0,        -- tiles, for the 2D ground shadow
    saddleHeightIdle = 0.841,  -- levels above the ground, idle pose
    passengerBack = 0.6,  -- tiles behind the saddle (passenger = the per-frame point)
    passengerDrop = 0.093,  -- levels: mean saddle z - passenger z
    shape = "elance", scale = 1.0,
}
