"""Robes du dragon (variantes de couleurs) : peinture des textures et rendus comparables.

Outil de l'étude des robes (docs/recherche/13_robes.md). Utilise make_dragon3d.py et dragon_peinture.py de la
racine du dépôt (motifs de robes, peinture coupée en « préparer » + « peindre ») et les 12 versions de
robes_versions.py ; les modèles .glb sont ceux du mod, lus sans être modifiés. Fichiers écrits dans le dossier de
travail (chemins.py). Les 4 robes du jeu, elles, sont peintes par make_dragon3d.py (robes_def.py, racine).

  python3 -I -B robes.py <dépôt> prep                  atlas + occlusion (une fois), cache/atlas.pkl
  python3 -I -B robes.py <dépôt> paint ID [ID...]       textures/ID.png (ID de robes_versions.ROBES, ou all)
  python3 -I -B robes.py <dépôt> check                  R1 == texture du mod ?
  python3 -I -B robes.py <dépôt> mod                    textures/R1, N3, G1, P3.png = les 4 textures du mod
                                                        (depuis la 0.7, peintes par make_dragon3d.py avec la lumière
                                                        cuite dans Blender : paint ne les refait plus à l'identique)
"""
import os, pickle, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import chemins as C            # noqa: E402  (racine du dépôt dans le chemin, dossier de travail)
import make_dragon3d as M      # noqa: E402
import dragon_peinture as P    # noqa: E402
import robes_versions as RD    # noqa: E402

ROOT = C.WORK
CACHE = os.path.join(ROOT, "cache", "atlas.pkl")
TEXDIR = os.path.join(ROOT, "textures")


def mod_dir(repo):
    return os.path.join(repo, "mod", "Contents", "mods", "DragonBloodline", "42", "media")


def prep(repo):
    t0 = time.time()
    d = M.load_dragon()            # le dragon du mod (0.7 : le retravaillé)
    rig = M.Rig(d)
    print(f"rig {time.time() - t0:.1f} s ; {len(rig.vsrc)} sommets, {len(rig.faces)} faces, S = {rig.S:.4f}")
    # les UV de notre rig doivent être celles des .glb du mod (sinon une autre texture ne collerait pas)
    js, binc = M.read_glb(os.path.join(mod_dir(repo), "models_X", "DragonBloodline", "DBLF_glide_00.glb"))
    prim = js["meshes"][0]["primitives"][0]
    uv = M.read_accessor(js, binc, prim["attributes"]["TEXCOORD_0"])
    idx = [r[0] for r in M.read_accessor(js, binc, prim["indices"])]
    same = len(uv) == len(rig.uv) and all(abs(a - M.f32(b)) < 1e-6 for p, q in zip(uv, rig.uv) for a, b in zip(p, q))
    same_f = [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)] == [tuple(f) for f in rig.faces]
    print(f"UV identiques à DBLF_glide_00.glb : {same} ; faces identiques : {same_f}")
    if not (same and same_f):
        sys.exit("atlas différent de celui du mod : arrêt")
    pt = rig.paint
    pr = P.prepare_texture(pt, M.TEX_W, M.TEX_H, M.UV_PAD)
    PB = pt["PB"]
    zs = [p[2] for p in PB]
    ys = [p[1] for p in PB]
    spine = sum(P.length(P.vsub(pt["joints_bind"][b], pt["joints_bind"][a])) for a, b in zip(P.SPINE, P.SPINE[1:]))
    print(f"source : z {min(zs):.2f} .. {max(zs):.2f}, y {min(ys):.2f} .. {max(ys):.2f}, échine {spine:.2f} unités")
    with open(CACHE, "wb") as f:
        pickle.dump({"pt": pt, "prep": pr}, f, protocol=pickle.HIGHEST_PROTOCOL)
    print(f"cache écrit ({time.time() - t0:.1f} s)")


def load_cache():
    with open(CACHE, "rb") as f:     # fichier écrit par prep() ci-dessus (dossier de travail), pas une donnée externe
        return pickle.load(f)


def paint(ids):
    c = load_cache()
    if ids == ["all"]:
        ids = [k for k in RD.ORDER]
    for rid in ids:
        t0 = time.time()
        pal = RD.palette(rid)
        rgb = P.paint_texture(c["pt"], c["prep"], pal, log=lambda *a: None)
        P.write_png_rgb(os.path.join(TEXDIR, rid + ".png"), M.TEX_W, M.TEX_H, rgb)
        print(f"{rid} : {time.time() - t0:.1f} s")


def from_mod(repo):
    """Les 4 robes du jeu telles que le mod les livre, sous le nom de leur version (robes_def.ROBES_JEU)."""
    import shutil
    import robes_def
    for _, rid, tex in robes_def.ROBES_JEU:
        shutil.copyfile(os.path.join(mod_dir(repo), "textures", "DragonBloodline", tex + ".png"),
                        os.path.join(TEXDIR, rid + ".png"))
        print(f"{rid} : {tex}.png du mod")


def check(repo):
    a = M.read_png(os.path.join(TEXDIR, "R1.png"))[2]
    b = M.read_png(os.path.join(mod_dir(repo), "textures", "DragonBloodline", "DBL_Dragon.png"))[2]
    diff = sum(1 for i in range(0, len(a), 4) if a[i:i + 3] != b[i:i + 3])
    print(f"R1 contre DBL_Dragon.png du mod : {diff} pixels différents sur {len(a) // 4}")


if __name__ == "__main__":
    repo = os.path.abspath(sys.argv[1])
    cmd = sys.argv[2]
    if cmd == "prep":
        prep(repo)
    elif cmd == "paint":
        paint(sys.argv[3:])
    elif cmd == "check":
        check(repo)
    elif cmd == "mod":
        from_mod(repo)
