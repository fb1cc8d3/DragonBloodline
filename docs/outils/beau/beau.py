"""Dragon « plus beau » : versions à comparer, faites dans Blender (étude après la 0.6.2).

Usage (Python standard ; Blender 5.3 dans le PATH, ou BLENDER=<chemin>) :
    python3 -I -B docs/outils/beau/beau.py <dépôt> <travail> maillages [B C D]
    python3 -I -B docs/outils/beau/beau.py <dépôt> <travail> textures [A B C D] [--repeindre]
    python3 -I -B docs/outils/beau/beau.py <dépôt> <travail> images [actuel A B C D] [--fond <capture.png>]
    python3 -I -B docs/outils/beau/beau.py <dépôt> <travail> mesures [actuel A B C D B100 D100]
    python3 -I -B docs/outils/beau/beau.py <dépôt> <travail> mod
mod : rendus de contrôle du mod tel qu'il est (0.7 : le dragon D) : chaque robe sur sa forme, au repos et en vol,
caméra et lumière du jeu, même échelle pour les 4 ; dans <travail>/<lettre>_<forme>_<repos|vol>.png.

<travail> : dossier hors du dépôt ; un sous-dossier par version (actuel, A, B, C, D) pour les images, et
<travail>/travail/ pour les fichiers intermédiaires (maillages JSON, .blend, cartes peintes, .glb des plans).
Rien n'est écrit dans le dépôt ni dans le mod.

Versions :
  actuel  le dragon de la 0.6.1 / 0.6.2 (maillage complet, texture 1024 x 512) : la référence
  A       « Sobre » : même maillage, même squelette, mêmes UV ; texture deux fois plus fine (2048 x 1024) peinte
          par dragon_peinture.py, relief des écailles et occlusion ambiante cuits par Blender (blender_cuisson.py)
  B       « Lisse » : maillage du dragon subdivisé une fois dans Blender (Catmull-Clark, pointes des cornes et des
          griffes gardées), puis allégé de moitié (Decimate, symétrie gauche / droite) : blender_lisse.py
          --garder 0.5 ; même squelette ; texture comme A. B100 : la même subdivision sans allègement (pour mesurer)
  C       « Silhouette » : maillage retravaillé dans Blender (blender_silhouette.py : cornes plus longues, crête de
          piques sur le cou et la queue, bord des ailes festonné, fer de lance au bout de la queue) ; texture
          comme A
  D       C + B (silhouette, puis subdivision allégée de moitié) ; texture comme A. D100 : sans allègement
Les points du Lua (selle, gueule, passager) sont recalculés par make_dragon3d sur chaque maillage.
"""
import json, os, shutil, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import beau_commun as B        # noqa: E402  (lit sys.argv[1] = dépôt)

M, P = B.M, B.P
WORK = os.path.abspath(sys.argv[2])
STEP = sys.argv[3]
ARGS, OPTS = [], {}
_a = sys.argv[4:]
_i = 0
while _i < len(_a):
    if _a[_i].startswith("--"):
        if _i + 1 < len(_a) and not _a[_i + 1].startswith("--") and _a[_i] == "--fond":
            OPTS[_a[_i][2:]] = _a[_i + 1]
            _i += 2
            continue
        OPTS[_a[_i][2:]] = True
    else:
        ARGS.append(_a[_i])
    _i += 1
T = os.path.join(WORK, "travail")
os.makedirs(T, exist_ok=True)
VERSIONS = ["actuel", "A", "B", "C", "D"]
TEX_HD = (2048, 1024)
NUIT = (0.22, 0.26, 0.40)      # lumière de case de nuit (comme l'étude des robes, docs/outils/robes)


def log(*a):
    print(*a, flush=True)


# ---------------------------------------------------------------- maillages
def source_json():
    p = os.path.join(T, "source.json")
    if not os.path.exists(p):
        B.export_source(p)
    return p


def mesh_json(v):
    """Maillage retravaillé par Blender (JSON) d'une version, None = celui de bocdagla."""
    return None if v in ("actuel", "A") else os.path.join(T, f"maillage_{v}.json")


# recettes des maillages : (script Blender, maillage d'entrée, arguments en plus)
RECETTES = {
    "B": ("blender_lisse.py", "source", ["--garder", "0.5"]),      # subdivisé, puis la moitié des triangles gardée
    "C": ("blender_silhouette.py", "source", []),
    "D": ("blender_lisse.py", "C", ["--garder", "0.5"]),
    # pour les mesures seulement : la subdivision complète (pas de différence visible avec B et D, deux fois plus lourde)
    "B100": ("blender_lisse.py", "source", []),
    "D100": ("blender_lisse.py", "C", []),
}


def make_mesh(v):
    script, entree, extra = RECETTES[v]
    src = source_json() if entree == "source" else mesh_json(entree)
    if not os.path.exists(src):
        make_mesh(entree)
    B.blender(script, src, mesh_json(v), os.path.join(T, f"dragon_{v}.blend"), *extra, log=log)


_RIGS = {}


def rig(v):
    if v not in _RIGS:
        mj = mesh_json(v)
        d = B.source() if mj is None else B.dragon_from(json.load(open(mj)))
        _RIGS[v] = (d, B.rig_of(d))
    return _RIGS[v]


# ---------------------------------------------------------------- textures
def texture_path(v):
    if v == "actuel":
        return os.path.join(B.MEDIA, "textures", M.MODULE, "DBL_Dragon.png")
    return os.path.join(T, f"texture_{v}.png")


def make_texture(v):
    d, r = rig(v)
    W, H = TEX_HD
    t0 = time.time()
    alb = os.path.join(T, f"albedo_{v}.png")
    if OPTS.get("repeindre") or not os.path.exists(alb):
        B.write_rgb(alb, W, H, B.paint_maps(r, W, H, {"albedo": P.PALETTE_ROUILLE}, log=log)["albedo"])
    log(f"  {v} : peinture ({time.time() - t0:.0f} s)")
    work = os.path.join(T, f"cuisson_{v}")
    B.bake_maps(r, W, H, work, work, albedo=alb, blend=os.path.join(T, f"cuisson_{v}.blend"), log=log)
    shutil.copy(os.path.join(work, "texture.png"), texture_path(v))
    log(f"  {v} : texture cuite ({time.time() - t0:.0f} s) -> {texture_path(v)}")


# ---------------------------------------------------------------- plans (mêmes pour toutes les versions)
# vol vu de côté (cap 135 : vers le sud-ouest, flanc gauche éclairé tourné vers la caméra), posé de trois quarts
# (cap 120, comme l'étude des robes), gros plan de la tête ; jour et nuit.
PLANS = {
    "vol": {"image": "DBLF_fly_04", "cap": 135.0, "ortho": 10.0, "res": (1200, 760)},
    "repos": {"image": "DBLF_idle_00", "cap": 120.0, "ortho": 7.0, "res": (1000, 800)},
    "tete": {"image": "DBLF_idle_00", "cap": 120.0, "ortho": 3.3, "res": (800, 640)},
}


def _bbox_center(pos):
    mn = [min(p[k] for p in pos) for k in range(3)]
    mx = [max(p[k] for p in pos) for k in range(3)]
    return [(mn[k] + mx[k]) / 2 for k in range(3)]


def targets():
    """Points visés, calculés une fois sur la version actuelle : même cadrage pour toutes les versions."""
    p = os.path.join(T, "cibles.json")
    if os.path.exists(p):
        return json.load(open(p))
    d, r = rig("actuel")
    fr, _ = B.all_frames(d, r)
    by = {f.name: f for a in fr for f in fr[a]}
    out = {}
    for k, pl in PLANS.items():
        f = by[pl["image"]]
        if k == "tete":
            # tête : barycentre des sommets du crâne (os Head.001 et plus) dans l'image de repos
            hv = [i for i, n in enumerate(r.dom) if n.startswith("Head.")]
            pts = [f.pos[j] for i in hv for j in r.src_new[i]]
            c = _bbox_center(pts)
            out[k] = [c[0] + 0.3, c[1] + 0.25, c[2]]     # recentré sur le crâne, un peu plus haut (cornes longues de C et D)
        else:
            out[k] = _bbox_center(f.pos)
    out["incr"] = _bbox_center(by[INCR["image"]].pos)
    json.dump(out, open(p, "w"))
    return out


def shots_for(v, fond=None):
    d, r = rig(v)
    fr, _ = B.all_frames(d, r)
    by = {f.name: f for a in fr for f in fr[a]}
    gdir = os.path.join(T, f"glb_{v}")
    os.makedirs(gdir, exist_ok=True)
    tg = targets()
    out_dir = os.path.join(WORK, v)
    os.makedirs(out_dir, exist_ok=True)
    shots = []
    for k, pl in PLANS.items():
        g = os.path.join(gdir, pl["image"] + ".glb")
        if not os.path.exists(g):
            B.write_glb(g, by[pl["image"]], r)
        for nom, light in (("jour", (1.0, 1.0, 1.0)), ("nuit", NUIT)):
            if k == "tete" and nom == "nuit":
                continue
            shots.append({"glb": g, "texture": texture_path(v), "cap": pl["cap"], "lumiere": list(light),
                          "cible": tg[k], "ortho": pl["ortho"], "res": list(pl["res"]), "echant": 24,
                          "sortie": os.path.join(out_dir, f"{v}_{k}_{nom}.png")})
    if fond:
        g = os.path.join(gdir, INCR["image"] + ".glb")
        if not os.path.exists(g):
            B.write_glb(g, by[INCR["image"]], r)
        for nom, light in (("jour", (1.0, 1.0, 1.0)), ("nuit", NUIT)):
            shots.append({"glb": g, "texture": texture_path(v), "cap": INCR["cap"], "lumiere": list(light),
                          "cible": tg["incr"], "ortho": INCR["ortho"], "res": list(INCR["res"]), "echant": 24,
                          "sortie": os.path.join(T, f"incr_{v}_{nom}.png"),
                          "fond": {"image": fond, "boite": INCR["boite"], "place": INCR["place"],
                                   "gain": INCR["gain"], "nuit": list(light) if nom == "nuit" else None,
                                   "largeur": INCR["largeur"],
                                   "sortie": os.path.join(out_dir, f"{v}_capture_{nom}.png")}})
    return shots


# incrustation sur une image de la vidéo du joueur (IMG_5539.mov à 9 s : parking et herbe ; photo de l'écran au
# téléphone, 1080 x 1920) : recadrage au-dessus du dragon d'origine (le nôtre cache sa tête et son étiquette) ;
# échelle : 8 cases d'envergure ≈ 795 px sur cette image (le dragon d'origine), soit ≈ 99 px par case ; même image
# et même cap que la vue en vol ; gain par canal : le dragon de la photo (robe Gris de rivière, 0.6.0) est
# 1,40 / 1,42 / 1,48 fois plus clair que le rendu de la même robe (téléphone, écran)
INCR = {"image": "DBLF_fly_04", "cap": 135.0, "ortho": 10.8, "res": (1080, 530),
        "boite": [0, 170, 1080, 450], "place": [30, -25], "gain": [1.40, 1.42, 1.48], "largeur": 1080}


def make_images(vs, fond=None):
    shots = []
    for v in vs:
        shots += shots_for(v, fond)
    jp = os.path.join(T, "rendus.json")
    json.dump({"shots": shots}, open(jp, "w"), indent=1)
    B.blender("blender_rendu.py", jp, log=log)


# ---------------------------------------------------------------- rendus de contrôle du mod
MOD_PLANS = {"repos": ("DBLF_idle_00", 120.0, 8.0, (1000, 800)), "vol": ("DBLF_fly_04", 135.0, 11.0, (1200, 800))}
MOD_ROBES = [("R", "rouille", "", "DBL_Dragon"), ("N", "massif", "massif", "DBL_Dragon_N"),
             ("G", "elance", "elance", "DBL_Dragon_G"), ("P", "belier", "belier", "DBL_Dragon_P")]


def make_mod_images():
    """Chaque robe sur sa forme (fichiers du mod), au repos (cap 120) et en vol (cap 135), lumière du jour."""
    shots = []
    for letter, nom, sub, tex in MOD_ROBES:
        for plan, (image, cap, ortho, res) in MOD_PLANS.items():
            g = os.path.join(B.MEDIA, "models_X", M.MODULE, sub, image + ".glb")
            js, binc = M.read_glb(g)
            pos = M.read_accessor(js, binc, js["meshes"][0]["primitives"][0]["attributes"]["POSITION"])
            shots.append({"glb": g, "texture": os.path.join(B.MEDIA, "textures", M.MODULE, tex + ".png"), "cap": cap,
                          "lumiere": [1.0, 1.0, 1.0], "cible": _bbox_center(pos), "ortho": ortho, "res": list(res),
                          "echant": 24, "sortie": os.path.join(WORK, f"{letter}_{nom}_{plan}.png")})
    jp = os.path.join(T, "rendus_mod.json")
    json.dump({"shots": shots}, open(jp, "w"), indent=1)
    B.blender("blender_rendu.py", jp, log=log)


# ---------------------------------------------------------------- mesures
def measures(vs):
    sizes_mod = {}
    for sub in ("", "massif", "elance", "belier"):
        dd = os.path.join(B.MEDIA, "models_X", M.MODULE, sub)
        sizes_mod[sub or "base"] = sum(os.path.getsize(os.path.join(dd, f)) for f in os.listdir(dd) if f.endswith(".glb"))
    k4 = sum(sizes_mod.values()) / sizes_mod["base"]
    tex_mod = sum(os.path.getsize(os.path.join(B.MEDIA, "textures", M.MODULE, t + ".png"))
                  for _, (_, t) in B.robe_palettes().items())
    tex_r = os.path.getsize(texture_path("actuel"))
    total_mod = 0
    for root, _, files in os.walk(os.path.join(B.REPO, "mod")):
        total_mod += sum(os.path.getsize(os.path.join(root, f)) for f in files)
    rest = total_mod - sum(sizes_mod.values()) - tex_mod
    out = {}
    for v in vs:
        d, r = rig(v)
        fr, _ = B.all_frames(d, r)
        nbytes = B.frame_bytes(fr, r)
        tex = os.path.getsize(texture_path(v)) if os.path.exists(texture_path(v)) else tex_r
        models4 = nbytes * k4
        tex4 = tex * tex_mod / tex_r
        nd = r.n_dragon_faces
        out[v] = {"triangles": len(r.faces), "triangles_dragon": nd, "triangles_selle": len(r.faces) - nd,
                  "sommets": len(r.vsrc), "images": sum(len(x) for x in fr.values()),
                  "octets_59": nbytes, "octets_image": nbytes / 59, "modeles_4_formes": models4,
                  "texture": tex, "textures_4": tex4, "mod": rest + models4 + tex4,
                  "points": B.frame_points(fr)}
        log(f"  {v} : {len(r.faces)} triangles ({nd} dragon), {len(r.vsrc)} sommets, {nbytes / 59 / 1e3:.0f} Ko par "
            f"image, 4 formes {models4 / 1e6:.1f} Mo, texture {tex / 1e6:.2f} Mo, mod ≈ {out[v]['mod'] / 1e6:.1f} Mo")
    # écart des points du Lua par rapport à la version actuelle
    if "actuel" in out:
        ref = out["actuel"]["points"]
        for v in out:
            dmax = 0.0
            for name, pts in out[v]["points"].items():
                for key in ("selle", "gueule"):
                    a, b = pts[key], ref[name][key]
                    dmax = max(dmax, max(abs(a[0] - b[0]), abs(a[1] - b[1]), abs(a[2] - b[2]) * M.LEVEL))
            out[v]["ecart_points_cases"] = dmax
            log(f"  {v} : écart max des points selle / gueule = {dmax:.3f} case")
    for v in out:
        out[v].pop("points")
    p = os.path.join(T, "mesures.json")
    old = json.load(open(p)) if os.path.exists(p) else {}
    old.update(out)
    json.dump(old, open(p, "w"), indent=1)
    return out


if __name__ == "__main__":
    vs = ARGS or VERSIONS
    if STEP == "maillages":
        for v in vs:
            if v in RECETTES:
                make_mesh(v)
    elif STEP == "textures":
        for v in vs:
            if v != "actuel":
                make_texture(v)
    elif STEP == "images":
        make_images(vs, OPTS.get("fond"))
    elif STEP == "mesures":
        measures(vs)
    elif STEP == "mod":
        make_mod_images()
    else:
        sys.exit(__doc__)
