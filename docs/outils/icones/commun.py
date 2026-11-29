"""Elements communs aux trois styles : repere 2:1 des papiers, motifs d'ecriture, tete de dragon (profil), marque."""
import math
from pixlib import Img, Frame, C, mix, hsh

R21_U = (2, 1)     # axe u d'un papier pose en biais comme les icones du jeu (bords en escalier 2:1)
R21_V = (-1, 2)    # axe v (perpendiculaire)


def paper_frame(m, n, ox=None, oy=1, W=32):
    """repere d'une feuille m x n (unites = racine de 5 pixels) inscrite dans une icone W x W.
    coin (0,0) en haut ; bords 2:1."""
    w = 2 * m + n; h = m + 2 * n
    if ox is None:
        ox = (W - w) / 2 + n
    oy = oy if oy is not None else (W - h) / 2
    return Frame((ox, oy), R21_U, R21_V)


def words(u, row, umin, umax, seed, wmin=1.0, wmax=2.6, gap=0.55, last_frac=1.0):
    """vrai si u tombe dans un 'mot' de la ligne row (ecriture simulee)."""
    if u < umin or u > umax: return False
    x = umin + hsh(seed, row, 99) * 0.4
    k = 0
    end = umin + (umax - umin) * last_frac
    while x < end:
        L = wmin + (wmax - wmin) * hsh(seed, row, k)
        if x <= u < min(x + L, end):
            return True
        x += L + gap; k += 1
    return False


# ---------------------------------------------------------------- tete de dragon de profil (gueule a droite), 64 x 64
# polygones dans un carre 0..64 ; un seul dessin reutilise par les trois styles (mise a l'echelle possible)
DRAGON_HEAD = [  # contour du cou et de la tete, sens horaire, depart en bas a gauche
    (13, 62), (11, 52), (12, 43), (15, 35), (20, 28), (25, 23), (30, 19.5), (36, 18), (42, 18.5), (48, 20.5),
    (53, 23.5), (57, 26), (60.5, 28), (61.5, 30.5), (60, 32.5), (55, 33), (49, 33.5), (45, 34.5),  # levre sup.
    (52, 37), (57, 39.5), (58, 41.5), (55, 43.5), (48, 44), (42, 44.5), (37, 46.5), (33, 50), (31, 55), (30, 62),
]
HORN_1 = [(28, 21), (20, 14.5), (11, 10.5), (3, 10.5), (10, 14), (17, 19), (22, 25)]       # grande corne vers l'arriere
HORN_2 = [(36, 19), (31, 11.5), (24, 6), (18, 4.5), (22, 9), (27, 15), (31, 21)]       # petite corne
JAW_GAP = [(45, 34.5), (52, 36.5), (56, 38.5), (51, 38), (44, 36.5)]                  # interieur de la gueule
SPINES = [  # crete sur la nuque (triangles)
    [(15.5, 35), (8, 33), (13, 40)],
    [(12.5, 42), (5, 42), (11.5, 48)],
    [(11.2, 50), (4, 52), (11.3, 56)],
]
FRILL = [(24, 25), (17, 22.5), (13, 27), (18, 29.5)]                                     # collerette
EYE = (40.5, 25.5)
NOSTRIL = (56.5, 27.2)


def scale_pts(pts, s, dx=0, dy=0):
    return [(x * s + dx, y * s + dy) for x, y in pts]


def dragon_mask(s=1.0, dx=0, dy=0, W=64):
    """Img avec 4 regions codees : 'h' tete/cou, 'k' cornes, 'g' gueule, 's' crete."""
    m = Img(W, W)
    H = (1, 1, 1); K = (2, 2, 2); S = (3, 3, 3); G = (4, 4, 4)
    for sp in SPINES: m.poly(scale_pts(sp, s, dx, dy), S)
    m.poly(scale_pts(FRILL, s, dx, dy), S)
    m.poly(scale_pts(HORN_1, s, dx, dy), K)
    m.poly(scale_pts(HORN_2, s, dx, dy), K)
    m.poly(scale_pts(DRAGON_HEAD, s, dx, dy), H)
    m.poly(scale_pts(JAW_GAP, s, dx, dy), G)
    return m


# ---------------------------------------------------------------- marque du Creux (flamme), pour le style C
BRAND_7 = [  # flamme 7 x 8 : 'o' = trait, 'i' = coeur clair
    "...o...",
    "...oo..",
    "..ooo..",
    ".oo.oo.",
    ".o.i.o.",
    "oo.i.oo",
    "o.iii.o",
    ".ooooo.",
]
BRAND_5 = [  # petite flamme 5 x 6
    "..o..",
    "..oo.",
    ".ooo.",
    "oo.oo",
    "o.i.o",
    ".ooo.",
]
