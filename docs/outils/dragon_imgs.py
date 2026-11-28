"""Images du README de Dragon Bloodline, rendues depuis les .glb du mod avec la caméra du jeu
(fonctions de make_dragon3d.py, importé sans être modifié).

  python3 -I -B dragon_imgs.py <dépôt> <dossier sortie> still <anim> <NN> <cap> <px/case> <nom.png> [ss]
  python3 -I -B dragon_imgs.py <dépôt> <dossier sortie> anim <anim> <cap> <px/case> <nom.png> [ss] [ms]
  python3 -I -B dragon_imgs.py <dépôt> <dossier sortie> sprite2d <anim> <dir> <nom.png> [ms]

cap : 0 = tête vers l'est, sens horaire (comme Render3DItem). Fond transparent.
"""
import math, os, re, sys
from multiprocessing import Pool
from types import SimpleNamespace

REPO = os.path.abspath(sys.argv[1])
HERE = os.path.dirname(os.path.abspath(__file__))   # gif_writer.py est copié à côté (docs/outils/)
sys.path.insert(0, REPO)
sys.path.insert(0, HERE)
import make_dragon3d as M   # noqa: E402
import gif_writer           # noqa: E402

V42 = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42")
EXPO = 1.25     # images de présentation : lumière du jeu (jour) un peu plus exposée
MDIR = os.path.join(V42, "media", "models_X", "DragonBloodline")
TDIR = os.path.join(V42, "media", "textures", "DragonBloodline")


_TEX = []


def texture():
    """La texture peinte du mod (lue une fois par processus)."""
    if not _TEX:
        _TEX.append(M.Texture.load(os.path.join(TDIR, "DBL_Dragon.png")))
    return _TEX[0]


def load(name):
    js, binc = M.read_glb(os.path.join(MDIR, name + ".glb"))
    if any(k in n for n in js["nodes"] for k in ("matrix", "rotation", "scale", "translation")):
        raise SystemExit(name + " : le noeud a une transformation, non prise en compte")
    prim = js["meshes"][0]["primitives"][0]
    a = prim["attributes"]
    pos = M.read_accessor(js, binc, a["POSITION"])
    nrm = M.read_accessor(js, binc, a["NORMAL"])
    uv = M.read_accessor(js, binc, a["TEXCOORD_0"])
    idx = [r[0] for r in M.read_accessor(js, binc, prim["indices"])]
    faces = [tuple(idx[i:i + 3]) for i in range(0, len(idx), 3)]
    return SimpleNamespace(pos=pos, nrm=nrm, saddle=(0.0, 0.0, 0.0)), faces, uv


def tris_of(name, heading):
    """Triangles texturés, lumière du jeu (make_dragon3d.scene_tris), un peu plus exposés pour le README."""
    fr, faces, uv = load(name)
    return M.scene_tris(fr, faces, None, M.Skin(texture(), uv), heading, origin=(0.0, 0.0, 0.0),
                        lighting={"expo": EXPO})


def bounds_job(args):
    return M.bounds(tris_of(*args))


def render_job(args):
    name, heading, K, ss, box = args
    img, _, _ = M.render(tris_of(name, heading), K, ss=ss, margin=4, outline=True, box=box)
    return img


def frames_of(anim):
    return sorted(f[:-4] for f in os.listdir(MDIR) if re.match(r"^DBLF_%s_\d\d\.glb$" % anim, f))


def main():
    out_dir, mode = sys.argv[2], sys.argv[3]
    a = sys.argv[4:]
    if mode == "still":
        anim, nn, heading, K, name = a[0], int(a[1]), float(a[2]), float(a[3]), a[4]
        ss = int(a[5]) if len(a) > 5 else 3
        img = render_job(("DBLF_%s_%02d" % (anim, nn), heading, K, ss, None))
        gif_writer.write_png(os.path.join(out_dir, name), img)
        print(name, len(img[0]), "x", len(img))
    elif mode == "anim":
        anim, heading, K, name = a[0], float(a[1]), float(a[2]), a[3]
        ss = int(a[4]) if len(a) > 4 else 2
        names = frames_of(anim)
        fps = {"fly": 12.0, "takeoff": 10.8, "idle": 3.2, "walk": 9.6, "attack": 10.91}[anim]
        ms = int(a[5]) if len(a) > 5 else int(round(1000 / fps))
        with Pool() as pool:
            bs = pool.map(bounds_job, [(n, heading) for n in names])
            box = (min(b[0] for b in bs), max(b[1] for b in bs), min(b[2] for b in bs), max(b[3] for b in bs))
            imgs = pool.map(render_job, [(n, heading, K, ss, box) for n in names])
        n = gif_writer.write_apng(os.path.join(out_dir, name), imgs, ms, colors=256)
        print(name, len(imgs), "images", len(imgs[0][0]), "x", len(imgs[0]), n, "octets", ms, "ms")
    elif mode == "sprite2d":
        # images 2D de secours recalées sur la selle (ancrage ax, ay de DBL_SpriteData.lua)
        anim, d, name = a[0], int(a[1]), a[2]
        ms = int(a[3]) if len(a) > 3 else 83
        lua = open(os.path.join(V42, "media", "lua", "shared", "DragonBloodline", "DBL_SpriteData.lua"),
                   encoding="utf-8").read()
        block = lua[lua.index("        %s = {" % anim):]
        block = block[:block.index("\n        },")]
        frames, anchors = [], []
        for i, fb in re.findall(r"\n            \[(\d+)\] = \{(.*?)\n            \},", block, re.S):
            m = re.search(r"\[%d\] = \{ w = \d+, h = \d+, ax = (-?[\d.]+), ay = (-?[\d.]+) \}" % d, fb)
            frames.append(gif_writer.read_png(os.path.join(TDIR, "DBL_%s_%s_%d.png" % (anim, i, d)))[2])
            anchors.append((float(m.group(1)), float(m.group(2))))
        padded = gif_writer.pad_frames(frames, anchors)
        n = gif_writer.write_apng(os.path.join(out_dir, name), padded, ms, colors=256)
        print(name, len(padded), "images", n, "octets", anchors)


if __name__ == "__main__":
    main()
