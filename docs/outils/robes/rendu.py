"""Rendus des robes avec la caméra et la lumière du jeu (fonctions de make_dragon3d.py), à partir des .glb
du mod (lus, jamais modifiés) et des textures du dossier de travail (chemins.py ; robes.py paint).

Fonctions utilisées par robes_planches.py ; ce fichier ne lance rien tout seul."""
import math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import chemins as C         # noqa: E402
import make_dragon3d as M   # noqa: E402

ROOT = C.WORK
REPO = C.REPO
MDIR = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media", "models_X", "DragonBloodline")
TEXDIR = os.path.join(ROOT, "textures")

_GLB, _TEX = {}, {}


class Frame:
    def __init__(self, pos, nrm):
        self.pos, self.nrm, self.saddle = pos, nrm, (0.0, 0.0, 0.0)


def load_glb(name, path=None):
    """(Frame, faces, uv) d'un .glb du mod (ou d'un fichier donné)."""
    key = path or name
    if key not in _GLB:
        js, binc = M.read_glb(path or os.path.join(MDIR, name + ".glb"))
        prim = js["meshes"][0]["primitives"][0]
        a = prim["attributes"]
        pos = M.read_accessor(js, binc, a["POSITION"])
        nrm = M.read_accessor(js, binc, a["NORMAL"])
        uv = M.read_accessor(js, binc, a["TEXCOORD_0"])
        idx = [r[0] for r in M.read_accessor(js, binc, prim["indices"])]
        _GLB[key] = (Frame(pos, nrm), [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)], uv)
    return _GLB[key]


def texture(rid):
    if rid not in _TEX:
        path = rid if rid.endswith(".png") else os.path.join(TEXDIR, rid + ".png")
        _TEX[rid] = M.Texture.load(path)
    return _TEX[rid]


def frame_data(name, frame=None):
    if frame is not None:
        return frame
    return load_glb(name)


def tris(name, rid, heading, light=(1.0, 1.0, 1.0), expo=1.0, frame=None):
    fr, faces, uv = frame_data(name, frame)
    return M.scene_tris(fr, faces, None, M.Skin(texture(rid), uv), heading, origin=(0.0, 0.0, 0.0),
                        lighting={"case": light, "expo": expo})


def render_rgba(name, rid, heading, K, box=None, ss=3, light=(1.0, 1.0, 1.0), expo=1.0, frame=None, margin=4):
    """Image RVBA (bytearray), largeur, hauteur, (ax, ay) = pixel de l'origine du modèle. Sans contour
    (le jeu n'en dessine pas autour des objets 3D)."""
    t = tris(name, rid, heading, light, expo, frame)
    img, ax, ay = M.render(t, K, ss=ss, margin=margin, outline=False, box=box)
    h, w = len(img), len(img[0])
    return bytearray(c for row in img for p in row for c in p), w, h, ax, ay


def projected(name, heading, frame=None):
    """Triangles projetés (u, v) en cases (u vers la droite, v vers le bas), pour les silhouettes."""
    fr, faces, uv = frame_data(name, frame)
    P_ = [M.project(M.to_world((p[0], -p[2], p[1]), heading)) for p in fr.pos]
    return [(P_[a][:2], P_[b][:2], P_[c][:2]) for a, b, c in faces]


def silhouette(ptris, K, ox, oy, W, H):
    """Masque (bytearray W x H) des pixels couverts par les triangles projetés, origine en (ox, oy)."""
    m = bytearray(W * H)
    for (u0, v0), (u1, v1), (u2, v2) in ptris:
        x0, y0 = ox + u0 * K, oy + v0 * K
        x1, y1 = ox + u1 * K, oy + v1 * K
        x2, y2 = ox + u2 * K, oy + v2 * K
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        inv = 1.0 / area
        xa = max(0, int(min(x0, x1, x2))); xb = min(W - 1, int(max(x0, x1, x2)) + 1)
        ya = max(0, int(min(y0, y1, y2))); yb = min(H - 1, int(max(y0, y1, y2)) + 1)
        for y in range(ya, yb + 1):
            py = y + 0.5
            row = y * W
            for x in range(xa, xb + 1):
                px = x + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) * inv
                if w0 < 0: continue
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) * inv
                if w1 < 0 or w0 + w1 > 1: continue
                m[row + x] = 1
    return m
