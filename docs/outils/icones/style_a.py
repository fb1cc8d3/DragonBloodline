"""Style A - fidele au jeu : objets poses en biais (bords 2:1), aplats, une ombre interieure, contour sombre 1 px,
peu de couleurs ; metier en 4 gris (#000000, #747474, #b9b9b9, #ffffff) comme les 24 metiers du jeu.
    python3 -I -B style_a.py <dossier_sortie>
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import Img, Frame, C, mix, hsh, N4
from commun import paper_frame, words, dragon_mask

OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
OUTLINE = C('#1b1b1b')


def finish(im, shade, region=None, outline=OUTLINE):
    """ombre interieure a gauche et en bas (comme les papiers du jeu) puis contour exterieur."""
    if shade is not None:
        im.rim(shade, [(-1, 0), (0, 1)], region or (lambda x, y, q: True))
    im.outline(outline)
    return im


# ------------------------------------------------------------------ lettre de Meme (pliee en trois)
def lettre():
    im = Img(32, 32)
    m, n = 8.5, 10.6
    F = paper_frame(m, n, oy=1)
    P1, P2, CR = C('#dcc6a0'), C('#c9b088'), C('#a68a62')    # papier, pan a l'ombre, pli
    INK, INK2 = C('#4a3420'), C('#8d6c49')
    third = n / 3
    shift = [0.0, 0.35, 0.0]                                  # les pans ne tombent pas tout a fait droit

    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if v < 0 or v > n: return None
        k = min(2, int(v / third))
        uu = u - shift[k]
        if uu < 0 or uu > m: return None
        if k == 2 and uu > m - 1.3 and v > n - 1.3 and (uu - (m - 1.3)) + (v - (n - 1.3)) > 1.3:  # coin corne
            return None
        vv = v - k * third
        base = P2 if k == 1 else P1
        if k > 0 and vv < 0.42: return CR                      # pli (ombre sous le pan du dessus)
        if k == 1 and vv > third - 0.42: return P1             # arete claire du pli suivant
        # lignes d'ecriture
        row = int((vv - 0.75) / 1.2); fr = (vv - 0.75) - row * 1.2
        if vv > 0.75 and fr < 0.4 and vv < third - 0.45:
            last = 0.4 if (k == 2 and row == 1) else 1.0
            if words(uu, k * 10 + row, 1.0, m - 1.0, 7, wmin=1.3, wmax=3.0, gap=0.7, last_frac=last):
                return INK
        return base
    im.shader(f)
    # signature (petit trait en bas a droite du dernier pan)
    return finish(im, C('#b39670'))


# ------------------------------------------------------------------ page de Bible de famille (dechiree)
def bible():
    im = Img(32, 32)
    m, n = 9.0, 10.8
    F = paper_frame(m, n, oy=1)
    PAP, AGE = C('#e8d9a8'), C('#c9b37e')
    RED, RED2 = C('#8a2c22'), C('#b0574a')
    PRINT = C('#7d776a')
    RULE = C('#b9ad8c')
    INK = C('#3e3a5a')                       # encre bleu-noir des noms

    def torn(v):                             # bord gauche dechire (cote de la reliure)
        k = int(v * 1.6)
        return 0.1 + (0.9 if k % 2 else 0.2) * (0.6 + 0.4 * hsh(k, 3))

    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if v < 0 or v > n or u > m: return None
        if u < torn(v): return None
        # entete : filet rouge, titre imprime, filet rouge
        if 0.5 <= v < 0.9: return RED if 0.9 < u < m - 0.7 else PAP
        if 1.3 <= v < 1.7:
            return RED2 if words(u, 0, 2.2, m - 2.0, 5, wmin=1.2, wmax=2.0, gap=0.45) else PAP
        if 2.1 <= v < 2.5: return RED if 0.9 < u < m - 0.7 else PAP
        # lignes reglees avec des noms
        if v >= 3.0 and v < n - 0.6:
            row = int((v - 3.0) / 1.6); fr = (v - 3.0) - row * 1.6
            if 0.8 <= fr < 1.2 and 0.9 < u < m - 0.7: return RULE
            if 0.4 <= fr < 0.8:
                if words(u, row, 1.1, m - 3.2, 11, wmin=1.0, wmax=2.0, gap=0.45): return INK
                if words(u, row, m - 2.4, m - 1.0, 13, wmin=1.4, wmax=1.4): return INK   # annee
        if u > m - 0.9 or v > n - 0.6: return AGE
        return PAP
    im.shader(f)
    return finish(im, AGE)


# ------------------------------------------------------------------ note du dossier BRAISE (1958)
def note():
    im = Img(32, 32)
    m, n = 9.0, 10.8
    F = paper_frame(m, n, oy=1)
    PAP, PAP2 = C('#dadbd6'), C('#a6a8a4')
    TYPE, HEAD = C('#6c6c68'), C('#2e2e2e')
    RED = C('#b0352a')
    CLIP, CLIPD = C('#c4c8cc'), C('#6d7378')

    # tampon : rectangle tourne dans le repere du papier (cadre + barre interieure)
    su0, su1, sv0, sv1 = 3.2, 8.2, 6.0, 8.6

    def f(x, y, old):
        u, v = F.to_uv(x + .5, y + .5)
        if u < 0 or u > m or v < 0 or v > n: return None
        inst = su0 <= u <= su1 and sv0 <= v <= sv1
        if inst:
            if u < su0 + 0.45 or u > su1 - 0.45 or v < sv0 + 0.4 or v > sv1 - 0.4: return RED
            if sv0 + 0.95 <= v < sv0 + 1.35 and words(u, 1, su0 + 0.8, su1 - 0.8, 21, wmin=0.8, wmax=1.3, gap=0.4): return RED
            if sv0 + 1.75 <= v < sv0 + 2.15 and su0 + 1.3 < u < su1 - 1.3: return RED
            return PAP
        if 0.7 <= v < 1.1 and 0.9 < u < m - 3.0: return HEAD                    # en-tete
        if 1.5 <= v < 1.9 and 0.9 < u < m - 4.0: return HEAD
        if v >= 2.6 and v < n - 0.7:
            row = int((v - 2.6) / 1.2); fr = (v - 2.6) - row * 1.2
            if fr < 0.4 and words(u, row, 0.9, m - 0.9, 31, wmin=1.4, wmax=3.2, gap=0.5): return TYPE
        return PAP
    im.shader(f)
    im.rim(PAP2, [(-1, 0), (0, 1)], lambda x, y, q: True)
    # trombone sur le bord haut (dans le repere de la feuille), qui depasse du papier
    def seg(u0, v0, u1, v1, c):
        a = F.to_px(u0, v0); b = F.to_px(u1, v1); im.line(a[0], a[1], b[0], b[1], c)
    seg(1.2, -0.9, 1.2, 2.6, CLIP); seg(2.4, -0.9, 2.4, 2.0, CLIP)
    seg(1.2, -0.9, 2.4, -0.9, CLIP); seg(1.7, -0.3, 1.7, 1.6, CLIPD)
    im.outline(OUTLINE)
    return im


# ------------------------------------------------------------------ livres et carnet (vue 3/4 comme les livres du jeu)
def book_shape(im, T, a, b, t, cols, page_lines=True):
    """T sommet du plat ; a vecteur du bord haut-gauche, b du bord haut-droit ; t epaisseur (vers le bas).
    cols : dict cover, cover_d (ombre), spine, spine_l, pages, pages_d"""
    L = (T[0] + a[0], T[1] + a[1]); R = (T[0] + b[0], T[1] + b[1]); B = (L[0] + b[0], L[1] + b[1])
    Lb, Bb, Rb = (L[0], L[1] + t), (B[0], B[1] + t), (R[0], R[1] + t)
    im.poly([L, B, Bb, Lb], cols['spine'])                  # dos (cote gauche, en bas)
    im.poly([B, R, Rb, Bb], cols['pages'])                  # tranche des pages
    if page_lines:
        def pl(x, y, old):
            if old != cols['pages']: return ...
            return cols['pages_d'] if ((x + 2 * y) // 2) % 3 == 1 else ...
        im.shader(pl)
    im.poly([T, R, B, L], cols['cover'])                    # plat
    return L, R, B


def manuel(vol):
    im = Img(32, 32)
    cols = dict(cover=C('#7e3526'), spine=C('#4e1f17'), pages=C('#b5a77f'), pages_d=C('#7d7152'))
    T = (16, 0.6); a = (-15, 7.8); b = (15.4, 14.6); t = 5.6
    L, R, B = book_shape(im, T, a, b, t, cols)
    Fc = Frame(T, (a[0], a[1]), (b[0], b[1]))               # u le long du bord gauche (0..1), v vers la droite (0..1)
    HI, SH = C('#9a4a39'), C('#64291e')
    TITLE, EMB = C('#ddd0ae'), C('#d29b45')

    def f(x, y, old):
        if old != cols['cover']: return ...
        u, v = Fc.to_uv(x + .5, y + .5)
        # lignes de titre paralleles au bord gauche (comme le jeu)
        if 0.18 < u < 0.62 and 0.20 < v < 0.25: return TITLE
        if 0.26 < u < 0.54 and 0.30 < v < 0.35: return TITLE
        return ...
    im.shader(f)
    # embleme : petite flamme (dans le repere du plat, dessinee en pixels)
    cx, cy = Fc.to_px(0.42, 0.58)
    cx, cy = int(cx), int(cy)
    im.stamp(["..o..", ".ooo.", "oo.oo", ".ooo."], cx - 2, cy - 2, {'o': EMB})
    # numero de volume : 1 a 3 nervures dorees sur le dos (face gauche), bien visibles meme en petit
    GOLD = C('#c99a45')
    pos = {1: [0.5], 2: [0.36, 0.64], 3: [0.26, 0.5, 0.74]}[vol]
    for f_ in pos:
        x0 = L[0] + (B[0] - L[0]) * f_; y0 = L[1] + (B[1] - L[1]) * f_
        for k in range(1, int(t)):
            im.set(int(x0), int(y0 + k), GOLD)
    # ombrage : bord du dos plus clair (arrondi), ombre du plat le long du bord droit
    im.rim(HI, [(0, 1), (-1, 0)], lambda x, y, q: q == cols['cover'])
    im.outline(C('#1a0c09'))
    return im


def carnet():
    im = Img(32, 32)
    cols = dict(cover=C('#6b6440'), spine=C('#45402a'), pages=C('#cfc4a0'), pages_d=C('#9d916c'))
    T = (15, 3.5); a = (-12, 6.2); b = (13.8, 13.2); t = 3.6
    L, R, B = book_shape(im, T, a, b, t, cols)
    Fc = Frame(T, a, b)
    WORN, BAND, LAB, LABI, SCALE, SCALED = C('#8f8763'), C('#2c2a22'), C('#d9cfb0'), C('#6f6650'), C('#a8482c'), C('#6d2a18')

    def f(x, y, old):
        if old != cols['cover']: return ...
        u, v = Fc.to_uv(x + .5, y + .5)
        if 0.70 < v < 0.79: return BAND                                   # elastique
        if 0.20 < u < 0.66 and 0.20 < v < 0.46:                         # etiquette
            if 0.30 < u < 0.58 and 0.29 < v < 0.35: return LABI
            return LAB
        # usure : coins plus clairs
        d = min(u + v, (1 - u) + v, u + (1 - v), (1 - u) + (1 - v))
        if d < 0.16 or hsh(x, y, 5) < 0.07: return WORN
        return ...
    im.shader(f)
    # ecaille de dragon glissee entre les pages (marque-page), qui depasse sur la tranche
    sx, sy = B[0] + (R[0] - B[0]) * 0.55, B[1] + (R[1] - B[1]) * 0.55
    sx, sy = int(sx), int(sy)
    im.stamp(["...ss", "..sSS", ".sSS.", "sSS..", "sS..."], sx, sy - 1, {'s': SCALE, 'S': SCALED})
    im.rim(C('#7d7650'), [(0, 1), (-1, 0)], lambda x, y, q: q == cols['cover'])
    im.outline(C('#1c1b14'))
    return im


# ------------------------------------------------------------------ metier : tete de dragon, 4 gris
def metier():
    K, D, L, W = C('#000000'), C('#747474'), C('#b9b9b9'), C('#ffffff')
    m = dragon_mask()
    im = Img(64, 64)
    reg = {}
    for x, y, q in m.pixels():
        if q is None: continue
        reg[(x, y)] = q[0]
        im.set(x, y, {1: L, 2: L, 3: D, 4: K}[q[0]])
    # ombre : bas des cornes, gorge et machoire inferieure ; reflet sur le dessus
    def region(code):
        return lambda x, y, q: reg.get((x, y)) == code
    im.rim(W, [(0, -1), (-1, -1)], region(1))
    im.rim(W, [(0, -1)], region(2))
    im.rim(D, [(0, 1), (1, 1)], region(2))
    head = lambda x, y: reg.get((x, y)) == 1
    def lower(x, y, old):
        if not head(x, y): return ...
        # ombre propre : pres du bord bas ou droit de la forme (lumiere en haut a gauche)
        if not head(x, y + 3) or not head(x + 2, y + 3) or not head(x + 3, y + 1):
            if not (y < 30 and x > 44):       # pas sur le museau eclaire
                return D
        return ...
    im.shader(lower)
    # plaques du ventre sur l'avant du cou : traits noirs reguliers
    for y in range(47, 62, 3):
        for x in range(20, 40):
            if head(x, y) and not head(x + 4, y):
                im.set(x, y, K)
    # ecailles du cou : petits arcs
    for (x, y) in [(18, 40), (22, 36), (16, 48), (21, 45), (26, 41), (18, 55), (23, 52)]:
        im.set(x, y, D); im.set(x + 1, y + 1, D); im.set(x - 1, y + 1, D)
    # arcade sourciliere, oeil, narine, dents
    ex, ey = 40, 25
    for dx in range(-3, 4): im.set(ex + dx, ey - 3 + (1 if abs(dx) == 3 else 0), D)
    im.stamp(["KKKK.", "KWWKK", ".KKK."], ex - 2, ey - 1, {'K': K, 'W': W})
    im.stamp(["KK", "K."], 56, 26, {'K': K})
    for x in (47, 50, 53):
        im.set(x, 34, W); im.set(x + 1, 34, W); im.set(x, 35, W)
    for x in (49, 52):
        im.set(x, 39, W); im.set(x, 38, W)
    im.outline(K)
    # contour interieur entre cornes/crete et tete
    for x, y, q in list(im.pixels()):
        if reg.get((x, y)) in (2, 3):
            for dx, dy in N4:
                if reg.get((x + dx, y + dy)) == 1 and (x + dx, y + dy) not in [(ex, ey)]:
                    im.set(x, y, K); break
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    items = {
        'Item_DBL_LettreMeme': lettre(),
        'Item_DBL_PageBible': bible(),
        'Item_DBL_CarnetNid': carnet(),
        'Item_DBL_NoteBraise': note(),
        'Item_DBL_Manuel1': manuel(1),
        'Item_DBL_Manuel2': manuel(2),
        'Item_DBL_Manuel3': manuel(3),
        'profession_dbl_dragonnier': metier(),
    }
    for k, im in items.items():
        im.save(os.path.join(OUT, k + '.png'))
        print(k, im.w, 'x', im.h, len(im.colors()), 'couleurs')


if __name__ == '__main__':
    main()
