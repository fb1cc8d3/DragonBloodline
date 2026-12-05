"""Construit le dragon 3D du jeu à partir du modèle « Low Poly Dragon Model 3D » de bocdagla (CC BY).

Usage (Python standard, sans dépendance) :
    python3 -I make_dragon3d.py <dossier .../Contents/mods/DragonBloodline/42> [dossier d'aperçu] [--palette NOM]
                                [--texture-v-inverse] [--origine]

NOM : rouge (par défaut : rouille et sang séché), origine, alt1, alt2, alt3 (couleurs tirées des palettes
d'origine du modèle, ternies). --texture-v-inverse : écrit la texture retournée de haut en bas (secours, si
le jeu lisait les UV dans l'autre sens : dragon aux couleurs mélangées).

Depuis la 0.7, le maillage est celui du dragon retravaillé dans Blender (sources/dragon_retravaille/maillage.json,
fait par docs/outils/beau/fabriquer.py depuis le modèle de sources/) : cornes plus longues, crête de piques sur le
cou et la queue, festons au bord des ailes, fer de lance au bout de la queue, puis lissé (une subdivision
Catmull-Clark, la moitié des triangles gardée) ; mêmes os, mêmes animations, mêmes poids. Sa texture est peinte
deux fois plus fine (2048 x 1024) et reçoit la lumière douce, l'occlusion et le relief des écailles cuits par
Blender (sources/dragon_retravaille/cuisson_*.png : des cartes, lues ici sans Blender). --origine : le modèle de
bocdagla tel quel et la texture 1024 x 512 de la 0.6 (occlusion calculée ici) : refait la 0.6.2 octet pour octet.

Le jeu sait dessiner un objet en 3D n'importe où dans le monde (Render3DItem), mais seulement un objet
SANS squelette. Ce script prend donc le dragon animé (squelette de 76 os, 6 animations), joue 5 de ses
animations (pas la marche), et « fige » chaque image en un modèle 3D immobile (.glb) ; le jeu les enchaîne comme un
dessin animé (flipbook). En chemin :
  - la queue fouette en vol et balance au repos, le cou bouge un peu (ajouté aux os avant le calcul) ;
  - une selle est ajoutée sur le dos (couverture, siège, sangles, étriers), collée à la peau du dragon
    (elle suit chaque image) ;
  - le dragon reçoit de vraies coordonnées de texture (atlas) et une texture peinte par dragon_peinture.py :
    écailles, ventre en plaques, membranes veinées, cornes couleur os sale, poussière, usure, occlusion
    ambiante ; normales lissées (corps organique) avec arêtes vives là où il en faut (ailes, cornes) ;
  - la taille est fixée : envergure 8 cases, pieds au sol (hauteur 0) au repos.

Sorties (dans le dossier 42/) :
  media/models_X/DragonBloodline/DBLF_<anim>_<NN>.glb    une image = un modèle 3D immobile
  media/textures/DragonBloodline/DBL_Dragon.png          la texture de la Rouille des collines (2048 x 1024, atlas)
  media/textures/DragonBloodline/DBL_Dragon_<R>.png      les textures des autres robes (0.4.2 : N, G, P ; robes_def.py)
  media/textures/Item_DBL_Dragon.png                     icône des objets cachés (diagnostic)
  media/scripts/DragonBloodline/DBL_Models3D.txt         un « model » par image et par robe (même maillage, autre texture)
  media/scripts/DragonBloodline/DBL_Frames.txt           un objet caché par image (WorldStaticModel)
  media/lua/shared/DragonBloodline/DBL_ModelData.lua     animations, selle et gueule de chaque image
  media/textures/DragonBloodline/DBL_<anim>_<i>_<dir>.png  images 2D de secours (option « objets 3D au sol » coupée)
  media/lua/shared/DragonBloodline/DBL_SpriteData.lua    taille et ancrage de ces images
  <dossier d'aperçu>/apercu_dragon3d.png                 planche d'aperçu

Repères (voir docs/modele3d.md, établis dans le code du jeu) :
  - fichier .glb : +X = avant (la tête), +Y = haut, -Z = gauche du dragon ; 1 unité = 1 case
    (le script de modèle met undoCoreScale = true : le jeu multiplie par 1,5 puis par 2/3) ;
  - origine du modèle : au sol, à la verticale de la selle au repos ;
  - Render3DItem(objet, case, x, y, z, rot) : rot en degrés, 0 = tête vers l'est, sens horaire vu du ciel
    (vers le sud) ; donc rot = cap du dragon en degrés (atan2(dy, dx)), ramené entre 0 et 360.

Le fichier source est une donnée : il est lu (JSON + tableaux de nombres), jamais exécuté."""
import copy, hashlib, json, math, os, re, struct, sys, zlib
from collections import defaultdict
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # python3 -I n'ajoute pas le dossier du script
import dragon_peinture as P  # noqa: E402
import robes_def as RD  # noqa: E402

SRC_DIR = os.path.join(HERE, "sources", "bocdagla_low_poly_dragon")
SRC_GLB = os.path.join(SRC_DIR, "Dragon2.glb")
# le dragon retravaillé dans Blender (0.7) : maillage (pose de liaison, os et poids) et cartes cuites de sa texture,
# faits par docs/outils/beau/fabriquer.py ; rien de Blender n'est nécessaire ici
RETOUCHE_DIR = os.path.join(HERE, "sources", "dragon_retravaille")
RETOUCHE_MESH = os.path.join(RETOUCHE_DIR, "maillage.json")
RETOUCHE_BAKE = os.path.join(RETOUCHE_DIR, "cuisson.json")
TEX_K = 2                # texture du dragon retravaillé : 2 fois plus fine que l'atlas (2048 x 1024)

MODULE = "DragonBloodline"
LEVEL = 2.44949          # une hauteur d'étage, en cases (Core.DoPushIsoStuff : z * 2.4494900703430176)
WINGSPAN = 8.0           # envergure voulue, en cases (ailes ouvertes, pose de vol plané)
PZ_HUMAN = 1.47          # taille d'un personnage du jeu, en cases (corps 0,98 unité x 1,5) : sert à la selle
# lissage des normales : groupe de chaque couleur, et angle en dessous duquel deux faces voisines du même
# groupe partagent leurs normales (au-delà : arête vive)
SMOOTH_GROUP = {"body": "peau", "dorsal": "peau", "belly": "peau", "mouth": "peau"}
SMOOTH_DEG = {"peau": 80.0, "wingbone": 70.0, "membrane": 30.0, "horn": 45.0, "claw": 45.0, "eye": 30.0}
# arrondi des silhouettes (coupe en 4 de la peau, milieux poussés sur la surface courbe) : coupé par défaut.
# Essayé sur {"neck", "tail", "head", "torso", "wingroot"} : silhouettes à peine plus rondes à l'échelle du jeu
# pour + 1 371 triangles et des .glb 25 % plus lourds (15,3 Mo au lieu de 12,3).
TESS_PARTS = set()
TESS_ALPHA = 0.75
# texture peinte : taille de l'atlas (celle de la texture de la 0.6 ; × TEX_K pour le dragon retravaillé), marge
# autour des îlots, densité relative de pixels par groupe
TEX_W, TEX_H = 1024, 512
UV_PAD = 4
UV_DENSITY = {"peau": 1.0, "wingbone": 0.9, "membrane": 0.8, "horn": 1.4, "claw": 1.0, "eye": 2.0,
              "selle_seat": 1.8, "selle_leather": 1.6, "selle_strap": 1.4, "selle_steel": 1.4,
              "selle_blanket": 1.4, "selle_trim": 1.4, "selle_dark": 1.0, "selle_cache": 0.3}

# Animations produites : nom, animation source, nombre d'images, en boucle ?
#   fly     vol battu (boucle)            glide   vol plané (ailes ouvertes)
#   takeoff décollage (le Lua le joue à l'envers pour se poser)
#   idle    posé, au repos (boucle)       attack  coup de griffes et morsure
# La marche (Walk_menacing_loop, 16 images) n'est plus livrée depuis la 0.6 : le Lua ne la choisit jamais
# (DBL_World.lua, target) ; ses 4 x 16 .glb pesaient 10 Mo pour rien. Le clip sert toujours à la pose des ailes
# au repos (WING_REST).
ANIMS = [
    ("fly", "Flying_loop", 20, True),
    ("glide", "Flying_loop", 2, True),
    ("takeoff", "GroundToFly", 10, False),
    ("idle", "Idle_loop", 16, True),
    ("attack", "Attack", 11, False),
]

# ---------------------------------------------------------------- matières (rôle de chaque face)
SLOTS = ["body", "dorsal", "belly", "membrane", "wingbone", "horn", "claw", "eye", "mouth",
         "leather", "strap", "steel", "blanket", "trim", "seat", "dark"]
SLOT = {n: i for i, n in enumerate(SLOTS)}

SADDLE_COLORS = {
    "leather": (118, 70, 36),    # cuir du siège (côtés, quartiers)
    "seat": (146, 92, 50),       # dessus du siège, plus clair
    "strap": (58, 36, 22),       # sangles, étrivières
    "steel": (178, 182, 190),    # boucles, étriers
    "blanket": (34, 46, 84),     # tapis de selle bleu nuit
    "trim": (214, 168, 64),      # galon doré du tapis
    "dark": (24, 18, 16),
}
PALETTES = {
    # couleurs du dragon par défaut : rouge sombre, ventre doré, ailes rouge foncé, cornes et griffes ivoire
    "rouge": {"body": (178, 28, 34), "dorsal": (126, 16, 24), "belly": (234, 172, 68), "membrane": (138, 22, 30),
              "wingbone": (104, 14, 22), "horn": (240, 230, 206), "claw": (228, 216, 190), "eye": (255, 206, 48),
              "mouth": (110, 22, 30)},
}
# les palettes d'origine du modèle (4x4 pixels) : cellule (colonne, ligne) -> rôle
ORIG_PALETTES = {"origine": "palette.png", "alt1": "palette_alt_1.png", "alt2": "palette_alt_2.png",
                 "alt3": "palette_alt_3.png"}


# ---------------------------------------------------------------- petits calculs
def vadd(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def vsub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def vmul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))
def lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def norm(a):
    l = length(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-12 else (0.0, 1.0, 0.0)


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


# matrices 4x4 rangées par colonnes (comme glTF)
def mat_mul(a, b):
    r = [0.0] * 16
    for c in range(4):
        b0, b1, b2, b3 = b[c * 4], b[c * 4 + 1], b[c * 4 + 2], b[c * 4 + 3]
        for rr in range(4):
            r[c * 4 + rr] = a[rr] * b0 + a[4 + rr] * b1 + a[8 + rr] * b2 + a[12 + rr] * b3
    return r


def trs(t, q, s):
    x, y, z, w = q
    m = [1 - 2 * (y * y + z * z), 2 * (x * y + z * w), 2 * (x * z - y * w), 0,
         2 * (x * y - z * w), 1 - 2 * (x * x + z * z), 2 * (y * z + x * w), 0,
         2 * (x * z + y * w), 2 * (y * z - x * w), 1 - 2 * (x * x + y * y), 0, 0, 0, 0, 1]
    for c in range(3):
        for rr in range(3):
            m[c * 4 + rr] *= s[c]
    m[12], m[13], m[14] = t
    return m


def xf(m, v):
    return (m[0] * v[0] + m[4] * v[1] + m[8] * v[2] + m[12], m[1] * v[0] + m[5] * v[1] + m[9] * v[2] + m[13],
            m[2] * v[0] + m[6] * v[1] + m[10] * v[2] + m[14])


def xd(m, v):
    return (m[0] * v[0] + m[4] * v[1] + m[8] * v[2], m[1] * v[0] + m[5] * v[1] + m[9] * v[2],
            m[2] * v[0] + m[6] * v[1] + m[10] * v[2])


def inv_affine(m):
    a, b, c = m[0], m[4], m[8]
    d, e, f = m[1], m[5], m[9]
    g, h, i = m[2], m[6], m[10]
    det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g)
    k = 1.0 / det
    r = [(e * i - f * h) * k, (f * g - d * i) * k, (d * h - e * g) * k, 0,
         (c * h - b * i) * k, (a * i - c * g) * k, (b * g - a * h) * k, 0,
         (b * f - c * e) * k, (c * d - a * f) * k, (a * e - b * d) * k, 0, 0, 0, 0, 1]
    t = xd(r, (m[12], m[13], m[14]))
    r[12], r[13], r[14] = -t[0], -t[1], -t[2]
    return r


def quat_mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def quat_axis(axis, ang):
    s = math.sin(ang / 2)
    return (axis[0] * s, axis[1] * s, axis[2] * s, math.cos(ang / 2))


def nlerp(a, b, t):
    if sum(x * y for x, y in zip(a, b)) < 0:
        b = [-x for x in b]
    v = [x + (y - x) * t for x, y in zip(a, b)]
    l = math.sqrt(sum(x * x for x in v)) or 1.0
    return [x / l for x in v]


# ---------------------------------------------------------------- lecture d'un .glb (données non fiables)
COMP_SIZE = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
COMP_FMT = {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}
TYPE_N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def read_glb(path):
    """Renvoie (json, bloc binaire). Vérifie l'en-tête et les morceaux ; ne suit aucun lien externe."""
    data = open(path, "rb").read()
    if len(data) < 20 or data[:4] != b"glTF":
        raise ValueError(f"{path} : pas un fichier .glb")
    version, total = struct.unpack_from("<II", data, 4)
    if version != 2 or total != len(data):
        raise ValueError(f"{path} : version {version} ou longueur {total} != {len(data)}")
    off, js, binc = 12, None, b""
    while off < len(data):
        clen, ctype = struct.unpack_from("<II", data, off)
        if off + 8 + clen > len(data):
            raise ValueError(f"{path} : morceau tronqué")
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A and js is None:
            js = json.loads(chunk.decode("utf-8"))
        elif ctype == 0x004E4942 and not binc:
            binc = chunk
        off += 8 + clen
    if js is None:
        raise ValueError(f"{path} : pas de JSON")
    for b in js.get("buffers", []):
        if "uri" in b:
            raise ValueError(f"{path} : tampon externe refusé")
    return js, binc


def read_accessor(js, binc, i):
    a = js["accessors"][i]
    bv = js["bufferViews"][a["bufferView"]]
    n, cs = TYPE_N[a["type"]], COMP_SIZE[a["componentType"]]
    stride = bv.get("byteStride", n * cs)
    base = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    if a["count"] and base + stride * (a["count"] - 1) + n * cs > bv.get("byteOffset", 0) + bv["byteLength"]:
        raise ValueError(f"accesseur {i} hors de sa vue")
    if bv.get("byteOffset", 0) + bv["byteLength"] > len(binc):
        raise ValueError(f"vue {a['bufferView']} hors du tampon")
    fmt = "<" + COMP_FMT[a["componentType"]] * n
    out = [struct.unpack_from(fmt, binc, base + k * stride) for k in range(a["count"])]
    if a.get("normalized"):
        m = {5121: 255.0, 5123: 65535.0, 5120: 127.0, 5122: 32767.0}[a["componentType"]]
        out = [tuple(x / m for x in r) for r in out]
    return out


# ---------------------------------------------------------------- PNG
def write_png(path, w, h, rgba):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += rgba[y * w * 4:(y + 1) * w * 4]

    def chunk(t, c):
        return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def read_png(path):
    """PNG 8 bits sans entrelacement (gris, RVB, RVBA, palette) -> (w, h, RVBA)."""
    d = open(path, "rb").read()
    if d[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError(f"{path} : pas un PNG")
    p, idat, plte, trns = 8, b"", None, None
    while p < len(d):
        ln, = struct.unpack(">I", d[p:p + 4])
        t, c = d[p + 4:p + 8], d[p + 8:p + 8 + ln]
        p += 12 + ln
        if t == b"IHDR":
            w, h, bd, ct, _, _, il = struct.unpack(">IIBBBBB", c)
        elif t == b"PLTE":
            plte = c
        elif t == b"tRNS":
            trns = c
        elif t == b"IDAT":
            idat += c
        elif t == b"IEND":
            break
    if bd != 8 or il != 0:
        raise ValueError(f"{path} : format non lu ({bd} bits, entrelacé {il})")
    ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[ct]
    raw = zlib.decompress(idat)
    stride = w * ch
    out = bytearray(w * h * 4)
    prev = bytearray(stride)
    q = 0
    for y in range(h):
        f = raw[q]
        line = bytearray(raw[q + 1:q + 1 + stride])
        q += 1 + stride
        for i in range(stride):
            a = line[i - ch] if i >= ch else 0
            b = prev[i]
            c = prev[i - ch] if i >= ch else 0
            if f == 1: line[i] = (line[i] + a) & 255
            elif f == 2: line[i] = (line[i] + b) & 255
            elif f == 3: line[i] = (line[i] + ((a + b) >> 1)) & 255
            elif f == 4:
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else (b if pb <= pc else c))) & 255
        prev = line
        for x in range(w):
            o = (y * w + x) * 4
            if ct == 6: out[o:o + 4] = line[x * 4:x * 4 + 4]
            elif ct == 2: out[o:o + 3] = line[x * 3:x * 3 + 3]; out[o + 3] = 255
            elif ct == 0: out[o:o + 4] = bytes((line[x],) * 3 + (255,))
            elif ct == 4: out[o:o + 4] = bytes((line[x * 2],) * 3 + (line[x * 2 + 1],))
            else:
                k = line[x]
                out[o:o + 3] = plte[k * 3:k * 3 + 3]
                out[o + 3] = trns[k] if trns and k < len(trns) else 255
    return w, h, out


# ---------------------------------------------------------------- le dragon source
class Dragon:
    """Le modèle de bocdagla : maillage, squelette, animations. Repère du fichier : +Y haut, +Z avant
    (la tête), +X gauche du dragon."""

    def __init__(self, path):
        js, binc = read_glb(path)
        self.nodes = js["nodes"]
        self.names = [n.get("name", "") for n in self.nodes]
        self.parent = {}
        for i, n in enumerate(self.nodes):
            for c in n.get("children", []):
                self.parent[c] = i
        self.rest = [(list(n.get("translation", [0, 0, 0])), list(n.get("rotation", [0, 0, 0, 1])),
                      list(n.get("scale", [1, 1, 1]))) for n in self.nodes]
        mesh_nodes = [i for i, n in enumerate(self.nodes) if "mesh" in n]
        if len(mesh_nodes) != 1 or len(js["meshes"][self.nodes[mesh_nodes[0]]["mesh"]]["primitives"]) != 1:
            raise ValueError("le dragon devait avoir un seul maillage d'une seule primitive")
        node = self.nodes[mesh_nodes[0]]
        prim = js["meshes"][node["mesh"]]["primitives"][0]
        at = prim["attributes"]
        self.pos = read_accessor(js, binc, at["POSITION"])
        self.nrm = read_accessor(js, binc, at["NORMAL"])
        self.uv = read_accessor(js, binc, at["TEXCOORD_0"])
        self.joints = read_accessor(js, binc, at["JOINTS_0"])
        self.weights = read_accessor(js, binc, at["WEIGHTS_0"])
        idx = [i[0] for i in read_accessor(js, binc, prim["indices"])]
        nv = len(self.pos)
        if len(idx) % 3 or any(i >= nv for i in idx):
            raise ValueError("indices invalides")
        self.faces = [tuple(idx[k:k + 3]) for k in range(0, len(idx), 3)]
        skin = js["skins"][node["skin"]]
        self.skin_joints = skin["joints"]
        self.ibm = [list(m) for m in read_accessor(js, binc, skin["inverseBindMatrices"])]
        self.jname = [self.names[j] for j in self.skin_joints]
        self.wing_nodes = [i for i, n in enumerate(self.names) if n.startswith("Body.002_L") or n.startswith("Body.002_R")]
        self.anims = {}
        for an in js.get("animations", []):
            chans = []
            for ch in an["channels"]:
                smp = an["samplers"][ch["sampler"]]
                times = [x[0] for x in read_accessor(js, binc, smp["input"])]
                vals = read_accessor(js, binc, smp["output"])
                interp = smp.get("interpolation", "LINEAR")
                if interp == "CUBICSPLINE":
                    vals = vals[1::3]
                path_ = ch["target"].get("path")
                if path_ in ("translation", "rotation", "scale") and "node" in ch["target"]:
                    chans.append((ch["target"]["node"], ("translation", "rotation", "scale").index(path_),
                                  times, vals, interp))
            self.anims[an["name"]] = (chans, max(c[2][-1] for c in chans))

    def node(self, name):
        return self.names.index(name)

    def pose(self, anim, t):
        """Positions locales (T, R, E) de chaque nœud à l'instant t de l'animation (None = pose de repos)."""
        local = [[list(a), list(b), list(c)] for a, b, c in self.rest]
        if anim is None:
            return local
        for node, k, times, vals, interp in self.anims[anim][0]:
            tt = min(max(t, times[0]), times[-1])
            i = 0
            while i + 1 < len(times) and times[i + 1] <= tt:
                i += 1
            j = min(i + 1, len(times) - 1)
            u = 0.0 if j == i or interp == "STEP" else (tt - times[i]) / (times[j] - times[i])
            if k == 1:
                local[node][1] = nlerp(vals[i], vals[j], u)
            else:
                local[node][k] = [x + (y - x) * u for x, y in zip(vals[i], vals[j])]
        return local

    def world(self, local):
        W = [None] * len(self.nodes)

        def wm(i):
            if W[i] is None:
                m = trs(*local[i])
                W[i] = mat_mul(wm(self.parent[i]), m) if i in self.parent else m
            return W[i]
        for i in range(len(self.nodes)):
            wm(i)
        return W

    def joint_mats(self, W):
        return [mat_mul(W[j], self.ibm[k]) for k, j in enumerate(self.skin_joints)]


def retouched_dragon(d, data):
    """Le dragon retravaillé dans Blender : mêmes os et mêmes animations que d (le modèle de bocdagla) ; sommets
    (pose de liaison, repère du fichier source), faces, poids (4 os au plus, normalisés) et rôle / pièce de chaque
    face venus du maillage data (sources/dragon_retravaille/maillage.json). classify_faces lit d.override."""
    nd = copy.copy(d)
    jindex = {n: k for k, n in enumerate(d.jname)}
    nd.pos = [tuple(v) for v in data["verts"]]
    nd.faces = [tuple(f) for f in data["faces"]]
    J, Wt = [], []
    for g in data["groups"]:
        best = sorted(((jindex[n], float(w)) for n, w in g if w > 1e-6), key=lambda t: (-t[1], t[0]))[:4]
        if not best:
            raise ValueError("maillage retravaillé : sommet sans os")
        tot = sum(w for _, w in best)
        J.append(tuple(j for j, _ in best) + (0,) * (4 - len(best)))
        Wt.append(tuple(w / tot for _, w in best) + (0.0,) * (4 - len(best)))
    nd.joints, nd.weights = J, Wt
    nd.uv = [(0.0, 0.0)] * len(nd.pos)          # pas de palette 4 x 4 : les rôles viennent de Blender
    nd.nrm = [(0.0, 1.0, 0.0)] * len(nd.pos)    # normales recalculées par Rig.build_mesh
    nd.override = (list(data["slot"]), list(data["part"]))
    return nd


def load_dragon(origine=False):
    """Le dragon du mod : le retravaillé (0.7) ; origine=True : le modèle de bocdagla tel quel (0.6)."""
    d = Dragon(SRC_GLB)
    if origine:
        return d
    with open(RETOUCHE_MESH) as fh:
        return retouched_dragon(d, json.load(fh))


def blend(jm, joints, weights):
    """Matrice de peau d'un sommet : somme pondérée des matrices des os."""
    m = [0.0] * 16
    tw = sum(weights) or 1.0
    for j, w in zip(joints, weights):
        if w > 0:
            a = jm[j]
            k = w / tw
            for i in range(16):
                m[i] += a[i] * k
    return m


def bend_chain(d, local, W, names, up, amps, angle_fn):
    """Ajoute une rotation à une chaîne d'os (queue, cou) : chaque os tourne autour de l'axe « up » du
    monde (projeté perpendiculairement à l'os) d'un angle angle_fn(rang) * amplitude ; la rotation est
    exprimée dans le repère propre de l'os, après sa rotation animée."""
    for rank, (name, amp) in enumerate(zip(names, amps)):
        i = d.node(name)
        m = W[i]
        kids = d.nodes[i].get("children", [])
        if kids:
            c = W[kids[0]]
            bone = norm((c[12] - m[12], c[13] - m[13], c[14] - m[14]))
        else:
            bone = norm((m[4], m[5], m[6]))
        ax = vsub(up, vmul(bone, dot(up, bone)))
        if length(ax) < 1e-3:
            continue
        ax = norm(ax)
        cols = [norm((m[0], m[1], m[2])), norm((m[4], m[5], m[6])), norm((m[8], m[9], m[10]))]
        ax_local = (dot(cols[0], ax), dot(cols[1], ax), dot(cols[2], ax))
        ang = math.radians(amp) * angle_fn(rank)
        local[i][1] = list(quat_mul(local[i][1], quat_axis(norm(ax_local), ang)))


TAIL = ["Tail", "Tail.001", "Tail.002", "Tail.003", "Tail.004"]
NECK = ["Body.003", "Head"]


WING_REST = ("Walk_menacing_loop", 0.83)   # ailes basses, rabattues vers l'arrière (pose prise dans la marche)


def animated_pose(d, anim, clip, t, frac, extra_phase=0.0):
    """Pose d'une image : l'animation du modèle + les mouvements ajoutés.
    - posé (idle) : ailes basses (celles de la marche) au lieu des ailes dressées, pour laisser voir le
      cavalier ; au décollage, les ailes passent de cette pose à celle de l'animation ;
    - queue : une onde latérale qui court vers le bout (fouet en vol, balancement au repos) ;
    - cou : un léger mouvement de tête au repos et en vol plané."""
    local = d.pose(clip, t)
    if anim in ("idle", "takeoff"):
        rest = d.pose(*WING_REST)
        w = 1.0 if anim == "idle" else 1.0 - smoothstep(0.0, 0.45, frac)
        if w > 0:
            for i in d.wing_nodes:
                local[i][1] = nlerp(local[i][1], rest[i][1], w)
    if anim in ("fly", "glide", "idle", "takeoff"):
        W = d.world(local)
        up = (0.0, 1.0, 0.0)
        two_pi = 2 * math.pi
        if anim == "fly":      # coup de fouet latéral à chaque battement
            amps, lag, ph = [5, 8, 11, 14, 16], 0.75, two_pi * frac
        elif anim == "glide":  # queue qui ondule doucement d'un côté puis de l'autre
            amps, lag, ph = [2, 3, 4, 5, 6], 0.6, two_pi * frac + extra_phase
        elif anim == "idle":   # la queue balaie lentement
            amps, lag, ph = [6, 9, 11, 13, 14], 0.55, two_pi * frac
        else:                  # décollage : la queue suit avec un peu de retard
            amps, lag, ph = [2, 3, 4, 5, 6], 0.7, math.pi * frac
        bend_chain(d, local, W, TAIL, up, amps, lambda r: math.sin(ph - lag * r))
        if anim in ("idle", "glide"):
            W = d.world(local)
            yaw = [7, 5] if anim == "idle" else [2, 2]
            ph2 = two_pi * frac + 1.3 + extra_phase
            bend_chain(d, local, W, NECK, up, yaw, lambda r: math.sin(ph2))
    return local


# ---------------------------------------------------------------- couleurs des faces
def part_of(name):
    if name.startswith("Body.002_L") or name.startswith("Body.002_R"):
        return "wingroot" if name in ("Body.002_L", "Body.002_R") else "wing"
    if name.startswith("Head"): return "head"
    if name.startswith("Tail"): return "tail"
    if name.startswith("Leg"): return "leg"
    if name == "Body.003": return "neck"
    return "torso"


def skin_slot(p, n):
    """Rôle d'une face de peau (hors aile) : ventre doré dessous, dos plus sombre dessus, corps sinon."""
    if p in ("torso", "neck", "tail", "head", "wingroot") and n[1] < -0.45:
        return "belly"
    if p in ("torso", "neck", "tail") and n[1] > 0.7:
        return "dorsal"
    return "body"


def classify_faces(d, rest_pos):
    """Rôle (couleur) de chaque face : d'après la case de la palette d'origine, l'os principal et
    l'orientation de la face dans la pose de repos (ventre doré dessous, dos plus sombre).
    Dragon retravaillé (d.override) : rôle et pièce de chaque face venus de Blender ; la peau (corps, ventre, dos)
    est reclassée par l'orientation de la face, avec la même règle."""
    dom = []
    for jj, ww in zip(d.joints, d.weights):
        k = max(range(4), key=lambda i: ww[i])
        dom.append(d.jname[jj[k]])
    ov = getattr(d, "override", None)
    if ov is not None:
        slots, parts = [], []
        for f, s, p in zip(d.faces, ov[0], ov[1]):
            if s in ("body", "belly", "dorsal") and p != "wing":
                a, b, c = (rest_pos[i] for i in f)
                s = skin_slot(p, norm(cross(vsub(b, a), vsub(c, a))))
            slots.append(SLOT[s])
            parts.append(p)
        return slots, parts, dom
    slots, parts = [], []
    for f in d.faces:
        names = [dom[i] for i in f]
        part = max(sorted(set(names)), key=names.count)   # ordre fixe : même résultat à chaque fois
        p = part_of(part)
        u = sum(d.uv[i][0] for i in f) / 3
        v = sum(d.uv[i][1] for i in f) / 3
        cell = (min(3, int(u * 4)), min(3, int(v * 4)))
        a, b, c = (rest_pos[i] for i in f)
        n = norm(cross(vsub(b, a), vsub(c, a)))
        if cell == (0, 0):
            s = "horn" if p == "head" else "claw"
        elif cell == (1, 0):
            s = "claw"
        elif cell == (0, 1):
            s = "membrane" if p in ("wing", "wingroot") else "mouth"
        elif cell == (0, 3):
            s = "eye"
        elif p == "wing":
            s = "wingbone"
        elif p in ("torso", "neck", "tail", "head", "wingroot") and n[1] < -0.45:
            s = "belly"
        elif p in ("torso", "neck", "tail") and n[1] > 0.7:
            s = "dorsal"
        else:
            s = "body"
        slots.append(SLOT[s])
        parts.append(p)
    return slots, parts, dom


# ---------------------------------------------------------------- la selle
class Surface:
    """Lancer de rayons sur le dos du dragon (pose de repos) pour coller la selle à la peau."""

    def __init__(self, pos, faces, keep):
        self.pos = pos
        self.tris = [f for f, k in zip(faces, keep) if k]

    def ray(self, o, dvec):
        best = None
        P = self.pos
        for f in self.tris:
            A, B, C = P[f[0]], P[f[1]], P[f[2]]
            e1 = vsub(B, A); e2 = vsub(C, A)
            h = cross(dvec, e2)
            det = dot(e1, h)
            if abs(det) < 1e-12:
                continue
            inv = 1.0 / det
            s = vsub(o, A)
            u = inv * dot(s, h)
            if u < -1e-6 or u > 1 + 1e-6:
                continue
            q = cross(s, e1)
            v = inv * dot(dvec, q)
            if v < -1e-6 or u + v > 1 + 1e-6:
                continue
            t = inv * dot(e2, q)
            if t > 1e-5 and (best is None or t < best[0]):
                best = (t, f, (1 - u - v, u, v))
        return best


class Saddle:
    """Construit la selle (pose de repos, unités du fichier source) et la rattache à la peau : chaque
    sommet prend les poids d'os du point de peau le plus proche (il suit le dos comme la peau)."""

    def __init__(self, d, rest_pos, faces_keep, jm_rest, S):
        self.d = d
        self.surf = Surface(rest_pos, d.faces, faces_keep)
        self.jm_rest = jm_rest
        self.k = 1.0 / S                     # cases -> unités du fichier source
        self.verts = []                       # (position repos, poids (os, poids)), normale calculée après
        self.faces = []                       # (a, b, c, couleur)
        self.cache = {}

    # -- peau
    def axis_center(self, z):
        top = self.surf.ray((0.0, 6.0, z), (0.0, -1.0, 0.0))
        bot = self.surf.ray((0.0, -2.0, z), (0.0, 1.0, 0.0))
        return (6.0 - top[0] + (-2.0 + bot[0])) / 2

    def skin_at(self, z, ang):
        """Point de peau à la position z (le long du corps) et à l'angle ang autour de l'axe
        (0 = dessus, +90° = côté gauche du dragon), avec la normale et les poids d'os."""
        key = (round(z, 4), round(ang, 4))
        if key in self.cache:
            return self.cache[key]
        yc = self.axis_center(z)
        a = math.radians(ang)
        dirv = (math.sin(a), math.cos(a), 0.0)
        hit = self.surf.ray((0.0, yc, z), dirv)
        if hit is None:
            raise RuntimeError(f"selle : pas de peau à z={z:.3f}, angle {ang}")
        t, f, bc = hit
        P = self.surf.pos
        p = (0.0 + dirv[0] * t, yc + dirv[1] * t, z)
        n = norm(cross(vsub(P[f[1]], P[f[0]]), vsub(P[f[2]], P[f[0]])))
        if dot(n, dirv) < 0:
            n = vmul(n, -1)
        w = {}
        for i, b in zip(f, bc):
            for j, ww in zip(self.d.joints[i], self.d.weights[i]):
                if ww > 0:
                    w[j] = w.get(j, 0.0) + ww * b
        best = sorted(w.items(), key=lambda kv: -kv[1])[:4]
        tot = sum(x[1] for x in best)
        weights = tuple((j, ww / tot) for j, ww in best)
        res = (p, n, dirv, weights)
        self.cache[key] = res
        return res

    def out(self, z, ang, off):
        """Point à « off » cases au-dessus de la peau (le long du rayon), et ses poids."""
        p, n, dirv, w = self.skin_at(z, ang)
        return vadd(p, vmul(dirv, off * self.k)), w

    # -- géométrie
    def vert(self, p, w):
        self.verts.append((p, w))
        return len(self.verts) - 1

    def quad(self, a, b, c, e, col):
        s = SLOT[col]
        self.faces.append((a, b, c, s))
        self.faces.append((a, c, e, s))

    def grid(self, rows, col_fn, closed_u=False):
        """rows[i][j] = index de sommet ; col_fn(i, j) = couleur du quadrilatère."""
        for i in range(len(rows) - 1):
            n = len(rows[i])
            for j in range(n if closed_u else n - 1):
                j2 = (j + 1) % n
                self.quad(rows[i][j], rows[i][j2], rows[i + 1][j2], rows[i + 1][j], col_fn(i, j))

    def slab(self, top, bot, col_top, col_side, col_bot=None, closed_u=False):
        """Plaque épaisse : grilles du dessus et du dessous, plus le pourtour."""
        nr, nc = len(top), len(top[0])
        self.grid(top, col_top, closed_u)
        bot_rev = [list(reversed(r)) for r in bot]
        self.grid(bot_rev, col_bot or col_side, closed_u)
        if not closed_u:
            for i in range(nr - 1):     # bords gauche et droit
                self.quad(top[i][0], top[i + 1][0], bot[i + 1][0], bot[i][0], col_side(i, 0))
                self.quad(top[i + 1][nc - 1], top[i][nc - 1], bot[i][nc - 1], bot[i + 1][nc - 1], col_side(i, nc - 1))
        for j in range(nc if closed_u else nc - 1):   # bords avant et arrière
            j2 = (j + 1) % nc
            self.quad(top[0][j2], top[0][j], bot[0][j], bot[0][j2], col_side(0, j))
            self.quad(top[nr - 1][j], top[nr - 1][j2], bot[nr - 1][j2], bot[nr - 1][j], col_side(nr - 1, j))

    def box(self, center, ax, ay, az, w, col):
        """Petit pavé rigide (boucle, étrier) : demi-côtés le long de ax, ay, az."""
        idx = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    p = vadd(center, vadd(vadd(vmul(ax, sx), vmul(ay, sy)), vmul(az, sz)))
                    idx.append(self.vert(p, w))
        f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        for a, b, c, e in f:
            self.quad(idx[a], idx[b], idx[c], idx[e], col)

    def bar(self, p0, p1, side, r, w, col):
        """Barre de section carrée de p0 à p1 (side = une direction perpendiculaire)."""
        c = lerp(p0, p1, 0.5)
        ax = vmul(vsub(p1, p0), 0.5)
        s1 = vmul(norm(vsub(side, vmul(norm(ax), dot(side, norm(ax))))), r)
        s2 = vmul(norm(cross(ax, s1)), r)
        self.box(c, ax, s1, s2, w, col)

    def build(self, z_c):
        """z_c : position du centre du siège le long du corps (unités source)."""
        k = self.k
        H = PZ_HUMAN
        # dimensions en cases, à l'échelle d'un personnage du jeu
        seat_len, blanket_len = 0.40 * H, 0.66 * H
        z0, z1 = z_c - seat_len / 2 * k, z_c + seat_len / 2 * k          # arrière, avant du siège
        b0, b1 = z_c - blanket_len * 0.56 * k, z_c + blanket_len * 0.44 * k
        # 1. tapis de selle : descend sur les flancs, galon doré au bord
        NR, NA = 7, 13
        A = 108.0
        top, bot = [], []
        for i in range(NR):
            z = b0 + (b1 - b0) * i / (NR - 1)
            rt, rb = [], []
            for j in range(NA):
                ang = -A + 2 * A * j / (NA - 1)
                pt, w = self.out(z, ang, 0.03)
                pb, _ = self.out(z, ang, 0.004)
                rt.append(self.vert(pt, w)); rb.append(self.vert(pb, w))
            top.append(rt); bot.append(rb)
        edge = lambda i, j: "trim" if i in (0, NR - 2) or j in (0, NA - 2) else "blanket"
        self.slab(top, bot, edge, lambda i, j: "trim")
        # 2. siège : coque de cuir, pommeau devant, troussequin derrière, creux au milieu
        NR, NA = 9, 7
        top, bot = [], []
        self.seat_rows = []
        for i in range(NR):
            u = i / (NR - 1)                       # 0 = arrière, 1 = avant
            z = z0 + (z1 - z0) * u
            half = 38.0 - 17.0 * smoothstep(0.55, 1.0, u) - 6.0 * smoothstep(0.25, 0.0, u)
            rise = 0.045 + 0.12 * smoothstep(0.30, 0.0, u) ** 1.3 + 0.10 * smoothstep(0.72, 1.0, u) ** 1.5
            rt, rb = [], []
            for j in range(NA):
                s = -1 + 2 * j / (NA - 1)
                ang = half * s
                lift = rise * (1 - 0.35 * s * s) if 0.2 < u < 0.8 else rise
                pt, w = self.out(z, ang, 0.03 + lift)
                pb, _ = self.out(z, ang, 0.026)
                rt.append(self.vert(pt, w)); rb.append(self.vert(pb, w))
            top.append(rt); bot.append(rb)
            self.seat_rows.append((z, rt))
        self.slab(top, bot, lambda i, j: "seat", lambda i, j: "leather")
        # point de selle : le creux du siège (hanches du cavalier), sur l'axe
        best = None
        for z, row in self.seat_rows[2:-2]:
            p = self.verts[row[NA // 2]][0]
            if best is None or p[1] < best[0][1]:
                best = (p, self.verts[row[NA // 2]][1])
        self.point = best
        # 3. quartiers : pans de cuir qui tombent sur les flancs sous le siège
        for side in (1, -1):
            top, bot = [], []
            for i in range(4):
                z = z_c + (-0.09 + 0.18 * i / 3) * H * k
                rt, rb = [], []
                for j in range(4):
                    ang = side * (34.0 + 50.0 * j / 3)
                    pt, w = self.out(z, ang, 0.046)
                    pb, _ = self.out(z, ang, 0.032)
                    rt.append(self.vert(pt, w)); rb.append(self.vert(pb, w))
                if side < 0:
                    rt.reverse(); rb.reverse()
                top.append(rt); bot.append(rb)
            self.slab(top, bot, lambda i, j: "leather", lambda i, j: "strap")
        # 4. sangles autour du ventre, avec une boucle d'acier de chaque côté
        for zg, wid in ((z_c + 0.12 * H * k, 0.05 * H), (z_c - 0.16 * H * k, 0.035 * H)):
            top, bot = [], []
            NA2 = 20
            for i in range(2):
                z = zg + (i - 0.5) * wid * k
                rt, rb = [], []
                for j in range(NA2):
                    ang = -180.0 + 360.0 * j / NA2
                    over = 0.055 if abs(ang) < 112 else 0.022
                    pt, w = self.out(z, ang, over + 0.016)
                    pb, _ = self.out(z, ang, over - 0.004)
                    rt.append(self.vert(pt, w)); rb.append(self.vert(pb, w))
                top.append(rt); bot.append(rb)
            self.slab(top, bot, lambda i, j: "strap", lambda i, j: "strap", closed_u=True)
            for side in (1, -1):
                p, n, dirv, w = self.skin_at(zg, side * 112.0)
                c = vadd(p, vmul(dirv, 0.09 * k))
                fwd = (0.0, 0.0, 1.0)
                up = norm(cross(fwd, dirv)) if side > 0 else norm(cross(dirv, fwd))
                self.box(c, vmul(fwd, wid * 0.75 * k), vmul(up, 0.045 * k), vmul(dirv, 0.012 * k), w, "steel")
        # 5. étrivières et étriers (pendent sous le siège, de chaque côté)
        seat_top_y = self.point[0][1]
        for side in (1, -1):
            za = z_c - 0.02 * H * k
            pa, wa = self.out(za, side * 40.0, 0.05)             # attache sous le bord du siège
            pc, _ = self.out(za, side * 92.0, 0.07)              # sur le flanc, au plus large
            drop = 0.56 * H * k
            pb = (pc[0] + side * 0.03 * k, seat_top_y - drop, pc[2])
            fwd = (0.0, 0.0, 1.0)
            self.bar(pa, pc, fwd, 0.012 * H * k, wa, "strap")
            self.bar(pc, pb, fwd, 0.012 * H * k, wa, "strap")
            # l'étrier : un arceau d'acier (deux montants, le haut, la semelle)
            hw, hh, r = 0.075 * H * k, 0.11 * H * k, 0.008 * H * k
            lat = (side * 1.0, 0.0, 0.0)
            top_c = pb
            bl = vadd(vadd(top_c, vmul(lat, -hw)), (0.0, -hh, 0.0))
            br = vadd(vadd(top_c, vmul(lat, hw)), (0.0, -hh, 0.0))
            tl = vadd(top_c, vmul(lat, -hw * 0.45))
            tr = vadd(top_c, vmul(lat, hw * 0.45))
            self.bar(tl, tr, fwd, r, wa, "steel")
            self.bar(tl, bl, fwd, r, wa, "steel")
            self.bar(tr, br, fwd, r, wa, "steel")
            tread = lerp(bl, br, 0.5)
            self.box(tread, vmul(lat, hw * 1.05), (0.0, r * 1.2, 0.0), (0.0, 0.0, 0.035 * H * k), wa, "steel")
        # 6. sacoches derrière le troussequin
        for side in (1, -1):
            zb = z0 - 0.03 * H * k
            p, n, dirv, w = self.skin_at(zb, side * 66.0)
            c = vadd(p, vmul(dirv, 0.085 * k))
            fwd = (0.0, 0.0, 1.0)
            up = norm(cross(fwd, dirv)) if side > 0 else norm(cross(dirv, fwd))
            self.box(c, vmul(fwd, 0.07 * H * k), vmul(up, 0.055 * H * k), vmul(dirv, 0.035 * H * k), w, "leather")
            self.box(vadd(c, vmul(up, 0.04 * H * k)), vmul(fwd, 0.072 * H * k), vmul(up, 0.02 * H * k),
                     vmul(dirv, 0.04 * H * k), w, "strap")
        self.orient()

    def orient(self):
        """Chaque pièce est un volume fermé aux faces dans le même sens ; on la retourne si son volume signé
        est négatif : normales vers l'extérieur (le jeu éclaire avec les normales du fichier, et les deux
        faces des triangles avec la même normale : une selle aux normales vers l'intérieur restait sombre)."""
        par = list(range(len(self.verts)))

        def find(x):
            while par[x] != x:
                par[x] = par[par[x]]
                x = par[x]
            return x
        for a, b, c, s in self.faces:
            par[find(b)] = find(a); par[find(c)] = find(a)
        vol = defaultdict(float)
        for a, b, c, s in self.faces:
            vol[find(a)] += dot(self.verts[a][0], cross(self.verts[b][0], self.verts[c][0]))
        self.faces = [(a, c, b, s) if vol[find(a)] < 0 else (a, b, c, s) for a, b, c, s in self.faces]

    def to_bind(self):
        """Ramène chaque sommet dans le repère de liaison du maillage (comme les sommets du dragon)."""
        out = []
        for p, w in self.verts:
            joints = tuple(j for j, _ in w) + (0,) * (4 - len(w))
            weights = tuple(x for _, x in w) + (0.0,) * (4 - len(w))
            m = blend(self.jm_rest, joints, weights)
            out.append((xf(inv_affine(m), p), joints, weights))
        return out


# ---------------------------------------------------------------- assemblage du maillage final
class Rig:
    """Le maillage final (dragon + selle) prêt à être figé image par image : un sommet par
    (sommet source, couleur) ; normales et positions calculées par la peau du squelette."""

    def __init__(self, d):
        self.d = d
        rest_local = d.pose(None, 0)
        W = d.world(rest_local)
        self.jm_rest = d.joint_mats(W)
        rest_pos = [xf(blend(self.jm_rest, j, w), p) for p, j, w in zip(d.pos, d.joints, d.weights)]
        self.rest_pos = rest_pos
        self.face_slot, self.face_part, self.dom = classify_faces(d, rest_pos)
        xs = [p[0] for p in rest_pos]
        self.rest_span = max(xs) - min(xs)
        self.S = WINGSPAN / self.rest_span          # cases par unité source
        # selle : rayons sur le corps (pas sur les ailes ni les pattes)
        keep = [p in ("torso", "neck", "wingroot", "leg") and SLOTS[s] not in ("claw",)
                for p, s in zip(self.face_part, self.face_slot)]
        self.saddle = Saddle(d, rest_pos, keep, self.jm_rest, self.S)
        self.saddle.build(self.saddle_center_z())
        sb = self.saddle.to_bind()
        self.build_mesh(sb)
        # repères : selle (point) et gueule
        sp, sw = self.saddle.point
        joints = tuple(j for j, _ in sw) + (0,) * (4 - len(sw))
        weights = tuple(x for _, x in sw) + (0.0,) * (4 - len(sw))
        self.saddle_bind = (xf(inv_affine(blend(self.jm_rest, joints, weights)), sp), joints, weights)
        # pieds : sommets des doigts (os .004 et .Tip des pattes)
        feet = set(i for i, n in enumerate(self.dom) if n.startswith("Leg") and (n.endswith(".004") or n.endswith(".Tip")))
        self.foot_verts = sorted(set(k for i in feet for k in self.src_new[i]))
        jaws = set(i for i, n in enumerate(self.dom) if n in ("Head.002", "Head.003", "Head.Tip", "Head.downTip"))
        self.jaw_verts = sorted(set(k for i in jaws for k in self.src_new[i]))

    def build_mesh(self, sb):
        """Sommets du maillage final : (position liaison, normale liaison, os, poids, couleur) + UV.
        - normales lissées par groupe (SMOOTH_DEG) : corps organique très lissé, os des ailes moins,
          membranes, cornes et griffes nettes ;
        - UV : atlas d'îlots presque plans (dragon_peinture), côté droit du dragon replié sur le gauche ;
        - un sommet par (position, UV, normale, os) ; self.paint = de quoi peindre chaque face de l'atlas."""
        d = self.d
        # 1. dragon : positions soudées (pose de liaison, exactement symétrique en x)
        weld, PB, PJ, src_pid = {}, [], [], []
        for i, p in enumerate(d.pos):
            k = (tuple(round(x, 5) for x in p), tuple(d.joints[i]), tuple(round(w, 5) for w in d.weights[i]))
            if k not in weld:
                weld[k] = len(PB)
                PB.append(p); PJ.append((tuple(d.joints[i]), tuple(d.weights[i])))
            src_pid.append(weld[k])
        dfaces = [tuple(src_pid[i] for i in f) for f in d.faces]
        dslot = [SLOTS[s] for s in self.face_slot]
        dpart = list(self.face_part)
        dgroup = [SMOOTH_GROUP.get(s, s) for s in dslot]
        dnrm, dfn = P.corner_normals(PB, dfaces, dgroup, SMOOTH_DEG)
        if TESS_PARTS:
            zs = [p[2] for p, _, _ in sb]
            dfaces, dslot, dpart, dnrm = self.tessellate(PB, PJ, dfaces, dslot, dpart, dnrm, (min(zs), max(zs)))
            dgroup = [SMOOTH_GROUP.get(s, s) for s in dslot]
            dfn = [norm(cross(vsub(PB[f[1]], PB[f[0]]), vsub(PB[f[2]], PB[f[0]]))) for f in dfaces]
        # miroir : position (x -> -x) ; face miroir
        bypos = {}
        for i, p in enumerate(PB):
            bypos.setdefault(tuple(round(x, 4) for x in p), i)
        mpid = [bypos.get((round(-p[0], 4), round(p[1], 4), round(p[2], 4))) for p in PB]
        fkey = {}
        for fi, f in enumerate(dfaces):
            fkey.setdefault(frozenset(f), fi)
        mface = []
        for fi, f in enumerate(dfaces):
            m = frozenset(mpid[p] for p in f) if all(mpid[p] is not None for p in f) else None
            mface.append(fkey.get(m) if m is not None else None)
        canon = []
        for fi, f in enumerate(dfaces):
            cx = sum(PB[p][0] for p in f) / 3
            mf = mface[fi]
            canon.append(mf is None or cx > 1e-6 or (abs(cx) <= 1e-6 and fi <= mf))
        # 2. selle : positions de liaison, normales lissées par pièce (arêtes nettes au-delà de 50°)
        SPB = [p for p, _, _ in sb]
        sfaces = [(a, b, c) for a, b, c, s in self.saddle.faces]
        sslot = [SLOTS[s] for a, b, c, s in self.saddle.faces]
        snrm, sfn = P.corner_normals(SPB, sfaces, sslot, {s: 50.0 for s in set(sslot)})
        # faces de selle cachées (dessous posé sur la peau, tournées vers l'axe du corps ; pose de repos) :
        # peu de pixels
        SPR = [p for p, _ in self.saddle.verts]
        shidden = []
        for fi, f in enumerate(sfaces):
            a, b, c = (SPR[i] for i in f)
            n = norm(cross(vsub(b, a), vsub(c, a)))
            ctr = vmul(vadd(vadd(a, b), c), 1 / 3)
            axis = (0.0, self.saddle.axis_center(ctr[2]), ctr[2])
            shidden.append(dot(n, norm(vsub(ctr, axis))) < -0.6)
        # 3. îlots, densité, rangement
        charts = []
        dfids = [fi for fi in range(len(dfaces)) if canon[fi]]
        for ch in P.grow_charts(PB, dfaces, dfids, dfn, dgroup):
            ch["kind"] = "d"
            ch["dens"] = UV_DENSITY.get(ch["cls"], 1.0)
            charts.append(ch)
        scls = [("cache" if h else s) for s, h in zip(sslot, shidden)]
        for ch in P.grow_charts(SPB, sfaces, list(range(len(sfaces))), sfn, scls):
            ch["kind"] = "s"
            ch["dens"] = UV_DENSITY.get("selle_" + ch["cls"], 1.0)
            charts.append(ch)
        for ch in charts:
            P.orient_chart(ch)
        self.uv_scale, self.uv_fill = P.pack_charts(charts, TEX_W, TEX_H, UV_PAD)
        duv, suv = {}, {}
        for ch in charts:
            for fi, t in zip(ch["faces"], ch["uvpx"]):
                (duv if ch["kind"] == "d" else suv)[fi] = t
        for fi, f in enumerate(dfaces):     # côté replié : coins pris sur la face miroir
            if fi not in duv:
                mf = mface[fi]
                corner = {mpid[q]: uvq for q, uvq in zip(dfaces[mf], duv[mf])}
                duv[fi] = tuple(corner[p] for p in f)
        # 4. sommets finaux
        self.vsrc, self.uv, self.faces, self.face_slots = [], [], [], []
        vkey = {}
        pid_new = defaultdict(set)

        def vert(kind, pid, pos, joints, weights, n, uvpx, slot):
            uvn = (uvpx[0] / TEX_W, uvpx[1] / TEX_H)
            k = (kind, pid, tuple(round(x, 6) for x in uvn), tuple(round(x, 4) for x in n))
            if k not in vkey:
                vkey[k] = len(self.vsrc)
                self.vsrc.append((pos, n, joints, weights, SLOT[slot]))
                self.uv.append(uvn)
                if kind == "d":
                    pid_new[pid].add(vkey[k])
            return vkey[k]
        for fi, f in enumerate(dfaces):
            tri = tuple(vert("d", p, PB[p], PJ[p][0], PJ[p][1], dnrm[fi][k], duv[fi][k], dslot[fi])
                        for k, p in enumerate(f))
            self.faces.append(tri)
            self.face_slots.append(SLOT[dslot[fi]])
        # sommet source -> sommets finaux (même position : pieds et gueule ne changent pas)
        self.src_new = {i: pid_new[p] for i, p in enumerate(src_pid)}
        self.n_dragon_faces = len(self.faces)
        base = len(self.vsrc)
        for fi, f in enumerate(sfaces):
            tri = tuple(vert("s", p, SPB[p], sb[p][1], sb[p][2], snrm[fi][k], suv[fi][k], sslot[fi])
                        for k, p in enumerate(f))
            self.faces.append(tri)
            self.face_slots.append(SLOT[sslot[fi]])
        self.n_saddle_verts = len(self.vsrc) - base
        self.n_charts = len(charts)
        # 5. de quoi peindre : une entrée par face de l'atlas (faces du dragon côté gauche + selle)
        self.paint = dict(PB=PB, dfaces=dfaces, dnrm=dnrm, dslot=dslot, dpart=dpart, canon=canon,
                          duv=duv, SPB=SPB, sfaces=sfaces, snrm=snrm, sslot=sslot, suv=suv,
                          wing_bind=[i for i in range(len(dfaces)) if dpart[i] == "wing"],
                          joints_bind=self.joints_bind())

    def tessellate(self, PB, PJ, dfaces, dslot, dpart, dnrm, saddle_z):
        """Coupe en 4 les faces de peau du cou, de la queue, de la tête et du corps (hors de la selle) ; le
        milieu de chaque arête lisse est poussé sur la surface courbe que dessinent les normales des deux
        bouts (« Phong tessellation », facteur TESS_ALPHA) : silhouettes plus rondes. Les sommets d'origine
        ne bougent pas (pieds, gueule, selle : mêmes points) ; sur une arête vive ou au bord d'une face non
        coupée, le milieu reste sur l'arête (pas de fente)."""
        z0, z1 = saddle_z[0] - 0.12, saddle_z[1] + 0.12

        def wanted(fi):
            if dpart[fi] not in TESS_PARTS or dslot[fi] not in ("body", "dorsal", "belly"):
                return False
            if dpart[fi] in ("torso", "wingroot"):
                cz = sum(PB[p][2] for p in dfaces[fi]) / 3
                return not (z0 <= cz <= z1)
            return True
        sel = set(fi for fi in range(len(dfaces)) if wanted(fi))
        efaces = defaultdict(list)
        for fi, f in enumerate(dfaces):
            for k in range(3):
                a, b = f[k], f[(k + 1) % 3]
                efaces[(min(a, b), max(a, b))].append((fi, k))
        mids = {}

        def corner_n(fi, p):
            return dnrm[fi][dfaces[fi].index(p)]

        def midpoint(fi, k):
            f = dfaces[fi]
            a, b = f[k], f[(k + 1) % 3]
            e = (min(a, b), max(a, b))
            others = efaces[e]
            na, nb = corner_n(fi, e[0]), corner_n(fi, e[1])
            smooth = all(o in sel for o, _ in others) and all(
                dot(corner_n(o, e[0]), na) > 0.995 and dot(corner_n(o, e[1]), nb) > 0.995 for o, _ in others)
            key = e
            if key not in mids:
                A, B = PB[e[0]], PB[e[1]]
                m = vmul(vadd(A, B), 0.5)
                nm = norm(vadd(na, nb))
                if smooth:
                    sa = norm(tuple(sum(corner_n(o, e[0])[i] for o, _ in others) for i in range(3)))
                    sb_ = norm(tuple(sum(corner_n(o, e[1])[i] for o, _ in others) for i in range(3)))
                    pa = vsub(m, vmul(sa, dot(vsub(m, A), sa)))
                    pb = vsub(m, vmul(sb_, dot(vsub(m, B), sb_)))
                    m = vadd(vmul(m, 1 - TESS_ALPHA), vmul(vadd(pa, pb), 0.5 * TESS_ALPHA))
                    nm = norm(vadd(sa, sb_))
                w = defaultdict(float)
                for q in e:
                    for j, ww in zip(*PJ[q]):
                        if ww > 0:
                            w[j] += ww * 0.5
                best = sorted(w.items(), key=lambda kv: (-kv[1], kv[0]))[:4]
                tot = sum(x for _, x in best)
                joints = tuple(j for j, _ in best) + (0,) * (4 - len(best))
                weights = tuple(x / tot for _, x in best) + (0.0,) * (4 - len(best))
                mids[key] = (len(PB), nm)
                PB.append(m)
                PJ.append((joints, weights))
            pid, nm = mids[key]
            return pid, (nm if smooth else norm(vadd(na, nb)))
        nf, ns, npart, nn = [], [], [], []
        for fi, f in enumerate(dfaces):
            if fi not in sel:
                nf.append(f); ns.append(dslot[fi]); npart.append(dpart[fi]); nn.append(dnrm[fi])
                continue
            (mab, nab), (mbc, nbc), (mca, nca) = midpoint(fi, 0), midpoint(fi, 1), midpoint(fi, 2)
            a, b, c = f
            na, nb, nc = dnrm[fi]
            for tri, tn in (((a, mab, mca), (na, nab, nca)), ((mab, b, mbc), (nab, nb, nbc)),
                            ((mca, mbc, c), (nca, nbc, nc)), ((mab, mbc, mca), (nab, nbc, nca))):
                nf.append(tri); ns.append(dslot[fi]); npart.append(dpart[fi]); nn.append(tn)
        self.n_tess = len(sel)
        return nf, ns, npart, nn

    def joints_bind(self):
        """Position de chaque os nommé dans la pose de liaison (inverse de sa matrice de liaison)."""
        out = {}
        for k, j in enumerate(self.d.skin_joints):
            m = inv_affine(self.d.ibm[k])
            out[self.d.names[j]] = (m[12], m[13], m[14])
        return out

    def saddle_center_z(self):
        """Centre du siège : juste derrière la racine des ailes."""
        d = self.d
        W = d.world(d.pose(None, 0))
        root = W[d.node("Body.002_L")]
        return root[14] - 0.36 * PZ_HUMAN / self.S

    def frame(self, local):
        """Positions et normales (repère source) de tous les sommets pour une pose ; + selle et gueule."""
        d = self.d
        W = d.world(local)
        jm = d.joint_mats(W)
        P, N = [], []
        cache = {}
        for pb, nb, joints, weights, s in self.vsrc:
            k = (joints, weights)
            m = cache.get(k)
            if m is None:
                m = cache[k] = blend(jm, joints, weights)
            P.append(xf(m, pb))
            N.append(norm(xd(m, nb)))
        sp, sj, sw = self.saddle_bind
        saddle = xf(blend(jm, sj, sw), sp)
        up_jaw, low_jaw, snout = W[d.node("Head.Tip")], W[d.node("Head.downTip")], W[d.node("Head.002")]
        a = (up_jaw[12], up_jaw[13], up_jaw[14])
        b = (low_jaw[12], low_jaw[13], low_jaw[14])
        h = (snout[12], snout[13], snout[14])
        fwd = norm(vsub(a, h))
        mid = lerp(a, b, 0.5)
        tip = max(dot(vsub(P[i], mid), fwd) for i in self.jaw_verts)    # bout du museau
        mouth = vadd(mid, vmul(fwd, tip + 0.05))                          # juste devant la gueule
        return P, N, saddle, mouth, W

    def feet_min(self, P):
        """Hauteur du plus bas des pieds."""
        return min(P[i][1] for i in self.foot_verts)


# ---------------------------------------------------------------- les images de chaque animation
class Frame:
    """Une image figée, dans le repère du .glb (cases) : +X avant, +Y haut, -Z gauche ; origine au sol."""

    def __init__(self, anim, index, name, pos, nrm, saddle, mouth):
        self.anim, self.index, self.name = anim, index, name
        self.pos, self.nrm = pos, nrm
        self.saddle, self.mouth = saddle, mouth


def sample_times(d, clip, n, loop):
    dur = d.anims[clip][1]
    if loop:
        return [(dur * k / n, k / n) for k in range(n)], n / dur
    return [(dur * k / (n - 1), k / (n - 1)) for k in range(n)], (n - 1) / dur


def build_frames(d, rig, only=None):
    """Toutes les images (ou seulement celles de « only » : {anim: [indices]}). Renvoie (images, infos)."""
    raw = {}
    info = {}
    for anim, clip, n, loop in ANIMS:
        if only is not None and anim not in only:
            continue
        times, fps = sample_times(d, clip, n, loop)
        if anim == "glide":                      # ailes ouvertes à plat (début du vol battu)
            times, fps = [(0.0, k / n) for k in range(n)], 1.0
        info[anim] = (fps, loop)
        lst = []
        for k, (t, frac) in enumerate(times):
            if only is not None and only[anim] is not None and k not in only[anim]:
                continue
            local = animated_pose(d, anim, clip, t, frac)
            P, N, saddle, mouth, W = rig.frame(local)
            lst.append((k, frac, P, N, saddle, mouth, rig.feet_min(P)))
        raw[anim] = lst
    return raw, info


def normalise(rig, raw, ref=None):
    """Passe au repère du jeu : échelle (envergure 8 cases), origine au sol sous la selle au repos.
    ref = (Z0, décalages) déjà calculés (pour ne refaire qu'une image)."""
    S = rig.S
    if ref is None:
        idle0 = raw["idle"][0]
        Z0 = idle0[4][2]
        lift = {}
        ground = {a: -min(f[6] for f in raw[a]) for a in raw if a in ("idle", "attack")}
        for a in raw:
            if a in ground:
                lift[a] = ground[a]
            elif a == "takeoff":
                lift[a] = -raw[a][0][6]
            else:
                lift[a] = ground["idle"]
        ref = (Z0, lift)
    Z0, lift = ref
    frames = {}
    for a, lst in raw.items():
        out = []
        for k, frac, P, N, saddle, mouth, feet in lst:
            bob = 0.06 * math.sin(2 * math.pi * (frac - 0.65)) if a == "fly" else 0.0
            off = lift[a]

            def tr(p):
                return ((p[2] - Z0) * S, (p[1] + off) * S + bob, -p[0] * S)
            pos = [tr(p) for p in P]
            nrm = [(n[2], n[1], -n[0]) for n in N]
            out.append(Frame(a, k, f"DBLF_{a}_{k:02d}", pos, nrm, tr(saddle), tr(mouth)))
        frames[a] = out
    return frames, ref


def contract_point(p):
    """Repère du .glb -> repère du contrat Lua : x avant (cases), y gauche (cases), z haut (étages)."""
    return (p[0], -p[2], p[1] / LEVEL)


# ---------------------------------------------------------------- écriture et vérification des .glb
def f32(x):
    return struct.unpack("<f", struct.pack("<f", x))[0]


def glb_bytes(name, pos, nrm, uv, faces):
    nv = len(pos)
    itype, ifmt, isize = (5123, "H", 2) if nv < 65536 else (5125, "I", 4)
    pb = b"".join(struct.pack("<3f", *p) for p in pos)
    nb = b"".join(struct.pack("<3f", *n) for n in nrm)
    ub = b"".join(struct.pack("<2f", *t) for t in uv)
    ib = b"".join(struct.pack("<3" + ifmt, *f) for f in faces)
    views, blob = [], b""
    for data, target in ((pb, 34962), (nb, 34962), (ub, 34962), (ib, 34963)):
        while len(blob) % 4:
            blob += b"\x00"
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data), "target": target})
        blob += data
    while len(blob) % 4:
        blob += b"\x00"
    p32 = [tuple(f32(c) for c in p) for p in pos]
    mn = [min(p[k] for p in p32) for k in range(3)]
    mx = [max(p[k] for p in p32) for k in range(3)]
    js = {
        "asset": {"version": "2.0", "generator": "make_dragon3d.py (Dragon Bloodline)",
                  "copyright": "Dragon : bocdagla (CC BY), modifié ; selle : Dragon Bloodline"},
        "scene": 0,
        "scenes": [{"name": "Scene", "nodes": [0]}],
        "nodes": [{"name": name, "mesh": 0}],
        "meshes": [{"name": name, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                                                   "indices": 3, "material": 0, "mode": 4}]}],
        "materials": [{"name": "DBL_Dragon", "doubleSided": True,
                       "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0,
                                                "roughnessFactor": 1.0}}],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": nv, "type": "VEC3", "min": mn, "max": mx},
            {"bufferView": 1, "componentType": 5126, "count": nv, "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": nv, "type": "VEC2"},
            {"bufferView": 3, "componentType": itype, "count": len(faces) * 3, "type": "SCALAR"},
        ],
        "bufferViews": views,
        "buffers": [{"byteLength": len(blob)}],
    }
    jb = json.dumps(js, separators=(",", ":")).encode("utf-8")
    while len(jb) % 4:
        jb += b" "
    total = 12 + 8 + len(jb) + 8 + len(blob)
    return (b"glTF" + struct.pack("<II", 2, total) + struct.pack("<II", len(jb), 0x4E4F534A) + jb
            + struct.pack("<II", len(blob), 0x004E4942) + blob)


def check_glb(path, pos, faces):
    """Relit le fichier avec notre lecteur et le confronte à la spécification glTF 2.0 (format binaire)."""
    data = open(path, "rb").read()
    err = []
    if data[:4] != b"glTF" or struct.unpack_from("<I", data, 4)[0] != 2:
        err.append("en-tête")
    if struct.unpack_from("<I", data, 8)[0] != len(data):
        err.append("longueur totale")
    jl, jt = struct.unpack_from("<II", data, 12)
    if jt != 0x4E4F534A or jl % 4:
        err.append("morceau JSON (type ou alignement sur 4 octets)")
    bl, bt = struct.unpack_from("<II", data, 20 + jl)
    if bt != 0x004E4942 or bl % 4 or 28 + jl + bl != len(data):
        err.append("morceau BIN (type, alignement ou longueur)")
    js, binc = read_glb(path)
    if js.get("asset", {}).get("version") != "2.0":
        err.append("asset.version")
    buf = js["buffers"][0]["byteLength"]
    if not (buf <= len(binc) < buf + 4):
        err.append("buffers[0].byteLength")
    for i, v in enumerate(js["bufferViews"]):
        if v["byteOffset"] % 4 or v["byteOffset"] + v["byteLength"] > buf:
            err.append(f"bufferView {i}")
    prim = js["meshes"][0]["primitives"][0]
    if len(js["meshes"]) != 1 or len(js["meshes"][0]["primitives"]) != 1 or len(js["materials"]) != 1:
        err.append("un seul maillage, une seule primitive, une seule matière")
    acc = js["accessors"]
    for i, a in enumerate(acc):
        need = COMP_SIZE[a["componentType"]] * TYPE_N[a["type"]] * a["count"]
        if a.get("byteOffset", 0) + need > js["bufferViews"][a["bufferView"]]["byteLength"]:
            err.append(f"accessor {i} dépasse sa vue")
    P = read_accessor(js, binc, prim["attributes"]["POSITION"])
    N = read_accessor(js, binc, prim["attributes"]["NORMAL"])
    T = read_accessor(js, binc, prim["attributes"]["TEXCOORD_0"])
    I = [i[0] for i in read_accessor(js, binc, prim["indices"])]
    pa = acc[prim["attributes"]["POSITION"]]
    if pa.get("min") != [min(p[k] for p in P) for k in range(3)] or pa.get("max") != [max(p[k] for p in P) for k in range(3)]:
        err.append("POSITION min/max")
    if not (len(P) == len(N) == len(T)):
        err.append("nombre de sommets des attributs")
    if len(I) % 3 or max(I) >= len(P):
        err.append("indices")
    if any(abs(math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) - 1) > 2e-3 for n in N):
        err.append("normales non unitaires")
    if any(not (0 <= t[0] <= 1 and 0 <= t[1] <= 1) for t in T):
        err.append("UV hors de [0, 1]")
    if any(x != x for p in P for x in p):
        err.append("NaN")
    if any(abs(a - f32(b)) > 1e-6 for p, q in zip(P, pos) for a, b in zip(p, q)):
        err.append("positions relues différentes")
    if [tuple(I[k:k + 3]) for k in range(0, len(I), 3)] != [tuple(f) for f in faces]:
        err.append("faces relues différentes")
    if err:
        raise RuntimeError(f"{path} : " + ", ".join(err))
    return len(data)


# ---------------------------------------------------------------- texture, icône
def palette_colors(name):
    cols = dict(SADDLE_COLORS)
    if name == "rouge":
        cols.update(PALETTES["rouge"])
        return cols
    w, h, px = read_png(os.path.join(SRC_DIR, ORIG_PALETTES[name]))

    def cell(x, y):
        o = ((y * h // 4) * w + x * w // 4) * 4
        return tuple(px[o:o + 3])
    body = cell(2, 2)
    cols.update({"body": body, "dorsal": tuple(int(c * 0.75) for c in body),
                 "belly": tuple(min(255, int(c * 1.35 + 10)) for c in body), "membrane": cell(0, 1),
                 "wingbone": body, "horn": cell(0, 0), "claw": cell(0, 0), "eye": cell(0, 3), "mouth": cell(0, 1)})
    return cols


def paint_palette(name):
    """Palette de peinture : rouille (par défaut) ou tirée d'une palette d'origine du modèle."""
    return P.PALETTE_ROUILLE if name == "rouge" else P.palette_from(palette_colors(name))


class Texture:
    """Image RVB lue comme le jeu la lit : UV (0, 0) = coin haut gauche, filtrage bilinéaire."""

    def __init__(self, w, h, rgb):
        self.w, self.h, self.rgb = w, h, rgb

    @classmethod
    def load(cls, path):
        w, h, px = read_png(path)
        rgb = bytearray(w * h * 3)
        for i in range(w * h):
            rgb[i * 3:i * 3 + 3] = px[i * 4:i * 4 + 3]
        return cls(w, h, rgb)

    def sample(self, u, v):
        w, h, d = self.w, self.h, self.rgb
        x = u * w - 0.5
        y = v * h - 0.5
        x = 0.0 if x < 0 else (w - 1.0 if x > w - 1 else x)
        y = 0.0 if y < 0 else (h - 1.0 if y > h - 1 else y)
        ix, iy = int(x), int(y)
        fx, fy = x - ix, y - iy
        ix2, iy2 = min(ix + 1, w - 1), min(iy + 1, h - 1)
        a = (iy * w + ix) * 3; b = (iy * w + ix2) * 3; c = (iy2 * w + ix) * 3; e = (iy2 * w + ix2) * 3
        return tuple((d[a + k] * (1 - fx) + d[b + k] * fx) * (1 - fy) + (d[c + k] * (1 - fx) + d[e + k] * fx) * fy
                     for k in range(3))


class Skin:
    """La texture et les UV des sommets : à passer à scene_tris à la place des couleurs par rôle."""

    def __init__(self, tex, uv):
        self.tex, self.uv = tex, uv


# ---------------------------------------------------------------- texture du dragon retravaillé (0.7)
def atlas_fingerprint(rig):
    """Empreinte de l'atlas (UV, faces, rôles) : les cartes cuites par Blender ne valent que pour cet atlas."""
    h = hashlib.sha256()
    h.update(json.dumps([[round(u, 6), round(v, 6)] for u, v in rig.uv], separators=(",", ":")).encode())
    h.update(json.dumps([list(f) for f in rig.faces], separators=(",", ":")).encode())
    h.update(json.dumps(list(rig.face_slots), separators=(",", ":")).encode())
    return h.hexdigest()


def scaled_paint(rig, k):
    """rig.paint pour une texture k fois plus fine que l'atlas (mêmes UV normalisées, pixels × k)."""
    pt = dict(rig.paint)
    pt["duv"] = {fi: tuple((u * k, v * k) for u, v in t) for fi, t in rig.paint["duv"].items()}
    pt["suv"] = {fi: tuple((u * k, v * k) for u, v in t) for fi, t in rig.paint["suv"].items()}
    return pt


def baked_light(rig, prep, bake_json=RETOUCHE_BAKE):
    """Facteur de lumière (R, V, B) de chaque pixel peint (prep = prepare_texture(..., occlusion=False)), avec les
    cartes cuites par Blender (docs/outils/beau/blender_cuisson.py) et sa formule :
      ciel E0 = a + 2/3 b n_haut (b moins fort sur les ailes : on voit leurs deux faces), borné ;
      ao = part du ciel vue (carte « ombre ») -> teinte(ao) = 0,45 + 0,55 ao^1,2, ombres un peu plus chaudes
      (comme l'occlusion de dragon_peinture.py) ; relief des écailles (carte « relief »), borné.
    Facteur = E0 × teinte(ao) × relief."""
    with open(bake_json) as fh:
        info = json.load(fh)
    if info["atlas"] != atlas_fingerprint(rig):
        sys.exit("cartes cuites faites pour un autre atlas : refaire la cuisson "
                 "(python3 -I -B docs/outils/beau/fabriquer.py . cuisson)")
    W, H = prep["W"], prep["H"]
    maps = {}
    for key in ("ombre", "relief"):
        w, h, px = read_png(os.path.join(os.path.dirname(bake_json), info["cartes"][key]))
        if (w, h) != (W, H):
            sys.exit(f"carte cuite « {key} » : {w} x {h} au lieu de {W} x {H}")
        maps[key] = px[0::4]
    f = info["formule"]
    a, b, bw = f["ciel_a"], f["ciel_b"], f["ciel_b_ailes"]
    e0min, e0max, rmin, rmax = f["e0_min"], f["e0_max"], f["relief_min"], f["relief_max"]
    ombre, relief = maps["ombre"], maps["relief"]
    ny, wing = prep["ny"], prep["wing"]
    out = []
    for k, i in enumerate(prep["idx"]):
        e0 = a + 2.0 / 3.0 * (bw if wing[k] else b) * ny[k]
        e0 = e0min if e0 < e0min else (e0max if e0 > e0max else e0)
        ao = ombre[i] / 255.0
        g = e0 * (0.45 + 0.55 * ao ** 1.2) * (rmin + (rmax - rmin) * relief[i] / 255.0)
        out.append((g, g * (0.93 + 0.07 * ao), g * (0.88 + 0.12 * ao)))
    return out


def lit_texture(rgb, prep, light):
    """Texture peinte (sans occlusion) × lumière cuite, pixel par pixel ; le fond (hors îlots) ne change pas."""
    out = bytearray(rgb)
    for (fr, fg, fb), i in zip(light, prep["idx"]):
        o = i * 3
        out[o] = min(255, int(rgb[o] * fr + 0.5))
        out[o + 1] = min(255, int(rgb[o + 1] * fg + 0.5))
        out[o + 2] = min(255, int(rgb[o + 2] * fb + 0.5))
    return out


# Lumière des objets 3D posés dans le monde (ItemModelRenderer, vérifié dans le code du jeu 42) :
# ambiance = 0,4 x lumière de la case ; une lumière = 0,375 x lumière de la case, venant du vecteur
# (0, 5, -2) tourné avec le modèle (d'en haut, un peu du côté gauche du dragon) ; basicEffect.frag :
# couleur = texture x min(1, ambiance + somme des lumières x max(0, n . l)), sans reflet. Les deux faces
# des triangles sont dessinées avec la même normale.
GAME_AMBIENT, GAME_KEY = 0.4, 0.375
GAME_LIGHT_DIR = norm((0.0, 2.0, 5.0))       # repère du dragon : (avant, gauche, haut)
LIGHTING = {"case": (1.0, 1.0, 1.0), "expo": 1.0}   # lumière de la case (jour = 1) et exposition des images


def scene_tris(frame, faces, slots, cols, heading, origin=None, extra=None, lighting=None):
    """Triangles (monde du jeu, relatifs à origin). cols = couleurs par rôle (ancien dessin, couleurs
    ombrées par sommet) ou un Skin (texture + UV, lumière du jeu calculée à chaque pixel)."""
    o = origin if origin is not None else frame.saddle
    tris = []
    P_ = [to_world((p[0] - o[0], -(p[2] - o[2]), p[1] - o[1]), heading) for p in frame.pos]
    N = [to_world((n[0], -n[2], n[1]), heading) for n in frame.nrm]
    if isinstance(cols, Skin):
        lt = dict(LIGHTING, **(lighting or {}))
        lw = to_world(GAME_LIGHT_DIR, heading)
        lit = (cols.tex, lw, (tuple(lt["case"]), lt["expo"]))
        uv = cols.uv
        for a, b, c in faces:
            tris.append((P_[a], P_[b], P_[c], None, (uv[a], uv[b], uv[c]), (N[a], N[b], N[c]), lit))
    else:
        for (a, b, c), s in zip(faces, slots):
            col = cols[SLOTS[s]]
            A, B, C = P_[a], P_[b], P_[c]
            g = cross(vsub(B, A), vsub(C, A))
            flip = -1.0 if dot(g, CAM) < 0 else 1.0
            ks = [shade(col, vmul(N[i], flip)) for i in (a, b, c)]
            tris.append((A, B, C, ks))
    for A, B, C, col in (extra or []):
        g = norm(cross(vsub(B, A), vsub(C, A)))
        if dot(g, CAM) < 0:
            g = vmul(g, -1)
        k = shade(col, g)
        tris.append((A, B, C, [k, k, k]))
    return tris


def shade_tex(t, w0, w1, w2):
    """Couleur d'un pixel d'un triangle texturé, comme basicEffect.frag (sans reflet ni bord éclairé)."""
    (ua, va), (ub, vb), (uc, vc) = t[4]
    na, nb, nc = t[5]
    tex, lw, L = t[6]
    col = tex.sample(ua * w0 + ub * w1 + uc * w2, va * w0 + vb * w1 + vc * w2)
    nx = na[0] * w0 + nb[0] * w1 + nc[0] * w2
    ny = na[1] * w0 + nb[1] * w1 + nc[1] * w2
    nz = na[2] * w0 + nb[2] * w1 + nc[2] * w2
    ln = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
    d = (nx * lw[0] + ny * lw[1] + nz * lw[2]) / ln
    k = GAME_AMBIENT + GAME_KEY * (d if d > 0 else 0.0)
    L, e = L
    return (col[0] * min(1.0, k * L[0]) * e, col[1] * min(1.0, k * L[1]) * e, col[2] * min(1.0, k * L[2]) * e)


# ---------------------------------------------------------------- dessin (images 2D, aperçus, affiche)
SQ2 = math.sqrt(0.5)
SIN30, COS30 = 0.5, math.sqrt(3) / 2
CAM = (SQ2 * COS30, SQ2 * COS30, SIN30)               # vers la caméra (monde du jeu : x est, y sud, z haut)
LEFT_SCREEN = (-SQ2, SQ2, 0.0)
LIGHT = norm(vadd(vadd(vmul(CAM, 0.25), (0, 0, 1.0)), vmul(LEFT_SCREEN, 0.45)))
HALF = norm(vadd(LIGHT, CAM))
OUTLINE = (26, 8, 10)


def to_world(p, heading_deg):
    """Repère du dragon (avant, gauche, haut ; cases) -> monde du jeu pour un cap donné (0 = est, 90 = sud)."""
    a = math.radians(heading_deg)
    hx, hy = math.cos(a), math.sin(a)
    lx, ly = hy, -hx
    return (p[0] * hx + p[1] * lx, p[0] * hy + p[1] * ly, p[2])


def project(w):
    s = (w[0] + w[1]) * SQ2
    return ((w[0] - w[1]) * SQ2, s * SIN30 - w[2] * COS30, s * COS30 + w[2] * SIN30)


def shade(c, n):
    dif = max(0.0, dot(n, LIGHT))
    amb = 0.42 + 0.10 * n[2]
    rim = 0.18 * (1 - max(0.0, dot(n, CAM))) ** 3
    spec = 0.16 * max(0.0, dot(n, HALF)) ** 20
    k = amb + 0.70 * dif
    return tuple(min(255.0, c[i] * k + rim * (255, 190, 140)[i] + spec * 255) for i in range(3))


def rasterize(tris, W, H, ox, oy, sc):
    """Tampon de profondeur, puis couleur des seuls pixels visibles (triangle et coordonnées gardés)."""
    INF = -1e9
    zbuf = [INF] * (W * H)
    tbuf = [-1] * (W * H)
    wb0 = [0.0] * (W * H)
    wb1 = [0.0] * (W * H)
    for ti, t in enumerate(tris):
        pts = []
        for p in t[:3]:
            u, v, dep = project(p)
            pts.append((ox + u * sc, oy + v * sc, dep))
        (x0, y0, d0), (x1, y1, d1), (x2, y2, d2) = pts
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        inv = 1.0 / area
        xmin = max(0, int(math.floor(min(x0, x1, x2))))
        xmax = min(W - 1, int(math.ceil(max(x0, x1, x2))))
        ymin = max(0, int(math.floor(min(y0, y1, y2))))
        ymax = min(H - 1, int(math.ceil(max(y0, y1, y2))))
        for y in range(ymin, ymax + 1):
            py = y + 0.5
            row = y * W
            for x in range(xmin, xmax + 1):
                px = x + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) * inv
                if w0 < 0: continue
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) * inv
                if w1 < 0: continue
                w2 = 1.0 - w0 - w1
                if w2 < 0: continue
                dep = w0 * d0 + w1 * d1 + w2 * d2
                i = row + x
                if dep > zbuf[i]:
                    zbuf[i] = dep
                    tbuf[i] = ti; wb0[i] = w0; wb1[i] = w1
    cbuf = [None] * (W * H)
    for i in range(W * H):
        ti = tbuf[i]
        if ti < 0:
            continue
        t = tris[ti]
        w0, w1 = wb0[i], wb1[i]
        w2 = 1.0 - w0 - w1
        ks = t[3]
        if ks is None:
            cbuf[i] = shade_tex(t, w0, w1, w2)
        else:
            k0, k1, k2 = ks
            cbuf[i] = (w0 * k0[0] + w1 * k1[0] + w2 * k2[0], w0 * k0[1] + w1 * k1[1] + w2 * k2[1],
                       w0 * k0[2] + w1 * k1[2] + w2 * k2[2])
    return cbuf


def bounds(tris):
    us, vs = [], []
    for t in tris:
        for p in t[:3]:
            u, v, _ = project(p)
            us.append(u); vs.append(v)
    return min(us), max(us), min(vs), max(vs)


def render(tris, K, ss=2, margin=3, outline=True, box=None):
    """Image RVBA (lignes de tuples) ; l'origine des triangles (0, 0, 0) tombe en (ax, ay) pixels."""
    umin, umax, vmin, vmax = box or bounds(tris)
    w = int(math.ceil((umax - umin) * K)) + 2 * margin
    h = int(math.ceil((vmax - vmin) * K)) + 2 * margin
    ax, ay = margin - umin * K, margin - vmin * K
    W, H = w * ss, h * ss
    cbuf = rasterize(tris, W, H, ax * ss, ay * ss, K * ss)
    img = []
    for y in range(h):
        row = []
        for x in range(w):
            r = g = b = 0.0
            n = 0
            for j in range(ss):
                base = (y * ss + j) * W + x * ss
                for i in range(ss):
                    c = cbuf[base + i]
                    if c is not None:
                        r += c[0]; g += c[1]; b += c[2]; n += 1
            row.append((r / n, g / n, b / n, n / (ss * ss)) if n else (0.0, 0.0, 0.0, 0.0))
        img.append(row)
    if outline:
        img = add_outline(img)
    out = [[(min(255, int(r + 0.5)), min(255, int(g + 0.5)), min(255, int(b + 0.5)), int(a * 255 + 0.5))
            for r, g, b, a in row] for row in img]
    return out, ax, ay


def add_outline(img):
    """Contour sombre d'un pixel (lisible sur l'herbe comme sur la route)."""
    h, w = len(img), len(img[0])
    out = [row[:] for row in img]
    for y in range(h):
        for x in range(w):
            a = img[y][x][3]
            if a >= 0.999:
                continue
            m = 0.0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h:
                    m = max(m, img[yy][xx][3] * (1.0 if dx == 0 or dy == 0 else 0.6))
            oa = m * 0.85
            if oa > a:
                r, g, b, _ = img[y][x]
                k = a / oa if oa > 0 else 0
                out[y][x] = (r * k + OUTLINE[0] * (1 - k), g * k + OUTLINE[1] * (1 - k), b * k + OUTLINE[2] * (1 - k), oa)
    return out


def img_bytes(img):
    return bytearray(c for row in img for p in row for c in p)


def save_img(path, img):
    write_png(path, len(img[0]), len(img), img_bytes(img))


# ---------------------------------------------------------------- fichiers du jeu
def write_text(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", newline="\n", encoding="utf-8") as f:
        f.write(text)


def robe_suffix(letter):
    """Suffixe des modèles d'une robe : rien pour la Rouille (noms de la 0.3), « _<lettre> » sinon."""
    return "" if letter == "R" else "_" + letter


def model_scripts(frames, robes=None):
    """Un modèle par image et par robe : même maillage (.glb, chargé une fois par le jeu pour toutes les
    textures : AssetManager.load rend l'asset déjà chargé), texture de la robe. robes = [(lettre, texture)]."""
    robes = robes or [("R", "DBL_Dragon")]
    L = ["/*",
         "    Dragon Bloodline : le dragon en 3D, une image = un modèle immobile (fichier généré par",
         "    make_dragon3d.py, ne pas modifier à la main).",
         "    1 unité du .glb = 1 case : le jeu agrandit les modèles d'objets de 1,5 et undoCoreScale",
         "    (ModelScript.Load) multiplie scale par 2/3. Texture : une par robe (atlas peint, mêmes UV) ;",
         "    le modèle d'une robe s'appelle <image>_<lettre> (sans suffixe : la Rouille des collines). Le Lua le",
         "    choisit avec item:setWorldStaticModel (DBL_Render.lua) ; l'objet caché reste le même.",
         "*/",
         f"module {MODULE}", "{"]
    for letter, tex in robes:
        for f in frames:
            L += [f"    model {f.name}{robe_suffix(letter)}", "    {",
                  f"        mesh = {MODULE}/{f.name},",
                  f"        texture = {MODULE}/{tex},",
                  "        static = true,",
                  "        scale = 1.0,",
                  "        undoCoreScale = true,",
                  "    }", ""]
    L += ["}", ""]
    return "\n".join(L)


def item_scripts(frames):
    L = ["/*",
         "    Dragon Bloodline : objets cachés, un par image du dragon 3D (fichier généré par make_dragon3d.py).",
         "    Ils ne servent qu'à dessiner le dragon avec Render3DItem (WorldStaticModel = le modèle de l'image).",
         "    Aucune table de butin ne les cite : ils n'apparaissent jamais dans le monde.",
         "    Hidden = true (0.6) : absents de la liste des objets du mode debug et des listes du jeu, comme les",
         "    objets techniques du jeu ; ni la création (InventoryItemFactory) ni le dessin 3D ne lisent ce drapeau.",
         "*/",
         f"module {MODULE}", "{"]
    for f in frames:
        L += [f"    item {f.name}", "    {",
              "        ItemType = base:normal,",
              "        Weight = 0,",
              "        Icon = DBL_Dragon,",
              f"        WorldStaticModel = {MODULE}.{f.name},",
              "        Hidden = true,",
              "    }", ""]
    L += ["}", ""]
    return "\n".join(L)


def lua_num(x):
    s = f"{x:.3f}"
    return "0.000" if s == "-0.000" else s


def model_data(frames_by_anim, info, idle_saddle, robes=None):
    L = ["-- Fichier généré par make_dragon3d.py : ne pas modifier à la main.",
         "-- Le dragon 3D : animations (une image = un objet caché dessiné par Render3DItem), et pour chaque",
         "-- image la selle (hanches du cavalier = position du joueur) et la gueule (sortie du feu).",
         "-- Points relatifs à l'ORIGINE du modèle telle que le jeu la dessine (Render3DItem x, y, z) :",
         "--   x = cases vers l'avant (la tête), y = cases vers la GAUCHE du dragon, z = étages vers le haut",
         "--   (1 étage = 2,449 cases). Origine : au sol, à la verticale de la selle au repos.",
         "-- Rotation : rot = (yawOffsetDeg + yawSign * cap) ramené entre 0 et 360 (rot >= 0 obligatoire :",
         "-- avec rot < 0 le jeu prend les rotations de l'objet), cap = math.deg(math.atan2(dy, dx)), monde du jeu",
         "-- (x vers l'est, y vers le sud). Voir docs/modele3d.md.",
         "DragonBloodline = DragonBloodline or {}",
         "DragonBloodline.MODEL = {",
         "    anims = {  -- each: fps, loop, frames = list of item full types in play order"]
    for anim, clip, n, loop in ANIMS:
        if anim not in frames_by_anim:
            continue
        fps, lp = info[anim]
        names = ", ".join(f'"{MODULE}.{f.name}"' for f in frames_by_anim[anim])
        L.append(f"        {anim} = {{ fps = {fps:.2f}, loop = {'true' if lp else 'false'}, frames = {{ {names} }} }},")
    L += ["    },",
          "    points = {"]
    for anim, clip, n, loop in ANIMS:
        for f in frames_by_anim.get(anim, []):
            s = contract_point(f.saddle)
            m = contract_point(f.mouth)
            L.append(f'        ["{MODULE}.{f.name}"] = {{ saddle = {{ x = {lua_num(s[0])}, y = {lua_num(s[1])}, z = {lua_num(s[2])} }}, '
                     f'mouth = {{ x = {lua_num(m[0])}, y = {lua_num(m[1])}, z = {lua_num(m[2])} }} }},')
    L += ["    },"]
    letters = [r[0] for r in (robes or [("R", "DBL_Dragon")])]
    L.append("    robeModels = { " + ", ".join(f'{k} = "{robe_suffix(k)}"' for k in letters)
             + " },  -- model name = frame item name .. suffix (DBL_Models3D.txt)")
    L += ["    yawOffsetDeg = 0, yawSign = 1,   -- Render3DItem rotation = yawOffsetDeg + yawSign * headingDeg",
          f"    wingspan = {WINGSPAN:.1f},        -- tiles, for the 2D ground shadow",
          f"    saddleHeightIdle = {lua_num(contract_point(idle_saddle)[2])},  -- levels above the ground, idle pose",
          "}", ""]
    return "\n".join(L)


# images 2D de secours : quelles images, dans quel ordre
SPRITE_SET = {"fly": 6, "glide": 1, "idle": 1, "takeoff": 1}
SPRITE_K = 48          # pixels par case


def sprite_pick(frames_by_anim):
    pick = {}
    fly = frames_by_anim["fly"]
    pick["fly"] = [fly[round(i * len(fly) / SPRITE_SET["fly"]) % len(fly)] for i in range(SPRITE_SET["fly"])]
    pick["glide"] = [frames_by_anim["glide"][0]]
    pick["idle"] = [frames_by_anim["idle"][0]]
    tk = frames_by_anim["takeoff"]   # ailes levées : l'image où le bout des ailes monte le plus haut
    pick["takeoff"] = [max(tk, key=lambda f: max(p[1] for p in f.pos))]
    return pick


def sprite_job(args):
    path, frame, faces, slots, cols, d = args
    tris = scene_tris(frame, faces, slots, cols, 45.0 * d)
    img, ax, ay = render(tris, SPRITE_K)
    with open(path, "wb") as fh:     # PNG en palette (256 couleurs + transparence) : 3 fois plus léger
        fh.write(P.png_indexed_bytes(len(img[0]), len(img), img_bytes(img)))
    return len(img[0]), len(img), ax, ay


def sprite_data(table):
    L = ["-- Fichier généré par make_dragon3d.py : ne pas modifier à la main.",
         "-- Images 2D de secours du dragon (si l'option « objets 3D au sol » est coupée) : taille de chaque",
         "-- image et ancrage (ax, ay) = la SELLE, en pixels. Fichiers media/textures/DragonBloodline/",
         "-- DBL_<anim>_<i>_<dir>.png ; dir 0 = est, puis sens horaire (1 = sud-est, 2 = sud...).",
         "DragonBloodline = DragonBloodline or {}",
         "DragonBloodline.SPRITES = {",
         f"    pxPerMeter = {SPRITE_K},     -- pixels par case dans les images",
         f"    wingspan = {WINGSPAN:.1f},",
         "    anims = {"]
    for anim in ("fly", "glide", "idle", "takeoff"):
        L.append(f"        {anim} = {{")
        for i, dirs in enumerate(table[anim], 1):
            L.append(f"            [{i}] = {{")
            for d in range(8):
                w, h, ax, ay = dirs[d]
                L.append(f"                [{d}] = {{ w = {w}, h = {h}, ax = {ax:.1f}, ay = {ay:.1f} }},")
            L.append("            },")
        L.append("        },")
    L += ["    },", "}", ""]
    return "\n".join(L)


# ---------------------------------------------------------------- planche d'aperçu
def paste(bg, W, img, ox, oy):
    for y, row in enumerate(img):
        yy = oy + y
        if yy < 0 or yy * W >= len(bg) // 3:
            continue
        for x, p in enumerate(row):
            xx = ox + x
            if p[3] and 0 <= xx < W:
                a = p[3] / 255
                o = (yy * W + xx) * 3
                bg[o:o + 3] = bytes(int(bg[o + i] * (1 - a) + p[i] * a) for i in range(3))


def preview_job(args):
    """Rend une image ; avec crop = (demi-largeur, demi-hauteur), ne garde qu'une fenêtre autour de la selle."""
    frame, faces, slots, cols, heading, K, origin = args[:7]
    tris = scene_tris(frame, faces, slots, cols, heading, origin=origin)
    img, ax, ay = render(tris, K, outline=True)
    if len(args) > 7:
        hw, hh = args[7]
        x0, y0 = int(ax) - hw, int(ay) - int(hh * 0.75)
        img = [[img[y][x] if 0 <= y < len(img) and 0 <= x < len(img[0]) else (0, 0, 0, 0)
                for x in range(x0, x0 + 2 * hw)] for y in range(y0, y0 + 2 * hh)]
    return img


def preview_sheet(path, frames_by_anim, faces, slots, cols, pool):
    rows = [("fly", frames_by_anim["fly"][::2]), ("takeoff", frames_by_anim["takeoff"]),
            ("idle", frames_by_anim["idle"][::2] + frames_by_anim["glide"]), ("attack", frames_by_anim["attack"])]
    K = 20
    jobs = []
    for _, lst in rows:
        for f in lst:
            jobs.append((f, faces, slots, cols, 20.0, K, (0.0, 0.0, 0.0)))
    # gros plan sur la selle : dragon posé sans ses ailes, trois angles
    idle = frames_by_anim["idle"][0]
    close = []
    sel = [(fc, s) for fc, s in zip(faces, slots) if SLOTS[s] not in ("membrane", "wingbone")]
    for heading in (20.0, 160.0, 250.0):
        close.append((idle, [a for a, _ in sel], [b for _, b in sel], cols, heading, 64, idle.saddle))
    close.append((idle, [a for a, _ in sel], [b for _, b in sel], cols, 165.0, 150, idle.saddle, (210, 140)))
    imgs = pool.map(preview_job, jobs + close)
    cells, closeups = imgs[:len(jobs)], imgs[len(jobs):]
    cw = max(len(i[0]) for i in cells) + 6
    ch = max(len(i) for i in cells) + 6
    ncol = max(len(lst) for _, lst in rows)
    W = max(cw * ncol, sum(len(c[0]) + 10 for c in closeups))
    H = ch * len(rows) + max(len(c) for c in closeups) + 10
    bg = bytearray()
    for y in range(H):
        for x in range(W):
            bg += bytes((92, 112, 72) if ((x // 16 + y // 16) % 2) else (100, 120, 78))
    k = 0
    for r, (_, lst) in enumerate(rows):
        for c in range(len(lst)):
            img = cells[k]; k += 1
            paste(bg, W, img, c * cw + (cw - len(img[0])) // 2, r * ch + (ch - len(img)) // 2)
    x = 0
    for img in closeups:
        paste(bg, W, img, x + 5, ch * len(rows) + 5)
        x += len(img[0]) + 10
    rgba = bytearray()
    for i in range(0, len(bg), 3):
        rgba += bg[i:i + 3] + b"\xff"
    write_png(path, W, H, rgba)


# ---------------------------------------------------------------- tout générer
def build_all(origine=False):
    """Le dragon du mod (retravaillé ; origine=True : celui de bocdagla tel quel), son maillage final et ses 59
    images au repère du jeu."""
    d = load_dragon(origine)
    rig = Rig(d)
    raw, info = build_frames(d, rig)
    frames, ref = normalise(rig, raw)
    return d, rig, frames, info


def main():
    args = [a for a in sys.argv[1:]]
    palette = "rouge"
    flip_v = "--texture-v-inverse" in args      # secours si le jeu lisait les UV à l'envers (voir docs/modele3d.md)
    origine = "--origine" in args               # le modèle de bocdagla tel quel et la texture de la 0.6
    args = [a for a in args if a not in ("--texture-v-inverse", "--origine")]
    if "--palette" in args:
        i = args.index("--palette")
        palette = args[i + 1]
        del args[i:i + 2]
        if palette != "rouge" and palette not in ORIG_PALETTES:
            sys.exit(f"palette inconnue : {palette} (rouge, {', '.join(ORIG_PALETTES)})")
    v42 = args[0]
    preview_dir = args[1] if len(args) > 1 else None
    media = os.path.join(v42, "media")
    mdir = os.path.join(media, "models_X", MODULE)
    tdir = os.path.join(media, "textures", MODULE)
    sdir = os.path.join(media, "scripts", MODULE)
    ldir = os.path.join(media, "lua", "shared", MODULE)
    for p in (mdir, tdir, sdir, ldir):
        os.makedirs(p, exist_ok=True)

    d, rig, frames_by_anim, info = build_all(origine)
    faces = rig.faces
    slots = rig.face_slots
    uv = rig.uv
    order = [f for anim, _, _, _ in ANIMS for f in frames_by_anim[anim]]

    # 1. modèles .glb (et ménage des anciennes images)
    keep = set()
    total = 0
    for f in order:
        path = os.path.join(mdir, f.name + ".glb")
        with open(path, "wb") as fh:
            fh.write(glb_bytes(f.name, f.pos, f.nrm, uv, faces))
        total += check_glb(path, f.pos, faces)
        keep.add(f.name + ".glb")
    for fn in os.listdir(mdir):
        if re.match(r"^DBLF_.*\.glb$", fn) and fn not in keep:
            os.remove(os.path.join(mdir, fn))

    # 2. textures peintes (atlas) : une par robe. L'atlas (et l'occlusion, pour --origine) se prépare une fois (le
    #    plus long), puis chaque robe est peinte (robes_def.py). La Rouille (R) garde la palette de --palette (par
    #    défaut la rouille de la 0.3.1) et le nom DBL_Dragon.png. Dragon retravaillé : texture 2 fois plus fine,
    #    peinte sans occlusion, puis multipliée par la lumière cuite par Blender (mêmes cartes pour les 4 robes).
    if origine:
        TW, TH, pt = TEX_W, TEX_H, rig.paint
        prep = P.prepare_texture(pt, TW, TH, UV_PAD)
        light = None
    else:
        TW, TH, pt = TEX_W * TEX_K, TEX_H * TEX_K, scaled_paint(rig, TEX_K)
        prep = P.prepare_texture(pt, TW, TH, UV_PAD * TEX_K, occlusion=False)
        light = baked_light(rig, prep)
    robes = []
    rgb = None
    for letter, rid, tname in RD.ROBES_JEU:
        pal = paint_palette(palette) if letter == "R" else RD.palette(rid)
        out = P.paint_texture(pt, prep, pal)
        if light is not None:
            out = lit_texture(out, prep, light)
        if letter == "R":
            rgb = out
        tex_rgb = out
        if flip_v:
            tex_rgb = b"".join(out[(TH - 1 - y) * TW * 3:(TH - y) * TW * 3] for y in range(TH))
        P.write_png_rgb(os.path.join(tdir, tname + ".png"), TW, TH, tex_rgb)
        robes.append((letter, tname))
    cols = Skin(Texture(TW, TH, rgb), uv)

    # 3. scripts et données Lua
    write_text(os.path.join(sdir, "DBL_Models3D.txt"), model_scripts(order, robes))
    write_text(os.path.join(sdir, "DBL_Frames.txt"), item_scripts(order))
    idle0 = frames_by_anim["idle"][0]
    write_text(os.path.join(ldir, "DBL_ModelData.lua"), model_data(frames_by_anim, info, idle0.saddle, robes))

    with Pool() as pool:
        # 4. icône des objets cachés (n'apparaît que si le modèle ne se charge pas)
        head = pool.map(preview_job, [(frames_by_anim["glide"][0], faces, slots, cols, 20.0, 4.6, (0.0, 0.0, 0.0))])[0]
        icon = [[(0, 0, 0, 0)] * 32 for _ in range(32)]
        oy, ox = (32 - len(head)) // 2, (32 - len(head[0])) // 2
        for y, row in enumerate(head):
            for x, p in enumerate(row):
                if 0 <= oy + y < 32 and 0 <= ox + x < 32:
                    icon[oy + y][ox + x] = p
        save_img(os.path.join(media, "textures", "Item_DBL_Dragon.png"), icon)

        # 5. images 2D de secours, 8 directions
        pick = sprite_pick(frames_by_anim)
        jobs, keys = [], []
        for anim in ("fly", "glide", "idle", "takeoff"):
            for i, f in enumerate(pick[anim], 1):
                for dd in range(8):
                    fn = f"DBL_{anim}_{i}_{dd}.png"
                    jobs.append((os.path.join(tdir, fn), f, faces, slots, cols, dd))
                    keys.append((anim, i, dd, fn))
        res = pool.map(sprite_job, jobs)
        table = {a: [[None] * 8 for _ in pick[a]] for a in pick}
        made = set()
        for (anim, i, dd, fn), r in zip(keys, res):
            table[anim][i - 1][dd] = r
            made.add(fn)
        for fn in os.listdir(tdir):
            if re.match(r"^DBL_(fly|glide|idle|takeoff)_\d+_[0-7]\.png$", fn) and fn not in made:
                os.remove(os.path.join(tdir, fn))
        write_text(os.path.join(ldir, "DBL_SpriteData.lua"), sprite_data(table))

        # 6. aperçu
        if preview_dir:
            preview_sheet(os.path.join(preview_dir, "apercu_dragon3d.png"), frames_by_anim, faces, slots, cols, pool)

    sizes = [len(rig.vsrc), len(faces)]
    tsize = os.path.getsize(os.path.join(tdir, "DBL_Dragon.png"))
    print(f"{len(order)} images 3D ({sizes[0]} sommets, {sizes[1]} triangles chacune, dont selle "
          f"{rig.n_saddle_verts} sommets), {total / 1e6:.2f} Mo de .glb ; texture {TW} x {TH} "
          f"({tsize / 1e3:.0f} Ko, {rig.n_charts} îlots, {rig.uv_scale * TW / TEX_W / rig.S:.0f} pixels par case sur "
          f"la peau), "
          f"{len(robes)} robes ; "
          f"{len(jobs)} images 2D ; selle au repos {contract_point(idle0.saddle)[2]:.3f} étage ; "
          f"échelle {rig.S:.4f} case/unité")


if __name__ == "__main__":
    main()
