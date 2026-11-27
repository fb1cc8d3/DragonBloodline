"""Construit le dragon en 3D et le dessine en images pour le jeu (Python standard, sans dépendance).

Usage : python3 -I make_dragon.py <dossier .../Contents/mods/DragonBloodline/42> [dossier d'aperçu]

Le jeu n'a pas de créature volante en 3D : le dragon est donc affiché comme une image posée
par-dessus la carte (comme les objets en 2D des premières versions du jeu). Ce script construit un
dragon en 3D (corps, cou, tête, cornes, queue, pattes, ailes) et le dessine avec la caméra du jeu
(vue isométrique : 30° au-dessus de l'horizon, 45° de côté) :

  - 8 directions (est, sud-est, sud, sud-ouest, ouest, nord-ouest, nord, nord-est) ;
  - en vol, 3 positions d'ailes (haut, milieu, bas) ; posé au sol, ailes repliées ;
  - chaque image existe en deux versions : dragon seul, et « monté » (suffixe _M) où les parties du
    dragon qui passent DERRIÈRE le cavalier sont découpées. Le personnage du joueur, dessiné par le
    jeu, se voit alors à travers, assis sur le dos du dragon.

Sorties :
  media/textures/DragonBloodline/DBL_<pose>_<direction>[_M].png   (pose : fly0, fly1, fly2, land)
  media/textures/DragonBloodline/DBL_Shadow.png, DBL_Flame.png, DBL_Smoke.png
  media/lua/shared/DragonBloodline/DBL_SpriteData.lua             (taille et point d'ancrage de chaque image)
  <dossier d'aperçu>/apercu_sprites.png                            (planche de toutes les images)

Repère du modèle : +X = vers l'avant (la tête), +Y = à gauche du dragon, +Z = vers le haut ; mètres.
Le point d'ancrage de toutes les images est la SELLE (le creux du dos où s'assoit le cavalier) :
dans le jeu, l'image est placée pour que la selle tombe sur la position du dragon."""
import math, os, struct, sys, zlib
from multiprocessing import Pool

K = 48            # pixels par mètre dans les images (le jeu les agrandit ou réduit selon le zoom)
SS = 2            # suréchantillonnage : on dessine 2x plus grand puis on réduit (bords lisses)
MARGIN = 3        # pixels vides autour de chaque image
SQ2 = math.sqrt(0.5)
SIN30, COS30 = 0.5, math.sqrt(3) / 2

# Directions du jeu : 0 = est (+x), 1 = sud-est, 2 = sud (+y), ... (sens des aiguilles d'une montre vu du ciel)
DIRS = 8
POSES = {"fly0": ("fly", 40.0), "fly1": ("fly", 6.0), "fly2": ("fly", -34.0), "land": ("land", 0.0)}

# ---------------------------------------------------------------- couleurs (RVB)
SCALE = (168, 34, 34)       # écailles du dos
SCALE_DARK = (92, 14, 22)   # crête, dessus de la tête
BELLY = (226, 170, 92)      # plaques du ventre
HORN = (236, 226, 200)
HORN_TIP = (78, 66, 56)
CLAW = (44, 36, 32)
EYE = (255, 206, 60)
MEMB_TOP = (96, 16, 26)     # membrane des ailes, dessus
MEMB_UNDER = (176, 66, 52)  # membrane des ailes, dessous (plus claire, le jour passe à travers)
BONE = (70, 12, 18)
RIDER_CLOTH = (52, 62, 70)  # cavalier de l'affiche seulement
RIDER_SKIN = (214, 170, 136)
OUTLINE = (26, 8, 10)

# ---------------------------------------------------------------- petits calculs de vecteurs
def add(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def mul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))
def lerp(a, b, t): return tuple(a[i] + (b[i] - a[i]) * t for i in range(len(a)))


def norm(a):
    l = length(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-12 else (0.0, 0.0, 1.0)


def smoothstep(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def rot_x(p, origin, ang):
    """Rotation autour de l'axe X (avant-arrière) passant par origin."""
    c, s = math.cos(ang), math.sin(ang)
    x, y, z = sub(p, origin)
    return add(origin, (x, y * c - z * s, y * s + z * c))


# ---------------------------------------------------------------- maillage
class Mesh:
    """Liste de triangles prêts à dessiner : positions, normales et couleurs par sommet."""

    def __init__(self):
        self.tris = []   # (p0, p1, p2, n0, n1, n2, c0, c1, c2, kind) ; kind : 0 opaque, 1 deux faces, 2 lumineux

    def part(self, verts, faces, color, smooth=True, kind=0, under=None):
        """color : (r, v, b) ou fonction(point, normale) -> (r, v, b).
        Pièce fermée : les faces sont retournées si besoin pour que les normales pointent vers l'extérieur.
        kind 1 (membrane) : pas d'intérieur ; under = couleur de la face du dessous."""
        faces = [f for f in faces if length(cross(sub(verts[f[1]], verts[f[0]]), sub(verts[f[2]], verts[f[0]]))) > 1e-10]
        if kind != 1:
            c = mul(tuple(sum(v[i] for v in verts) for i in range(3)), 1.0 / len(verts))
            vol = sum(dot(sub(verts[a], c), cross(sub(verts[b], c), sub(verts[cc], c))) for a, b, cc in faces)
            if vol < 0:
                faces = [(a, cc, b) for a, b, cc in faces]
        fn = [norm(cross(sub(verts[b], verts[a]), sub(verts[c], verts[a]))) for a, b, c in faces]
        if smooth:
            acc = [[0.0, 0.0, 0.0] for _ in verts]
            for (a, b, c), n in zip(faces, fn):
                for i in (a, b, c):
                    acc[i][0] += n[0]; acc[i][1] += n[1]; acc[i][2] += n[2]
            vn = [norm(tuple(v)) for v in acc]
        for fi, (a, b, c) in enumerate(faces):
            ns = (vn[a], vn[b], vn[c]) if smooth else (fn[fi],) * 3
            cols = []
            for i, n in zip((a, b, c), ns):
                cols.append(color(verts[i], n) if callable(color) else color)
            self.tris.append((verts[a], verts[b], verts[c], ns[0], ns[1], ns[2], cols[0], cols[1], cols[2], kind, under))


def scales(p, n):
    """Écailles rouges sur le dos, plaques dorées sous le ventre et devant le cou."""
    t = smoothstep(-0.2, -0.65, n[2])
    return lerp(SCALE, BELLY, t)


def catmull(ctrl, steps):
    """Courbe lisse passant par les points de contrôle (Catmull-Rom) ; renvoie points et paramètre 0..1."""
    pts, ts = [], []
    n = len(ctrl)
    for i in range(n - 1):
        p0 = ctrl[max(0, i - 1)]; p1 = ctrl[i]; p2 = ctrl[i + 1]; p3 = ctrl[min(n - 1, i + 2)]
        for s in range(steps):
            t = s / steps
            t2, t3 = t * t, t * t * t
            pts.append(tuple(0.5 * (2 * p1[k] + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t2
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t3) for k in range(3)))
            ts.append((i + t) / (n - 1))
    pts.append(ctrl[-1]); ts.append(1.0)
    return pts, ts


def interp_list(vals, t):
    """vals : valeurs aux points de contrôle (régulièrement espacés en paramètre)."""
    x = t * (len(vals) - 1)
    i = min(len(vals) - 2, int(x))
    return lerp(vals[i], vals[i + 1], x - i)


def tube(mesh, ctrl, radii, color=scales, n=12, steps=4, caps=(True, True), kind=0):
    """Tube lisse le long d'une courbe ; radii = (demi-largeur, demi-hauteur) à chaque point de contrôle.
    Les repères sont transportés le long de la courbe (pas de torsion brusque)."""
    pts, ts = catmull(ctrl, steps)
    tans = [norm(sub(pts[min(len(pts) - 1, i + 1)], pts[max(0, i - 1)])) for i in range(len(pts))]
    t0 = tans[0]
    hint = (0.0, 0.0, 1.0) if abs(t0[2]) < 0.85 else (1.0, 0.0, 0.0)
    side = norm(cross(hint, t0))
    verts, faces, rings = [], [], []
    for i, (p, t) in enumerate(zip(pts, tans)):
        side = norm(sub(side, mul(t, dot(side, t))))
        up = cross(t, side)
        rw, rh = interp_list(radii, ts[i])
        if rw < 1e-4 and rh < 1e-4:
            verts.append(p)
            rings.append([len(verts) - 1] * n)
            continue
        ring = []
        for k in range(n):
            a = 2 * math.pi * k / n
            verts.append(add(p, add(mul(side, rw * math.cos(a)), mul(up, rh * math.sin(a)))))
            ring.append(len(verts) - 1)
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        for k in range(n):
            a0, a1, b0, b1 = A[k], A[(k + 1) % n], B[k], B[(k + 1) % n]
            faces += [(a0, a1, b1), (a0, b1, b0)]
    for end, ring, p in ((0, rings[0], pts[0]), (1, rings[-1], pts[-1])):
        if caps[end] and len(set(ring)) > 1:
            verts.append(p)
            c = len(verts) - 1
            for k in range(n):
                faces.append((c, ring[(k + 1) % n], ring[k]))
    mesh.part(verts, faces, color, kind=kind)
    return pts, tans


def ellipsoid(mesh, center, ax, ay, az, color=scales, n=12, rings=8, kind=0):
    """Ellipsoïde ; ax, ay, az = demi-axes (vecteurs)."""
    verts, faces = [], []
    for i in range(rings + 1):
        th = math.pi * i / rings
        for k in range(n):
            ph = 2 * math.pi * k / n
            d = add(add(mul(ax, math.sin(th) * math.cos(ph)), mul(ay, math.sin(th) * math.sin(ph))), mul(az, math.cos(th)))
            verts.append(add(center, d))
    for i in range(rings):
        for k in range(n):
            a0 = i * n + k; a1 = i * n + (k + 1) % n
            b0 = a0 + n; b1 = a1 + n
            faces += [(a0, a1, b1), (a0, b1, b0)]
    mesh.part(verts, faces, color, kind=kind)


def cone(mesh, base, tip, r, color, n=7):
    tube(mesh, [base, tip], [(r, r), (0.0, 0.0)], color=color, n=n, steps=1)


def horn_color(p, n, base=None, tip=None):
    return HORN


def membrane(mesh, poly, top=MEMB_TOP, under=MEMB_UNDER, ref=(0.0, 0.0, 1.0)):
    """Panneau d'aile plat (deux faces), triangulé en éventail depuis le premier point.
    ref = côté « dessus » (couleur top) ; vu de l'autre côté, le panneau prend la couleur under."""
    nx = ny = nz = 0.0
    for i in range(len(poly)):   # normale de Newell
        a, b = poly[i], poly[(i + 1) % len(poly)]
        nx += (a[1] - b[1]) * (a[2] + b[2]); ny += (a[2] - b[2]) * (a[0] + b[0]); nz += (a[0] - b[0]) * (a[1] + b[1])
    if dot((nx, ny, nz), ref) < 0:
        poly = [poly[0]] + list(reversed(poly[1:]))
    faces = [(0, i, i + 1) for i in range(1, len(poly) - 1)]
    mesh.part(list(poly), faces, top, smooth=False, kind=1, under=under)


# ---------------------------------------------------------------- le dragon
SADDLE = (0.15, 0.0, 1.855)   # le creux du dos, posé au sol (mètres au-dessus du sol)


def build_dragon(pose, wing_deg, rider_visible=False):
    """Construit le dragon dans la pose demandée : 'fly' (en vol, ailes à wing_deg degrés) ou 'land'."""
    m = Mesh()
    fly = pose == "fly"

    # corps : de la base de la queue au poitrail
    body_ctrl = [(-1.45, 0, 1.28), (-0.9, 0, 1.30), (-0.3, 0, 1.30), (0.3, 0, 1.33), (0.85, 0, 1.40), (1.15, 0, 1.48)]
    body_rad = [(0.26, 0.26), (0.47, 0.50), (0.57, 0.57), (0.55, 0.53), (0.46, 0.46), (0.34, 0.36)]
    tube(m, body_ctrl, body_rad, n=16)

    # cou et tête
    if fly:
        neck = [(0.95, 0, 1.50), (1.50, 0, 1.70), (2.05, 0, 1.88), (2.55, 0, 1.98), (2.90, 0, 2.00)]
        hd = norm((1.0, 0.0, -0.08))
    else:
        neck = [(0.95, 0, 1.55), (1.32, 0, 1.97), (1.60, 0, 2.45), (1.82, 0, 2.80), (2.02, 0, 2.98)]
        hd = norm((1.0, 0.0, -0.40))
    npts, _ = tube(m, neck, [(0.33, 0.34), (0.27, 0.28), (0.22, 0.23), (0.19, 0.20), (0.17, 0.18)], n=12)
    mouth = build_head(m, neck[-1], hd)

    # queue
    if fly:
        tail = [(-1.35, 0, 1.28), (-2.10, 0, 1.20), (-2.90, 0.0, 1.10), (-3.70, 0.14, 1.02), (-4.40, 0.10, 0.98), (-5.00, 0.0, 0.98)]
    else:
        tail = [(-1.35, 0, 1.27), (-2.00, 0, 1.05), (-2.70, 0.15, 0.62), (-3.40, 0.48, 0.30), (-4.10, 0.42, 0.13), (-4.70, 0.05, 0.11)]
    tpts, ttans = tube(m, tail, [(0.27, 0.28), (0.20, 0.21), (0.14, 0.14), (0.09, 0.09), (0.055, 0.05), (0.03, 0.025)], n=10)
    tip, tdir = tpts[-1], ttans[-1]
    tside = norm(cross((0, 0, 1), tdir))
    spade = [add(tip, mul(tdir, 0.42)), add(add(tip, mul(tdir, 0.05)), mul(tside, 0.20)), add(tip, mul(tdir, -0.18)),
             add(add(tip, mul(tdir, 0.05)), mul(tside, -0.20))]
    membrane(m, spade, SCALE_DARK, SCALE_DARK)

    # crête : piquants le long du cou, du dos (pas sur la selle) et de la queue
    def ridge(pts, rads, h0, h1, skip=None, toward_end=False):
        """Piquants sur le dessus ; ils penchent vers la queue (vers le début de la liste, ou vers la fin
        si toward_end)."""
        for i in range(1, len(pts) - 1, 2):
            p = pts[i]
            if skip and skip[0] < p[0] < skip[1]:
                continue
            t = i / (len(pts) - 1)
            r = interp_list(rads, t)[1]
            base = add(p, (0, 0, r * 0.92))
            back = norm(sub(pts[i + 1], pts[i - 1]) if toward_end else sub(pts[i - 1], pts[i + 1]))
            h = h0 + (h1 - h0) * t
            cone(m, base, add(base, add(mul((0, 0, 1), h), mul(back, h * 0.7))), h * 0.35, HORN_TIP, n=6)
    bpts, _ = catmull(body_ctrl, 4)
    ridge(bpts, body_rad, 0.16, 0.14, skip=(-0.45, 0.75))
    ridge(npts, [(0.33, 0.34), (0.17, 0.18)], 0.17, 0.13)
    tp, _ = catmull(tail, 4)
    ridge(tp[:int(len(tp) * 0.75)], [(0.27, 0.28), (0.09, 0.09)], 0.15, 0.07, toward_end=True)

    # pattes
    for s in (1, -1):
        build_legs(m, s, fly)
        build_wing(m, s, fly, math.radians(wing_deg))

    if rider_visible:
        for kind, a, b, c in rider_shapes():
            if kind == "e":
                ellipsoid(m, a, (b[0], 0, 0), (0, b[1], 0), (0, 0, b[2]), color=c, n=10, rings=7)
            else:
                tube(m, [a, b], [(0.075, 0.075), (0.065, 0.065)], color=c, n=8, steps=1)
    return m, mouth


def build_head(m, hb, hd):
    """Tête : crâne allongé, mâchoire, cornes, yeux. Renvoie la position de la gueule."""
    side = norm(cross((0, 0, 1), hd))
    up = cross(hd, side)

    def at(t, s, u):
        return add(add(add(hb, mul(hd, t)), mul(side, s)), mul(up, u))

    def loft(stations, color, n=12):
        verts, faces, rings = [], [], []
        for t, hw, hh, zo in stations:
            c = at(t, 0, zo)
            if hw < 1e-4:
                verts.append(c); rings.append([len(verts) - 1] * n); continue
            ring = []
            for k in range(n):
                a = 2 * math.pi * k / n
                verts.append(add(c, add(mul(side, hw * math.cos(a)), mul(up, hh * math.sin(a)))))
                ring.append(len(verts) - 1)
            rings.append(ring)
        for A, B in zip(rings, rings[1:]):
            for k in range(n):
                a0, a1, b0, b1 = A[k], A[(k + 1) % n], B[k], B[(k + 1) % n]
                faces += [(a0, a1, b1), (a0, b1, b0)]
        verts.append(at(stations[0][0] - 0.02, 0, stations[0][3]))
        c = len(verts) - 1
        for k in range(n):
            faces.append((c, rings[0][(k + 1) % n], rings[0][k]))
        m.part(verts, faces, color)

    def head_color(p, n):
        return lerp(SCALE_DARK, SCALE, smoothstep(0.6, -0.2, dot(n, up)))
    loft([(-0.05, 0.16, 0.17, 0.02), (0.08, 0.20, 0.20, 0.04), (0.25, 0.19, 0.17, 0.03), (0.45, 0.15, 0.12, -0.01),
          (0.65, 0.12, 0.09, -0.03), (0.80, 0.10, 0.075, -0.04), (0.88, 0.0, 0.0, -0.045)], head_color)
    loft([(0.10, 0.14, 0.07, -0.13), (0.40, 0.12, 0.06, -0.11), (0.70, 0.085, 0.045, -0.10), (0.82, 0.0, 0.0, -0.095)],
         lambda p, n: lerp(SCALE, BELLY, 0.55))
    for s in (1, -1):
        b = at(0.05, 0.11 * s, 0.15)
        tube(m, [b, add(b, add(mul(hd, -0.22), add(mul(up, 0.13), mul(side, 0.05 * s)))),
                 add(b, add(mul(hd, -0.52), add(mul(up, 0.12), mul(side, 0.09 * s))))],
             [(0.055, 0.055), (0.032, 0.032), (0.0, 0.0)], color=lambda p, n: HORN, n=7, steps=3)
        b2 = at(0.12, 0.17 * s, 0.02)
        cone(m, b2, add(b2, add(mul(hd, -0.26), mul(side, 0.06 * s))), 0.035, HORN)
        e = at(0.30, 0.148 * s, 0.075)
        ellipsoid(m, e, mul(hd, 0.042), mul(side, 0.018), mul(up, 0.026), color=EYE, n=8, rings=5, kind=2)  # yeux lumineux
    return at(0.86, 0.0, -0.075)


def build_legs(m, s, fly):
    def claws(foot, fwd, length_=0.16):
        sd = norm(cross((0, 0, 1), fwd))
        for k in (-1, 0, 1):
            b = add(foot, mul(sd, 0.065 * k))
            cone(m, b, add(add(b, mul(fwd, length_)), (0, 0, -0.05 if not fly else 0.0)), 0.03, CLAW, n=6)

    # cuisse arrière (gros muscle)
    ellipsoid(m, (-0.85, 0.47 * s, 1.07), (0.44, 0, 0.05), (0, 0.19 * s, 0), (0.05, 0, 0.40), n=12, rings=8)
    if fly:
        front = [(0.78, 0.34 * s, 1.25), (0.55, 0.46 * s, 0.93), (0.88, 0.40 * s, 0.95), (1.05, 0.36 * s, 1.00)]
        hind = [(-0.85, 0.50 * s, 1.0), (-1.10, 0.52 * s, 0.93), (-1.65, 0.46 * s, 0.98), (-1.95, 0.40 * s, 1.02)]
        fwd_front, fwd_hind = norm((1, 0, 0.1)), norm((-1, 0, 0.05))
    else:
        front = [(0.78, 0.36 * s, 1.25), (0.72, 0.52 * s, 0.72), (0.86, 0.50 * s, 0.18), (1.04, 0.50 * s, 0.06)]
        hind = [(-0.85, 0.50 * s, 1.0), (-0.52, 0.56 * s, 0.70), (-0.95, 0.55 * s, 0.27), (-0.76, 0.55 * s, 0.05)]
        fwd_front, fwd_hind = (1, 0, 0), (1, 0, 0)
    tube(m, front, [(0.17, 0.19), (0.12, 0.12), (0.085, 0.085), (0.07, 0.05)], n=9, steps=3)
    tube(m, hind, [(0.18, 0.20), (0.13, 0.13), (0.085, 0.085), (0.07, 0.05)], n=9, steps=3)
    claws(front[-1], fwd_front)
    claws(hind[-1], fwd_hind)


def build_wing(m, s, fly, flap):
    """Aile : bras, avant-bras, 4 doigts et la membrane tendue entre eux. flap > 0 = ailes levées."""
    R = (0.55, 0.32 * s, 1.78)
    if fly:
        E = add(R, (-0.35, 1.15 * s, 0.15))
        W = add(E, (0.45, 1.05 * s, 0.05))
        T = [add(W, (-0.55, 1.55 * s, -0.05)), add(W, (-1.35, 1.05 * s, -0.08)),
             add(W, (-1.95, 0.45 * s, -0.08)), add(W, (-2.15, -0.35 * s, -0.06))]
        A = (-1.05, 0.38 * s, 1.55)
        a = flap * s
        E, W = rot_x(E, R, a), rot_x(W, R, a)
        T = [rot_x(t, R, a) for t in T]
        if flap < 0:   # en bas de battement, le bout de l'aile se recourbe un peu
            T = [rot_x(t, W, flap * 0.35 * s) for t in T]
        A = rot_x(A, R, a * 0.25)
    else:
        E = add(R, (-0.55, 0.30 * s, 0.45))
        W = add(E, (0.35, 0.12 * s, 0.65))
        T = [add(W, (-0.45, 0.12 * s, 0.25)), add(W, (-1.70, 0.18 * s, -0.45)),
             add(W, (-2.10, 0.15 * s, -0.80)), add(W, (-1.95, 0.08 * s, -1.15))]
        A = (-1.05, 0.42 * s, 1.50)

    def scallop(p, q):   # bord de fuite creusé entre deux doigts
        mid = lerp(p, q, 0.5)
        return lerp(mid, W, 0.22)
    pts = [T[0], scallop(T[0], T[1]), T[1], scallop(T[1], T[2]), T[2], scallop(T[2], T[3]), T[3], scallop(T[3], A), A]
    ref = (0.0, 0.0, 1.0) if fly else (0.0, float(s), 0.3)
    membrane(m, [W] + pts, ref=ref)
    membrane(m, [E, W, A], ref=ref)
    membrane(m, [R, E, A], ref=ref)
    membrane(m, [R, W, E], ref=ref)
    # os de l'aile
    tube(m, [R, E, W], [(0.075, 0.075), (0.06, 0.06), (0.05, 0.05)], color=BONE, n=7, steps=2)
    for t in T:
        tube(m, [W, t], [(0.04, 0.04), (0.012, 0.012)], color=BONE, n=6, steps=1)
    cone(m, W, add(W, (0.16, 0.03 * s, 0.10)), 0.035, HORN)   # griffe du pouce


def rider_shapes():
    """Le cavalier assis sur la selle (forme simplifiée) : sert à découper le dragon derrière lui.
    Le personnage du jeu est assis par terre (jambes devant) : ici, assis sur la selle."""
    S = SADDLE
    return [
        ("e", add(S, (0.0, 0.0, 0.43)), (0.15, 0.23, 0.37), RIDER_CLOTH),    # buste
        ("e", add(S, (0.03, 0.0, 0.93)), (0.13, 0.12, 0.14), RIDER_SKIN),     # tête
        ("e", add(S, (0.02, 0.0, 0.10)), (0.20, 0.21, 0.13), RIDER_CLOTH),    # bassin
        ("t", add(S, (0.05, 0.11, 0.08)), add(S, (0.85, 0.13, 0.12)), (60, 80, 120)),   # jambes devant
        ("t", add(S, (0.05, -0.11, 0.08)), add(S, (0.85, -0.13, 0.12)), (60, 80, 120)),
    ]


def rider_mesh():
    m = Mesh()
    for kind, a, b, c in rider_shapes():
        if kind == "e":
            ellipsoid(m, a, (b[0] * 1.08, 0, 0), (0, b[1] * 1.08, 0), (0, 0, b[2] * 1.05), color=c, n=10, rings=7)
        else:
            tube(m, [a, b], [(0.085, 0.085), (0.075, 0.075)], color=c, n=8, steps=1)
    return m


# ---------------------------------------------------------------- caméra du jeu et dessin
# Repère du jeu : x vers l'est (bas-droite de l'écran), y vers le sud (bas-gauche), z vers le haut.
CAM = (SQ2 * COS30, SQ2 * COS30, SIN30)                       # vers la caméra
LEFT_SCREEN = (-SQ2, SQ2, 0.0)
LIGHT = norm(add(add(mul(CAM, 0.25), (0, 0, 1.0)), mul(LEFT_SCREEN, 0.45)))
HALF = norm(add(LIGHT, CAM))


def to_world(p, d):
    """Modèle (X avant, Y gauche, Z haut), relatif à la selle -> monde du jeu pour la direction d."""
    a = math.radians(45.0 * d)
    hx, hy = math.cos(a), math.sin(a)
    lx, ly = hy, -hx                    # la gauche du dragon (y vers le sud dans le jeu)
    return (p[0] * hx + p[1] * lx, p[0] * hy + p[1] * ly, p[2])


def project(w):
    """Monde -> écran (mètres) : u vers la droite, v vers le bas, prof. vers la caméra."""
    s = (w[0] + w[1]) * SQ2
    return ((w[0] - w[1]) * SQ2, s * SIN30 - w[2] * COS30, s * COS30 + w[2] * SIN30)


def shade(c, n, kind, under):
    if kind == 2:
        return c
    if kind == 1 and dot(n, CAM) < 0:   # on voit le dessous de la membrane
        n = mul(n, -1)
        c = under or c
    dif = max(0.0, dot(n, LIGHT))
    amb = 0.40 + 0.10 * n[2]
    rim = 0.20 * (1 - max(0.0, dot(n, CAM))) ** 3
    spec = 0.22 * max(0.0, dot(n, HALF)) ** 24 if kind == 0 else 0.0
    k = amb + 0.72 * dif
    return tuple(min(255.0, c[i] * k + rim * (255, 190, 140)[i] + spec * 255) for i in range(3))


def rasterize(mesh, d, W, H, ox, oy, color=True):
    """Dessine le maillage dans des tampons de W x H (déjà suréchantillonnés). Renvoie (profondeur, couleur)."""
    INF = -1e9
    zbuf = [INF] * (W * H)
    cbuf = [None] * (W * H) if color else None
    sc = K * SS
    S = SADDLE
    for p0, p1, p2, n0, n1, n2, c0, c1, c2, kind, under in mesh.tris:
        P = []
        for p, n, c in ((p0, n0, c0), (p1, n1, c1), (p2, n2, c2)):
            w = to_world(sub(p, S), d)
            u, v, dep = project(w)
            col = shade(c, to_world(n, d), kind, under) if color else None
            P.append((ox + u * sc, oy + v * sc, dep, col))
        (x0, y0, d0, k0), (x1, y1, d1, k1), (x2, y2, d2, k2) = P
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        inv = 1.0 / area
        xmin = max(0, int(math.floor(min(x0, x1, x2))))
        xmax = min(W - 1, int(math.ceil(max(x0, x1, x2))))
        ymin = max(0, int(math.floor(min(y0, y1, y2))))
        ymax = min(H - 1, int(math.ceil(max(y0, y1, y2))))
        for y in range(ymin, ymax + 1):
            py = y + 0.5
            row = y * W
            for x in range(xmin, xmax + 1):
                px = x + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) * inv
                if w0 < 0: continue
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) * inv
                if w1 < 0: continue
                w2 = 1.0 - w0 - w1
                if w2 < 0: continue
                dep = w0 * d0 + w1 * d1 + w2 * d2
                i = row + x
                if dep > zbuf[i]:
                    zbuf[i] = dep
                    if color:
                        cbuf[i] = (w0 * k0[0] + w1 * k1[0] + w2 * k2[0], w0 * k0[1] + w1 * k1[1] + w2 * k2[1],
                                   w0 * k0[2] + w1 * k1[2] + w2 * k2[2])
    return zbuf, cbuf


def bounds(mesh, d):
    us, vs = [], []
    for t in mesh.tris:
        for p in t[:3]:
            u, v, _ = project(to_world(sub(p, SADDLE), d))
            us.append(u); vs.append(v)
    return min(us), max(us), min(vs), max(vs)


def render(mesh, d, cut=None, box=None):
    """Image RGBA (lignes de tuples) + ancrage (pixels) de la selle. cut = maillage du cavalier :
    les pixels du dragon situés derrière lui deviennent transparents."""
    umin, umax, vmin, vmax = box or bounds(mesh, d)
    w = int(math.ceil((umax - umin) * K)) + 2 * MARGIN
    h = int(math.ceil((vmax - vmin) * K)) + 2 * MARGIN
    ax, ay = MARGIN - umin * K, MARGIN - vmin * K      # selle (u = v = 0) dans l'image finale
    W, H = w * SS, h * SS
    zbuf, cbuf = rasterize(mesh, d, W, H, ax * SS, ay * SS)
    hole = None
    if cut is not None:
        rz, _ = rasterize(cut, d, W, H, ax * SS, ay * SS, color=False)
        hole = [1 if (rz[i] > -1e8 and rz[i] > zbuf[i]) else 0 for i in range(W * H)]
    img, holes = [], []
    for y in range(h):
        row, hrow = [], []
        for x in range(w):
            r = g = b = 0.0; n = 0; hn = 0
            for j in range(SS):
                base = (y * SS + j) * W + x * SS
                for i in range(SS):
                    c = cbuf[base + i]
                    if c is not None:
                        r += c[0]; g += c[1]; b += c[2]; n += 1
                        if hole is not None and hole[base + i]:
                            hn += 1
            a = n / (SS * SS)
            row.append((r / n, g / n, b / n, a) if n else (0.0, 0.0, 0.0, 0.0))
            hrow.append(hn / (SS * SS))
        img.append(row); holes.append(hrow)
    img = add_outline(img)
    out = []
    for y in range(h):
        line = []
        for x in range(w):
            r, g, b, a = img[y][x]
            a = a * (1 - holes[y][x]) if cut is not None else a
            line.append((int(r + 0.5), int(g + 0.5), int(b + 0.5), int(a * 255 + 0.5)))
        out.append(line)
    return out, ax, ay


def add_outline(img):
    """Contour sombre d'un pixel autour de la silhouette (lisible sur l'herbe comme sur la route)."""
    h, w = len(img), len(img[0])
    out = [row[:] for row in img]
    for y in range(h):
        for x in range(w):
            a = img[y][x][3]
            if a >= 0.999:
                continue
            m = 0.0
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < w and 0 <= yy < h:
                    m = max(m, img[yy][xx][3] * (1.0 if dx == 0 or dy == 0 else 0.6))
            oa = m * 0.85
            if oa > a:
                r, g, b, _ = img[y][x]
                k = a / oa if oa > 0 else 0
                out[y][x] = (r * k + OUTLINE[0] * (1 - k), g * k + OUTLINE[1] * (1 - k), b * k + OUTLINE[2] * (1 - k), oa)
    return out


# ---------------------------------------------------------------- images annexes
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


def flame(size=64):
    out = []
    for y in range(size):
        row = []
        for x in range(size):
            dx = (x + 0.5 - size / 2) / (size / 2)
            dy = (y + 0.5 - size / 2) / (size / 2)
            r = min(1.0, math.sqrt(dx * dx + dy * dy))
            c = lerp(lerp((255, 250, 210), (255, 170, 40), smoothstep(0.0, 0.45, r)), (200, 40, 10), smoothstep(0.45, 0.95, r))
            a = (1 - smoothstep(0.35, 1.0, r)) * 0.95
            row.append(tuple(int(v) for v in c) + (int(a * 255),))
        out.append(row)
    return out


def write_png(path, img):
    h, w = len(img), len(img[0])
    raw = b"".join(b"\x00" + bytes(c for p in row for c in p) for row in img)
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


# ---------------------------------------------------------------- tout générer
def job(args):
    name, d, mounted, tdir = args
    pose, wing = POSES[name]
    mesh, mouth = build_dragon(pose, wing)
    img, ax, ay = render(mesh, d, cut=rider_mesh() if mounted else None)
    fn = f"DBL_{name}_{d}{'_M' if mounted else ''}.png"
    write_png(os.path.join(tdir, fn), img)
    small = [row[::2] for row in img[::2]]
    return name, d, mounted, len(img[0]), len(img), ax, ay, small


def sheet(results, path):
    """Planche d'aperçu : une ligne par pose (dragon seul puis monté), une colonne par direction."""
    rows = {}
    for name, d, mounted, w, h, ax, ay, img in results:
        rows.setdefault((name, mounted), {})[d] = img
    keys = sorted(rows, key=lambda k: (list(POSES).index(k[0]), k[1]))
    cw = max(len(i[0]) for r in rows.values() for i in r.values())
    ch = max(len(i) for r in rows.values() for i in r.values())
    sc = 1.0
    cw2, ch2 = int(cw * sc) + 4, int(ch * sc) + 4
    W, H = cw2 * DIRS, ch2 * len(keys)
    bg = [[(92, 112, 72) if ((x // 16 + y // 16) % 2) else (100, 120, 78) for x in range(W)] for y in range(H)]
    for r, key in enumerate(keys):
        for d in range(DIRS):
            img = rows[key][d]
            ih, iw = len(img), len(img[0])
            ox = d * cw2 + (cw2 - int(iw * sc)) // 2
            oy = r * ch2 + (ch2 - int(ih * sc)) // 2
            for y in range(int(ih * sc)):
                for x in range(int(iw * sc)):
                    p = img[int(y / sc)][int(x / sc)]
                    if p[3]:
                        a = p[3] / 255
                        q = bg[oy + y][ox + x]
                        bg[oy + y][ox + x] = tuple(int(q[i] * (1 - a) + p[i] * a) for i in range(3))
    write_png(path, [[c + (255,) for c in row] for row in bg])


def lua_data(results, mouths, path):
    L = ["-- Fichier généré par make_dragon.py : ne pas modifier à la main.",
         "-- Taille de chaque image du dragon et position de la selle (ancrage) dans l'image, en pixels.",
         "DragonBloodline = DragonBloodline or {}",
         "DragonBloodline.SPRITES = {",
         f"    pxPerMeter = {K},          -- pixels par mètre dans les images",
         f"    saddleHeight = {SADDLE[2]:.3f},   -- hauteur de la selle au-dessus du sol, dragon posé (m)",
         "    wingspan = 8.1,           -- envergure (m), pour l'ombre",
         "    -- gueule par rapport à la selle (m) : x = vers l'avant, z = vers le haut",
         f"    mouth = {{ fly = {{ x = {mouths['fly'][0]:.3f}, z = {mouths['fly'][2]:.3f} }}, land = {{ x = {mouths['land'][0]:.3f}, z = {mouths['land'][2]:.3f} }} }},",
         "    frames = {"]
    data = {}
    for name, d, mounted, w, h, ax, ay, _ in results:
        data.setdefault(name + ("_M" if mounted else ""), {})[d] = (w, h, ax, ay)
    for key in sorted(data):
        L.append(f"        {key} = {{")
        for d in range(DIRS):
            w, h, ax, ay = data[key][d]
            L.append(f"            [{d}] = {{ w = {w}, h = {h}, ax = {ax:.1f}, ay = {ay:.1f} }},")
        L.append("        },")
    L += ["    },", "}", ""]
    with open(path, "w", newline="\n") as f:
        f.write("\n".join(L))


def main():
    v42 = sys.argv[1]
    preview_dir = sys.argv[2] if len(sys.argv) > 2 else None
    media = os.path.join(v42, "media")
    tdir = os.path.join(media, "textures", "DragonBloodline")
    os.makedirs(tdir, exist_ok=True)
    jobs = [(name, d, mounted, tdir) for name in POSES for d in range(DIRS) for mounted in (False, True)]
    with Pool() as pool:
        results = pool.map(job, jobs)
    mouths = {p: sub(build_dragon(p, 0.0)[1], SADDLE) for p in ("fly", "land")}
    lua_data(results, mouths, os.path.join(media, "lua", "shared", "DragonBloodline", "DBL_SpriteData.lua"))
    write_png(os.path.join(tdir, "DBL_Shadow.png"), soft_disc(256, 128, (10, 8, 12), 0.55))
    write_png(os.path.join(tdir, "DBL_Flame.png"), flame())
    write_png(os.path.join(tdir, "DBL_Smoke.png"), soft_disc(64, 64, (70, 66, 64), 0.6, power=1.2))
    if preview_dir:
        sheet(results, os.path.join(preview_dir, "apercu_sprites.png"))
    sizes = sorted((r[3], r[4]) for r in results)
    print(f"{len(results)} images, de {sizes[0]} à {sizes[-1]} pixels ; gueule {mouths}")


if __name__ == "__main__":
    main()
