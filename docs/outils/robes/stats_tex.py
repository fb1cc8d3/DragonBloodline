"""Saturation et valeur moyennes (HSV) des pixels du dragon dans chaque texture (selle exclue), et la
couleur moyenne vue en jeu de jour sur le dessus (x 0,775) et sur les côtés (x 0,4)."""
import colorsys, os, pickle, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import chemins as C
import make_dragon3d as M
import robes_versions as RD
ROOT = C.WORK
c = pickle.load(open(os.path.join(ROOT, "cache", "atlas.pkl"), "rb"))   # écrit par robes.py prep
pr = c["prep"]; nd = pr["nd"]
idx = [i for i in pr["idx"] if pr["face"][i] < nd][::5]
for rid in RD.ORDER:
    if not os.path.exists(os.path.join(ROOT, "textures", rid + ".png")):
        continue                     # (pas encore peinte : robes.py paint)
    w, h, px = M.read_png(os.path.join(ROOT, "textures", rid + ".png"))
    S = V = 0.0; R = G = B = 0
    for i in idx:
        r, g, b = px[i * 4], px[i * 4 + 1], px[i * 4 + 2]
        hh, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        S += s; V += v; R += r; G += g; B += b
    n = len(idx)
    m = (R / n, G / n, B / n)
    print(f"{rid}: S {S / n:.2f} V {V / n:.2f} moyenne #{int(m[0]):02X}{int(m[1]):02X}{int(m[2]):02X} "
          f"dessus #{int(m[0]*.775):02X}{int(m[1]*.775):02X}{int(m[2]*.775):02X} côté #{int(m[0]*.4):02X}{int(m[1]*.4):02X}{int(m[2]*.4):02X}")
