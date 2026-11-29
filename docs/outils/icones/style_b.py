"""Style B - encre et papier ancien : objets vus de face, contour a l'encre sepia (pas noir), ombres en hachures,
papier jauni avec rousseurs, seule couleur vive : le rouge des rubriques, du cachet et du tampon.
Metier : medaillon ovale grave (tete de dragon a l'encre sur papier).
    python3 -I -B style_b.py <dossier_sortie>
"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import Img, Frame, C, mix, hsh, N4
from commun import dragon_mask, words

OUT = sys.argv[1] if len(sys.argv) > 1 else '.'
INK = C('#2f2116')       # contour
INK2 = C('#6a4b33')      # hachures, ecriture
PAP = C('#ecdcb4')
PAP2 = C('#d6bf8e')      # ombre du papier
PAP3 = C('#b8975f')      # bord vieilli
FOX = C('#c9a46c')       # rousseurs
CREAM = C('#f6edd2')
RED = C('#8e3324')
RED2 = C('#b4553a')


def hatch(x, y, step=3):
    """hachure diagonale (/)"""
    return (x + y) % step == 0


def wobble(x, y, seed):
    return hsh(x // 3, y // 3, seed) < 0.12


def ink_text_row(im, y, x0, x1, seed, col=INK2, wmin=2, wmax=5, gap=1):
    """une ligne d'ecriture a la main : mots de 2 a 5 px, un pixel monte parfois (lettres hautes)"""
    x = x0 + int(hsh(seed, y) * 2)
    k = 0
    while x < x1:
        L = wmin + int((wmax - wmin + 1) * hsh(seed, y, k))
        for i in range(min(L, x1 - x)):
            up = False
            im.set(x + i, y - (1 if up else 0), col)
        x += L + gap + (1 if hsh(seed, y, k, 7) < 0.5 else 0); k += 1


def sheet(im, x0, y0, x1, y1, col=PAP, torn_left=False, seed=1):
    for y in range(y0, y1 + 1):
        xl = x0
        if torn_left:
            xl = x0 + int(3 * hsh(y // 2, seed)) + (1 if hsh(y, seed, 5) < 0.25 else 0)
        for x in range(xl, x1 + 1):
            im.set(x, y, col)


def age(im, seed, n_fox=4, region=None):
    """bord vieilli (pixels a cote du vide) et rousseurs"""
    im.rim(PAP3, [(1, 0), (0, 1)], region or (lambda x, y, q: q == PAP), outside=lambda x, y, n: n is None)
    pts = [(x, y) for x, y, q in im.pixels() if q == PAP]
    for i in range(n_fox):
        if not pts: break
        x, y = pts[int(hsh(seed, i) * len(pts))]
        im.set(x, y, FOX)
        if hsh(seed, i, 2) < 0.5 and im.get(x + 1, y) == PAP: im.set(x + 1, y, FOX)


# ------------------------------------------------------------------ lettre de Meme, pliee en trois (vue de face)
def lettre():
    im = Img(32, 32)
    sheet(im, 5, 3, 26, 28)
    # pan du milieu, plie vers l'arriere : ton plus fonce et hachures legeres
    for y in range(12, 20):
        for x in range(5, 27):
            im.set(x, y, PAP2 if not hatch(x, y, 4) or x > 22 else INK2 if False else PAP2)
    for x in range(5, 27):
        im.set(x, 11, INK2); im.set(x, 20, CREAM)               # pli creux puis arete claire
    # coin corne en bas a droite
    for i in range(4):
        for j in range(4 - i):
            im.set(26 - i, 28 - j, None)
    im.stamp(["...I", "..IP", ".IPP", "IIII"], 23, 25, {'I': INK, 'P': PAP2})
    # ecriture
    for y in (6, 8, 10):
        ink_text_row(im, y, 8, 25, 3)
    for y in (14, 16, 18):
        ink_text_row(im, y, 8, 25, 5)
    for y in (23,):
        ink_text_row(im, y, 8, 25, 9)
    ink_text_row(im, 25, 8, 15, 11)
    # signature : petite boucle
    im.stamp([".ii.", "i..i", ".iii"], 16, 24, {'i': INK2})
    age(im, 4, 3, region=lambda x, y, q: q in (PAP, PAP2))
    im.outline(INK)
    return im


# ------------------------------------------------------------------ page de Bible de famille, dechiree
def bible():
    im = Img(32, 32)
    sheet(im, 5, 2, 26, 29, torn_left=True, seed=3)
    # titre : filets rouges et lettrine
    for x in range(9, 25):
        im.set(x, 4, RED); im.set(x, 9, RED)
    for x in range(12, 22, 1):
        if hsh(x, 6) < 0.75: im.set(x, 6, INK2)
    for x in range(13, 21):
        if hsh(x, 7) < 0.6: im.set(x, 7, INK2)
    # cadre du registre des noms
    for x in range(9, 25):
        im.set(x, 12, INK2); im.set(x, 27, INK2)
    for y in range(12, 28):
        im.set(9, y, INK2); im.set(24, y, INK2)
    # noms (encre noire-bleue) et annees
    for i, y in enumerate((15, 18, 21, 24)):
        ink_text_row(im, y, 11, 19, 20 + i, col=C('#2d2b40'), wmin=2, wmax=4)
        for x in range(20, 23): im.set(x, y, C('#2d2b40'))
        for x in range(11, 23):
            if im.get(x, y + 1) == PAP: im.set(x, y + 1, PAP2)    # reglure
    age(im, 7, 5)
    im.outline(INK)
    return im


# ------------------------------------------------------------------ carnet du nid (vue de face, cuir use, ficelle)
def carnet():
    im = Img(32, 32)
    LEA, LEA2, LEA3 = C('#6e4a2c'), C('#4b301c'), C('#8d6741')
    # tranche des pages (a droite et en bas, decalee)
    for y in range(6, 29):
        for x in range(23, 26):
            im.set(x, y, PAP if (y % 2) else PAP2)
    for x in range(9, 26):
        im.set(x, 29, PAP2)
    # couverture
    for y in range(4, 29):
        for x in range(7, 24):
            im.set(x, y, LEA)
    for (x, y) in [(7, 4), (23, 4), (7, 28), (23, 28)]:
        im.set(x, y, None)
    # hachures d'ombre sur le tiers droit, usure claire sur les bords
    for y in range(5, 28):
        for x in range(18, 23):
            if hatch(x, y, 3): im.set(x, y, LEA2)
    for y in range(4, 29):
        if hsh(y, 8) < 0.5: im.set(8, y, LEA3)
    for x in range(8, 23):
        if hsh(x, 9) < 0.5: im.set(x, 5, LEA3)
    # etiquette
    for y in range(8, 13):
        for x in range(10, 19):
            im.set(x, y, PAP)
    for x in range(11, 18):
        if hsh(x, 10) < 0.8: im.set(x, 10, INK2)
    # ficelle (horizontale) avec boucle qui pend
    for x in range(7, 26):
        im.set(x, 18, CREAM if x % 3 else PAP3)
    im.stamp(["c.c", "c.c", ".c.", ".c."], 24, 19, {'c': CREAM})
    # ecaille de dragon glissee en haut
    im.stamp(["..r", ".rR", "rRR", "rR."], 19, 1, {'r': RED2, 'R': RED})
    im.outline(INK)
    return im


# ------------------------------------------------------------------ note du dossier BRAISE (1958), tapee, tampon rouge
def note():
    im = Img(32, 32)
    P = C('#e9e3cb')
    sheet(im, 5, 2, 26, 29, col=P)
    TYPE = C('#3b3833')
    # en-tete
    for x in range(8, 18): im.set(x, 5, TYPE)
    for x in range(8, 14): im.set(x, 7, TYPE)
    for x in range(20, 24): im.set(x, 5, TYPE)
    # lignes tapees (regulieres)
    for i, y in enumerate(range(10, 28, 2)):
        x = 8; k = 0
        end = 24 if i % 4 != 3 else 17
        while x < end:
            L = 2 + int(4 * hsh(i, k, 4))
            for j in range(min(L, end - x)):
                im.set(x + j, y, TYPE if hsh(i, k, j) > 0.08 else P)
            x += L + 1; k += 1
    # tampon rouge, de travers, encre usee
    # (rectangle 15 x 8 incline d'un pixel tous les 7 : bords nets a cette taille)
    for j in range(8):
        for i in range(15):
            x = 11 + i; y = 18 + j - (i // 7)
            edge = i in (0, 14) or j in (0, 7)
            mid = j in (3, 4) and 2 <= i <= 12 and i % 4 != 1
            if edge or mid:
                im.set(x, y, RED if hsh(x, y, 77) > 0.08 else C('#c77a66'))
            else:
                im.set(x, y, P)
    # agrafe en haut a gauche
    im.stamp(["g..", ".g.", "..g"], 6, 2, {'g': C('#8a8f94')})
    im.rim(C('#c9bf9f'), [(1, 0), (0, 1)], lambda x, y, q: q == P, outside=lambda x, y, n: n is None)
    im.outline(INK)
    return im


# ------------------------------------------------------------------ manuel du dragonnier (vue de face), numero en chiffres romains
ROMAN = {1: ["i", "i", "i", "i", "i"], 2: ["i.i", "i.i", "i.i", "i.i", "i.i"], 3: ["i.i.i", "i.i.i", "i.i.i", "i.i.i", "i.i.i"]}


def manuel(vol):
    im = Img(32, 32)
    LEA, LEA2, LEA3, GOLD, GOLD2 = C('#5c3321'), C('#3c2015'), C('#7a4630'), C('#c8a25a'), C('#8e6d36')
    # tranche des pages a droite et en bas
    for y in range(4, 30):
        for x in range(25, 28):
            im.set(x, y, PAP if (y % 2) else PAP2)
    for x in range(8, 28): im.set(x, 30, PAP2)
    # dos (a gauche) puis plat
    for y in range(2, 30):
        for x in range(4, 8): im.set(x, y, LEA2)
        for x in range(8, 26): im.set(x, y, LEA)
    for y in (5, 26):
        for x in range(4, 8): im.set(x, y, GOLD2)
    for y in range(2, 30): im.set(8, y, LEA3)
    # cadre dore du plat
    for x in range(10, 24): im.set(x, 4, GOLD2); im.set(x, 27, GOLD2)
    for y in range(4, 28): im.set(10, y, GOLD2); im.set(23, y, GOLD2)
    # etiquette avec le numero romain
    for y in range(6, 13):
        for x in range(12, 22): im.set(x, y, PAP)
    r = ROMAN[vol]; w = len(r[0])
    im.stamp(r, 17 - (w + 1) // 2, 7, {'i': INK})
    # vignette : tete de dragon minuscule (profil), gravee en or
    im.stamp([
        "....gg....",
        "...g..g...",
        "..g.gggg..",
        ".gg.ggg.gg",
        "g..gggggg.",
        "g.gg..g...",
        ".gg..g....",
        "..g..g....",
        "...gg.....",
    ], 12, 15, {'g': GOLD})
    # hachures d'ombre sur la droite du plat
    for y in range(3, 29):
        for x in range(22, 25):
            if hatch(x, y, 3) and im.get(x, y) == LEA: im.set(x, y, LEA2)
    im.outline(INK)
    return im


# ------------------------------------------------------------------ metier : medaillon ovale grave
def metier():
    im = Img(64, 64)
    cx, cy, rx, ry = 32, 32, 27.0, 30.0
    FIELD, FIELD2 = C('#d2b47c'), C('#c2a268')
    for x, y, _ in list(im.pixels()):
        d = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2
        if d <= 1:
            if d > 0.86: im.set(x, y, PAP3)
            elif d > 0.80: im.set(x, y, INK)
            else: im.set(x, y, FIELD2 if y % 3 == 0 else FIELD)     # fond grave (traits horizontaux)
    m = dragon_mask(s=0.74, dx=9, dy=9)
    reg = {}
    for x, y, q in m.pixels():
        if q is None: continue
        d = ((x + .5 - cx) / rx) ** 2 + ((y + .5 - cy) / ry) ** 2
        if d > 0.78: continue
        reg[(x, y)] = q[0]
        im.set(x, y, CREAM if q[0] in (1, 2) else INK2 if q[0] == 3 else INK)
    head = lambda x, y: reg.get((x, y)) == 1
    # hachures sur le cote ombre (bas et droite de la forme)
    for (x, y), k in reg.items():
        if k == 1 and (not head(x, y + 4) or not head(x + 3, y + 3)) and hatch(x, y, 3):
            im.set(x, y, INK2)
        if k == 2 and not reg.get((x, y + 1)) == 2:
            im.set(x, y, INK2)
    # contour a l'encre des formes du dragon
    ch = []
    for (x, y), k in reg.items():
        for dx, dy in N4:
            if reg.get((x + dx, y + dy)) != k and not (k == 4 or reg.get((x + dx, y + dy)) == 4 and k == 1 and False):
                if reg.get((x + dx, y + dy)) is None or (k in (2, 3) and reg.get((x + dx, y + dy)) == 1):
                    ch.append((x, y)); break
    for x, y in ch: im.set(x, y, INK)
    # gueule : trait d'encre elargi
    from commun import JAW_GAP, scale_pts
    im.poly(scale_pts([(44, 33.8), (53, 36.2), (57.5, 38.6), (51, 38.6), (44, 37.2)], 0.74, 9, 9), INK)
    # oeil, narine, dents, ecailles
    ex, ey = int(40.5 * 0.74 + 9), int(25.5 * 0.74 + 9)
    im.stamp(["iii", "i.i"], ex - 1, ey - 1, {'i': INK})
    im.set(int(56.5 * 0.74 + 9), int(27.2 * 0.74 + 9), INK)
    for (x, y) in [(23, 39), (27, 36), (21, 45), (26, 43), (24, 49)]:
        if head(x, y): im.set(x, y, INK2); im.set(x + 1, y, INK2)
    im.outline(INK)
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
