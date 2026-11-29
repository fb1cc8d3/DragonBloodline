"""Rendus et planches des robes.

  (dossier de travail : chemins.py ; calib et les images « capture » demandent la photo privée et
  ajuste_photo.py, absents du dépôt : seuls les rendus sur fond neutre se refont sans eux)
  python3 -I -B robes_planches.py calib     étalonnage photo (couleurs du jeu -> photo au téléphone), masque du
                                            cavalier, fond sans le dragon d'origine
  python3 -I -B robes_planches.py panels    tous les rendus (../rendus/)
  python3 -I -B robes_planches.py sheets    planches (../planches/, assemblées par planche.swift)

Caméra du jeu (30°, iso), lumière des objets 3D du jeu (ItemModelRenderer : 0,4 x lumière de la case + 0,375 x
lumière d'en haut), même pose, même échelle pour toutes les versions."""
import json, math, os, subprocess, sys
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import chemins as C        # noqa: E402
import img as I            # noqa: E402
import rendu as R          # noqa: E402
import robes_versions as RD  # noqa: E402
try:                       # incrustation dans la capture d'écran du joueur : photo privée, pas dans le dépôt
    import ajuste_photo as AJ  # noqa: E402
except ImportError:
    AJ = None

ROOT = C.WORK
RDIR = os.path.join(ROOT, "rendus")
PDIR = os.path.join(ROOT, "planches")
PHOTO = os.path.join(ROOT, "photo")

F = 0.5                         # échelle des incrustations (capture réduite de moitié)
NIGHT = (0.22, 0.26, 0.40)      # lumière de case de nuit (illustration, comme l'étude A1 de la 0.3.1)
NEUTRE = (112, 114, 108)        # fond neutre
HEAD_VOL = 187.0                # cap des vues en vol (celui du dragon de la capture, arrondi)
HEAD_SOL = 120.0                # cap de la vue posée
K_VOL, K_SOL = 66.0, 66.0
EXPO_N = 1.35                   # exposition des rendus sur fond neutre : le dragon du jeu, sur la capture, est
                                # 1,57 fois plus clair que la lumière simulée (dont une part due au téléphone)
RIDER_BOX = (360, 190, 470, 305)   # zone du cavalier dans le recadrage (pleine résolution)


def fit():
    with open(os.path.join(PHOTO, "ajustement.json")) as f:
        return json.load(f)


# ---------------------------------------------------------------- outils d'image
def rgba_over(bg, rgba, w, h, ox, oy, mapping=None):
    """Colle le rendu RVBA sur bg (Img) ; mapping = étalonnage par canal (a, b) appliqué au rendu."""
    for y in range(h):
        yy = oy + y
        if not 0 <= yy < bg.h:
            continue
        for x in range(w):
            xx = ox + x
            if not 0 <= xx < bg.w:
                continue
            o = (y * w + x) * 4
            a = rgba[o + 3]
            if not a:
                continue
            q = (yy * bg.w + xx) * 3
            for k in range(3):
                c = rgba[o + k]
                if mapping:
                    c = mapping[k][0] * c + mapping[k][1]
                c = 0 if c < 0 else (255 if c > 255 else c)
                bg.d[q + k] = int(bg.d[q + k] * (255 - a) / 255 + c * a / 255 + 0.5)
    return bg


def inpaint(img, mask, iters=400):
    """Bouche les pixels du masque par diffusion depuis les voisins connus (fond sous l'ancien dragon)."""
    W, H = img.w, img.h
    known = bytearray(1 if not m else 0 for m in mask)
    todo = [i for i, m in enumerate(mask) if m]
    for _ in range(iters):
        if not todo:
            break
        nxt, upd = [], []
        for i in todo:
            x, y = i % W, i // W
            r = g = b = n = 0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < W and 0 <= yy < H:
                    j = yy * W + xx
                    if known[j]:
                        r += img.d[j * 3]; g += img.d[j * 3 + 1]; b += img.d[j * 3 + 2]; n += 1
            if n >= 2:
                upd.append((i, r // n, g // n, b // n))
            else:
                nxt.append(i)
        for i, r, g, b in upd:
            img.d[i * 3:i * 3 + 3] = bytes((r, g, b))
            known[i] = 1
        if not upd:
            break
        todo = nxt
    return img


SADDLE_BOX = (325, 180, 525, 390)   # selle, cavalier et bas du cou dans le recadrage (pleine résolution)


def add_grain(img, src, mask):
    """Rend le grain (herbe, moiré de la route) aux pixels bouchés : détail (pixel - moyenne 7 x 7) pris sur
    un pixel connu décalé le long des lignes du sol."""
    W, H = img.w, img.h
    blur = bytearray(W * H * 3)
    for y in range(H):
        for x in range(W):
            r = g = b = n = 0
            for yy in range(max(0, y - 3), min(H, y + 4)):
                o = (yy * W + max(0, x - 3)) * 3
                for _ in range(max(0, x - 3), min(W, x + 4)):
                    r += src.d[o]; g += src.d[o + 1]; b += src.d[o + 2]; n += 1; o += 3
            o = (y * W + x) * 3
            blur[o] = r // n; blur[o + 1] = g // n; blur[o + 2] = b // n
    offs = [(k * 46, -k * 23) for k in (1, 2, 3, 4, 5, 6, 7, 8)] + [(-k * 46, k * 23) for k in (1, 2, 3, 4, 5, 6, 7, 8)]
    for i, m in enumerate(mask):
        if not m:
            continue
        x, y = i % W, i // W
        for dx, dy in offs:
            xx, yy = x + dx, y + dy
            if 0 <= xx < W and 0 <= yy < H and not mask[yy * W + xx]:
                j = (yy * W + xx) * 3
                for k in range(3):
                    v = img.d[i * 3 + k] + (src.d[j + k] - blur[j + k]) * 0.9
                    img.d[i * 3 + k] = 0 if v < 0 else (255 if v > 255 else int(v))
                break


def dilate(mask, W, H, r):
    out = bytearray(mask)
    for _ in range(r):
        cur = bytearray(out)
        for y in range(H):
            for x in range(W):
                i = y * W + x
                if cur[i]:
                    continue
                if (x > 0 and cur[i - 1]) or (x < W - 1 and cur[i + 1]) or (y > 0 and cur[i - W]) or (y < H - 1 and cur[i + W]):
                    out[i] = 1
        # une passe = 1 pixel
    return out


# ---------------------------------------------------------------- incrustation sur la capture
# La pose exacte du dragon de la capture n'a pas pu être retrouvée (meilleure silhouette : DBLF_fly_14, cap
# 187°, 126 px par case, recouvrement 0,59 seulement) : remplacer le dragon d'origine laisserait des restes.
# La version est donc incrustée À CÔTÉ, au-dessus du champ (zone libre en haut de la capture), à la même
# échelle (126 px par case) et au même cap que le dragon du jeu, qui reste visible en dessous pour comparer.
BACK = (280, 0, 1232, 1010)     # recadrage de la capture (x0, y0, largeur, hauteur), pleine résolution
FB = 0.45                       # réduction du recadrage
PLACE = (905, 18)               # centre horizontal et haut du dragon incrusté (pleine résolution)
OFF = 4.0


def calib():
    """Gain de lumière photo / rendu (un seul pour les 3 canaux : un gain par canal, appris sur le seul
    rouge du dragon, teinterait les gris en magenta) : luminance moyenne des pixels « dragon » de la photo
    et du rendu R1 de l'image la plus proche."""
    a = fit()
    cap = I.read_bmp(os.path.join(PHOTO, "capture.bmp"))
    x0, y0, w, h = a["crop"]
    crop = cap.crop(x0, y0, w, h)
    m_full = AJ.photo_mask(crop)
    box = SADDLE_BOX
    lp = [0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2] for p in
          (crop.get(i % w, i // w) for i, v in enumerate(m_full) if v and not (box[0] <= i % w <= box[2] and box[1] <= i // w <= box[3]))]
    rgba, rw, rh, ax, ay = R.render_rgba(a["frame"], "R1", a["heading"], a["K"] * 0.5, ss=2)
    lr = [0.3 * rgba[o] + 0.59 * rgba[o + 1] + 0.11 * rgba[o + 2] for o in range(0, len(rgba), 4) if rgba[o + 3] == 255]
    g = (sum(lp) / len(lp) - OFF) / (sum(lr) / len(lr))
    lp.sort(); lr.sort()
    pct = {q: (round(lp[int(len(lp) * q)]), round(lr[int(len(lr) * q)] * g + OFF)) for q in (0.05, 0.5, 0.95)}
    print(f"gain photo/rendu {g:.3f} ; luminance photo / rendu étalonné (5 %, 50 %, 95 %) : {pct}")
    bx, by, bw, bh = BACK
    back = cap.crop(bx, by, bw, bh).resize(int(bw * FB), int(bh * FB))
    back.save_png(os.path.join(PHOTO, "fond_capture.png"))
    with open(os.path.join(PHOTO, "calib.json"), "w") as f:
        json.dump({"gain": g, "off": OFF, "w": back.w, "h": back.h, "percentiles": {str(k): v for k, v in pct.items()}}, f, indent=1)


def bg_raw(path, w, h):
    """Relit un PNG RVB 8 bits non filtré écrit par img.save_png."""
    import zlib, struct
    d = open(path, "rb").read()
    p, idat = 8, b""
    while p < len(d):
        ln, = struct.unpack(">I", d[p:p + 4]); t = d[p + 4:p + 8]
        if t == b"IDAT":
            idat += d[p + 8:p + 8 + ln]
        p += 12 + ln
    raw = zlib.decompress(idat)
    out = bytearray()
    st = w * 3
    for y in range(h):
        assert raw[y * (st + 1)] == 0
        out += raw[y * (st + 1) + 1:(y + 1) * (st + 1)]
    return I.Img(w, h, out)


_BOX = {}


def comp_box(name, heading):
    """Cadre commun (celui de R1) : toutes les versions sont placées exactement au même endroit."""
    key = (name, heading)
    if key not in _BOX:
        import make_dragon3d as M
        _BOX[key] = M.bounds(R.tris(name, "R1", heading))
    return _BOX[key]


def composite(rid, night=False, frame=None, name=None, out=None, box=None):
    with open(os.path.join(PHOTO, "calib.json")) as f:
        c = json.load(f)
    sw, sh = c["w"], c["h"]
    bg = bg_raw(os.path.join(PHOTO, "fond_capture.png"), sw, sh)
    light = NIGHT if night else (1.0, 1.0, 1.0)
    if night:      # la nuit, la lumière de la case vaut aussi pour le décor
        for i in range(sw * sh):
            for k in range(3):
                bg.d[i * 3 + k] = int(bg.d[i * 3 + k] * light[k] * 1.1)
    a = fit()
    nm = name or COMP_FRAME
    K = a["K"] * FB
    bxx = box or comp_box(nm, a["heading"])
    rgba, rw, rh, ax, ay = R.render_rgba(nm, rid, a["heading"], K, box=bxx, ss=3, light=light, frame=frame)
    g = c["gain"]
    ox = int(round((PLACE[0] - BACK[0]) * FB - rw / 2))
    oy = int(round((PLACE[1] - BACK[1]) * FB))
    rgba_over(bg, rgba, rw, rh, ox, oy, [(g, c["off"])] * 3)
    bg.save_png(out or os.path.join(RDIR, f"{rid}_capture{'_nuit' if night else ''}.png"))


COMP_FRAME = "DBLF_fly_14"      # l'image de vol la plus proche de celle de la capture


# ---------------------------------------------------------------- rendus sur fond neutre
def boxes():
    out = {}
    for key, name, hd, K in (("vol", "DBLF_glide_00", HEAD_VOL, K_VOL), ("sol", "DBLF_idle_00", HEAD_SOL, K_SOL)):
        import make_dragon3d as M
        t = R.tris(name, "R1", hd)
        b = M.bounds(t)
        out[key] = (b[0] - 0.4, b[1] + 0.4, b[2] - 0.4, b[3] + 0.4)
    return out


def neutral(rid, key, box, night=False, frame=None, name=None, out=None, bgcol=NEUTRE):
    nm = name or {"vol": "DBLF_glide_00", "sol": "DBLF_idle_00"}[key]
    hd = HEAD_VOL if key == "vol" else HEAD_SOL
    K = K_VOL if key == "vol" else K_SOL
    light = NIGHT if night else (1.0, 1.0, 1.0)
    rgba, w, h, ax, ay = R.render_rgba(nm, rid, hd, K, box=box, ss=3, light=light, frame=frame, expo=EXPO_N)
    bgc = tuple(int(c * l * 1.1) for c, l in zip(bgcol, light)) if night else bgcol
    bg = I.Img(w, h, fill=bgc)
    rgba_over(bg, rgba, w, h, 0, 0)
    bg.save_png(out or os.path.join(RDIR, f"{rid}_{key}{'_nuit' if night else ''}.png"))
    return w, h


def _job(args):
    kind = args[0]
    if kind == "capture":
        composite(args[1], night=args[2])
    else:
        neutral(args[1], args[2], args[3], night=args[4])
    return args[:3]


def panels(only=None):
    bx = boxes()
    jobs = []
    photo = AJ is not None and os.path.exists(os.path.join(PHOTO, "calib.json"))   # (photo privée : calib)
    if not photo:
        print("pas de photo étalonnée (photo privée, ajuste_photo.py) : rendus sur fond neutre seulement")
    for rid in (only or RD.ORDER):
        if photo:
            jobs.append(("capture", rid, False))
        jobs.append(("neutre", rid, "vol", bx["vol"], False))
        jobs.append(("neutre", rid, "sol", bx["sol"], False))
        if rid.startswith("N"):
            if photo:
                jobs.append(("capture", rid, True))
            jobs.append(("neutre", rid, "vol", bx["vol"], True))
    with Pool() as pool:
        for r in pool.imap_unordered(_job, jobs):
            print("rendu", r)


# ---------------------------------------------------------------- démonstration de forme
def _shifted(fr, faces, uv, d):
    return (R.Frame([(p[0] + d[0], p[1] + d[1], p[2] + d[2]) for p in fr.pos], fr.nrm), faces, uv)


def _mean_saddle(frames, prefix):
    s = [f[0].saddle for k, f in frames.items() if k.startswith(prefix)]
    return tuple(sum(p[i] for p in s) / len(s) for i in range(3))


def forme_panels(rid):
    import forme
    a = fit()
    bx = boxes()
    o_fr, o_sad = forme.build("origine")
    g_fr, g_sad = forme.build("gros")
    # contrôle : la forme « origine » refaite ici = les .glb du mod
    mod = R.load_glb("DBLF_glide_00")[0]
    err = max(abs(p - q) for u, v in zip(o_fr["DBLF_glide_00"][0].pos, mod.pos) for p, q in zip(u, v))
    info = {"selle_origine": o_sad, "selle_gros": g_sad, "ecart_glide_00_vs_mod": err}
    for nm, fr in (("origine", o_fr), ("gros", g_fr)):
        # le jeu place la SELLE moyenne de l'animation à la position du dragon : on aligne donc les selles
        def al(name, prefix):
            d = tuple(x - y for x, y in zip(_mean_saddle(o_fr, prefix), _mean_saddle(fr, prefix)))
            if prefix == "DBLF_idle":
                d = (d[0], 0.0, d[2])     # posé : pieds au sol (origine au sol), seul l'avant-arrière suit
            return _shifted(*fr[name], d)
        composite(rid, frame=al(a["frame"], "DBLF_fly"), out=os.path.join(RDIR, f"forme_{nm}_capture.png"))
        neutral(rid, "vol", bx["vol"], frame=al("DBLF_glide_00", "DBLF_glide"),
                out=os.path.join(RDIR, f"forme_{nm}_vol.png"))
        neutral(rid, "sol", bx["sol"], frame=al("DBLF_idle_00", "DBLF_idle"),
                out=os.path.join(RDIR, f"forme_{nm}_sol.png"))
    with open(os.path.join(RDIR, "forme_info.json"), "w") as f:
        json.dump(info, f, indent=1)
    print(info)


# ---------------------------------------------------------------- planches (assemblées par planche.swift)
LORE = {
    "Rouille des collines": "Le dragon actuel : endurant, calme. Rouille des collines du comté.",
    "Noir de gouffre": "Gros, ombrageux, sort la nuit. Vit au fond des gouffres calcaires.",
    "Gris de rivière": "Pêche dans l'Ohio et la Salt River : rapide, docile.",
    "Pie calcaire": "Taches blanches, rare, vit vieux.",
}
SW_KEYS = [("peau", "corps"), ("dos", "dos"), ("ventre", "ventre"), ("membrane_sombre", "ailes"),
           ("os_milieu", "cornes"), ("oeil", "œil")]
TXT = [232, 230, 222]
SUB = [178, 176, 168]


def _size(path):
    import struct
    with open(path, "rb") as f:
        d = f.read(24)
    return struct.unpack(">II", d[16:24])


def _stats():
    """Lit S, V et couleur moyenne de chaque texture (stats_tex.py)."""
    out = {}
    res = subprocess.run([sys.executable, "-I", "-B", os.path.join(HERE, "stats_tex.py")], capture_output=True, text=True)
    for line in res.stdout.splitlines():
        rid, rest = line.split(":", 1)
        out[rid.strip()] = rest.strip()
    return out


def _column(items, x, y, rid, stats, night=False, colw=570):
    info = RD.INFO[rid]
    items.append({"text": f"{rid} — {info['nom']}", "x": x, "y": y, "size": 23, "bold": True, "color": TXT, "width": colw})
    y += 40
    rows = [("capture", "Incrusté au-dessus du dragon du jeu (capture du joueur, en dessous), même échelle, même cap"),
            ("vol", "Vol plané, caméra du jeu, lumière du jeu de jour, fond neutre"),
            ("sol", "Posé (ailes repliées) : flanc, ventre, pattes")]
    if night:
        rows += [("capture_nuit", "Nuit (simulation : lumière de case 0,22 / 0,26 / 0,40)"),
                 ("vol_nuit", "Nuit, fond neutre")]
    for key, cap in rows:
        p = os.path.join(RDIR, f"{rid}_{key}.png")
        w, h = _size(p)
        items.append({"img": p, "x": x + (colw - w) / 2, "y": y, "w": w, "h": h})
        items.append({"text": cap, "x": x + 4, "y": y + h + 2, "size": 12, "color": SUB, "width": colw - 8})
        y += h + 26
    # pastilles de couleur (valeurs de texture)
    pal = RD.ROBES[rid]
    sx = x
    for k, lab in SW_KEYS:
        c = list(pal[k])
        items.append({"rect": c, "x": sx, "y": y, "w": 34, "h": 22})
        items.append({"text": lab, "x": sx + 38, "y": y + 3, "size": 12, "color": SUB, "width": 60})
        sx += 94
    y += 32
    items.append({"text": info["resume"], "x": x, "y": y, "size": 15, "color": TXT, "width": colw})
    y += 92
    items.append({"text": "Texture : " + stats.get(rid, ""), "x": x, "y": y, "size": 12, "color": SUB, "width": colw})
    return y + 36


def run_swift(spec, name):
    sp = os.path.join(PDIR, name + ".json")
    with open(sp, "w") as f:
        json.dump(spec, f)
    subprocess.run(["swift", os.path.join(HERE, "planche.swift"), sp], check=True)


def sheets(reco):
    stats = _stats()
    files = []
    for robe, ids in RD.ROBE_ORDER:
        night = robe == "Noir de gouffre"
        items = []
        W = 24 * 2 + 570 * 3 + 21 * 2
        items.append({"text": f"Robe « {robe} » — 3 versions", "x": 24, "y": 18, "size": 32, "bold": True, "color": TXT})
        items.append({"text": LORE[robe] + "  Même maillage et mêmes images d'animation pour toutes : seule la texture "
                      "change. Dragon Bloodline 0.4, modèle 3D « Low Poly Dragon » de bocdagla (CC BY), repeint.",
                      "x": 24, "y": 62, "size": 15, "color": SUB, "width": W - 48})
        ymax = 0
        for i, rid in enumerate(ids):
            ymax = max(ymax, _column(items, 24 + i * 591, 110, rid, stats, night))
        name = "planche_" + {"Rouille des collines": "rouille", "Noir de gouffre": "noir", "Gris de rivière": "gris",
                             "Pie calcaire": "pie"}[robe]
        run_swift({"out": os.path.join(PDIR, name + ".png"), "jpg": os.path.join(PDIR, name + ".jpg"),
                   "w": W, "h": int(ymax + 10), "bg": [38, 38, 36], "items": items}, name)
        files.append(name)
    # planche d'ensemble : une version de chaque robe (la recommandée)
    items = []
    W = 24 * 2 + 570 * 4 + 21 * 3
    items.append({"text": "Les quatre robes — une version de chaque (celle recommandée)", "x": 24, "y": 18, "size": 32,
                  "bold": True, "color": TXT})
    items.append({"text": "Même pose, même échelle, caméra et lumière du jeu. En haut : incrustées au-dessus du dragon "
                  "actuel de la capture du joueur. Le choix est au joueur : les autres versions sont sur les planches "
                  "de chaque robe.", "x": 24, "y": 62, "size": 15, "color": SUB, "width": W - 48})
    ymax = 0
    for i, (robe, ids) in enumerate(RD.ROBE_ORDER):
        x = 24 + i * 591
        items.append({"text": robe, "x": x, "y": 104, "size": 18, "bold": True, "color": [214, 190, 140], "width": 570})
        ymax = max(ymax, _column(items, x, 132, reco[robe], stats))
    run_swift({"out": os.path.join(PDIR, "planche_ensemble.png"), "jpg": os.path.join(PDIR, "planche_ensemble.jpg"),
               "w": W, "h": int(ymax + 10), "bg": [38, 38, 36], "items": items}, "planche_ensemble")
    files.append("planche_ensemble")
    return files


def sheet_forme(rid):
    with open(os.path.join(RDIR, "forme_info.json")) as f:
        info = json.load(f)
    so, sg = info["selle_origine"], info["selle_gros"]
    items = []
    W = 24 * 2 + 570 * 2 + 21
    items.append({"text": f"Démonstration de forme — {rid} {RD.INFO[rid]['nom']}", "x": 24, "y": 18, "size": 30,
                  "bold": True, "color": TXT, "width": W - 48})
    items.append({"text": "À gauche la forme actuelle, à droite le corps 15 % plus épais (tronc, cou et queue en fondu) "
                  "et des cornes 50 % plus longues. Même texture (les UV ne changent pas), même pose, même échelle ; "
                  "le jeu place la selle moyenne de l'animation à la position du dragon, les deux sont donc alignés sur la selle.",
                  "x": 24, "y": 60, "size": 15, "color": SUB, "width": W - 48})
    y0 = 140
    for i, (nm, lab) in enumerate((("origine", "Forme actuelle"), ("gros", "Corps +15 %, cornes +50 %"))):
        x = 24 + i * 591
        y = y0
        items.append({"text": lab, "x": x, "y": y, "size": 23, "bold": True, "color": TXT})
        y += 40
        for key in ("capture", "vol", "sol"):
            p = os.path.join(RDIR, f"forme_{nm}_{key}.png")
            w, h = _size(p)
            items.append({"img": p, "x": x + (570 - w) / 2, "y": y, "w": w, "h": h})
            y += h + 14
        s = so if nm == "origine" else sg
        items.append({"text": f"Selle (hanches du cavalier) au repos : {s['idle']:.3f} étage au-dessus du sol ; "
                      f"en vol : {s['fly']:.3f} étage au-dessus de l'origine du modèle.", "x": x, "y": y, "size": 14,
                      "color": TXT, "width": 570})
        ymax = y + 50
    items.append({"text": "Coût d'une deuxième forme : 75 nouveaux .glb (+12,3 Mo, maillages non partagés), 75 scripts "
                  "de modèle, un jeu de points de selle et de gueule par forme dans DBL_ModelData.lua (le cavalier monte "
                  f"de {(sg['idle'] - so['idle']) * 2.449:.2f} case au repos), images 2D de secours en plus, "
                  "préchargement de 75 maillages de plus. Les images d'animation sont refaites automatiquement par "
                  "make_dragon3d.py (moins d'une minute).", "x": 24, "y": ymax, "size": 15, "color": TXT, "width": W - 48})
    run_swift({"out": os.path.join(PDIR, "planche_forme.png"), "jpg": os.path.join(PDIR, "planche_forme.jpg"),
               "w": W, "h": int(ymax + 100), "bg": [38, 38, 36], "items": items}, "planche_forme")


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "calib":
        calib()
    elif cmd == "panels":
        panels(sys.argv[2:] or None)
    elif cmd == "forme":
        forme_panels(sys.argv[2])
    elif cmd == "sheets":
        reco = dict(zip([r for r, _ in RD.ROBE_ORDER], sys.argv[2:6]))
        print(sheets(reco))
    elif cmd == "sheet_forme":
        sheet_forme(sys.argv[2])
