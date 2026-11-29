"""Mesure des couleurs des textures d'interface du jeu (copies locales dans mesure/, jamais publiees)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'icones'))
from png_rw import read
from collections import Counter
D = sys.argv[1]
for f in sorted(os.listdir(D)):
    if not f.endswith('.png'): continue
    w, h, px = read(os.path.join(D, f))
    cnt = Counter()
    for i in range(w*h):
        r, g, b, a = px[i*4:i*4+4]
        if a > 200: cnt[(r, g, b)] += 1
    cy = h // 2
    mid = [tuple(px[(cy*w+x)*4:(cy*w+x)*4+4]) for x in range(0, w, max(1, w//8))]
    col = [tuple(px[(y*w+w//2)*4:(y*w+w//2)*4+4]) for y in range(h)]
    print(f, w, h, 'top', cnt.most_common(4))
    print('   ligne milieu', mid)
    if h <= 20 or 'TitleBar' in f or 'bars' in f: print('   colonne', col)
