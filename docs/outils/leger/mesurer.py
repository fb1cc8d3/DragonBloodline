"""Mesure chaque version comme un vrai mod, et la passe aux bancs hors jeu avec les données du mod.

Usage : python3 -I -B mesurer.py <dépôt> <dossier des versions> <version> [...]
  <dossier des versions> contient v_<version> (sorties de « versions_legeres.py generer »).
Pour chaque version : copie du dossier mod/ du dépôt dans un dossier temporaire, version copiée dedans
(versions_legeres.copy_into), puis taille totale, nombre de fichiers, de .glb et de modèles préchargés (lu dans le
journal du banc solo), et les bancs « real » : tests/sim_dbl.lua <lua> real et tests/sim_mp.lua <lua> --real.
Résultat : <dossier des versions>/mesures_mod.json.
"""
import json, os, re, shutil, subprocess, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import versions_legeres as V   # noqa: E402  (lit sys.argv[1] = dépôt)

REPO = V.L.REPO
VDIR = os.path.abspath(sys.argv[2])


def tree_size(d):
    n = b = g = gb = 0
    for root, _, fs in os.walk(d):
        for f in fs:
            s = os.path.getsize(os.path.join(root, f))
            n += 1; b += s
            if f.endswith(".glb"):
                g += 1; gb += s
    return n, b, g, gb


def bench(lua_dir, tests):
    out = {}
    for name, cmd in (("solo_real", ["lua", os.path.join(tests, "sim_dbl.lua"), lua_dir, "real"]),
                      ("mp_real", ["lua", os.path.join(tests, "sim_mp.lua"), lua_dir, "--real"])):
        r = subprocess.run(cmd, cwd=os.path.dirname(tests), capture_output=True, text=True)
        txt = r.stdout + r.stderr
        ok = r.returncode == 0 and r.stdout.rstrip().endswith("OK")
        out[name] = "OK" if ok else "ÉCHEC : " + "\n".join(l for l in txt.splitlines() if "ÉCHEC" in l or "assert" in l)[-600:]
        m = re.search(r"préchargement : \d+ appels, (\d+) modèles différents", txt)
        if m:
            out["modeles_precharges"] = int(m.group(1))
    return out


def main():
    res = {}
    for v in sys.argv[3:]:
        tmp = tempfile.mkdtemp(prefix="dbl_mesure_")
        mod = os.path.join(tmp, "mod")
        shutil.copytree(os.path.join(REPO, "mod"), mod)
        media = os.path.join(mod, "Contents", "mods", "DragonBloodline", "42", "media")
        if v != "depot":
            V.copy_into(os.path.join(VDIR, "v_" + v), media)
        n, b, g, gb = tree_size(mod)
        r = {"fichiers": n, "octets": b, "glb": g, "octets_glb": gb}
        # copie des bancs : le nombre de modèles préchargés attendu en multijoueur (tests/mp/scenarios.lua, 236 en
        # 0.6) devient celui de la version, comme le ferait l'intégration
        tests = os.path.join(tmp, "tests")
        shutil.copytree(os.path.join(REPO, "tests"), tests)
        sc = os.path.join(tests, "mp", "scenarios.lua")
        txt = open(sc, encoding="utf-8").read()
        assert "opts.real and 236 or 104" in txt
        txt = txt.replace("opts.real and 236 or 104", f"opts.real and {g} or 104")
        # scénario s : « la faim n'a pas bougé » était une égalité exacte ; une minute de jeu qui tombe dans les 0,6 s
        # ajoute 0,0002 de faim (vu avec les versions A et C, dont l'horloge du banc arrive là à un autre moment) ; un
        # steak donné en retirerait 0,04 : la tolérance garde le sens du contrôle
        bad = "and dd.hunger == hu3 and"
        if bad in txt:
            txt = txt.replace(bad, "and math.abs(dd.hunger - hu3) < 0.001 and")
        open(sc, "w", encoding="utf-8").write(txt)
        r.update(bench(os.path.join(media, "lua"), tests))
        res[v] = r
        print(v, json.dumps(r, ensure_ascii=False), flush=True)
        shutil.rmtree(tmp)
    path = os.path.join(VDIR, "mesures_mod.json")
    old = json.load(open(path)) if os.path.exists(path) else {}
    old.update(res)
    with open(path, "w") as fh:
        json.dump(old, fh, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
