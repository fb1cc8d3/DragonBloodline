"""Versions allégées du dragon (étude 0.6) : ce qui est commun aux scripts de ce dossier.

Importe make_dragon3d.py et docs/outils/formes_dragon.py du dépôt SANS les modifier (comme dragon_imgs.py) :
  - moins d'images : la liste M.ANIMS est remplacée le temps du calcul (mêmes poses aux mêmes instants, même
    placement : la hauteur des pieds et de la selle vient toujours des 59 images complètes) ;
  - maillage allégé : le maillage de liaison (pose de repos) de chaque forme est envoyé à Blender
    (blender_decimer.py, modificateur Decimate « Collapse », symétrie gauche/droite), relu, puis posé image par
    image avec le même squelette : toutes les images d'une forme ont la même topologie, les mêmes UV et la même
    texture. Les points du Lua (selle, gueule, passager) restent ceux du maillage complet.
Le premier argument de la ligne de commande doit être le dossier du dépôt (formes_dragon.py le lit à l'import).
"""
import json, os, subprocess, sys

REPO = os.path.abspath(sys.argv[1])
sys.path.insert(0, REPO)
sys.path.insert(0, os.path.join(REPO, "docs", "outils"))
import make_dragon3d as M      # noqa: E402
import formes_dragon as F      # noqa: E402
import dragon_peinture as P    # noqa: E402
import robes_def as RD         # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MODULE = M.MODULE
FORMES = ["base", "massif", "elance", "belier"]          # base = la forme actuelle (Rouille)
ANIMS_MOD = [(a, c, n, l) for a, c, n, l in M.ANIMS]     # 0.6 : fly 20, glide 2, takeoff 10, idle 16, attack 11
FULL = {a: n for a, _, n, _ in ANIMS_MOD}

# Réglage d'allègement retenu (essais : docs du dossier, LISEZMOI) : dragon « Collapse » à 50 % des triangles (cornes,
# griffes, yeux, gueule et peau sous la selle presque gardés) ; selle « Planar » 15° (faces presque coplanaires fondues,
# aucun sommet déplacé : la collapse abîmait les sangles et le siège).
ALLEGE = {"dragon": 0.5, "selle": {"mode": "planar", "angle": 15}}

# Les versions proposées (partie 2 de l'étude). images : nombre d'images par animation ; allege : part des
# triangles gardée par Blender (dragon, selle) ; None = maillage d'origine.
VERSIONS = {
    "actuel": {"nom": "Version actuelle (0.6)", "images": dict(FULL), "allege": None},
    "A": {"nom": "Moins d'images", "images": {"fly": 12, "glide": 2, "takeoff": 10, "idle": 8, "attack": 8},
          "allege": None},
    "B": {"nom": "Maillage allégé", "images": dict(FULL), "allege": ALLEGE},
    "C": {"nom": "Les deux", "images": {"fly": 12, "glide": 2, "takeoff": 10, "idle": 8, "attack": 8},
          "allege": ALLEGE},
    # D = B + repos et attaque à moitié d'images ; le vol (ce qu'on regarde le plus, en selle) garde ses 20 images
    "D": {"nom": "Maillage allégé, vol intact", "images": {"fly": 20, "glide": 2, "takeoff": 10, "idle": 8, "attack": 8},
          "allege": ALLEGE},
}


def anims_for(counts):
    return [(a, c, counts.get(a, n), l) for a, c, n, l in ANIMS_MOD]


class _Anims:
    """Remplace M.ANIMS le temps d'un bloc « with »."""

    def __init__(self, counts):
        self.counts = counts

    def __enter__(self):
        self.old = M.ANIMS
        M.ANIMS = anims_for(self.counts)

    def __exit__(self, *a):
        M.ANIMS = self.old


# ---------------------------------------------------------------- maillage de liaison -> Blender -> retour
# pièces fines et pointues que l'erreur quadrique raccourcit (pointe d'une corne, d'une griffe) ou qui comptent
# beaucoup pour quelques triangles (yeux, gueule) : Blender ne les simplifie presque pas ; de même pour la queue et
# pour la peau sous la selle (_near_saddle)
PROTECT = ("horn", "claw", "eye", "mouth")
PROTECT_PARTS = ("tail",)   # la queue, longue et fine, disparaissait entière (124 triangles)


SADDLE_NEAR = 0.35      # unités du modèle source (0,3 case) : la peau sous la selle et autour garde tous ses sommets


def _near_saddle(r):
    """Positions (liaison) des sommets de peau à moins de SADDLE_NEAR d'un sommet de la selle : simplifiée, la peau
    pourrait passer au travers de la selle (qui, elle, reste posée sur la peau complète)."""
    saddle_slots = set(M.SLOT[x] for x in ("leather", "strap", "steel", "blanket", "trim", "seat", "dark"))
    h = SADDLE_NEAR
    grid = {}
    for pb, _, _, _, s in r.vsrc:
        if s in saddle_slots:
            grid.setdefault(tuple(int(x // h) for x in pb), []).append(pb)
    out = set()
    for pb, _, _, _, s in r.vsrc:
        if s in saddle_slots:
            continue
        c = tuple(int(x // h) for x in pb)
        hit = False
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    for q in grid.get((c[0] + dx, c[1] + dy, c[2] + dz), ()):
                        if sum((q[i] - pb[i]) ** 2 for i in range(3)) < h * h:
                            hit = True
                            break
        if hit:
            out.add(tuple(round(x, 6) for x in pb))
    return out


def weld_parts(r):
    """Maillage de liaison d'une forme en deux pièces (dragon, selle), sommets soudés par (position, os, poids) :
    {pièce: {verts, faces, uv (par coin), slot (par face), groups (par sommet : [[os, poids]...])}}."""
    saddle_slots = set(M.SLOT[s] for s in ("leather", "strap", "steel", "blanket", "trim", "seat", "dark"))
    near = _near_saddle(r)
    out = {}
    for part in ("dragon", "selle"):
        key_id, verts, groups, faces, uvs, slots, protect = {}, [], [], [], [], [], []
        for fi, f in enumerate(r.faces):
            s = r.face_slots[fi]
            if (s in saddle_slots) != (part == "selle"):
                continue
            tri = []
            for v in f:
                pb, nb, joints, weights, _ = r.vsrc[v]
                k = (tuple(round(x, 6) for x in pb), tuple(joints), tuple(round(w, 6) for w in weights))
                if k not in key_id:
                    key_id[k] = len(verts)
                    verts.append(list(pb))
                    groups.append([[j, w] for j, w in zip(joints, weights) if w > 0])
                    protect.append(0)
                if M.SLOTS[s] in PROTECT or k[0] in near or (r.face_parts and r.face_parts[fi] in PROTECT_PARTS):
                    protect[key_id[k]] = 1
                tri.append(key_id[k])
            faces.append(tri)
            uvs.append([list(r.uv[v]) for v in f])
            slots.append(s)
        out[part] = {"verts": verts, "faces": faces, "uv": uvs, "slot": slots, "groups": groups, "protect": protect}
    return out


def blender_decimate(parts, ratios, work, tag):
    """Envoie les pièces à Blender (sans fenêtre, réglages d'usine) et relit le maillage allégé."""
    os.makedirs(work, exist_ok=True)
    src = os.path.join(work, f"{tag}_entree.json")
    dst = os.path.join(work, f"{tag}_sortie.json")
    blend = os.path.join(work, f"{tag}.blend")
    with open(src, "w") as fh:
        json.dump({"parts": parts, "ratios": ratios}, fh)
    cmd = ["blender", "-b", "--factory-startup", "-P", os.path.join(HERE, "blender_decimer.py"), "--", src, dst, blend]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0 or not os.path.exists(dst):
        sys.stderr.write(res.stdout[-3000:] + res.stderr[-3000:])
        raise RuntimeError("Blender a échoué pour " + tag)
    with open(dst) as fh:
        return json.load(fh)


def _group(part, slot):
    return M.SMOOTH_GROUP.get(slot, slot) if part == "dragon" else "selle_" + slot


class _Normals:
    """Normales du maillage complet (pose de liaison), cherchées au plus près : chaque coin du maillage allégé prend
    la normale du sommet complet le plus proche du même groupe de lissage dont la normale suit le mieux sa face.
    Le maillage allégé est ainsi éclairé comme le complet, et ses sommets ne se dédoublent qu'aux arêtes vives du
    complet (des normales recalculées sur de grandes faces créeraient plus d'arêtes vives, donc plus de sommets)."""

    H = 0.08

    def __init__(self, r0):
        nd = r0.n_dragon_faces if hasattr(r0, "n_dragon_faces") else None
        saddle_slots = set(M.SLOT[x] for x in ("leather", "strap", "steel", "blanket", "trim", "seat", "dark"))
        self.grid = {}
        for pb, nb, _, _, s in r0.vsrc:
            part = "selle" if s in saddle_slots else "dragon"
            key = (_group(part, M.SLOTS[s]),) + tuple(int(x // self.H) for x in pb)
            self.grid.setdefault(key, []).append((pb, nb))

    def get(self, part, slot, p, fn):
        g = _group(part, slot)
        c = tuple(int(x // self.H) for x in p)
        for r in (1, 2, 4, 8):
            best = None
            for dx in range(-r, r + 1):
                for dy in range(-r, r + 1):
                    for dz in range(-r, r + 1):
                        for pb, nb in self.grid.get((g, c[0] + dx, c[1] + dy, c[2] + dz), ()):
                            d2 = sum((pb[i] - p[i]) ** 2 for i in range(3)) / (self.H * self.H)
                            sc = d2 + 4.0 * (1.0 - M.dot(nb, fn))
                            if best is None or sc < best[0]:
                                best = (sc, nb)
            if best is not None:
                return best[1]
        return fn


def rebuild(dec, r0=None):
    """Maillage allégé (sortie de Blender) -> sommets du jeu comme Rig.build_mesh : un sommet par (position, UV,
    normale). Normales : prises sur le maillage complet r0 (_Normals) ; sans r0, recalculées par groupe comme
    make_dragon3d (peau 80°, os des ailes 70°, cornes 45°..., selle 50° par pièce)."""
    vsrc, uv, faces, slots = [], [], [], []
    vkey = {}
    near = _Normals(r0) if r0 is not None else None
    for part in ("dragon", "selle"):
        d = dec["parts"][part]
        PB = [tuple(p) for p in d["verts"]]
        tris = [tuple(f) for f in d["faces"]]
        sl = [M.SLOTS[s] for s in d["slot"]]
        if part == "dragon":
            grp = [M.SMOOTH_GROUP.get(s, s) for s in sl]
            cn, fns = P.corner_normals(PB, tris, grp, M.SMOOTH_DEG)
        else:
            cn, fns = P.corner_normals(PB, tris, sl, {s: 50.0 for s in set(sl)})
        if near is not None:
            cn = [tuple(near.get(part, sl[fi], PB[p], fns[fi]) for p in f) for fi, f in enumerate(tris)]
        JW = []
        for g in d["groups"]:
            best = sorted(((int(j), float(w)) for j, w in g if w > 1e-6), key=lambda t: (-t[1], t[0]))[:4]
            tot = sum(w for _, w in best) or 1.0
            JW.append((tuple(j for j, _ in best) + (0,) * (4 - len(best)),
                       tuple(w / tot for _, w in best) + (0.0,) * (4 - len(best))))
        for fi, f in enumerate(tris):
            tri = []
            for k, p in enumerate(f):
                u = tuple(d["uv"][fi][k])
                n = cn[fi][k]
                key = (part, p, tuple(round(x, 6) for x in u), tuple(round(x, 4) for x in n))
                if key not in vkey:
                    vkey[key] = len(vsrc)
                    vsrc.append((PB[p], n, JW[p][0], JW[p][1], M.SLOT[sl[fi]]))
                    uv.append(u)
                tri.append(vkey[key])
            faces.append(tuple(tri))
            slots.append(M.SLOT[sl[fi]])
    return vsrc, uv, faces, slots


class DecRig(F.ShapedRig):
    """Comme ShapedRig (même squelette, même forme), avec le maillage allégé ; la selle, la gueule et les pieds
    sont calculés sur le maillage complet (r0) : mêmes points, même placement."""

    def __init__(self, r0, vsrc, uv, faces, slots):
        self.r0 = r0
        self.d, self.S, self.saddle_bind = r0.d, r0.S, r0.saddle_bind
        self.vsrc, self.uv, self.faces, self.face_slots = vsrc, uv, faces, slots
        self.face_parts = None
        self._feet = None

    def frame(self, local):
        P0, _, saddle, mouth, W = self.r0.frame(local)
        self._feet = self.r0.feet_min(P0)
        d = self.d
        jm, jn = d.joint_mats(W), d.normal_mats(W)
        Pp, N, cache = [], [], {}
        for pb, nb, joints, weights, s in self.vsrc:
            k = (joints, weights)
            m = cache.get(k)
            if m is None:
                m = cache[k] = (M.blend(jm, joints, weights), M.blend(jn, joints, weights))
            Pp.append(M.xf(m[0], pb))
            N.append(M.norm(M.xd(m[1], nb)))
        return Pp, N, saddle, mouth, W

    def feet_min(self, P_):
        return self._feet


_REF = {}


def placement(name):
    """(Z0, décalages) de la forme calculés sur les images complètes : le placement ne dépend pas du nombre
    d'images gardées."""
    if name not in _REF:
        r0, sd = shaped(name)
        with _Anims(FULL):
            raw, _ = M.build_frames(sd, r0, only={"idle": None, "attack": None, "takeoff": [0], "fly": [0],
                                                  "glide": [0]})
        _, _REF[name] = M.normalise(r0, raw)
    return _REF[name]


def spec_tag(allege):
    """Nom court d'un réglage d'allègement, ex. « d60-s_planar8 »."""
    def one(x):
        if isinstance(x, dict):
            return x["mode"] + str(x.get("ratio", x.get("angle")))
        return str(int(round(x * 100)))
    return "d" + one(allege["dragon"]) + "-s" + one(allege["selle"])


_SHAPED = {}


def shaped(name):
    if name not in _SHAPED:
        _SHAPED[name] = F.shaped(name)
    return _SHAPED[name]


def rig_for(name, allege, work):
    """(rig à poser, rig complet, dragon) pour une forme et un réglage d'allègement (None = complet)."""
    r0, sd = shaped(name)
    if not allege:
        return r0, r0, sd
    tag = name + "_" + spec_tag(allege)
    cache = os.path.join(work, tag + "_sortie.json")
    if os.path.exists(cache):
        dec = json.load(open(cache))
    else:
        dec = blender_decimate(weld_parts(r0), allege, work, tag)
    vsrc, uv, faces, slots = rebuild(dec, None if allege.get("normales") == "recalcul" else r0)
    return DecRig(r0, vsrc, uv, faces, slots), r0, sd


def frames_for(name, counts, allege, work):
    """Images d'une forme pour une version : (images posées, images du maillage complet pour les points, infos,
    rig posé, rig complet)."""
    ref = placement(name)
    r, r0, sd = rig_for(name, allege, work)
    with _Anims(counts):
        raw, info = M.build_frames(sd, r)
        fr, _ = M.normalise(r, raw, ref=ref)
        if r is r0:
            fr0 = fr
        else:
            raw0, _ = M.build_frames(sd, r0)
            fr0, _ = M.normalise(r0, raw0, ref=ref)
    return fr, fr0, info, r, r0


def robes():
    return [(letter, tname) for letter, rid, tname in RD.ROBES_JEU]


def write_version(vkey, out, work, formes=FORMES, log=print):
    """Écrit les fichiers du mod d'une version dans out (rangés comme 42/media) ; renvoie les mesures."""
    v = VERSIONS[vkey]
    counts, allege = v["images"], v["allege"]
    meas = {"version": vkey, "nom": v["nom"], "images": counts, "allege": allege, "formes": {}}
    for name in formes:
        fr, fr0, info, r, r0 = frames_for(name, counts, allege, work)
        with _Anims(counts):
            order = [f for a, _, _, _ in M.ANIMS for f in fr[a]]
            mdir = os.path.join(out, "models_X", MODULE) if name == "base" else os.path.join(out, "models_X", MODULE, name)
            os.makedirs(mdir, exist_ok=True)
            total = 0
            for f in order:
                p = os.path.join(mdir, f.name + ".glb")
                with open(p, "wb") as fh:
                    fh.write(M.glb_bytes(f.name, f.pos, f.nrm, r.uv, r.faces))
                total += M.check_glb(p, f.pos, r.faces)
            order0 = [f for a, _, _, _ in M.ANIMS for f in fr0[a]]
            sdir = os.path.join(out, "scripts", MODULE)
            ldir = os.path.join(out, "lua", "shared", MODULE)
            if name == "base":
                M.write_text(os.path.join(sdir, "DBL_Models3D.txt"), M.model_scripts(order0, robes()))
                M.write_text(os.path.join(sdir, "DBL_Frames.txt"), M.item_scripts(order0))
                M.write_text(os.path.join(ldir, "DBL_ModelData.lua"),
                             M.model_data(fr0, info, fr0["idle"][0].saddle, robes()))
            else:
                M.write_text(os.path.join(ldir, f"DBL_ModelData_{name}.lua"), F.model_data(name, fr0, info, r0))
                M.write_text(os.path.join(sdir, f"DBL_Models3D_{name}.txt"), F.model_scripts(name, order0))
        nv = len(r.vsrc)
        meas["formes"][name] = {"images": len(order), "sommets": nv, "triangles": len(r.faces),
                                "octets_glb": total, "sommets_complet": len(r0.vsrc),
                                "triangles_complet": len(r0.faces)}
        log(f"  {vkey} {name} : {len(order)} images, {nv} sommets, {len(r.faces)} triangles, {total / 1e6:.2f} Mo")
    return meas
