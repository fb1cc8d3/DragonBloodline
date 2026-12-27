# Mutations du mod Dragon Bloodline 0.4 : chaque règle importante (paliers, XP, endurance, charges, propriétaire,
# nid, partie 0.3, option Progression, corrections de la relecture, robes et formes, besoins du dragon) est cassée dans une COPIE des dossiers
# media/lua et media/scripts (le dépôt n'est jamais modifié ; les autres dossiers de media/ sont des liens) ; le banc
# indiqué doit échouer, sur une vérification (une erreur Lua ne compte pas : « ERREUR LUA »).
# Usage : python3 -I tests/mutations_04.py <dépôt> <dossier de sortie, hors du dépôt> [numéros…]
# Résultat : une ligne par mutation (« attrapée » + le message d'échec du banc) et <sortie>/result.json.
# Le 2026-11-29 : 33 mutations, 33 attrapées ; après la relecture : voir le rapport M2 ; robes (0.4.2) : rapport M3 ;
# formes des robes (0.4.3, bancs « solo-real » et « mp-real » : avec les données du mod) : rapport M4 ;
# besoins de ton dragon (0.5) : rapport M5 ; relecture 0.5 et interface (fiche B, moodles C, ligne A) : rapport M6 ;
# 0.6 stabilisation (vol en solo sans debug, journal de test, « % » de Kahlua, relecture) : rapport R_stabilisation ;
# 0.8 (C8, variantes du Registre, carnet de Knox, note BRAISE, règles de l'histoire) : 10 de plus, 277 sur 277 le 2026-12-05.
# 0.9 (« Le souffle qui cuit » : cokerie, API, mue, onguents, sifflet, saut, reposoirs, tertre, cueillette) : 39 de plus,
# dont 11 sur le banc multijoueur (scénario v) ; 11 anciennes mutations précisées (le code de la 0.9 reprend leurs lignes).
# Essai en jeu de la 0.9 (2026-12-06) : 2 de plus sur le banc « lore » (UseDelta de l'onguent, DBL.VERSION) ; mod.info
# est relié dans chaque copie (le banc « lore » compare sa version à DBL.VERSION).
# 0.10 (« La radio du Creux » : Earl, AEBS, cassette) : 15 de plus, dont 2 sur le banc multijoueur (scénario w) ;
# après l'essai sur serveur dédié (2026-12-06 : le serveur lit nos traductions lui-même, jamais de ligne mélangée) et en
# solo (« %1$s » du jeu) : 8 de plus.
# 0.10.1 (ligne de l'AEBS une fois par passage ; recettes en objets entiers, jarre détruite vide ; écailles hors des
# villes et des routes) : 9 de plus ; 3 précisées (dont la version, 318).
# 0.10.3 (zombie collé décalé en solo : la garde « distant » seulement en multijoueur) : 1 de plus ; la version
# précisée (elle visait encore 0.10.1).
# 0.10.4 (DBL_mounted / DBL_passenger envoyés au serveur : la copie du serveur revient à la reconnexion ; au retour,
# l'effacement part au premier tick) : 5 de plus sur le banc multijoueur (scénarios c, d et x) ; la version précisée.
# 0.10.5 (jeu 42.23 : setNoClip à un argument, refusé sans le rôle ; bancs en 42.23 par défaut, « 42.22 » en option) :
# 3 de plus ; numéros en ligne repris par un nouveau venu (scénario y) : 2 de plus ; 1 précisée (son texte citait
# l'ancien appel) ; la version précisée.
import os, shutil, subprocess, sys, json
WT, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
ONLY = set(int(a) for a in sys.argv[3:])
MEDIA = os.path.join(WT, "mod/Contents/mods/DragonBloodline/42/media")
COPIED = ("lua", "scripts")
R = "lua/client/DragonBloodline/DBL_Ride.lua"; SV = "lua/server/DragonBloodline/DBL_Server.lua"
SIM = "lua/shared/DragonBloodline/DBL_Sim.lua"; DR = "lua/shared/DragonBloodline/DBL_Dragon.lua"
SK = "lua/shared/DragonBloodline/DBL_Skill.lua"; NC = "lua/client/DragonBloodline/DBL_NetClient.lua"
FI = "lua/client/DragonBloodline/DBL_Fire.lua"; LT = "scripts/DragonBloodline/DBL_Lore.txt"
RB = "lua/shared/DragonBloodline/DBL_Robes.lua"; CO = "lua/shared/DragonBloodline/DBL_Core.lua"
RE = "lua/client/DragonBloodline/DBL_Render.lua"
NE = "lua/shared/DragonBloodline/DBL_Needs.lua"; CA = "lua/client/DragonBloodline/DBL_Care.lua"
NT = "lua/shared/DragonBloodline/DBL_Net.lua"; CL = "lua/client/DragonBloodline/DBL_Client.lua"
MO = "lua/client/DragonBloodline/DBL_Moodles.lua"
LO = "lua/shared/DragonBloodline/DBL_Lore.lua"; LL = "lua/server/DragonBloodline/DBL_LoreLoot.lua"
PTF = "lua/shared/Translate/FR/Print_Text.json"
LS = "lua/server/DragonBloodline/DBL_LoreServer.lua"
SOLO, MP, LORE = "solo", "mp", "lore"
SOLOR, MPR = "solo-real", "mp-real"      # bancs avec les données du mod (les formes des robes n'y sont que là, 0.4.3)
# (nom, fichier, [(ancien, nouveau), …] ou (ancien, nouveau), banc, scénario MP)
M = [
 ("plafond d'altitude du palier ignoré chez le joueur", R, ("local cap = math.max(ground + maxAlt + saddle, roofAlt)", "local cap = math.max(ground + 7 + saddle, roofAlt)"), SOLO, None),
 ("serveur : altitude forgée acceptée", SV, ("    if z > cap then\n        DBL.logEvery(\"ridealt\"", "    if false then\n        DBL.logEvery(\"ridealt\""), MP, "j"),
 ("serveur : vitesse forgée acceptée", SV, ("    if jump > allowed then\n        local k = allowed / jump", "    if false then\n        local k = allowed / jump"), MP, "j"),
 ("serveur : passager permis sans le palier 4", SIM, ("    if not Skill.canCarry(Skill.tier(DBL.playerByNetId(d.r))) then return false, \"IGUI_DBL_NoPassengerYet\" end", "    if false then return false, \"IGUI_DBL_NoPassengerYet\" end"), MP, "j"),
 ("serveur : souffle permis au niveau 0", SV, ("    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\""), SOLO, None),
 ("serveur : souffle permis au niveau 0 (MP)", SV, ("    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\""), MP, "j"),
 ("serveur : pas de délai entre deux souffles", SV, ("    if now - r.breathMs < cooldownMs then", "    if false then"), SOLO, None),
 ("serveur : pas de délai entre deux souffles (MP)", SV, ("    if now - r.breathMs < cooldownMs then", "    if false then"), MP, "m"),
 ("les souffles n'usent pas de charge", SV, ("    r.breathMs = now\n    Dragon.useCharge(d, nowH)\n", "    r.breathMs = now\n"), SOLO, None),
 ("serveur : souffle sans charge accepté", SV, ("    if (d.charges or 0) < 1 then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\""), MP, "m"),
 ("pas de plafond de zombies par souffle", SV, ("Dragon.breathMaxZombies(d))", "99)"), SOLO, None),
 ("zombies à l'abri touchés", DR, ("\n                and not Dragon.underCover(cell, z:getX(), z:getY(), z:getZ()) then", " then"), SOLO, None),
 ("XP d'appel sans limite d'une heure", SV, ("if d.callXpAt == nil or nowH - d.callXpAt >= Skill.XP_CALL_EVERY_H then", "if true then"), MP, "k"),
 ("XP d'atterrissage aussi pour un petit saut", SV, ("if rider and r.airT >= Skill.XP_LANDING_MIN_S and not r.forced then", "if rider and not r.forced then"), SOLO, None),
 ("le jeu du joueur se donne de l'XP", NC, ("    m.q = q\n", "    m.q = q\n    pcall(addXp, DBL.me(), DBL.Skill.perk(), 1)\n"), MP, "k"),
 ("épuisé : pas d'atterrissage forcé", R, ("    if tired then up, down = false, true end\n", ""), SOLO, None),
 ("épuisé : pas d'atterrissage forcé (MP)", R, ("    if tired then up, down = false, true end\n", ""), MP, "l"),
 ("décollage permis sous 30 % chez le joueur", R, ("    if block and not overRoof", "    if false and not overRoof"), SOLO, None),
 ("serveur : décollage permis sous 30 %", SV, ("    if held and z > math.max(d.z, roofAlt) + 0.02 then", "    if false and z > math.max(d.z, roofAlt) + 0.02 then"), MP, "l"),   # 0.10.23 : held
 ("serveur : épuisé, il remonte ou reste en l'air", SV, ("        if z > down + 0.02 then\n            z = down", "        if false then\n            z = down"), MP, "l"),
 ("pas d'endurance consommée en vol", DR, ("    d.stamina = math.max(0, (d.stamina or 1) - rate * dt)", "    d.stamina = d.stamina or 1"), SOLO, None),
 ("n'importe quel dragon montable (sauvage, d'un autre)", SIM, ("    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild"), SOLO, None),
 ("n'importe quel dragon montable (MP)", SIM, ("    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild"), MP, "n"),
 ("ton dragon effacé quand il repart (0.3)", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        Sim.sendHome(d)", "    if false then\n        Sim.sendHome(d)"), SOLO, None),
 ("ton dragon effacé quand il repart (MP)", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        Sim.sendHome(d)", "    if false then\n        Sim.sendHome(d)"), MP, "o"),
 ("partie 0.3 : le dragon monté n'est pas donné", SV, ("        if seated and seated.owner == nil then", "        if false then"), SOLO, None),
 ("partie 0.3 : pas de niveau de départ", SK, ("    local ok, err = pcall(addXpNoMultiplier, player, p, total)", "    local ok, err = true, nil"), SOLO, None),
 ("option Progression ignorée", SK, ("return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil"), SOLO, None),
 ("option Progression ignorée (MP)", SK, ("return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil"), MP, "d"),
 ("nom de plus de 30 caractères accepté", DR, ("if n < 1 or n > Dragon.NAME_MAX then", "if n < 1 then"), SOLO, None),
 ("serveur : un autre joueur renomme ton dragon", SV, ("    if not d or not Sim.isOwner(player, d) then\n        reply(player, \"name\"", "    if not d then\n        reply(player, \"name\""), MP, "n"),
 ("vrais incendies dès le niveau 2", SK, ("function Skill.realFires(t) return (t or 10) >= 5 end", "function Skill.realFires(t) return true end"), MP, "j"),
 ("vitesse du palier ignorée chez le joueur", R, ("local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0) * Skill.speedMult(t)", "local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0)"), SOLO, None),
 # ---- corrections de la relecture 0.4 (R_revue_04.md)
 ("1. XP donnée hors du monde (perdue en plein vol)", SK, ("    if not Skill.inWorld(player) and account then\n        Skill.followName(player)", "    if false then\n        Skill.followName(player)"), MP, "k"),
 ("1. XP hors du monde pas gardée (solo)", SK, ("    if not Skill.inWorld(player) and account then\n        Skill.followName(player)", "    if false then\n        Skill.followName(player)"), SOLO, None),
 ("1. réserve d'XP jamais versée", SV, ("            Skill.payBank(p)\n", ""), MP, "k"),
 ("7. niveau de départ marqué donné sans l'être", SK, [("    if not Skill.inWorld(player) then return false end\n", ""), ("    if Skill.level(player) < Skill.START_LEVEL then", "    if false then")], SOLO, None),
 ("2. « away » pas envoyé à tous", SV, ("local everyone = dirty[d] and d.state == \"away\"", "local everyone = false"), MP, "o"),
 ("2. copie sans nouvelles gardée si elle est près", NC, ("if player and not seated and now - rp.seenMs > FORGET_MS then", "if player and not seated and now - rp.seenMs > FORGET_MS and DBL.dist2(rp.x, rp.y, player:getX(), player:getY()) > Net.NEAR then"), MP, "o"),
 ("3. sol annoncé par le joueur cru", SV, ("    d.ground = ground                         -- le sol calculé", "    d.ground = math.floor(Net.num(args.g) or ground) -- le sol calculé"), MP, "l"),
 ("4. épuisé, pas de descente forcée", SV, ("local down = math.max(roofAlt, ground + saddle, d.z - SINK_MIN * vdt)", "local down = math.max(roofAlt, ground + saddle, d.z)"), MP, "l"),   # 0.10.23 : vdt
 # (0.6 : le démarrage du serveur efface aussi d.caller ; la mutation retire les deux protections)
 ("5. migration MP par le numéro en ligne", SV, [("if not o.wild and o.owner == nil and o.legacyRider ~= nil and o.legacyRider == account then", "if not o.wild and o.owner == nil and ((o.legacyRider ~= nil and o.legacyRider == account) or (o.caller ~= nil and o.caller == DBL.netId(player))) then"), ("        d.caller = nil          -- (0.6)", "        -- (0.6)")], MP, "p"),
 ("5. dragon de la 0.3 effacé avant le retour de son cavalier", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        Sim.sendHome(d)", "    if d.owner ~= nil then\n        Sim.sendHome(d)"), MP, "p"),
 ("6. vitesse annoncée pas bornée (regard des toits)", SV, ("    if v > vmax then u, w = u * vmax / v, w * vmax / v end\n", ""), MP, "j"),
 ("6. direction du souffle pas comparée au cap", SV, ("    if hx * d.hx + hy * d.hy < 0.5 then", "    if false then"), MP, "m"),
 ("6. vrais feux hors du cône acceptés", SV, (" and fa >= 0 and fl <= fa * 0.84 + 2\n", "\n"), MP, "m"),
 ("8. charge prédite jamais rendue", R, ("    if Ride.predicted then Ride.checkPrediction() end\n", ""), MP, "m"),
 ("8. souffle ignoré sans « dst »", SV, ("DBL.dist2(d.x, d.y, x, y), reach))\n        Server.sendStats(d, true)\n", "DBL.dist2(d.x, d.y, x, y), reach))\n"), MP, "m"),
 ("9. petites flammes hors de la limite du souffle", FI, ("local ok, err = pcall(Fire.capGroundFires)", "local ok, err = true, nil"), SOLO, None),
 ("b. Progression décochée pas comme au niveau 10", SK, ("    if not Skill.on() then return 10 end", "    if not Skill.on() then return 9 end"), SOLO, None),
 ("a. Manuel I aux niveaux 1-2", LT, ("        LvlSkillTrained = 3,", "        LvlSkillTrained = 1,"), LORE, None),
 # ---- robes (0.4.2)
 ("robes : tirage sans les poids", RB, ("        acc = acc + Robes.LIST[id].weight", "        acc = acc + 25"), SOLO, None),
 ("robes : pas tirée à la création (toujours Rouille)", CO, ("d.robe = (DBL.Robes and DBL.Robes.roll) and DBL.Robes.roll() or \"R\"", "d.robe = \"R\""), SOLO, None),
 ("robes : pas envoyée dans l'état des dragons (st)", SV, ("n = r.n,\n                ro = d.robe or \"R\" }", "n = r.n }"), MP, "q"),
 ("robes : pas envoyée au propriétaire (dst)", SV, ("cx = Dragon.chargesMax(d), ro = d.robe or \"R\" }", "cx = Dragon.chargesMax(d) }"), MP, "q"),
 ("robes : reçue mais ignorée par les autres jeux (st)", NC, ("    if type(e.ro) == \"string\" then rp.robe = e.ro end\n", ""), MP, "q"),
 ("robes : dessin sans la robe", RE, ("itemFor(g.key, Robes.of(d), modelOf(d), Robes.scale(d))", "itemFor(g.key, \"R\", modelOf(d), Robes.scale(d))"), SOLO, None),
 ("robes : dessin sans la robe (MP)", RE, ("itemFor(g.key, Robes.of(d), modelOf(d), Robes.scale(d))", "itemFor(g.key, \"R\", modelOf(d), Robes.scale(d))"), MP, "q"),
 ("robes : préchargement de la Rouille seulement", RE, ("        for _, robe in ipairs(Robes.ORDER) do\n            local sh = Robes.shapeOfRobe(robe)", "        for _, robe in ipairs({ \"R\" }) do\n            local sh = Robes.shapeOfRobe(robe)"), SOLO, None),
 ("robes : préchargement de la Rouille seulement (MP)", RE, ("        for _, robe in ipairs(Robes.ORDER) do\n            local sh = Robes.shapeOfRobe(robe)", "        for _, robe in ipairs({ \"R\" }) do\n            local sh = Robes.shapeOfRobe(robe)"), MP, "q"),
 ("Gris : vitesse de la robe ignorée chez le joueur", R, ("Skill.speedMult(t) * Robes.stats(d).speed   -- Gris + 15 %", "Skill.speedMult(t)   -- Gris + 15 %"), MP, "q"),
 ("Gris : serveur, vitesse permise sans la robe", SV, ("Skill.speedMult(t) * Robes.stats(d).speed\n        * Needs.speedMult(d)                         -- 0.5", "Skill.speedMult(t)\n        * Needs.speedMult(d)                         -- 0.5"), MP, "q"),
 ("Gris : serveur, vitesse forgée au-delà de la robe acceptée", SV, ("Skill.speedMult(t) * Robes.stats(d).speed\n        * Needs.speedMult(d)                         -- 0.5", "Skill.speedMult(t) * Robes.stats(d).speed * 1.3\n        * Needs.speedMult(d)                         -- 0.5"), MP, "q"),
 ("endurance : robe ignorée", DR, ("Skill.staminaMult(t) * Robes.stats(d).stamina * Needs.staminaMult(d) / Dragon.FLIGHT_S", "Skill.staminaMult(t) * Needs.staminaMult(d) / Dragon.FLIGHT_S"), SOLO, None),
 ("endurance : robe ignorée (serveur)", DR, ("Skill.staminaMult(t) * Robes.stats(d).stamina * Needs.staminaMult(d) / Dragon.FLIGHT_S", "Skill.staminaMult(t) * Needs.staminaMult(d) / Dragon.FLIGHT_S"), MP, "q"),
 ("Noir : pas de zombie en plus", DR, ("    if d ~= nil and n > 0 then n = n + Robes.stats(d).zombies end\n", ""), SOLO, None),
 ("Noir : serveur, zombies par souffle sans la robe", SV, ("Dragon.breathMaxZombies(d))", "Dragon.breathMaxZombies())"), MP, "q"),
 ("Noir : portée sans la robe", DR, ("return (8.0 + math.max(0, height or 0) * 0.8) * Robes.stats(d).reach", "return (8.0 + math.max(0, height or 0) * 0.8)"), SOLO, None),
 ("Noir : serveur, portée bornée sans la robe", SV, ("    local own = Dragon.breathReach(d, d.z - (d.ground or 0))", "    local own = 8.0 + math.max(0, d.z - (d.ground or 0)) * 0.8"), MP, "q"),
 ("Noir : serveur, portée forgée pas bornée", SV, ("reach, own + 1))", "reach, own * 2))"), SOLO, None),
 ("Pie : pas de charge en plus", DR, ("    if d ~= nil then n = n + Robes.stats(d).charges end\n", ""), SOLO, None),
 ("Pie : pas de charge en plus (MP)", DR, ("    if d ~= nil then n = n + Robes.stats(d).charges end\n", ""), MP, "q"),
 ("Pie : recharge au-delà de 4", DR, ("    while d.charges < max and nowH - d.chargeAt >= period do", "    while d.charges < max + 1 and nowH - d.chargeAt >= period do"), SOLO, None),
 ("robes : option ignorée", RB, [("    if not Robes.on() or type(d) ~= \"table\" then return \"R\" end", "    if type(d) ~= \"table\" then return \"R\" end"), ("    if not Robes.on() then return Robes.NEUTRAL end\n", "")], SOLO, None),
 ("robes : option ignorée (MP)", RB, [("    if not Robes.on() or type(d) ~= \"table\" then return \"R\" end", "    if type(d) ~= \"table\" then return \"R\" end"), ("    if not Robes.on() then return Robes.NEUTRAL end\n", "")], MP, "q"),
 ("robes : dragon sans robe pas migré", RB, ("then d.robe = \"R\" end", "then end"), SOLO, None),
 ("robes : dragon sans robe pas migré (MP)", RB, ("then d.robe = \"R\" end", "then end"), MP, "q"),
 ("robes : nom absent de l'étiquette", DR, ("piece(getText(\"IGUI_DBL_LabelName\", out.name, out.robe))", "piece(out.name)"), SOLO, None),
 ("formes : hauteur de selle pas lue dans la forme", RB, ("    if M and M.saddleHeightIdle then return M.saddleHeightIdle * k end", "    if M and M.saddleHeightIdle then return M.saddleHeightIdle end"), SOLO, None),
 ("formes : serveur, hauteur de selle de la forme de base", CO, ("    if d ~= nil and DBL.Robes and DBL.Robes.saddleLevels then return DBL.Robes.saddleLevels(d) end\n", ""), SOLO, None),
 ("petites flammes : zombie choisi par le serveur éteint", FI, (" and not chosen[z] then", " then"), SOLO, None),
 # ---- formes des robes (0.4.3)
 ("formes : le Noir garde la forme actuelle", RB, ("zombies = 1, charges = 0, shape = \"massif\",", "zombies = 1, charges = 0, shape = \"base\","), SOLOR, None),
 ("formes : le Gris garde la forme actuelle (MP)", RB, ("zombies = 0, charges = 0, shape = \"elance\",", "zombies = 0, charges = 0, shape = \"base\","), MPR, "r"),
 ("formes : dessin 3D dans la forme actuelle", RE, ("local function modelOf(d) return Robes.model(d) end", "local function modelOf(d) return DragonBloodline.MODEL end"), SOLOR, None),
 ("formes : dessin 3D dans la forme actuelle (MP)", RE, ("local function modelOf(d) return Robes.model(d) end", "local function modelOf(d) return DragonBloodline.MODEL end"), MPR, "r"),
 ("formes : nom du modèle sans la forme (robeModels ignoré)", RB, ("        suffix = M.robeModels[robe] or \"\"", "        suffix = (robe == \"R\") and \"\" or (\"_\" .. robe)"), SOLOR, None),
 ("formes : préchargement dans la forme actuelle", RE, ("            local sh = Robes.shapeOfRobe(robe)", "            local sh = Robes.SHAPES.base"), SOLOR, None),
 ("formes : préchargement dans la forme actuelle (MP)", RE, ("            local sh = Robes.shapeOfRobe(robe)", "            local sh = Robes.SHAPES.base"), MPR, "q"),
 ("formes : images 2D hors du dossier de la forme", RE, ("tex(((S and S.folder) or \"\") .. \"DBL_\"", "tex(\"DBL_\""), SOLOR, None),
 ("formes : passager à la hauteur de la selle", R, ("    if pw then return pw end\n", ""), SOLOR, None),
 ("formes : passager à la hauteur de la selle (MP)", R, ("    if pw then return pw end\n", ""), MPR, "r"),
 ("formes : gueule de la forme ignorée", RB, ("    return m * (sh.scale or 1.0) - m0", "    return 0"), SOLOR, None),
 ("formes : souffle parti du dragon, pas de la gueule (MP)", R, ("    local shift = Robes.mouthShift(d)\n    local ox, oy = d.x + d.hx * shift, d.y + d.hy * shift\n    local gx", "    local shift = 0\n    local ox, oy = d.x + d.hx * shift, d.y + d.hy * shift\n    local gx"), MPR, "r"),
 ("formes : serveur, souffle sans origine parti du dragon", SV, ("        local shift = Robes.mouthShift(d)                -- (gueule", "        local shift = 0                -- (gueule"), MPR, "r"),
 ("formes : serveur, hauteur posée de la forme actuelle (MP)", CO, ("    if d ~= nil and DBL.Robes and DBL.Robes.saddleLevels then return DBL.Robes.saddleLevels(d) end\n", ""), MPR, "r"),
 # ---- besoins de ton dragon (0.5)
 ("faim : ne monte pas avec le temps", NE, ("    else\n        Needs.addHunger(d, rise)\n    end", "    else\n    end"), SOLO, None),
 ("faim : ne monte pas avec le temps (MP)", NE, ("    else\n        Needs.addHunger(d, rise)\n    end", "    else\n    end"), MP, "s"),
 ("faim : pas de rattrapage du temps passé", SV, ("    local elapsed = math.min(nowH - (d.needsAt or nowH), Needs.CATCHUP_MAX_H)", "    local elapsed = math.min(nowH - (d.needsAt or nowH), 1 / 60)"), SOLO, None),
 ("faim : pas de rattrapage du temps passé (MP)", SV, ("    local elapsed = math.min(nowH - (d.needsAt or nowH), Needs.CATCHUP_MAX_H)", "    local elapsed = math.min(nowH - (d.needsAt or nowH), 1 / 60)"), MP, "s"),
 ("faim > 0,5 : endurance pleine", NE, ("    if Needs.isHungry(info) then return Needs.STAMINA_HUNGRY end\n", ""), SOLO, None),
 ("affamé : souffle permis chez le joueur", R, ("    local fed, why = Needs.canBreathe(info)", "    local fed, why = true, nil"), SOLO, None),
 ("affamé : souffle permis par le serveur", SV, ("    local hungerOk, hungerWhy = Needs.canBreathe(d)\n    if not hungerOk then\n        reply(player, \"breath\"", "    local hungerOk, hungerWhy = true, nil\n    if not hungerOk then\n        reply(player, \"breath\""), SOLO, None),
 ("affamé : souffle permis par le serveur (MP)", SV, ("    local hungerOk, hungerWhy = Needs.canBreathe(d)\n    if not hungerOk then\n        reply(player, \"breath\"", "    local hungerOk, hungerWhy = true, nil\n    if not hungerOk then\n        reply(player, \"breath\""), MP, "s"),
 ("affamé : il décolle", DR, ("    local ok, why = Needs.canTakeOff(info)\n    if not ok then return why end\n", ""), SOLO, None),
 ("affamé : le serveur le laisse décoller (MP)", DR, ("    local ok, why = Needs.canTakeOff(info)\n    if not ok then return why end\n", ""), MP, "s"),
 ("affamé : lien gardé", NE, ("    if starving then Needs.addBond(d, d.owner, -Needs.BOND_STARVE_H * dtH) end\n", ""), SOLO, None),
 ("affamé : santé gardée", NE, ("        Needs.hurt(d, Needs.STARVE_HIT_H * dtH, night)\n", ""), SOLO, None),
 ("vol ensemble : pas de faim", SV, ("            Needs.addHunger(d, Needs.HUNGER_FLIGHT_MIN / 60 * dt)\n", ""), SOLO, None),
 ("vol ensemble : pas de lien", SV, ("                Needs.addBond(d, d.owner, 1)\n", ""), SOLO, None),
 ("souffle : pas de faim", SV, ("    Needs.addHunger(d, Needs.HUNGER_BREATH)\n    if #zs > 0", "    if #zs > 0"), SOLO, None),
 ("souffle : pas de lien pour les zombies brûlés", SV, ("    if #zs > 0 then Needs.addBond(d, d.owner, Needs.BOND_BREATH) end\n", ""), SOLO, None),
 ("nourrir : viande pas retirée", SV, ("    removeItem(player, item)\n    local before = d.hunger or 0\n", "    local before = d.hunger or 0\n"), SOLO, None),
 ("nourrir : viande pas retirée (MP)", SV, ("    removeItem(player, item)\n    local before = d.hunger or 0\n", "    local before = d.hunger or 0\n"), MP, "s"),
 ("nourrir : jeu du joueur pas prévenu (sendRemoveItemFromContainer)", SV, ("local ok, err = pcall(sendRemoveItemFromContainer, c, item)", "local ok, err = true, nil"), MP, "s"),
 ("nourrir : viande pourrie acceptée", NE, ("    if okr and rotten == true then return false, \"IGUI_DBL_MeatRotten\" end\n", ""), SOLO, None),
 ("nourrir : boîte ouverte acceptée", NE, ("    if metal ~= nil and item:hasTag(metal) then return false, \"IGUI_DBL_NotMeat\" end\n", ""), SOLO, None),
 ("nourrir : autre chose que de la viande", NE, ("if not okt or type(ft) ~= \"string\" or not Needs.MEAT_TYPES[ft] then return false, \"IGUI_DBL_NotMeat\" end", "if not okt then return false, \"IGUI_DBL_NotMeat\" end"), SOLO, None),
 ("nourrir : sans faim", SV, ("    if ok and (d.hunger or 0) < Needs.HUNGER_MIN_FEED then ok, why = false, \"IGUI_DBL_NotHungry\" end\n", ""), SOLO, None),
 ("nourrir : faim pas retirée", SV, ("    d.hunger = math.max(0, before - value)\n", ""), SOLO, None),
 ("soins : de trop loin", SV, ("    if DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Needs.CARE_DIST + slack() then return false, \"IGUI_DBL_TooFar\" end\n", ""), SOLO, None),
 ("soins : dragon en vol", SV, ("    if d.state ~= \"landed\" then return false, \"IGUI_DBL_NotLanded\" end\n    if Sim.seatedOn", "    if Sim.seatedOn"), SOLO, None),
 ("soins : le dragon d'un autre (MP)", SV, ("    if not Sim.isOwner(player, d) and not others then return false, \"IGUI_DBL_NotYourDragon\" end\n", ""), MP, "s"),
 ("option « nourrir le dragon d'un autre » ignorée (MP)", SV, ("local ok, why = careCheck(player, d, Needs.feedOthers())\n    -- au plus un repas", "local ok, why = careCheck(player, d, false)\n    -- au plus un repas"), MP, "s"),
 ("caresser : plusieurs fois par heure", SV, ("    if ok and not Needs.petReady(d, nowH) then ok, why = false, \"IGUI_DBL_PetTooSoon\" end\n", ""), SOLO, None),
 ("caresser : plusieurs fois par heure (MP)", SV, ("    if ok and not Needs.petReady(d, nowH) then ok, why = false, \"IGUI_DBL_PetTooSoon\" end\n", ""), MP, "s"),
 ("caresser : pas d'XP", SV, ("    Skill.addXp(player, Skill.XP_PET, \"pet\")\n", ""), SOLO, None),
 ("nourrir : pas d'XP", SV, ("    if DBL.isRider(player) and Sim.isOwner(player, d) and k > 0 then Skill.addXp(player, Skill.XP_FEED * k, \"feed\") end\n", ""), SOLO, None),
 ("nourrir : XP pour qui n'est pas dragonnier (MP)", SV, ("    if DBL.isRider(player) and Sim.isOwner(player, d) and k > 0 then Skill.addXp(player, Skill.XP_FEED", "    if k > 0 then Skill.addXp(player, Skill.XP_FEED"), MP, "s"),
 ("menu : Caresser pas grisé après une caresse", CA, ("    elseif not Needs.petReady(info, DBL.hours()) then gray(pet, \"IGUI_DBL_PetTooSoon\") end", "    end"), SOLO, None),
 ("menu : Nourrir pas grisé sans viande", CA, ("    elseif #meats == 0 then gray(feed, \"IGUI_DBL_NoMeat\")\n    elseif (info.hunger", "    elseif false then gray(feed, \"IGUI_DBL_NoMeat\")\n    elseif (info.hunger"), SOLO, None),
 ("action : faite même de trop loin", CA, ("        if DBL.dist2(self.character:getX(), self.character:getY(), d.x, d.y) > Needs.CARE_DIST + 0.5 then return false end\n", ""), SOLO, None),
 ("lien < 20 : il vient toujours", SV, ("    if coming and Needs.has(d) and Needs.bondOf(d) < Needs.BOND_FICKLE and ZombRand(2) == 0 then", "    if false then"), SOLO, None),
 ("lien >= 40 : endurance normale", NE, ("    if Needs.bondOf(info) >= Needs.BOND_STAMINA then m = m * 0.9 end\n", ""), SOLO, None),
 ("lien >= 60 : passager sans lien", NE, ("    return Needs.bondOf(d) >= Needs.BOND_PASSENGER", "    return true"), SOLO, None),
 ("lien >= 60 : passager sans lien (MP)", NE, ("    return Needs.bondOf(d) >= Needs.BOND_PASSENGER", "    return true"), MP, "s"),
 ("lien >= 80 : pas plus rapide à l'appel", NE, ("    if Needs.bondOf(info) >= Needs.BOND_DEFEND then m = m * 2 end\n", ""), SOLO, None),
 ("lien >= 80 : ne défend pas son cavalier", SV, ("            if d.state == \"mounted\" and d.r ~= nil then\n", "            if false then\n"), SOLO, None),
 ("lien >= 80 : ne défend pas son cavalier (MP)", SV, ("            if d.state == \"mounted\" and d.r ~= nil then\n", "            if false then\n"), MP, "s"),
 ("défense : le serveur tue le zombie lui-même (MP)", SV, ("        local n = DBL.toNear(\"claw\", { i = d.id, z = z:getOnlineID() }, d.x, d.y, Net.NEAR, nil)", "        local n = 0; pcall(function() z:Kill(nil) end)"), MP, "s"),
 ("griffe : zombie pas tué chez son propriétaire (MP)", NC, ("            local ok = pcall(function() z:Kill(nil) end)", "            local ok = true"), MP, "s"),
 ("griffe : retombe sur un zombie déjà tué que le serveur croit vivant (MP)", SV, ("            and not clawedLately(z, nowMs) then", "            then"), MP, "s"),
 ("griffe : zombie griffé pas noté par le serveur (MP)", SV, ("        noteClawed(z, getTimestampMs())\n", ""), MP, "s"),
 ("0.10.15 F1 : lettre redonnée à qui l'a déjà (vieille partie)", LS, ("                if alreadyHas(p, Lore.LETTER) then", "                if false then"), LORE, None),
 ("0.10.15 F1 : sifflet redonné à qui l'a déjà (vieille partie)", LS, ("                if alreadyHas(p, Lore.WHISTLE) then", "                if false then"), LORE, None),
 ("0.10.15 F2 : en solo, la liste d'un mort refuse le sifflet", LS, ("    if DBL.mode() == \"sp\" then return false end\n", ""), LORE, None),
 ("0.10.15 F3 : dragon appelé d'une partie 0.10.4 sans compte d'appelant au redémarrage (MP)", SV, ("            d.callern = d.owner\n", ""), MP, "y"),
 ("0.10.15 toit plat : dragon posé sur le toit avec son passager (MP)", SIM, ("    if top or g > 0 then\n", "    if top then\n"), MP, "pt"),
 ("0.10.15 toit plat : passager posé à la verticale par son jeu (MP)", SIM, ("    if g <= 0 then return x, y, g end\n", "    if true then return x, y, g end\n"), MP, "pt"),
 ("0.10.15 appel : appelant parti, le dragon va attendre près d'un autre (MP)", SIM, ("        Sim.sendHome(d)\n        return nil\n    end\n    if d.state == \"dive\" then", "    end\n    if d.state == \"dive\" then"), MP, "y"),
 ("0.10.15 appel : appelant revenu sous un nouveau numéro pas reconnu (MP)", SIM, ("            if DBL.userName(p) == wantName then\n                d.caller = DBL.netId(p)", "            if false then\n                d.caller = DBL.netId(p)"), MP, "y"),
 ("0.10.16 eau : dragon posé sur l'eau avec son passager (MP)", SIM, ("        if Sim.isWater(d.x, d.y) then tx, ty = Sim.nearestDry(d.x, d.y, Sim.SHORE_FAR) end\n", ""), MP, "eau"),
 ("0.10.16 eau : passager lâché laissé sur l'eau (MP)", R, ("    setDown(player, px, py, pz)                           -- 0.10.16 : ni sur l'eau", "    hold(player, px, py, pz)"), MP, "eau"),
 ("0.10.16 eau : passager revenu laissé sur l'eau (MP)", R, ("        local tx, ty = setDown(player, px, py, gz, true)   -- 0.10.16 : à la rive au-dessus de l'eau", "        hold(player, px, py, gz); local tx, ty = nil, nil"), MP, "eau"),
 ("0.10.16 eau : dragon disparu, joueur au niveau de l'eau laissé là (MP)", R, ("            if z > gz + 0.05 or DBL.Sim.isWater(x, y) then setDown(player, x, y, gz) end", "            if z > gz + 0.05 then setDown(player, x, y, gz) end"), MP, "eau"),
 ("0.10.16 eau : siège repris, joueur laissé sur l'eau (MP)", R, ("    setDown(player, x, y, gz)                 -- 0.10.16 : à la rive au-dessus de l'eau", "    hold(player, x, y, gz)"), MP, "eau"),
 ("0.10.16 eau : descente d'un dragon posé sur l'eau, laissé sur l'eau", R, ("    return setDown(player, x, y, gz, true)    -- 0.10.16 : dragon posé sur l'eau, rien de sec à côté", "    hold(player, x, y, gz)\n    return x, y, gz"), SOLO, None),
 ("0.10.16 eau : rive atteinte d'un seul bond (anti-triche, MP)", R, ("    if still and dist <= SHORE_STEP then\n        hold(player, tx, ty, tz)", "    if true then\n        hold(player, tx, ty, tz)"), MP, "eau"),
 ("0.10.16 eau : bonds de 40 cases (anti-triche)", R, ("local SHORE_STEP = 10\n", "local SHORE_STEP = 40\n"), SOLO, None),
 ("0.10.16 eau : bonds à 0,5 s d'écart (anti-triche, MP)", R, ("local SHORE_MS = 1500\n", "local SHORE_MS = 500\n"), MP, "eau"),
 ("0.10.16 eau : pas de bond vers la rive", R, ("    if Ride.ashore and not Ride.dragonId and not Ride.passengerOf then Ride.ashoreStep(player) end\n", ""), SOLO, None),
 ("0.10.16 eau : passager porté à la vitesse d'un appel jusqu'à la rive (anti-triche, MP)", SIM, ("        if d.soft then v = math.min(v, PASSENGER_SPEED) end\n", ""), MP, "eau"),
 ("0.10.16 eau : rive cherchée sur le premier anneau seulement", SIM, ("    for r = 1, maxR or Sim.SHORE_RADIUS do\n", "    for r = 1, 1 do\n"), MP, "eau"),
 ("0.10.16 eau : revenu à z 0 sur l'eau, laissé là (MP)", R, ("        if gz <= 0 and DBL.Sim.isWater(x, y) and not Ride.ashore then\n            local now", "        if false then\n            local now"), MP, "eau"),
 ("0.10.16 eau : marche vers la rive non notée dans le personnage (MP)", R, ("        markAshore(player, true)\n    end\n    DBL.log(string.format(\"put down on water", "    end\n    DBL.log(string.format(\"put down on water"), MP, "eau"),
 ("0.10.16 eau : marque DBL_ashore restée sur la rive (MP)", R, ("    Ride.ashore = nil\n    markAshore(player, false)\nend", "    Ride.ashore = nil\nend"), MP, "eau"),
 ("0.10.16 eau : coupé en chemin vers la rive, pas repris au retour (MP)", R, ("        if Ride.rejoinFrom ~= nil or wasAshore then Ride.rejoinUntil", "        if Ride.rejoinFrom ~= nil then Ride.rejoinUntil"), MP, "eau"),
 ("0.10.16 eau : tout joueur revenu sur l'eau déplacé (MP)", R, ("        if Ride.rejoinFrom ~= nil or wasAshore then Ride.rejoinUntil", "        if true then Ride.rejoinUntil"), MP, "eau"),
 ("0.10.16 eau : partie solo rechargée en chemin, laissé sur l'eau", R, ("        if id ~= nil or wasAshore then Ride.rejoinUntil", "        if id ~= nil then Ride.rejoinUntil"), SOLO, None),
 ("0.10.16 relecture : marche vers la rive pas envoyée au serveur (MP)", R, ("a = md.DBL_ashore == true or nil,\n", "\n"), MP, "eau"),
 ("0.10.16 relecture : « flags » plus ancien accepté (MP)", SV, ("        if P.flagsS == s and q <= (P.flagsQ or 0) then return end\n", ""), MP, "eau"),
 ("0.10.16 relecture : posé sur la rive dans la seconde du vol (anti-triche, MP)", R, ("    if still and dist <= SHORE_STEP then\n        hold(player, tx, ty, tz)", "    if dist <= SHORE_STEP then\n        hold(player, tx, ty, tz)"), MP, "eau"),
 ("0.10.16 relecture : déplacé par un autre, tiré de nouveau vers la rive (MP)", R, ("    if a.lx and DBL.dist2(x, y, a.lx, a.ly) > MOVED_TILES then\n", "    if false then\n"), MP, "eau"),
 ("0.10.16 relecture : nouveau personnage tiré vers la rive du précédent (MP)", R, ("    Ride.ashore, Ride.rejoinUntil, Ride.rejoinTryAt, Ride.jumpWatch, Ride.lastDry = nil, nil, nil, nil, nil\n    local md", "    Ride.jumpWatch, Ride.lastDry = nil, nil\n    local md"), MP, "eau"),
 ("0.10.16 relecture : rive pas demandée au serveur (MP)", R, ("            Ride.askShore(player)\n            -- 0.10.17", "            -- 0.10.17"), MP, "eau"),
 ("0.10.16 relecture : rive cherchée par le serveur aussi près que par un jeu (MP)", SV, ("    local tx, ty = Sim.nearestDry(x, y, Sim.SHORE_FAR)\n", "    local tx, ty = Sim.nearestDry(x, y, Sim.SHORE_RADIUS)\n"), MP, "eau"),
 ("0.10.16 relecture : dragon au-dessus d'un grand lac, rive cherchée trop près (MP)", SIM, ("tx, ty = Sim.nearestDry(d.x, d.y, Sim.SHORE_FAR) end\n", "tx, ty = Sim.nearestDry(d.x, d.y, Sim.SHORE_RADIUS) end\n"), MP, "eau"),
 ("0.10.16 relecture : rive du serveur pas suivie (MP)", R, ("    leadAshore(player, x, y, 0, tx, ty, 0, true)\nend", "end"), MP, "eau"),
 ("0.10.16 relecture : dragon posé sur l'eau, appel refusé", SIM, ("        if dist < 60 and not onWater and not otherLevel then\n", "        if dist < 60 and not otherLevel then\n"), SOLO, None),
 ("0.10.16 relecture : l'aide envoyée à part efface la marche vers la rive (MP)", "lua/client/DragonBloodline/DBL_Client.lua", ("            Ride.keepFlags(player, true)\n", "            local md = player:getModData()\n            DBL.toServer(\"flags\", { m = md.DBL_mounted, p = md.DBL_passenger, h = true })\n"), MP, "eau"),
 ("0.10.17 saut : atterrissage pas guetté", R, ("    Ride.jumpWatch = { untilMs = Ride.now() + JUMP_WATCH_MS }\n", ""), SOLO, None),
 ("0.10.17 saut : atterrissage pas guetté (MP)", R, ("    Ride.jumpWatch = { untilMs = Ride.now() + JUMP_WATCH_MS }\n", ""), MP, "eau"),
 ("0.10.17 saut : marque pas posée, coupé pendant la descente laissé sur l'eau (MP)", R, ("    md.DBL_ashore = true\n    local dry = Ride.lastDry", "    local dry = Ride.lastDry"), MP, "eau"),
 ("0.10.17 saut : guet jamais suivi", R, ("    if Ride.jumpWatch and player then Ride.jumpStep(player) end", ""), SOLO, None),
 ("0.10.17 saut : mené à la rive en pleine descente", R, ("    if z > gz + 0.05 then\n        w.groundAt = nil", "    if false then\n        w.groundAt = nil"), SOLO, None),
 ("0.10.17 saut : marque restée après un atterrissage au sec", R, ("    Ride.jumpWatch = nil\n    markAshore(player, false)\nend", "    Ride.jumpWatch = nil\nend"), SOLO, None),
 ("0.10.17 relecture : la pause compte dans le guet du saut", R, ("    if tickReal and real > tickReal and not isGamePaused() then", "    if tickReal and real > tickReal then"), SOLO, None),
 ("0.10.17 relecture : une image après une longue pause compte en entier", R, ("        tickMs = tickMs + math.min(real - tickReal, TICK_GAP_MS)", "        tickMs = tickMs + (real - tickReal)"), SOLO, None),
 ("0.10.17 relecture : horloge des images jamais avancée", R, ("    tickClock()                                                   -- 0.10.17\n", ""), SOLO, None),
 ("0.10.17 relecture : retour en jeu compté à l'horloge du système", R, ("    if Ride.now() > Ride.rejoinUntil or", "    if getTimestampMs() > Ride.rejoinUntil or"), SOLO, None),
 ("0.10.17 relecture : loin de toute rive, pas mené vers l'endroit sec survolé", R, ("            local fx, fy = lastDry(player)\n", "            local fx, fy = nil, nil\n"), SOLO, None),
 ("0.10.17 relecture : loin de toute rive, pas mené vers l'endroit sec survolé (MP)", R, ("            local fx, fy = lastDry(player)\n", "            local fx, fy = nil, nil\n"), MP, "eau"),
 ("0.10.17 relecture : endroit sec du serveur pas lu au retour (MP)", R, ("    if type(md.DBL_dryX) == \"number\" and type(md.DBL_dryY) == \"number\" then return md.DBL_dryX, md.DBL_dryY end\n", ""), MP, "eau"),
 ("0.10.17 relecture : rive vue en chemin pas prise", R, ("        if (sx ~= nx or sy ~= ny) and DBL.dist2(nx, ny, sx, sy)", "        if false and DBL.dist2(nx, ny, sx, sy)"), SOLO, None),
 ("0.10.17 relecture : rive du serveur ignorée pendant une marche lointaine (MP)", R, ("    if a and not a.far then return end\n", "    if a then return end\n"), MP, "eau"),
 ("0.10.17 relecture : endroit sec jamais noté", R, ("    if tx then Ride.lastDry = { x = tx, y = ty } end\n", ""), SOLO, None),
 ("0.10.17 relecture : endroit sec noté en selle jamais suivi", R, ("        if Ride.dragonId and player then Ride.noteDry(player) end           -- 0.10.17\n", ""), SOLO, None),
 ("0.10.17 relecture : endroit sec pas gardé dans le personnage", R, ("        md.DBL_dryX, md.DBL_dryY = d.x, d.y\n        keepFlags(player)\n", "        keepFlags(player)\n"), SOLO, None),
 ("0.10.17 relecture : endroit sec renvoyé au serveur à chaque image (MP)", R, ("            and DBL.dist2(d.x, d.y, md.DBL_dryX, md.DBL_dryY) <= DRY_RESEND then return end\n", "            and false then return end\n"), MP, "eau"),
 ("0.10.17 relecture : endroit sec pas envoyé au serveur (MP)", R, (", dx = md.DBL_dryX, dy = md.DBL_dryY })", " })"), MP, "eau"),
 ("0.10.17 relecture : endroit sec pas gardé par le serveur (MP)", SV, ("    if dx ~= nil and md.DBL_dryX ~= dx then md.DBL_dryX = dx end\n", ""), MP, "eau"),
 ("0.10.17 relecture : endroit sec effacé par le serveur (MP)", SV, ("    setFlags(player, m, p, a, dx, dy)\n", "    setFlags(player, m, p, a, nil, nil)\n"), MP, "eau"),
 ("0.10.17 relecture : sans endroit sec connu, pas de nouvel essai", R, ("        setDown(player, x, y, gz)\n        return\n    end", "        Ride.jumpWatch = nil\n        setDown(player, x, y, gz)\n        return\n    end"), SOLO, None),
 ("0.10.17 relecture : guet fini sur l'eau, marque retirée", R, (" and not Ride.ashore and not DBL.Sim.isWater(x, y) then markAshore(player, false) end", " and not Ride.ashore then markAshore(player, false) end"), SOLO, None),
 ("0.10.17 relecture : toit d'une tour pris pour l'air (guet)", R, ("    local gz = DBL.floorZ(x, y, z, true)\n    if z > gz + 0.05 then\n        w.groundAt = nil", "    local gz = DBL.floorZ(x, y, z)\n    if z > gz + 0.05 then\n        w.groundAt = nil"), SOLO, None),
 ("0.10.17 relecture : DBL.floorZ s'arrête à l'étage 7", CO, ("    for z = math.min(high and DBL.TOP_LEVEL or DBL.MAX_ALT, math.floor(maxZ)), 1, -1 do", "    for z = math.min(DBL.MAX_ALT, math.floor(maxZ)), 1, -1 do"), SOLO, None),
 ("0.10.17 relecture : tiré hors d'un véhicule vers la rive", R, ("    if player:isDead() or player:getVehicle() then\n        ashoreDone(player)", "    if player:isDead() then\n        ashoreDone(player)"), SOLO, None),
 ("0.10.18 relecture : revenu au-dessus du toit d'une tour, reposé à l'étage 7", R, ("dans la tour)\n    local gz = DBL.floorZ(x, y, z, true)", "dans la tour)\n    local gz = DBL.floorZ(x, y, z)"), SOLO, None),
 ("0.10.18 relecture : dragon disparu au-dessus d'une tour, posé à l'étage 7", R, ("            local gz = DBL.floorZ(x, y, z, true)  -- 0.10.18", "            local gz = DBL.floorZ(x, y, z)  -- 0.10.18"), SOLO, None),
 ("0.10.18 relecture : selle reprise au-dessus d'une tour, posé à l'étage 7", R, ("    local gz = DBL.floorZ(x, y, z, true)      -- 0.10.18", "    local gz = DBL.floorZ(x, y, z)      -- 0.10.18"), SOLO, None),
 ("0.10.18 relecture : serveur jamais redemandé pendant une marche lointaine (MP)", R, ("            and Ride.askShore(player) then\n            a.ax, a.ay = nx, ny", "            and false then\n            a.ax, a.ay = nx, ny"), MP, "eau"),
 ("0.10.18 relecture : marque DBL_ashore gardée à la montée", R, ("    Ride.ashore = nil\n    player:getModData().DBL_ashore = nil\n    local tx", "    Ride.ashore = nil\n    local tx"), SOLO, None),
 ("0.10.18 relecture : marque DBL_ashore gardée à la montée en passager (MP)", R, ("    Ride.ashore = nil\n    player:getModData().DBL_ashore = nil\n    local tx", "    Ride.ashore = nil\n    local tx"), MP, "d"),
 ("0.10.18 relecture : marche vers la rive gardée à la montée", R, ("local function freshMount(player)\n    Ride.ashore = nil\n", "local function freshMount(player)\n"), SOLO, None),
 ("0.10.18 relecture : endroit sec d'un vol d'avant gardé à la montée", R, ("    Ride.lastDry = tx and { x = tx, y = ty } or nil\n    Ride.dryNoteAt = nil\n", "    Ride.dryNoteAt = nil\n"), SOLO, None),
 ("0.10.18 relecture : rien remis à zéro en selle", R, ("    player:StopAllActionQueue()\n    freshMount(player)\n    Ride.dragonId = d.id", "    player:StopAllActionQueue()\n    Ride.dragonId = d.id"), SOLO, None),
 ("0.10.18 relecture : rien remis à zéro en passager (MP)", R, ("    player:StopAllActionQueue()\n    freshMount(player)\n    Ride.passengerOf = d.id", "    player:StopAllActionQueue()\n    Ride.passengerOf = d.id"), MP, "d"),
 ("0.10.18 relecture : saut compté depuis l'étage 7 au-dessus d'une tour (joueur)", R, ("    if not d or d.z - DBL.jumpGround(d.x, d.y, d.z) < DBL.Crafts.JUMP_MIN_H", "    if not d or d.z - DBL.floorZ(d.x, d.y, d.z) < DBL.Crafts.JUMP_MIN_H"), SOLO, None),
 ("0.10.18 relecture : saut compté depuis l'étage 7 au-dessus d'une tour (serveur)", SV, ("claimed and math.floor(claimed) or nil, true)", "claimed and math.floor(claimed) or nil)"), SOLO, None),
 ("0.10.18 relecture : sol annoncé d'un saut borné à l'étage 7 (serveur sans la case)", SV, ("        return math.max(0, math.min(jump and DBL.TOP_LEVEL or DBL.MAX_ALT, claimed))", "        return math.max(0, math.min(DBL.MAX_ALT, claimed))"), SOLO, None),
 ("0.10.18 relecture : sol d'un saut borné à l'étage 7", CO, ("    local g = DBL.floorZ(x, y, z, true)\n    local top = DBL.occupiedTop(x, y, g + 1, z)", "    local g = DBL.floorZ(x, y, z)\n    local top = DBL.occupiedTop(x, y, g + 1, z)"), SOLO, None),
 ("0.10.18 relecture : saut compté depuis le sol sous un toit en pente", CO, ("    if top then return top + 1 end\n    return g\nend", "    return g\nend"), SOLO, None),
 ("0.10.18 relecture : passager posé dans la tour (étage 7), rien de dégagé au sol", SIM, ("    local g = DBL.floorZ(x, y, z, true)     -- 0.10.18", "    local g = DBL.floorZ(x, y, z)     -- 0.10.18"), SOLO, None),
 ("0.10.18 relecture : dragon posé un étage au-dessus du toit d'une tour avec son passager", SIM, ("    local g = DBL.floorZ(d.x, d.y, d.z, true)   -- 0.10.18", "    local g = DBL.floorZ(d.x, d.y, d.z)   -- 0.10.18"), SOLO, None),
 ("0.10.18 relecture : tombeau dans la tour (étage 7)", SV, ("        z = DBL.floorZ(x, y, d.z, true)        -- 0.10.18", "        z = DBL.floorZ(x, y, d.z)        -- 0.10.18"), SOLO, None),
 ("0.10.18 relecture : réponse « shore » suivie dans un véhicule", R, (" or Ride.passengerOf or player:getVehicle() then return end\n    local a = Ride.ashore", " or Ride.passengerOf then return end\n    local a = Ride.ashore"), SOLO, None),
 ("0.10.18 relecture : serveur redemandé à chaque bond d'une marche lointaine (MP)", R, ("        elseif (sx == nx and sy == ny) and DBL.dist2(nx, ny, a.ax or nx, a.ay or ny) >= FAR_ASK_TILES\n            and Ride.askShore(player) then", "        elseif (sx == nx and sy == ny) and Ride.askShore(player) then"), MP, "eau"),
 ("0.10.18 relecture : endroit de la dernière demande jamais noté (MP)", R, ("            a.ax, a.ay = nx, ny     -- 0.10.18", "            -- 0.10.18"), MP, "eau"),
 # 0.10.19 : relecture du tour 15 (dessin, robes décochées, moodles, radio, onglet Littérature ; 2026-12-22)
 ("0.10.19 relecture : lumière du dragon prise à l'étage 7 au-dessus d'une tour", RE, ("    local z = DBL.floorZ(d.x, d.y, d.z, true)", "    local z = DBL.floorZ(d.x, d.y, d.z)"), SOLO, None),
 ("0.10.19 relecture : ombre du dragon dessinée à l'étage 7 au-dessus d'une tour", RE, ("            local g = DBL.floorZ(d.x, d.y, d.z, true)", "            local g = DBL.floorZ(d.x, d.y, d.z)"), SOLO, None),
 ("0.10.19 relecture : signal d'un souffle avec la robe tirée, robes décochées", SV, ("kind = \"breath\", dragon = d.id, owner = d.owner, robe = Robes.of(d),", "kind = \"breath\", dragon = d.id, owner = d.owner, robe = d.robe,"), SOLO, None),
 ("0.10.19 relecture : écaille de mue de la robe tirée, robes décochées", SV, ("API.giveItem(player, API.scaleType(Robes.of(d)), 1)[1]", "API.giveItem(player, API.scaleType(d.robe), 1)[1]"), SOLO, None),
 ("0.10.19 relecture : écaille de mue de la robe tirée, robes décochées (MP)", SV, ("API.giveItem(player, API.scaleType(Robes.of(d)), 1)[1]", "API.giveItem(player, API.scaleType(d.robe), 1)[1]"), MP, "v"),
 ("0.10.19 relecture : API.dragonOf donne la robe tirée, robes décochées", SV, ("robe = Robes.of(d), state = d.state,", "robe = d.robe, state = d.state,"), SOLO, None),
 ("0.10.19 relecture : souffle d'un autre mod avec la robe tirée, robes décochées", SV, ("kind = why, dragon = d.id, owner = d.owner, robe = Robes.of(d),", "kind = why, dragon = d.id, owner = d.owner, robe = d.robe,"), SOLO, None),
 ("0.10.19 relecture : écaille d'un reposoir de la robe tirée, robes décochées", SV, ("        local tp = API.scaleType(Robes.of(d))", "        local tp = API.scaleType(d.robe)"), SOLO, None),
 ("0.10.19 relecture : cueillette d'écailles des trois robes, robes décochées", "lua/shared/DragonBloodline/DBL_Forage.lua", ("    if DBL.Robes.on() then return Forage.ROBES end\n    return { \"R\" }\n", "    return Forage.ROBES\n"), SOLO, None),
 ("0.10.19 relecture : fiche du dragon refaite à chaque image (moodles)", MO, ("if c and c.id == d.id and now >= c.at and now - c.at < M.CACHE_MS then", "if false then"), SOLO, None),
 ("0.10.19 relecture : cadre des moodles sur la colonne du jeu", MO, ("M.PAD_LEFT, M.PAD_RIGHT = 16, 12", "M.PAD_LEFT, M.PAD_RIGHT = 16, 44"), SOLO, None),
 ("0.10.19 relecture : étiquette du dragon refaite à chaque image", R, ("    if not lc or lc.id ~= d.id or now < lc.at or now - lc.at >= LABEL_MS then", "    if true then"), SOLO, None),
 ("0.10.19 relecture : Earl dit « Comme hier » le jour 3", "lua/shared/DragonBloodline/DBL_Radio.lua", ("    if ph == \"names\" then return list[day <= 3 and 1 or 2], ph end\n", ""), SOLO, None),
 ("0.10.19 relecture : ligne de l'AEBS à la fin du bulletin", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("    local inserted = pcall(function() bc:getLines():add(1, line) end)", "    local inserted = false"), SOLO, None),
 ("0.10.19 relecture : ligne de l'AEBS perdue sans la liste des lignes", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("        end\n        bc:AddRadioLine(line)\n    end\n    seen.told = true", "        end\n    end\n    seen.told = true"), SOLO, None),
 ("0.10.19 relecture : onglet Littérature sans le nom des cassettes du Creux", "lua/shared/Translate/EN/IG_UI.json", ("\"IGUI_LiteratureUI_RecordedMedia_DBL-VHS\": \"Hollow VHS\"", "\"IGUI_LiteratureUI_RecordedMedia_DBL_VHS\": \"Hollow VHS\""), LORE, None),
 ("0.10.20 relecture : sol du vol borné à l'étage 7 chez le joueur (jamais posé sur une tour, plafond depuis l'étage 7)", R, ("    local ground = DBL.floorZ(d.x, d.y, d.z, true)\n    d.ground = ground", "    local ground = DBL.floorZ(d.x, d.y, d.z)\n    d.ground = ground"), SOLO, None),
 ("0.10.20 relecture : sol du vol borné à l'étage 7 sur le serveur (cavalier rabattu au-dessus d'une tour)", SV, ("    return DBL.floorZ(x, y, z, true)          -- 0.10.20", "    return DBL.floorZ(x, y, z)          -- 0.10.20"), MP, "tc"),
 ("0.10.20 relecture : bornes de l'AEBS pas cherchées au démarrage du serveur (MP)", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("Events.OnServerStarted.Add(RS.findBounds)\n", ""), MP, "tc"),
 ("0.10.20 relecture : plafond du cavalier compté depuis l'étage 7 au plus", R, ("local cap = math.max(ground + maxAlt + saddle, roofAlt)", "local cap = math.max(math.min(ground, 7) + maxAlt + saddle, roofAlt)"), SOLO, None),
 ("0.10.20 relecture : plafond du serveur compté depuis l'étage 7 au plus", SV, ("    local ceil = DBL.skyCap(math.max(ground + maxAlt + saddle, roofAlt)) + ALT_MARGIN", "    local ceil = DBL.skyCap(math.max(math.min(ground, 7) + maxAlt + saddle, roofAlt)) + ALT_MARGIN"), MP, "tc"),
 ("0.10.20 relecture : monté sur un dragon posé avec quelques centièmes de retard : pas posé, descente refusée", R, ("    if d.z > seatZ and d.z < seatZ + 0.25 then d.z = seatZ end\n", ""), SOLO, None),
 ("0.10.20 relecture : souffle visé à l'étage 7 au-dessus d'une tour", R, ("    local gz = DBL.floorZ(gx, gy, alt, true)", "    local gz = DBL.floorZ(gx, gy, alt)"), SOLO, None),
 ("0.10.20 relecture : lumières du jet à l'étage 7 au-dessus d'une tour", FI, ("            local lz = DBL.floorZ(x, y, b.mz / mpl, true)", "            local lz = DBL.floorZ(x, y, b.mz / mpl)"), SOLO, None),
 ("0.10.20 relecture : bornes de l'AEBS sur toute la grille (42.23 : -250 à 250)", "lua/shared/DragonBloodline/DBL_Radio.lua", ("                if mg:getCellData(x, y) ~= nil then", "                if true then"), SOLO, None),
 ("0.10.20 relecture : grille balayée à chaque passage dit", "lua/shared/DragonBloodline/DBL_Radio.lua", ("    if b then return b[1], b[2], b[3], b[4] end\n", ""), SOLO, None),
 ("0.10.20 relecture : bornes de l'AEBS d'une cellule trop courtes", "lua/shared/DragonBloodline/DBL_Radio.lua", ("        Radio.bounds = { x0 * size, y0 * size, (x1 + 1) * size, (y1 + 1) * size }", "        Radio.bounds = { x0 * size, y0 * size, x1 * size, y1 * size }"), SOLO, None),
 ("0.10.20 relecture : bornes de l'AEBS, plus grand x faux", "lua/shared/DragonBloodline/DBL_Radio.lua", ("                    a0, a1 = a0 or x, x\n", "                    a0, a1 = a0 or x, a1 or x\n"), SOLO, None),
 ("0.10.20 relecture : bornes de l'AEBS, plus grand y faux", "lua/shared/DragonBloodline/DBL_Radio.lua", ("                    if b1 == nil or y > b1 then b1 = y end", "                    if b1 == nil then b1 = y end"), SOLO, None),
 ("0.10.20 relecture : sans cellule de données, plus de bornes", "lua/shared/DragonBloodline/DBL_Radio.lua", ("    ok, x0, y0, x1, y1, size = pcall(function()\n        return getCellMinX()", "    ok, x0, y0, x1, y1, size = pcall(function()\n        error(\"x\")\n        return getCellMinX()"), SOLO, None),
 ("0.10.20 relecture : bornes de la carte pas cherchées au démarrage d'un serveur (il s'arrête au premier passage dit)", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("Events.OnServerStarted.Add(RS.findBounds)\n", ""), SOLO, None),
 ("0.10.20 relecture : bornes de la carte pas cherchées au début d'une partie solo", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("Events.OnGameStart.Add(RS.onGameStart)\n", ""), SOLO, None),
 ("0.10.20 relecture : bornes de la carte d'avant gardées au démarrage", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("    Radio.bounds = nil\n    local t0 = getTimestampMs()", "    local t0 = getTimestampMs()"), SOLO, None),
 ("0.10.20 relecture : bornes de la carte cherchées et gardées pendant le chargement (grille incomplète)", "lua/server/DragonBloodline/DBL_RadioServer.lua", ("    if not ok then DBL.logError(\"radio\", \"AEBS hook error: \" .. tostring(err)) end\nend", "    if not ok then DBL.logError(\"radio\", \"AEBS hook error: \" .. tostring(err)) end\n    pcall(Radio.mapBounds)\nend"), SOLO, None),
 ("0.10.20 relecture : bornes gardées sans cellule de données", "lua/shared/DragonBloodline/DBL_Radio.lua", ("    if ok and x0 and size then", "    if ok and size then x0 = x0 or 0; y0 = y0 or 0; x1 = x1 or 0; y1 = y1 or 0"), SOLO, None),
 ("0.10.21 tour : recherche de toit arrêtée à l'étage 15", CO, ("DBL.SCAN_TOP = DBL.TOP_LEVEL    --", "DBL.SCAN_TOP = 15    --"), SOLO, None),
 ("0.10.21 tour : selle plus haut que l'étage 31 (DBL.skyCap sans effet)", CO, ("function DBL.skyCap(z) return math.min(z, DBL.TOP_LEVEL) end", "function DBL.skyCap(z) return z end"), SOLO, None),
 ("0.10.21 tour : plafond de l'étage 31 oublié chez le cavalier", R, ("    alt = DBL.skyCap(math.max(minAlt, alt))", "    alt = math.max(minAlt, alt)"), SOLO, None),
 ("0.10.21 tour : freine à 30 % contre un mur (il entre dans la tour)", R, ("        tvx, tvy = 0, 0\n        Ride.vx, Ride.vy = 0, 0\n", "        tvx, tvy = tvx * 0.3, tvy * 0.3\n"), SOLO, None),
 ("0.10.21 tour : arrêt contre un mur sans couper l'élan", R, ("        Ride.vx, Ride.vy = 0, 0\n    end\n", "    end\n"), SOLO, None),
 ("0.10.21 tour : devant lui à l'arrêt = rien (direction des touches oubliée)", R, ("    elseif ix and iy and (ix ~= 0 or iy ~= 0) then", "    elseif false then"), SOLO, None),
 ("0.10.21 tour : serveur borné à z 18 (étage 15 + 3)", SV, ("    if z < -0.5 or z > DBL.TOP_LEVEL + 3 then", "    if z < -0.5 or z > 15 + 3 then"), MP, "tt"),
 ("0.10.21 tour : plafond de l'étage 31 oublié sur le serveur", SV, ("    local ceil = DBL.skyCap(math.max(ground + maxAlt + saddle, roofAlt)) + ALT_MARGIN", "    local ceil = math.max(ground + maxAlt + saddle, roofAlt) + ALT_MARGIN"), MP, "tt"),
 ("0.10.21 tour : serveur qui ne regarde pas devant un cavalier arrêté contre un mur", SV, ("    if v <= 0.5 then\n        local a, b = Net.num(args.a), Net.num(args.b)", "    if false then\n        local a, b = Net.num(args.a), Net.num(args.b)"), MP, "tt"),
 ("0.10.21 tour : sauvage à travers les bâtiments (toits jamais cherchés)", SIM, ("    if FLYING[d.state] and d.state == s0 then Sim.overRoofs(", "    if false and FLYING[d.state] then Sim.overRoofs("), SOLO, None),
 ("0.10.21 tour : sauvage qui ne s'arrête pas devant un mur", SIM, ("        if d.clrHard and d.z < DBL.skyCap(d.clrHard + saddle) - 0.05 then d.x, d.y = x0, y0 end\n", ""), SOLO, None),
 ("0.10.21 tour : pose sur un toit empêchée par sa propre case", SIM, ("    if d.state == \"landing\" and reach and reach < 2 then return end", "    if false then return end"), SOLO, None),
 ("0.10.21 tour : sauvage qui ne monte pas assez vite (1 étage/s)", SIM, ("local CLIMB_OVER = 5.0", "local CLIMB_OVER = 1.0"), SOLO, None),
 ("0.10.21 tour : dragon dessiné avec la case du toit sous lui (caché par les étages au-dessus)", RE, ("    for lz = math.min(DBL.TOP_LEVEL, math.floor(d.z - 0.5)), z + 1, -1 do", "    for lz = z, z + 1, -1 do"), SOLO, None),
 ("0.10.21 tour : case d'air pas éclairée prise pour dessiner le dragon (noir)", RE, ("            if lit(own) and (not baseLit or own:getLightLevel(0) >= base:getLightLevel(0) - LIGHT_SLACK) then", "            if true then"), SOLO, None),
 ("0.10.21 gel du serveur : image lente pas vue par OnTick (siège perdu, vraie position refusée)", SV, ("    Server.frameCheck(ms)\n", ""), MP, "sg"),
 ("0.10.21 gel du serveur : silence compté sans regarder les images du serveur (siège perdu en plein vol)", SV, ("            elseif d.state == \"mounted\" and quiet > RIDE_TIMEOUT_MS\n                and Server.ticks - (r.rideTick or Server.ticks) >= RIDE_TIMEOUT_TICKS then", "            elseif d.state == \"mounted\" and quiet > RIDE_TIMEOUT_MS then"), MP, "sg"),
 ("0.10.21 gel du serveur : images du serveur pas comptées (silence jamais compté)", SV, ("    Server.tickMs, Server.ticks = ms, Server.ticks + 1", "    Server.tickMs = ms"), MP, "z"),
 ("0.10.21 gel du serveur : image du dernier message pas notée (siège perdu à la reprise)", SV, ("    r.rideQ, r.rideMs, r.rideTick = q, now, Server.ticks", "    r.rideQ, r.rideMs = q, now"), MP, "sg"),
 ("0.10.21 gel du serveur : position du gel pas regardée (vraie position rattrapée trop lentement à la reprise)", SV, ("    if jump > allowed and not (from and reach <= RIDE_SPEED_MAX * from.el + 2) then", "    if jump > allowed then"), MP, "sg"),
 ("0.10.21 gel du serveur : limite de vitesse comptée depuis la copie du serveur (copie qui rampe derrière le cavalier)", SV, ("    x, y, z, ground, u, w = Server.limitRide(d, player, x, y, z, args, el, st, from)", "    x, y, z, ground, u, w = Server.limitRide(d, player, x, y, z, args, el, st)"), MP, "sg"),
 ("0.10.21 gel du serveur : position du gel gardée après la file d'attente (bond forgé permis ensuite)", SV, ("    if from and now - Server.resumeMs > STALL_SETTLE_MS and now - (r.rateMs or 0) > RATE_QUIET_MS then\n        r.stallUntil = 0\n    end\n", ""), MP, "sg"),
 ("0.10.21 gel du serveur : position du gel oubliée au premier message accepté (file lue dans le désordre)", SV, ("    if from and now - Server.resumeMs > STALL_SETTLE_MS and now - (r.rateMs or 0) > RATE_QUIET_MS then", "    if from then"), MP, "sg"),
 ("0.10.21 gel du serveur : image lente vue seulement par OnTick (messages lus avant lui refusés)", SV, ("    Server.frameCheck(now)          -- 0.10.21 : image lente vue avant OnTick (les messages passent parfois avant lui)\n", ""), MP, "sg"),
 ("0.10.21 gel du serveur : second gel qui reprend la position du gel à la copie du serveur (vieille position de la file)", SV, ("            if (r.stallUntil or 0) <= now or now - (r.stallMs or now) > ANCHOR_MAX_MS then", "            if true then"), MP, "sg"),
 ("0.10.21 gel du serveur : position du gel gardée sans limite sur un serveur qui rame sans cesse (bond forgé permis)", SV, ("            if (r.stallUntil or 0) <= now or now - (r.stallMs or now) > ANCHOR_MAX_MS then", "            if (r.stallUntil or 0) <= now then"), MP, "sg"),
 ("0.10.21 file lue en plusieurs images : position du gel oubliée pendant que le seau de jetons jette encore (copie du serveur qui rampe après la file)", SV, ("    if from and now - Server.resumeMs > STALL_SETTLE_MS and now - (r.rateMs or 0) > RATE_QUIET_MS then", "    if from and now - Server.resumeMs > STALL_SETTLE_MS then"), MP, "sg"),
 ("0.10.21 file lue en plusieurs images : message jeté par le seau de jetons pas noté (position du gel oubliée trop tôt)", SV, ("    if P.rideBudget < 1 then st.rate, r.rateMs = st.rate + 1, now; return end", "    if P.rideBudget < 1 then st.rate = st.rate + 1; return end"), MP, "sg"),
 ("0.10.21 bond trop grand refusé, pas rattrapé (copie du serveur bloquée derrière le cavalier, siège perdu 8 s plus tard)", SV, ("        x, y = d.x + (x - d.x) * k, d.y + (y - d.y) * k\n        from = nil\n", "        do return end\n"), MP, "sg"),
 ("0.10.22 copies debout : copie remise à zéro jamais rassise (debout sur le dragon posé)", R, ("    keepSeated(p, id, getTimestampMs())     -- 0.10.22\n", ""), MPR, "g"),
 ("0.10.22 copies debout : pose de cavalier pas posée sur les copies (debout en vol après une remise à zéro)", R, ("    p:setVariable(\"DBL_RideCopy\", true)      -- 0.10.22 : la pose dans tous les états (voir keepSeated)\n", ""), MPR, "e"),
 ("0.10.22 copies debout : pose de cavalier pas retirée à la descente (copie debout assise dans le vide)", R, ("            p:setVariable(\"DBL_RideCopy\", false)\n", ""), MPR, "g"),
 ("0.10.22 relecture : copie rassise par nous pas relevée à la descente (« seat » en retard : laissée assise)", R, ("            if Ride.reseated[id] and p:isSitOnGround() then\n", "            if false then\n"), MPR, "rc"),
 ("0.10.22 relecture : copie rassise jamais notée (pas relevée à la descente)", R, ("    Ride.reseated[id] = true\n", ""), MPR, "rc"),
 ("0.10.23 retenu au sol : regard devant compté (un dragon qui ne peut pas décoller monte le long d'une façade)", R, ("    local held = (block ~= nil or tired) and d.z <= minAlt + 0.02\n", "    local held = false\n"), SOLO, None),
 ("0.10.23 retenu au sol : élan compté sous la selle (colonne seule oubliée)", R, ("    if underOnly then return hard, nil end\n", ""), SOLO, None),
 ("0.10.23 retenu au sol : serveur qui regarde devant le cap (selle annoncée plus haut gardée)", SV, ("        roofAlt = under and DBL.skyCap(under + saddle) or -1\n", ""), SOLO, None),
 ("0.10.23 fenêtre de rattrapage : jamais fermée à un jeu qui inonde le serveur", SV, ("            r.stallUntil = 0\n            DBL.logEvery(\"rideflood\"", "            DBL.logEvery(\"rideflood\""), SOLO, None),
 ("0.10.23 fenêtre de rattrapage : messages comptés depuis le premier gel (vraie file coupée au gel suivant)", SV, ("                r.stallN = 0                -- 0.10.23", "                -- 0.10.23"), MP, "sg"),
 ("0.10.23 fenêtre de rattrapage : plafond compté depuis la position du gel (copie sous le cavalier)", SV, ("    local cap = math.max(ceil, d.z - SINK_MIN * vdt)", "    local cap = math.max(ceil, d.z - SINK_MIN * dt)"), SOLO, None),
 ("0.10.23 fenêtre de rattrapage : descente de l'épuisé comptée depuis la position du gel (copie au sol)", SV, ("        local down = math.max(roofAlt, ground + saddle, d.z - SINK_MIN * vdt)", "        local down = math.max(roofAlt, ground + saddle, d.z - SINK_MIN * dt)"), SOLO, None),
 ("0.10.23 nouveau cavalier : position notée au gel gardée (bond pris d'un coup)", SV, ("    if not passengerOnly then r.stallUntil = 0 end\n    r.dirty = true\n", "    r.dirty = true\n"), SOLO, None),
 # 0.10.23, relecture avant publication : glissade vers une façade, marge du serveur, passager
 ("0.10.23 retenu au sol : élan gardé vers une façade (il glisse au-dessus d'elle et monte sur le toit)", R,
  ("        if wall ~= nil and (hardFeet == nil or wall > hardFeet) then Ride.vx, Ride.vy = 0, 0 end\n", ""), SOLO, None),
 ("0.10.23 retenu au sol : marge du serveur plus large que celle du cavalier (copie clouée sous lui)", SV,
  ("    local wasDown = d.z <= (d.ground or ground) + saddle + 0.02\n",
   "    local wasDown = d.z <= (d.ground or ground) + saddle + 0.05\n"), SOLO, None),
 ("0.10.23 fenêtre de rattrapage fermée au cavalier quand un passager descend (copie en retard)", SV,
  ("    if not passengerOnly then r.stallUntil = 0 end\n", "    r.stallUntil = 0\n"), SOLO, None),
 # 0.10.24 : situations (dragon appelé, plantage en solo, sommeil, feu au loin)
 ("0.10.24 appel : étage du dragonnier pris même sans sol (posé en plein ciel)", SIM,
  ("    local g = DBL.floorZ(px, py, pz, true)\n    local tx, ty = Sim.findLandingSpot(px, py, g, fx, fy, Sim.CALL_RADII)",
   "    local g = math.floor(pz)\n    local tx, ty = Sim.findLandingSpot(px, py, g, fx, fy, Sim.CALL_RADII)"), SOLO, None),
 ("0.10.24 appel : dragonnier entré à l'étage, pris pour dehors (dragon dans la chambre)", SIM,
  ("    local outside = sq ~= nil and sq:isOutside() and sq:getBuilding() == nil\n    if not outside", "    local outside = true\n    if not outside"),
  SOLO, None),
 ("0.10.24 appel : endroit choisi dehors gardé même à 400 cases", SIM, ("Sim.CALL_KEEP = 30 ", "Sim.CALL_KEEP = 9e9 "), SOLO, None),
 ("0.10.24 appel : endroit choisi dehors jamais gardé", SIM, ("Sim.CALL_KEEP = 30 ", "Sim.CALL_KEEP = -1 "), SOLO, None),
 ("0.10.24 appel : dragon posé à un autre étage, rappel refusé", SIM,
  ("        if dist < 60 and not onWater and not otherLevel then", "        if dist < 60 and not onWater then"), SOLO, None),
 ("0.10.24 appel : le dragon emporte le passager qu'il pose", SIM,
  ('    if d.p ~= nil then return false, "IGUI_DBL_DropsPassenger" end\n', ""), SOLO, None),
 ("0.10.24 plantage en solo : dragon monté par personne jamais libéré", R,
  ('                DBL.Sim.setState(o, "takeoff")\n', ""), SOLO, None),
 ("0.10.24 plantage en solo : selle reprise sur un dragon au nid", R,
  ('    local back = d ~= nil and d.state == "mounted"\n        and DBL.dist2', '    local back = d ~= nil\n        and DBL.dist2'),
  SOLO, None),
 ("0.10.24 plantage en solo : selle reprise sur un dragon à 100 cases", R,
  ("        and DBL.dist2(player:getX(), player:getY(), d.x, d.y) <= SEAT_MAX_DIST\n    for", "    for"), SOLO, None),
 ("0.10.24 plantage en solo : personnage sauvé en selle, pas reposé au sol", R,
  ("        if id ~= nil or wasAshore then Ride.rejoinUntil", "        if wasAshore then Ride.rejoinUntil"), SOLO, None),
 ("0.10.24 endormi en selle, il pilote encore", R, ("    local awake = not player:isAsleep()", "    local awake = true"), SOLO, None),
 ("0.10.24 vitesse de vol 3 : la course prise pour un saut", SV,
  ("    if hs > math.max(40, base * 3) then hs, vs = 0, 0 end", "    if hs > 40 then hs, vs = 0, 0 end"), SOLO, None),
 ("0.10.24 abri d'un autre joueur : le cavalier posé y reste en selle", SV,
  ("                if r.trespass >= TRESPASS_S then", "                if false then"), SOLO, None),
 ("0.10.24 abri d'un autre joueur : mis à pied aussi en le survolant", SV,
  ("    if rider == nil or not Sim.isGrounded(d, 0.05) then return false end", "    if rider == nil then return false end"), SOLO, None),
 ("0.10.24 dragon sur le toit juste au-dessus : ni la touche ni le menu ne l'appellent", CL,
  ("        return DBL.Sim.isOwner(player, d) and not DBL.Sim.otherLevel(player, d)", "        return DBL.Sim.isOwner(player, d)"), SOLO, None),
 ("0.10.24 petit feu gardé jusqu'au déchargement de sa case", FI, ("local FAR_FIRE = 35 ", "local FAR_FIRE = 9e9 "), SOLO, None),
 # (0.10.22 : pas de mutation « forceGetUp jamais remis à faux » (endGetUps) : le jeu la remet à faux lui-même en
 # entrant dans « getup » (vu en jeu, partie hébergée du 2026-12-22, et dans le banc) ; endGetUps n'est qu'une sécurité)
 # (0.10.22 : pas de mutation « rassise sans attendre RESEAT_MS » : sans les 0,5 s, une copie relevée par l'état du
 # jeu avant « seat » est rassise plus tôt, puis relevée par nous à « seat » (scénario rc) : la même fin)
 ("0.10.21 lumière : case du joueur jamais prise quand rien n'est éclairé dans la colonne (sauvage tout noir)", RE, ("    if lit(here) then return here end\n", ""), SOLO, None),
 ("0.10.21 lumière : case d'air pas éclairée prise quand le sol ne l'est pas non plus (sauvage tout noir)", RE, ("            if lit(own) and (not baseLit", "            if (not baseLit"), SOLO, None),
 ("0.10.21 lumière : sol éclairé sous le dragon laissé pour la case du joueur", RE, ("    if baseLit then return base end\n", ""), SOLO, None),
 ("0.10.16 eau : retour en jeu suivi en multijoueur seulement", R, ("    if Ride.rejoinUntil and player then Ride.rejoinStep(player) end\n", "    if Ride.rejoinUntil and player and DBL.mode() == \"client\" then Ride.rejoinStep(player) end\n"), SOLO, None),
 ("santé : zombies collés sans effet", SV, ("        if #close > 0 then Needs.hurt(d, Needs.ZOMBIE_HIT_S * #close * dt) end\n", ""), SOLO, None),
 ("santé : feux sous lui sans effet", SV, ("        if burningUnder(d) then", "        if false then"), SOLO, None),
 ("lien : -2 à chaque seconde de feu", SV, ("            if Needs.hurt(d, Needs.FIRE_HIT_S * dt) > 0 and nowMs - r.fireMs > SELF_FIRE_MS\n", "            if Needs.hurt(d, Needs.FIRE_HIT_S * dt) > 0\n"), SOLO, None),
 ("santé : pas de repos", NE, ("        Needs.heal(d, Needs.HEAL_H * k * dtH)\n", ""), SOLO, None),
 ("santé : repu sans bonus", NE, ("local k = (hunger < Needs.HUNGER_FED) and Needs.HEAL_FED or 1", "local k = 1"), SOLO, None),
 ("blessé : vitesse normale chez le joueur", R, ("        * Needs.speedMult(info)                                                          -- 0.5 : blessé × 0,8\n", "\n"), SOLO, None),
 ("blessé : vitesse permise normale sur le serveur", SV, ("        * Needs.speedMult(d)                         -- 0.5 : santé < 0,5 : × 0,8\n", "\n"), SOLO, None),
 ("blessé : vitesse permise normale sur le serveur (MP)", SV, ("        * Needs.speedMult(d)                         -- 0.5 : santé < 0,5 : × 0,8\n", "\n"), MP, "s"),
 ("blessé : endurance normale", NE, ("    if Needs.isHurt(info) then m = m / 0.8 end\n", ""), SOLO, None),
 ("santé à 0 : il ne s'enfuit pas", NE, ("    elseif (d.health or 1) <= 0 then\n        d.fledUntil = nowH + Needs.FLEE_H", "    elseif false then\n        d.fledUntil = nowH + Needs.FLEE_H"), SOLO, None),
 ("santé à 0 : il ne s'enfuit pas (MP)", NE, ("    elseif (d.health or 1) <= 0 then\n        d.fledUntil = nowH + Needs.FLEE_H", "    elseif false then\n        d.fledUntil = nowH + Needs.FLEE_H"), MP, "s"),
 ("enfui : il vient au sifflet", SV, ("    if d and d.fled then", "    if false then"), SOLO, None),
 ("enfui : revient sans santé", NE, ("            d.health = math.max(d.health or 0, Needs.FLEE_BACK)\n", ""), SOLO, None),
 ("option « peut mourir » ignorée", SV, ("    if Needs.canDie() then", "    if false then"), SOLO, None),
 ("humeur : zombies sans effet", SV, ("        if #around > 0 then Needs.addStress(d, Needs.STRESS_ZOMBIE_S * #around * dt) end\n", ""), SOLO, None),
 ("humeur : pas de repos", NE, ("            Needs.addStress(d, -Needs.STRESS_REST_H * (dtH - absentH), night)\n", ""), SOLO, None),
 ("nerveux : monté quand même", SIM, ("    if Needs.isNervous(Dragon.info(d) or d) then return false, \"IGUI_DBL_TooNervous\" end\n", ""), SOLO, None),
 ("nerveux : monté quand même (MP)", SIM, ("    if Needs.isNervous(Dragon.info(d) or d) then return false, \"IGUI_DBL_TooNervous\" end\n", ""), MP, "s"),
 ("nerveux : 10 minutes pas tenues", NE, ("        d.nervousUntil = nowH + Needs.NERVOUS_H", "        d.nervousUntil = nowH"), SOLO, None),
 ("option « humeur » ignorée", NE, ("function Needs.moodOn() return DBL.sandbox(\"Mood\", true) == true end", "function Needs.moodOn() return true end"), SOLO, None),
 ("stress > 60 : pas plus lent à l'appel", NE, ("    if Needs.isRestless(info) then m = m * 0.5 end\n", ""), SOLO, None),
 ("absence : lien gardé", NE, ("        Needs.addBond(d, d.owner, -Needs.BOND_ABSENT_DAY / 24 * over)\n", ""), SOLO, None),
 ("absence : humeur gardée", NE, ("        if absentH > 0 then Needs.addStress(d, Needs.STRESS_ABSENT_H * absentH, night) end\n", ""), SOLO, None),
 ("caractère : Rouille pas calme", RB, ("temper = \"calm\", stressMult = 0.7", "temper = \"calm\", stressMult = 1.0"), SOLO, None),
 ("caractère : Noir pas à l'aise la nuit", NE, ("        v = v * ((night and st.stressNight) or st.stressMult or 1)", "        v = v * (st.stressMult or 1)"), SOLO, None),
 ("caractère : Gris pas docile", NE, ("    if v > 0 then v = v * (Robes.stats(d).bondMult or 1) end\n", ""), SOLO, None),
 ("caractère : Pie pas robuste", NE, ("    d.health = clamp(before + amount * (Robes.stats(d).healMult or 1), 0, 1)", "    d.health = clamp(before + amount, 0, 1)"), SOLO, None),
 ("option « faim » ignorée", NE, ("    if v > 0 then v = v * Needs.hungerRate() end\n", ""), SOLO, None),
 ("option « blessures » ignorée", NE, ("    local v = amount * Needs.damageRate()", "    local v = amount"), SOLO, None),
 ("option « lien » ignorée", NE, ("    local v = delta * Needs.bondRate()", "    local v = delta"), SOLO, None),
 ("partie 0.4 : lien 30 au lieu de 60", NE, ("        if d.bond[d.owner] == nil then d.bond[d.owner] = Needs.BOND_OLD end", "        if d.bond[d.owner] == nil then d.bond[d.owner] = Needs.BOND_START end"), SOLO, None),
 ("partie 0.4 : temps d'avant rattrapé", NE, ("        Needs.init(d, nil)\n        d.bond = bonds", "        Needs.init(d, nil)\n        d.needsAt = d.needsAt - 48\n        d.bond = bonds"), SOLO, None),
 ("nouveau dragon : lien 40", DR, ("    Needs.init(d, account, Needs.BOND_START)\n", ""), SOLO, None),
 ("nouveau dragon : lien 40 (MP)", DR, ("    Needs.init(d, account, Needs.BOND_START)\n", ""), MP, "s"),
 ("dst : besoins pas envoyés (MP)", SV, ("    if Needs.has(d) then\n        args.bd", "    if false then\n        args.bd"), MP, "s"),
 ("besoins envoyés à tous dans « st » (MP)", SV, ("                ro = d.robe or \"R\" }\n    if d.r ~= nil then", "                ro = d.robe or \"R\", hu = d.hunger }\n    if d.r ~= nil then"), MP, "s"),
 ("dst : besoins ignorés chez le joueur (MP)", NC, ("    if args.bd ~= nil then", "    if false then"), MP, "s"),
 ("passager : raison du refus pas transmise (MP)", NC, ("    rp.cr = type(e.cr) == \"string\" and e.cr or nil", "    rp.cr = nil"), MP, "s"),
 ("fiche : des chiffres dès le niveau 0", DR, ("    local numbers = level >= Dragon.SHEET_WORDS_LEVEL", "    local numbers = true"), SOLO, None),
 ("fiche : le caractère dès le niveau 0", DR, ("    if level >= Dragon.SHEET_TEMPER_LEVEL and temper then", "    if temper then"), SOLO, None),
 ("fiche : reste ouverte, le dragon parti", CA, ("        if not d or not p or p:isDead() or DBL.dist2(p:getX(), p:getY(), d.x, d.y) > Care.SHEET_MAX_DIST + (self.mounted and 30 or 0) then", "        if not d or not p then"), SOLO, None),
 ("texte du dragon monté : faim pas affichée", DR, ("    elseif f.hungry then piece(getText(\"IGUI_DBL_LabelHungry\")) end", "    end"), SOLO, None),
 # ---- relecture 0.5 (rapport M6) : point 1, numéros d'objets
 ("nourrir : numéro d'objet passé par Net.num (1e7 au plus)", SV, ("itemOf(player, Net.itemId(args.it)) or nil\n    if ok and not item then ok, why = false, \"IGUI_DBL_NoSuchMeat\"", "itemOf(player, Net.num(args.it)) or nil\n    if ok and not item then ok, why = false, \"IGUI_DBL_NoSuchMeat\""), SOLO, None),
 ("nourrir : numéro d'objet passé par Net.num (MP)", SV, ("itemOf(player, Net.itemId(args.it)) or nil\n    if ok and not item then ok, why = false, \"IGUI_DBL_NoSuchMeat\"", "itemOf(player, Net.num(args.it)) or nil\n    if ok and not item then ok, why = false, \"IGUI_DBL_NoSuchMeat\""), MP, "s"),
 ("numéro d'objet : un nombre à virgule accepté", NT, ("    if v ~= math.floor(v) or v < -2147483648 or v > 2147483647 then return nil end", "    if v < -2147483648 or v > 2147483647 then return nil end"), SOLO, None),
 ("numéro d'objet : négatif refusé", NT, ("    if v ~= math.floor(v) or v < -2147483648 or v > 2147483647 then return nil end", "    if v ~= math.floor(v) or v < 0 or v > 2147483647 then return nil end"), SOLO, None),
 # ---- point 2 : hasTag prend un ItemTag
 ("boîte ouverte : hasTag avec une chaîne", NE, ("    if metal ~= nil and item:hasTag(metal) then", "    if item:hasTag(\"base:hasmetal\") then"), SOLO, None),
 ("boîte ouverte : hasTag avec une chaîne (MP)", NE, ("    if metal ~= nil and item:hasTag(metal) then", "    if item:hasTag(\"base:hasmetal\") then"), MP, "s"),
 # ---- point 3 : récompenses au prorata, fréquence limitée
 ("nourrir : récompenses pleines quelle que soit la viande", SV, ("    local k = math.min(1, (before - d.hunger) / Needs.FEED_FULL)", "    local k = 1"), SOLO, None),
 ("nourrir : récompenses pleines (MP)", SV, ("    local k = math.min(1, (before - d.hunger) / Needs.FEED_FULL)", "    local k = 1"), MP, "s"),
 ("nourrir : récompenses au prorata non plafonnées", SV, ("    local k = math.min(1, (before - d.hunger) / Needs.FEED_FULL)", "    local k = (before - d.hunger) / Needs.FEED_FULL"), SOLO, None),
 ("nourrir : pas de limite de fréquence", SV, ("    if ok and nowMs - P.feedMs < Needs.FEED_EVERY_MS then", "    if false then"), SOLO, None),
 ("nourrir : pas de limite de fréquence (MP)", SV, ("    if ok and nowMs - P.feedMs < Needs.FEED_EVERY_MS then", "    if false then"), MP, "s"),
 ("nourrir : heure du dernier repas pas notée", SV, ("    P.feedMs = nowMs\n", ""), SOLO, None),
 # ---- point 4 : nourrir le dragon d'un autre (menu)
 ("option « nourrir le dragon d'un autre » : pas de menu", CL, ("    if other then Care.fillOthersMenu(player, context, other) end\n", ""), SOLO, None),
 ("option « nourrir le dragon d'un autre » décochée : menu quand même", CL, ("    if DBL.sandbox(\"FeedOthers\", false) == true then", "    if true then"), SOLO, None),
 ("dragon d'un autre : sous-menu complet (Caresser, Renommer)", CL, ("    if other then Care.fillOthersMenu(player, context, other) end\n", "    if other then Care.fillMenu(player, context, other, onRename) end\n"), SOLO, None),
 ("fiche du dragon d'un autre : ses besoins montrés", CA, ("        if not DBL.Sim.isOwner(self.player, d) then info = { id = d.id, robe = info.robe, state = d.state } end\n", ""), SOLO, None),
 # ---- point 5 : propriétaire déconnecté (figé), au nid (faim plafonnée, pas de famine)
 ("propriétaire déconnecté : besoins pas figés (MP)", SV, ("    return DBL.mode() == \"server\" and DBL.playerByAccount(d.owner) == nil", "    return false"), MP, "s"),
 ("propriétaire de retour : temps sans tic pas figé (MP)", SV, [("    if DBL.mode() == \"server\" and r.ownerObj ~= owner then", "    if false then"), ("            Needs.freezeFor(d, DBL.hours() - d.needsAt)\n", "")], MP, "s"),
 ("au nid : faim pas plafonnée à 0,5", NE, ("    if ctx.atNest then\n", "    if false then\n"), SOLO, None),
 ("au nid : famine (santé et lien perdus)", NE, ("    local starving = hunger > Needs.HUNGER_STARVING and not ctx.atNest", "    local starving = hunger > Needs.HUNGER_STARVING"), SOLO, None),
 ("au nid : pas dit au rattrapage (contexte sans atNest)", SV, ("    local atNest = d.state == \"away\"\n", "    local atNest = false\n"), SOLO, None),
 # ---- point 6 : posé, en temps réel
 ("humeur : zombies autour 10 fois trop forts", NE, ("Needs.STRESS_ZOMBIE_S = 0.04", "Needs.STRESS_ZOMBIE_S = 0.4"), SOLO, None),
 ("humeur : zombies autour par minute de jeu (x 24)", SV, ("        if #around > 0 then Needs.addStress(d, Needs.STRESS_ZOMBIE_S * #around * dt) end", "        if #around > 0 then Needs.addStress(d, Needs.STRESS_ZOMBIE_S * #around * dt * 24) end"), SOLO, None),
 ("santé : zombies collés 10 fois trop forts", NE, ("Needs.ZOMBIE_HIT_S = 1 / 600", "Needs.ZOMBIE_HIT_S = 1 / 60"), SOLO, None),
 ("santé : blessure sans effet sur l'humeur", NE, ("    if lost > 0 then Needs.addStress(d, lost * Needs.STRESS_PER_HURT, night) end\n", ""), SOLO, None),
 ("rattrapage : un tic ordinaire pris pour du temps rattrapé", SV, ("    local liveH = (elapsed <= 2 / 60) and elapsed or 1 / 60", "    local liveH = (elapsed <= 1 / 60) and elapsed or 0"), SOLO, None),
 # ---- point 7 : états calculés par le serveur
 ("états du serveur : pas envoyés (MP)", SV, ("        args.sf = serverFlags(d)\n", ""), MP, "s"),
 ("états du serveur : ignorés chez le joueur (MP)", NC, ("        m.srv = { hungry = sf.hungry == true,", "        m.srv = nil; local _ = { hungry = sf.hungry == true,"), MP, "s"),
 ("états du serveur : ignorés par les règles", NE, ("    if type(info) == \"table\" and type(info.srv) == \"table\" then return info.srv end\n", ""), SOLO, None),
 ("états du serveur : décollage recalculé chez le joueur", DR, ("    if type(info.srv) == \"table\" and info.srv.canFly ~= nil then", "    if false then"), SOLO, None),
 # ---- points 8 à 14
 ("lien 80 : ne défend pas son propriétaire à pied", SV, ("            elseif d.state == \"landed\" then\n", "            elseif false then\n"), SOLO, None),
 ("lien 80 : défend son propriétaire à pied de trop loin", NE, ("Needs.DEFEND_OWNER_DIST = 2", "Needs.DEFEND_OWNER_DIST = 4"), SOLO, None),
 ("fuite en l'air avec un passager", SV, ("    if onGround(d) or d.state == \"away\" then return true end\n    return d.r == nil and d.p == nil and d.state ~= \"mounted\"", "    do return true end"), SOLO, None),
 ("feu : lien perdu pour un feu qui n'est pas le sien", SV, ("                and nowMs - r.breathMs < SELF_FIRE_MS then", "                then"), SOLO, None),
 ("rattrapage : zombies de maintenant sur les heures rattrapées", SV, ("        Needs.pass(d, chunk, t, { resting = grounded and not d.fled, zombies = 0, night = night, atNest = atNest })", "        Needs.pass(d, chunk, t, ctx)"), SOLO, None),
 ("partie 0.4 : lien de départ 30 (pas 60)", NE, ("Needs.BOND_OLD = 60", "Needs.BOND_OLD = 30"), SOLO, None),
 ("Renommer : pas grisé au-delà de ce que le serveur accepte", CA, ("    elseif DBL.dist2(player:getX(), player:getY(), own.x, own.y) > Dragon.RENAME_DIST then gray(ren, \"IGUI_DBL_TooFar\") end\n", "    end\n"), SOLO, None),
 ("Renommer : le serveur accepte de loin", SV, ("    if d.state == \"landed\" and DBL.dist2(player:getX(), player:getY(), d.x, d.y) > Dragon.RENAME_DIST + slack() then", "    if false then"), SOLO, None),
 # ---- interface : fiche B
 ("fiche B : lien < 20 pas en rouge", DR, ("    bar(\"Bond\", bond / 100, tone(bond < Needs.BOND_FICKLE, bond < Needs.BOND_STAMINA),", "    bar(\"Bond\", bond / 100, tone(false, bond < Needs.BOND_STAMINA),"), SOLO, None),
 ("fiche B : seuil de la faim décalé", DR, ("    bar(\"Satiety\", 1 - hunger, tone(f.starving, f.hungry),", "    bar(\"Satiety\", 1 - hunger, tone(f.hungry, f.hungry),"), SOLO, None),
 ("fiche B : très nerveux pas en rouge", DR, ("tone(stress > Needs.STRESS_NERVOUS or f.nervous, f.restless)", "tone(f.nervous, f.restless)"), SOLO, None),
 ("fiche B : barres exactes sous le niveau 3", DR, ("        if quarter then frac = math.floor(frac * 4 + 0.5) / 4 end\n", ""), SOLO, None),
 ("fiche B : crans dès le niveau 0", DR, ("    local ticks = level >= Dragon.SHEET_TEMPER_LEVEL\n", "    local ticks = true\n"), SOLO, None),
 ("fiche B : barre Calme sans l'option Humeur", DR, ("    if Needs.moodOn() then\n        bar(\"Calm\"", "    if true then\n        bar(\"Calm\""), SOLO, None),
 ("fiche B : souffle jamais grisé", DR, ("blocked = not breathOk }", "blocked = false }"), SOLO, None),
 ("fiche B : pas de barres dessinées", CA, ("                self:drawProgressBar(bx, y, Care.BAR_W, fhS, l.bar.frac, Care.TONES[l.bar.tone] or Care.TONES.ok)\n", ""), SOLO, None),
 ("fiche B : Nourrir jamais grisé", CA, ("        self.feedBtn.enable = why == nil\n", "        self.feedBtn.enable = true\n"), SOLO, None),
 # ---- interface : moodles C
 ("moodles : essoufflé (< 75 %) pas montré", DR, ("        elseif st < 0.75 then moodle(\"stamina\", \"bad1\", \"IGUI_DBL_Moodle_Stamina_1\") end\n", "        end\n"), SOLO, None),
 ("moodles : affamé au même niveau que « a faim »", DR, ("        if f.starving then moodle(\"hunger\", \"bad4\", \"IGUI_DBL_Moodle_Hunger_2\")", "        if f.starving then moodle(\"hunger\", \"bad2\", \"IGUI_DBL_Moodle_Hunger_2\")"), SOLO, None),
 ("moodles : enfui, les autres moodles quand même", DR, ("        moodle(\"fled\", \"bad4\", \"IGUI_DBL_Moodle_Fled\", { tostring(left) })\n    else\n", "        moodle(\"fled\", \"bad4\", \"IGUI_DBL_Moodle_Fled\", { tostring(left) })\n    end\n    do\n"), SOLO, None),
 ("moodles : lien fidèle pas montré", DR, ("        elseif bond >= Needs.BOND_PASSENGER then moodle(\"bond\", \"good\", \"IGUI_DBL_Moodle_Bond_Loyal\")\n", ""), SOLO, None),
 ("moodles : montrés à pied pour un rien", MO, ("    if mounted then return data.moodles end\n", "    do return data.moodles end\n"), SOLO, None),
 ("moodles : montrés au passager", MO, ("    if passenger or type(data) ~= \"table\" or data.foreign", "    if type(data) ~= \"table\" or data.foreign"), SOLO, None),
 ("moodles : tremblent à chaque image", MO, ("(before == nil or r > before) and r >= 1", "r >= 1"), SOLO, None),
 ("moodles : mauvaise taille d'icônes", MO, ("    for _, s in ipairs(M.DIRS) do if s >= ms then return s end end", "    for _, s in ipairs(M.DIRS) do if s > ms then return s end end"), SOLO, None),
 ("moodles : fond pas teinté", MO, ("            if fond then self:drawTextureScaled(fond, x - ox, y - oy, ms, ms, a, col[1], col[2], col[3]) end", "            if fond then self:drawTextureScaled(fond, x - ox, y - oy, ms, ms, a, 1, 1, 1) end"), SOLO, None),
 ("moodles : bulle avec des arguments nil", MO, ("    if a[2] ~= nil then return getText(m.tip, a[1], a[2]) end", "    do return getText(m.tip, a[1], a[2]) end"), SOLO, None),
 ("moodles : élément qui prend les clics", MO, ("        if self.javaObject and self.javaObject.setConsumeMouseEvents then self.javaObject:setConsumeMouseEvents(false) end\n", ""), SOLO, None),
 # ---- interface : ligne A
 ("ligne A : affamé pas en rouge orangé", DR, ("    if f.starving then piece(getText(\"IGUI_DBL_LabelStarving\"), true)", "    if f.starving then piece(getText(\"IGUI_DBL_LabelStarving\"), false)"), SOLO, None),
 ("ligne A : pas de « pas de feu »", DR, ("    if out.breath.blocked then piece(getText(\"IGUI_DBL_LabelNoFire\"), true)\n    else piece", "    if false then\n    else piece"), SOLO, None),
 ("ligne A : tout en parchemin", R, ("        if p.alert then put(p.text, 1.0, 0.45, 0.3) else put(p.text, 1.0, 0.92, 0.75) end", "        put(p.text, 1.0, 0.92, 0.75)"), SOLO, None),
 # ---- 0.6 stabilisation (R_stabilisation.md)
 ("0.6 solo sans debug : collisions du jeu pas coupées en selle", R, ("    if player.setCollidable then player:setCollidable(on) end", "    do end"), SOLO, None),
 ("0.6 solo sans debug : collisions pas rendues après la descente", R, ("    setNoClip(player, Ride.wasNoClip)\n    gameCollisions(player, true)\n", "    setNoClip(player, Ride.wasNoClip)\n"), SOLO, None),
 ("0.6 journal de test : option ignorée", CO, ("    return o ~= nil and o.getValue ~= nil and o:getValue() == true", "    return false"), SOLO, None),
 ("0.6 journal écrit sans debug ni l'option", CO, ("    if getDebug() then return true end\n    local o", "    do return true end\n    local o"), SOLO, None),
 ("0.6 erreurs rattrapées muettes sans debug", CO, ("    print(\"[DragonBloodline] ERROR \" .. tostring(msg))", "    DBL.log(\"ERROR \" .. tostring(msg))"), SOLO, None),
 ("0.6 « % » de Kahlua : cap vers le nord en images 2D", CO, ("    return DBL.wrap(i, 8)", "    return i % 8"), LORE, None),
 ("0.6 « % » de Kahlua : heure des heures rattrapées", SV, ("DBL.wrap(hourNow - (nowH - t), 24)", "(hourNow - (nowH - t)) % 24"), LORE, None),
 ("0.6 OnZombieUpdate écouté à pied", R, ("    Ride.hookZombies(Ride.dragonId ~= nil or Ride.passengerOf ~= nil)", "    Ride.hookZombies(true)"), SOLO, None),
 ("0.6 OnZombieUpdate jamais écouté", R, ("    Ride.hookZombies(Ride.dragonId ~= nil or Ride.passengerOf ~= nil)", "    Ride.hookZombies(false)"), SOLO, None),
 ("0.6 nom forgé de centaines d'unités accepté", DR, ("    if type(s) ~= \"string\" or #s > Dragon.NAME_MAX * 2 then return nil, \"IGUI_DBL_NameBad\" end", "    if type(s) ~= \"string\" then return nil, \"IGUI_DBL_NameBad\" end"), SOLO, None),
 ("0.6 zombies enflammés jamais oubliés (multijoueur, sans petites flammes)", DR, ("    Dragon.forgetIgnited(now)\n    Dragon.ignited[z] = now", "    Dragon.ignited[z] = now"), SOLO, None),
 ("0.6 dragon disparu en vol : le cavalier tombe", R, ("            if z > gz + 0.05 or DBL.Sim.isWater(x, y) then setDown(player, x, y, gz) end\n", ""), SOLO, None),
 ("0.6 cases en l'air créées très haut (vitesse verticale d'une image)", R, ("    vz = math.max(-VZ_SQUARES_MAX, math.min(VZ_SQUARES_MAX, vz or 0))\n", ""), SOLO, None),
 ("0.6 Info pas grisée au-delà de la fiche", CA, ("    if DBL.dist2(player:getX(), player:getY(), own.x, own.y) > Care.SHEET_MAX_DIST then gray(inf, \"IGUI_DBL_TooFar\") end\n", ""), SOLO, None),
 ("0.6 manette bloquée après la fiche", CA, ("and getJoypadFocus(pn) == self then setJoypadFocus(pn, self.prevFocus) end", "and self.prevFocus ~= nil then setJoypadFocus(pn, self.prevFocus) end"), SOLO, None),
 ("0.6 moodles montrés à un personnage sans le métier", MO, ("        if self.pn ~= 0 or not DBL.isRider(p) then return nil end\n", ""), SOLO, None),
 ("0.6 serveur : sol forgé pas borné", SV, ("        return math.max(0, math.min(jump and DBL.TOP_LEVEL or DBL.MAX_ALT, claimed))", "        return claimed"), SOLO, None),
 ("0.6 « hello » répété : besoins figés", SV, ("DBL.hours() - d.needsAt > 2 / 60 then", "DBL.hours() > d.needsAt then"), MP, "u"),
 ("0.6 XP pour avoir nourri le dragon d'un autre", SV, ("if DBL.isRider(player) and Sim.isOwner(player, d) and k > 0 then", "if DBL.isRider(player) and k > 0 then"), SOLO, None),
 ("0.6 dragon retiré : description gardée (moodles figés)", NC, ("        if NC.mine and NC.mine.id == id then NC.mine = nil end\n", ""), MP, "u"),
 ("0.6.1 cases d'air sans case en dessous (taches noires au sol)", R, ("            if sq and zi >= 2 and cell:getGridSquare(sx, sy, zi - 1) == nil then\n                made = made + fillBelow(cell, sx, sy, zi)\n            end\n", ""), SOLO, None),
 ("0.6.1 colonne arrêtée à la case juste en dessous", R, ("    for z = zi - 1, 1, -1 do\n", "    for z = zi - 1, zi - 1, -1 do\n"), SOLO, None),
 ("0.7.2 « hello » envoyé pendant OnCreatePlayer (perdu dans le vrai jeu)", NC, ("    NC.helloAt = getTimestampMs()   -- dû dès le premier tick", "    DBL.toServer(\"hello\", { v = DBL.VERSION }); NC.helloTries = 1\n    NC.helloAt = getTimestampMs() + HELLO_EVERY   -- dû dès le premier tick"), MPR, "0"),
 ("0.7.2 « hello » arrêté par les états reçus pendant « Cliquez pour commencer »", NC, ("    -- (0.7.2) pas NC.heard : ces états", "    NC.heard = true -- (0.7.2) pas NC.heard : ces états"), MPR, "p"),
 ("0.8 C8 : mort du dragon pas notée", SV, ("            st.lost[d.owner] = true          -- le prochain", "            -- le prochain"), SOLO, None),
 ("0.8 C8 : dragon suivant pas marqué « remplacé »", SV, ("            st.lost[account] = nil\n            d.replaced = true\n", "            st.lost[account] = nil\n"), SOLO, None),
 ("0.8 C8 : message habituel même après la mort", SV, ("        if d.replaced then\n            -- 0.8", "        if false then\n            -- 0.8"), SOLO, None),
 ("0.8 C8 : marque jamais effacée (message à chaque appel)", SV, ("            d.replaced = nil\n            reply(player, \"call\", true, \"IGUI_DBL_NewDragon\")", "            reply(player, \"call\", true, \"IGUI_DBL_NewDragon\")"), SOLO, None),
 ("0.8 variantes du Registre jamais tirées", LO, ("    if list then return list[ZombRand(#list) + 1] or id end", "    if false then return list[ZombRand(#list) + 1] or id end"), LORE, None),
 ("0.8 imprimé retiré quand onCreate repasse", LO, ("    if type(old) == \"table\" and Lore.isOurMedia(old.id) then return end\n", ""), LORE, None),
 ("0.8 carnet de Knox sans Knox Visitor", LO, ("and Lore.modActive(Lore.KNOX_MOD) and ZombRand(2) == 0 then", "and ZombRand(2) == 0 then"), LORE, None),
 ("0.8 note BRAISE « copie unique » de retour dans les bureaux de l'armée", LL, ("        { 1,   \"ArmyBunkerLockers\" },", "        { 1,   \"ArmyBunkerLockers\" },\n        { 1,   \"ControlRoomCounter\" },"), LORE, None),
 ("0.8 mot d'ovni dans le carnet de Knox (FR)", PTF, ("une lumière est tombée, loin derrière les collines", "un ovni est tombé, loin derrière les collines"), LORE, None),
 ("0.8 dragon du Registre hors des noms du mod (FR)", PTF, ("Charbon, sorti de sa pierre en 1781", "Goudron, sorti de sa pierre en 1781"), LORE, None),
]
# ---------------------------------------------------------------- 0.9.0 « Le souffle qui cuit »
CR = "lua/shared/DragonBloodline/DBL_Crafts.lua"; FO = "lua/shared/DragonBloodline/DBL_Forage.lua"
CT = "scripts/DragonBloodline/DBL_Crafts.txt"
LS = "lua/server/DragonBloodline/DBL_LoreServer.lua"
M090 = [
 ("0.9 cokerie : 7 charbons acceptés par le serveur", SV, ('    if ok and #coal < Crafts.COKE_IN then ok, why = false, "IGUI_DBL_NoCharcoal" end', '    if false then ok, why = false, "IGUI_DBL_NoCharcoal" end'), SOLO, None),
 ("0.9 cokerie : charbons pas retirés", SV, ("    for k = 1, Crafts.COKE_IN do removeItem(player, coal[k]) end\n", ""), SOLO, None),
 ("0.9 cokerie : charbons pas retirés (MP)", SV, ("    for k = 1, Crafts.COKE_IN do removeItem(player, coal[k]) end\n", ""), MP, "v"),
 ("0.9 cokerie : option ignorée par le serveur", SV, ('    if not Crafts.cokeOn() then ok, why = false, "IGUI_DBL_CokeOff" end\n', ""), SOLO, None),
 ("0.9 cokerie : pas de charge usée", SV, ("    Dragon.useCharge(d, nowH)\n    local before = d.stamina\n    d.stamina = math.max(0, d.stamina - Dragon.BREATH_COST)\n    Needs.addHunger(d, Needs.HUNGER_BREATH)\n    Server.staminaEvents(d, before, player)\n    local hx",
                                           "    local before = d.stamina\n    d.stamina = math.max(0, d.stamina - Dragon.BREATH_COST)\n    Needs.addHunger(d, Needs.HUNGER_BREATH)\n    Server.staminaEvents(d, before, player)\n    local hx"), SOLO, None),
 ("0.9 cokerie : jet pas montré au propriétaire (MP)", SV, ("        d.x, d.y, Net.NEAR, nil)\n", "        d.x, d.y, Net.NEAR, player)\n"), MP, "v"),
 ("0.9 API : pas de signal après la cokerie", SV, ("    API.emitBreath({ kind = why,", "    local _ = ({ kind = why,"), SOLO, None),
 ("0.9 API : pas de signal après la cokerie (MP)", SV, ("    API.emitBreath({ kind = why,", "    local _ = ({ kind = why,"), MP, "v"),
 ("0.9 API.dragonOf rend le vrai dragon", SV, ("    if not d then return nil end\n    return { id = d.id, name = d.name,", "    if true then return d end\n    return { id = d.id, name = d.name,"), SOLO, None),
 ("0.9 mue : pas de délai d'un jour", CR, ("    if d.moltAt and nowH - d.moltAt < every then return false end\n", ""), SOLO, None),
 ("0.9 mue : lien ignoré", CR, ("    if bond < Crafts.MOLT_BOND or (d.health or 1) < Crafts.MOLT_HEALTH then return false end", "    if (d.health or 1) < Crafts.MOLT_HEALTH then return false end"), SOLO, None),
 ("0.9 mue : option ignorée", CR, ("    if not Crafts.moltOn() then return false end\n    if bond", "    if bond"), SOLO, None),
 ("0.9 mue : écaille pas envoyée au joueur (MP)", SV, ("        if DBL.mode() == \"server\" then\n            local okS, err = pcall(sendAddItemToContainer, inv, it)", "        if false then\n            local okS, err = pcall(sendAddItemToContainer, inv, it)"), MP, "v"),
 ("0.9 onguents : pas de délai de 2 heures", CR, ('        if info.healAt and nowH - info.healAt < Crafts.HEAL_EVERY_H then return false, "IGUI_DBL_HealTooSoon" end\n', ""), SOLO, None),
 ("0.9 onguents : dragon en forme soigné", CR, ('        if (info.health or 1) >= 0.999 then return false, "IGUI_DBL_NotHurt" end\n', ""), SOLO, None),
 ("0.9 onguents : objet pas retiré", SV, ("    if s.uses then useOnce(player, item) else removeItem(player, item) end", "    if s.uses then useOnce(player, item) end"), SOLO, None),
 ("0.9 onguents : objet pas retiré (MP)", SV, ("    if s.uses then useOnce(player, item) else removeItem(player, item) end", "    if s.uses then useOnce(player, item) end"), MP, "v"),
 ("0.9 onguents : usages pas synchronisés (Use sur le serveur)", SV, ('    if DBL.mode() == "server" and item.UseAndSync then', "    if false then"), MP, "v"),
 ("0.9 fumée : nervosité pas raccourcie", SV, ("            d.nervousUntil = nowH + (d.nervousUntil - nowH) / 2", "            d.nervousUntil = d.nervousUntil"), SOLO, None),
 ("0.9 menu Soigner pas grisé sans onguent", CA, ('    elseif #salves == 0 then gray(heal, "IGUI_DBL_NoSalve")', "    elseif false then gray(heal, \"IGUI_DBL_NoSalve\")"), SOLO, None),
 ("0.9 menu cokerie pas grisé avec 7 charbons", CA, ('    elseif #Crafts.charcoalOf(player) < Crafts.COKE_IN then gray(o, "IGUI_DBL_NoCharcoal")\n', ""), SOLO, None),
 ("0.9 sifflet : sauvage attiré en multijoueur par défaut", CR, ('    if v == Crafts.LURE_SOLO then return DBL.mode() == "sp" end', "    if v == Crafts.LURE_SOLO then return true end"), MP, "v"),
 ("0.9 sifflet : plusieurs sauvages par jour", SV, ('    if not why and st.lures[key] and nowH - st.lures[key] < Crafts.LURE_EVERY_H then why = "already today" end\n', ""), SOLO, None),
 ("0.9 sifflet : n'importe quel objet siffle", SV, ("    if not item or Crafts.fullType(item) ~= Crafts.WHISTLE then", "    if not item then"), SOLO, None),
 ("0.9 sifflet : sifflet pas donné au Dragonnier", LS, ("    if not player:getModData().DBL_whistle then Lore.giveWhistle(player, false) end\n", ""), LORE, None),
 ("0.9 saut : sans parachute sur le dos", CR, ('    if not Crafts.wearsParachute(player) then return false, "IGUI_DBL_LandFirst" end\n', ""), SOLO, None),
 ("0.9 saut : sans Knox Parachute", CR, ("    if not Crafts.jumpOn() or not Crafts.modActive(Crafts.KP_MOD) then", "    if not Crafts.jumpOn() then"), SOLO, None),
 ("0.9 saut : serveur, hauteur ignorée", SV, ('    if ok and h < Crafts.JUMP_MIN_H - 0.5 then ok, why = false, "IGUI_DBL_TooLowToJump" end\n', ""), SOLO, None),
 ("0.9 saut : serveur, n'importe qui libère la selle (MP)", SV, ('    if not d or d.state ~= "mounted" or not isRiderOf(d, player) then\n        reply(player, "jump"', '    if not d or d.state ~= "mounted" then\n        reply(player, "jump"'), MP, "v"),
 ("0.9 reposoir en ville", CR, ("        if okt and t and Crafts.TRACE_NOT_IN[t] then return false end\n", ""), SOLO, None),
 ("0.9 reposoir en ville (MP)", CR, ("        if okt and t and Crafts.TRACE_NOT_IN[t] then return false end\n", ""), MP, "v"),
 ("0.9 reposoir : écart de 40 cases ignoré", SV, ("        if nowH - (t.at or 0) < Crafts.TRACE_GAP_H and DBL.dist2(x, y, t.x, t.y) < Crafts.TRACE_GAP then return false end\n", ""), SOLO, None),
 ("0.9 reposoir laissé par un dragon qui a un propriétaire", SV, ("    if not d or not d.wild or not Crafts.tracesOn() then return false end", "    if not d or not Crafts.tracesOn() then return false end"), SOLO, None),
 ("0.9 reposoir pas branché sur le départ des sauvages", SV, ("        local ok, err = pcall(Server.leaveTrace, d)", "        local ok, err = true, nil"), SOLO, None),
 ("0.9 tertre : dragon suivant pas au lien 40", SV, ("            d.bond[account] = math.max(d.bond[account] or 0, Crafts.CAIRN_BOND)", "            d.bond[account] = d.bond[account]"), SOLO, None),
 ("0.9 tertre : tombeau jamais oublié", SV, ("        if nowH - (g.at or nowH) > Crafts.GRAVE_H then", "        if false then"), SOLO, None),
 ("0.9 tertre : jamais vérifié par le tic du serveur", SV, ("            local ok, err = pcall(Server.checkGraves)", "            local ok, err = true, nil"), SOLO, None),
 ("0.9 cueillette : la Pie aussi", FO, ('Forage.ROBES = { "R", "N", "G" }', 'Forage.ROBES = { "R", "N", "G", "P" }'), SOLO, None),
 ("0.9 cueillette sans dragon sauvage", FO, ('    return DBL.Crafts.moltOn() and (tonumber(DBL.sandbox("WildDragons", 1)) or 1) > 0', "    return DBL.Crafts.moltOn()"), SOLO, None),
 ("0.9 onguent : UseDelta 0.33 (le joueur voit un usage de moins)", CT, ("        UseDelta = 0.33333334,", "        UseDelta = 0.33,"), LORE, None),
 ("0.9 DBL.VERSION pas changé avec mod.info", CO, ('DBL.VERSION = "0.10.25"', 'DBL.VERSION = "0.10.24"'), LORE, None),
]
M += M090
# ---------------------------------------------------------------- 0.10.0 « La radio du Creux »
RA = "lua/shared/DragonBloodline/DBL_Radio.lua"; RSV = "lua/server/DragonBloodline/DBL_RadioServer.lua"
FL = "lua/shared/DragonBloodline/DBL_Films.lua"; IGF = "lua/shared/Translate/FR/IG_UI.json"
M0100 = [
 ("0.10 Earl parle encore après le jour 9", RA, ('    if day == 9 then return "last" end\n    return nil', '    if day == 9 then return "last" end\n    return "whistle"'), SOLO, None),
 ("0.10 Earl coupe une émission en cours", RSV, ("    if keys == nil or ch:getAiringBroadcast() ~= nil then return false end", "    if keys == nil then return false end"), SOLO, None),
 ("0.10 fréquence des familles avec l'option décochée", RSV, ('    if not Radio.on() then\n        log("option off', '    if false then\n        log("option off'), SOLO, None),
 ("0.10 AEBS : le même passage dit à chaque bulletin", RSV, ("    seen.told = true\n", ""), SOLO, None),
 ("0.10 AEBS : passage de plus de 2 heures dit", RSV, ("    if DBL.hours() - (tonumber(seen.h) or -1e9) > Radio.AEBS_MAX_H then return false end\n", ""), SOLO, None),
 ("0.10 AEBS : sauvage posé noté comme passage", RSV, ("    if not Radio.WILD_FLIGHT[d.state] then\n        if d.state", "    if false then\n        if d.state"), SOLO, None),
 ("0.10 AEBS : dragon de la famille noté comme passage", RSV, ("    if not d or not d.wild then return end\n    local st", "    if not d then return end\n    local st"), SOLO, None),
 ("0.10 AEBS : option ignorée", RSV, ("function RS.aebsLine(bc)\n    if not Radio.on() then return false end\n", "function RS.aebsLine(bc)\n"), SOLO, None),
 ("0.10 passage pas branché sur DBL_Server.lua", SV, ("        local ok, err = pcall(DBL.RadioServer.onChanged, d)", "        local ok, err = true, nil"), SOLO, None),
 ("0.10 passage pas branché sur DBL_Server.lua (MP)", SV, ("        local ok, err = pcall(DBL.RadioServer.onChanged, d)", "        local ok, err = true, nil"), MP, "w"),
 ("0.10 radio du serveur chez un joueur (MP)", RSV, ("if isClient() then return end\n", ""), MP, "w"),
 ("0.10 repli anglais différent de EN", RA, ('IGUI_DBL_Earl_Out = "Earl, out."', 'IGUI_DBL_Earl_Out = "Earl out."'), LORE, None),
 ("0.10 « %1 » oublié dans une ligne de l'AEBS (FR)", IGF, ("Pertes de bétail signalées, secteur %1.", "Pertes de bétail signalées."), LORE, None),
 ("0.10 cassette avec MediaCategory (le butin du jeu la remplacerait)", LT, ("        Icon = Cassette3,\n", "        Icon = Cassette3,\n        MediaCategory = Home-VHS,\n"), LORE, None),
 ("0.10 cassette : OnCreate ne pose pas ses données", FL, ("    item:setRecordedMediaData(md)\n", ""), SOLO, None),
 ("0.10 serveur dédié : nos fichiers de traduction pas lus", RA, ("            local own = Radio.own(lang)\n", "            local own = nil\n"), SOLO, None),
 ("0.10 ligne de l'AEBS mélangée : côté traduit dans une ligne anglaise", RA, ("        local z = english and Radio.ZONE_EN[zoneKey] or nil\n", "        local z = nil\n"), SOLO, None),
 ("0.10 langue que nous n'avons pas : textes du jeu repris", RA, ('    if lang ~= "EN" and Radio.LANGS[lang] then\n', '    if lang ~= "EN" then\n'), SOLO, None),
 ("0.10 fichier de traduction relu à chaque ligne", RA, ("    if Radio.OWN[lang] == nil then\n", "    if true then\n"), SOLO, None),
 ("0.10 lecture du JSON : \\n pas compris", RA, ('parts[#parts + 1] = (e == "n" and "\\n") or (e == "t" and "\\t") or e', 'parts[#parts + 1] = e'), SOLO, None),
 ("0.10 côté de la carte anglais différent du jeu", RA, ('AEBS_zone_name_c = "Central"', 'AEBS_zone_name_c = "Center"'), LORE, None),
 ("0.10 Radio.LANGS : une langue oubliée", RA, ("ES_MX = true, ", ""), LORE, None),
 ("0.10 « %1$s » du jeu pas remplacé (solo : « secteur du nord-est$s »)", RA, ('        t = t:gsub("%%1%$s", rep)', '        t = t'), SOLO, None),
 # 0.10.1 : relecture (ligne de l'AEBS redite après un repos) et essai en jeu des recettes (2026-12-06)
 ("0.10.1 AEBS : le passage redit après un repos", RSV, ("    local told = k ~= nil and st.radioTold ~= nil and st.radioTold[k] == true\n", "    local told = false\n"), SOLO, None),
 ("0.10.1 AEBS : fin du passage jamais notée", RSV, ("then seen.ended = true end", "then end"), SOLO, None),
 ("0.10.1 AEBS : un autre sauvage pris pour le même", RSV, ("st.radioTold ~= nil and st.radioTold[k] == true\n",
   "st.radioTold ~= nil and seen ~= nil and st.radioTold[\"d\" .. tostring(seen.id)] == true\n"), SOLO, None),
 ("0.10.1 recette : camomille comptée en portions", CT, ("            item 3 [Base.ChamomileDried] flags[ItemCount],", "            item 3 [Base.ChamomileDried],"), LORE, None),
 ("0.10.1 recette : jarre gardée", CT, ("            item 1 [Base.ClayJar] mode:destroy flags[IsEmpty;ItemCount],", "            item 1 [Base.ClayJar] flags[ItemCount],"), LORE, None),
 ("0.10.1 recette : jarre pleine acceptée", CT, ("mode:destroy flags[IsEmpty;ItemCount]", "mode:destroy flags[ItemCount]"), LORE, None),
 ("0.10.1 cueillette : écaille en ville", FO, ('Forage.NOT_IN = { "TownZone", "TrailerPark",', 'Forage.NOT_IN = { "TrailerPark",'), SOLO, None),
 ("0.10.1 cueillette : zones du jeu jamais retirées", FO, ("    Events.onAddForageDefs.Add(Forage.onAddForageDefs)", "    -- (pas branché)"), SOLO, None),
 ("0.10.1 cueillette : objets du jeu touchés aussi", FO, ("    for _, r in ipairs(Forage.ROBES) do\n        local def = fs.itemDefs[DBL.API.scaleType(r)]\n        if def and",
   "    for _, def in pairs(fs.itemDefs) do\n        if def and"), SOLO, None),
 # 0.10.3 : trouvé par pz-modkit 0.4.3 (en solo, isRemoteZombie() vaut true pour tous les zombies)
 ("0.10.3 zombie collé : garde « distant » aussi en solo", R, ("or (isClient() and z:isRemoteZombie()) then return false end",
   "or z:isRemoteZombie() then return false end"), SOLO, None),
 # 0.10.4 : trouvé par pz-modkit 0.5.22 (les données du joueur écrites dans son jeu restent dans son jeu ; à la
 # reconnexion, la copie du serveur revient)
 ("0.10.5 en selle : le serveur ne pose pas DBL_mounted dans sa copie (MP)", SV, ("    if md.DBL_mounted ~= m then md.DBL_mounted = m end\n",
   ""), MP, "c"),
 ("0.10.5 passager : le serveur ne pose pas DBL_passenger dans sa copie (MP)", SV, ("    if md.DBL_passenger ~= p then md.DBL_passenger = p end\n",
   ""), MP, "d"),
 ("0.10.5 l'aide renvoie toute la copie du jeu au serveur (efface ses clés)", "lua/client/DragonBloodline/DBL_Client.lua",
  ("            Ride.keepFlags(player, true)\n",
   "            player:transmitModData()\n"), MP, "z"),
 ("0.10.5 retour : effacement de « en selle » jamais envoyé au serveur", R,
  ("            Ride.keepLater = nil\n            keepFlags(player)\n", "            Ride.keepLater = nil\n"), MP, "z"),
 ("0.10.5 en selle : le jeu renvoie toute sa copie au serveur (efface les clés du serveur)", R, ("    DBL.toServer(\"flags\", { m = md.DBL_mounted, p = md.DBL_passenger, a = md.DBL_ashore == true or nil,\n        h = h or nil, s = Ride.flagsS, q = Ride.flagsQ, dx = md.DBL_dryX, dy = md.DBL_dryY })\n",
   "    player:transmitModData()\n"), MP, "c"),
 ("0.10.5 le jeu n'envoie pas « en selle » (MP)", R, ("    DBL.toServer(\"flags\", { m = md.DBL_mounted, p = md.DBL_passenger, a = md.DBL_ashore == true or nil,\n        h = h or nil, s = Ride.flagsS, q = Ride.flagsQ, dx = md.DBL_dryX, dy = md.DBL_dryY })\n",
   ""), MP, "c"),
 ("0.10.5 l'aide n'est plus notée sur le serveur (revient à chaque connexion)", SV,
  ("    if args.h == true and DBL.mode() == \"server\" then player:getModData().DBL_hinted = true end\n", ""), MP, "z"),
 # 0.10.5 : trouvé en jeu 42.23.0 (banc de pz-modkit) : la forme forcée setNoClip(v, true) n'existe plus ; montée et
 # vol levaient « expected 1 argument, got 2 » ; le no-clip est refusé à un joueur sans le rôle
 ("0.10.5 forme forcée de setNoClip remise (42.23 n'a que la forme à un argument)", R,
  ("    player:setNoClip(on)\n    if on and not", "    player:setNoClip(on, true)\n    if on and not"), SOLO, None),
 ("0.10.5 version du jeu ignorée : forme forcée aussi en 42.23", R,
  ("noClipForced = v ~= nil and v:getMajor() == 42 and v:getMinor() < 23", "noClipForced = true"), SOLO, None),
 ("0.10.5 no-clip refusé redemandé à chaque image du vol (MP)", R,
  ("        noClipRefused = true\n", ""), MP, "e"),
 # 0.10.5 : relecture (numéros en ligne redonnés à chaque connexion)
 ("0.10.5 délais anti-répétition gardés par numéro seul (un nouveau venu hérite)", SV,
  ("    if not p or p.name ~= name then\n", "    if not p then\n"), MP, "y"),
 ("0.10.5 piqué : victime reconnue au numéro seul (un nouveau venu la remplace)", SIM,
  ("DBL.netId(p) == want) and (wantName == nil or DBL.userName(p) == wantName) then\n",
   "DBL.netId(p) == want) then\n"), MP, "y"),
 ("0.10.5 saut : réponse tardive prise pour une selle reprise (réseau lent)", R,
  ("        elseif pendingIs(\"jump\") or lateIs(\"jump\") then\n", "        elseif pendingIs(\"jump\") then\n"), MP, "v"),
 ("0.10.5 demande oubliée sans trace (réponse tardive ignorée)", R,
  ("        Ride.late = Ride.pending\n", ""), MP, "v"),
 ("0.10.5 vol monté au pas plafonné à 0,25 s (serveur qui rame)", SV,
  ("                Server.mountedStep(d, realDt or dt)\n", "                Server.mountedStep(d, dt)\n"), MP, "z"),
 ("0.10.5 temps réel du tic pas transmis", SV,
  ("    Server.careStep(dt, realDt)\n", "    Server.careStep(dt)\n"), MP, "z"),
 ("0.10.5 fils aériens comptés comme des toits", CO,
  ("    if n ~= nil and string.sub(n, 1, #WIRES) == WIRES then return true end\n", ""), SOLO, None),
 ("0.10.5 têtes de lampadaires comptées comme des toits", CO,
  ("    return props ~= nil and props:has(\"streetlight\")\n", "    return false\n"), SOLO, None),
 ("0.10.5 tout objet fin ignoré, toits compris", CO,
  ("                    if not thinOverhead(objs:get(i)) then return z end\n", "                    if false then return z end\n"), SOLO, None),
 # 0.10.6 : relecture du 2026-12-18 (redémarrage pendant un piqué, appelant par son compte, sifflet d'un personnage
 # recréé, ligne de l'AEBS avec deux sauvages)
 ("0.10.6 redémarrage : piqué sans victime pas arrêté", SV, ('        if d.state == "dive" then\n            -- (0.10.6)', '        if false then\n            -- (0.10.6)'), MPR, "y"),
 ("0.10.6 piqué sans victime connue : vise le plus proche", SIM, ('    if d.state == "dive" then\n        -- la victime', '    if d.state == "dive" and want ~= nil then\n        -- la victime'), MPR, "y"),
 ("0.10.6 redémarrage : compte de l'appelant effacé", SV, ("        d.tgt, d.tgtn = nil, nil   -- (0.10.5) la victime d'un piqué\n",
   "        d.tgt, d.tgtn, d.callern = nil, nil, nil\n"), MPR, "y"),
 ("0.10.6 appelant reconnu au numéro seul", SIM, ("if (want == nil or DBL.netId(p) == want) and", "if DBL.netId(p) == want and"), MPR, "y"),
 ("0.10.6 sifflet refusé au personnage recréé sous le même nom", LS, ("    if not player:getModData().DBL_whistle then Lore.giveWhistle(player, false) end\n",
   "    if not Lore.whistleGiven(player) then Lore.giveWhistle(player, false) end\n"), LORE, None),
 ("0.10.6 AEBS : « déjà dit » du dernier passage seul", RSV, ("st.radioTold[k] == true\n", "st.radioTold[k] == true and seen ~= nil and seen.id == d.id\n"), SOLO, None),
 ("0.10.6 AEBS : passage pas dit remplacé par un passage déjà dit", RSV, ("    if told and seen ~= nil and seen.id ~= d.id and seen.told ~= true then return end\n", ""), SOLO, None),
 ("0.10.6 AEBS : départ au loin ne vide pas « déjà dit »", RSV, ("            if k and st.radioTold then st.radioTold[k] = nil end\n", ""), SOLO, None),
 ("0.10.6 AEBS : passage dit pas noté pour le sauvage", RSV, ("    if not seen.ended then markTold(seen.id) end\n", ""), SOLO, None),
 ("0.10.6 AEBS : sauvages retirés jamais oubliés", RSV, ("    for _, key in ipairs(gone) do st.radioTold[key] = nil end\n", ""), SOLO, None),
 ("0.10.6 tombeau d'un dragon mort en vol noté à l'étage du toit quitté", SV, ("    elseif not Sim.isGrounded(d, 0.05) then\n", "    elseif false then\n"), SOLO, None),
 ("0.10.6 cible pile derrière : le dragon ne fait jamais demi-tour", SIM, ("    if d.hx * nx + d.hy * ny < -0.95 then nx, ny = -d.hy, d.hx end\n", ""), SOLO, None),
 # 0.10.7 : relecture des changements de la 0.10.6 (2026-12-18)
 ("0.10.7 AEBS : sauvage noté « déjà dit » alors qu'il est au loin", RSV, ("    if not seen.ended then markTold(seen.id) end\n", "    markTold(seen.id)\n"), SOLO, None),
 ("0.10.7 AEBS : « déjà dit » d'une partie de la 0.10.5 pas repris", RSV, ("    if st.radioTold == nil and seen ~= nil and seen.id ~= nil and seen.told == true and not seen.ended then\n",
   "    if false then\n"), SOLO, None),
 # 0.10.8 : relecture du tour 4 (feu, besoins, compétence, humeurs, dessin, robes, monde ; 2026-12-18)
 ("0.10.8 réserve versée à un personnage d'un autre nom (recréé)", SK,
  ("    if e and e.who ~= who(player) then\n", "    if false then\n"), SOLO, None),
 ("0.10.8 réserve d'une partie 0.10.7 jamais versée", SK,
  ("    local n = (e and tonumber(e.n) or 0) + (old or 0)\n", "    local n = e and tonumber(e.n) or 0\n"), SOLO, None),
 ("0.10.8 réserve d'une partie 0.10.7 versée chaque seconde", SK, ("    if old then st.xpBank[account] = nil end\n", ""), SOLO, None),
 ("0.10.8 niveau de départ marqué par compte (pas pour le personnage recréé)", SK,
  ("    local md = player:getModData()\n    if md.DBL_startGiven then", "    local md = DBL.store()\n    if md.DBL_startGiven then"),
  SOLO, None),
 # 0.10.9 : relecture du tour 5 (régressions de la 0.10.8, cœur du vol ; 2026-12-18)
 ("0.10.9 réserve dans les données du personnage (écrasée par le jeu du joueur)", SK,
  [("        local st, e = kept(account)\n        local name = who(player)",
    "        local st, e = player:getModData(), player:getModData().xpKept and player:getModData().xpKept[account]\n        local name = who(player)"),
   ("    local _, e = kept(account)\n", "    local _, e = nil, player:getModData().xpKept and player:getModData().xpKept[account]\n"),
   ("    if e then st.xpKept[account] = nil end\n", "    if e then player:getModData().xpKept[account] = nil end\n")],
  MP, "k"),
 ("0.10.9 réserve gardée à la mort (OnCharacterDeath)", SK, ("    Skill.forget(character)\n", ""), SOLO, None),
 ("0.10.9 réserve gardée après une mort manquée (isDead)", SV,
  ("            Skill.forget(p)                  -- 0.10.9", "            -- 0.10.9"), SOLO, None),
 ("0.10.9 réserve de la 0.10.8 (données du personnage) lue", SK,
  ("    local n = (e and tonumber(e.n) or 0) + (old or 0)\n",
   "    local n = (e and tonumber(e.n) or 0) + (old or 0) + (tonumber(player:getModData().DBL_xpKept) or 0)\n"), SOLO, None),
 ("0.10.9 dragon épuisé remonté par le décollage auto en avançant (solo)", R,
  ("(moving or up) and not tired and not overRoof", "(moving or up) and not overRoof"), SOLO, None),
 ("0.10.9 dragon épuisé remonté par le décollage auto en avançant (multijoueur)", R,
  ("(moving or up) and not tired and not overRoof", "(moving or up) and not overRoof"), MP, "l"),
 # 0.10.10 : relecture du tour 6 (personnage renommé par un administrateur ; 2026-12-18)
 ("0.10.10 nom pas suivi chaque seconde (réserve du renommé jetée)", SV,
  ("            Skill.followName(p)              -- 0.10.10", "            -- 0.10.10"), SOLO, None),
 ("0.10.10 réserve qui ne suit pas le nouveau nom", SK,
  ("    if e and e.who == old then e.who = name end\n", ""), SOLO, None),
 ("0.10.10 listes de la lettre qui ne suivent pas le nouveau nom (appel)", SK,
  ("    if DBL.Lore and DBL.Lore.renamed then DBL.Lore.renamed(player, old, name) end\n", ""), LORE, None),
 ("0.10.10 listes de la lettre qui ne suivent pas le nouveau nom (déplacement)", LS,
  ("            if list[b] == nil then list[b] = list[a] end\n", ""), LORE, None),
 ("0.10.10 nom pas suivi avant la lettre (minute de jeu)", LS,
  ("        if not p:isDead() and DBL.Skill and DBL.Skill.followName then DBL.Skill.followName(p) end   -- 0.10.10\n", ""),
  LORE, None),
 ("0.10.10 nom noté gardé à la mort (le suivant pris pour un renommé)", SK,
  ("    if account and st.names and st.names[account] == who(player) then st.names[account] = nil end\n", ""), SOLO, None),
 ("0.10.10 nom noté gardé à la mort (lettre : sim_lore)", SK,
  ("    if account and st.names and st.names[account] == who(player) then st.names[account] = nil end\n", ""), LORE, None),
 ("0.10.10 nouveau personnage pris pour un renommé (OnNewGame)", SV,
  ("    Skill.newCharacter(player)\n", ""), SOLO, None),
 # 0.10.11 : relecture du tour 7 (la seconde qui suit un renommage ; 2026-12-18)
 ("0.10.11 XP dans la seconde après un renommage : réserve jetée", SK,
  ("        Skill.followName(player)            -- 0.10.11", "        -- 0.10.11"), SOLO, None),
 ("0.10.11 renommé puis mort dans la seconde : réserve gardée", SK,
  ("        Skill.followName(player, true)      -- 0.10.11", "        -- 0.10.11"), SOLO, None),
 ("0.10.11 réserve d'un personnage d'avant gardée à la création d'un nouveau", SK,
  ("        st.xpKept[account] = nil\n        DBL.log(string.format(\"skill XP kept for %s (%s) dropped: a new character",
   "        DBL.log(string.format(\"skill XP kept for %s (%s) dropped: a new character"), SOLO, None),
 # 0.10.12 : relecture du tour 8 (la mort d'un animal ; 2026-12-18)
 ("0.10.12 mort d'un animal prise pour celle du dragonnier (après un chargement)", SK,
  ("    if instanceof(character, \"IsoAnimal\") then return end\n", ""), LORE, None),
 ("0.10.12 mort d'un personnage non joueur prise pour un renommage", SK,
  ("    if account ~= nil and (seen == player or (seen == nil and isOnline(player))) then", "    if true then"), SOLO, None),
 ("0.10.12 personnage vu vivant pas noté (mort d'un autre IsoPlayer)", SK,
  ("    if not evenDead then lastSeen[account] = player end\n", ""), MP, "y"),   # 0.10.13 : vu par seenBy
 ("0.10.12 nouveau personnage pas noté (mort d'avant vue en retard)", SK,
  ("    lastSeen[account] = player\n    -- 0.10.11", "    -- 0.10.11"), SOLO, None),
 ("0.10.12 réserve d'une partie 0.10.7 versée au nouveau personnage", SK,
  ("        st.xpBank[account] = nil\n        DBL.log(string.format(\"skill XP kept for %s (0.10.7)",
   "        DBL.log(string.format(\"skill XP kept for %s (0.10.7)"), SOLO, None),
 ("0.10.12 cavalier cherché par son numéro seul (XP à celui qui l'a repris)", SV,
  ("    if p and isRiderOf(d, p) then return p end", "    if p then return p end"), MP, "y"),
 # 0.10.13 : relecture du tour 9 (personnage non joueur avant d'être vu ; objets des joueurs partis ; la selle)
 ("0.10.13 mort d'un personnage non joueur avant que le joueur soit vu : renommage", SK,
  ("(seen == nil and isOnline(player))", "seen == nil"), LORE, None),
 ("0.10.13 objet d'un joueur parti gardé (lastSeen)", SV,
  ("    Skill.pruneSeen()                        -- 0.10.13", "    -- 0.10.13"), MP, "y"),
 ("0.10.13 objet du dernier joueur gardé quand le serveur est vide", SV,
  ("        Skill.pruneSeen()                              -- 0.10.13", "        -- 0.10.13"), MP, "y"),
 ("0.10.13 personnage non joueur posé sur la selle", R,
  ("    if player ~= getSpecificPlayer(0) then return end\n    if Ride.dragonId then", "    if player:getPlayerNum() ~= 0 then return end\n    if Ride.dragonId then"), SOLO, None),
 ("0.10.13 mort d'un personnage non joueur prise pour celle du cavalier (OnPlayerDeath)", R,
  ("    if player ~= getSpecificPlayer(0) then return end   -- 0.10.13 : comme pin", "    if player:getPlayerNum() ~= 0 then return end"), SOLO, None),
 # 0.10.14 : relecture du tour 10 (refus arrivé en retard)
 ("0.10.14 refus arrivé après l'attente : demande gardée en retard (selle reprise prise pour le saut)", R,
  ("    if Ride.late ~= nil and Ride.late.c == c then\n        Ride.late = nil\n    elseif pendingIs(c) then",
   "    if pendingIs(c) then"), MP, "v"),
 # 0.10.25 : montée sous une voile de Knox Parachute encore ouverte
 ("0.10.25 voile ouverte : monté en selle", SIM,
  ('or underCanopy(player) then\n        return false, "IGUI_DBL_TooFar"\n    end\n    -- 0.5', 'then\n        return false, "IGUI_DBL_TooFar"\n    end\n    -- 0.5'), SOLO, None),
 ("0.10.25 voile ouverte : monté derrière", SIM,
  ('or underCanopy(player) then\n        return false, "IGUI_DBL_TooFar"\n    end\n    return true, nil', 'then\n        return false, "IGUI_DBL_TooFar"\n    end\n    return true, nil'), SOLO, None),
]
M += M0100
os.makedirs(OUT, exist_ok=True)


def bench_cmd(bench, only, root):
    if bench == SOLO:
        return ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_dbl.lua"), root]
    if bench == SOLOR:
        return ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_dbl.lua"), root, "real"]
    if bench == MPR:
        return ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_mp.lua"), root, "--real"] + (["--only", only] if only else [])
    if bench == LORE:
        return ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_lore.lua"), root]
    return ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_mp.lua"), root] + (["--only", only] if only else [])


# 0.10.23 : un banc qui ne se charge pas (là : plus de 200 variables locales dans le bloc principal) fait échouer
# chaque mutation, comptée « attrapée » : faux vert. Avant les mutations, chaque banc utilisé doit se compiler, puis
# passer sans mutation ; sinon rien n'est lancé.
for t in ("sim_dbl.lua", "sim_mp.lua", "sim_lore.lua"):
    c = subprocess.run(["/opt/homebrew/bin/luac", "-p", os.path.join(WT, "tests", t)], capture_output=True, text=True)
    if c.returncode != 0:
        sys.exit("BANC CASSÉ (ne se compile pas) : " + (c.stdout + c.stderr).strip())
used = sorted(set(b for i, (_, _, _, b, _) in enumerate(M, 1) if not ONLY or i in ONLY))
for b in used:
    r = subprocess.run(bench_cmd(b, None, os.path.join(MEDIA, "lua")), capture_output=True, text=True, cwd=WT,
                       timeout=2400)
    if r.returncode != 0:
        tail = (r.stdout + r.stderr).strip().splitlines()[-3:]
        sys.exit("BANC CASSÉ (échoue sans mutation) : " + b + " : " + " | ".join(tail))
    print("banc sans mutation : " + b + " OK", flush=True)
res = []
for i, (name, rel, change, bench, only) in enumerate(M, 1):
    if ONLY and i not in ONLY: continue
    base = os.path.join(OUT, "m%02d" % i)
    d = os.path.join(base, "media")
    if os.path.exists(base): shutil.rmtree(base)
    os.makedirs(d)
    os.symlink(os.path.join(MEDIA, "..", "mod.info"), os.path.join(base, "mod.info"))
    for e in os.listdir(MEDIA):
        if e in COPIED: shutil.copytree(os.path.join(MEDIA, e), os.path.join(d, e))
        else: os.symlink(os.path.join(MEDIA, e), os.path.join(d, e))
    p = os.path.join(d, rel)
    s = open(p, encoding="utf-8").read()
    pairs = change if isinstance(change, list) else [change]
    bad = [old for old, _ in pairs if s.count(old) != 1]
    if bad:
        res.append((i, name, "MUTATION INTROUVABLE", bad[0][:60])); print(res[-1]); continue
    for old, new in pairs: s = s.replace(old, new)
    open(p, "w", encoding="utf-8").write(s)
    root = os.path.join(d, "lua")
    cmd = bench_cmd(bench, only, root)
    r = subprocess.run(cmd, capture_output=True, text=True, cwd=WT, timeout=1200)
    outp = r.stdout + r.stderr
    why = ""
    for line in outp.splitlines():
        if "ÉCHEC" in line or "assertion" in line.lower() or ("sim_dbl.lua:" in line and "lua:" in line):
            why = line.strip(); break
    luaErr = ("erreur Lua dans le processus" in outp or "attempt to " in why or "erreur du banc" in why
              or "stub manquant" in why)
    if r.returncode == 0: status = "PAS ATTRAPÉE"
    elif luaErr: status = "ERREUR LUA"
    else: status = "attrapée"
    res.append((i, name, status, bench + (" --only " + only if only else ""), why[:170]))
    print(res[-1], flush=True)
json.dump(res, open(os.path.join(OUT, "result.json"), "w"), ensure_ascii=False, indent=1)
# 0.10.23 : une mutation introuvable (son code a changé) ne vérifie plus rien ; deux l'étaient restées sans qu'on le
# voie. Toute mutation pas « attrapée » fait finir le lanceur en échec.
bad = [r for r in res if r[2] != "attrapée"]
if bad:
    sys.exit("%d mutation(s) pas attrapée(s) sur %d" % (len(bad), len(res)))

