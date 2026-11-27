"""gen_fire.py <outdir> : procedural fire-breath textures (pure stdlib).
All 'additive' textures are PREMULTIPLIED RGBA: rgb = emitted light, a = coverage (occlusion).
Draw them with getRenderer():setDoAdditive(true) (GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
vertex alpha ~0.01 => pure additive, higher => the flame body also darkens what is behind."""
import sys, math, random, os, importlib.util
spec = importlib.util.spec_from_file_location('pngio', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pngio.py'))
pngio = importlib.util.module_from_spec(spec); spec.loader.exec_module(pngio)
OUT = sys.argv[1]
R = random.Random(42)

def noise_tile(n, octaves, seed):
    """tileable fBm value noise, n x n, values ~[0,1]"""
    rr = random.Random(seed)
    acc = [0.0] * (n * n); amp = 1.0; tot = 0.0; cells = 4
    for o in range(octaves):
        g = [[rr.random() for _ in range(cells)] for _ in range(cells)]
        for y in range(n):
            fy = y * cells / n; y0 = int(fy); ty = fy - y0; ty = ty * ty * (3 - 2 * ty)
            r0 = g[y0 % cells]; r1 = g[(y0 + 1) % cells]
            for x in range(n):
                fx = x * cells / n; x0 = int(fx); tx = fx - x0; tx = tx * tx * (3 - 2 * tx)
                a = r0[x0 % cells] + (r0[(x0 + 1) % cells] - r0[x0 % cells]) * tx
                b = r1[x0 % cells] + (r1[(x0 + 1) % cells] - r1[x0 % cells]) * tx
                acc[y * n + x] += (a + (b - a) * ty) * amp
        tot += amp; amp *= 0.5; cells *= 2
    return [v / tot for v in acc]

NS = 256
N1 = noise_tile(NS, 5, 1); N2 = noise_tile(NS, 4, 2)
def smp(tile, x, y):
    x %= NS; y %= NS; x0 = int(x); y0 = int(y); tx = x - x0; ty = y - y0
    x1 = (x0 + 1) % NS; y1 = (y0 + 1) % NS
    a = tile[y0 * NS + x0] + (tile[y0 * NS + x1] - tile[y0 * NS + x0]) * tx
    b = tile[y1 * NS + x0] + (tile[y1 * NS + x1] - tile[y1 * NS + x0]) * tx
    return a + (b - a) * ty
def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a))); return t * t * (3 - 2 * t)

def ramp(T):
    """temperature 0..1 -> emitted rgb (blackbody-ish), premultiplied-friendly"""
    keys = [(0.0, (0, 0, 0)), (0.18, (0.35, 0.03, 0.0)), (0.38, (0.95, 0.25, 0.02)),
            (0.6, (1.0, 0.62, 0.12)), (0.8, (1.0, 0.88, 0.45)), (1.0, (1.0, 0.98, 0.85))]
    for i in range(1, len(keys)):
        if T <= keys[i][0]:
            t0, c0 = keys[i - 1]; t1, c1 = keys[i]; k = (T - t0) / (t1 - t0)
            return tuple(c0[j] + (c1[j] - c0[j]) * k for j in range(3))
    return keys[-1][1]

def put(img, W, x, y, r, g, b, a):
    o = (y * W + x) * 4
    img[o] = max(0, min(255, int(r * 255 + 0.5))); img[o + 1] = max(0, min(255, int(g * 255 + 0.5)))
    img[o + 2] = max(0, min(255, int(b * 255 + 0.5))); img[o + 3] = max(0, min(255, int(a * 255 + 0.5)))
    if img[o + 3] == 0 and (img[o] or img[o + 1] or img[o + 2]): img[o + 3] = 1   # default.frag discards a==0

def flame_atlas(cols=8, rows=8, S=128):
    """64-frame flame flipbook: birth (hot ball) -> licking tongues -> torn, cooling wisps.
    The flame fills the frame (base at the bottom, tip at the top); growth is done by the quad size.
    Up (-y) is the flame tip: rotate the quad so 'up' follows the motion (+ a little buoyancy)."""
    W, H = cols * S, rows * S; img = bytearray(W * H * 4); nf = cols * rows
    for f in range(nf):
        t = f / (nf - 1)
        ox, oy = (f % cols) * S, (f // cols) * S
        W0 = 0.62 - 0.12 * t
        heat = 1.0 - 0.42 * t
        scroll = t * 260.0
        for y in range(S):
            v = (y + 0.5) / S * 2 - 1
            vv = v / 0.94
            h = (1 - vv) / 2                          # 0 at the base, 1 at the tip
            w = W0 * (1.0 - 0.7 * sstep(-0.4, 1.0, -vv)) * (0.6 + 0.4 * sstep(1.0, 0.5, vv))
            for x in range(S):
                u = (x + 0.5) / S * 2 - 1
                d = math.sqrt((u / max(0.05, w)) ** 2 + (vv * 0.92) ** 2)
                env = (1.0 - sstep(0.15, 1.0, d)) ** 1.3
                if env <= 0: continue
                wx = smp(N2, x * 0.8 + f * 0.7, y * 0.5 + scroll * 0.5) - 0.5
                n = smp(N1, x * 1.7 + wx * 60 + f * 0.9, y * 0.7 + scroll + wx * 20)
                tongue = sstep(0.30, 0.75, n + 0.22 * (1 - h) - 0.25 * h - 0.1 * t)
                T = env * (0.25 + 0.85 * tongue) * heat * (0.7 + 0.6 * n)
                T += 0.22 * env ** 3 * (1 - t) * (1 - h)
                T -= (0.03 + 0.16 * t ** 2.4) * (0.3 + h)
                if T <= 0.02: continue
                T = min(1.0, T * 1.05)
                r, g, b = ramp(T)
                cov = sstep(0.0, 0.55, T)
                put(img, W, ox + x, oy + y, r * cov, g * cov, b * cov, cov * 0.85)
    return W, H, img

def smoke_atlas(cols=4, rows=4, S=128):
    """16 billow variants, premultiplied grey, lit from the top. Draw with vertex rgb=a=opacity."""
    W, H = cols * S, rows * S; img = bytearray(W * H * 4)
    for f in range(cols * rows):
        ox, oy = (f % cols) * S, (f // cols) * S; sx, sy = R.random() * 256, R.random() * 256
        for y in range(S):
            v = (y + 0.5) / S * 2 - 1
            for x in range(S):
                u = (x + 0.5) / S * 2 - 1
                d = math.sqrt(u * u + v * v)
                n = smp(N1, x * 1.3 + sx, y * 1.3 + sy)
                a = (1 - sstep(0.25, 0.95, d + (n - 0.5) * 0.7)) * sstep(0.25, 0.55, n + 0.25 * (1 - d))
                if a <= 0.003: continue
                lit = 0.16 + 0.22 * sstep(0.6, -0.8, v + (n - 0.5) * 0.6)   # brighter top
                put(img, W, ox + x, oy + y, lit * a, lit * a * 0.96, lit * a * 0.92, a * 0.9)
    return W, H, img

def glow(S=128):
    img = bytearray(S * S * 4)
    for y in range(S):
        for x in range(S):
            u = (x + 0.5) / S * 2 - 1; v = (y + 0.5) / S * 2 - 1; r2 = u * u + v * v
            k = max(0.0, 1 / (1 + 9 * r2) - 0.1) / 0.9 * (1 - sstep(0.7, 1.0, math.sqrt(r2)))
            put(img, S, x, y, k, k, k, k * 0.08)
    return S, S, img

def streak(W=256, H=64):
    """tapered hot streak, head on the right (+x = direction of motion)."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W; v = (y + 0.5) / H * 2 - 1
            half = 0.12 + 0.88 * math.sin(math.pi * min(1, u * 1.15)) ** 0.6 * sstep(0.0, 0.9, u)
            k = max(0.0, 1 - (v / max(0.05, half)) ** 2) * sstep(0.0, 0.25, u) * (1 - sstep(0.93, 1.0, u))
            if k <= 0: continue
            T = 0.55 + 0.45 * k
            r, g, b = ramp(T)
            put(img, W, x, y, r * k, g * k, b * k, k * 0.1)
    return W, H, img

def scorch(W=256, H=128):
    """iso ground ellipse (2:1), premultiplied dark ash + ember rim speckles."""
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W * 2 - 1; v = (y + 0.5) / H * 2 - 1
            d = math.sqrt(u * u + v * v)
            n = smp(N1, x * 1.5, y * 3.0)
            a = 1 - sstep(0.45, 1.0, d + (n - 0.5) * 0.5)
            if a <= 0: continue
            speck = sstep(0.62, 0.75, smp(N2, x * 2.5, y * 5)) * 0.35
            c = 0.05 + 0.06 * n
            put(img, W, x, y, c * a, c * a * 0.8, c * a * 0.7, a * (0.75 - speck))
    return W, H, img

def ring(W=256, H=128):
    img = bytearray(W * H * 4)
    for y in range(H):
        for x in range(W):
            u = (x + 0.5) / W * 2 - 1; v = (y + 0.5) / H * 2 - 1
            d = math.sqrt(u * u + v * v)
            k = math.exp(-((d - 0.8) / 0.09) ** 2) * (1 - sstep(0.95, 1.0, d))
            if k < 0.004: continue
            r, g, b = ramp(0.5 + 0.4 * k)
            put(img, W, x, y, r * k, g * k, b * k, k * 0.05)
    return W, H, img

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name, fn in [('DBL_Glow', glow), ('DBL_Streak', streak), ('DBL_Scorch', scorch), ('DBL_Ring', ring),
                     ('DBL_SmokeAtlas', smoke_atlas), ('DBL_FlameAtlas', flame_atlas)]:
        w, h, img = fn(); pngio.write(os.path.join(OUT, name + '.png'), w, h, img); print(name, w, h, flush=True)
