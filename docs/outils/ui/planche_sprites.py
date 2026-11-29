"""Contact sheet of sprites: python3 -I -B planche_sprites.py out.png img1 img2 ... (fond gris, cote a cote)."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'icones'))
from png_rw import read, write
ims = [read(p) for p in sys.argv[2:]]
W = sum(w for w, h, _ in ims) + 10 * (len(ims) + 1); H = max(h for w, h, _ in ims) + 20
out = bytearray(bytes((90, 92, 88, 255)) * (W * H))
x0 = 10
for w, h, px in ims:
    for y in range(h):
        for x in range(w):
            s = (y * w + x) * 4; a = px[s + 3] / 255
            d = ((y + 10) * W + x0 + x) * 4
            for c in range(3): out[d + c] = int(px[s + c] * a + out[d + c] * (1 - a))
    x0 += w + 10
write(sys.argv[1], W, H, out)
