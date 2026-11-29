"""Style C - la marque du Creux : objets en biais comme le jeu, mais palette rouille / suie / braise, papiers roussis
(un coin brule) et la meme petite flamme (la marque des familles) sur chaque objet : cachet de cire, marque dans la
marge, fer rouge sur le carnet, flamme du tampon BRAISE, embleme des manuels. Les trois manuels portent les trois
« robes » des dragons : Rouille des collines, Noir de gouffre, Gris de riviere. Metier : la marque au fer, ronde.
    python3 -I -B style_c.py <dossier_sortie>
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import Img, Frame, C, mix, hsh, N4
from commun import paper_frame, words, dragon_mask
from style_a import book_shape

OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
CHAR = C('#1e1412')
SOOT, SOOT2 = C('#3a2a24'), C('#5e4334')
RUST, RUST_D, RUST_L = C('#9c4428'), C('#6a2a1a'), C('#c0603a')
EMB, EMB_L, EMB_D = C('#f0a040'), C('#ffd98a'), C('#c8622a')
BONE, BONE2, BONE3 = C('#e6d9bb'), C('#cdb993'), C('#9e835c')
INKB = C('#3b2418')

FLAME7 = ["...o...", "...oo..", "..ooo..", "..oooo.", ".ooiooo", ".oiiioo", "ooiiioo", ".ooooo."]
FLAME5 = ["..o..", "..oo.", ".ooo.", "ooioo", "oiiio", ".ooo."]


def scorch(F, u, v, cu, cv, r, seed):
    """coin brule autour du point local (cu, cv) : None (brule), SOOT (bord noirci), BONE3 (roussi) ou None-test"""
    ang = math.atan2(v - cv, u - cu)
    rr = r * (0.8 + 0.4 * hsh(int(ang * 4) + 20, seed))
    d = math.hypot(u - cu, v - cv)
    if d < rr: return 'gone'
    if d < rr + 0.45: return SOOT
    if d < rr + 1.1: return BONE3
    return None


def paper(im, F, m, n, f_inner, corner, r, seed, base=BONE, edge=BONE2):
    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if u < 0 or u > m or v < 0 or v > n: return None
        s = scorch(F, u, v, corner[0], corner[1], r, seed)
        if s == 'gone': return None
        r_ = f_inner(u, v)
        if s is not None and r_ not in (CHAR,): return s
        return r_ if r_ is not None else base
    im.shader(f)
    im.rim(edge, [(-1, 0), (0, 1)], lambda x, y, q: q == base, outside=lambda x, y, q: q is None)


# ------------------------------------------------------------------ lettre de Meme : pliee, cachet de cire a la flamme
def lettre():
    im = Img(32, 32)
    m, n = 8.5, 10.6
    F = paper_frame(m, n, oy=1)
    third = n / 3

    def inner(u, v):
        k = min(2, int(v / third)); vv = v - k * third
        if k > 0 and vv < 0.42: return BONE3
        row = int((vv - 0.75) / 1.2); fr = (vv - 0.75) - row * 1.2
        if vv > 0.75 and fr < 0.4 and vv < third - 0.45:
            if words(u, k * 10 + row, 1.0, m - 1.0, 7, wmin=1.3, wmax=3.0, gap=0.7): return INKB
        return BONE2 if k == 1 else None
    paper(im, F, m, n, inner, (0, n), 1.6, 3)
    # cachet de cire rouille avec la flamme, sur le pan du bas
    cx, cy = F.to_px(m * 0.62, n * 0.80)
    cx, cy = int(cx), int(cy)
    im.stamp([".rrrrr.", "rrrrrrr", "rrrrrrr", "rrrrrrr", "rrrrrrr", "rrrrrrr", ".rrrrr."], cx - 3, cy - 3, {'r': RUST})
    im.stamp(FLAME5, cx - 2, cy - 3, {'o': EMB_D, 'i': EMB})
    im.set(cx - 3, cy - 3, RUST_D); im.set(cx + 3, cy + 3, RUST_D)
    im.outline(CHAR)
    return im


# ------------------------------------------------------------------ page de Bible : dechiree, roussie, marque dans la marge
def bible():
    im = Img(32, 32)
    m, n = 9.0, 10.8
    F = paper_frame(m, n, oy=1)

    def torn(v):
        k = int(v * 1.6)
        return 0.1 + (0.9 if k % 2 else 0.2) * (0.6 + 0.4 * hsh(k, 3))

    def inner(u, v):
        if u < torn(v): return 'cut'
        if 0.5 <= v < 0.9: return RUST if 0.9 < u < m - 1.8 else None
        if 1.3 <= v < 1.7: return INKB if words(u, 0, 2.2, m - 3.0, 5, wmin=1.2, wmax=2.0, gap=0.45) else None
        if 2.1 <= v < 2.5: return RUST if 0.9 < u < m - 1.8 else None
        if v >= 3.0 and v < n - 0.6:
            row = int((v - 3.0) / 1.6); fr = (v - 3.0) - row * 1.6
            if 0.4 <= fr < 0.8:
                if words(u, row, 2.6, m - 2.2, 11, wmin=1.0, wmax=2.0, gap=0.45): return INKB
        return None

    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if u < 0 or u > m or v < 0 or v > n: return None
        r_ = inner(u, v)
        if r_ == 'cut': return None
        s = scorch(F, u, v, m, 0, 2.0, 9)
        if s == 'gone': return None
        if s is not None: return s
        return r_ if r_ is not None else BONE
    im.shader(f)
    im.rim(BONE2, [(-1, 0), (0, 1)], lambda x, y, q: q == BONE, outside=lambda x, y, q: q is None)
    # la marque des familles dessinee dans la marge gauche, a l'encre rouille
    px, py = F.to_px(1.25, 6.3)
    im.stamp(FLAME5, int(px) - 2, int(py) - 3, {'o': RUST, 'i': RUST_L})
    im.outline(CHAR)
    return im


# ------------------------------------------------------------------ carnet du nid : cuir noir, marque au fer, ecaille
def carnet():
    im = Img(32, 32)
    cols = dict(cover=C('#4a3c34'), spine=C('#2a211d'), pages=C('#cdbd98'), pages_d=C('#8f7d5c'))
    T = (15, 3.5); a = (-12, 6.2); b = (13.8, 13.2); t = 3.6
    L, R, B = book_shape(im, T, a, b, t, cols)
    Fc = Frame(T, a, b)
    WORN = C('#6e5b4e')

    def f(x, y, old):
        if old != cols['cover']: return ...
        u, v = Fc.to_uv(x + .5, y + .5)
        if 0.72 < v < 0.81: return RUST                                # elastique rouille
        d = min(u + v, (1 - u) + v, u + (1 - v), (1 - u) + (1 - v))
        if d < 0.16 or hsh(x, y, 5) < 0.06: return WORN
        return ...
    im.shader(f)
    cx, cy = Fc.to_px(0.45, 0.40)
    im.stamp(FLAME7, int(cx) - 3, int(cy) - 4, {'o': EMB_D, 'i': EMB})        # marque au fer
    sx, sy = B[0] + (R[0] - B[0]) * 0.55, B[1] + (R[1] - B[1]) * 0.55
    im.stamp(["...ss", "..sSS", ".sSS.", "sSS..", "sS..."], int(sx), int(sy) - 1, {'s': RUST_L, 'S': RUST})
    im.rim(C('#66564b'), [(0, 1), (-1, 0)], lambda x, y, q: q == cols['cover'])
    im.outline(CHAR)
    return im


# ------------------------------------------------------------------ note BRAISE : papier de l'armee, tampon a la flamme
def note():
    im = Img(32, 32)
    m, n = 9.0, 10.8
    F = paper_frame(m, n, oy=1)
    PAP, PAP2 = C('#d3d2c4'), C('#a6a596')
    TYPE, HEAD = C('#5d5b55'), C('#2a2826')
    RED = C('#b23a24')
    su0, su1, sv0, sv1 = 1.6, 8.4, 5.6, 9.0

    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if u < 0 or u > m or v < 0 or v > n: return None
        s = scorch(F, u, v, m, n, 1.4, 4)
        if s == 'gone': return None
        if s is not None: return s
        if 0.7 <= v < 1.1 and 0.9 < u < m - 3.0: return HEAD
        if 1.5 <= v < 1.9 and 0.9 < u < m - 4.0: return HEAD
        if v >= 2.6 and v < n - 0.7:
            row = int((v - 2.6) / 1.2); fr = (v - 2.6) - row * 1.2
            if fr < 0.4 and words(u, row, 0.9, m - 0.9, 31, wmin=1.4, wmax=3.2, gap=0.5): return TYPE
        return PAP
    im.shader(f)
    # tampon droit (pose de travers par rapport a la feuille) : cadre, flamme, deux barres de texte
    sx, sy = 10, 16
    for i in range(15):
        for j in range(8):
            if i in (0, 14) or j in (0, 7): im.set(sx + i, sy + j, RED)
            elif im.get(sx + i, sy + j) is not None: im.set(sx + i, sy + j, PAP)
    im.stamp(FLAME5, sx + 2, sy + 1, {'o': RED, 'i': C('#e08a5a')})
    for i in range(8, 13): im.set(sx + i, sy + 3, RED)
    for i in range(8, 12): im.set(sx + i, sy + 5, RED)
    im.rim(PAP2, [(-1, 0), (0, 1)], lambda x, y, q: q == PAP, outside=lambda x, y, q: q is None)
    im.outline(CHAR)
    return im


# ------------------------------------------------------------------ manuels : les trois robes
ROBES = {
    1: dict(cover=C('#8e3b25'), spine=C('#5a2216'), hi=C('#ad5236')),     # Rouille des collines
    2: dict(cover=C('#35302d'), spine=C('#1d1a18'), hi=C('#4f4743')),     # Noir de gouffre
    3: dict(cover=C('#5d6f78'), spine=C('#3a464d'), hi=C('#7b8e97')),     # Gris de riviere
}


def manuel(vol):
    im = Img(32, 32)
    r = ROBES[vol]
    cols = dict(cover=r['cover'], spine=r['spine'], pages=C('#c9b994'), pages_d=C('#8a7a58'))
    T = (16, 0.6); a = (-15, 7.8); b = (15.4, 14.6); t = 5.6
    L, R, B = book_shape(im, T, a, b, t, cols)
    Fc = Frame(T, a, b)

    def f(x, y, old):
        if old != cols['cover']: return ...
        u, v = Fc.to_uv(x + .5, y + .5)
        if 0.16 < u < 0.64 and 0.19 < v < 0.24: return BONE
        if 0.24 < u < 0.56 and 0.29 < v < 0.34: return BONE
        return ...
    im.shader(f)
    cx, cy = Fc.to_px(0.45, 0.60)
    im.stamp(FLAME7, int(cx) - 3, int(cy) - 4, {'o': EMB_D, 'i': EMB_L})
    pos = {1: [0.5], 2: [0.36, 0.64], 3: [0.26, 0.5, 0.74]}[vol]
    for f_ in pos:
        x0 = L[0] + (B[0] - L[0]) * f_; y0 = L[1] + (B[1] - L[1]) * f_
        for k in range(1, int(t)):
            im.set(int(x0), int(y0 + k), EMB)
    im.rim(r['hi'], [(0, 1), (-1, 0)], lambda x, y, q: q == cols['cover'])
    im.outline(CHAR)
    return im


# ------------------------------------------------------------------ metier : la marque au fer (rond)
def metier():
    im = Img(64, 64)
    cx = cy = 32
    for x, y, _ in list(im.pixels()):
        d = math.hypot(x + .5 - cx, y + .5 - cy)
        if d <= 30.5:
            if d > 28.5: im.set(x, y, RUST_D)
            elif d > 26.5: im.set(x, y, EMB_D)
            elif d > 25.5: im.set(x, y, RUST_D)
            else: im.set(x, y, SOOT)
    # petites flammes sur l'anneau (haut, bas, cotes)
    m = dragon_mask(s=0.72, dx=11, dy=8)
    reg = {}
    for x, y, q in m.pixels():
        if q is None: continue
        if math.hypot(x + .5 - cx, y + .5 - cy) > 25: continue
        reg[(x, y)] = q[0]
        im.set(x, y, {1: RUST, 2: BONE2, 3: RUST_D, 4: CHAR}[q[0]])
    head = lambda x, y: reg.get((x, y)) == 1
    for (x, y), k in reg.items():
        if k == 1 and (reg.get((x, y - 1)) is None or reg.get((x - 1, y - 1)) is None): im.set(x, y, EMB)
        elif k == 1 and (not head(x, y + 3) or not head(x + 2, y + 3)): im.set(x, y, RUST_D)
    # contour charbon autour du dragon (dans le disque)
    ch = []
    for (x, y), k in reg.items():
        for dx, dy in N4:
            nb = reg.get((x + dx, y + dy))
            if k in (2, 3) and nb == 1:
                ch.append((x, y)); break
    ring = []
    for x, y, q in im.pixels():
        if q == SOOT and any(reg.get((x + dx, y + dy)) for dx, dy in N4):
            ring.append((x, y))
    for x, y in ring: im.set(x, y, CHAR)
    for x, y in ch:
        if reg.get((x, y)) in (2, 3): im.set(x, y, CHAR)
    # oeil de braise, narine, dents
    ex, ey = int(40.5 * 0.72 + 11), int(25.5 * 0.72 + 8)
    im.stamp(["cccc", "cEEc", ".cc."], ex - 1, ey - 1, {'c': CHAR, 'E': EMB_L})
    im.set(int(56.5 * 0.72 + 11), int(27.2 * 0.72 + 8), CHAR)
    for x in (45, 47):
        im.set(x, 33, BONE)
    im.outline(CHAR)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    items = {
        'Item_DBL_LettreMeme': lettre(), 'Item_DBL_PageBible': bible(), 'Item_DBL_CarnetNid': carnet(),
        'Item_DBL_NoteBraise': note(), 'Item_DBL_Manuel1': manuel(1), 'Item_DBL_Manuel2': manuel(2),
        'Item_DBL_Manuel3': manuel(3), 'profession_dbl_dragonnier': metier(),
    }
    for k, im in items.items():
        im.save(os.path.join(OUT, k + '.png'))
        print(k, im.w, 'x', im.h, len(im.colors()), 'couleurs')


if __name__ == '__main__':
    main()
