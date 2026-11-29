"""Planches de choix des icones (une par style + une comparaison).
    python3 -I -B apercu.py <dossier icones>
Chaque planche : icones x4 (pixels nets) avec leur nom ; taille reelle (32 px) et taille par defaut de la liste
d'inventaire (16 px : ISInventoryPane dessine l'icone en min(hauteur de ligne - 2, 32), ligne = max(18, police) x zoom) ;
metier x4 et dans une liste imitee de l'ecran de creation (ligne de 70 px, icone 64 px a x = 8, nom a x = 74) ;
inventaire imite (fond noir a 50 %, lignes alternees, texte de categorie bleu-gris 0.6/0.6/0.8).
Aucune image du jeu n'est copiee dans ces planches.
"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import Img, Canvas

ROOT = sys.argv[1]
ITEMS = [  # fichier, nom affiche, categorie affichee
    ('Item_DBL_LettreMeme', 'Lettre de Meme', 'Litterature'),
    ('Item_DBL_PageBible', 'Page de Bible de famille', 'Litterature'),
    ('Item_DBL_CarnetNid', 'Carnet du nid', 'Litterature'),
    ('Item_DBL_NoteBraise', 'Note du dossier BRAISE', 'Litterature'),
    ('Item_DBL_Manuel1', 'Manuel du dragonnier, vol. 1', 'Livre de competence'),
    ('Item_DBL_Manuel2', 'Manuel du dragonnier, vol. 2', 'Livre de competence'),
    ('Item_DBL_Manuel3', 'Manuel du dragonnier, vol. 3', 'Livre de competence'),
]
SHORT = ['LETTRE', 'BIBLE', 'CARNET', 'NOTE BRAISE', 'MANUEL 1', 'MANUEL 2', 'MANUEL 3']
STYLES = {
    'A': 'STYLE A - FIDELE AU JEU',
    'B': 'STYLE B - ENCRE ET PAPIER ANCIEN',
    'C': 'STYLE C - LA MARQUE DU CREUX',
}
BG = (52, 50, 48)
WORLD = (64, 74, 52)          # herbe sombre sous la fenetre d'inventaire (fond imite)
TXT = (230, 230, 230)
DIM = (150, 150, 150)


def load(style, name):
    return Img.load(os.path.join(ROOT, 'style' + style, name + '.png'))


def inventory(cv, x, y, ims, row_h, width, title):
    """fenetre d'inventaire imitee ; icone = min(row_h - 2, 32), texte 5x7 a l'echelle 2 (proche de la petite police)"""
    tex = min(row_h - 2, 32)
    head = 22; n = len(ims)
    H = 20 + head + n * row_h + 6
    cv.rect(x - 10, y - 10, width + 20, H + 20, WORLD)                 # le monde derriere
    cv.rect(x, y, width, H, (0, 0, 0), 0.5)                            # fond du panneau (noir 50 %)
    cv.rect(x, y, width, 20, (28, 28, 28), 0.9)                        # barre de titre
    cv.text(title, x + 6, y + 6, (220, 220, 220))
    hy = y + 20
    cv.rect(x, hy, width, head, (40, 40, 40), 0.9)
    cv.text('TYPE', x + 46, hy + 8, (200, 200, 200))
    cv.text('CATEGORIE', x + width - 150, hy + 8, (200, 200, 200))
    col2 = x + 40
    for i, (im, name, cat) in enumerate(ims):
        ry = hy + head + i * row_h
        if i % 2: cv.rect(col2, ry, width - 40, row_h, (255, 255, 255), 0.02)
        else: cv.rect(col2, ry, width - 40, row_h, (0, 0, 0), 0.2)
        ix = col2 - tex - (row_h - tex) // 2; iy = ry + (row_h - tex) // 2
        if tex == 32: cv.img(im, ix, iy)
        else: cv.img_scaled(im, ix, iy, tex)
        k = 2 if row_h >= 18 else 1
        ty = ry + (row_h - 7 * k) // 2
        cv.text(name, col2 + 8, ty + (1 if k == 2 else 0), (200, 200, 200), 1 if row_h < 30 else 2) if False else None
        cv.text(name, col2 + 8, ry + (row_h - 7) // 2, (215, 215, 215))
        cv.text(cat, x + width - 150, ry + (row_h - 7) // 2, (153, 153, 204))
    cv.border(x, y, width, H, (90, 90, 90))
    return H


def prof_list(cv, x, y, prof, width):
    """liste des metiers imitee : 4 lignes de 70 px ; notre metier selectionne (rouille 0.7/0.35/0.15 a 30 %)"""
    rows = [('CHOMEUR', None), ('ELEVEUR', None), ('DRAGONNIER', prof), ('VETERAN', None)]
    cv.rect(x - 10, y - 10, width + 20, 70 * len(rows) + 20, (20, 20, 22))
    cv.rect(x, y, width, 70 * len(rows), (0, 0, 0), 0.8)
    for i, (name, im) in enumerate(rows):
        ry = y + i * 70
        cv.border(x, ry, width, 69, (102, 102, 102), 0.5)
        if im is not None:
            cv.rect(x, ry, width, 69, (178, 89, 38), 0.3)
            cv.img(im, x + 8, ry + 3)
        else:
            cv.border(x + 8, ry + 3, 64, 64, (70, 70, 70))             # emplacement d'une icone du jeu (non copiee)
            cv.text('JEU', x + 31, ry + 32, (90, 90, 90))
        cv.text(name, x + 74, ry + 28, (230, 230, 230), 2 if False else 1)
    return 70 * len(rows)


def board(style):
    ims = [load(style, f) for f, _, _ in ITEMS]
    prof = load(style, 'profession_dbl_dragonnier')
    W = 1240; H = 980
    cv = Canvas(W, H, BG)
    cv.text(STYLES[style], 24, 18, TXT, 3)
    # 1. objets x4
    y = 64
    cv.text('OBJETS X4 (32 PX, PIXELS NETS)', 24, y, DIM, 2); y += 26
    x = 24
    for im, s in zip(ims, SHORT):
        cv.rect(x, y, 136, 136, (44, 42, 40))
        cv.img(im, x + 4, y + 4, 4)
        cv.text(s, x + 4, y + 142, TXT)
        x += 168
    y += 166
    # 2. taille reelle et 16 px
    cv.text('TAILLE REELLE : 32 PX (ZOOM DE L\'INVENTAIRE) ET 16 PX (LISTE PAR DEFAUT)', 24, y, DIM, 2); y += 26
    x = 24
    for im in ims:
        cv.img(im, x, y)
        cv.img_scaled(im, x + 40, y + 8, 16)
        x += 168
    y += 52
    # 3. metier
    cv.text('METIER (64 PX) : X4, TAILLE REELLE, LISTE DES METIERS', 24, y, DIM, 2); y += 26
    cv.rect(24, y, 264, 264, (44, 42, 40)); cv.img(prof, 28, y + 4, 4)
    cv.img(prof, 304, y)
    prof_list(cv, 400, y, prof, 330)
    # 4. inventaires (a droite du metier)
    inv = [(im, name, cat) for im, (_, name, cat) in zip(ims, ITEMS)]
    # icones reduites a 16 px puis agrandies x4 : ce que l'oeil voit vraiment dans la liste par defaut
    cv.text('16 PX AGRANDI X4 (LISIBILITE)', 770, y - 2, DIM)
    xx, yy = 770, y + 12
    for i, im in enumerate(ims):
        small = Canvas(16, 16, (30, 30, 30)); small.img_scaled(im, 0, 0, 16)
        for py in range(16):
            for px in range(16):
                o = (py * 16 + px) * 3
                cv.rect(xx + px * 4, yy + py * 4, 4, 4, tuple(small.b[o:o+3]))
        xx += 72
        if i == 5: xx, yy = 770, yy + 72
    cv.text('(FOND 30,30,30 ; MOYENNE DE SURFACE)', 770, yy + 72, DIM)
    y2 = y + 300
    inventory(cv, 24, y2, inv, 34, 560, 'INVENTAIRE - ZOOM, LIGNES 34 PX (ICONE 32)')
    inventory(cv, 640, y2, inv, 18, 560, 'INVENTAIRE - LIGNES 18 PX (ICONE 16)')
    out = os.path.join(ROOT, 'apercu_style%s.png' % style)
    cv.save(out); print(out)


def comparison():
    """les trois styles cote a cote : x4 et taille reelle, puis metier"""
    W = 1240; H = 650
    cv = Canvas(W, H, BG)
    cv.text('COMPARAISON DES TROIS STYLES', 24, 18, TXT, 3)
    y = 64
    for st in 'ABC':
        ims = [load(st, f) for f, _, _ in ITEMS]
        cv.text(STYLES[st], 24, y, DIM, 2); y += 22
        x = 24
        for im in ims:
            cv.img(im, x, y, 3)
            cv.img(im, x + 100, y + 32)
            cv.img_scaled(im, x + 104, y + 70, 16)
            x += 150
        prof = load(st, 'profession_dbl_dragonnier')
        y += 104
    y += 6
    cv.text('METIER : A, B, C (X2 PUIS TAILLE REELLE)', 24, y, DIM, 2); y += 24
    x = 24
    for st in 'ABC':
        prof = load(st, 'profession_dbl_dragonnier')
        cv.rect(x, y, 136, 136, (44, 42, 40)); cv.img(prof, x + 4, y + 4, 2)
        cv.img(prof, x + 150, y + 36)
        cv.text(st, x + 4, y + 142, TXT, 2)
        x += 260
    out = os.path.join(ROOT, 'apercu_comparaison.png')
    cv.save(out); print(out)


if __name__ == '__main__':
    for s in 'ABC':
        board(s)
    comparison()
