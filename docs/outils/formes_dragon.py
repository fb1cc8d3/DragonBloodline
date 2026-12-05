"""Formes du dragon par robe (Dragon Bloodline) : le même dragon (bocdagla, CC BY ; depuis la 0.7 le dragon
retravaillé dans Blender, make_dragon3d.load_dragon) déformé par os et par zones, mêmes UV (les textures des robes
s'appliquent telles quelles), mêmes animations, selle refaite sur le corps.

Usage (Python standard, depuis n'importe où ; <dépôt> = dossier qui contient make_dragon3d.py) :
    python3 -I -B formes_dragon.py <dépôt> <sortie> generer [forme ...] [--textures DOSSIER] [--sans-2d]
    python3 -I -B formes_dragon.py <dépôt> <sortie> verifier
    python3 -I -B formes_dragon.py <dépôt> <sortie> controle [forme ...]
    python3 -I -B formes_dragon.py <dépôt> <sortie> rendus [--textures DOSSIER]

formes : massif (Noir de gouffre), elance (Gris de rivière), belier (Pie calcaire) ; « base » = la forme
actuelle (Rouille des collines), passée par exactement le même chemin.
--textures : dossier des textures des robes (DBL_Dragon.png, DBL_Dragon_N.png, _G, _P ; par défaut celles du mod).

Sorties (dans <sortie>, rangées comme dans le dossier 42/media du mod) :
  models_X/DragonBloodline/<forme>/DBLF_<anim>_<NN>.glb        les 59 images (mêmes noms que celles du mod)
  scripts/DragonBloodline/DBL_Models3D_<forme>.txt             59 « model » DBLF_<anim>_<NN>_<lettre> (robe)
  lua/shared/DragonBloodline/DBL_ModelData_<forme>.lua         DragonBloodline.SHAPES_DATA.<forme> (comme MODEL)
  textures/DragonBloodline/<forme>/DBL_<anim>_<i>_<dir>.png    images 2D de secours (texture de la robe)
  lua/shared/DragonBloodline/DBL_SpriteData_<forme>.lua        DragonBloodline.SHAPES_SPRITES.<forme>
  controle/<forme>.json, rendus/*.png

Comment on déforme (pourquoi ça s'anime) :
  - par os : chaque os j a une échelle (épaisseur, longueur, épaisseur) dans son propre repère (y le long de
    l'os) ; matrice de peau = W'_j · S_j · IBM_j ; la translation locale de chaque os enfant est multipliée par
    l'échelle de son parent, au repos ET dans chaque clé d'animation : le squelette s'allonge, les animations
    restent les mêmes rotations ; mêmes poids, mêmes faces : pas de trou ;
  - cornes (une grande et une collerette de 4 pointes de chaque côté), recoupées HORN_LEVELS fois pour pouvoir
    les courber : longueur, épaisseur, visée progressive, courbure en arc, spirale ; la base ne bouge pas ; les
    longueurs sont celles des cornes du modèle de bocdagla (0.4.3) : chaque corne du dragon retravaillé est
    mesurée et comparée à la même corne du modèle d'origine (horn_ratios), puis ramenée à cette longueur (chaque
    forme garde ses cornes de la 0.6) ;
  - crête : sommets du milieu du dos poussés vers l'extérieur, hors de la selle (plus utilisée depuis la 0.7 : le
    dragon retravaillé a sa crête de piques, que toutes les formes gardent) ;
  - échelle générale (cases par unité du modèle source) ;
  - selle : reconstruite par Saddle.build de make_dragon3d.py sur la peau du corps déformé (rayons), à la taille
    d'un personnage du jeu ; même nombre de sommets et de faces que la selle actuelle : chaque coin de face
    garde les UV de la selle actuelle (mêmes rectangles de l'atlas, la texture reste juste).
Le fichier source du modèle est une donnée : il est lu (JSON + tableaux de nombres), jamais exécuté."""
import json, math, os, re, sys, time

REPO = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else "."
sys.path.insert(0, REPO)
import make_dragon3d as M     # noqa: E402
import dragon_peinture as P   # noqa: E402

MODULE = M.MODULE
S2 = "LR"
G = {
    "torse": ["Body", "Body.001", "Body.002", "Chest_L", "Chest_R"],
    "poitrail": ["Body.002", "Chest_L", "Chest_R"],
    "cou": ["Body.003", "Head"],
    "crane": ["Head.001"],
    "museau": ["Head.002", "Head.Tip"],
    "machoire": ["Head.003", "Head.downTip"],
    "queue": ["Tail", "Tail.001", "Tail.002", "Tail.003", "Tail.004", "Tail.Tip"],
    "pattes_av": [f"LegFront_{s}.{k}" for s in S2 for k in ("001", "002", "003", "004", "Tip")],
    "pattes_ar": [f"LegBack_{s}.{k}" for s in S2 for k in ("001", "002", "003", "004", "Tip")],
    "epaule": [f"Body.002_{s}" for s in S2] + [f"Body.002_{s}.005" for s in S2],
    "bras": [f"Body.002_{s}.{k:03d}" for s in S2 for k in (6, 7, 10, 13, 16, 19, 20, 21, 22)],
    "doigts": [f"Body.002_{s}.{k:03d}" for s in S2 for k in (8, 9, 11, 12, 14, 15, 17, 18)],
}

# os : {groupe: (épaisseur, longueur)} ; cornes : {"grande" / "petite" (collerette) : longueur, épaisseur, visée
# (direction de la corne depuis sa base), courbe (radians au bout), vers (direction de la courbure), spirale} ;
# crete : haut (unités du modèle source), dents, de / a (portion d'échine, 0 = bout de la queue) ; echelle.
# Directions dans le repère de liaison : avant, arriere, haut, bas, exterieur, interieur.
FORMES = {
    "base": {"nom": "Forme actuelle", "robe": "R", "os": {}},
    "massif": {
        "nom": "Massif des gouffres", "robe": "N",
        "idee": "Gros et lourd : tronc très épais, cou court et épais, tête lourde à mâchoire forte, grosses "
                "cornes ouvertes comme un buffle, pattes et queue épaisses, ailes plus courtes. 12 % plus grand.",
        "echelle": 1.12,
        "os": {"torse": (1.4, 1.0), "cou": (1.35, 0.72), "crane": (1.3, 1.0), "museau": (1.25, 0.9),
               "machoire": (1.3, 0.9), "queue": (1.35, 0.85), "pattes_av": (1.38, 0.92), "pattes_ar": (1.38, 0.92),
               "bras": (1.15, 0.9), "doigts": (1.1, 0.88), "epaule": (1.2, 1.0)},
        "cornes": {"grande": dict(long=1.4, epais=1.9, vise={"exterieur": 1.0, "haut": 0.45, "arriere": 0.35},
                                  courbe=1.0, vers={"haut": 1.0, "avant": 0.3}),
                   "petite": dict(long=1.3, epais=1.4)}},
    "elance": {
        "nom": "Élancé", "robe": "G",
        "idee": "Comme un héron : très long cou fin, longue queue fine, ailes longues et étroites, tête fine au "
                "long museau, petites cornes, pattes hautes et fines.",
        "echelle": 1.0,
        "os": {"torse": (0.82, 1.0), "cou": (0.8, 1.55), "crane": (0.82, 1.0), "museau": (0.78, 1.3),
               "machoire": (0.78, 1.3), "queue": (0.8, 1.5), "pattes_av": (0.8, 1.15), "pattes_ar": (0.8, 1.15),
               "bras": (0.9, 1.25), "doigts": (0.75, 1.45)},
        "cornes": {"grande": dict(long=0.5, epais=0.8, vise={"arriere": 1.0, "haut": 0.45, "exterieur": 0.15}),
                   "petite": dict(long=0.5, epais=0.8)}},
    "belier": {
        "nom": "Vieux bélier", "robe": "P",
        "idee": "Très vieux : grandes cornes enroulées comme un bélier, collerette de pointes, corps sec, ailes "
                "larges, museau un peu long (0.7 : la crête de piques du dragon retravaillé remplace sa crête de "
                "peau, qui faisait double emploi).",
        "echelle": 1.0,
        "os": {"torse": (0.9, 1.0), "cou": (0.9, 0.95), "crane": (1.1, 1.0), "museau": (0.95, 1.15),
               "machoire": (0.95, 1.15), "queue": (0.92, 1.1), "bras": (1.0, 1.0), "doigts": (1.3, 1.05)},
        "cornes": {"grande": dict(long=1.7, epais=1.7, vise={"arriere": 1.0, "exterieur": 0.55, "haut": 0.35},
                                  courbe=3.6, vers="bas", spirale=0.3),
                   "petite": dict(long=1.8, epais=1.1)}},
}
FINALES = ["massif", "elance", "belier"]
TEXTURE_ROBE = {"R": "DBL_Dragon", "N": "DBL_Dragon_N", "G": "DBL_Dragon_G", "P": "DBL_Dragon_P"}
PASSENGER_BACK = 0.6      # cases derrière la selle (comme DBL_Ride.lua)
SADDLE_SLOTS = ("leather", "strap", "steel", "blanket", "trim", "seat", "dark")
HORN = M.SLOT["horn"]
# dragon retravaillé (0.7) : ses cornes sont déjà coupées en 3 par la subdivision (80 faces au lieu de 26) : une
# coupe en 4 suffit pour les courber (320 faces ; 416 pour les 2 coupes de la 0.6) ; leurs longueurs ont changé
# (silhouette : petites ×1.2 ; la grande, allongée puis lissée, est un peu plus courte) : les « long » des FORMES,
# pensés pour le modèle de bocdagla, sont corrigés corne par corne (horn_ratios)
HORN_LEVELS = 1
HORN_SPLIT = 4 ** HORN_LEVELS


# ---------------------------------------------------------------- dragon à os mis à l'échelle
def _diag(sx, sy, sz):
    return [sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, sz, 0, 0, 0, 0, 1]


class ShapedDragon:
    """Même interface que make_dragon3d.Dragon (pose, world, joint_mats, node...)."""

    def __init__(self, d, scales):
        self.d = d
        for k in ("nodes", "names", "parent", "rest", "pos", "nrm", "uv", "joints", "weights", "faces",
                  "skin_joints", "ibm", "jname", "wing_nodes", "anims"):
            setattr(self, k, getattr(d, k))
        self.scale = {d.node(n): s for n, s in scales.items()}
        self.jm_s, self.jm_n = [], []
        for k, j in enumerate(self.skin_joints):
            if j not in self.scale:           # os non modifié : la matrice d'origine telle quelle (mêmes octets)
                self.jm_s.append(self.ibm[k]); self.jm_n.append(self.ibm[k])
                continue
            sx, sy, sz = self.scale[j]
            self.jm_s.append(M.mat_mul(_diag(sx, sy, sz), self.ibm[k]))
            self.jm_n.append(M.mat_mul(_diag(1 / sx, 1 / sy, 1 / sz), self.ibm[k]))

    def node(self, name):
        return self.d.node(name)

    def pose(self, anim, t):
        local = self.d.pose(anim, t)
        for i in range(len(local)):
            p = self.parent.get(i)
            if p in self.scale:
                sx, sy, sz = self.scale[p]
                tt = local[i][0]
                local[i][0] = [tt[0] * sx, tt[1] * sy, tt[2] * sz]
        return local

    def world(self, local):
        return self.d.world(local)

    def joint_mats(self, W):
        return [M.mat_mul(W[j], self.jm_s[k]) for k, j in enumerate(self.skin_joints)]

    def normal_mats(self, W):
        return [M.mat_mul(W[j], self.jm_n[k]) for k, j in enumerate(self.skin_joints)]


class ShapedRig:
    """Ce que build_frames / normalise attendent d'un Rig : frame(), feet_min(), S."""

    def __init__(self, rig, sd, vsrc, faces, uv, slots, saddle_bind, S, parts=None):
        self.d, self.vsrc, self.faces, self.uv, self.face_slots = sd, vsrc, faces, uv, slots
        self.face_parts = parts
        self.saddle_bind, self.S = saddle_bind, S
        self.foot_verts, self.jaw_verts = rig.foot_verts, rig.jaw_verts

    def frame(self, local):
        d = self.d
        W = d.world(local)
        jm, jn = d.joint_mats(W), d.normal_mats(W)
        Pp, N, cache = [], [], {}
        for pb, nb, joints, weights, s in self.vsrc:
            k = (joints, weights)
            m = cache.get(k)
            if m is None:
                m = cache[k] = (M.blend(jm, joints, weights), M.blend(jn, joints, weights))
            Pp.append(M.xf(m[0], pb))
            N.append(M.norm(M.xd(m[1], nb)))
        sp, sj, sw = self.saddle_bind
        saddle = M.xf(M.blend(jm, sj, sw), sp)
        up_jaw, low_jaw, snout = W[d.node("Head.Tip")], W[d.node("Head.downTip")], W[d.node("Head.002")]
        a = (up_jaw[12], up_jaw[13], up_jaw[14])
        b = (low_jaw[12], low_jaw[13], low_jaw[14])
        h = (snout[12], snout[13], snout[14])
        fwd = M.norm(M.vsub(a, h))
        mid = M.lerp(a, b, 0.5)
        tip = max(M.dot(M.vsub(Pp[i], mid), fwd) for i in self.jaw_verts)
        return Pp, N, saddle, M.vadd(mid, M.vmul(fwd, tip + 0.05)), W

    def feet_min(self, P_):
        return min(P_[i][1] for i in self.foot_verts)


# ---------------------------------------------------------------- selle refaite sur le corps déformé
def rebuild_saddle(rig, sd, S_target):
    """Selle construite par make_dragon3d.Saddle sur la peau (pose de repos) du dragon déformé, aux dimensions
    d'un personnage du jeu (S_target = cases par unité source dans le jeu). Renvoie (sommets de la selle,
    faces, UV par face, poids du point de selle) avec les UV de la selle actuelle, coin par coin."""
    W = sd.world(sd.pose(None, 0))
    jm_rest = sd.joint_mats(W)
    rest_pos = [M.xf(M.blend(jm_rest, j, w), p) for p, j, w in zip(sd.pos, sd.joints, sd.weights)]
    keep = [p in ("torso", "neck", "wingroot", "leg") and M.SLOTS[s] not in ("claw",)
            for p, s in zip(rig.face_part, rig.face_slot)]
    sad = M.Saddle(sd, rest_pos, keep, jm_rest, S_target)
    root = W[sd.node("Body.002_L")]
    sad.build(root[14] - 0.36 * M.PZ_HUMAN / S_target)
    if len(sad.faces) != len(rig.saddle.faces) or len(sad.verts) != len(rig.saddle.verts):
        raise RuntimeError("selle : topologie différente de la selle actuelle, UV non transférables")
    sp, sw = sad.point
    joints = tuple(j for j, _ in sw) + (0,) * (4 - len(sw))
    weights = tuple(x for _, x in sw) + (0.0,) * (4 - len(sw))
    saddle_bind = (M.xf(M.inv_affine(M.blend(jm_rest, joints, weights)), sp), joints, weights)
    return sad.to_bind(), sad.faces, saddle_bind


def assemble(rig, sb, sfaces_q):
    """Sommets et faces comme Rig.build_mesh : peau du dragon telle quelle (mêmes sommets, mêmes UV), puis la
    selle (nouvelles positions, UV de la selle actuelle coin par coin, normales recalculées)."""
    nd = rig.n_dragon_faces
    base = len(rig.vsrc) - rig.n_saddle_verts
    vsrc, uv = list(rig.vsrc[:base]), list(rig.uv[:base])
    faces, slots = list(rig.faces[:nd]), list(rig.face_slots[:nd])
    # UV de chaque coin de la selle actuelle : (face, sommet de selle) -> uv
    uvc = {}
    for fi, (a, b, c, s) in enumerate(rig.saddle.faces):
        for k, sv in enumerate((a, b, c)):
            uvc[(fi, sv)] = rig.uv[rig.faces[nd + fi][k]]
    SPB = [p for p, _, _ in sb]
    sfaces = [(a, b, c) for a, b, c, s in sfaces_q]
    sslot = [M.SLOTS[s] for a, b, c, s in sfaces_q]
    snrm, _ = P.corner_normals(SPB, sfaces, sslot, {s: 50.0 for s in set(sslot)})
    vkey = {}
    for fi, f in enumerate(sfaces):
        tri = []
        for k, p in enumerate(f):
            uvn = uvc[(fi, p)]
            n = snrm[fi][k]
            key = ("s", p, tuple(round(x, 6) for x in uvn), tuple(round(x, 4) for x in n))
            if key not in vkey:
                vkey[key] = len(vsrc)
                vsrc.append((SPB[p], n, sb[p][1], sb[p][2], M.SLOT[sslot[fi]]))
                uv.append(uvn)
            tri.append(vkey[key])
        faces.append(tuple(tri))
        slots.append(M.SLOT[sslot[fi]])
    return vsrc, faces, uv, slots


# ---------------------------------------------------------------- cornes et crête (pose de liaison)
def _key(p):
    return (round(p[0], 5), round(p[1], 5), round(p[2], 5))


def subdivide_horns(vsrc, faces, uv, slots, levels=2):
    """Chaque face de corne coupée en 4, deux fois (milieux des arêtes : position, normale, poids, UV moyens)."""
    vsrc, faces, uv, slots = list(vsrc), list(faces), list(uv), list(slots)
    for _ in range(levels):
        mids, nf, ns = {}, [], []

        def mid(a, b):
            key = (min(a, b), max(a, b))
            if key not in mids:
                pa, na, ja, wa, sa = vsrc[a]
                pb, nb, jb, wb, _ = vsrc[b]
                w = {}
                for j, x in list(zip(ja, wa)) + list(zip(jb, wb)):
                    if x > 0:
                        w[j] = w.get(j, 0.0) + x / 2
                best = sorted(w.items(), key=lambda kv: (-kv[1], kv[0]))[:4]
                tot = sum(x for _, x in best)
                mids[key] = len(vsrc)
                vsrc.append((tuple((pa[i] + pb[i]) / 2 for i in range(3)), M.norm(tuple(na[i] + nb[i] for i in range(3))),
                             tuple(j for j, _ in best) + (0,) * (4 - len(best)),
                             tuple(x / tot for _, x in best) + (0.0,) * (4 - len(best)), sa))
                uv.append(((uv[a][0] + uv[b][0]) / 2, (uv[a][1] + uv[b][1]) / 2))
            return mids[key]
        for f, s in zip(faces, slots):
            if s != HORN:
                nf.append(f); ns.append(s)
                continue
            a, b, c = f
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            for t in ((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)):
                nf.append(t); ns.append(s)
        faces, slots = nf, ns
    return vsrc, faces, uv, slots


def horns(vsrc, faces, slots):
    skin = set(_key(vsrc[i][0]) for f, s in zip(faces, slots) if s != HORN for i in f)
    parent = {}

    def find(x):
        while parent.setdefault(x, x) != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    hfaces = [f for f, s in zip(faces, slots) if s == HORN]
    for f in hfaces:
        inner = [_key(vsrc[i][0]) for i in f if _key(vsrc[i][0]) not in skin]
        for k in inner[1:]:
            parent[find(k)] = find(inner[0])
    comps = {}
    for f in hfaces:
        inner = [_key(vsrc[i][0]) for i in f if _key(vsrc[i][0]) not in skin]
        if inner:
            comps.setdefault(find(inner[0]), set()).update(_key(vsrc[i][0]) for i in f)
    out = []
    for ks in comps.values():
        base = [k for k in ks if k in skin]
        root = tuple(sum(k[i] for k in base) / len(base) for i in range(3))
        tip = max(ks, key=lambda k: P.length(P.vsub(k, root)))
        axis = P.norm(P.vsub(tip, root))
        out.append(dict(keys=ks, base=set(base), root=root, axis=axis,
                        d0=max(P.dot(P.vsub(k, root), axis) for k in base), L=P.dot(P.vsub(tip, root), axis),
                        cote=1 if tip[0] > 0 else -1))
    for side in (1, -1):
        for i, h in enumerate(sorted([h for h in out if h["cote"] == side], key=lambda h: -h["L"])):
            h["type"] = "grande" if i == 0 else "petite"
    return out


def _dir(spec, cote, default):
    if not spec:
        return default
    base = {"avant": (0, 0, 1), "arriere": (0, 0, -1), "haut": (0, 1, 0), "bas": (0, -1, 0),
            "exterieur": (cote, 0, 0), "interieur": (-cote, 0, 0)}
    if isinstance(spec, str):
        spec = {spec: 1.0}
    v = (0.0, 0.0, 0.0)
    for k, w in spec.items():
        v = P.vadd(v, P.vmul(base[k], w))
    return P.norm(v)


def _rot(v, k, a):
    c, s = math.cos(a), math.sin(a)
    kv, kd = P.cross(k, v), P.dot(k, v)
    return tuple(v[i] * c + kv[i] * s + k[i] * kd * (1 - c) for i in range(3))


def _horn_ranks(hs):
    """(côté, rang) de chaque corne : rang 0 = la plus longue de son côté (longueur hors de la peau, L - d0)."""
    out = {}
    for side in (1, -1):
        for i, h in enumerate(sorted([h for h in hs if h["cote"] == side], key=lambda h: -(h["L"] - h["d0"]))):
            out[id(h)] = (side, i)
    return out


_RATIOS = {}


def horn_ratios():
    """Longueur de chaque corne du dragon de base (retravaillé) / celle de la même corne (même côté, même rang) du
    modèle de bocdagla d'origine ; {} quand la base est le modèle d'origine."""
    if "r" not in _RATIOS:
        _RATIOS["r"] = {}
        d, rig = base()
        if getattr(d, "override", None):
            def lengths(r):
                hs = horns(r.vsrc, r.faces, r.face_slots)
                rk = _horn_ranks(hs)
                return {rk[id(h)]: h["L"] - h["d0"] for h in hs}
            now, orig = lengths(rig), lengths(M.Rig(M.load_dragon(origine=True)))
            if set(now) != set(orig):
                raise RuntimeError("cornes : pas le même nombre de cornes que le modèle d'origine")
            _RATIOS["r"] = {k: now[k] / orig[k] for k in now}
    return _RATIOS["r"]


def horn_positions(vsrc, faces, slots, spec):
    new = {}
    hs = horns(vsrc, faces, slots)
    rk, ratios = _horn_ranks(hs), horn_ratios()
    for h in hs:
        c = (spec.get("cornes") or {}).get(h["type"])
        if not c:
            continue
        root, ax, d0, L, cote = h["root"], h["axis"], h["d0"], h["L"], h["cote"]
        base_pt = P.vadd(root, P.vmul(ax, d0))
        nax = _dir(c.get("vise"), cote, ax)
        ang0 = math.acos(max(-1.0, min(1.0, P.dot(ax, nax))))
        k0 = P.cross(ax, nax)
        k0 = P.norm(k0) if P.length(k0) > 1e-9 else None
        c = dict(c, long=c.get("long", 1.0) / ratios.get(rk[id(h)], 1.0))
        Ltot = max(1e-6, (L - d0) * c.get("long", 1.0))
        theta = c.get("courbe", 0.0)
        b = _dir(c.get("vers"), cote, (0.0, 1.0, 0.0))
        b = P.vsub(b, P.vmul(nax, P.dot(b, nax)))
        b = P.norm(b) if P.length(b) > 1e-6 else P.norm(P.cross(nax, (1.0, 0.0, 0.0)))
        if k0 is not None and ang0 > 1e-6:
            b = _rot(b, k0, -ang0)
            b = P.norm(P.vsub(b, P.vmul(ax, P.dot(b, ax))))
        kk = P.norm(P.cross(ax, b))
        out = (cote, 0.0, 0.0)
        for key in h["keys"]:
            if key in h["base"]:
                continue
            rel = P.vsub(key, base_pt)
            along = P.dot(rel, ax)
            if along <= 0:
                continue
            u = min(1.0, along / max(1e-6, L - d0))
            perp = P.vsub(rel, P.vmul(ax, along))
            perp = P.vmul(perp, 1.0 + (c.get("epais", 1.0) - 1.0) * P.smoothstep(0.0, 0.3, u) * (1.0 - 0.4 * u))
            s_ = along * c.get("long", 1.0)
            if abs(theta) > 1e-6:
                R = Ltot / theta
                phi = s_ / R
                C = P.vadd(P.vmul(ax, R * math.sin(phi)), P.vmul(b, R * (1 - math.cos(phi))))
                bb = P.vadd(P.vmul(ax, -math.sin(phi)), P.vmul(b, math.cos(phi)))
                pos = P.vadd(C, P.vadd(P.vmul(bb, P.dot(perp, b)), P.vmul(kk, P.dot(perp, kk))))
            else:
                pos = P.vadd(P.vmul(ax, s_), perp)
            if k0 is not None and ang0 > 1e-6:
                pos = _rot(pos, k0, ang0 * P.smoothstep(0.0, 0.35, u))
            pos = P.vadd(pos, P.vmul(out, c.get("spirale", 0.0) * Ltot * u * u))
            new[key] = P.vadd(base_pt, pos)
    return new


def crest_positions(vsrc, spec, jb):
    cr = spec.get("crete")
    if not cr:
        return {}
    pts = [jb[n] for n in P.SPINE]
    segs, s0 = [], 0.0
    for a, b in zip(pts, pts[1:]):
        L = P.length(P.vsub(b, a))
        segs.append((a, b, L, s0))
        s0 += L
    szs = [v[0][2] for v in vsrc if M.SLOTS[v[4]] in SADDLE_SLOTS]
    z0, z1 = min(szs) - 0.25, max(szs) + 0.15
    cand = []
    for p in set(_key(v[0]) for v in vsrc if M.SLOTS[v[4]] not in SADDLE_SLOTS):
        if abs(p[0]) > 1e-4:
            continue
        best = None
        for a, b, L, s in segs:
            ab = P.vsub(b, a)
            t = max(0.0, min(1.0, P.dot(P.vsub(p, a), ab) / (L * L)))
            q = P.vadd(a, P.vmul(ab, t))
            dd = P.length(P.vsub(p, q))
            if best is None or dd < best[0]:
                best = (dd, q, (s + t * L) / s0, P.vmul(ab, 1 / L))
        dd, q, u, tg = best
        outv = P.vsub(p, q)
        upv = P.norm(P.vsub((0.0, 1.0, 0.0), P.vmul(tg, tg[1])))
        if P.dot(outv, upv) <= 0.3 * dd or z0 <= p[2] <= z1 or not (cr["de"] <= u <= cr["a"]):
            continue
        cand.append((u, p, P.norm(outv)))
    cand.sort()
    new = {}
    for i, (u, p, n) in enumerate(cand):
        env = P.smoothstep(cr["de"], cr["de"] + 0.08, u) * (1 - P.smoothstep(cr["a"] - 0.08, cr["a"], u))
        h = cr["haut"] * env * ((1.0 if i % 2 == 0 else 0.25) if cr.get("dents") else 1.0)
        if h > 0:
            new[p] = P.vadd(p, P.vmul(n, h))
    return new


# ---------------------------------------------------------------- une forme complète
_BASE = {}


def base():
    if not _BASE:
        d = M.load_dragon()
        _BASE["d"], _BASE["rig"] = d, M.Rig(d)
    return _BASE["d"], _BASE["rig"]


def shaped(name):
    """(ShapedRig, dragon) d'une forme ; « base » passe par le même chemin sans aucune déformation."""
    d, rig = base()
    spec = FORMES[name]
    scales = {}
    for grp, (T, L) in spec.get("os", {}).items():
        for bone in G[grp]:
            scales[bone] = (T, L, T)
    sd = ShapedDragon(d, scales)
    S = rig.S * spec["echelle"] if "echelle" in spec else rig.S
    sb, sfaces_q, saddle_bind = rebuild_saddle(rig, sd, S)
    vsrc, faces, uv, slots = assemble(rig, sb, sfaces_q)
    parts = list(rig.paint["dpart"]) + ["selle"] * (len(faces) - rig.n_dragon_faces)
    if spec.get("cornes"):
        parts = [p for p, s_ in zip(parts, slots) for _ in range(HORN_SPLIT if s_ == HORN else 1)]
        vsrc, faces, uv, slots = subdivide_horns(vsrc, faces, uv, slots, HORN_LEVELS)
    moved = {}
    moved.update(horn_positions(vsrc, faces, slots, spec))
    moved.update(crest_positions(vsrc, spec, rig.paint["joints_bind"]))
    vsrc = [(moved.get(_key(pb), pb), nb, j, w, s) for pb, nb, j, w, s in vsrc]
    return ShapedRig(rig, sd, vsrc, faces, uv, slots, saddle_bind, S, parts), sd


def frames(name):
    r, sd = shaped(name)
    raw, info = M.build_frames(sd, r)
    fr, _ = M.normalise(r, raw)
    return fr, info, r


# ---------------------------------------------------------------- mesures sur une image
BODY = ("body", "dorsal", "belly", "mouth") + SADDLE_SLOTS


def surface_y(frame, faces, slots, x, z):
    """Plus haut point du corps et de la selle (sans ailes) à la verticale de (x, z), repère du .glb."""
    best = None
    P_ = frame.pos
    for f, s in zip(faces, slots):
        if M.SLOTS[s] not in BODY:
            continue
        A, B, C = P_[f[0]], P_[f[1]], P_[f[2]]
        if max(A[0], B[0], C[0]) < x or min(A[0], B[0], C[0]) > x or max(A[2], B[2], C[2]) < z or min(A[2], B[2], C[2]) > z:
            continue
        dd = (B[0] - A[0]) * (C[2] - A[2]) - (C[0] - A[0]) * (B[2] - A[2])
        if abs(dd) < 1e-12:
            continue
        u = ((x - A[0]) * (C[2] - A[2]) - (C[0] - A[0]) * (z - A[2])) / dd
        v = ((B[0] - A[0]) * (z - A[2]) - (x - A[0]) * (B[2] - A[2])) / dd
        if u < -1e-6 or v < -1e-6 or u + v > 1 + 1e-6:
            continue
        y = A[1] + u * (B[1] - A[1]) + v * (C[1] - A[1])
        best = y if best is None or y > best else best
    return best


def half_width(frame, faces, slots, parts, x, y):
    """Demi-largeur du tronc (peau du torse, sans selle, ailes, pattes ni cou) à l'avant x et à la hauteur y : là
    où passent les cuisses et les jambes du cavalier."""
    best = 0.0
    P_ = frame.pos
    for f, s, pa in zip(faces, slots, parts):
        if pa != "torso" or M.SLOTS[s] not in ("body", "dorsal", "belly"):
            continue
        A, B, C = P_[f[0]], P_[f[1]], P_[f[2]]
        if max(A[0], B[0], C[0]) < x or min(A[0], B[0], C[0]) > x or max(A[1], B[1], C[1]) < y or min(A[1], B[1], C[1]) > y:
            continue
        dd = (B[0] - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (B[1] - A[1])
        if abs(dd) < 1e-12:
            continue
        u = ((x - A[0]) * (C[1] - A[1]) - (C[0] - A[0]) * (y - A[1])) / dd
        v = ((B[0] - A[0]) * (y - A[1]) - (x - A[0]) * (B[1] - A[1])) / dd
        if u < -1e-6 or v < -1e-6 or u + v > 1 + 1e-6:
            continue
        zz = A[2] + u * (B[2] - A[2]) + v * (C[2] - A[2])
        best = max(best, abs(zz))
    return best


def passenger_point(frame, faces, slots):
    s = frame.saddle
    y = surface_y(frame, faces, slots, s[0] - PASSENGER_BACK, s[2])
    return (s[0] - PASSENGER_BACK, y if y is not None else s[1], s[2])


# ---------------------------------------------------------------- fichiers du jeu
def lua_pt(p):
    c = M.contract_point(p)
    return f"{{ x = {M.lua_num(c[0])}, y = {M.lua_num(c[1])}, z = {M.lua_num(c[2])} }}"


def model_data(name, fr, info, r):
    spec = FORMES[name]
    robe = spec["robe"]
    idle0 = fr["idle"][0]
    glide = fr["glide"][0]
    span = max(p[2] for p in glide.pos) - min(p[2] for p in glide.pos)
    drops = []
    L = [f"-- Fichier généré par formes_dragon.py : ne pas modifier à la main.",
         f"-- Forme « {spec['nom']} » ({name}) du dragon, pour la robe {robe} : même contrat que DragonBloodline.MODEL",
         "-- (DBL_ModelData.lua) ; points relatifs à l'origine du modèle (x avant, y gauche en cases, z en étages).",
         "-- passenger = siège du passager : PASSENGER_BACK case derrière la selle, à la hauteur du dos (ou de la",
         "-- couverture) à cet endroit. L'échelle de la forme est déjà dans les .glb et dans ces points : scale = 1.",
         "DragonBloodline = DragonBloodline or {}",
         "DragonBloodline.SHAPES_DATA = DragonBloodline.SHAPES_DATA or {}",
         f"DragonBloodline.SHAPES_DATA.{name} = {{",
         "    anims = {  -- each: fps, loop, frames = list of item full types in play order"]
    for anim, clip, n, loop in M.ANIMS:
        fps, lp = info[anim]
        names = ", ".join(f'"{MODULE}.{f.name}"' for f in fr[anim])
        L.append(f"        {anim} = {{ fps = {fps:.2f}, loop = {'true' if lp else 'false'}, frames = {{ {names} }} }},")
    L += ["    },", "    points = {"]
    for anim, clip, n, loop in M.ANIMS:
        for f in fr[anim]:
            pp = passenger_point(f, r.faces, r.face_slots)
            drops.append(f.saddle[1] - pp[1])
            L.append(f'        ["{MODULE}.{f.name}"] = {{ saddle = {lua_pt(f.saddle)}, mouth = {lua_pt(f.mouth)}, '
                     f'passenger = {lua_pt(pp)} }},')
    sfx = model_suffix(name)
    L += ["    },",
          f'    robeModels = {{ {robe} = "{sfx}" }},  -- model name = frame item name .. suffix (DBL_Models3D_{name}.txt)',
          "    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg",
          f"    wingspan = {span:.1f},        -- tiles, for the 2D ground shadow",
          f"    saddleHeightIdle = {M.lua_num(M.contract_point(idle0.saddle)[2])},  -- levels above the ground, idle pose",
          f"    passengerBack = {PASSENGER_BACK:.1f},  -- tiles behind the saddle (passenger = the per-frame point)",
          f"    passengerDrop = {sum(drops) / len(drops) / M.LEVEL:.3f},  -- levels: mean saddle z - passenger z",
          f'    shape = "{name}", scale = 1.0,',
          "}", ""]
    return "\n".join(L)


def model_suffix(name):
    """Suffixe des modèles d'une forme : « _<lettre de la robe><forme> » (ex. DBLF_fly_00_Nmassif) ; « base » :
    les noms du mod (rien pour la Rouille)."""
    robe = FORMES[name]["robe"]
    if name == "base":
        return "" if robe == "R" else "_" + robe
    return "_" + robe + name


def model_scripts(name, order):
    spec = FORMES[name]
    robe = spec["robe"]
    sfx = model_suffix(name)
    L = ["/*",
         f"    Dragon Bloodline : forme « {spec['nom']} » ({name}) de la robe {robe} (fichier généré par formes_dragon.py).",
         f"    Un modèle par image : <image>{sfx}, maillage DragonBloodline/{name}/<image>, texture de la robe. Noms",
         "    nouveaux : ce fichier s'ajoute à DBL_Models3D.txt sans rien y remplacer ; le Lua les choisit par",
         f"    SHAPES_DATA.{name}.robeModels (DBL_ModelData_{name}.lua). L'objet caché reste celui de l'image.",
         "*/",
         f"module {MODULE}", "{"]
    for f in order:
        L += [f"    model {f.name}{sfx}", "    {",
              f"        mesh = {MODULE}/{name}/{f.name},",
              f"        texture = {MODULE}/{TEXTURE_ROBE[robe]},",
              "        static = true,",
              "        scale = 1.0,",
              "        undoCoreScale = true,",
              "    }", ""]
    L += ["}", ""]
    return "\n".join(L)


def sprite_job(args):
    path, frame, faces, uvs, texpath, dirn = args
    tex = M.Texture.load(texpath)
    tris = M.scene_tris(frame, faces, None, M.Skin(tex, uvs), 45.0 * dirn)
    img, ax, ay = M.render(tris, M.SPRITE_K)
    with open(path, "wb") as fh:
        fh.write(P.png_indexed_bytes(len(img[0]), len(img), M.img_bytes(img)))
    return len(img[0]), len(img), ax, ay


def sprites(name, fr, r, out, texdir, pool):
    robe = FORMES[name]["robe"]
    tdir = os.path.join(out, "textures", MODULE, name)
    os.makedirs(tdir, exist_ok=True)
    pick = M.sprite_pick(fr)
    jobs, keys = [], []
    texpath = os.path.join(texdir, TEXTURE_ROBE[robe] + ".png")
    for anim in ("fly", "glide", "idle", "takeoff"):
        for i, f in enumerate(pick[anim], 1):
            for dd in range(8):
                fn = f"DBL_{anim}_{i}_{dd}.png"
                jobs.append((os.path.join(tdir, fn), f, r.faces, r.uv, texpath, dd))
                keys.append((anim, i, dd))
    res = pool.map(sprite_job, jobs)
    table = {a: [[None] * 8 for _ in pick[a]] for a in pick}
    for (anim, i, dd), v in zip(keys, res):
        table[anim][i - 1][dd] = v
    txt = M.sprite_data(table).replace("-- Fichier généré par make_dragon3d.py", "-- Fichier généré par formes_dragon.py")
    txt = txt.replace("Fichiers media/textures/DragonBloodline/\n", f"Fichiers media/textures/DragonBloodline/{name}/\n")
    txt = txt.replace("DragonBloodline.SPRITES = {",
                                       f"DragonBloodline.SHAPES_SPRITES = DragonBloodline.SHAPES_SPRITES or {{}}\n"
                                       f"DragonBloodline.SHAPES_SPRITES.{name} = {{\n    folder = \"{name}/\",  -- media/textures/DragonBloodline/{name}/")
    span = max(p[2] for p in fr["glide"][0].pos) - min(p[2] for p in fr["glide"][0].pos)
    txt = re.sub(r"wingspan = [0-9.]+", f"wingspan = {span:.1f}", txt)
    M.write_text(os.path.join(out, "lua", "shared", MODULE, f"DBL_SpriteData_{name}.lua"), txt)
    return len(jobs), sum(os.path.getsize(j[0]) for j in jobs)


def generate(name, out, texdir=None, with_2d=True, pool=None):
    t0 = time.time()
    fr, info, r = frames(name)
    t1 = time.time()
    mdir = os.path.join(out, "models_X", MODULE, name)
    os.makedirs(mdir, exist_ok=True)
    order = [f for anim, _, _, _ in M.ANIMS for f in fr[anim]]
    total = 0
    for f in order:
        p = os.path.join(mdir, f.name + ".glb")
        with open(p, "wb") as fh:
            fh.write(M.glb_bytes(f.name, f.pos, f.nrm, r.uv, r.faces))
        total += M.check_glb(p, f.pos, r.faces)
    M.write_text(os.path.join(out, "lua", "shared", MODULE, f"DBL_ModelData_{name}.lua"), model_data(name, fr, info, r))
    M.write_text(os.path.join(out, "scripts", MODULE, f"DBL_Models3D_{name}.txt"), model_scripts(name, order))
    t2 = time.time()
    n2d = b2d = 0
    if with_2d and pool is not None:
        n2d, b2d = sprites(name, fr, r, out, texdir, pool)
    t3 = time.time()
    # mesures
    i0 = fr["idle"][0]
    s = i0.saddle
    meas = {"forme": name, "nom": FORMES[name]["nom"], "robe": FORMES[name]["robe"], "images": len(order),
            "sommets": len(r.vsrc), "triangles": len(r.faces), "octets_glb": total,
            "secondes": {"images": round(t1 - t0, 1), "glb_et_donnees": round(t2 - t1, 1), "images_2d": round(t3 - t2, 1)},
            "images_2d": n2d, "octets_2d": b2d,
            "selle_repos_etages": round(M.contract_point(s)[2], 3),
            "envergure_cases": round(max(p[2] for p in fr["glide"][0].pos) - min(p[2] for p in fr["glide"][0].pos), 2),
            "passager": {}}
    for anim in ("idle", "fly", "glide"):
        dz = [f.saddle[1] - passenger_point(f, r.faces, r.face_slots)[1] for f in fr[anim]]
        meas["passager"][anim] = round(sum(dz) / len(dz), 3)
    os.makedirs(os.path.join(out, "mesures"), exist_ok=True)
    with open(os.path.join(out, "mesures", name + ".json"), "w") as fh:
        json.dump(meas, fh, indent=1, ensure_ascii=False)
    return meas


# ---------------------------------------------------------------- contrôle des 59 images
def _read_glb(path):
    js, binc = M.read_glb(path)
    prim = js["meshes"][0]["primitives"][0]
    pos = M.read_accessor(js, binc, prim["attributes"]["POSITION"])
    idx = [r_[0] for r_ in M.read_accessor(js, binc, prim["indices"])]
    return pos, [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)]


def _seg_tri(p, q, A, B, C):
    e1 = M.vsub(B, A); e2 = M.vsub(C, A); dv = M.vsub(q, p)
    h = M.cross(dv, e2)
    a = M.dot(e1, h)
    if abs(a) < 1e-12:
        return False
    f = 1.0 / a
    s_ = M.vsub(p, A)
    u = f * M.dot(s_, h)
    if u < 1e-6 or u > 1 - 1e-6:
        return False
    qq = M.cross(s_, e1)
    v = f * M.dot(dv, qq)
    if v < 1e-6 or u + v > 1 - 1e-6:
        return False
    t = f * M.dot(e2, qq)
    return 1e-6 < t < 1 - 1e-6


def crossings(pos, faces, cell=0.3):
    """Paires de triangles qui se coupent (voisins exclus : sommet commun, par position)."""
    from collections import defaultdict
    keys = [(round(p[0], 4), round(p[1], 4), round(p[2], 4)) for p in pos]
    grid, boxes = defaultdict(list), []
    for i, f in enumerate(faces):
        A, B, C = pos[f[0]], pos[f[1]], pos[f[2]]
        lo = [min(A[k], B[k], C[k]) for k in range(3)]
        hi = [max(A[k], B[k], C[k]) for k in range(3)]
        boxes.append((lo, hi))
        for x in range(int(math.floor(lo[0] / cell)), int(math.floor(hi[0] / cell)) + 1):
            for y in range(int(math.floor(lo[1] / cell)), int(math.floor(hi[1] / cell)) + 1):
                for z in range(int(math.floor(lo[2] / cell)), int(math.floor(hi[2] / cell)) + 1):
                    grid[(x, y, z)].append(i)
    fk = [set(keys[v] for v in f) for f in faces]
    seen, out = set(), set()
    for lst in grid.values():
        for a in range(len(lst)):
            i = lst[a]
            for b in range(a + 1, len(lst)):
                j = lst[b]
                pr = (i, j) if i < j else (j, i)
                if pr in seen:
                    continue
                seen.add(pr)
                (li, hi_), (lj, hj) = boxes[i], boxes[j]
                if any(li[k] > hj[k] or lj[k] > hi_[k] for k in range(3)) or fk[i] & fk[j]:
                    continue
                T1 = [pos[v] for v in faces[i]]; T2 = [pos[v] for v in faces[j]]
                if any(_seg_tri(T1[k], T1[(k + 1) % 3], *T2) or _seg_tri(T2[k], T2[(k + 1) % 3], *T1) for k in range(3)):
                    out.add(pr)
    return out


def part_names(rig):
    pt = rig.paint
    out = []
    for fi in range(rig.n_dragon_faces):
        s_, p = pt["dslot"][fi], pt["dpart"][fi]
        out.append("cornes" if s_ == "horn" else "ailes" if (s_ in ("membrane", "wingbone") or p == "wing") else
                   "griffes" if s_ == "claw" else {"leg": "pattes", "head": "tête", "neck": "cou", "tail": "queue"}.get(p, "corps"))
    return out + ["selle"] * (len(rig.faces) - rig.n_dragon_faces)


def check(name, out):
    """Compare les 59 images d'une forme à celles du mod : coutures (trous), triangles retournés, croisements
    nouveaux (classés par pièces, ceux qui touchent la selle à part)."""
    from collections import Counter, defaultdict
    d, rig = base()
    parts = part_names(rig)
    origin = [o for o, s_ in enumerate(rig.face_slots)
              for _ in range(HORN_SPLIT if (s_ == HORN and FORMES[name].get("cornes")) else 1)]
    nbase = len(rig.vsrc) - rig.n_saddle_verts
    mod_m = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media", "models_X", MODULE)
    res = {"forme": name, "images": 0, "couture_max": 0.0, "retournes_max": 0, "croisements_nouveaux_moy": 0.0,
           "croisements_nouveaux_max": 0, "selle_moy": 0.0, "selle_max": 0, "hors_selle_moy": 0.0, "origine_max": 0,
           "pieces": Counter()}
    tot = tot_s = tot_h = 0
    for anim, _, n, _ in M.ANIMS:
        for k in range(n):
            fn = f"DBLF_{anim}_{k:02d}.glb"
            po, fo = _read_glb(os.path.join(mod_m, fn))
            ps, fs = _read_glb(os.path.join(out, "models_X", MODULE, name, fn))
            res["images"] += 1
            groups = defaultdict(list)
            for i in range(nbase):
                groups[(round(po[i][0], 5), round(po[i][1], 5), round(po[i][2], 5))].append(i)
            for g in groups.values():
                for i in g[1:]:
                    res["couture_max"] = max(res["couture_max"], M.length(M.vsub(ps[i], ps[g[0]])))
            flips = 0
            for i, f in enumerate(fs):
                o = origin[i]
                if o < rig.n_dragon_faces and tuple(f) != tuple(fo[o]):
                    continue                      # morceau de corne recoupée
                A, B, C = (po[v] for v in fo[o]); A2, B2, C2 = (ps[v] for v in f)
                n1 = M.cross(M.vsub(B, A), M.vsub(C, A)); n2 = M.cross(M.vsub(B2, A2), M.vsub(C2, A2))
                l1, l2 = M.length(n1), M.length(n2)
                if l1 > 1e-9 and l2 > 1e-9 and M.dot(n1, n2) / (l1 * l2) < -0.2:
                    flips += 1
            res["retournes_max"] = max(res["retournes_max"], flips)
            io = crossings(po, fo)
            newp = set()
            for i, j in crossings(ps, fs):
                oi, oj = origin[i], origin[j]
                pr = (min(oi, oj), max(oi, oj))
                if oi != oj and pr not in io:
                    newp.add(pr)
            ns = sum(1 for i, j in newp if parts[i] == "selle" or parts[j] == "selle")
            res["origine_max"] = max(res["origine_max"], len(io))
            res["croisements_nouveaux_max"] = max(res["croisements_nouveaux_max"], len(newp))
            res["selle_max"] = max(res["selle_max"], ns)
            tot += len(newp); tot_s += ns; tot_h += len(newp) - ns
            for i, j in newp:
                res["pieces"][" / ".join(sorted((parts[i], parts[j])))] += 1
    nimg = res["images"]
    res["croisements_nouveaux_moy"] = round(tot / nimg, 1)
    res["selle_moy"] = round(tot_s / nimg, 1)
    res["hors_selle_moy"] = round(tot_h / nimg, 1)
    res["couture_max"] = round(res["couture_max"], 6)
    res["pieces"] = dict(res["pieces"].most_common(8))
    os.makedirs(os.path.join(out, "controle"), exist_ok=True)
    with open(os.path.join(out, "controle", name + ".json"), "w") as fh:
        json.dump(res, fh, indent=1, ensure_ascii=False)
    return res


def _check_job(args):
    return check(*args)


# ---------------------------------------------------------------- rendus (README) et cavalier assis
LUM_EXPO = 1.25      # comme docs/outils/dragon_imgs.py : lumière du jeu de jour, un peu plus exposée


def _shift(fr_, d):
    return M.Frame(fr_.anim, fr_.index, fr_.name, [M.vadd(p, d) for p in fr_.pos], fr_.nrm, M.vadd(fr_.saddle, d),
                   M.vadd(fr_.mouth, d))


def _mean_saddle(lst):
    return tuple(sum(f.saddle[i] for f in lst) / len(lst) for i in range(3))


def mannequin(S, half):
    """Cavalier assis très simplifié (pavés gris) en repère .glb autour de la selle S : bassin en S, buste, tête,
    cuisses vers l'avant et les côtés, jambes qui pendent ; écart des genoux « half » (fixe : l'animation du jeu
    ne s'adapte pas à la largeur du dragon)."""
    def box(c, hx, hy, hz):
        x, y, z = c
        v = [(x + sx * hx, y + sy * hy, z + sz * hz) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
        q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        tris = []
        for a, b, c_, e in q:
            tris += [(v[a], v[b], v[c_]), (v[a], v[c_], v[e])]
        return tris

    def limb(p0, p1, r):
        mid = tuple((p0[i] + p1[i]) / 2 for i in range(3))
        hl = M.length(M.vsub(p1, p0)) / 2
        d_ = M.norm(M.vsub(p1, p0))
        # pavé aligné sur le segment : on prend ses 8 coins à la main
        up = (0.0, 1.0, 0.0) if abs(d_[1]) < 0.9 else (1.0, 0.0, 0.0)
        s1 = M.norm(M.cross(d_, up)); s2 = M.cross(d_, s1)
        v = [M.vadd(mid, M.vadd(M.vmul(d_, a * hl), M.vadd(M.vmul(s1, b * r), M.vmul(s2, c_ * r))))
             for a in (-1, 1) for b in (-1, 1) for c_ in (-1, 1)]
        q = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        tris = []
        for a, b, c2, e in q:
            tris += [(v[a], v[b], v[c2]), (v[a], v[c2], v[e])]
        return tris
    x, y, z = S
    t = box((x + 0.02, y + 0.3, z), 0.1, 0.28, 0.16) + box((x + 0.04, y + 0.68, z), 0.09, 0.1, 0.08)
    for side in (1, -1):
        hip = (x, y + 0.02, z + side * 0.1)
        knee = (x + 0.30, y - 0.16, z + side * half)
        ankle = (x + 0.24, y - 0.56, z + side * (half + 0.02))
        t += limb(hip, knee, 0.065) + limb(knee, ankle, 0.055)
    return t


def render_frame(fr_, faces, uv, texpath, heading, K, box=None, extra=None, ss=3):
    tex = M.Texture.load(texpath)
    tris = M.scene_tris(fr_, faces, None, M.Skin(tex, uv), heading, origin=(0.0, 0.0, 0.0), lighting={"expo": LUM_EXPO})
    for A, B, C in (extra or []):
        Aw, Bw, Cw = (M.to_world((p[0], -p[2], p[1]), heading) for p in (A, B, C))
        g = M.norm(M.cross(M.vsub(Bw, Aw), M.vsub(Cw, Aw)))
        if M.dot(g, M.CAM) < 0:
            g = M.vmul(g, -1)
        k = M.shade((150, 146, 140), g)
        tris.append((Aw, Bw, Cw, [k, k, k]))
    img, ax, ay = M.render(tris, K, ss=ss, margin=6, outline=False, box=box)
    return img, ax, ay


def save_rgba(path, img):
    M.write_png(path, len(img[0]), len(img), M.img_bytes(img))


def on_bg(img, col):
    out = []
    for row in img:
        r_ = []
        for p in row:
            a = p[3] / 255
            r_.append(tuple(int(p[i] * a + col[i] * (1 - a) + 0.5) for i in range(3)) + (255,))
        out.append(r_)
    return out


def renders(out, texdir):
    """Rendus du README : les 4 dragons finaux (base = Rouille, massif, elance, belier), vol plané (cap 200°) et
    posé (cap 120°), même échelle, alignés sur la selle ; fonds transparents et planche à 4 sur fond neutre."""
    rdir = os.path.join(out, "rendus")
    os.makedirs(rdir, exist_ok=True)
    names = ["base"] + FINALES
    fr = {n: frames(n) for n in names}
    ref = {a: _mean_saddle(fr["base"][0][a]) for a in ("glide", "idle")}
    res = {}
    for view, anim, heading, K in (("vol", "glide", 200.0, 44.0), ("sol", "idle", 120.0, 44.0)):
        items = {}
        bxs = []
        for n in names:
            fs, info, r = fr[n]
            ms = _mean_saddle(fs[anim])
            dd = M.vsub(ref[anim], ms)
            if anim == "idle":
                dd = (dd[0], 0.0, 0.0)
            f0 = _shift(fs[anim][0], dd)
            items[n] = (f0, r)
            bxs.append(M.bounds(M.scene_tris(f0, r.faces, None, M.Skin(M.Texture(1, 1, bytearray(3)), r.uv), heading,
                                             origin=(0.0, 0.0, 0.0))))
        box = (min(b[0] for b in bxs) - 0.3, max(b[1] for b in bxs) + 0.3, min(b[2] for b in bxs) - 0.3, max(b[3] for b in bxs) + 0.3)
        imgs = []
        for n in names:
            f0, r = items[n]
            texpath = os.path.join(texdir, TEXTURE_ROBE[FORMES[n]["robe"]] + ".png")
            img, ax, ay = render_frame(f0, r.faces, r.uv, texpath, heading, K, box=box)
            save_rgba(os.path.join(rdir, f"{n}_{view}.png"), img)
            imgs.append(img)
        # planche à 4 sur fond neutre
        w, h = len(imgs[0][0]), len(imgs[0])
        bg = (112, 114, 108)
        sheet = [[bg + (255,)] * (w * 4 + 30) for _ in range(h + 20)]
        for i, img in enumerate(imgs):
            nb = on_bg(img, bg)
            for y in range(h):
                sheet[10 + y][10 + i * (w + 3):10 + i * (w + 3) + w] = nb[y]
        save_rgba(os.path.join(rdir, f"formes_4_{view}.png"), sheet)
        res[view] = (len(sheet[0]), len(sheet))
    return res


def rider_views(out, texdir):
    """Gros plan du cavalier assis (mannequin fixe) sur chaque dragon, au repos et en vol ; mesure la largeur du
    corps là où passent les genoux et les jambes, comparée à la forme actuelle."""
    rdir = os.path.join(out, "cavalier")
    os.makedirs(rdir, exist_ok=True)
    names = ["base"] + FINALES
    meas = {}
    base_half = None
    for n in names:
        fs, info, r = frames(n)
        meas[n] = {}
        for anim, idx in (("idle", 0), ("fly", 14)):
            f = fs[anim][idx]
            S = f.saddle
            knee = half_width(f, r.faces, r.face_slots, r.face_parts, S[0] + 0.30, S[1] - 0.16)
            shin = half_width(f, r.faces, r.face_slots, r.face_parts, S[0] + 0.26, S[1] - 0.40)
            meas[n][anim] = {"corps_aux_genoux": round(knee, 3), "corps_aux_jambes": round(shin, 3)}
        if n == "base":
            base_half = meas[n]["idle"]["corps_aux_genoux"] + 0.06
        for anim, idx, heading in (("idle", 0, 120.0), ("idle", 0, 300.0), ("fly", 14, 120.0)):
            f = fs[anim][idx]
            S = f.saddle
            texpath = os.path.join(texdir, TEXTURE_ROBE[FORMES[n]["robe"]] + ".png")
            img, ax, ay = render_frame(f, r.faces, r.uv, texpath, heading, 120.0, extra=mannequin(S, base_half), ss=2)
            # recadrage autour de la selle
            u, v, _ = M.project(M.to_world((S[0], -S[2], S[1]), heading))
            cx, cy = int(ax + u * 120.0), int(ay + v * 120.0)
            x0, y0, cw, ch = cx - 190, cy - 150, 380, 300
            crop = [[(img[yy][xx] if 0 <= yy < len(img) and 0 <= xx < len(img[0]) else (0, 0, 0, 0))
                     for xx in range(x0, x0 + cw)] for yy in range(y0, y0 + ch)]
            save_rgba(os.path.join(rdir, f"{n}_{anim}_{int(heading)}.png"), on_bg(crop, (112, 114, 108)))
    with open(os.path.join(out, "cavalier", "mesures.json"), "w") as fh:
        json.dump({"genoux_du_mannequin": round(base_half, 3), "mesures": meas}, fh, indent=1, ensure_ascii=False)
    return meas


# ---------------------------------------------------------------- preuve : la forme actuelle reste identique
def verify(out):
    """Refait « base » par le même chemin que les formes et compare aux 59 .glb du mod (octet pour octet) et aux
    points de selle et de gueule de son DBL_ModelData.lua."""
    tmp = os.path.join(out, "verif_base")
    meas = generate("base", tmp, with_2d=False)
    media = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media")
    mod_m = os.path.join(media, "models_X", MODULE)
    same = diff = 0
    for fn in sorted(os.listdir(os.path.join(tmp, "models_X", MODULE, "base"))):
        a = open(os.path.join(tmp, "models_X", MODULE, "base", fn), "rb").read()
        b = open(os.path.join(mod_m, fn), "rb").read()
        same += a == b
        diff += a != b
    pat = re.compile(r'\["([^"]+)"\] = \{ saddle = (\{[^}]*\}), mouth = (\{[^}]*\})')
    mine = dict((k, (s, m)) for k, s, m in pat.findall(open(os.path.join(tmp, "lua", "shared", MODULE, "DBL_ModelData_base.lua")).read()))
    theirs = dict((k, (s, m)) for k, s, m in pat.findall(open(os.path.join(media, "lua", "shared", MODULE, "DBL_ModelData.lua")).read()))
    pts_same = sum(1 for k in theirs if mine.get(k) == theirs[k])
    sh = re.search(r"saddleHeightIdle = ([0-9.]+)", open(os.path.join(media, "lua", "shared", MODULE, "DBL_ModelData.lua")).read()).group(1)
    res = {"glb_identiques": same, "glb_differents": diff, "points_identiques": pts_same, "points_mod": len(theirs),
           "selle_repos_mod": float(sh), "selle_repos_refaite": meas["selle_repos_etages"]}
    with open(os.path.join(out, "verification_base.json"), "w") as fh:
        json.dump(res, fh, indent=1, ensure_ascii=False)
    return res


def main():
    out = os.path.abspath(sys.argv[2])
    cmd = sys.argv[3]
    args = sys.argv[4:]
    texdir = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media", "textures", MODULE)
    if "--textures" in args:
        i = args.index("--textures")
        texdir = os.path.abspath(args[i + 1])
        del args[i:i + 2]
    with_2d = "--sans-2d" not in args
    args = [a for a in args if a != "--sans-2d"]
    if cmd == "generer":
        from multiprocessing import Pool
        with Pool() as pool:
            for name in args or FINALES:
                print(json.dumps(generate(name, out, texdir, with_2d, pool), ensure_ascii=False), flush=True)
    elif cmd == "verifier":
        print(json.dumps(verify(out), ensure_ascii=False))
    elif cmd == "controle":
        from multiprocessing import Pool
        with Pool() as pool:
            for r_ in pool.imap_unordered(_check_job, [(n, out) for n in (args or FINALES)]):
                print(json.dumps(r_, ensure_ascii=False), flush=True)
    elif cmd == "rendus":
        print(json.dumps(renders(out, texdir)))
        print(json.dumps(rider_views(out, texdir), ensure_ascii=False))
    else:
        sys.exit("commande inconnue : " + cmd)


if __name__ == "__main__":
    main()
