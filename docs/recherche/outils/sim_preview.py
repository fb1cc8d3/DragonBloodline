"""sim_preview.py : offline mock-up of the proposed fire breath vs the current one.
Simulates the particle design (same parameters as REPORT.md) and rasterizes one frame with the same
blend math as the game: premultiplied 'additive' style (GL_ONE, GL_ONE_MINUS_SRC_ALPHA) and straight alpha."""
import math, random, json, os, importlib.util
HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('pngio', os.path.join(HERE, 'pngio.py'))
pngio = importlib.util.module_from_spec(spec); spec.loader.exec_module(pngio)
MOD_TEX = os.path.expanduser('~/Documents/Dev/Repo/Projet/DragonBloodline/mod/Contents/mods/DragonBloodline/42/media/textures/DragonBloodline/')
W, H = 900, 560
PPM = 40.0
SQ2 = math.sqrt(0.5); COS30 = math.sqrt(3) / 2
CX, CY = 250, 150

def proj(x, y, z):
    return CX + (x - y) * PPM * SQ2, CY + (x + y) * PPM * SQ2 * 0.5 - z * PPM * COS30

class Tex:
    def __init__(self, path, premult):
        self.w, self.h, px = pngio.read(path)
        self.px = [c / 255.0 for c in px]; self.premult = premult
def sub(tex, i, cols, rows):
    fw, fh = tex.w / cols, tex.h / rows
    return (tex, (i % cols) * fw, (i // cols) * fh, fw, fh)

T_FLAME = Tex(os.path.join(HERE, 'tex/DBL_FlameAtlas.png'), True)
T_SMOKE = Tex(os.path.join(HERE, 'tex/DBL_SmokeAtlas.png'), True)
T_GLOW = Tex(os.path.join(HERE, 'tex/DBL_Glow.png'), True)
T_STREAK = Tex(os.path.join(HERE, 'tex/DBL_Streak.png'), True)
T_SCORCH = Tex(os.path.join(HERE, 'tex/DBL_Scorch.png'), True)
T_RING = Tex(os.path.join(HERE, 'tex/DBL_Ring.png'), True)
T_OLDFLAME = Tex(MOD_TEX + 'DBL_Flame.png', False)
T_OLDSMOKE = Tex(MOD_TEX + 'DBL_Smoke.png', False)
# vanilla ground-fire frames (Fire_03_0..29) cut from the Tiles2x pack page (straight alpha)
idx = json.load(open(os.path.join(HERE, 'packx/fire_index.json')))
_pages = {}
def vanilla(name):
    e = idx[name]; pn = e[0]
    if pn not in _pages: _pages[pn] = Tex(os.path.join(HERE, 'packx', pn + '.png'), False)
    t = _pages[pn]; return (t, e[1], e[2], e[3], e[4]), e   # sub-rect + offsets

class Canvas:
    def __init__(self, bg):
        self.c = bg
    def quad(self, s, cx, cy, sx, sy, ang, col, mode):
        """draw sub-texture s centred at (cx,cy), half-sizes sx,sy, rotation ang (rad, 0 = texture up is screen up)."""
        tex, u0, v0, fw, fh = s
        ca, sa = math.cos(ang), math.sin(ang)
        ex = abs(sx * ca) + abs(sy * sa); ey = abs(sx * sa) + abs(sy * ca)
        x0, x1 = max(0, int(cx - ex)), min(W - 1, int(cx + ex) + 1)
        y0, y1 = max(0, int(cy - ey)), min(H - 1, int(cy + ey) + 1)
        cr, cg, cb, ca_ = col; px = tex.px; tw = tex.w; c = self.c
        for y in range(y0, y1 + 1):
            dy = y + 0.5 - cy
            for x in range(x0, x1 + 1):
                dx = x + 0.5 - cx
                lx = (dx * ca + dy * sa) / sx; ly = (-dx * sa + dy * ca) / sy
                if lx <= -1 or lx >= 1 or ly <= -1 or ly >= 1: continue
                tx = int(u0 + (lx + 1) * 0.5 * fw); ty = int(v0 + (ly + 1) * 0.5 * fh)
                o = (ty * tw + tx) * 4; a = px[o + 3]
                if a == 0 and px[o] == 0: continue
                d = (y * W + x) * 3
                if mode == 'add':      # setDoAdditive(true): out = src*col + dst*(1 - srcA*colA)
                    k = 1 - a * ca_
                    c[d] = px[o] * cr + c[d] * k; c[d + 1] = px[o + 1] * cg + c[d + 1] * k; c[d + 2] = px[o + 2] * cb + c[d + 2] * k
                else:                  # normal UI blend, straight alpha texture
                    aa = a * ca_
                    c[d] = px[o] * cr * aa + c[d] * (1 - aa); c[d + 1] = px[o + 1] * cg * aa + c[d + 1] * (1 - aa); c[d + 2] = px[o + 2] * cb * aa + c[d + 2] * (1 - aa)
    def save(self, path):
        out = bytearray(W * H * 4)
        for i in range(W * H):
            for j in range(3):
                v = self.c[i * 3 + j]; v = v / (1 + max(0.0, v - 1) * 0.6) if v > 1 else v  # soft clip
                out[i * 4 + j] = max(0, min(255, int(v * 255)))
            out[i * 4 + 3] = 255
        return out

def background(night, light_at=None, light_r=9.0, light_rgb=(1.0, 0.45, 0.12)):
    """iso ground (grass/dirt tiles) + a low wall; at night a tinted dynamic light like IsoLightSource."""
    c = [0.0] * (W * H * 3)
    amb = (0.10, 0.12, 0.20) if night else (1.0, 1.0, 0.97)
    for y in range(H):
        for x in range(W):
            # inverse iso to find the tile
            sx = (x - CX) / (PPM * SQ2); sy = (y - CY) / (PPM * SQ2 * 0.5)
            wx = (sx + sy) / 2; wy = (sy - sx) / 2
            tx, ty = math.floor(wx), math.floor(wy)
            base = (0.30, 0.42, 0.20) if (tx * 7 + ty * 13) % 5 else (0.36, 0.40, 0.22)
            if 5 <= ty <= 5 and tx >= 2: base = (0.45, 0.40, 0.33)   # dirt path
            r, g, b = base[0] * amb[0], base[1] * amb[1], base[2] * amb[2]
            if light_at:
                d = math.hypot(wx - light_at[0], wy - light_at[1])
                k = max(0.0, 1 - d / light_r) ** 1.6
                r += base[0] * light_rgb[0] * k * 1.6; g += base[1] * light_rgb[1] * k * 1.6; b += base[2] * light_rgb[2] * k * 1.6
            o = (y * W + x) * 3; c[o], c[o + 1], c[o + 2] = r, g, b
    # a wall (row of blocks) along y = 3.5, x in [9, 14], 2.4 m high, faces lit by the light
    for x in range(W):
        for y in range(H):
            pass
    for i in range(80):
        wx = 9 + i * 0.0625; wy = 3.5
        ax, ay = proj(wx, wy, 0); bx, by = proj(wx, wy, 2.4)
        lit = 1.0
        if light_at:
            d = math.hypot(wx - light_at[0], wy - light_at[1]); lit = max(0.0, 1 - d / light_r) ** 1.6
        base = (0.55, 0.50, 0.45)
        for yy in range(int(by), int(ay)):
            for xx in range(int(ax), int(ax) + 3):
                if 0 <= xx < W and 0 <= yy < H:
                    o = (yy * W + xx) * 3
                    c[o] = base[0] * amb[0] + (base[0] * light_rgb[0] * lit * 1.6 if light_at else 0)
                    c[o + 1] = base[1] * amb[1] + (base[1] * light_rgb[1] * lit * 1.6 if light_at else 0)
                    c[o + 2] = base[2] * amb[2] + (base[2] * light_rgb[2] * lit * 1.6 if light_at else 0)
    return c

MOUTH = (0.0, 0.0, 6.0)
TARGET = (8.0, 1.0, 0.0)
def norm(v):
    l = math.sqrt(sum(a * a for a in v)); return tuple(a / l for a in v)

def simulate(T_now, rnd):
    """the proposed particle system; returns particles alive at T_now"""
    D = norm(tuple(TARGET[i] - MOUTH[i] for i in range(3)))
    # perpendicular basis for the cone
    up = (0, 0, 1); P1 = norm((D[1] * up[2] - D[2] * up[1], D[2] * up[0] - D[0] * up[2], D[0] * up[1] - D[1] * up[0]))
    P2 = (D[1] * P1[2] - D[2] * P1[1], D[2] * P1[0] - D[0] * P1[2], D[0] * P1[1] - D[1] * P1[0])
    dist = math.sqrt(sum((TARGET[i] - MOUTH[i]) ** 2 for i in range(3)))
    T_HIT = 0.42; KD = 1.3
    v0 = dist * KD / (1 - math.exp(-KD * T_HIT))        # initial speed so that the flame front lands at T_HIT
    parts = []; dt = 1 / 60.0; t = 0.0
    acc = {'flame': 0, 'core': 0, 'ember': 0, 'gfire': 0, 'smoke': 0}
    rates = {'flame': 110, 'core': 60, 'ember': 40, 'gfire': 10, 'smoke': 14}
    impact = None
    while t < T_now:
        emitting = t < 1.2
        for k, rate in rates.items():
            if not emitting and k in ('flame', 'core', 'ember'): continue
            if k in ('gfire', 'smoke') and impact is None: continue
            acc[k] += rate * dt
            while acc[k] >= 1:
                acc[k] -= 1
                if k in ('flame', 'core', 'ember'):
                    ang = rnd.uniform(0, 2 * math.pi); spread = {'flame': 7, 'core': 2.5, 'ember': 12}[k]
                    r = math.tan(math.radians(spread)) * math.sqrt(rnd.random())
                    d = norm(tuple(D[i] + (P1[i] * math.cos(ang) + P2[i] * math.sin(ang)) * r for i in range(3)))
                    sp = v0 * {'flame': rnd.uniform(0.92, 1.08), 'core': rnd.uniform(1.0, 1.1), 'ember': rnd.uniform(0.7, 1.0)}[k]
                    life = {'flame': rnd.uniform(0.6, 0.9), 'core': rnd.uniform(0.16, 0.26), 'ember': rnd.uniform(0.6, 1.3)}[k]
                    sub_t = rnd.random() * dt   # sub-frame spawn offset -> no clumping
                    p = dict(k=k, x=MOUTH[0] + d[0] * sp * sub_t, y=MOUTH[1] + d[1] * sp * sub_t, z=MOUTH[2] + d[2] * sp * sub_t,
                             vx=d[0] * sp, vy=d[1] * sp, vz=d[2] * sp, age=sub_t, life=life, seed=rnd.random() * 100,
                             rot=rnd.uniform(-0.3, 0.3), ground=False)
                    parts.append(p)
                elif k == 'gfire':
                    a = rnd.uniform(0, 2 * math.pi); r = 1.6 * math.sqrt(rnd.random())
                    parts.append(dict(k=k, x=impact[0] + math.cos(a) * r, y=impact[1] + math.sin(a) * r, z=0,
                                      age=0, life=rnd.uniform(0.6, 1.0), seed=rnd.random() * 100, frame0=rnd.randrange(30),
                                      big=rnd.random() < 0.5))
                else:
                    a = rnd.uniform(0, 2 * math.pi); r = 1.2 * math.sqrt(rnd.random())
                    parts.append(dict(k='smoke', x=impact[0] + math.cos(a) * r, y=impact[1] + math.sin(a) * r, z=0.5,
                                      vx=0.3, vy=-0.1, vz=rnd.uniform(0.7, 1.1), age=0, life=rnd.uniform(1.6, 2.6),
                                      seed=rnd.random() * 100, frame=rnd.randrange(16), rot=rnd.uniform(0, 6.28)))
        alive = []
        for p in parts:
            p['age'] += dt
            if p['age'] >= p['life']: 
                if p['k'] == 'flame' and rnd.random() < 0.3:   # dying flames leave smoke
                    alive.append(dict(k='smoke', x=p['x'], y=p['y'], z=p['z'], vx=p['vx'] * 0.2, vy=p['vy'] * 0.2, vz=0.8,
                                      age=0, life=rnd.uniform(1.2, 2.0), seed=p['seed'], frame=rnd.randrange(16), rot=rnd.uniform(0, 6.28)))
                continue
            k = p['k']
            if k in ('flame', 'core', 'ember'):
                drag = {'flame': KD, 'core': KD, 'ember': 1.0}[k]
                f = math.exp(-drag * dt); p['vx'] *= f; p['vy'] *= f; p['vz'] *= f
                if k == 'flame':
                    p['vz'] += (2.5 if p['ground'] else 0.8) * dt   # buoyancy (stronger once on the ground)
                    a = 7.0 * min(1, p['age'] / 0.2)          # turbulence grows after the nozzle
                    s = p['seed']; tt = p['age']
                    p['vx'] += a * math.sin(tt * 9 + s) * dt; p['vy'] += a * math.cos(tt * 7 + s * 1.3) * dt
                    p['vz'] += a * 0.6 * math.sin(tt * 11 + s * 0.7) * dt
                elif k == 'ember':
                    p['vz'] += (-4.0 if p['age'] > 0.25 else 2.0) * dt
                p['x'] += p['vx'] * dt; p['y'] += p['vy'] * dt; p['z'] += p['vz'] * dt
                if p['z'] <= 0:
                    p['z'] = 0
                    if not p['ground']:
                        p['ground'] = True
                        if impact is None: impact = (p['x'], p['y'])
                        if k == 'ember': p['vz'] = abs(p['vz']) * 0.35
                        else:
                            # splash: slide outwards along the ground, slower, then rise
                            p['vz'] = 1.5; p['vx'] *= 0.45; p['vy'] *= 0.45
                            ang = rnd.uniform(0, 6.28); p['vx'] += math.cos(ang) * 2.5; p['vy'] += math.sin(ang) * 2.5
                            p['life'] = max(p['life'], p['age'] + 0.35)
            elif k == 'smoke':
                p['x'] += p['vx'] * dt; p['y'] += p['vy'] * dt; p['z'] += p['vz'] * dt
            alive.append(p)
        parts = alive; t += dt
    return parts, impact

def render_new(night):
    rnd = random.Random(7)
    T_now = 0.8
    parts, impact = simulate(T_now, rnd)
    imp = impact or TARGET[:2]
    cv = Canvas(background(night, light_at=imp, light_r=9.0 if night else 5.0,
                           light_rgb=(1.0, 0.45, 0.12) if night else (0.35, 0.16, 0.04)))
    gain = 1.0 if night else 0.6       # additive gain scaled down in daylight (else it washes out)
    occl = 0.10 if night else 0.30     # vertex alpha: how much the flame body darkens the background
    # 1) scorch decal (premultiplied over) and ground glow
    sx, sy = proj(imp[0], imp[1], 0)
    cv.quad((T_SCORCH, 0, 0, 256, 128), sx, sy, 2.6 * PPM * SQ2 * 1.2, 1.3 * PPM * SQ2 * 1.2, 0, (0.45, 0.45, 0.45, 0.45), 'add')
    cv.quad((T_GLOW, 0, 0, 128, 128), sx, sy, 4.2 * PPM * SQ2, 2.1 * PPM * SQ2, 0, (0.9 * gain, 0.38 * gain, 0.08 * gain, 0.01), 'add')
    # 2) smoke behind (premultiplied over: col = (o,o,o,o))
    for p in sorted([p for p in parts if p['k'] == 'smoke'], key=lambda p: -p['z']):
        k = p['age'] / p['life']; o = 0.42 * math.sin(math.pi * min(1, k * 1.3)) ** 0.8 * (1 - k)
        s = (0.8 + 2.2 * k) * PPM
        x, y = proj(p['x'], p['y'], p['z'])
        cv.quad(sub(T_SMOKE, p['frame'], 4, 4), x, y, s, s, p['rot'] + k, (o, o, o, o), 'add')
    # 3) stream heat glow underlay
    for i in range(6):
        f = i / 5; px_ = MOUTH[0] + (imp[0] - MOUTH[0]) * f; py_ = MOUTH[1] + (imp[1] - MOUTH[1]) * f; pz = MOUTH[2] * (1 - f) ** 1.3
        x, y = proj(px_, py_, pz); s = (1.0 + 2.2 * f) * PPM
        g = 0.28 * gain
        cv.quad((T_GLOW, 0, 0, 128, 128), x, y, s, s, 0, (g, g * 0.42, g * 0.12, 0.01), 'add')
    # 4) vanilla ground flames (straight alpha, normal blend) around the impact
    for p in [p for p in parts if p['k'] == 'gfire']:
        k = p['age'] / p['life']; fr = (p['frame0'] + int(p['age'] * 30)) % 30
        name = ('Fire_03_%d' if p['big'] else 'Fire_02_%d') % fr
        if name not in idx: name = 'Fire_02_0'
        s_, e = vanilla(name); pn, tx, ty, tw, th, ox, oy, fw, fh = e
        scale = PPM / 64.0 * (0.8 + 0.4 * math.sin(math.pi * k))   # a 2x tile is 128 px for ~1.41 m of width
        a = min(1, k * 6) * (1 - k) ** 0.7
        x, y = proj(p['x'], p['y'], 0)
        # place like a tile: frame offset (ox, oy) inside the 128x256 canvas whose ground point is (64, 224)
        cxs = x + (ox + tw / 2 - 64) * scale; cys = y + (oy + th / 2 - 224) * scale
        cv.quad(s_, cxs, cys, tw / 2 * scale, th / 2 * scale, 0, (1, 1, 1, a), 'normal')
    # 5) flames (premultiplied additive atlas), oldest first
    fl = sorted([p for p in parts if p['k'] == 'flame'], key=lambda p: -p['age'])
    for p in fl:
        k = p['age'] / p['life']
        frame = min(63, int(k * 56 + p['seed'] % 8))
        s = (0.45 + 2.6 * (1 - (1 - k) ** 2)) * PPM * 0.5
        stretch = 1 + 1.6 * (1 - k) ** 2 * (0 if p['ground'] else 1)    # young, fast flames are elongated
        x, y = proj(p['x'], p['y'], p['z'])
        x2, y2 = proj(p['x'] + p['vx'] * 0.05, p['y'] + p['vy'] * 0.05, p['z'] + p['vz'] * 0.05)
        vx, vy = x2 - x, y2 - y
        dirx, diry = vx * 0.7 + 0 * 0.3, vy * 0.7 - 6 * 0.3          # lean forward + up
        ang = math.atan2(dirx, -diry) + p['rot'] * 1.2
        i_ = gain * (1.15 - 0.4 * k) * (0.85 + 0.15 * math.sin(p['age'] * 40 + p['seed']))
        tint = (i_, i_ * (0.95 - 0.25 * k), i_ * (0.9 - 0.5 * k), occl)
        cv.quad(sub(T_FLAME, frame, 8, 8), x, y, s * 0.8, s * stretch, ang, tint, 'add')
    # 6) core streaks and embers
    for p in [p for p in parts if p['k'] in ('core', 'ember')]:
        k = p['age'] / p['life']
        x, y = proj(p['x'], p['y'], p['z'])
        x2, y2 = proj(p['x'] - p['vx'] * 0.07, p['y'] - p['vy'] * 0.07, p['z'] - p['vz'] * 0.07)
        L = max(4.0, math.hypot(x - x2, y - y2)); ang = math.atan2(y - y2, x - x2)
        if p['k'] == 'core':
            wdt = 0.5 * PPM * (1 - 0.3 * k); i_ = gain * 1.1 * (1 - k)
            cv.quad((T_STREAK, 0, 0, 256, 64), (x + x2) / 2, (y + y2) / 2, L * 0.9, wdt * 0.5, ang + math.pi / 2 - math.pi / 2, (i_, i_ * 0.9, i_ * 0.7, 0.01), 'add')
        else:
            blink = 0.6 + 0.4 * math.sin(p['age'] * 35 + p['seed'])
            i_ = gain * 1.6 * (1 - k) * blink
            cv.quad((T_STREAK, 0, 0, 256, 64), (x + x2) / 2, (y + y2) / 2, L * 0.5, 2.2, ang, (i_, i_ * 0.6, i_ * 0.25, 0.01), 'add')
    # 7) mouth flash + impact ring
    x, y = proj(*MOUTH)
    cv.quad((T_GLOW, 0, 0, 128, 128), x, y, 1.3 * PPM, 1.3 * PPM, 0, (0.9 * gain, 0.55 * gain, 0.2 * gain, 0.01), 'add')
    rk = min(1.0, max(0.0, (T_now - 0.42) / 0.35))
    if 0 < rk < 1:
        cv.quad((T_RING, 0, 0, 256, 128), sx, sy, (0.6 + 2.6 * rk) * PPM * SQ2 * 1.4, (0.3 + 1.3 * rk) * PPM * SQ2 * 1.4, 0,
                ((1 - rk) * gain, (1 - rk) * 0.6 * gain, (1 - rk) * 0.3 * gain, 0.01), 'add')
    return cv

def render_old(night):
    """the current v0.1 effect: 70 straight-moving blobs/s, straight alpha, + grey smoke."""
    rnd = random.Random(7)
    cv = Canvas(background(night))
    T_now = 0.8; parts = []; acc = 0; t = 0; dt = 1 / 60
    while t < T_now:
        acc += 70 * dt
        while acc >= 1:
            acc -= 1
            parts.append(dict(t0=t, life=rnd.uniform(0.35, 0.55), x1=TARGET[0] + rnd.uniform(-0.6, 0.6), y1=TARGET[1] + rnd.uniform(-0.6, 0.6),
                              size=rnd.uniform(0.5, 0.8), smoke=rnd.random() < 0.25))
        t += dt
    light = 0.3 if night else 1.0
    for p in parts:
        age = T_now - p['t0']
        if age >= p['life'] + (0.6 if p['smoke'] else 0.15): continue
        k = min(1, age / p['life'])
        x, y = proj(MOUTH[0] + (p['x1'] - MOUTH[0]) * k, MOUTH[1] + (p['y1'] - MOUTH[1]) * k, MOUTH[2] * (1 - k))
        if age < p['life']:
            s = p['size'] * (0.4 + 1.4 * k) * PPM
            cv.quad((T_OLDFLAME, 0, 0, T_OLDFLAME.w, T_OLDFLAME.h), x, y, s / 2, s / 2, 0, (1, 1, 1, 0.9 * (1 - 0.5 * k)), 'normal')
        elif p['smoke']:
            f = (age - p['life']) / 0.6; s = p['size'] * (1.8 + f) * PPM
            cv.quad((T_OLDSMOKE, 0, 0, T_OLDSMOKE.w, T_OLDSMOKE.h), x, y - f * PPM, s / 2, s / 2, 0, (1, 1, 1, 0.5 * (1 - f)), 'normal')
    return cv

if __name__ == '__main__':
    import sys
    panels = [('current v0.1 (night)', render_old(True)), ('proposed (night)', render_new(True)), ('proposed (day)', render_new(False))]
    SW, SH = W, H * len(panels)
    out = bytearray(SW * SH * 4)
    for i, (label, cv) in enumerate(panels):
        img = cv.save(None); out[i * W * H * 4:(i + 1) * W * H * 4] = img
        print(label, flush=True)
    pngio.write(os.path.join(HERE, 'fire_preview.png'), SW, SH, out)
