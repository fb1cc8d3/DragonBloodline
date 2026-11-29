"""Planche de travail : icones agrandies (plus proche voisin) sur fond gris, pour les relire.
  python3 -I -B vue.py <sortie.png> <k> <img.png> ..."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pixlib import Img, Canvas
out, k = sys.argv[1], int(sys.argv[2]); ims = [Img.load(p) for p in sys.argv[3:]]
gap = 8; W = sum(i.w * k + gap for i in ims) + gap; H = max(i.h for i in ims) * k + 2 * gap + 40
cv = Canvas(W, H, (58, 58, 58)); x = gap
for im in ims:
    cv.img(im, x, gap, k)
    cv.img(im, x, gap + im.h * k + 6)
    x += im.w * k + gap
cv.save(out)
