# Mutations du mod Dragon Bloodline 0.4 : chaque règle importante (paliers, XP, endurance, charges, propriétaire,
# nid, partie 0.3, option Progression, corrections de la relecture) est cassée dans une COPIE des dossiers
# media/lua et media/scripts (le dépôt n'est jamais modifié ; les autres dossiers de media/ sont des liens) ; le banc
# indiqué doit échouer, sur une vérification (une erreur Lua ne compte pas : « ERREUR LUA »).
# Usage : python3 -I tests/mutations_04.py <dépôt> <dossier de sortie, hors du dépôt> [numéros…]
# Résultat : une ligne par mutation (« attrapée » + le message d'échec du banc) et <sortie>/result.json.
# Le 2026-11-29 : 33 mutations, 33 attrapées ; après la relecture : voir le rapport M2.
import os, shutil, subprocess, sys, json
WT, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
ONLY = set(int(a) for a in sys.argv[3:])
MEDIA = os.path.join(WT, "mod/Contents/mods/DragonBloodline/42/media")
COPIED = ("lua", "scripts")
R = "lua/client/DragonBloodline/DBL_Ride.lua"; SV = "lua/server/DragonBloodline/DBL_Server.lua"
SIM = "lua/shared/DragonBloodline/DBL_Sim.lua"; DR = "lua/shared/DragonBloodline/DBL_Dragon.lua"
SK = "lua/shared/DragonBloodline/DBL_Skill.lua"; NC = "lua/client/DragonBloodline/DBL_NetClient.lua"
FI = "lua/client/DragonBloodline/DBL_Fire.lua"; LT = "scripts/DragonBloodline/DBL_Lore.txt"
SOLO, MP, LORE = "solo", "mp", "lore"
# (nom, fichier, [(ancien, nouveau), …] ou (ancien, nouveau), banc, scénario MP)
M = [
 ("plafond d'altitude du palier ignoré chez le joueur", R, ("local cap = math.max(ground + maxAlt + saddle, roofAlt)", "local cap = math.max(ground + 7 + saddle, roofAlt)"), SOLO, None),
 ("serveur : altitude forgée acceptée", SV, ("    if z > cap then\n        DBL.logEvery(\"ridealt\"", "    if false then\n        DBL.logEvery(\"ridealt\""), MP, "j"),
 ("serveur : vitesse forgée acceptée", SV, ("    if jump > allowed then\n        local k = allowed / jump", "    if false then\n        local k = allowed / jump"), MP, "j"),
 ("serveur : passager permis sans le palier 4", SIM, ("return Skill.canCarry(Skill.tier(DBL.playerByNetId(d.r)))", "return true"), MP, "j"),
 ("serveur : souffle permis au niveau 0", SV, ("    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\""), SOLO, None),
 ("serveur : souffle permis au niveau 0 (MP)", SV, ("    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\""), MP, "j"),
 ("serveur : pas de délai entre deux souffles", SV, ("    if now - r.breathMs < cooldownMs then", "    if false then"), SOLO, None),
 ("serveur : pas de délai entre deux souffles (MP)", SV, ("    if now - r.breathMs < cooldownMs then", "    if false then"), MP, "m"),
 ("les souffles n'usent pas de charge", SV, ("    Dragon.useCharge(d, nowH)\n", ""), SOLO, None),
 ("serveur : souffle sans charge accepté", SV, ("    if (d.charges or 0) < 1 then", "    if false then"), MP, "m"),
 ("pas de plafond de zombies par souffle", SV, ("Dragon.breathMaxZombies())", "99)"), SOLO, None),
 ("zombies à l'abri touchés", DR, ("\n                and not Dragon.underCover(cell, z:getX(), z:getY(), z:getZ()) then", " then"), SOLO, None),
 ("XP d'appel sans limite d'une heure", SV, ("if d.callXpAt == nil or nowH - d.callXpAt >= Skill.XP_CALL_EVERY_H then", "if true then"), MP, "k"),
 ("XP d'atterrissage aussi pour un petit saut", SV, ("if rider and r.airT >= Skill.XP_LANDING_MIN_S and not r.forced then", "if rider and not r.forced then"), SOLO, None),
 ("le jeu du joueur se donne de l'XP", NC, ("    m.q = q\n", "    m.q = q\n    pcall(addXp, DBL.me(), DBL.Skill.perk(), 1)\n"), MP, "k"),
 ("épuisé : pas d'atterrissage forcé", R, ("    if tired then up, down = false, true end\n", ""), SOLO, None),
 ("épuisé : pas d'atterrissage forcé (MP)", R, ("    if tired then up, down = false, true end\n", ""), MP, "l"),
 ("décollage permis sous 30 % chez le joueur", R, ("    if not Dragon.canTakeOff(info) and not overRoof", "    if false and not overRoof"), SOLO, None),
 ("serveur : décollage permis sous 30 %", SV, ("    if wasDown and not Dragon.canTakeOff(d) and z", "    if false and z"), MP, "l"),
 ("serveur : épuisé, il remonte ou reste en l'air", SV, ("        if z > down + 0.02 then\n            z = down", "        if false then\n            z = down"), MP, "l"),
 ("pas d'endurance consommée en vol", DR, ("    d.stamina = math.max(0, (d.stamina or 1) - rate * dt)", "    d.stamina = d.stamina or 1"), SOLO, None),
 ("n'importe quel dragon montable (sauvage, d'un autre)", SIM, ("    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild"), SOLO, None),
 ("n'importe quel dragon montable (MP)", SIM, ("    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild"), MP, "n"),
 ("ton dragon effacé quand il repart (0.3)", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        d.x, d.y = d.homeX", "    if false then\n        d.x, d.y = d.homeX"), SOLO, None),
 ("ton dragon effacé quand il repart (MP)", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        d.x, d.y = d.homeX", "    if false then\n        d.x, d.y = d.homeX"), MP, "o"),
 ("partie 0.3 : le dragon monté n'est pas donné", SV, ("        if seated and seated.owner == nil then", "        if false then"), SOLO, None),
 ("partie 0.3 : pas de niveau de départ", SK, ("    local ok, err = pcall(addXpNoMultiplier, player, p, total)", "    local ok, err = true, nil"), SOLO, None),
 ("option Progression ignorée", SK, ("return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil"), SOLO, None),
 ("option Progression ignorée (MP)", SK, ("return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil"), MP, "d"),
 ("nom de plus de 30 caractères accepté", DR, ("if n < 1 or n > Dragon.NAME_MAX then", "if n < 1 then"), SOLO, None),
 ("serveur : un autre joueur renomme ton dragon", SV, ("    if not d or not Sim.isOwner(player, d) then\n        reply(player, \"name\"", "    if not d then\n        reply(player, \"name\""), MP, "n"),
 ("vrais incendies dès le niveau 2", SK, ("function Skill.realFires(t) return (t or 10) >= 5 end", "function Skill.realFires(t) return true end"), MP, "j"),
 ("vitesse du palier ignorée chez le joueur", R, ("local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0) * Skill.speedMult(t)", "local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0)"), SOLO, None),
 # ---- corrections de la relecture 0.4 (R_revue_04.md)
 ("1. XP donnée hors du monde (perdue en plein vol)", SK, ("    if not Skill.inWorld(player) and account then", "    if false then"), MP, "k"),
 ("1. XP hors du monde pas gardée (solo)", SK, ("    if not Skill.inWorld(player) and account then", "    if false then"), SOLO, None),
 ("1. réserve d'XP jamais versée", SV, ("            Skill.payBank(p)\n", ""), MP, "k"),
 ("7. niveau de départ marqué donné sans l'être", SK, [("    if not Skill.inWorld(player) then return false end\n", ""), ("    if Skill.level(player) < Skill.START_LEVEL then", "    if false then")], SOLO, None),
 ("2. « away » pas envoyé à tous", SV, ("local everyone = dirty[d] and d.state == \"away\"", "local everyone = false"), MP, "o"),
 ("2. copie sans nouvelles gardée si elle est près", NC, ("if player and not seated and now - rp.seenMs > FORGET_MS then", "if player and not seated and now - rp.seenMs > FORGET_MS and DBL.dist2(rp.x, rp.y, player:getX(), player:getY()) > Net.NEAR then"), MP, "o"),
 ("3. sol annoncé par le joueur cru", SV, ("    d.ground = ground                         -- le sol calculé", "    d.ground = math.floor(Net.num(args.g) or ground) -- le sol calculé"), MP, "l"),
 ("4. épuisé, pas de descente forcée", SV, ("local down = math.max(roofAlt, ground + saddle, d.z - SINK_MIN * dt)", "local down = math.max(roofAlt, ground + saddle, d.z)"), MP, "l"),
 ("5. migration MP par le numéro en ligne", SV, ("if not o.wild and o.owner == nil and o.legacyRider ~= nil and o.legacyRider == account then", "if not o.wild and o.owner == nil and ((o.legacyRider ~= nil and o.legacyRider == account) or (o.caller ~= nil and o.caller == DBL.netId(player))) then"), MP, "p"),
 ("5. dragon de la 0.3 effacé avant le retour de son cavalier", SIM, ("    if d.owner ~= nil or d.legacyRider ~= nil then\n        d.x, d.y = d.homeX", "    if d.owner ~= nil then\n        d.x, d.y = d.homeX"), MP, "p"),
 ("6. vitesse annoncée pas bornée (regard des toits)", SV, ("    if v > vmax then u, w = u * vmax / v, w * vmax / v end\n", ""), MP, "j"),
 ("6. direction du souffle pas comparée au cap", SV, ("    if hx * d.hx + hy * d.hy < 0.5 then", "    if false then"), MP, "m"),
 ("6. vrais feux hors du cône acceptés", SV, (" and fa >= 0 and fl <= fa * 0.84 + 2 then", " then"), MP, "m"),
 ("8. charge prédite jamais rendue", R, ("    if Ride.predicted then Ride.checkPrediction() end\n", ""), MP, "m"),
 ("8. souffle ignoré sans « dst »", SV, ("DBL.dist2(d.x, d.y, x, y), reach))\n        Server.sendStats(d, true)\n", "DBL.dist2(d.x, d.y, x, y), reach))\n"), MP, "m"),
 ("9. petites flammes hors de la limite du souffle", FI, ("local ok, err = pcall(Fire.capGroundFires)", "local ok, err = true, nil"), SOLO, None),
 ("b. Progression décochée pas comme au niveau 10", SK, ("    if not Skill.on() then return 10 end", "    if not Skill.on() then return 9 end"), SOLO, None),
 ("a. Manuel I aux niveaux 1-2", LT, ("        LvlSkillTrained = 3,", "        LvlSkillTrained = 1,"), LORE, None),
]
os.makedirs(OUT, exist_ok=True)
res = []
for i, (name, rel, change, bench, only) in enumerate(M, 1):
    if ONLY and i not in ONLY: continue
    base = os.path.join(OUT, "m%02d" % i)
    d = os.path.join(base, "media")
    if os.path.exists(base): shutil.rmtree(base)
    os.makedirs(d)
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
    if bench == SOLO:
        cmd = ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_dbl.lua"), root]
    elif bench == LORE:
        cmd = ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_lore.lua"), root]
    else:
        cmd = ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_mp.lua"), root, "--only", only]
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
