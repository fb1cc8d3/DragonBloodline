"""Génère les textures du souffle de feu du mod Dragon Bloodline (Python standard, sans dépendance).

Usage : python3 -I make_fire.py <dossier .../Contents/mods/DragonBloodline/42> [dossier d'aperçu]
(le dossier d'aperçu est par défaut celui du script, la racine du projet)

Dérivé du prototype de recherche docs/recherche/outils/gen_fire.py (rapport docs/recherche/04_feu.md).

Toutes les textures sont en ALPHA PRÉMULTIPLIÉ « émissif » : rvb = lumière émise, alpha = part du décor
cachée derrière. DBL_Fire.lua les dessine avec getRenderer():setDoAdditive(true), c'est-à-dire le mélange
(GL_ONE, GL_ONE_MINUS_SRC_ALPHA) : avec une opacité de sommet d'environ 0,01 la flamme ajoute sa lumière
au décor ; plus haut, elle cache aussi un peu ce qui est derrière. La fumée et la trace brûlée (rvb
sombre, alpha fort) assombrissent le décor dans le même mode.

Règles pour le jeu (vérifiées dans projectzomboid.jar et media/shaders/default.frag) :
  - tailles en puissances de 2 : le jeu agrandit sinon l'image à la puissance de 2 suivante
    (ImageData, PZMath.smallestEncompassingPowerOfTwo) et les coordonnées de texture changent ;
  - alpha >= 1/255 partout où il y a de la couleur : default.frag jette les pixels d'alpha 0 ;
  - getTexture() charge les PNG sans mipmaps (Texture.getSharedTexture, drapeaux 0 ou COMPRESS) :
    le jeu ne prémultiplie donc pas l'alpha une deuxième fois (ImageData.getMipMapData ne le fait
    que pour les textures à mipmaps).

Sorties (media/textures/DragonBloodline/) :
  DBL_FlameAtlas.png  1024x1024 : 8x8 = 64 images de 128x128, la vie d'une flamme
                                  (boule chaude -> langues de feu -> volutes qui refroidissent)
  DBL_SmokeAtlas.png   512x512  : 4x4 = 16 bouffées de fumée éclairées par le haut
  DBL_Glow.png         128x128  : halo rond
  DBL_Streak.png       256x64   : trait de feu effilé (tête à droite = sens du mouvement)
  DBL_Ember.png         64x16   : braise (petit trait chauffé à blanc, tête à droite)
  DBL_Scorch.png       256x128  : trace brûlée au sol (ellipse 2:1, vue en iso)
  DBL_Ring.png         256x128  : anneau de souffle à l'impact (ellipse 2:1, vue en iso)
  <dossier d'aperçu>/apercu_feu.png : planche des textures, sur fond de nuit (haut) et de jour (bas)
"""
import math, os, random, struct, sys, zlib
from multiprocessing import Pool

HERE = os.path.dirname(os.path.abspath(__file__))


# ---------------------------------------------------------------- bruit et petits outils
def noise_tile(n, octaves, seed):
    """Bruit fBm « value noise » qui se répète (n x n), valeurs dans [0, 1] environ."""
    rr = random.Random(seed)
    acc = [0.0] * (n * n)
    amp, tot, cells = 1.0, 0.0, 4
    for _ in range(octaves):
        g = [[rr.random() for _ in range(cells)] for _ in range(cells)]
        for y in range(n):
            fy = y * cells / n
            y0 = int(fy)
            ty = fy - y0
            ty = ty * ty * (3 - 2 * ty)
            r0, r1 = g[y0 % cells], g[(y0 + 1) % cells]
            for x in range(n):
                fx = x * cells / n
                x0 = int(fx)
                tx = fx - x0
                tx = tx * tx * (3 - 2 * tx)
                a = r0[x0 % cells] + (r0[(x0 + 1) % cells] - r0[x0 % cells]) * tx
                b = r1[x0 % cells] + (r1[(x0 + 1) % cells] - r1[x0 % cells]) * tx
                acc[y * n + x] += (a + (b - a) * ty) * amp
        tot += amp
        amp *= 0.5
        cells *= 2
    return [v / tot for v in acc]


NS = 256
N1 = noise_tile(NS, 5, 1)
N2 = noise_tile(NS, 4, 2)


def smp(tile, x, y):
    """Lecture bilinéaire du bruit (coordonnées en pixels, répétition)."""
    x %= NS
    y %= NS
    x0, y0 = int(x), int(y)
    tx, ty = x - x0, y - y0
    x1, y1 = (x0 + 1) % NS, (y0 + 1) % NS
    a = tile[y0 * NS + x0] + (tile[y0 * NS + x1] - tile[y0 * NS + x0]) * tx
    b = tile[y1 * NS + x0] + (tile[y1 * NS + x1] - tile[y1 * NS + x0]) * tx
    return a + (b - a) * ty


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def ramp(T):
    """Température 0..1 -> couleur émise (corps noir approché)."""
    keys = [(0.0, (0, 0, 0)), (0.18, (0.35, 0.03, 0.0)), (0.38, (0.95, 0.25, 0.02)),
            (0.6, (1.0, 0.62, 0.12)), (0.8, (1.0, 0.88, 0.45)), (1.0, (1.0, 0.98, 0.85))]
    for i in range(1, len(keys)):
        if T <= keys[i][0]:
            t0, c0 = keys[i - 1]
            t1, c1 = keys[i]
            k = (T - t0) / (t1 - t0)
            return tuple(c0[j] + (c1[j] - c0[j]) * k for j in range(3))
    return keys[-1][1]


def put(img, W, x, y, r, g, b, a):
    """Écrit un pixel RVBA (0..1). Un pixel coloré garde toujours un alpha d'au moins 1/255."""
    o = (y * W + x) * 4
    img[o] = max(0, min(255, int(r * 255 + 0.5)))
    img[o + 1] = max(0, min(255, int(g * 255 + 0.5)))
    img[o + 2] = max(0, min(255, int(b * 255 + 0.5)))
    img[o + 3] = max(0, min(255, int(a * 255 + 0.5)))
    if img[o + 3] == 0 and (img[o] or img[o + 1] or img[o + 2]):
        img[o + 3] = 1


# ---------------------------------------------------------------- flammes (atlas de 64 images)
FCOLS, FROWS, FS = 8, 8, 128


def flame_frame(f):
    """Image f (0..63) de la vie d'une flamme, 128x128. La base est en bas, la pointe en haut ;
    la flamme remplit l'image, sa croissance vient de la taille du quad. En jeu, le quad est tourné
    pour que le haut de l'image suive le mouvement de la flamme."""
    S = FS
    nf = FCOLS * FROWS
    img = bytearray(S * S * 4)
    t = f / (nf - 1)
    W0 = 0.62 - 0.12 * t
    heat = 1.0 - 0.42 * t
    scroll = t * 260.0
    for y in range(S):
        v = (y + 0.5) / S * 2 - 1
        vv = v / 0.94
        h = (1 - vv) / 2                          # 0 à la base, 1 à la pointe
        w = W0 * (1.0 - 0.7 * sstep(-0.4, 1.0, -vv)) * (0.6 + 0.4 * sstep(1.0, 0.5, vv))
        for x in range(S):
            u = (x + 0.5) / S * 2 - 1
            d = math.sqrt((u / max(0.05, w)) ** 2 + (vv * 0.92) ** 2)
            env = (1.0 - sstep(0.15, 1.0, d)) ** 1.3
            if env <= 0:
                continue
            wx = smp(N2, x * 0.8 + f * 0.7, y * 0.5 + scroll * 0.5) - 0.5
            n = smp(N1, x * 1.7 + wx * 60 + f * 0.9, y * 0.7 + scroll + wx * 20)
            tongue = sstep(0.30, 0.75, n + 0.22 * (1 - h) - 0.25 * h - 0.1 * t)
            T = env * (0.25 + 0.85 * tongue) * heat * (0.7 + 0.6 * n)
            T += 0.22 * env ** 3 * (1 - t) * (1 - h)
            T -= (0.03 + 0.16 * t ** 2.4) * (0.3 + h)
            if T <= 0.02:
                continue
            T = min(1.0, T * 1.05)
            r, g, b = ramp(T)
            cov = sstep(0.0, 0.55, T)
            put(img, S, x, y, r * cov, g * cov, b * cov, cov * 0.85)
    return f, bytes(img)


def flame_atlas(pool):
    W, H = FCOLS * FS, FROWS * FS
    img = bytearray(W * H * 4)
    for f, fr in pool.map(flame_frame, range(FCOLS * FROWS)):
        ox, oy = (f % FCOLS) * FS, (f // FCOLS) * FS
        for y in range(FS):
            o = ((oy + y) * W + ox) * 4
            img[o:o + FS * 4] = fr[y * FS * 4:(y + 1) * FS * 4]
    return W, H, img


# ---------------------------------------------------------------- autres textures
def smoke_atlas(cols=4, rows=4, S=128):
    """16 bouffées, gris prémultiplié éclairé par le haut. En jeu : couleur de sommet (o, o, o, o)."""
    R = random.Random(42)
    W, H = cols * S, rows * S
    img = bytearray(W * H * 4)
    for f in range(cols * rows):
        ox, oy = (f % cols) * S, (f // cols) * S
        sx, sy = R.random() * 256, R.random() * 256
        for y in range(S):
            v = (y + 0.5) / S * 2 - 1
            for x in range(S):
                u = (x + 0.5) / S * 2 - 1
                d = math.sqrt(u * u + v * v)
                n = smp(N1, x * 1.3 + sx, y * 1.3 + sy)
                a = (1 - sstep(0.25, 0.95, d + (n - 0.5) * 0.7)) * sstep(0.25, 0.55, n + 0.25 * (1 - d))
                if a <= 0.003:
                    continue
                lit = 0.16 + 0.22 * sstep(0.6, -0.8, v + (n - 0.5) * 0.6)   # plus clair en haut
                put(img, W, ox + x, oy + y, lit * a, lit * a * 0.96, lit * a * 0.92, a * 0.9)
    return W, H, img


def glow(S=128):
    img = bytearray(S * S * 4)
    for y in range(S):
        for x in range(S):
            u = (x + 0.5) / S * 2 - 1
            v = (y + 0.5) / S * 2 - 1
            r2 = u * u + v * v
            k = max(0.0, 1 / (1 + 9 * r2) - 0.1) / 0.9 * (1 - sstep(0.7, 1.0, math.sqrt(r2)))
            put(img, S, x, y, k, k, k, k * 0.08)
    return S, S, img


def streak(W=256, H=64):
    """Trait de feu effilé, tête à droite (+x = sens du mouvement)."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W
            v = (y + 0.5) / H * 2 - 1
            half = 0.12 + 0.88 * math.sin(math.pi * min(1, u * 1.15)) ** 0.6 * sstep(0.0, 0.9, u)
            k = max(0.0, 1 - (v / max(0.05, half)) ** 2) * sstep(0.0, 0.25, u) * (1 - sstep(0.93, 1.0, u))
            if k <= 0:
                continue
            r, g, b = ramp(0.55 + 0.45 * k)
            put(img, W, x, y, r * k, g * k, b * k, k * 0.1)
    return W, H, img


def ember(W=64, H=16):
    """Braise : trait fin, cœur blanc, queue orange qui s'éteint vers la gauche (tête à droite)."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W
            v = (y + 0.5) / H * 2 - 1
            half = 0.25 + 0.75 * sstep(0.0, 0.85, u)          # plus large vers la tête
            core = max(0.0, 1 - (v / half) ** 2) ** 1.5
            k = core * sstep(0.0, 0.7, u) * (1 - sstep(0.9, 1.0, u))
            if k <= 0.004:
                continue
            r, g, b = ramp(0.45 + 0.55 * k * sstep(0.2, 0.9, u))
            put(img, W, x, y, r * k, g * k, b * k, k * 0.1)
    return W, H, img


def scorch(W=256, H=128):
    """Ellipse au sol vue en iso (2:1) : cendre sombre prémultipliée, avec quelques points de braise."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W * 2 - 1
            v = (y + 0.5) / H * 2 - 1
            d = math.sqrt(u * u + v * v)
            n = smp(N1, x * 1.5, y * 3.0)
            a = 1 - sstep(0.45, 1.0, d + (n - 0.5) * 0.5)
            if a <= 0:
                continue
            speck = sstep(0.62, 0.75, smp(N2, x * 2.5, y * 5)) * 0.35
            c = 0.05 + 0.06 * n
            put(img, W, x, y, c * a, c * a * 0.8, c * a * 0.7, a * (0.75 - speck))
    return W, H, img


def ring(W=256, H=128):
    """Anneau de souffle, ellipse au sol vue en iso (2:1)."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W * 2 - 1
            v = (y + 0.5) / H * 2 - 1
            d = math.sqrt(u * u + v * v)
            k = math.exp(-((d - 0.8) / 0.09) ** 2) * (1 - sstep(0.95, 1.0, d))
            if k < 0.004:
                continue
            r, g, b = ramp(0.5 + 0.4 * k)
            put(img, W, x, y, r * k, g * k, b * k, k * 0.05)
    return W, H, img


# ---------------------------------------------------------------- écriture et contrôles
def write_png(path, w, h, rgba):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw += rgba[y * w * 4:(y + 1) * w * 4]

    def chunk(t, c):
        return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def check(name, w, h, img):
    assert w & (w - 1) == 0 and h & (h - 1) == 0, f"{name} : {w}x{h} n'est pas en puissances de 2"
    for o in range(0, w * h * 4, 4):
        if img[o + 3] == 0 and (img[o] or img[o + 1] or img[o + 2]):
            raise AssertionError(f"{name} : pixel coloré d'alpha 0 en {(o // 4) % w},{(o // 4) // w}")


# ---------------------------------------------------------------- planche d'aperçu
def preview(textures, path):
    """Les textures dessinées comme en jeu (mélange prémultiplié de setDoAdditive), sur un fond de
    nuit (en haut) et sur un fond de jour (en bas). Réglages de DBL_Fire.lua : gain 1,0 et opacité 0,10
    la nuit, gain 0,6 et opacité 0,30 le jour ; fumée et trace brûlée en (o, o, o, o)."""
    PW, PH = 1104, 560
    W, H = PW, PH * 2
    c = [0.0] * (W * H * 3)
    for y in range(H):
        night = y < PH
        for x in range(W):
            o = (y * W + x) * 3
            if night:
                c[o], c[o + 1], c[o + 2] = 0.05, 0.06, 0.10
            else:
                chk = ((x // 32) + (y // 32)) % 2
                c[o], c[o + 1], c[o + 2] = (0.42, 0.52, 0.28) if chk else (0.47, 0.55, 0.31)

    def blit(name, x0, y0, col, scale=1.0):
        w, h, img = textures[name]
        dw, dh = int(w * scale), int(h * scale)
        r, g, b, a = col
        for y in range(dh):
            for x in range(dw):
                if scale < 1:      # réduction : moyenne des pixels couverts
                    n = int(1 / scale)
                    acc = [0, 0, 0, 0]
                    for yy in range(n):
                        for xx in range(n):
                            q = ((y * n + yy) * w + x * n + xx) * 4
                            for j in range(4):
                                acc[j] += img[q + j]
                    px = [v / (n * n * 255.0) for v in acc]
                else:              # agrandissement : pixel le plus proche
                    q = (int(y / scale) * w + int(x / scale)) * 4
                    px = [img[q + j] / 255.0 for j in range(4)]
                if px[3] == 0:
                    continue
                o = ((y0 + y) * W + x0 + x) * 3
                k = 1 - px[3] * a
                c[o] = px[0] * r + c[o] * k
                c[o + 1] = px[1] * g + c[o + 1] * k
                c[o + 2] = px[2] * b + c[o + 2] * k

    for panel, (gain, occl, smoke_o) in enumerate([(1.0, 0.10, 0.55), (0.6, 0.30, 0.75)]):
        y0 = panel * PH + 24
        add = (gain, gain, gain, 0.01)
        blit("DBL_FlameAtlas", 24, y0, (gain, gain, gain, occl), 0.5)
        blit("DBL_SmokeAtlas", 560, y0, (smoke_o, smoke_o, smoke_o, smoke_o), 0.5)
        blit("DBL_Glow", 560, y0 + 280, (0.9 * gain, 0.38 * gain, 0.08 * gain, 0.01))
        blit("DBL_Glow", 700, y0 + 280, add)
        blit("DBL_Ember", 560, y0 + 430, add, 2.0)
        blit("DBL_Streak", 824, y0, add)
        blit("DBL_Scorch", 824, y0 + 90, (0.45, 0.45, 0.45, 0.45))
        blit("DBL_Ring", 824, y0 + 240, add)
        blit("DBL_Scorch", 824, y0 + 390, (0.45, 0.45, 0.45, 0.45))
        blit("DBL_Glow", 888, y0 + 390, (0.9 * gain, 0.38 * gain, 0.08 * gain, 0.01))
    out = bytearray(W * H * 4)
    for i in range(W * H):
        for j in range(3):
            v = c[i * 3 + j]
            if v > 1:
                v = v / (1 + (v - 1) * 0.6)      # écrêtage doux, comme un écran qui sature
            out[i * 4 + j] = max(0, min(255, int(v * 255 + 0.5)))
        out[i * 4 + 3] = 255
    write_png(path, W, H, out)


# ---------------------------------------------------------------- tout générer
def main():
    v42 = sys.argv[1]
    preview_dir = sys.argv[2] if len(sys.argv) > 2 else HERE
    tdir = os.path.join(v42, "media", "textures", "DragonBloodline")
    os.makedirs(tdir, exist_ok=True)
    textures = {}
    with Pool() as pool:
        textures["DBL_FlameAtlas"] = flame_atlas(pool)
    for name, fn in [("DBL_SmokeAtlas", smoke_atlas), ("DBL_Glow", glow), ("DBL_Streak", streak),
                     ("DBL_Ember", ember), ("DBL_Scorch", scorch), ("DBL_Ring", ring)]:
        textures[name] = fn()
    for name, (w, h, img) in textures.items():
        check(name, w, h, img)
        write_png(os.path.join(tdir, name + ".png"), w, h, img)
        print(f"{name}.png {w}x{h}", flush=True)
    preview(textures, os.path.join(preview_dir, "apercu_feu.png"))
    print("apercu_feu.png", flush=True)


if __name__ == "__main__":
    main()
