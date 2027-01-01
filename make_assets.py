"""Génère les sons et les images (hors dragon en jeu) du mod Dragon Bloodline (Python standard).

Usage (après make_dragon3d.py) :
    python3 -I make_assets.py <dossier Contents/mods/DragonBloodline> <dossier racine du mod (mod/)>

Produit :
- l'icône du trait (media/ui/Traits/trait_dbl_dragonrider.png, 18x18, style des icônes du jeu) :
  la tête du dragon, dessinée pixel par pixel ;
- icon.png (64x64) et l'affiche sans titre (docs/images/affiche.png, 512x512, image du README) : le dragon de
  make_dragon3d.py (sellé ; sur l'affiche, avec un cavalier et un souffle de feu). poster.png et preview.png, avec
  le titre du mod, ne sont plus faits ici depuis la 0.10.42 (voir docs/developper.md, « Images du README ») ;
- l'ombre au sol (media/textures/DragonBloodline/DBL_Shadow.png) ; les textures du feu sont faites par make_fire.py ;
- les sons .wav (media/sound/DBL_*.wav), tous synthétisés ici (aucun son de film) :
  rugissement, grondement, 3 battements d'ailes, souffle de feu, griffes, sifflet d'appel."""
import math, os, random, struct, sys, wave

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # python3 -I n'ajoute pas le dossier du script
import make_dragon3d as M3  # noqa: E402

MOD, ROOT = sys.argv[1], sys.argv[2]
V42 = os.path.join(MOD, "42")
MEDIA = os.path.join(V42, "media")
SND = os.path.join(MEDIA, "sound")


# ---------------------------------------------------------------- le dragon 3D
_DRAGON = {}


def dragon():
    """Le dragon de make_dragon3d.py (toutes les images, calculées une seule fois)."""
    if not _DRAGON:
        d, rig, frames, info = M3.build_all()
        # la texture peinte écrite par make_dragon3d.py (mêmes UV : même maillage)
        tex = M3.Texture.load(os.path.join(MEDIA, "textures", "DragonBloodline", "DBL_Dragon.png"))
        _DRAGON.update(rig=rig, frames=frames, faces=rig.faces, slots=rig.face_slots, cols=M3.Skin(tex, rig.uv))
        M3.LIGHTING["expo"] = 1.25   # images de présentation : lumière du jeu (jour) un peu plus exposée
    return _DRAGON


def render_fit(tris, size, fill, ss=3, outline=True):
    """Rend les triangles dans un carré de size pixels (le dessin occupe la part fill).
    Renvoie l'image et une fonction : point du monde (relatif à l'origine des triangles) -> pixel."""
    umin, umax, vmin, vmax = M3.bounds(tris)
    k = size * fill / max(umax - umin, vmax - vmin)
    img, ax, ay = M3.render(tris, k, ss=ss, margin=0, outline=outline)
    out = [[(0, 0, 0, 0)] * size for _ in range(size)]
    oy, ox = (size - len(img)) // 2, (size - len(img[0])) // 2
    for y, row in enumerate(img):
        for x, p in enumerate(row):
            if 0 <= oy + y < size and 0 <= ox + x < size:
                out[oy + y][ox + x] = p

    def to_px(p):
        u, v, _ = M3.project(p)
        return ox + ax + u * k, oy + ay + v * k
    return out, to_px


def write_png(path, img):
    M3.save_img(path, img)


def lerp(a, b, t):
    return M3.lerp(a, b, t)


def over(bg, img, ox=0, oy=0):
    for y, row in enumerate(img):
        for x, p in enumerate(row):
            yy, xx = oy + y, ox + x
            if p[3] and 0 <= yy < len(bg) and 0 <= xx < len(bg[0]):
                a = p[3] / 255
                q = bg[yy][xx]
                bg[yy][xx] = tuple(int(q[i] * (1 - a) + p[i] * a) for i in range(3)) + (255,)


def pixelate(img, out_color=(40, 10, 12, 255)):
    """Icône du trait : opacité tout ou rien + contour sombre (comme les icônes du jeu)."""
    h, w = len(img), len(img[0])
    solid = [[img[y][x][3] >= 110 for x in range(w)] for y in range(h)]
    out = [[(0, 0, 0, 0)] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            if solid[y][x]:
                p = img[y][x]
                a = p[3] / 255
                out[y][x] = tuple(min(255, int(p[i] / max(a, 0.01))) for i in range(3)) + (255,)
            elif any(0 <= y + dy < h and 0 <= x + dx < w and solid[y + dy][x + dx]
                     for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = out_color
    return out


TRAIT_PIXELS = [   # tête de dragon de profil, 18x18, dessinée à la main (une lettre = un pixel)
    "..................",
    ".oo...............",
    ".ohoo.............",
    "..oHhoo...........",
    "...oHhhoooo.......",
    "...odllllrroo.....",
    "..odlrrrrrrrroo...",
    "..odrryorrrrrrrooo",
    ".odrrrrrrrrrrrrrro",
    ".odrrrrrrrrrrrrooo",
    ".odrrrrrowwbwbwo..",
    "odrrrrrrobbbbbbbo.",
    "odrrrrrrogggggwo..",
    "odrrrrrrroooooo...",
    "odrrrrdro.........",
    "odrrrddro.........",
    "oddddddo..........",
    "oooooooo..........",
]
TRAIT_COLORS = {
    "o": (40, 10, 12), "r": (190, 44, 40), "l": (232, 96, 72), "d": (118, 22, 28), "h": (238, 228, 202),
    "H": (168, 150, 126), "y": (255, 214, 60), "w": (250, 248, 236), "b": (84, 16, 18), "g": (226, 170, 92),
}


def trait_icon():
    """L'icône du trait, 18x18, au style des icônes du jeu (couleurs franches, contour sombre) : dessinée
    à la main aux couleurs du dragon (rouge, mâchoire dorée, corne ivoire). Un rendu du modèle 3D réduit à
    18 pixels donne une tache illisible : c'est la seule image qui ne vient pas du modèle."""
    return [[(TRAIT_COLORS[c] + (255,)) if c != "." else (0, 0, 0, 0) for c in row] for row in TRAIT_PIXELS]


# ---------------------------------------------------------------- affiche
def poster(N=512):
    rnd = random.Random(11)
    img = []
    for y in range(N):   # ciel de crépuscule : violet en haut, orange à l'horizon
        t = y / (N - 1)
        top, mid, low = (34, 22, 58), (150, 60, 70), (250, 150, 70)
        c = lerp(top, mid, t / 0.6) if t < 0.6 else lerp(mid, low, (t - 0.6) / 0.4)
        img.append([tuple(int(v) for v in c) + (255,)] * N)
    for _ in range(140):   # étoiles en haut
        x, y = rnd.randrange(N), rnd.randrange(int(N * 0.35))
        b = rnd.randint(150, 255)
        img[y][x] = (b, b, b, 255)
    # soleil couchant
    cx, cy, r = int(N * 0.27), int(N * 0.80), int(N * 0.11)
    for y in range(cy - r, min(N, cy + r)):
        for x in range(cx - r, cx + r):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                img[y][x] = (255, 214, 120, 255)
    # silhouette d'une ville (maisons, arbres, zombies) en bas
    ground = int(N * 0.86)
    dark = (24, 14, 26, 255)
    x = 0
    while x < N:
        w = rnd.randint(30, 70); h = rnd.randint(18, 60)
        if rnd.random() < 0.35:   # arbre
            for yy in range(ground - h - 20, ground):
                rr = (yy - (ground - h - 20)) * 0.45
                for xx in range(int(x + w / 2 - rr), int(x + w / 2 + rr)):
                    if 0 <= xx < N: img[yy][xx] = dark
        else:                     # maison avec toit
            for yy in range(ground - h, ground):
                for xx in range(x, min(N, x + w)):
                    img[yy][xx] = dark
            for k in range(w // 2):
                for xx in range(x + k, min(N, x + w - k)):
                    yy = ground - h - k
                    if 0 <= yy < N: img[yy][xx] = dark
        x += w + rnd.randint(0, 12)
    for y in range(ground, N):
        for x in range(N):
            img[y][x] = dark
    for zx in (300, 340, 410, 450):   # quelques zombies, bras tendus
        for yy in range(ground - 26, ground):
            for xx in range(zx, zx + 7):
                img[yy][xx] = dark
        for yy in range(ground - 33, ground - 26):
            for xx in range(zx + 1, zx + 6):
                img[yy][xx] = dark
        for xx in range(zx + 7, zx + 16):
            img[ground - 22][xx] = dark; img[ground - 21][xx] = dark
    # le dragon sellé et son cavalier, ailes levées, de trois quarts ; le feu sort de la gueule
    D = dragon()
    fly = D["frames"]["fly"]
    f = max(fly, key=lambda fr: max(p[1] for p in fr.pos))         # ailes au plus haut
    heading = 20.0
    tris = M3.scene_tris(f, D["faces"], D["slots"], D["cols"], heading, extra=rider_tris(heading))
    FILL, SHIFT = 0.84, (-int(N * 0.06), -int(N * 0.12))
    dragon_img, to_px = render_fit(tris, N, FILL, ss=2)
    over(img, dragon_img, SHIFT[0], SHIFT[1])
    flame = flame_img(64)
    o = f.saddle
    m = (f.mouth[0] - o[0], -(f.mouth[2] - o[2]), f.mouth[1] - o[1])
    far = (m[0] + 3.0, m[1], m[2] - 1.8)                                # vers l'avant et vers le sol
    fx, fy = to_px(M3.to_world(m, heading))
    gx, gy = to_px(M3.to_world(far, heading))
    for i in range(26):
        t = i / 25
        s = int(12 + 64 * t)
        px = fx + (gx - fx) * t + rnd.uniform(-6, 6) * t + SHIFT[0]
        py = fy + (gy - fy) * t + rnd.uniform(-6, 6) * t + SHIFT[1]
        sc = [[flame[int(y * 64 / s)][int(x * 64 / s)] for x in range(s)] for y in range(s)]
        sc = [[p[:3] + (int(p[3] * (1 - 0.6 * t)),) for p in row] for row in sc]
        over(img, sc, int(px - s / 2), int(py - s / 2))
    return img


def rider_tris(heading):
    """Silhouette du cavalier assis sur la selle (repère du dragon, relatif à la selle) : bassin, buste,
    tête, bras tendus vers les rênes, jambes qui descendent vers les étriers."""
    H = M3.PZ_HUMAN
    cloth, skin, legs = (52, 62, 70), (214, 170, 136), (60, 78, 112)
    out = []

    def box(c, hx, hy, hz, col, tilt=0.0):
        ct, st = math.cos(tilt), math.sin(tilt)
        pts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    x, y, z = sx * hx, sy * hy, sz * hz
                    x, z = x * ct - z * st, x * st + z * ct          # penché vers l'avant (autour de l'axe y)
                    pts.append((c[0] + x, c[1] + y, c[2] + z))
        for a, b, cc, e in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]:
            for tri in ((a, b, cc), (a, cc, e)):
                out.append(tuple(M3.to_world(pts[i], heading) for i in tri) + (col,))
    box((0.0, 0.0, 0.07 * H), 0.09 * H, 0.11 * H, 0.07 * H, legs)                 # bassin
    box((0.03 * H, 0.0, 0.30 * H), 0.075 * H, 0.12 * H, 0.17 * H, cloth, 0.25)     # buste, penché
    box((0.10 * H, 0.0, 0.53 * H), 0.06 * H, 0.055 * H, 0.07 * H, skin)            # tête
    for s in (1, -1):
        box((0.15 * H, s * 0.10 * H, 0.33 * H), 0.12 * H, 0.03 * H, 0.03 * H, cloth, -0.4)   # bras
        box((0.04 * H, s * 0.15 * H, 0.02 * H), 0.10 * H, 0.04 * H, 0.05 * H, legs)         # cuisse
        box((0.10 * H, s * 0.22 * H, -0.18 * H), 0.04 * H, 0.04 * H, 0.17 * H, legs, 0.15)  # jambe
    return out


def mod_icon():
    D = dragon()
    f = D["frames"]["glide"][0]
    tris = M3.scene_tris(f, D["faces"], D["slots"], D["cols"], 20.0)
    img = [[(0, 0, 0, 0)] * 64 for _ in range(64)]
    over(img, render_fit(tris, 64, 1.0, ss=3)[0])
    return img


# ---------------------------------------------------------------- ombre, flamme, fumée
def soft_disc(w, h, color, alpha, power=1.6):
    out = []
    for y in range(h):
        row = []
        for x in range(w):
            dx = (x + 0.5 - w / 2) / (w / 2)
            dy = (y + 0.5 - h / 2) / (h / 2)
            r = math.sqrt(dx * dx + dy * dy)
            a = max(0.0, 1 - r) ** power * alpha
            row.append(color + (int(a * 255),))
        out.append(row)
    return out


def flame_img(size=64):
    out = []
    for y in range(size):
        row = []
        for x in range(size):
            dx = (x + 0.5 - size / 2) / (size / 2)
            dy = (y + 0.5 - size / 2) / (size / 2)
            r = min(1.0, math.sqrt(dx * dx + dy * dy))
            c = lerp(lerp((255, 250, 210), (255, 170, 40), M3.smoothstep(0.0, 0.45, r)), (200, 40, 10),
                     M3.smoothstep(0.45, 0.95, r))
            a = (1 - M3.smoothstep(0.35, 1.0, r)) * 0.95
            row.append(tuple(int(v) for v in c) + (int(a * 255),))
        out.append(row)
    return out


# ---------------------------------------------------------------- sons
SR = 44100


def save_wav(name, samples, gain=0.85):
    peak = max(1e-9, max(abs(v) for v in samples))
    with wave.open(os.path.join(SND, name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(v / peak * gain * 32767)) for v in samples))


def noise(n, seed, smooth=0.85):
    """Souffle : bruit blanc adouci (filtre passe-bas simple)."""
    rnd = random.Random(seed)
    out, v = [], 0.0
    for _ in range(n):
        v = smooth * v + (1 - smooth) * rnd.uniform(-1, 1)
        out.append(v)
    peak = max(1e-9, max(abs(x) for x in out))
    return [x / peak for x in out]


def highpass(x, k=0.9):
    out, prev_in, prev_out = [], 0.0, 0.0
    for v in x:
        o = k * (prev_out + v - prev_in)
        out.append(o); prev_in, prev_out = v, o
    return out


def crackle(dur, density, seed, decay=3.0):
    rnd = random.Random(seed)
    out = [0.0] * int(SR * dur)
    i = 0
    while i < len(out):
        i += int(rnd.expovariate(density) * SR) + 1
        amp = rnd.uniform(0.3, 1.0)
        for j in range(rnd.randint(40, 160)):
            if i + j < len(out):
                out[i + j] += amp * rnd.uniform(-1, 1) * math.exp(-j / 40)
    return [v * math.exp(-decay * k / SR) for k, v in enumerate(out)]


def mix(*parts):
    n = max(len(p) for p, _ in parts)
    return [sum(k * (p[i] if i < len(p) else 0.0) for p, k in parts) for i in range(n)]


def env(n, attack, release, shape=1.0):
    a, r = int(SR * attack), int(SR * release)
    out = []
    for i in range(n):
        e = 1.0
        if i < a: e = i / a
        if i > n - r: e = min(e, (n - i) / r)
        out.append(e ** shape)
    return out


def growl(dur, f_start, f_peak, f_end, seed, rough=0.55, breath=0.35):
    """Voix rauque de grande bête : note grave qui monte puis retombe, harmoniques filtrées par la gorge
    (bosses vers 450 et 1100 Hz), modulée vite (raucité), avec un souffle et une légère saturation."""
    rnd = random.Random(seed)
    n = int(SR * dur)
    br = noise(n, seed + 1, 0.8)
    jit = noise(n, seed + 2, 0.9995)
    e = env(n, 0.22, dur * 0.4, 1.2)
    out, ph, ph2 = [], 0.0, 0.0
    weights = None
    for i in range(n):
        t = i / n
        f0 = (f_start + (f_peak - f_start) * math.sin(math.pi * min(1, t / 0.35) / 2) if t < 0.35
              else f_peak + (f_end - f_peak) * ((t - 0.35) / 0.65) ** 1.3)
        f0 *= 1 + 0.06 * jit[i]
        if i % 64 == 0:
            weights = []
            for k in range(1, 40):
                f = k * f0
                a = (1.0 * math.exp(-((f - 450) / 260) ** 2) + 0.55 * math.exp(-((f - 1100) / 380) ** 2)
                     + 0.25 * math.exp(-((f - 2400) / 600) ** 2)) / math.sqrt(k)
                weights.append((k, a))
        ph += 2 * math.pi * f0 / SR
        ph2 += 2 * math.pi * (27 + 6 * jit[i]) / SR
        v = sum(a * math.sin(k * ph) for k, a in weights)
        v *= 1 - rough * 0.5 * (1 + math.sin(ph2))
        v += breath * br[i]
        out.append(math.tanh(2.2 * v) * e[i])
    return out


def wing(seed):
    """Un coup d'aile : grand « vouf » (bruit grave qui enfle et retombe) + battement de toile."""
    rnd = random.Random(seed)
    dur = 0.55
    n = int(SR * dur)
    low = noise(n, seed, 0.97)
    flut = noise(n, seed + 5, 0.75)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        e = (t / 0.09) if t < 0.09 else math.exp(-(t - 0.09) / 0.14)
        ph += 2 * math.pi * (58 - 18 * t) / SR
        f = 0.35 * flut[i] * (0.5 + 0.5 * math.sin(2 * math.pi * 34 * t)) * e
        out.append((0.9 * low[i] + 0.5 * math.sin(ph)) * e + f)
    return out


def fire(dur=1.6, seed=40):
    """Souffle de feu : grondement de flamme (bruit grave et médium qui ondule) + crépitements."""
    n = int(SR * dur)
    a = noise(n, seed, 0.93)
    b = highpass(noise(n, seed + 1, 0.6), 0.8)
    c = crackle(dur, 30, seed + 2, decay=1.0)
    e = env(n, 0.08, 0.55, 1.0)
    out = []
    for i in range(n):
        t = i / SR
        wob = 0.75 + 0.25 * math.sin(2 * math.pi * 7 * t) * math.sin(2 * math.pi * 2.3 * t)
        out.append((0.9 * a[i] + 0.45 * b[i] * wob + 0.5 * (c[i] if i < len(c) else 0)) * e[i])
    return out


def claw(seed=50):
    """Deux coups de griffes : sifflements brefs dans l'air puis un choc sourd."""
    out = [0.0] * int(SR * 0.55)
    for start, seedk in ((0.0, 0), (0.12, 1)):
        n = int(SR * 0.09)
        s = highpass(noise(n, seed + seedk, 0.3), 0.95)
        s0 = int(SR * start)
        for i in range(n):
            t = i / n
            out[s0 + i] += s[i] * math.sin(math.pi * t) ** 2 * 0.9
    s0 = int(SR * 0.2)
    th = noise(int(SR * 0.3), seed + 3, 0.96)
    for i in range(len(th)):
        t = i / SR
        out[s0 + i] += (0.8 * th[i] + 0.6 * math.sin(2 * math.pi * 70 * t)) * math.exp(-t / 0.07)
    return out


def whistle(seed=60):
    """Sifflet à deux doigts : un seul son qui monte vite, tient, puis retombe (pas une mélodie)."""
    dur = 1.0
    n = int(SR * dur)
    br = noise(n, seed, 0.5)
    vib = noise(n, seed + 1, 0.999)
    out, ph = [], 0.0
    for i in range(n):
        t = i / SR
        if t < 0.18: f = 1700 + 900 * (t / 0.18) ** 0.7
        elif t < 0.75: f = 2600 + 40 * vib[i]
        else: f = 2600 - 700 * ((t - 0.75) / 0.25) ** 1.5
        ph += 2 * math.pi * f / SR
        e = min(1.0, t / 0.04) * (1.0 if t < 0.8 else max(0.0, (dur - t) / 0.2))
        out.append((math.sin(ph) + 0.12 * math.sin(2 * ph) + 0.08 * br[i]) * e)
    return out


def sounds():
    os.makedirs(SND, exist_ok=True)
    save_wav("DBL_Roar.wav", growl(2.4, 70, 115, 60, 1), 0.9)
    save_wav("DBL_Growl.wav", growl(1.3, 55, 72, 50, 2, rough=0.75, breath=0.5), 0.8)
    for k in (1, 2, 3):
        save_wav(f"DBL_Wing{k}.wav", wing(10 + k), 0.85)
    save_wav("DBL_Fire.wav", fire(), 0.85)
    save_wav("DBL_Claw.wav", claw(), 0.9)
    save_wav("DBL_Call.wav", whistle(), 0.6)


# ---------------------------------------------------------------- tout générer
def main():
    os.makedirs(os.path.join(MEDIA, "ui", "Traits"), exist_ok=True)
    write_png(os.path.join(MEDIA, "ui", "Traits", "trait_dbl_dragonrider.png"), trait_icon())
    write_png(os.path.join(V42, "icon.png"), mod_icon())
    # l'affiche sans titre va dans les images du README ; poster.png et preview.png (avec le titre) ne sont plus écrasés
    write_png(os.path.join(ROOT, os.pardir, "docs", "images", "affiche.png"), poster())
    tdir = os.path.join(MEDIA, "textures", "DragonBloodline")
    os.makedirs(tdir, exist_ok=True)
    write_png(os.path.join(tdir, "DBL_Shadow.png"), soft_disc(256, 128, (10, 8, 12), 0.55))
    sounds()
    print("ok")


if __name__ == "__main__":
    main()
