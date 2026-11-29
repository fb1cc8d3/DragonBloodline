# Mutations du mod Dragon Bloodline 0.4 : chaque règle importante (paliers, XP, endurance, charges, propriétaire,
# nid, partie 0.3, option Progression) est cassée dans une COPIE du dossier media/lua (le dépôt n'est jamais
# modifié ; les autres dossiers de media/ sont des liens) ; le banc indiqué doit échouer.
# Usage : python3 -I tests/mutations_04.py <dépôt> <dossier de sortie, hors du dépôt> [numéros…]
# Résultat : une ligne par mutation (« attrapée » + le message d'échec du banc) et <sortie>/result.json.
# Le 2026-11-29 : 33 mutations, 33 attrapées.
import os, shutil, subprocess, sys, json
WT, OUT = sys.argv[1], sys.argv[2]
ONLY = set(int(a) for a in sys.argv[3:])
MEDIA = os.path.join(WT, "mod/Contents/mods/DragonBloodline/42/media")
LUA = "lua/"
R = "client/DragonBloodline/DBL_Ride.lua"; SV = "server/DragonBloodline/DBL_Server.lua"
SIM = "shared/DragonBloodline/DBL_Sim.lua"; DR = "shared/DragonBloodline/DBL_Dragon.lua"
SK = "shared/DragonBloodline/DBL_Skill.lua"; NC = "client/DragonBloodline/DBL_NetClient.lua"
SOLO, MP = "solo", "mp"
M = [
 ("plafond d'altitude du palier ignoré chez le joueur", R, "local maxAlt = Skill.maxAlt(t)\n    local cap", "local maxAlt = nil\n    local cap", SOLO, None),
 ("serveur : altitude forgée acceptée", SV, "    if z > cap then\n        DBL.logEvery(\"ridealt\"", "    if false then\n        DBL.logEvery(\"ridealt\"", MP, "j"),
 ("serveur : vitesse forgée acceptée", SV, "    if jump > allowed then\n        local k = allowed / jump", "    if false then\n        local k = allowed / jump", MP, "j"),
 ("serveur : passager permis sans le palier 4", SIM, "return Skill.canCarry(Skill.tier(DBL.playerByNetId(d.r)))", "return true", MP, "j"),
 ("serveur : souffle permis au niveau 0", SV, "    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\"", SOLO, None),
 ("serveur : souffle permis au niveau 0 (MP)", SV, "    if not Skill.canBreathe(t) then\n        reply(player, \"breath\"", "    if false then\n        reply(player, \"breath\"", MP, "j"),
 ("serveur : pas de délai entre deux souffles", SV, "    if now - r.breathMs < cooldownMs then", "    if false then", SOLO, None),
 ("serveur : pas de délai entre deux souffles (MP)", SV, "    if now - r.breathMs < cooldownMs then", "    if false then", MP, "m"),
 ("les souffles n'usent pas de charge", SV, "    Dragon.useCharge(d, nowH)\n", "", SOLO, None),
 ("serveur : souffle sans charge accepté", SV, "    if (d.charges or 0) < 1 then", "    if false then", MP, "m"),
 ("pas de plafond de zombies par souffle", SV, "Dragon.breathMaxZombies())", "99)", SOLO, None),
 ("zombies à l'abri touchés", DR, "\n                and not Dragon.underCover(cell, z:getX(), z:getY(), z:getZ()) then", " then", SOLO, None),
 ("XP d'appel sans limite d'une heure", SV, "if d.callXpAt == nil or nowH - d.callXpAt >= Skill.XP_CALL_EVERY_H then", "if true then", MP, "k"),
 ("XP d'atterrissage aussi pour un petit saut", SV, "if rider and r.airT >= Skill.XP_LANDING_MIN_S and not r.forced then", "if rider and not r.forced then", SOLO, None),
 ("le jeu du joueur se donne de l'XP", NC, "    m.q = q\n", "    m.q = q\n    pcall(addXp, DBL.me(), DBL.Skill.perk(), 1)\n", MP, "k"),
 ("épuisé : pas d'atterrissage forcé", R, "    if tired then up, down = false, true end\n", "", SOLO, None),
 ("épuisé : pas d'atterrissage forcé (MP)", R, "    if tired then up, down = false, true end\n", "", MP, "l"),
 ("décollage permis sous 30 % chez le joueur", R, "    if not Dragon.canTakeOff(info) and not overRoof", "    if false and not overRoof", SOLO, None),
 ("serveur : décollage permis sous 30 %", SV, "    if wasDown and not Dragon.canTakeOff(d) and z", "    if false and z", MP, "l"),
 ("serveur : épuisé, il remonte", SV, "    elseif d.tired and z > math.max(d.z, roofAlt) + 0.02 then", "    elseif false then", MP, "l"),
 ("pas d'endurance consommée en vol", DR, "    d.stamina = math.max(0, (d.stamina or 1) - rate * dt)", "    d.stamina = d.stamina or 1", SOLO, None),
 ("n'importe quel dragon montable (sauvage, d'un autre)", SIM, "    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild", SOLO, None),
 ("n'importe quel dragon montable (MP)", SIM, "    if not Sim.isOwner(player, d) then\n        return false, d.wild", "    if false then\n        return false, d.wild", MP, "n"),
 ("ton dragon effacé quand il repart (0.3)", SIM, "    if d.owner ~= nil then\n        d.x, d.y = d.homeX", "    if false then\n        d.x, d.y = d.homeX", SOLO, None),
 ("ton dragon effacé quand il repart (MP)", SIM, "    if d.owner ~= nil then\n        d.x, d.y = d.homeX", "    if false then\n        d.x, d.y = d.homeX", MP, "o"),
 ("partie 0.3 : le dragon monté n'est pas donné", SV, "    if seated and seated.owner == nil then", "    if false then", SOLO, None),
 ("partie 0.3 : pas de niveau de départ", SK, "    local ok, err = pcall(addXpNoMultiplier, player, p, total)", "    local ok, err = true, nil", SOLO, None),
 ("option Progression ignorée", SK, "return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil", SOLO, None),
 ("option Progression ignorée (MP)", SK, "return DBL.sandbox(\"Progression\", true) == true and Skill.perk() ~= nil", "return Skill.perk() ~= nil", MP, "d"),
 ("nom de plus de 30 caractères accepté", DR, "if n < 1 or n > Dragon.NAME_MAX then", "if n < 1 then", SOLO, None),
 ("serveur : un autre joueur renomme ton dragon", SV, "    if not d or not Sim.isOwner(player, d) then\n        reply(player, \"name\"", "    if not d then\n        reply(player, \"name\"", MP, "n"),
 ("vrais incendies dès le niveau 2", SK, "function Skill.realFires(t) return t == nil or t >= 5 end", "function Skill.realFires(t) return true end", MP, "j"),
 ("vitesse du palier ignorée chez le joueur", R, "local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0) * Skill.speedMult(t)", "local speed = SPEED * DBL.sandbox(\"FlightSpeed\", 1.0)", SOLO, None),
]
os.makedirs(OUT, exist_ok=True)
res = []
for i, (name, rel, old, new, bench, only) in enumerate(M, 1):
    if ONLY and i not in ONLY: continue
    d = os.path.join(OUT, "m%02d" % i, "media")
    if os.path.exists(os.path.dirname(d)): shutil.rmtree(os.path.dirname(d))
    os.makedirs(d)
    for e in os.listdir(MEDIA):
        if e == "lua": shutil.copytree(os.path.join(MEDIA, "lua"), os.path.join(d, "lua"))
        else: os.symlink(os.path.join(MEDIA, e), os.path.join(d, e))
    p = os.path.join(d, "lua", rel)
    s = open(p, encoding="utf-8").read()
    n = s.count(old)
    if n != 1:
        res.append((i, name, "MUTATION INTROUVABLE (%d)" % n)); print(res[-1]); continue
    open(p, "w", encoding="utf-8").write(s.replace(old, new))
    root = os.path.join(d, "lua")
    if bench == SOLO:
        cmd = ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_dbl.lua"), root]
    else:
        cmd = ["/opt/homebrew/bin/lua", os.path.join(WT, "tests/sim_mp.lua"), root, "--only", only]
    r = subprocess.run(cmd, capture_output=True, text=True, cwd=WT, timeout=900)
    outp = r.stdout + r.stderr
    why = ""
    for line in outp.splitlines():
        if "ÉCHEC" in line or "assertion" in line.lower() or ("sim_dbl.lua:" in line and "lua:" in line):
            why = line.strip(); break
    status = "attrapée" if r.returncode != 0 else "PAS ATTRAPÉE"
    res.append((i, name, status, bench + (" --only " + only if only else ""), why[:170]))
    print(res[-1], flush=True)
json.dump(res, open(os.path.join(OUT, "result.json"), "w"), ensure_ascii=False, indent=1)
