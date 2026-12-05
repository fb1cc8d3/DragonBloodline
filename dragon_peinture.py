"""Peinture du dragon 3D : coordonnées de texture (atlas), normales lissées, occlusion ambiante et texture
peinte, en Python standard (utilisé par make_dragon3d.py, qui garde le reste du travail).

Pourquoi : le modèle de bocdagla n'a pas de vraies coordonnées de texture (chaque face pointe une case d'une
palette 4 x 4) ; repeint en bandes de couleur unie, il faisait « jouet » dans le décor peint et poussiéreux
de Project Zomboid. Ici :
  1. normales lissées par groupe (corps organique très lissé, os et membranes des ailes, cornes et griffes
     plus nets) avec un angle limite par groupe ;
  2. atlas : les faces sont groupées en îlots presque plans (projection orthogonale, sans recouvrement),
     rangés dans l'image ; le côté droit du dragon réutilise les îlots du côté gauche (le maillage est
     exactement symétrique en pose de liaison) : deux fois plus de pixels par face ;
  3. pour chaque pixel de l'atlas : le point 3D du modèle (pose de liaison), sa normale, sa pièce, son
     occlusion ambiante (cartes de profondeur vues de 96 directions) ;
  4. peinture procédurale en 3D (les coutures entre îlots ne se voient pas) : écailles (cellules de
     Worley), plaques du ventre, variations lentes de teinte, poussière vers le bas, usure claire sur les
     arêtes saillantes, membranes plus sombres veinées, cornes et griffes couleur os sale, selle en cuir
     patiné et acier terni ;
  5. marges recopiées autour des îlots (pas de liseré au filtrage), PNG RVB filtré.

Le jeu éclaire les objets 3D posés dans le monde très doucement (ItemModelRenderer : ambiance 0,4 x la
lumière de la case, plus une lumière de 0,375 x la lumière de la case venant d'en haut) : la texture porte
donc elle-même le relief (occlusion, creux des écailles, usure), et elle est peinte plus claire que la
couleur voulue à l'écran (x 0,4 à 0,78)."""
import math, struct, zlib
from array import array
from collections import defaultdict


# ---------------------------------------------------------------- petits calculs
def vadd(a, b): return (a[0] + b[0], a[1] + b[1], a[2] + b[2])
def vsub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def vmul(a, k): return (a[0] * k, a[1] * k, a[2] * k)
def dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def length(a): return math.sqrt(dot(a, a))


def norm(a):
    l = length(a)
    return (a[0] / l, a[1] / l, a[2] / l) if l > 1e-12 else (0.0, 1.0, 0.0)


def clamp01(x):
    return 0.0 if x < 0.0 else (1.0 if x > 1.0 else x)


def smoothstep(e0, e1, x):
    t = (x - e0) / (e1 - e0)
    t = 0.0 if t < 0.0 else (1.0 if t > 1.0 else t)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def scale(c, k):
    return (c[0] * k, c[1] * k, c[2] * k)


# ---------------------------------------------------------------- bruits (déterministes, sans module random)
def _h(ix, iy, iz, seed):
    n = (ix * 73856093 ^ iy * 19349663 ^ iz * 83492791 ^ seed * 2654435761) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    n ^= n >> 16
    return n


def hash01(ix, iy, iz, seed):
    return (_h(ix, iy, iz, seed) & 0xFFFFFF) / 16777216.0


def vnoise(x, y, z, seed=0):
    """Bruit de valeurs 3D lissé, dans [0, 1]."""
    ix, iy, iz = math.floor(x), math.floor(y), math.floor(z)
    fx, fy, fz = x - ix, y - iy, z - iz
    ux, uy, uz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)
    h = hash01
    a = h(ix, iy, iz, seed); b = h(ix + 1, iy, iz, seed)
    c = h(ix, iy + 1, iz, seed); d = h(ix + 1, iy + 1, iz, seed)
    e = h(ix, iy, iz + 1, seed); f = h(ix + 1, iy, iz + 1, seed)
    g = h(ix, iy + 1, iz + 1, seed); k = h(ix + 1, iy + 1, iz + 1, seed)
    l0 = a + (b - a) * ux; l1 = c + (d - c) * ux; l2 = e + (f - e) * ux; l3 = g + (k - g) * ux
    m0 = l0 + (l1 - l0) * uy; m1 = l2 + (l3 - l2) * uy
    return m0 + (m1 - m0) * uz


def fbm(x, y, z, octaves=4, seed=0):
    s, amp, tot = 0.0, 1.0, 0.0
    for o in range(octaves):
        s += vnoise(x, y, z, seed + o * 101) * amp
        tot += amp
        x, y, z = x * 2.03 + 17.1, y * 2.03 + 3.7, z * 2.03 + 9.3
        amp *= 0.5
    return s / tot


def worley(x, y, z, seed=0):
    """Cellules de Worley 3D : (distance au centre le plus proche F1, au deuxième F2, valeur de la cellule)."""
    ix, iy, iz = math.floor(x), math.floor(y), math.floor(z)
    f1 = f2 = 9.0
    cid = 0
    for dz in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                cx, cy, cz = ix + dx, iy + dy, iz + dz
                n = _h(cx, cy, cz, seed)
                px = cx + (n & 1023) / 1024.0 * 0.9 + 0.05
                py = cy + ((n >> 10) & 1023) / 1024.0 * 0.9 + 0.05
                pz = cz + ((n >> 20) & 1023) / 1024.0 * 0.9 + 0.05
                d = (px - x) ** 2 + (py - y) ** 2 + (pz - z) ** 2
                if d < f1:
                    f2 = f1; f1 = d; cid = n
                elif d < f2:
                    f2 = d
    return math.sqrt(f1), math.sqrt(f2), (cid & 0xFFFF) / 65536.0


# ---------------------------------------------------------------- normales lissées par groupe
def corner_normals(P, faces, group, angle_deg):
    """Normale de chaque coin de face : moyenne (pondérée par l'aire) des faces du même groupe autour du
    sommet dont la normale fait moins de angle_deg[groupe] avec celle de la face."""
    fa, fn = [], []
    for a, b, c in faces:
        g = cross(vsub(P[b], P[a]), vsub(P[c], P[a]))
        fa.append(g); fn.append(norm(g))
    inc = defaultdict(list)
    for fi, f in enumerate(faces):
        for p in f:
            inc[p].append(fi)
    out = []
    for fi, f in enumerate(faces):
        gi = group[fi]
        ct = math.cos(math.radians(angle_deg[gi]))
        n0 = fn[fi]
        cn = []
        for p in f:
            sx = sy = sz = 0.0
            for fj in inc[p]:
                if group[fj] == gi and dot(n0, fn[fj]) >= ct:
                    g = fa[fj]
                    sx += g[0]; sy += g[1]; sz += g[2]
            cn.append(norm((sx, sy, sz)) if sx or sy or sz else n0)
        out.append(tuple(cn))
    return out, fn


# ---------------------------------------------------------------- îlots de l'atlas
def _tri_overlap(t, u, eps=1e-7):
    """Deux triangles 2D se recouvrent-ils (intérieurs) ? Test des axes séparateurs ; se toucher est permis."""
    for tri in (t, u):
        for i in range(3):
            ax, ay = tri[i]
            bx, by = tri[(i + 1) % 3]
            nx, ny = by - ay, ax - bx
            p = [nx * x + ny * y for x, y in t]
            q = [nx * x + ny * y for x, y in u]
            l = math.hypot(nx, ny) * eps + 1e-12
            if max(p) <= min(q) + l or max(q) <= min(p) + l:
                return False
    return True


def _area2(t):
    return (t[1][0] - t[0][0]) * (t[2][1] - t[0][1]) - (t[2][0] - t[0][0]) * (t[1][1] - t[0][1])


def _basis(axis):
    ref = (0.0, 1.0, 0.0) if abs(axis[1]) < 0.9 else (1.0, 0.0, 0.0)
    t1 = norm(cross(ref, axis))
    t2 = cross(axis, t1)
    return t1, t2


HULL_FILL = 0.5     # un îlot doit couvrir au moins cette part de son enveloppe convexe


def grow_charts(P, faces, fids, fnorm, cls, max_deg=55.0):
    """Îlots : faces voisines (par les arêtes) de même classe, normales à moins de max_deg de celle de la
    face de départ, projetées sur le plan de cette face sans se recouvrir. Renvoie une liste d'îlots
    (faces, coordonnées 2D des coins)."""
    emap = defaultdict(list)
    for fi in fids:
        a, b, c = faces[fi]
        for e in ((a, b), (b, c), (c, a)):
            emap[(min(e), max(e))].append(fi)
    nb = defaultdict(set)
    for fl in emap.values():
        for f in fl:
            for g in fl:
                if f != g:
                    nb[f].add(g)

    def area(fi):
        a, b, c = faces[fi]
        return length(cross(vsub(P[b], P[a]), vsub(P[c], P[a])))
    order = sorted(fids, key=lambda f: (-area(f), f))
    done = set()
    ct = math.cos(math.radians(max_deg))
    charts = []
    for seed in order:
        if seed in done:
            continue
        axis = fnorm[seed]
        t1, t2 = _basis(axis)

        def proj(fi):
            return tuple((dot(P[p], t1), dot(P[p], t2)) for p in faces[fi])
        members, tris = [seed], [proj(seed)]
        tri_area = _area2(tris[0]) / 2
        done.add(seed)
        queue = sorted(nb[seed])
        qi = 0
        while qi < len(queue):
            f = queue[qi]; qi += 1
            if f in done or cls[f] != cls[seed] or dot(fnorm[f], axis) < ct:
                continue
            t = proj(f)
            if _area2(t) <= 1e-12:
                continue
            if len(members) >= 3:   # îlot creux (anneau, L très ouvert) : place perdue dans l'atlas
                hull = _hull([p for u in tris for p in u] + list(t))
                ha = abs(sum(hull[i][0] * hull[(i + 1) % len(hull)][1] - hull[(i + 1) % len(hull)][0] * hull[i][1]
                             for i in range(len(hull)))) / 2
                if ha > 0 and (tri_area + _area2(t) / 2) / ha < HULL_FILL:
                    continue
            bx0, bx1 = min(p[0] for p in t), max(p[0] for p in t)
            by0, by1 = min(p[1] for p in t), max(p[1] for p in t)
            bad = False
            for u in tris:
                if (max(p[0] for p in u) <= bx0 or min(p[0] for p in u) >= bx1 or
                        max(p[1] for p in u) <= by0 or min(p[1] for p in u) >= by1):
                    continue
                if _tri_overlap(t, u):
                    bad = True
                    break
            if bad:
                continue
            members.append(f); tris.append(t); done.add(f)
            tri_area += _area2(t) / 2
            for g in sorted(nb[f]):
                if g not in done:
                    queue.append(g)
        charts.append({"faces": members, "uv": tris, "cls": cls[seed]})
    return charts


def _hull(pts):
    pts = sorted(set(pts))
    if len(pts) < 3:
        return pts

    def cr(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, up = [], []
    for p in pts:
        while len(lo) >= 2 and cr(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(up) >= 2 and cr(up[-2], up[-1], p) <= 0:
            up.pop()
        up.append(p)
    return lo[:-1] + up[:-1]


def orient_chart(ch):
    """Tourne l'îlot pour que son rectangle englobant soit le plus petit possible (plus large que haut)."""
    pts = [p for t in ch["uv"] for p in t]
    hull = _hull(pts)
    best = None
    for i in range(len(hull)):
        ax, ay = hull[i]
        bx, by = hull[(i + 1) % len(hull)]
        ang = math.atan2(by - ay, bx - ax)
        c, s = math.cos(-ang), math.sin(-ang)
        xs = [x * c - y * s for x, y in hull]
        ys = [x * s + y * c for x, y in hull]
        w, h = max(xs) - min(xs), max(ys) - min(ys)
        if best is None or w * h < best[0] - 1e-12:
            best = (w * h, ang, w, h)
    if best is None:
        best = (0, 0.0, 0, 0)
    ang = best[1] if best[2] >= best[3] else best[1] + math.pi / 2
    c, s = math.cos(-ang), math.sin(-ang)
    uv = [tuple((x * c - y * s, x * s + y * c) for x, y in t) for t in ch["uv"]]
    xs = [p[0] for t in uv for p in t]
    ys = [p[1] for t in uv for p in t]
    x0, y0 = min(xs), min(ys)
    ch["uv"] = [tuple((x - x0, y - y0) for x, y in t) for t in uv]
    ch["w"], ch["h"] = max(xs) - x0, max(ys) - y0


def _skyline(rects, W, H):
    """Rangement « ligne d'horizon » : chaque rectangle (déjà triés) va là où son bas est le plus haut
    possible (puis le plus à gauche), debout ou couché. Renvoie {i: (x, y, couché)} ou None."""
    sky = [(0, W, 0)]                  # segments (x, largeur, hauteur)
    place = {}
    for i, w0, h0 in rects:
        best = None
        for rot in ((False, True) if w0 != h0 else (False,)):
            w, h = (h0, w0) if rot else (w0, h0)
            if w > W:
                continue
            for s in range(len(sky)):
                x = sky[s][0]
                if x + w > W:
                    break
                y, wl, j = 0, w, s
                while wl > 0:
                    y = max(y, sky[j][2])
                    wl -= sky[j][1]
                    j += 1
                if y + h > H:
                    continue
                key = (y + h, y, x)
                if best is None or key < best[0]:
                    best = (key, x, y, w, h, rot)
        if best is None:
            return None
        _, x, y, w, h, rot = best
        place[i] = (x, y, rot)
        new = []
        for sx, sw, sh in sky:          # le rectangle remplace le haut de la ligne sur [x, x + w[
            a, b = sx, sx + sw
            if b <= x or a >= x + w:
                new.append((sx, sw, sh))
                continue
            if a < x:
                new.append((a, x - a, sh))
            if b > x + w:
                new.append((x + w, b - x - w, sh))
        new.append((x, w, y + h))
        new.sort()
        merged = []
        for seg in new:
            if merged and merged[-1][2] == seg[2] and merged[-1][0] + merged[-1][1] == seg[0]:
                merged[-1] = (merged[-1][0], merged[-1][1] + seg[1], seg[2])
            else:
                merged.append(seg)
        sky = merged
    return place


def pack_charts(charts, W, H, pad):
    """Range les îlots dans W x H pixels ; cherche la plus grande échelle (pixels par unité, multipliée par
    la densité propre de chaque îlot) qui tient. Écrit ch['uvpx'] (coins en pixels)."""
    def attempt(k):
        rects = []
        for i, ch in enumerate(charts):
            rects.append((i, math.ceil(ch["w"] * ch["dens"] * k) + 2 * pad,
                          math.ceil(ch["h"] * ch["dens"] * k) + 2 * pad))
        rects.sort(key=lambda r: (-max(r[1], r[2]), -r[1] * r[2], r[0]))
        return _skyline(rects, W, H)
    lo, hi = 1.0, 2048.0
    best = None
    for _ in range(30):
        mid = (lo + hi) / 2
        pl = attempt(mid)
        if pl is None:
            hi = mid
        else:
            lo, best = mid, (mid, pl)
    k, place = best
    used = 0
    for i, ch in enumerate(charts):
        x, y, rot = place[i]
        s = ch["dens"] * k
        if rot:   # couché : (u, v) -> (v, w - u)
            ch["uvpx"] = [tuple((x + pad + v * s, y + pad + (ch["w"] - u) * s) for u, v in t) for t in ch["uv"]]
        else:
            ch["uvpx"] = [tuple((x + pad + u * s, y + pad + v * s) for u, v in t) for t in ch["uv"]]
        used += sum(abs(_area2(t)) / 2 for t in ch["uv"]) * s * s
    return k, used / (W * H)


# ---------------------------------------------------------------- pixels de l'atlas -> points du modèle
def raster_atlas(tris_px, W, H, passes):
    """tris_px[g] = 3 coins (pixels) de la face g. Renvoie face[], b0[], b1[] par pixel (-1 = vide) ;
    puis « passes » tours de marge : un pixel vide voisin d'un pixel plein prend sa face, avec des
    coordonnées barycentriques ramenées dans le triangle (prolonge la peinture au-delà du bord)."""
    face = array("i", [-1]) * (W * H)
    b0 = array("f", [0.0]) * (W * H)
    b1 = array("f", [0.0]) * (W * H)
    for g, ((x0, y0), (x1, y1), (x2, y2)) in enumerate(tris_px):
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-12:
            continue
        inv = 1.0 / area
        xa = max(0, int(math.floor(min(x0, x1, x2))))
        xb = min(W - 1, int(math.ceil(max(x0, x1, x2))))
        ya = max(0, int(math.floor(min(y0, y1, y2))))
        yb = min(H - 1, int(math.ceil(max(y0, y1, y2))))
        for y in range(ya, yb + 1):
            py = y + 0.5
            row = y * W
            for x in range(xa, xb + 1):
                px = x + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) * inv
                if w0 < -1e-6: continue
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) * inv
                if w1 < -1e-6: continue
                if 1.0 - w0 - w1 < -1e-6: continue
                i = row + x
                face[i] = g; b0[i] = w0; b1[i] = w1
    filled = bytearray(1 if f >= 0 else 0 for f in face)
    for _ in range(passes):
        new = []
        for y in range(H):
            row = y * W
            for x in range(W):
                i = row + x
                if filled[i]:
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < W and 0 <= yy < H and filled[yy * W + xx]:
                        new.append((i, face[yy * W + xx], x + 0.5, y + 0.5))
                        break
        for i, g, px, py in new:
            (x0, y0), (x1, y1), (x2, y2) = tris_px[g]
            area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
            w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / area
            w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / area
            w2 = 1.0 - w0 - w1
            w0, w1, w2 = max(0.0, w0), max(0.0, w1), max(0.0, w2)
            s = w0 + w1 + w2 or 1.0
            face[i] = g; b0[i] = w0 / s; b1[i] = w1 / s
            filled[i] = 2
    return face, b0, b1, filled


# ---------------------------------------------------------------- occlusion ambiante (cartes de profondeur)
def fib_dirs(n):
    out = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        y = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(max(0.0, 1 - y * y))
        out.append((math.cos(ga * i) * r, y, math.sin(ga * i) * r))
    return out


AO_RES = 256


def depth_map(tris, d, center, radius):
    """Carte de profondeur orthogonale vue depuis la direction d (le plus haut dot(p, d) par case)."""
    e1, e2 = _basis(d)
    R = AO_RES
    k = R / (2 * radius)
    cu, cv = dot(center, e1), dot(center, e2)
    zb = array("f", [-1e9]) * (R * R)
    for A, B, C in tris:
        pts = []
        for p in (A, B, C):
            pts.append(((dot(p, e1) - cu) * k + R / 2, (dot(p, e2) - cv) * k + R / 2, dot(p, d)))
        (x0, y0, d0), (x1, y1, d1), (x2, y2, d2) = pts
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        xa = max(0, int(min(x0, x1, x2))); xb = min(R - 1, int(max(x0, x1, x2)) + 1)
        ya = max(0, int(min(y0, y1, y2))); yb = min(R - 1, int(max(y0, y1, y2)) + 1)
        if abs(area) < 1e-9:
            continue
        inv = 1.0 / area
        for y in range(ya, yb + 1):
            py = y + 0.5
            for x in range(xa, xb + 1):
                px = x + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) * inv
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) * inv
                w2 = 1.0 - w0 - w1
                if w0 < -0.02 or w1 < -0.02 or w2 < -0.02:
                    continue
                dep = d0 * w0 + d1 * w1 + d2 * w2
                i = y * R + x
                if dep > zb[i]:
                    zb[i] = dep
    return zb, e1, e2, cu, cv, k


_AO = {}


def _ao_init(pts, nrms, sets, occl, center, radius, both):
    _AO.update(pts=pts, nrms=nrms, sets=sets, occl=occl, center=center, radius=radius, both=both)


def _ao_job(dirs):
    """Pour un lot de directions : somme (visible x poids) et somme des poids, par point."""
    pts, nrms, sets, both = _AO["pts"], _AO["nrms"], _AO["sets"], _AO["both"]
    n = len(sets)
    vw = array("d", [0.0]) * n
    ww = array("d", [0.0]) * n
    vw2 = array("d", [0.0]) * n
    ww2 = array("d", [0.0]) * n
    R = AO_RES
    for d in dirs:
        maps = [depth_map(t, d, _AO["center"], _AO["radius"]) for t in _AO["occl"]]
        sky = 0.55 + 0.45 * max(0.0, d[1])          # plus de lumière du ciel que du sol
        for i in range(n):
            nx, ny, nz = nrms[3 * i], nrms[3 * i + 1], nrms[3 * i + 2]
            c = nx * d[0] + ny * d[1] + nz * d[2]
            neg = c < 0
            if neg and not both[i]:
                continue
            ac = -c if neg else c
            if ac < 0.02:
                continue
            zb, e1, e2, cu, cv, k = maps[sets[i]]
            s = 1.0 if not neg else -1.0
            px = pts[3 * i] + nx * 0.03 * s
            py = pts[3 * i + 1] + ny * 0.03 * s
            pz = pts[3 * i + 2] + nz * 0.03 * s
            u = int((px * e1[0] + py * e1[1] + pz * e1[2] - cu) * k + R / 2)
            v = int((px * e2[0] + py * e2[1] + pz * e2[2] - cv) * k + R / 2)
            w = ac * sky
            vis = 1.0
            if 0 <= u < R and 0 <= v < R:
                dep = px * d[0] + py * d[1] + pz * d[2]
                bias = 0.025 + 0.6 / k * min(4.0, math.sqrt(max(0.0, 1 - ac * ac)) / ac)
                if zb[v * R + u] > dep + bias:
                    vis = 0.0
            if neg:
                vw2[i] += vis * w; ww2[i] += w
            else:
                vw[i] += vis * w; ww[i] += w
    return vw, ww, vw2, ww2


def ambient_occlusion(pool, pts, nrms, sets, both, occluders, ndirs=96):
    """Occlusion de chaque point (0 = dans le noir, 1 = à découvert). sets[i] = carte d'occultants à
    utiliser ; both[i] = surface mince (membrane) : moyenne des deux faces."""
    allp = [p for t in occluders for tri in t for p in tri]
    lo = [min(p[k] for p in allp) for k in range(3)]
    hi = [max(p[k] for p in allp) for k in range(3)]
    center = tuple((lo[k] + hi[k]) / 2 for k in range(3))
    radius = 0.5 * length(vsub(hi, lo)) * 1.02
    dirs = fib_dirs(ndirs)
    nj = 16
    batches = [dirs[i::nj] for i in range(nj)]
    n = len(sets)
    from multiprocessing import Pool
    with Pool(initializer=_ao_init, initargs=(pts, nrms, sets, occluders, center, radius, both)) as p2:
        res = p2.map(_ao_job, batches)
    out = array("f", [1.0]) * n
    for i in range(n):
        a = sum(r[0][i] for r in res); b = sum(r[1][i] for r in res)
        v = a / b if b > 0 else 1.0
        if both[i]:
            a2 = sum(r[2][i] for r in res); b2 = sum(r[3][i] for r in res)
            v = 0.5 * (v + (a2 / b2 if b2 > 0 else 1.0))
        out[i] = v
    return out


# ---------------------------------------------------------------- écriture PNG (RVB, filtres par ligne)
def png_bytes(w, h, data, ch=3):
    """PNG 8 bits gris (ch = 1, 0.7 : cartes cuites), RVB (ch = 3) ou RVBA (ch = 4) ; filtre choisi ligne par
    ligne (le plus petit écart), ce qui compresse bien mieux une image peinte que sans filtre."""
    raw = bytearray()
    stride = w * ch
    prev = bytes(stride)
    for y in range(h):
        line = bytes(data[y * stride:(y + 1) * stride])
        sub = bytes((line[i] - (line[i - ch] if i >= ch else 0)) & 255 for i in range(stride))
        up = bytes((a - b) & 255 for a, b in zip(line, prev))
        pae = bytearray(stride)
        for i in range(stride):
            a = line[i - ch] if i >= ch else 0
            b = prev[i]
            c = prev[i - ch] if i >= ch else 0
            pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
            pae[i] = (line[i] - (a if pa <= pb and pa <= pc else (b if pb <= pc else c))) & 255
        best = None
        for ft, out in ((0, line), (1, sub), (2, up), (4, pae)):
            score = sum(x if x < 128 else 256 - x for x in out)
            if best is None or score < best[0]:
                best = (score, ft, out)
        raw.append(best[1])
        raw += best[2]
        prev = line

    def chunk(t, c):
        return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, {1: 0, 3: 2, 4: 6}[ch], 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))


def _median_cut(hist, n):
    """hist {couleur RVBA: nombre} -> au plus n couleurs moyennes (coupe des boîtes les plus étendues)."""
    boxes = [sorted(hist.items())]
    while len(boxes) < n:
        best, score, axis = None, 0, 0
        for bi, box in enumerate(boxes):
            if len(box) < 2:
                continue
            rng = [max(c[i] for c, _ in box) - min(c[i] for c, _ in box) for i in range(4)]
            sc = max(rng) * math.sqrt(sum(m for _, m in box))
            if sc > score:
                score, best, axis = sc, bi, rng.index(max(rng))
        if best is None:
            break
        box = sorted(boxes.pop(best), key=lambda cm: (cm[0][axis], cm[0]))
        tot = sum(m for _, m in box)
        acc, cut = 0, 1
        for i, (_, m) in enumerate(box):
            acc += m
            if acc >= tot / 2:
                cut = max(1, min(len(box) - 1, i + 1))
                break
        boxes += [box[:cut], box[cut:]]
    return [tuple(int(round(sum(c[i] * m for c, m in box) / sum(m for _, m in box))) for i in range(4))
            for box in boxes]


def png_indexed_bytes(w, h, rgba, colors=256):
    """PNG en palette (256 couleurs, transparence par couleur : PLTE + tRNS, comme 813 textures du jeu) :
    3 fois plus léger qu'en RVBA pour les images 2D de secours du dragon."""
    hist = {}
    px = [tuple(rgba[i:i + 4]) for i in range(0, w * h * 4, 4)]
    for c in px:
        if c[3]:
            k = (c[0] & 0xFC, c[1] & 0xFC, c[2] & 0xFC, c[3] if c[3] == 255 else c[3] & 0xF0)
            hist[k] = hist.get(k, 0) + 1
    pal = [(0, 0, 0, 0)] + [c for c in _median_cut(hist, colors - 1) if c[3]] if hist else [(0, 0, 0, 0)]
    cache = {}
    idx = bytearray(w * h)
    for i, c in enumerate(px):
        if not c[3]:
            continue
        k = (c[0] >> 2, c[1] >> 2, c[2] >> 2, c[3] >> 3)
        j = cache.get(k)
        if j is None:
            bd = 1 << 30
            for q, p in enumerate(pal):
                d = (c[0] - p[0]) ** 2 + (c[1] - p[1]) ** 2 + (c[2] - p[2]) ** 2 + 2 * (c[3] - p[3]) ** 2
                if d < bd:
                    bd, j = d, q
            cache[k] = j
        idx[i] = j
    raw = b"".join(b"\x00" + bytes(idx[y * w:(y + 1) * w]) for y in range(h))

    def chunk(t, c):
        return struct.pack(">I", len(c)) + t + c + struct.pack(">I", zlib.crc32(t + c) & 0xFFFFFFFF)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 3, 0, 0, 0))
            + chunk(b"PLTE", bytes(v for p in pal for v in p[:3])) + chunk(b"tRNS", bytes(p[3] for p in pal))
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def write_png_rgb(path, w, h, rgb):
    with open(path, "wb") as f:
        f.write(png_bytes(w, h, rgb, 3))


# ---------------------------------------------------------------- couleurs (texture ; le jeu les montre x 0,4 à 0,78)
PALETTE_ROUILLE = {
    # peau : rouille et sang séché, ternis, un peu bruns ; dos plus sombre ; ventre ocre plus clair et plus chaud
    "peau": (186, 94, 62), "peau2": (162, 86, 64), "dos": (132, 64, 50), "ventre": (226, 174, 116),
    "ventre_creux": (164, 116, 80),
    # ailes : membranes plus sombres (plus claires au milieu des panneaux, comme vues par transparence), veines
    "membrane_sombre": (116, 52, 46), "membrane_claire": (178, 96, 74), "veine": (90, 38, 34),
    # os (cornes, griffes) : ivoire sale, sombre à la base
    "os_pointe": (238, 230, 206), "os_milieu": (210, 196, 166), "os_base": (150, 132, 104),
    "griffe_pointe": (216, 206, 180), "griffe_base": (86, 74, 62),
    "oeil": (232, 178, 70), "gueule": (110, 44, 40),
    "poussiere": (172, 154, 124), "usure": (206, 156, 116),
    # selle : cuir patiné, sangles sombres, acier terni et rouillé, tapis de laine bleu passé, galon ocre
    "cuir": (148, 90, 54), "cuir_clair": (166, 108, 66), "sangle": (98, 66, 44), "acier": (176, 174, 166),
    "rouille": (156, 92, 56), "tapis": (98, 110, 130), "galon": (196, 160, 94), "sombre": (52, 44, 38),
}


def palette_from(cols):
    """Palette de peinture à partir de couleurs de rôle (palettes d'origine du modèle) : même structure que
    PALETTE_ROUILLE, couleurs ternies."""
    def mute(c, k=0.8):
        l = 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
        return tuple(int(l + (x - l) * k) for x in c)
    pal = dict(PALETTE_ROUILLE)
    body = mute(cols["body"])
    pal.update(peau=body, peau2=tuple(int(x * 0.88) for x in body), dos=tuple(int(x * 0.68) for x in body),
               ventre=mute(cols["belly"]), ventre_creux=tuple(int(x * 0.7) for x in mute(cols["belly"])),
               membrane_sombre=tuple(int(x * 0.6) for x in mute(cols["membrane"])),
               membrane_claire=mute(cols["membrane"]), oeil=cols["eye"])
    return pal


# ---------------------------------------------------------------- ce qu'il faut savoir pour peindre
def wing_field(PB, faces, fids, is_bone, cell=0.02):
    """Distance (dans le plan de l'aile) à l'os le plus proche, sur une grille : sert aux membranes (plus
    épaisses et plus sombres près des os, veines parallèles aux doigts)."""
    pts = sorted(set(p for fi in fids for p in faces[fi]))
    n = len(pts)
    c = tuple(sum(PB[p][k] for p in pts) / n for k in range(3))
    C = [[sum((PB[p][i] - c[i]) * (PB[p][j] - c[j]) for p in pts) / n for j in range(3)] for i in range(3)]

    def power(M, v):
        for _ in range(60):
            w = (M[0][0] * v[0] + M[0][1] * v[1] + M[0][2] * v[2], M[1][0] * v[0] + M[1][1] * v[1] + M[1][2] * v[2],
                 M[2][0] * v[0] + M[2][1] * v[1] + M[2][2] * v[2])
            v = norm(w)
        return v
    e1 = power(C, (1.0, 0.3, 0.2))
    lam = dot(e1, (C[0][0] * e1[0] + C[0][1] * e1[1] + C[0][2] * e1[2], C[1][0] * e1[0] + C[1][1] * e1[1] + C[1][2] * e1[2],
                   C[2][0] * e1[0] + C[2][1] * e1[1] + C[2][2] * e1[2]))
    D = [[C[i][j] - lam * e1[i] * e1[j] for j in range(3)] for i in range(3)]
    e2 = power(D, (0.2, 1.0, 0.3))
    e2 = norm(vsub(e2, vmul(e1, dot(e1, e2))))
    uv = {p: (dot(vsub(PB[p], c), e1), dot(vsub(PB[p], c), e2)) for p in pts}
    u0 = min(q[0] for q in uv.values()) - 0.2; v0 = min(q[1] for q in uv.values()) - 0.2
    gw = int((max(q[0] for q in uv.values()) + 0.2 - u0) / cell) + 1
    gh = int((max(q[1] for q in uv.values()) + 0.2 - v0) / cell) + 1
    INF = 1e9
    near = [None] * (gw * gh)
    for fi in fids:
        if not is_bone[fi]:
            continue
        (x0, y0), (x1, y1), (x2, y2) = (((uv[p][0] - u0) / cell, (uv[p][1] - v0) / cell) for p in faces[fi])
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for y in range(max(0, int(min(y0, y1, y2))), min(gh - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(gw - 1, int(max(x0, x1, x2)) + 1) + 1):
                px, py = x + 0.5, y + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / area
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / area
                if w0 >= -0.3 and w1 >= -0.3 and 1 - w0 - w1 >= -0.3:
                    near[y * gw + x] = (x, y)
    # distance euclidienne (propagation du point source le plus proche, deux passes aller-retour)
    for _ in range(2):
        for rng, nbs in (((range(gh), range(gw)), ((-1, 0), (0, -1), (-1, -1), (1, -1))),
                         ((range(gh - 1, -1, -1), range(gw - 1, -1, -1)), ((1, 0), (0, 1), (1, 1), (-1, 1)))):
            for y in rng[0]:
                for x in rng[1]:
                    i = y * gw + x
                    b = near[i]
                    bd = (b[0] - x) ** 2 + (b[1] - y) ** 2 if b else INF
                    for dx, dy in nbs:
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < gw and 0 <= yy < gh:
                            q = near[yy * gw + xx]
                            if q:
                                dd = (q[0] - x) ** 2 + (q[1] - y) ** 2
                                if dd < bd:
                                    b, bd = q, dd
                    near[i] = b
    dist = array("f", [(math.sqrt((b[0] - (i % gw)) ** 2 + (b[1] - i // gw) ** 2) * cell if b else 9.0)
                       for i, b in enumerate(near)])
    return dict(c=c, e1=e1, e2=e2, u0=u0, v0=v0, gw=gw, gh=gh, cell=cell, dist=dist)


def field_at(F, p):
    q = vsub(p, F["c"])
    x = (dot(q, F["e1"]) - F["u0"]) / F["cell"] - 0.5
    y = (dot(q, F["e2"]) - F["v0"]) / F["cell"] - 0.5
    gw, gh = F["gw"], F["gh"]
    x = min(max(x, 0.0), gw - 1.001); y = min(max(y, 0.0), gh - 1.001)
    ix, iy = int(x), int(y)
    fx, fy = x - ix, y - iy
    d = F["dist"]
    i = iy * gw + ix
    a = d[i] + (d[i + 1] - d[i]) * fx
    b = d[i + gw] + (d[i + gw + 1] - d[i + gw]) * fx
    return a + (b - a) * fy


def edge_field(PB, faces, fids, F):
    """(Robes) Distance (dans le plan de l'aile, même grille que wing_field) au bord libre de l'aile : les
    cases couvertes par les faces de l'aile (membranes et os) sont « dedans », la distance est celle à la
    case « dehors » la plus proche. Sert à peindre une bande le long du bord de fuite des membranes."""
    gw, gh, cell = F["gw"], F["gh"], F["cell"]
    inside = bytearray(gw * gh)
    for fi in fids:
        (x0, y0), (x1, y1), (x2, y2) = (((dot(vsub(PB[p], F["c"]), F["e1"]) - F["u0"]) / cell,
                                         (dot(vsub(PB[p], F["c"]), F["e2"]) - F["v0"]) / cell) for p in faces[fi])
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for y in range(max(0, int(min(y0, y1, y2))), min(gh - 1, int(max(y0, y1, y2)) + 1) + 1):
            for x in range(max(0, int(min(x0, x1, x2))), min(gw - 1, int(max(x0, x1, x2)) + 1) + 1):
                px, py = x + 0.5, y + 0.5
                w0 = ((x1 - px) * (y2 - py) - (x2 - px) * (y1 - py)) / area
                w1 = ((x2 - px) * (y0 - py) - (x0 - px) * (y2 - py)) / area
                if w0 >= -0.05 and w1 >= -0.05 and 1 - w0 - w1 >= -0.05:
                    inside[y * gw + x] = 1
    near = [((i % gw), i // gw) if not inside[i] else None for i in range(gw * gh)]
    INF = 1e9
    for _ in range(2):
        for rng, nbs in (((range(gh), range(gw)), ((-1, 0), (0, -1), (-1, -1), (1, -1))),
                         ((range(gh - 1, -1, -1), range(gw - 1, -1, -1)), ((1, 0), (0, 1), (1, 1), (-1, 1)))):
            for y in rng[0]:
                for x in rng[1]:
                    i = y * gw + x
                    b = near[i]
                    bd = (b[0] - x) ** 2 + (b[1] - y) ** 2 if b else INF
                    for dx, dy in nbs:
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < gw and 0 <= yy < gh:
                            q = near[yy * gw + xx]
                            if q:
                                dd = (q[0] - x) ** 2 + (q[1] - y) ** 2
                                if dd < bd:
                                    b, bd = q, dd
                    near[i] = b
    return array("f", [(math.sqrt((b[0] - (i % gw)) ** 2 + (b[1] - i // gw) ** 2) * cell if b else 9.0)
                       for i, b in enumerate(near)])


def field_at_arr(F, d, p):
    """Comme field_at, sur un autre tableau de la même grille (ex. F['edge'])."""
    q = vsub(p, F["c"])
    x = (dot(q, F["e1"]) - F["u0"]) / F["cell"] - 0.5
    y = (dot(q, F["e2"]) - F["v0"]) / F["cell"] - 0.5
    gw, gh = F["gw"], F["gh"]
    x = min(max(x, 0.0), gw - 1.001); y = min(max(y, 0.0), gh - 1.001)
    ix, iy = int(x), int(y)
    fx, fy = x - ix, y - iy
    i = iy * gw + ix
    a = d[i] + (d[i + 1] - d[i]) * fx
    b = d[i + gw] + (d[i + gw + 1] - d[i + gw]) * fx
    return a + (b - a) * fy


SPINE = ["Tail.Tip", "Tail.004", "Tail.003", "Tail.002", "Tail.001", "Tail", "Body.002", "Body.003", "Head",
         "Head.001", "Head.002", "Head.Tip"]


def spine_coords(spine, p):
    """Point p -> (abscisse le long de l'échine depuis le bout de la queue, angle autour de l'échine :
    0 = dessus, ±pi = dessous)."""
    best = None
    s0 = 0.0
    for (a, b, L) in spine:
        ab = vsub(b, a)
        t = dot(vsub(p, a), ab) / (L * L) if L > 1e-9 else 0.0
        t = 0.0 if t < 0 else (1.0 if t > 1 else t)
        q = vadd(a, vmul(ab, t))
        dd = dot(vsub(p, q), vsub(p, q))
        if best is None or dd < best[0]:
            best = (dd, s0 + t * L, q, vmul(ab, 1 / L if L > 1e-9 else 1.0))
        s0 += L
    _, s, q, tg = best
    up = norm(vsub((0.0, 1.0, 0.0), vmul(tg, tg[1])))
    side = cross(tg, up)
    r = vsub(p, q)
    return s, math.atan2(dot(r, side), dot(r, up))


def paint_context(pt, palette):
    """Données de peinture par face de l'atlas : coins (position, normale), rôle, pièce, convexité, bout des
    cornes ; échine, champ de distance des ailes."""
    PB, dfaces, dslot, dpart = pt["PB"], pt["dfaces"], pt["dslot"], pt["dpart"]
    # convexité par sommet (positif = bosse : arête usée, plus claire)
    nbr = defaultdict(set)
    acc = defaultdict(lambda: [0.0, 0.0, 0.0])
    for f in dfaces:
        g = cross(vsub(PB[f[1]], PB[f[0]]), vsub(PB[f[2]], PB[f[0]]))
        for k in range(3):
            nbr[f[k]].update((f[(k + 1) % 3], f[(k + 2) % 3]))
            a = acc[f[k]]; a[0] += g[0]; a[1] += g[1]; a[2] += g[2]
    conv = {}
    for p, ns in nbr.items():
        m = tuple(sum(PB[q][k] for q in ns) / len(ns) for k in range(3))
        el = sum(length(vsub(PB[q], PB[p])) for q in ns) / len(ns)
        conv[p] = dot(norm(tuple(acc[p])), vsub(PB[p], m)) / (el or 1.0)
    # cornes et griffes : composantes connexes, racine (sommets partagés avec la peau), longueur
    tip = {}
    for kind in ("horn", "claw"):
        fids = [i for i, s in enumerate(dslot) if s == kind]
        parent = {}

        def find(x):
            while parent.setdefault(x, x) != x:
                parent[x] = parent[parent[x]]
                x = parent[x]
            return x
        for fi in fids:
            a, b, c = dfaces[fi]
            parent[find(b)] = find(a); parent[find(c)] = find(a)
        comps = defaultdict(list)
        for fi in fids:
            comps[find(dfaces[fi][0])].append(fi)
        other = set(p for i, f in enumerate(dfaces) if dslot[i] not in ("horn", "claw") for p in f)
        for fl in comps.values():
            ps = set(p for fi in fl for p in dfaces[fi])
            border = [p for p in ps if p in other]
            if border:
                root = tuple(sum(PB[p][k] for p in border) / len(border) for k in range(3))
            else:
                root = PB[min(ps, key=lambda p: length(vsub(PB[p], (0.0, 1.8, 0.0))))]
            L = max(length(vsub(PB[p], root)) for p in ps) or 1.0
            for fi in fl:
                tip[fi] = (root, L)
    jb = pt["joints_bind"]
    spine = []
    for a, b in zip(SPINE, SPINE[1:]):
        A, B = jb[a], jb[b]
        spine.append((A, B, length(vsub(B, A))))
    wfids = [fi for fi in pt["wing_bind"] if pt["canon"][fi]]
    field = wing_field(PB, dfaces, wfids, {fi: dslot[fi] in ("wingbone", "claw") for fi in wfids})
    if (palette or {}).get("motif", {}).get("membrane_bord"):    # (robes) bord libre des membranes
        field["edge"] = edge_field(PB, dfaces, wfids, field)
    wrist = jb["Body.002_L.007"] if jb["Body.002_L.007"][0] > 0 else jb["Body.002_R.007"]
    return dict(PB=PB, dfaces=dfaces, dnrm=pt["dnrm"], dslot=dslot, dpart=dpart, conv=conv, tip=tip, wrist=wrist,
                SPB=pt["SPB"], sfaces=pt["sfaces"], snrm=pt["snrm"], sslot=pt["sslot"], spine=spine,
                field=field, pal=palette, spine_len=sum(L for _, _, L in spine))


# ---------------------------------------------------------------- matières
def _ao_tint(col, ao):
    k = 0.45 + 0.55 * ao ** 1.2
    return (col[0] * k, col[1] * k * (0.93 + 0.07 * ao), col[2] * k * (0.88 + 0.12 * ao))


def _mute(col, k):
    l = 0.3 * col[0] + 0.59 * col[1] + 0.11 * col[2]
    return (l + (col[0] - l) * k, l + (col[1] - l) * k, l + (col[2] - l) * k)


SCALE_CELL = {"torso": 0.11, "tail": 0.095, "neck": 0.08, "head": 0.065, "leg": 0.075, "wingroot": 0.09,
              "wing": 0.065}


def paint_skin(C, p, n, ao, conv, part, slot):
    pal = C["pal"]
    x, y, z = p
    if part in ("torso", "neck", "tail", "head", "wingroot"):
        s, th = spine_coords(C["spine"], p)
        a = abs(th)
        dorsal = 1.0 - smoothstep(0.35, 1.15, a)
        belly = smoothstep(1.85, 2.55, a)
        if part == "head":
            belly *= 0.85
    else:
        s, th = 0.0, 0.0
        dorsal = smoothstep(0.35, 0.95, n[1]) * 0.6
        belly = 0.0
    cell = SCALE_CELL.get(part, 0.08) * (1.0 + 0.4 * dorsal)
    f1, f2, cid = worley(x / cell, y / cell, z / cell, 7)
    groove = 1.0 - smoothstep(0.03, 0.24, f2 - f1)
    dome = 1.0 - (f1 if f1 < 1.0 else 1.0)
    lf = fbm(x * 1.4, y * 1.4, z * 1.4, 3, 11)
    hue = fbm(x * 0.55 + 5.0, y * 0.55, z * 0.55, 2, 23)
    base = mix(pal["peau"], pal["peau2"], smoothstep(0.35, 0.7, hue))
    base = mix(base, pal["dos"], dorsal * 0.6)
    # taches sombres irrégulières sur le dos et les flancs (motif de reptile), très peu marquées
    M = pal.get("motif") or {}
    spine_part = part in ("torso", "neck", "tail", "wingroot")
    if spine_part:
        bl = smoothstep(0.56, 0.70, fbm(s * 2.2, th * 1.3, 0.5, 3, 37)) * (1.0 - belly)
        base = mix(base, scale(pal["dos"], 0.82), M.get("taches_dos", 0.45) * bl)
    if M:
        base = robe_base(C, M, base, p, n, s, th, part, dorsal, belly)
    v = 0.90 + 0.12 * dome - 0.24 * groove + (cid - 0.5) * 0.18 + (lf - 0.5) * 0.34
    col = scale(base, v)
    if belly > 0.0:
        q = s / 0.12 + 0.6 * (abs(th) - math.pi) ** 2
        dq = abs(q - round(q))
        pg = 1.0 - smoothstep(0.0, 0.11, dq)
        cb = scale(pal["ventre"], 0.9 + 0.16 * (1 - 2 * dq) + (lf - 0.5) * 0.25 + (fbm(x * 9, y * 9, z * 9, 2, 5) - 0.5) * 0.12)
        cb = mix(cb, pal["ventre_creux"], pg * 0.85)
        col = mix(col, cb, belly)
    if M:
        col = robe_overlay(C, M, col, p, n, s, th, part, dorsal, belly, dome, groove, cid, lf)
    # usure claire sur les arêtes saillantes
    wear = smoothstep(0.08, 0.40, conv) * smoothstep(0.3, 0.7, fbm(x * 6, y * 6, z * 6, 2, 17))
    col = mix(col, pal["usure"], 0.25 * wear)
    # poussière : vers le bas (pattes, pieds, dessous), et dans les creux
    low = 1.0 - smoothstep(0.7, 2.0, y)
    dm = (0.55 * low + 0.25 * groove * low + 0.08) * smoothstep(0.25, 0.75, fbm(x * 2.2, y * 2.2, z * 2.2, 3, 31))
    col = mix(col, pal["poussiere"], min(0.6, dm) * M.get("poussiere", 1.0))
    if slot == "mouth":
        col = mix(col, pal["gueule"], 0.8)
    return _ao_tint(_mute(col, M.get("terne", 0.88)), ao)


# ---------------------------------------------------------------- (robes) motifs supplémentaires
# Chaque robe est une palette (mêmes clés que PALETTE_ROUILLE) + un dictionnaire « motif » facultatif. Sans
# « motif », la peinture est exactement celle de l'outil d'origine (même texture, octet pour octet).
def _frac(x):
    return x - math.floor(x)


def _zone_flancs(th, belly):
    a = abs(th)
    return smoothstep(0.25, 0.85, a) * (1.0 - smoothstep(1.75, 2.25, a)) * (1.0 - belly)


def robe_base(C, M, base, p, n, s, th, part, dorsal, belly):
    """Couleur de fond avant le relief des écailles : contre-ombrage, dos plus sombre, bandes."""
    pal = C["pal"]
    x, y, z = p
    spine_part = part in ("torso", "neck", "tail", "wingroot", "head")
    a = abs(th)
    if "dos_plus" in M:                         # dos (et crête) plus sombre
        base = mix(base, pal["dos"], M["dos_plus"] * dorsal)
    if "contre_ombre" in M:                     # flancs bas plus clairs, vers le ventre
        if spine_part:
            g = smoothstep(0.55, 2.1, a) * (1.0 - belly)
        else:
            g = smoothstep(0.35, -0.7, n[1]) * (0.6 if part == "wing" else 1.0)
        base = mix(base, pal.get("flanc", pal["ventre"]), M["contre_ombre"] * g)
    B = M.get("bandes")
    if B and part in ("torso", "neck", "tail", "wingroot") or (B and B.get("tete") and part == "head"):
        u = s * B["freq"] + B.get("warp", 0.35) * (fbm(s * 1.7, th * 0.9, 0.3, 2, B.get("graine", 201)) - 0.5)
        d = abs(_frac(u) - 0.5)
        w = B["largeur"] * (1.0 + B.get("sablier", 0.0) * smoothstep(0.15, 1.35, a))
        fl = B.get("flou", 0.03)
        band = 1.0 - smoothstep(w - fl, w + fl, d)
        band *= 1.0 - smoothstep(B.get("ventre0", 1.55), B.get("ventre1", 2.2), a)
        if B.get("bord"):                       # liseré plus sombre au bord de la bande
            edge = (1.0 - smoothstep(0.0, fl * 2.2, abs(d - w))) * (1.0 - smoothstep(1.55, 2.2, a))
            base = mix(base, B["bord"], 0.55 * edge * B["force"])
        base = mix(base, B["couleur"], B["force"] * band)
    return base


def _pie_value(M, P, p, n, s, th, part, belly, dorsal, membrane=False):
    """Taches blanches (pie) : bruit lent déformé, seuil, plus de blanc au ventre, aux pattes, à la tête."""
    x, y, z = p
    k = P.get("echelle", 1.0)
    g = P.get("graine", 301)
    wx = fbm(x * 0.9 + 3.1, y * 0.9, z * 0.9, 2, g + 7) - 0.5
    wy = fbm(x * 0.9, y * 0.9 + 5.3, z * 0.9, 2, g + 9) - 0.5
    v = fbm((x + wx * P.get("warp", 0.6)) * k, (y + wy * P.get("warp", 0.6)) * k, z * k, 3, g)
    bias = P.get("ventre", 0.18) * belly - P.get("dos", 0.10) * dorsal
    if part == "leg":
        bias += P.get("pattes", 0.12) * smoothstep(1.2, 0.2, y)
    elif part == "head":
        bias += P.get("tete", 0.0)
    elif part == "tail":
        bias += P.get("queue", 0.0)
    if membrane:
        bias += P.get("membrane_biais", 0.0)
    elif "arriere" in P:                         # « couverture » : blanc sur l'arrière-train et la queue
        z0, z1 = P["arriere_z"]
        bias += P["arriere"] * smoothstep(z0, z1, z)
    e = P.get("bord", 0.035)
    return smoothstep(P["seuil"] - e, P["seuil"] + e, v + bias)


def _speckle(L, p, zone):
    """Mouchetures : cellules de Worley tirées au sort (densité), tache ronde au centre."""
    x, y, z = p
    c = L["cellule"]
    f1, f2, cid = worley(x / c + 11.0, y / c + 3.0, z / c + 7.0, L.get("graine", 401))
    if cid > L["densite"]:
        return 0.0
    r = L["rayon"] * (0.75 + 0.5 * _frac(cid * 7.13))
    return (1.0 - smoothstep(r * 0.65, r, f1)) * zone


def robe_overlay(C, M, col, p, n, s, th, part, dorsal, belly, dome, groove, cid, lf):
    """Ce qui se pose par-dessus les écailles et le ventre : marques, mouchetures, givre, reflets, pie."""
    pal = C["pal"]
    x, y, z = p
    a = abs(th)
    spine_part = part in ("torso", "neck", "tail", "wingroot")
    relief = 0.92 + 0.10 * dome - 0.20 * groove + (cid - 0.5) * 0.12 + (lf - 0.5) * 0.2
    for L in M.get("mouchetis", []):
        if (part == "wing" and not L.get("ailes")) or L.get("dans_pie"):
            continue
        if L.get("zone") == "dos":
            zone = (1.0 - smoothstep(0.6, 1.4, a)) if spine_part or part == "head" else smoothstep(0.2, 0.8, n[1])
        elif L.get("zone") == "flancs":
            zone = _zone_flancs(th, belly) if spine_part or part == "head" else 0.6 * (1.0 - belly)
        else:
            zone = 1.0 - belly * L.get("ventre_sans", 1.0)
        sp = _speckle(L, p, zone)
        if sp > 0:
            col = mix(col, scale(L["couleur"], relief), L.get("force", 0.8) * sp)
    K = M.get("marques")
    if K and (spine_part or (part == "head" and K.get("tete"))):
        best = 0.0
        for th0, ph, rs in ((K["th_flanc"], 0.0, K["rayon"]), (0.0, 0.5, K.get("rayon_dos", 0.0))):
            if rs <= 0:
                continue
            u = s * K["freq"] + ph + 0.25 * (fbm(s * 2.0, 0.4, 0.2, 2, 503) - 0.5)
            ds = (_frac(u) - 0.5) / rs
            dt = (a - th0) / (K.get("haut", 0.32))
            r = math.sqrt(ds * ds + dt * dt) * (0.85 + 0.3 * fbm(x * 6, y * 6, z * 6, 2, 505))
            best = max(best, 1.0 - smoothstep(0.75, 1.0, r))
        if part == "tail":
            best *= 1.0 - smoothstep(K.get("queue_fin", 0.6), K.get("queue_fin", 0.6) + 0.4, 1.0 - s / C.get("spine_len", 1.0))
        col = mix(col, scale(K["couleur"], relief), K["force"] * best)
    G = M.get("givre")
    if G:
        zone = (1.0 - smoothstep(0.7, 1.6, a)) if (spine_part or part == "head") else smoothstep(0.0, 0.8, n[1])
        g = smoothstep(G.get("seuil", 0.58), G.get("seuil", 0.58) + 0.12,
                       fbm(x * G["echelle"], y * G["echelle"], z * G["echelle"], 3, 601))
        col = mix(col, G["couleur"], G["force"] * g * zone * (1.0 - belly))
    R = M.get("reflet")
    if R:
        up = smoothstep(-0.3, 0.7, n[1])
        col = mix(col, R["couleur"], R["force"] * (dome ** 2) * up * (1.0 - belly) * (1.0 - groove))
    P = M.get("pie")
    if P and not (part == "wing" and not P.get("os_ailes", True)):     # os des ailes : blancs ou non
        w = _pie_value(M, P, p, n, s, th, part, belly, dorsal)
        if w > 0:
            wc = scale(P["couleur"], 0.96 + 0.08 * dome - 0.16 * groove + (lf - 0.5) * 0.12)
            if belly > 0.0:   # les plaques du ventre restent lisibles dans le blanc
                wc = mix(wc, scale(P["couleur"], 0.82), 0.5 * belly * (1.0 - smoothstep(0.0, 0.3, dome)))
            col = mix(col, wc, w)
            for L in M.get("mouchetis", []):     # taches sombres DANS le blanc (appaloosa)
                if L.get("dans_pie") and part != "wing":
                    sp = _speckle(L, p, w)
                    if sp > 0:
                        col = mix(col, scale(L["couleur"], relief), L.get("force", 0.8) * sp)
    return col


def paint_membrane(C, p, n, ao):
    pal = C["pal"]
    x, y, z = p
    db = field_at(C["field"], p)
    t = smoothstep(0.0, 0.32, db)
    base = mix(pal["membrane_sombre"], pal["membrane_claire"], 0.35 + 0.5 * t)
    base = scale(base, 0.88 + 0.22 * fbm(x * 2.5, y * 2.5, z * 2.5, 3, 41))
    # veines : rayons partant du poignet (comme une aile de chauve-souris), ondulés, plus nombreux vers le bord
    F = C["field"]
    q = vsub(p, C["wrist"])
    a1, a2 = dot(q, F["e1"]), dot(q, F["e2"])
    r = math.sqrt(a1 * a1 + a2 * a2)
    phi = math.atan2(a2, a1)
    line = 0.0
    for freq, amp, r0, seed in ((7.0, 0.55, 0.15, 51), (15.0, 0.35, 0.9, 53)):
        f = phi * freq + 1.1 * (fbm(r * 1.3, phi * 2.0, 0.7, 2, seed) - 0.5) + 0.25 * r
        dv = abs(f - round(f))
        w = 0.07 * (1.0 + 0.6 * smoothstep(0.0, 2.0, r)) / (1.0 + 0.5 * r)
        line = max(line, (1.0 - smoothstep(w * 0.4, w, dv)) * amp * smoothstep(r0, r0 + 0.5, r))
    line *= smoothstep(0.03, 0.12, db)
    M = pal.get("motif") or {}
    col = mix(base, pal["veine"], line * M.get("veines", 1.0))
    f1, f2, cid = worley(x / 0.05, y / 0.05, z / 0.05, 61)
    col = scale(col, 1.0 - 0.10 * (1.0 - smoothstep(0.02, 0.2, f2 - f1)) + (cid - 0.5) * 0.06)
    if M:
        Bd = M.get("membrane_bord")
        if Bd and "edge" in F:                  # bande le long du bord libre (bord de fuite)
            de = field_at_arr(F, F["edge"], p)
            w = Bd["largeur"]
            band = (1.0 - smoothstep(0.35 * w, w, de)) * smoothstep(0.015, 0.06, db)
            col = mix(col, Bd["couleur"], Bd["force"] * band)
        for L in M.get("mouchetis", []):
            if L.get("membranes"):
                sp = _speckle(L, p, 1.0)
                if sp > 0:
                    col = mix(col, L.get("couleur_membrane", L["couleur"]), L.get("force_membrane", 0.5) * sp)
        P = M.get("pie")
        if P and P.get("membrane", 0) > 0:
            w = _pie_value(M, P, p, n, 0.0, 0.0, "wing", 0.0, 0.0, membrane=True)
            if w > 0:
                col = mix(col, scale(P.get("couleur_membrane", P["couleur"]), 0.9 + 0.2 * t), P["membrane"] * w)
    # vieilles cicatrices claires, rares
    sc = smoothstep(0.80, 0.86, fbm(x * 3.1, y * 3.1, z * 3.1, 3, 71))
    col = mix(col, pal["usure"], 0.25 * sc)
    return _ao_tint(_mute(col, M.get("terne_membrane", 0.84)), 0.45 + 0.55 * ao)


def paint_bone(C, p, n, ao, fi, kind):
    pal = C["pal"]
    root, L = C["tip"].get(fi, ((0.0, 0.0, 0.0), 1.0))
    t = clamp01(length(vsub(p, root)) / L)
    x, y, z = p
    if kind == "horn":
        col = mix(pal["os_base"], pal["os_milieu"], smoothstep(0.0, 0.45, t))
        col = mix(col, pal["os_pointe"], smoothstep(0.45, 1.0, t))
    else:
        col = mix(pal["griffe_base"], pal["griffe_pointe"], smoothstep(0.15, 1.0, t))
    rings = 0.5 + 0.5 * math.sin(t * 38.0 + 3.0 * fbm(x * 4, y * 4, z * 4, 2, 81))
    col = scale(col, (0.9 + 0.1 * rings) * (0.84 + 0.28 * fbm(x * 14, y * 14, z * 14, 2, 83)))
    col = mix(col, pal["poussiere"], 0.2 * (1 - t) ** 2)
    return _ao_tint(_mute(col, 0.9), ao)


def paint_saddle(C, p, n, ao, slot):
    pal = C["pal"]
    x, y, z = p
    if slot in ("leather", "seat"):
        base = pal["cuir_clair"] if slot == "seat" else pal["cuir"]
        grain = fbm(x * 45, y * 45, z * 45, 3, 101)
        col = scale(base, 0.84 + 0.3 * grain + (fbm(x * 5, y * 5, z * 5, 2, 103) - 0.5) * 0.3)
        top = smoothstep(0.45, 0.95, n[1]) * smoothstep(0.35, 0.7, fbm(x * 7, y * 7, z * 7, 2, 105))
        col = mix(col, pal["cuir_clair"], 0.3 * top)
        r = fbm(x * 14, y * 30, z * 14, 3, 107)
        scratch = 1.0 - smoothstep(0.0, 0.025, abs(r - 0.5))
        col = mix(col, pal["usure"], 0.35 * scratch)
    elif slot == "strap":
        col = scale(pal["sangle"], 0.84 + 0.3 * fbm(x * 40, y * 40, z * 40, 3, 111))
        col = mix(col, pal["cuir_clair"], 0.25 * smoothstep(0.55, 0.9, n[1]))
    elif slot == "steel":
        col = scale(pal["acier"], 0.8 + 0.35 * fbm(x * 30, y * 30, z * 30, 3, 121))
        rust = smoothstep(0.5, 0.72, fbm(x * 11, y * 11, z * 11, 3, 123))
        col = mix(col, pal["rouille"], 0.75 * rust)
    elif slot == "blanket":
        w = 0.5 + 0.5 * math.sin(x * math.pi / 0.011) * math.sin(z * math.pi / 0.011)
        col = scale(pal["tapis"], (0.9 + 0.12 * w) * (0.84 + 0.3 * fbm(x * 9, y * 9, z * 9, 3, 131)))
        col = mix(col, pal["poussiere"], 0.3 * smoothstep(0.4, 0.8, fbm(x * 3, y * 3, z * 3, 2, 133)))
    elif slot == "trim":
        b = 0.5 + 0.5 * math.sin((x + z + y) * math.pi / 0.018)
        col = scale(pal["galon"], (0.82 + 0.22 * b) * (0.86 + 0.25 * fbm(x * 12, y * 12, z * 12, 2, 141)))
        col = mix(col, pal["poussiere"], 0.2)
    else:
        col = pal["sombre"]
    return _ao_tint(_mute(col, 0.85), ao)


_PC = {}


def _paint_init(ctx):
    _PC.update(ctx)


def _paint_job(job):
    """Un lot de pixels : (face globale, b0, b1, occlusion) -> octets RVB."""
    C = _PC
    nd = C["nd"]
    out = bytearray()
    for g, b0, b1, ao in zip(*job):
        b2 = 1.0 - b0 - b1
        if g < nd:
            fi = C["dmap"][g]
            f = C["dfaces"][fi]
            PB = C["PB"]
            p = tuple(PB[f[0]][k] * b0 + PB[f[1]][k] * b1 + PB[f[2]][k] * b2 for k in range(3))
            cn = C["dnrm"][fi]
            n = norm(tuple(cn[0][k] * b0 + cn[1][k] * b1 + cn[2][k] * b2 for k in range(3)))
            slot, part = C["dslot"][fi], C["dpart"][fi]
            if slot == "membrane":
                col = paint_membrane(C, p, n, ao)
            elif slot in ("horn", "claw"):
                col = paint_bone(C, p, n, ao, fi, slot)
            elif slot == "eye":
                col = _ao_tint(scale(C["pal"]["oeil"], 0.75 + 0.35 * fbm(p[0] * 25, p[1] * 25, p[2] * 25, 2, 91)), ao)
            else:
                cv = C["conv"]
                conv = cv.get(f[0], 0) * b0 + cv.get(f[1], 0) * b1 + cv.get(f[2], 0) * b2
                col = paint_skin(C, p, n, ao, conv, "wing" if slot == "wingbone" else part, slot)
        else:
            fi = g - nd
            f = C["sfaces"][fi]
            SPB = C["SPB"]
            p = tuple(SPB[f[0]][k] * b0 + SPB[f[1]][k] * b1 + SPB[f[2]][k] * b2 for k in range(3))
            cn = C["snrm"][fi]
            n = norm(tuple(cn[0][k] * b0 + cn[1][k] * b1 + cn[2][k] * b2 for k in range(3)))
            col = paint_saddle(C, p, n, ao, C["sslot"][fi])
        out += bytes(max(0, min(255, int(c + 0.5))) for c in col)
    return bytes(out)


def make_texture(pt, W, H, pad, palette=None, log=print, debug_ao=None):
    """Peint la texture du dragon. pt = Rig.paint. Renvoie les octets RVB (W x H).
    (Robes) Coupé en deux : prepare_texture (atlas + occlusion, le plus long, ne dépend pas des couleurs)
    puis paint_texture (couleurs) ; même résultat que l'outil d'origine."""
    return paint_texture(pt, prepare_texture(pt, W, H, pad, log, debug_ao), palette, log)


def prepare_texture(pt, W, H, pad, log=print, debug_ao=None, occlusion=True):
    """Atlas (pixel -> face, coordonnées barycentriques) et occlusion ambiante de chaque pixel peint.
    occlusion=False (dragon retravaillé, 0.7) : pas d'occlusion calculée ici (ao = 1 partout), elle est cuite par
    Blender et appliquée ensuite (make_dragon3d.baked_light, d'après la normale « ny » et « wing » de chaque pixel)."""
    import time
    t0 = time.time()
    dmap = [fi for fi in range(len(pt["dfaces"])) if pt["canon"][fi]]
    nd = len(dmap)
    tris_px = [pt["duv"][fi] for fi in dmap] + [pt["suv"][fi] for fi in range(len(pt["sfaces"]))]
    face, b0, b1, filled = raster_atlas(tris_px, W, H, pad)
    idx = [i for i in range(W * H) if face[i] >= 0]
    log(f"  atlas : {len(idx)} pixels peints sur {W * H} ({time.time() - t0:.1f} s)")
    # points et normales de chaque pixel (pose de liaison)
    pts = array("d"); nrms = array("d")
    sets = array("b"); both = array("b")
    for i in idx:
        g = face[i]; w0 = b0[i]; w1 = b1[i]; w2 = 1.0 - w0 - w1
        if g < nd:
            fi = dmap[g]; f = pt["dfaces"][fi]; Pp = pt["PB"]; cn = pt["dnrm"][fi]
            wing = pt["dpart"][fi] == "wing"
            sets.append(1 if wing else 0)
            both.append(1 if pt["dslot"][fi] == "membrane" else 0)
        else:
            fi = g - nd; f = pt["sfaces"][fi]; Pp = pt["SPB"]; cn = pt["snrm"][fi]
            sets.append(0); both.append(0)
        for k in range(3):
            pts.append(Pp[f[0]][k] * w0 + Pp[f[1]][k] * w1 + Pp[f[2]][k] * w2)
        n = norm(tuple(cn[0][k] * w0 + cn[1][k] * w1 + cn[2][k] * w2 for k in range(3)))
        nrms.extend(n)
    # occultants : sans les ailes pour le corps et la selle (leur position change à chaque image),
    # tout pour les ailes
    PB = pt["PB"]
    body = [tuple(PB[p] for p in f) for fi, f in enumerate(pt["dfaces"]) if pt["dpart"][fi] != "wing"]
    body += [tuple(pt["SPB"][p] for p in f) for f in pt["sfaces"]]
    allt = body + [tuple(PB[p] for p in f) for fi, f in enumerate(pt["dfaces"]) if pt["dpart"][fi] == "wing"]
    if occlusion:
        ao = ambient_occlusion(None, pts, nrms, sets, both, [body, allt])
        log(f"  occlusion ambiante ({time.time() - t0:.1f} s)")
    else:
        ao = [1.0] * len(idx)
    if debug_ao:
        g = bytearray([128]) * (W * H * 3)
        for k, i in enumerate(idx):
            g[i * 3:i * 3 + 3] = bytes((int(ao[k] * 255),) * 3)
        write_png_rgb(debug_ao, W, H, g)
        st = defaultdict(list)
        for k, i in enumerate(idx):
            gg = face[i]
            key = ("d", pt["dslot"][dmap[gg]], pt["dpart"][dmap[gg]]) if gg < nd else ("s", pt["sslot"][gg - nd])
            st[key].append(ao[k])
        for key in sorted(st):
            v = sorted(st[key])
            log(f"    ao {key}: n={len(v)} moy={sum(v) / len(v):.2f} p10={v[len(v) // 10]:.2f} p50={v[len(v) // 2]:.2f}")
    return dict(W=W, H=H, face=face, b0=b0, b1=b1, idx=idx, ao=ao, nd=nd, dmap=dmap, ny=nrms[1::3], wing=sets)


def paint_texture(pt, prep, palette=None, log=print):
    """Peint les pixels de l'atlas préparé avec une palette (et son motif)."""
    import time
    from multiprocessing import Pool
    t0 = time.time()
    W, H, face, b0, b1, idx, ao = (prep[k] for k in ("W", "H", "face", "b0", "b1", "idx", "ao"))
    nd, dmap = prep["nd"], prep["dmap"]
    C = paint_context(pt, palette or PALETTE_ROUILLE)
    ctx = dict(C, nd=nd, dmap=dmap)
    nj = 64
    jobs = []
    for j in range(nj):
        sl = idx[j::nj]
        jobs.append(([face[i] for i in sl], [b0[i] for i in sl], [b1[i] for i in sl],
                     [ao[k] for k in range(j, len(idx), nj)]))
    with Pool(initializer=_paint_init, initargs=(ctx,)) as pool:
        res = pool.map(_paint_job, jobs)
    rgb = bytearray(W * H * 3)
    for j, r in enumerate(res):
        for m, i in enumerate(idx[j::nj]):
            rgb[i * 3:i * 3 + 3] = r[m * 3:m * 3 + 3]
    # fond : couleur moyenne (compresse bien, sans effet au filtrage)
    if idx:
        avg = [sum(rgb[i * 3 + k] for i in idx[::7]) // len(idx[::7]) for k in range(3)]
        for i in range(W * H):
            if face[i] < 0:
                rgb[i * 3:i * 3 + 3] = bytes(avg)
    log(f"  peinture ({time.time() - t0:.1f} s)")
    return rgb
