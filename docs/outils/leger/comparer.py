"""Images de comparaison des versions allégées (étude 0.6) : animations côte à côte et gros plans.

Usage : python3 -I -B comparer.py <dépôt> <dossier des versions> <dossier images> [anim|gros|tout]
  <dossier des versions> : contient v_actuel, v_A, v_B, v_C (sorties de « versions_legeres.py generer »).

Rendu : celui de docs/outils/dragon_imgs.py (make_dragon3d.render : caméra du jeu, orthographique, 30° au-dessus
de l'horizon ; lumière du jeu sur les objets 3D, ItemModelRenderer : 0,4 x ambiance + 0,375 x lumière d'en haut,
exposée x 1,25 ; contour sombre d'un pixel), mêmes .glb que le jeu dessinerait. Pour l'échelle : le corps d'homme du
jeu (media/models_X/Skinned/MaleBody.x, peau MaleBody01.png), 1,47 case de haut, debout à côté du dragon ; il n'est
lu que pour ces images, jamais copié.
Animations : à gauche la version actuelle, à droite la version allégée, sur la même horloge (vol battu à la vitesse
de croisière ; repos), chaque côté avec son nombre d'images par seconde réel.
"""
import math, os, re, sys
from multiprocessing import Pool
from types import SimpleNamespace

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import leger_commun as L    # noqa: E402  (lit sys.argv[1] = dépôt)
M = L.M
import gif_writer           # noqa: E402  (docs/outils du dépôt)

VDIR = os.path.abspath(sys.argv[2])
OUT = os.path.abspath(sys.argv[3])
GAME = os.path.expanduser("~/Library/Application Support/Steam/steamapps/common/ProjectZomboid/"
                          "Project Zomboid.app/Contents/Java/media")
EXPO = 1.25
BG = (112, 114, 108)
TEX = {"base": "DBL_Dragon", "massif": "DBL_Dragon_N", "elance": "DBL_Dragon_G", "belier": "DBL_Dragon_P"}
TDIR = os.path.join(L.REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media", "textures", "DragonBloodline")
FPS = {"fly": 12.0, "idle": 3.2}          # images par seconde de la version actuelle (DBL_ModelData.lua)
DUR = {"fly": 20 / 12.0, "idle": 16 / 3.2}   # durée d'une boucle (s) : la même pour toutes les versions


# ---------------------------------------------------------------- lecture
_TEXC = {}


def texture(path):
    if path not in _TEXC:
        _TEXC[path] = M.Texture.load(path)
    return _TEXC[path]


def glb_path(v, forme, name):
    d = os.path.join(VDIR, "v_" + v, "models_X", "DragonBloodline")
    return os.path.join(d, name + ".glb") if forme == "base" else os.path.join(d, forme, name + ".glb")


def load_glb(path):
    js, binc = M.read_glb(path)
    prim = js["meshes"][0]["primitives"][0]
    a = prim["attributes"]
    pos = M.read_accessor(js, binc, a["POSITION"])
    nrm = M.read_accessor(js, binc, a["NORMAL"])
    uv = M.read_accessor(js, binc, a["TEXCOORD_0"])
    idx = [r[0] for r in M.read_accessor(js, binc, prim["indices"])]
    return SimpleNamespace(pos=pos, nrm=nrm, saddle=(0.0, 0.0, 0.0)), [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)], uv


def frame_names(v, forme, anim):
    d = os.path.dirname(glb_path(v, forme, "x"))
    return sorted(f[:-4] for f in os.listdir(d) if re.match(r"^DBLF_%s_\d\d\.glb$" % anim, f))


def read_x(path):
    """.x texte (DirectX) : premier « Mesh » hors des modèles : sommets, faces (en éventail), uv."""
    txt = open(path, encoding="latin-1").read()
    m = None
    for mm in re.finditer(r"\bMesh\s+\w*\s*\{", txt):
        if not txt[max(0, mm.start() - 10):mm.start()].strip().endswith("template"):
            m = mm
            break
    body = txt[m.end():]
    num = r"-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?"
    it = iter(re.findall(num, body))
    nv = int(next(it))
    verts = [tuple(float(next(it)) for _ in range(3)) for _ in range(nv)]
    faces = []
    for _ in range(int(next(it))):
        k = int(next(it))
        f = [int(next(it)) for _ in range(k)]
        faces += [(f[0], f[i], f[i + 1]) for i in range(1, k - 1)]
    mt = re.search(r"MeshTextureCoords\s*\w*\s*\{", body)
    it = iter(re.findall(num, body[mt.end():]))
    uv = [(float(next(it)), float(next(it))) for _ in range(int(next(it)))]
    return verts, faces, uv


_HUMAN = []


def human_mesh():
    """Corps d'homme du jeu dans le repère des .glb (x avant, y haut, z droite), pieds à 0, 1,47 case de haut."""
    if not _HUMAN:
        v, f, uv = read_x(os.path.join(GAME, "models_X", "Skinned", "MaleBody.x"))
        ys = [p[1] for p in v]
        s = M.PZ_HUMAN / (max(ys) - min(ys))
        y0 = min(ys)
        pos = [(p[2] * s, (p[1] - y0) * s, -p[0] * s) for p in v]
        acc = [[0.0, 0.0, 0.0] for _ in pos]
        for a, b, c in f:
            n = M.cross(M.vsub(pos[b], pos[a]), M.vsub(pos[c], pos[a]))
            for i in (a, b, c):
                for k in range(3):
                    acc[i][k] += n[k]
        nrm = [M.norm(tuple(n)) for n in acc]
        _HUMAN.append((SimpleNamespace(pos=pos, nrm=nrm, saddle=(0.0, 0.0, 0.0)), f, uv,
                       texture(os.path.join(GAME, "textures", "Body", "MaleBody01.png"))))
    return _HUMAN[0]


def human_tris(heading, offset):
    fr, f, uv, tex = human_mesh()
    tris = M.scene_tris(fr, f, None, M.Skin(tex, uv), heading, origin=(0.0, 0.0, 0.0), lighting={"expo": EXPO})
    o = offset
    return [((A[0] + o[0], A[1] + o[1], A[2] + o[2]), (B[0] + o[0], B[1] + o[1], B[2] + o[2]),
             (C[0] + o[0], C[1] + o[1], C[2] + o[2])) + t[3:] for t in tris for A, B, C in [t[:3]]]


def scene(v, forme, name, heading, man):
    fr, faces, uv = load_glb(glb_path(v, forme, name))
    tris = M.scene_tris(fr, faces, None, M.Skin(texture(os.path.join(TDIR, TEX[forme] + ".png")), uv), heading,
                        origin=(0.0, 0.0, 0.0), lighting={"expo": EXPO})
    if man:
        tris += human_tris(man[0], man[1])
    return tris


def bounds_job(a):
    return M.bounds(scene(*a))


def render_job(a):
    return render_job_xy(a)[0]


def render_job_xy(a):
    (v, forme, name, heading, man), K, ss, box = a
    return M.render(scene(v, forme, name, heading, man), K, ss=ss, margin=6, outline=True, box=box)


def to_px(p_glb, heading, K, ax, ay):
    """Point du repère .glb (x avant, y haut, z droite) -> pixel de l'image rendue (origine en ax, ay)."""
    u, v, _ = M.project(M.to_world((p_glb[0], -p_glb[2], p_glb[1]), heading))
    return ax + u * K, ay + v * K


def shot(keys, heading, K, focus=None, pad=0.5, ss=3, pool=None):
    """Rend les mêmes vues (même cadre). focus = points du repère .glb : seul le rectangle qui les entoure
    (+ pad cases) est dessiné ; sinon tout le dragon."""
    if focus:
        uv = [M.project(M.to_world((p[0], -p[2], p[1]), heading)) for p in focus]
        box = (min(u for u, _, _ in uv) - pad, max(u for u, _, _ in uv) + pad,
               min(v for _, v, _ in uv) - pad, max(v for _, v, _ in uv) + pad)
    else:
        bs = pool.map(bounds_job, [(v, f, n, heading, None) for v, f, n in keys])
        box = (min(b[0] for b in bs), max(b[1] for b in bs), min(b[2] for b in bs), max(b[3] for b in bs))
    imgs = [on_bg(i) for i in pool.map(render_job, [((v, f, n, heading, None), K, ss, box) for v, f, n in keys])]
    sheet = imgs[0]
    for i in imgs[1:]:
        sheet = side(sheet, i)
    return sheet


# ---------------------------------------------------------------- images
def on_bg(img, bg=BG):
    return [[(int(p[0] * p[3] / 255 + bg[0] * (1 - p[3] / 255) + 0.5),
              int(p[1] * p[3] / 255 + bg[1] * (1 - p[3] / 255) + 0.5),
              int(p[2] * p[3] / 255 + bg[2] * (1 - p[3] / 255) + 0.5), 255) for p in row] for row in img]


def side(a, b, gap=8, bg=BG):
    h = max(len(a), len(b))
    out = []
    for y in range(h):
        ra = a[y] if y < len(a) else [bg + (255,)] * len(a[0])
        rb = b[y] if y < len(b) else [bg + (255,)] * len(b[0])
        out.append(list(ra) + [bg + (255,)] * gap + list(rb))
    return out


def grid(rows, gap=8, bg=BG):
    out = []
    for i, r in enumerate(rows):
        if i:
            out += [[bg + (255,)] * len(r[0]) for _ in range(gap)]
        out += r
    return out


def crop(img, x0, y0, w, h, bg=BG):
    return [[img[y][x] if 0 <= y < len(img) and 0 <= x < len(img[0]) else bg + (255,)
             for x in range(x0, x0 + w)] for y in range(y0, y0 + h)]


# vues : (animation, cap, homme = (cap, décalage monde))
VIEWS = {"fly": (340.0, (200.0, (2.6, 3.4, 0.0))), "idle": (120.0, (250.0, (1.6, 3.6, 0.0)))}


def timeline(anim, n_left, n_right):
    """Images (gauche, droite, durée ms) sur une boucle : chaque côté à son vrai rythme (n images par boucle)."""
    dur = DUR[anim]
    cuts = sorted(set([dur * k / n_left for k in range(n_left)] + [dur * k / n_right for k in range(n_right)] + [dur]))
    out = []
    for t0, t1 in zip(cuts, cuts[1:]):
        tm = (t0 + t1) / 2
        out.append((int(tm / dur * n_left), int(tm / dur * n_right), t1 - t0))
    return out


def animations(pool, versions=("A", "B", "C"), K=56, ss=2):
    made = {}
    for anim in ("fly", "idle"):
        heading, man = VIEWS[anim]
        cur = frame_names("actuel", "base", anim)
        jobs_all = {("actuel", n) for n in cur}
        for v in versions:
            jobs_all |= {(v, n) for n in frame_names(v, "base", anim)}
        keys = sorted(jobs_all)
        bs = pool.map(bounds_job, [(v, "base", n, heading, (man[0], man[1])) for v, n in keys])
        box = (min(b[0] for b in bs) - 0.2, max(b[1] for b in bs) + 0.2, min(b[2] for b in bs) - 0.2, max(b[3] for b in bs) + 0.2)
        imgs = pool.map(render_job, [((v, "base", n, heading, (man[0], man[1])), K, ss, box) for v, n in keys])
        img = {k: on_bg(i) for k, i in zip(keys, imgs)}
        for v in versions:
            right = frame_names(v, "base", anim)
            frames, delays = [], []
            for il, ir, dt in timeline(anim, len(cur), len(right)):
                frames.append(side(img[("actuel", cur[il])], img[(v, right[ir])]))
                delays.append(max(10, int(round(dt * 1000))))
            path = os.path.join(OUT, f"anim_{anim}_actuel_vs_{v}.png")
            n = gif_writer.write_apng(path, frames, delays, colors=256)
            made[path] = n
            print(f"{os.path.basename(path)} : {len(frames)} images, {len(frames[0][0])} x {len(frames[0])}, {n / 1e6:.2f} Mo",
                  flush=True)
    return made


LV = 2.44949
# points (repère .glb) autour desquels cadrer le gros plan tête + selle : selle, gueule, croupe
FOCUS = {"base": [(0.03, 0.80 * LV, 0.0), (3.12, 0.86 * LV, 0.0), (-0.6, 0.6 * LV, 0.0)],
         "massif": [(0.05, 1.06 * LV, 0.0), (3.08, 0.92 * LV, 0.0), (-0.6, 0.7 * LV, 0.0)],
         "elance": [(0.03, 0.93 * LV, 0.0), (3.80, 0.99 * LV, 0.0), (-0.6, 0.7 * LV, 0.0)],
         "belier": [(0.03, 0.86 * LV, 0.0), (3.20, 0.84 * LV, 0.0), (-0.6, 0.6 * LV, 0.0)]}


def closeups(pool, v="B"):
    """Gros plans fixes du maillage (à gauche l'actuel, à droite la version) : tête et selle au repos de deux
    côtés (130 px par case, plus gros qu'en jeu au zoom normal), dragon en vol plané (56 px par case), les 4 formes
    au repos (en haut l'actuel, en bas la version)."""
    made = []
    for forme in L.FORMES:
        for heading in (120.0, 300.0):
            sheet = shot([("actuel", forme, "DBLF_idle_00"), (v, forme, "DBLF_idle_00")], heading, 130.0,
                         focus=FOCUS[forme], pad=0.6, ss=2, pool=pool)
            made.append((f"gros_plan_{forme}_tete_selle_{int(heading)}_actuel_vs_{v}.png", sheet))
        sheet = shot([("actuel", forme, "DBLF_glide_00"), (v, forme, "DBLF_glide_00")], 300.0, 56.0, ss=2, pool=pool)
        made.append((f"gros_plan_{forme}_vol_plane_actuel_vs_{v}.png", sheet))
    keys = [(vv, f, "DBLF_idle_00") for vv in ("actuel", v) for f in L.FORMES]
    bs = pool.map(bounds_job, [(vv, f, n, 120.0, None) for vv, f, n in keys])
    box = (min(b[0] for b in bs), max(b[1] for b in bs), min(b[2] for b in bs), max(b[3] for b in bs))
    imgs = [on_bg(i) for i in pool.map(render_job, [((vv, f, n, 120.0, None), 48.0, 2, box) for vv, f, n in keys])]
    rows = []
    for r in range(2):
        row = imgs[r * 4]
        for i in imgs[r * 4 + 1:r * 4 + 4]:
            row = side(row, i)
        rows.append(row)
    made.append((f"formes_repos_actuel_vs_{v}.png", grid(rows)))
    for name, img in made:
        gif_writer.write_png(os.path.join(OUT, name), img)
        print(name, len(img[0]), "x", len(img), flush=True)
    return made


def main():
    os.makedirs(OUT, exist_ok=True)
    what = sys.argv[4] if len(sys.argv) > 4 else "tout"
    with Pool() as pool:
        if what in ("anim", "tout"):
            animations(pool)
        if what in ("gros", "tout"):
            closeups(pool)


if __name__ == "__main__":
    main()
