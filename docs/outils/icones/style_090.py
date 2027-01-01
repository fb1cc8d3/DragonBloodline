"""Icones de la 0.9.0 de Dragon Bloodline, dans le style choisi (style C de la 0.4, « la marque du Creux ») :
objets en biais, palette rouille / suie / braise / os, contour charbon de 1 px, la petite flamme des familles sur
chaque objet. Trois versions du meme jeu d'icones pour que l'auteur choisisse :
  A - « comme le jeu »    : cadrage et proportions des icones vanilla equivalentes, petite flamme estampee ;
  B - « gros plan »       : objets plus grands, vus de plus haut, la matiere et le contenu d'abord, flamme gravee ;
  C - « objet de famille » : chaque objet porte un attribut de la famille (lien de cuir, toile nouee, cachet)
                             et la grande flamme FLAME7 en braise, comme les manuels.
Dessin par code, pixel par pixel ; n'importe que les modules du depot (docs/outils/icones, robes_def.py) sans les
modifier.
    python3 -I -B style_090.py <dossier_sortie> [--depot=<racine du depot>] [--planches]
ecrit <dossier>/A, B, C (8 icones chacune) et, avec --planches, planche_A/B/C.png et comparaison.png.
Version B choisie par l'auteur le 01/01/2027 (ecailles et objets) : ses 8 icones sont dans media/textures du mod (0.10.40).
"""
import sys, os, math

ARGS = [a for a in sys.argv[1:] if not a.startswith('--')]
OPTS = dict(a[2:].split('=', 1) if '=' in a else (a[2:], '1') for a in sys.argv[1:] if a.startswith('--'))
# racine du depot : trois dossiers au-dessus de ce script (docs/outils/icones) ; jamais un chemin de la machine
DEPOT = OPTS.get('depot', os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))))
sys.path.insert(0, DEPOT)
sys.path.insert(0, os.path.join(DEPOT, 'docs', 'outils', 'icones'))
sys.dont_write_bytecode = True
_argv = sys.argv; sys.argv = [sys.argv[0]]          # style_c lit sys.argv[1] a l'import : on le cache
from pixlib import Img, Canvas, C, mix, hsh, N4
from style_c import CHAR, SOOT, SOOT2, RUST, RUST_D, RUST_L, EMB, EMB_L, EMB_D, BONE, BONE2, BONE3, FLAME5, FLAME7
import robes_def
sys.argv = _argv

OUT = ARGS[0] if ARGS else '.'

# ------------------------------------------------------------------ outils de dessin
LIGHT = (-0.52, -0.62, 0.59)                         # vers la lumiere : en haut a gauche, un peu de face
_ln = math.sqrt(sum(c * c for c in LIGHT)); LIGHT = tuple(c / _ln for c in LIGHT)
BAYER = ((0.125, 0.625), (0.875, 0.375))


def clamp(t, a=0.0, b=1.0):
    return a if t < a else b if t > b else t


def pick(ramp, t, x, y, band=0.45):
    """ton de ramp (sombre -> clair) pour t (0..1) ; tramage 2x2 (damier, comme le jeu) seulement pres des
    transitions entre deux tons (largeur band)."""
    n = len(ramp)
    f = clamp(t) * (n - 1)
    i = int(f)
    if i >= n - 1: return ramp[-1]
    g = (f - i - (0.5 - band / 2)) / band
    return ramp[i + 1] if g > BAYER[y & 1][x & 1] else ramp[i]


def vnoise(x, y, s, seed):
    """bruit de valeur lisse (echelle s pixels), 0..1"""
    gx, gy = x / s, y / s
    x0, y0 = int(math.floor(gx)), int(math.floor(gy))
    fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = hsh(x0, y0, seed), hsh(x0 + 1, y0, seed)
    c, d = hsh(x0, y0 + 1, seed), hsh(x0 + 1, y0 + 1, seed)
    return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy


def stamp_flame(im, rows, x, y, o, i, where=None):
    im.stamp(rows, x, y, {'o': o, 'i': i}, where=where)


def finish(im):
    """contour charbon de 1 px (voisinage 4), comme les icones du style C"""
    im.outline(CHAR)
    return im


def ellipse_in(X, Y, cx, cy, rx, ry):
    return ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 <= 1.0


# ------------------------------------------------------------------ palettes
# argile cuite a la fumee (poterie du Creux), terre cuite rouille, os, saindoux, consoude, camomille, fumee
SMOKED = [C('#2e2420'), C('#43342c'), C('#5a4538'), C('#735646'), C('#8d6a52')]
TERRA = [C('#48271d'), C('#633526'), C('#7e4732'), C('#975c45'), C('#ad7a60')]
BUFF = [C('#5e4a36'), C('#7c644a'), C('#9a805e'), C('#b49a74'), C('#cbb48c')]
BONEW = [C('#6e5a40'), C('#9e835c'), C('#bca47c'), C('#cdb993'), C('#ddcfae')]
CLAY = [C('#4f463c'), C('#6b6052'), C('#857967'), C('#9e927c'), C('#b4a990')]       # argile crue gris-ocre
LARD = [C('#8e8774'), C('#b3ab92'), C('#c9c1a8'), C('#d8d1ba'), C('#e2dcc8')]
LEAF = [C('#33402a'), C('#4a5a36'), C('#627345'), C('#7d8b55'), C('#97a26a')]       # consoude, sourde
LEAF_DRY = [C('#4a4630'), C('#6a6440'), C('#857c4e')]
CHAMO = dict(heart=C('#b08a3a'), heart_d=C('#86692e'), petal=C('#d4ccb2'), petal_d=C('#aaa088'), stem=C('#6f6a44'))
SMOKE = [C('#6c6762'), C('#8a847c'), C('#a8a198'), C('#c0b9ad')]
COAL = [C('#2a2422'), C('#3c3431'), C('#544a45')]
LEATHER = [C('#3e2618'), C('#5c3a24'), C('#7a5032'), C('#946642')]
CLOTH = [C('#5c5446'), C('#7a705c'), C('#968b74'), C('#b0a58c')]                   # toile de lin ecrue, sale
TWINE = [C('#7a6038'), C('#b39a6a')]


def robe_ramps(letter):
    """5 tons (sombre -> clair) + accent + couleurs de la flamme, tires de robes_def.palette (valeurs de texture
    un peu assombries : en jeu, le modele est vu x 0,4 a x 0,775)."""
    rid = dict((l, r) for l, r, _ in robes_def.ROBES_JEU)[letter]
    p = robes_def.palette(rid)
    k = lambda c, f: tuple(int(round(v * f)) for v in c)
    if letter == 'R':
        ramp = [k(p['veine'], 0.82), k(p['dos'], 0.85), k(p['peau2'], 0.86), k(p['peau'], 0.84), k(p['usure'], 0.88)]
        acc = k(p['ventre'], 0.88)
        fl = (C('#3a1a12'), EMB)
    elif letter == 'N':
        ramp = [k(p['dos'], 0.80), k(p['dos'], 1.0), k(p['peau'], 0.92), k(p['peau'], 1.15), k(p['usure'], 0.90)]
        acc = k(p['motif']['marques']['couleur'], 1.05)
        fl = (EMB_D, EMB)
    elif letter == 'G':
        bl = lambda c, f: (int(c[0] * f) - 4, int(c[1] * f), int(c[2] * f) + 6)      # ardoise un peu bleutee
        ramp = [bl(p['dos'], 0.82), bl(p['dos'], 1.05), bl(p['peau'], 1.0), bl(p['flanc'], 0.88), bl(p['usure'], 1.05)]
        acc = k(p['ventre'], 0.93)
        fl = (RUST_D, EMB)
    else:  # P : fond gris-brun sombre, taches calcaire
        ramp = [k(p['dos'], 0.55), k(p['dos'], 0.72), k(p['dos'], 0.9), k(p['peau'], 0.9), k(p['usure'], 0.75)]
        acc = k(p['motif']['pie']['couleur'], 0.93)
        fl = (EMB_D, EMB)
    chalk = [k(robes_def.PIE_BLANC, 0.66), k(robes_def.PIE_BLANC, 0.8), k(robes_def.PIE_BLANC, 0.9),
             k(robes_def.PIE_BLANC, 0.95)]
    spot = k(p['motif']['mouchetis'][0]['couleur'], 1.0) if letter == 'P' else None
    return dict(ramp=ramp, acc=acc, flame=fl, chalk=chalk, spot=spot)


# ================================================================== ECAILLE DE MUE
class ScaleGeom:
    """ecaille dans un repere local : u = 0 (base, attache) -> 1 (pointe), v = ecart a l'axe (px)."""
    def __init__(self, O, ang_deg, length, wmax, kind, curve=0.0):
        self.O, self.L, self.w, self.kind, self.curve = O, length, wmax, kind, curve
        a = math.radians(ang_deg)
        self.a = (math.cos(a), -math.sin(a))          # axe (y vers le bas a l'ecran)
        self.p = (math.sin(a), math.cos(a))           # perpendiculaire (vers le bas-droite pour un axe montant)
        self.ub = min(0.45, wmax / length)

    def uv(self, X, Y):
        dx, dy = X - self.O[0], Y - self.O[1]
        u = (dx * self.a[0] + dy * self.a[1]) / self.L
        v = dx * self.p[0] + dy * self.p[1]
        v -= self.curve * self.L * (u - 0.45) ** 2       # ecaille un peu arquee
        return u, v

    def px(self, u, v):
        v = v + self.curve * self.L * (u - 0.45) ** 2
        return (self.O[0] + u * self.L * self.a[0] + v * self.p[0], self.O[1] + u * self.L * self.a[1] + v * self.p[1])

    def hw(self, u):
        if u < 0 or u > 1: return -1.0
        w, ub = self.w, self.ub
        if self.kind == 'goutte':      # base ronde, pointe aigue (A, B)
            if u < ub: return w * math.sqrt(max(0.0, 1 - ((ub - u) / ub) ** 2))
            return w * ((1 - u) / (1 - ub)) ** 0.85
        if self.kind == 'large':       # large ecusson : base arrondie large, pointe courte (C)
            ub = 0.42
            if u < ub: return w * math.sqrt(max(0.0, 1 - ((ub - u) / ub) ** 2)) ** 0.8
            return w * ((1 - u) / (1 - ub)) ** 0.62
        return -1.0

    def inside(self, X, Y):
        u, v = self.uv(X, Y)
        h = self.hw(u)
        return h > 0 and abs(v) <= h

    def u_edge(self, v):
        """u du bord de la base pour un ecart v (pour les bourrelets paralleles a la base)"""
        lo, hi = 0.0, 0.6
        if self.hw(0.0005) >= abs(v): return 0.0
        for _ in range(24):
            m = (lo + hi) / 2
            if self.hw(m) >= abs(v): hi = m
            else: lo = m
        return hi

    def vn(self, X, Y):
        u, v = self.uv(X, Y)
        h = self.hw(u)
        return u, v, (v / h if h > 0 else 9.0)


def ring_dist(core):
    """distance (en anneaux de pixels, voisinage 4) de chaque pixel au bord de la forme : 1 = pixel du bord"""
    from collections import deque
    d = {}; dq = deque()
    for (x, y) in core:
        if any((x + dx, y + dy) not in core for dx, dy in N4):
            d[(x, y)] = 1; dq.append((x, y))
    while dq:
        x, y = dq.popleft()
        for dx, dy in N4:
            q = (x + dx, y + dy)
            if q in core and q not in d:
                d[q] = d[(x, y)] + 1; dq.append(q)
    return d


def draw_scale(geom, letter, flame_uv, flame_big=False, thick=1, ridges=(0.10, 0.20), keel_u=(0.12, 0.94),
               seed=1, glint_uv=None, root=0.07, speck=0.07, groove=3, groove_u=0.2, covered=0.0):
    """ecaille a pans nets (comme les plats des manuels) : pan tourne vers la lumiere (haut-gauche) eclaire et
    l'autre a l'ombre de part et d'autre d'une carene claire, bourrelet du bord (rainure a groove pixels du bord),
    racine plus pale, bourrelets de croissance paralleles a la base, partie recouverte pale (covered, B), arete
    usee, epaisseur de corne sous le bord bas-droite, un reflet de 2 px, la flamme des familles."""
    im = Img(32, 32)
    R = robe_ramps(letter)
    ramp, chalk = R['ramp'], R['chalk']
    core = set((x, y) for y in range(32) for x in range(32) if geom.inside(x + .5, y + .5))
    for (x, y) in core:                                          # epaisseur (tranche de la plaque)
        for k in range(1, thick + 1):
            for q in ((x + 1, y + k), (x, y + k)):
                if q not in core: im.set(q[0], q[1], ramp[0])
    root_l, root_d = mix(ramp[3], BONE3, 0.45), mix(ramp[1], BONE3, 0.35)
    dist = ring_dist(core)
    lit_sign = -1.0 if (geom.p[0] + geom.p[1]) > 0 else 1.0     # le pan tourne vers le haut-gauche est eclaire
    pale = [mix(ramp[min(4, k + 1)], BONE3, 0.22) for k in range(5)]   # plus clair, meme teinte que la robe
    tone_map = {}
    if letter == 'P':                                            # ~40 % de taches calcaire, quelle que soit la forme
        vals = sorted(vnoise(x, y, 3.4, seed + 7) + geom.uv(x + .5, y + .5)[0] * 0.22 for (x, y) in core)
        chalk_th = vals[int(len(vals) * 0.60)]
    for (x, y) in core:
        X, Y = x + .5, y + .5
        u, v, vn = geom.vn(X, Y)
        lit = v * lit_sign > 0
        va = v * -lit_sign                                       # ecart signe : < 0 du cote eclaire
        d_out = dist[(x, y)]
        i = 3 if lit else 1
        if keel_u[0] < u < keel_u[1] and d_out > groove:
            if lit and va > -1.15: i = 4                         # arete de la carene
            elif not lit and va < 0.9: i = 2                     # reflet sous la carene
        if groove and u > groove_u:                              # bourrelet du bord : rainure puis bord releve
            if d_out == groove: i = 1 if lit else 0
            elif d_out < groove: i = 4 if lit else 2
        ue = geom.u_edge(v)
        for d in ridges:                                         # bourrelets de croissance
            dd = (u - ue - d) * geom.L
            if -0.5 <= dd < 0.5 and abs(vn) < 0.97: i = 1 if lit else 0
            elif 0.5 <= dd < 1.5 and abs(vn) < 0.97: i = 4 if lit else 2
        if hsh(x, y, seed + 2) < speck: i = max(0, min(4, i + (1 if hsh(x, y, seed + 3) < 0.4 else -1)))
        c = ramp[i]
        if covered:                                              # partie recouverte par l'ecaille voisine : pale
            ub_ = covered * (1 - 0.5 * min(1.0, vn * vn))
            dd = (u - ue - ub_) * geom.L
            if dd < -0.5:
                c = pale[i]
                tone_map[(x, y)] = 'pale'
            elif dd < 0.6 and abs(vn) < 0.96:
                c = ramp[0]                                      # marche entre partie couverte et partie exposee
                tone_map[(x, y)] = 'step'
        if (u - ue) * geom.L < root * geom.L and i not in (0,):  # racine pale
            c = root_l if lit else root_d
        tm = tone_map.get((x, y))
        if tm == 'step' or (tm == 'pale' and letter != 'P'):    # la pie garde ses taches sur la partie recouverte
            im.set(x, y, c); continue
        if letter == 'P':                                        # couverture tachetee : taches calcaire vers la pointe
            pv = vnoise(x, y, 3.4, seed + 7) + u * 0.22
            if pv > chalk_th:
                c = chalk[{0: 0, 1: 1, 2: 1, 3: 2, 4: 3}[i]]
                if hsh(x, y, seed + 11) < 0.04 and abs(vn) < 0.8 and i != 4: c = R['spot']
        if letter == 'N' and 0.26 < u < 0.86 and 0.40 < abs(vn) < 0.80 and i in (1, 3):   # marques de braise eteinte
            if vnoise(x, y, 1.4, seed + 5) > 0.58: c = R['acc'] if lit else mix(R['acc'], ramp[1], 0.35)
        im.set(x, y, c)
    for (x, y) in core:                                          # arete usee / bord a l'ombre
        if (x - 1, y) not in core or (x, y - 1) not in core:
            q = im.get(x, y)
            for rp in (ramp, chalk, pale):
                if q in rp and hsh(x, y, seed + 9) < 0.85: im.set(x, y, rp[min(len(rp) - 1, rp.index(q) + 1)]); break
        elif (x + 1, y) not in core or (x, y + 1) not in core:
            q = im.get(x, y)
            for rp in (ramp, chalk, pale):
                if q in rp: im.set(x, y, rp[max(0, rp.index(q) - 1)]); break
    if glint_uv:
        gx, gy = geom.px(*glint_uv)
        top = mix(chalk[-1] if letter == 'P' else ramp[-1], BONE, 0.5)
        for q in ((int(gx), int(gy)), (int(gx) + 1, int(gy) - 1)):
            if q in core: im.set(q[0], q[1], top)
    fx, fy = geom.px(*flame_uv)
    rows = FLAME7 if flame_big else FLAME5
    o, i = R['flame']
    stamp_flame(im, rows, int(round(fx)) - len(rows[0]) // 2, int(round(fy)) - len(rows) // 2, o, i,
                where=lambda x, y, q: (x, y) in core)
    return finish(im)


def ecaille(ver, letter):
    if ver == 'A':     # goutte en biais, comme un objet pose : base ronde en bas a gauche, pointe en haut a droite
        g = ScaleGeom((8.5, 22.5), 40, 26.5, 8.0, 'goutte')
        return draw_scale(g, letter, flame_uv=(0.30, 3.2), seed=3, glint_uv=(0.60, -2.8))
    if ver == 'B':     # gros plan : grande ecaille, base pale (la partie que recouvrait l'ecaille voisine), corne epaisse
        g = ScaleGeom((7.0, 24.5), 42, 28.5, 9.4, 'goutte', curve=0.05)
        return draw_scale(g, letter, flame_uv=(0.47, 3.3), thick=2, ridges=(0.07,), seed=5, covered=0.30,
                          glint_uv=(0.70, -2.8), keel_u=(0.36, 0.95), root=0.0, groove_u=0.33)
    # C : large ecusson pointe en bas, comme le cadre des moodles « Ecailles » du mod, grande flamme au milieu
    g = ScaleGeom((11.0, 4.0), -62, 24.5, 10.6, 'large')
    return draw_scale(g, letter, flame_uv=(0.47, 0.0), flame_big=True, ridges=(0.07,), seed=7,
                      keel_u=(0.70, 0.96), glint_uv=(0.30, 5.0), root=0.04)


# ================================================================== SIFFLET DU CREUX
class Tube:
    def __init__(self, M, ang_deg, length, r):
        self.M, self.L, self.r = M, length, r
        a = math.radians(ang_deg)
        self.a = (math.cos(a), -math.sin(a)); self.p = (math.sin(a), math.cos(a))

    def uv(self, X, Y):
        dx, dy = X - self.M[0], Y - self.M[1]
        return (dx * self.a[0] + dy * self.a[1]) / self.L, dx * self.p[0] + dy * self.p[1]

    def px(self, u, v):
        return (self.M[0] + u * self.L * self.a[0] + v * self.p[0], self.M[1] + u * self.L * self.a[1] + v * self.p[1])


def sifflet(ver):
    """sifflet d'os : tube epais pose en biais, bout de bec vu de face (en bas a gauche) avec sa fente, fenetre,
    deux trous de jeu, quatre encoches (une par generation) et la flamme brulee dans l'os."""
    im = Img(32, 32)
    if ver == 'A':
        T = Tube((6.5, 23.5), 36, 22.5, 4.2); knob = 0.0; win_u = 0.10; holes = (0.30, 0.42); fl_u = 0.565
        notch = (0.71, 0.97)
    elif ver == 'B':
        T = Tube((7.0, 24.5), 42, 22.5, 4.4); knob = 1.9; win_u = 0.08; holes = (0.25, 0.37); fl_u = 0.865
        notch = (0.47, 0.74)
    else:
        T = Tube((6.5, 17.0), 24, 20.0, 3.7); knob = 0.0; win_u = 0.10; holes = (0.30, 0.43); fl_u = 0.585
        notch = (0.71, 0.99)
    r0 = T.r
    ramp = BONEW

    def radius(u):
        r = r0 * (1.0 - 0.06 * u)                       # l'os s'affine un peu vers le bout
        r += 0.55 * clamp((0.12 - u) / 0.12) + (0.45 * clamp((u - 0.88) / 0.12) if not knob else 0.0)   # bouts evases
        if knob and u > 0.74:                            # tete d'os (articulation) au bout : B
            r += knob * math.sin(math.pi * clamp((u - 0.74) / 0.30)) ** 0.6
        return r
    cap_a = 1.9                                          # demi-axe de l'ellipse du bout (le long de l'axe)

    def part(X, Y):
        u, v = T.uv(X, Y)
        uu = u * T.L
        if uu < 0:                                       # face du bec (ellipse) vue de trois quarts
            if (uu / cap_a) ** 2 + (v / radius(0)) ** 2 <= 1: return 'face', u, v
            return None, u, v
        if u > 1:                                        # bout arrondi
            if ((uu - T.L) / (radius(1) * 0.8)) ** 2 + (v / radius(1)) ** 2 <= 1: return 'tube', u, v
            return None, u, v
        if abs(v) <= radius(u): return 'tube', u, v
        return None, u, v
    cs = set()
    for y in range(32):
        for x in range(32):
            k, u, v = part(x + .5, y + .5)
            if k is None: continue
            cs.add((x, y))
            if k == 'face':                              # anneau d'os et fente sombre du bec
                rr = ((u * T.L) / cap_a) ** 2 + (v / radius(0)) ** 2
                if rr < 0.45 and abs(v) < radius(0) * 0.55: c = CHAR if abs(v) < 0.8 else SOOT    # fente
                else: c = ramp[2] if v < -0.5 else ramp[1]
                im.set(x, y, c); continue
            r = radius(clamp(u, 0, 1))
            vn = clamp(v / r, -1, 1)
            # cylindre : bande claire au tiers haut (cote lumiere), sombre en bas
            if vn < -0.78: i = 3
            elif vn < -0.30: i = 4
            elif vn < 0.22: i = 3
            elif vn < 0.62: i = 2
            else: i = 1
            if hsh(x, y, 4) < 0.06: i = max(0, i - 1)    # piqures de l'os
            if vnoise(x, y, 2.4, 23) > 0.66 and 1 < i <= 4: i -= 1  # patine brune de l'os
            im.set(x, y, ramp[i])
    # fenetre du bec (entaille sur le dessus) : sombre, bord clair cote bouche
    for (x, y) in list(cs):
        k, u, v = part(x + .5, y + .5)
        if k == 'tube' and win_u < u < win_u + 2.6 / T.L and -radius(u) * 0.7 < v < radius(u) * 0.15:
            im.set(x, y, CHAR if v < -radius(u) * 0.3 else SOOT)
    # deux trous de jeu
    for hu in holes:
        hx, hy = T.px(hu, -0.7)
        im.stamp(["ab", "bb"], int(round(hx)) - 1, int(round(hy)) - 1, {'a': CHAR, 'b': SOOT},
                 where=lambda x, y, q: (x, y) in cs)
    # encoches : une par generation (quatre), entailles sur l'arete du dessus
    for g in range(4):
        uu = notch[0] + (notch[1] - notch[0]) * g / 3
        px_, py_ = T.px(uu, -radius(uu) + 0.35)
        q = (int(px_), int(py_))
        if q in cs:
            im.set(q[0], q[1], None); cs.discard(q)      # l'entaille mord dans la silhouette
        for vv, c in ((-radius(uu) + 1.3, SOOT), (-radius(uu) + 2.2, ramp[1])):
            px_, py_ = T.px(uu, vv)
            if (int(px_), int(py_)) in cs: im.set(int(px_), int(py_), c)
    return im, T, cs, fl_u


def sifflet_final(ver):
    im, T, cs, fl_u = sifflet(ver)
    inside = lambda x, y, q: (x, y) in cs
    if ver == 'A':                                     # flamme brulee dans l'os
        fx, fy = T.px(fl_u, 0.6)
        stamp_flame(im, FLAME5, int(fx) - 2, int(fy) - 3, RUST_D, EMB, where=inside)
    elif ver == 'B':                                   # flamme gravee dans la tete de l'os
        fx, fy = T.px(fl_u, 0.5)
        stamp_flame(im, FLAME5, int(fx) - 2, int(fy) - 3, SOOT2, EMB_D, where=inside)
    else:
        fx, fy = T.px(fl_u, 0.5)
        stamp_flame(im, FLAME5, int(fx) - 2, int(fy) - 3, RUST_D, EMB, where=inside)
        # lien de cuir passe dans le bout, qui pend en boucle sous le sifflet, noeud et perle d'argile a la flamme
        ex, ey = T.px(0.97, 0.0)
        pts = []
        for k in range(48):
            a = k / 47
            pts.append((ex + 2.0 - 7.5 * a + 2.2 * math.sin(a * math.pi), ey + 2.0 + 9.5 * math.sin(a * math.pi * 0.62)))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            im.line(x0, y0, x1, y1, LEATHER[2], where=lambda x, y, q: q is None or q in LEATHER)
        bx, by = int(pts[-1][0]), int(pts[-1][1])
        im.stamp([".ttt.", "ttttt", "ttttt", "ttttt", ".ttt."], bx - 2, by - 1, {'t': TERRA[2]})
        im.stamp([".o.", ".oo", "oio"], bx - 1, by, {'o': CHAR, 'i': EMB})
        im.set(bx - 2, by, TERRA[3]); im.set(bx - 1, by - 1, TERRA[4])
    return finish(im)


# ================================================================== RECIPIENTS (bol, jarre, coupelle)
class Bowl:
    """bol vu de 3/4 par-dessus : levre = anneau entre l'ellipse exterieure (cx, cy, rx, ry) et l'ellipse de
    l'ouverture ; panse jusqu'a cy + depth ; pied de demi-largeur foot."""
    def __init__(self, cx, cy, rx, ry, depth, foot, lip=1.4, drop=1.3, belly=1.0):
        self.cx, self.cy, self.rx, self.ry, self.depth, self.foot = cx, cy, rx, ry, depth, foot
        self.lip, self.drop, self.belly = lip, drop, belly

    def hw(self, Y):
        t = (Y - self.cy) / self.depth
        if t < 0 or t > 1: return -1
        return self.foot + (self.rx - self.foot) * (1 - t ** (2.0 / self.belly)) ** 0.5

    def outer(self, X, Y):
        return ellipse_in(X, Y, self.cx, self.cy, self.rx, self.ry)

    def mouth(self, X, Y):
        return ellipse_in(X, Y, self.cx, self.cy - 0.1, self.rx - self.lip, self.ry - self.lip * 0.62)

    def surf(self, X, Y):
        """surface du contenu (un peu plus bas que la levre)"""
        return ellipse_in(X, Y + self.drop, self.cx, self.cy - 0.1, self.rx - self.lip - 0.2,
                          self.ry - self.lip * 0.62 - 0.1)

    def region(self, X, Y):
        if self.mouth(X, Y): return 'surf' if self.surf(X, Y) else 'wall'
        if self.outer(X, Y): return 'lip'
        h = self.hw(Y)
        if h > 0 and abs(X - self.cx) <= h: return 'body'
        return None


def draw_bowl(im, B, ramp, seed, contents=None):
    reg = {}
    for y in range(32):
        for x in range(32):
            r = B.region(x + .5, y + .5)
            if r: reg[(x, y)] = r
    for (x, y), r in reg.items():
        X, Y = x + .5, y + .5
        n = (vnoise(x, y, 2.5, seed) - 0.5) * 0.16
        if r == 'body':
            h = max(0.6, B.hw(Y))
            xn = clamp((X - B.cx) / h, -1, 1); yn = clamp((Y - B.cy) / B.depth, 0, 1)
            t = 0.60 - 0.36 * xn - 0.42 * yn + n
            if Y < B.cy + B.ry + 1.2 and not B.outer(X, Y - 1): t -= 0.12      # sous la levre
            if hsh(x, y, seed + 1) < 0.05: t += 0.2
            im.set(x, y, pick(ramp, t, x, y))
        elif r == 'lip':
            xn = (X - B.cx) / B.rx
            t = 0.92 - 0.30 * xn - (0.10 if Y > B.cy else 0.0) + n * 0.5
            im.set(x, y, pick(ramp, t, x, y))
        elif r == 'wall':                       # paroi interieure du fond, eclairee a droite
            xn = (X - B.cx) / B.rx
            t = 0.22 + 0.30 * xn + n * 0.5
            im.set(x, y, pick(ramp, t, x, y))
    if contents:
        for (x, y), r in reg.items():
            if r == 'surf':
                X, Y = x + .5, y + .5
                dx = (X - B.cx) / (B.rx - B.lip); dy = (Y + B.drop - B.cy) / (B.ry - B.lip * 0.62)
                c = contents(x, y, dx, dy)
                if c is not None: im.set(x, y, c)
    return reg


def leaf(im, x0, y0, ang_deg, length, width, ramp, seed, vein=True, where=None):
    """feuille (consoude, plantain) a plat : pan eclaire / pan a l'ombre de part et d'autre de la nervure"""
    a = math.radians(ang_deg); ax, ay = math.cos(a), -math.sin(a); px_, py_ = math.sin(a), math.cos(a)
    for y in range(32):
        for x in range(32):
            dx, dy = x + .5 - x0, y + .5 - y0
            u = (dx * ax + dy * ay) / length; v = dx * px_ + dy * py_
            if 0 <= u <= 1:
                w = width * math.sin(math.pi * u ** 0.8) ** 0.7
                if abs(v) <= w:
                    if where is not None and not where(x, y, im.get(x, y)): continue
                    t = (0.70 if v < 0 else 0.38) - 0.12 * abs(v) / max(w, 0.5) + (hsh(x, y, seed) - 0.5) * 0.12
                    c = pick(ramp, t, x, y)
                    if vein and abs(v) < 0.5 and 0.05 < u < 0.9: c = ramp[-1]
                    im.set(x, y, c)


def stamp_on(im, rows, x, y, o, i, reg, allowed=('body',)):
    stamp_flame(im, rows, x, y, o, i, where=lambda xx, yy, q: reg.get((xx, yy)) in allowed)


# ---------------------------------------------------------------- cataplasme d'argile du Creux (bol de poterie fumee)
def paste_fn(seed, leafy=0.14):
    def f(x, y, dx, dy):
        t = 0.66 - 0.26 * dx - 0.30 * dy + (vnoise(x, y, 1.8, seed) - 0.5) * 0.30
        h = hsh(x, y, seed + 1)
        if h < leafy: return LEAF[1] if h < leafy * 0.45 else LEAF[3] if dx + dy < 0 else LEAF[2]
        return pick(CLAY, t, x, y)
    return f


def cataplasme(ver):
    im = Img(32, 32)
    if ver == 'A':       # bol large et bas, comme Ceramic_Bowl du jeu
        B = Bowl(16.0, 12.5, 14.5, 5.2, 14.0, 5.0, lip=1.9, drop=1.6)
    elif ver == 'B':     # vu de plus haut : la pate et la feuille remplissent l'icone
        B = Bowl(16.0, 12.0, 14.8, 9.0, 16.5, 6.5, lip=1.9, drop=1.0, belly=1.3)
    else:
        B = Bowl(16.0, 12.5, 14.0, 5.4, 14.5, 5.0, lip=1.9, drop=1.6)
    reg = draw_bowl(im, B, SMOKED, 31, paste_fn(41, 0.12 if ver != 'B' else 0.10))
    if ver == 'A':
        leaf(im, 9.0, 11.6, 6, 10.0, 2.0, LEAF, 47)
        stamp_on(im, FLAME5, int(B.cx) - 3, int(B.cy + B.ry) + 2, EMB_D, EMB, reg)
    elif ver == 'B':     # une feuille de consoude entiere posee sur la pate, flamme gravee sur la panse
        leaf(im, 6.5, 13.0, 14, 18.0, 4.0, LEAF, 47)
        stamp_on(im, FLAME5, int(B.cx) - 3, int(B.cy + B.ry) + 1, SMOKED[4], EMB_D, reg)   # grattee dans la suie
    else:                # ficelle nouee sous la levre (pour pendre le bol), noeud et deux bouts, grande flamme
        knot_x = int(B.cx + 6)
        for x in range(32):
            X = x + .5
            if abs(X - B.cx) < B.rx - 0.3:
                Y = B.cy + B.ry * math.sqrt(max(0.0, 1 - ((X - B.cx) / B.rx) ** 2)) + 0.9
                if reg.get((x, int(Y))) == 'body':
                    im.set(x, int(Y), TWINE[1] if (x % 3) else TWINE[0])
        ky = int(B.cy + B.ry * math.sqrt(max(0.0, 1 - ((knot_x + .5 - B.cx) / B.rx) ** 2)) + 0.9)
        im.stamp(["kk", "kK"], knot_x, ky - 1, {'k': TWINE[1], 'K': TWINE[0]})
        for k in range(1, 6):
            im.set(knot_x + (k // 3), ky + k, TWINE[1] if k % 2 else TWINE[0])
        for k in range(1, 5):
            im.set(knot_x + 2 + (k // 2), ky + k, TWINE[0] if k % 2 else TWINE[1])
        stamp_on(im, FLAME7, int(B.cx) - 6, int(B.cy + B.ry) + 2, EMB_D, EMB, reg)
    return finish(im)


# ---------------------------------------------------------------- onguent au saindoux (petite jarre de terre cuite)
class Jar:
    def __init__(self, cx, lip_y, neck, lry, sh_y, bcy, brx, bot, foot):
        self.cx, self.lip_y, self.neck, self.lry, self.sh_y = cx, lip_y, neck, lry, sh_y
        self.bcy, self.brx, self.bot, self.foot = bcy, brx, bot, foot
        self.rlx = neck + 1.3                                  # demi-largeur de la levre

    def hw(self, Y):
        if Y < self.lip_y or Y > self.bot: return -1
        if Y < self.lip_y + 1.6: return self.rlx              # epaisseur de la levre
        if Y < self.sh_y: return self.neck
        if Y < self.bcy:
            t = (Y - self.sh_y) / (self.bcy - self.sh_y)
            return self.neck + (self.brx - self.neck) * math.sin(t * math.pi / 2) ** 0.75
        t = (Y - self.bcy) / (self.bot - self.bcy)
        return self.foot + (self.brx - self.foot) * (1 - t * t) ** 0.6

    def region(self, X, Y):
        if ellipse_in(X, Y, self.cx, self.lip_y, self.neck - 0.2, self.lry - 0.9): return 'surf'
        if ellipse_in(X, Y, self.cx, self.lip_y, self.rlx, self.lry): return 'lip'
        h = self.hw(Y)
        if h > 0 and abs(X - self.cx) <= h:
            if Y < self.lip_y + 1.6: return 'band'
            return 'body'
        return None


def draw_jar(im, J, ramp, seed, contents):
    reg = {}
    for y in range(32):
        for x in range(32):
            r = J.region(x + .5, y + .5)
            if r: reg[(x, y)] = r
    for (x, y), r in reg.items():
        X, Y = x + .5, y + .5
        n = (vnoise(x, y, 2.5, seed) - 0.5) * 0.16
        if r in ('body', 'band'):
            h = max(0.6, J.hw(Y))
            xn = clamp((X - J.cx) / h, -1, 1)
            if r == 'band': vy = -0.1
            elif Y < J.sh_y: vy = 0.25                                       # col (dessous de la levre)
            elif Y < J.bcy: vy = -0.55 * (1 - (Y - J.sh_y) / (J.bcy - J.sh_y))   # epaule tournee vers le haut
            else: vy = 0.55 * (Y - J.bcy) / (J.bot - J.bcy)
            t = 0.56 - 0.36 * xn - 0.5 * vy + n
            if r == 'band': t += 0.12
            if hsh(x, y, seed + 1) < 0.05: t -= 0.22
            im.set(x, y, pick(ramp, t, x, y))
        elif r == 'lip':
            xn = (X - J.cx) / J.rlx
            t = 0.84 - 0.30 * xn - (0.06 if Y > J.lip_y else 0) + n * 0.5
            im.set(x, y, pick(ramp, t, x, y))
        elif r == 'surf':
            dx = (X - J.cx) / (J.neck - 0.2); dy = (Y - J.lip_y) / max(0.6, J.lry - 0.9)
            im.set(x, y, contents(x, y, dx, dy))
    return reg


def lard_fn(seed, scoop=False, fleck=0.07):
    def f(x, y, dx, dy):
        t = 0.74 - 0.22 * dx - 0.22 * dy + (vnoise(x, y, 1.6, seed) - 0.5) * 0.18
        if scoop and (dx + 0.2) ** 2 + (dy * 0.75 - 0.05) ** 2 < 0.16:      # creux d'un coup de doigt
            t = 0.22 + 0.55 * clamp(dx + 0.25 + dy * 0.6)
        if not scoop and dy < -0.55: t -= 0.3                                # ombre de la levre arriere
        if hsh(x, y, seed + 1) < fleck: return LEAF[2] if hsh(x, y, seed + 2) < 0.6 else LEAF[1]
        return pick(LARD, t, x, y)
    return f


def onguent(ver):
    im = Img(32, 32)
    if ver == 'A':       # petite jarre ronde, col court
        J = Jar(16.0, 7.0, 6.2, 2.6, 10.0, 18.0, 11.0, 28.5, 5.0)
        reg = draw_jar(im, J, TERRA, 61, lard_fn(63))
        stamp_on(im, FLAME5, int(J.cx) - 3, 18, SOOT, EMB, reg)
    elif ver == 'B':     # pot a large ouverture vu de plus haut : le saindoux, le creux du doigt, une feuille
        J = Jar(16.0, 8.5, 10.0, 5.0, 11.6, 16.5, 13.0, 29.0, 7.5)
        reg = draw_jar(im, J, TERRA, 61, lard_fn(63, scoop=True, fleck=0.05))
        leaf(im, 18.0, 7.0, -18, 9.0, 2.2, LEAF, 65, where=lambda x, y, q: reg.get((x, y)) == 'surf')
        stamp_on(im, FLAME5, int(J.cx) - 3, 19, SOOT, EMB_D, reg)
    else:                # coiffe de toile nouee d'une ficelle sur le col, grande flamme
        J = Jar(16.0, 7.5, 6.2, 2.6, 10.5, 18.5, 11.0, 29.0, 5.0)
        reg = draw_jar(im, J, TERRA, 61, lard_fn(63))
        for y in range(32):
            for x in range(32):
                X, Y = x + .5, y + .5
                cap = ellipse_in(X, Y, J.cx, J.lip_y - 0.6, J.rlx + 1.0, J.lry + 1.6)
                skirt = J.lip_y - 0.5 < Y < J.lip_y + 4.2 and abs(X - J.cx) <= J.rlx + 0.6 - (Y - J.lip_y) * 0.25 \
                    + (0.8 if (x // 2) % 2 and Y > J.lip_y + 3 else 0)
                if cap or skirt:
                    t = 0.70 - 0.28 * (X - J.cx) / (J.rlx + 1) - 0.25 * clamp((Y - J.lip_y) / 4.0) \
                        + 0.14 * math.sin(X * 1.6 + 0.5) * (1 if Y > J.lip_y else 0.3)
                    im.set(x, y, pick(CLOTH, t, x, y))
                    reg[(x, y)] = 'cloth'
        for x in range(int(J.cx - J.neck - 1), int(J.cx + J.neck + 2)):
            yy = int(J.lip_y + 2.6)
            if reg.get((x, yy)) == 'cloth': im.set(x, yy, TWINE[1] if x % 3 else TWINE[0])
        im.stamp(["t.", ".t", "t."], int(J.cx + J.neck) + 1, int(J.lip_y + 2.6), {'t': TWINE[1]})
        stamp_on(im, FLAME7, int(J.cx) - 3, 17, EMB_D, EMB, reg)
    return finish(im)


# ---------------------------------------------------------------- fumee de camomille (coupelle, charbon, filet de fumee)
def herbs_fn(seed, coal, crx, cry):
    kx, ky = coal

    def f(x, y, dx, dy):
        X, Y = x + .5, y + .5
        if ellipse_in(X, Y, kx, ky, crx, cry):                                # charbon : fendu, coeur en braise
            t = 0.62 - 0.35 * (X - kx) / crx - 0.45 * (Y - ky) / cry
            c = pick(COAL, t, x, y)
            if abs((X - kx) * 0.45 - (Y - ky) * 0.9) < 0.5 and abs(X - kx) < crx - 1.2: c = EMB_D
            return c
        # fleurs de camomille sechees (coeur ocre, couronne creme) sur un lit de brins olive sombre
        cell = 4
        gx, gy = (x + (y // cell) * 2) // cell, y // cell
        ox = 1 + int(hsh(gx, gy, seed) * (cell - 2)); oy = 1 + int(hsh(gx, gy, seed + 1) * (cell - 2))
        fx, fy = gx * cell - (y // cell) * 2 + ox, gy * cell + oy
        if hsh(gx, gy, seed + 2) < 0.8:
            if (x, y) == (fx, fy): return CHAMO['heart'] if dx + dy < 0.3 else CHAMO['heart_d']
            if abs(x - fx) + abs(y - fy) == 1:
                return CHAMO['petal'] if (dx + dy < 0.2 and (x < fx or y < fy)) else CHAMO['petal_d']
        h = hsh(x, y, seed + 3)
        if h < 0.35: return CHAMO['stem'] if dx + dy < 0.4 else LEAF_DRY[1]
        return LEAF_DRY[1] if dx + dy < -0.2 else LEAF_DRY[0]
    return f


def smoke_ribbon(im, x0, y0, y1, amp, turns, w0, w1, phase=0.3, drift=-2.0, gap=None):
    """filet de fumee qui monte de (x0, y0) a y1 en ondulant ; dessine sur le transparent seulement, avec son
    propre contour gris sombre (plus doux que le charbon)."""
    smoke = {}
    N = 90
    for k in range(N):
        t = k / (N - 1)
        if gap and gap[0] < t < gap[1]: continue
        Y = y0 - t * (y0 - y1)
        X = x0 + amp * math.sin(t * math.pi * turns + phase) * (0.35 + 0.65 * t) + drift * t
        w = w0 + (w1 - w0) * t
        for y in range(max(0, int(Y - 3)), min(32, int(Y + 4))):
            for x in range(max(0, int(X - 3)), min(32, int(X + 4))):
                if (x + .5 - X) ** 2 + (y + .5 - Y) ** 2 <= w * w and (im.get(x, y) is None or (x, y) in smoke):
                    side = (x + .5 - X) / max(w, 0.5)
                    smoke[(x, y)] = max(smoke.get((x, y), -9.0), 0.62 - 0.35 * side - 0.25 * t)
    for (x, y), t in smoke.items():
        im.set(x, y, pick(SMOKE, t, x, y))
    edge = C('#3c3834')
    add = []
    for (x, y) in smoke:
        for dx, dy in N4:
            q = (x + dx, y + dy)
            if 0 <= q[0] < 32 and 0 <= q[1] < 32 and im.get(*q) is None: add.append(q)
    for q in add: im.set(q[0], q[1], edge)
    return smoke


def bunch(im, x0, y0, x1, y1, seed, tie=0.55):
    """botte de camomille sechee (comme Chamomile_Dried du jeu) : tiges de (x0, y0) (dans le bol) a (x1, y1),
    trois fleurs au bout, liee d'une ficelle"""
    L = math.hypot(x1 - x0, y1 - y0); ax, ay = (x1 - x0) / L, (y1 - y0) / L; px_, py_ = -ay, ax
    for k in (-1, 0, 1):
        for s_ in range(int(L * 3)):
            u = s_ / (L * 3)
            spread = 0.4 + 1.6 * max(0.0, u - tie) / (1 - tie)
            X = x0 + (x1 - x0) * u + px_ * k * spread; Y = y0 + (y1 - y0) * u + py_ * k * spread
            im.set(int(X), int(Y), CHAMO['stem'] if k else LEAF_DRY[2])
    for k, d in ((-1, 0.0), (0, 1.2), (1, 0.2)):
        X = x1 + px_ * k * 2.4 + ax * d; Y = y1 + py_ * k * 2.4 + ay * d
        fx, fy = int(round(X)), int(round(Y))
        im.stamp([".p.", "pcp", ".q."], fx - 1, fy - 1, {'p': CHAMO['petal'], 'q': CHAMO['petal_d'], 'c': CHAMO['heart']})
    tx, ty = x0 + (x1 - x0) * tie, y0 + (y1 - y0) * tie
    for d in (-1, 0, 1): im.set(int(tx + px_ * d), int(ty + py_ * d), TWINE[1] if d else TWINE[0])


def fumee(ver):
    im = Img(32, 32)
    if ver == 'A':       # petit bol creux, comme un bol du jeu, fumee fine au-dessus
        B = Bowl(16.0, 18.5, 12.0, 4.2, 11.5, 5.5, lip=1.6, drop=0.7)
        coal = (18.5, 18.0); crx, cry = 3.4, 2.0
    elif ver == 'B':     # vu de plus haut : les fleurs sechees et la braise remplissent l'ouverture
        B = Bowl(16.0, 17.5, 14.5, 7.2, 13.0, 6.5, lip=1.6, drop=0.6, belly=1.2)
        coal = (18.5, 17.6); crx, cry = 4.2, 2.6
    else:
        B = Bowl(16.0, 19.0, 11.5, 4.2, 11.0, 5.5, lip=1.6, drop=0.7)
        coal = (18.5, 18.5); crx, cry = 3.4, 2.0
    reg = draw_bowl(im, B, BUFF, 71, herbs_fn(72, coal, crx, cry))
    for (x, y), r in reg.items():                            # suie sur la levre arriere, au-dessus du charbon
        if r == 'lip' and y < B.cy and abs(x + .5 - coal[0]) < 3.2 and hsh(x, y, 73) < 0.7: im.set(x, y, BUFF[1])
    if ver == 'A':
        stamp_on(im, FLAME5, int(B.cx) - 3, int(B.cy + B.ry) + 1, RUST_D, EMB, reg)
    elif ver == 'B':
        stamp_on(im, FLAME5, int(B.cx) - 3, int(B.cy + B.ry), SOOT2, EMB_D, reg)
    else:
        bunch(im, 12.0, 17.5, 5.0, 6.0, 74)
        stamp_on(im, FLAME7, int(B.cx) - 3, int(B.cy + B.ry), EMB_D, EMB, reg)
    finish(im)
    kx, ky = coal
    if ver == 'A':
        smoke_ribbon(im, kx, ky - 2.0, 1.5, 2.6, 2.2, 0.9, 1.2, gap=(0.62, 0.68))
    elif ver == 'B':
        smoke_ribbon(im, kx, ky - 2.5, 1.5, 2.4, 1.8, 1.0, 1.3, drift=-1.0, gap=(0.66, 0.72))
    else:
        smoke_ribbon(im, kx, ky - 2.0, 1.5, 2.8, 2.4, 0.9, 1.3, gap=(0.6, 0.66))
    return im


# ================================================================== sortie
NAMES = [('Ecaille_R', 'ECAILLE R'), ('Ecaille_N', 'ECAILLE N'), ('Ecaille_G', 'ECAILLE G'), ('Ecaille_P', 'ECAILLE P'),
         ('Sifflet', 'SIFFLET'), ('Cataplasme', 'CATAPLASME'), ('Onguent', 'ONGUENT'), ('Fumee', 'FUMEE')]
VERSIONS = {
    'A': 'A - COMME LE JEU',
    'B': 'B - GROS PLAN',
    'C': 'C - OBJET DE FAMILLE',
}


def draw(ver):
    return {
        'Ecaille_R': ecaille(ver, 'R'), 'Ecaille_N': ecaille(ver, 'N'), 'Ecaille_G': ecaille(ver, 'G'),
        'Ecaille_P': ecaille(ver, 'P'), 'Sifflet': sifflet_final(ver), 'Cataplasme': cataplasme(ver),
        'Onguent': onguent(ver), 'Fumee': fumee(ver),
    }


INV_BG = (58, 58, 58)            # gris des planches de travail du depot (vue.py)
INV_DARK = (27, 27, 26)          # fenetre d'inventaire : noir a 80 % sur un sol de beton (~ 130, 130, 125)
INV_ROW = (38, 38, 37)           # ligne survolee par la souris (blanc a 5 %, ISInventoryPane)
TXT, DIM = (225, 225, 225), (150, 150, 150)


def planche(ver, ims, path):
    """icones x4 (plus proche voisin) sur le gris des planches du depot (vue.py), puis la ligne a taille reelle
    sur une bande facon fenetre d'inventaire (noir a 80 % sur le sol, ISInventoryPage), ligne survolee."""
    k = 4; cell = 32 * k + 16
    W = 16 + len(NAMES) * cell; H = 40 + 32 * k + 22 + 64
    cv = Canvas(W, H, INV_BG)
    cv.text('VERSION ' + VERSIONS[ver], 16, 12, TXT, 2)
    y = 40
    for j, (n, label) in enumerate(NAMES):
        x = 16 + j * cell
        cv.img(ims[n], x, y, k)
        cv.text(label, x, y + 32 * k + 6, DIM)
    ys = y + 32 * k + 22
    cv.rect(0, ys, W, 64, INV_DARK)
    cv.rect(0, ys + 8, W, 34, INV_ROW)
    cv.text('32 PX', 6, ys + 52, DIM)
    for j, (n, label) in enumerate(NAMES):
        cv.img(ims[n], 16 + j * cell + 48, ys + 9)
    cv.save(path)


def vanilla_icons(names):
    """icones du jeu lues dans UI2.pack (lecture seule), pour comparer a la meme echelle ; rien n'est copie dans
    le depot."""
    pk = os.path.expanduser('~/Library/Application Support/Steam/steamapps/common/ProjectZomboid/'
                            'Project Zomboid.app/Contents/Java/media/texturepacks/UI2.pack')
    out = {}
    if not os.path.exists(pk): return out
    from packread import parse
    from png_rw import decode_bytes
    want = set(names)
    for pname, ents, png in parse(pk):
        hit = [e for e in ents if e[0] in want]
        if not hit: continue
        W, H, px = decode_bytes(png)
        for (en, x, y, w, h, ox, oy, fw, fh) in hit:
            im = Img(fw, fh)
            for j in range(h):
                for i in range(w):
                    si = ((y + j) * W + x + i) * 4
                    if px[si + 3] > 127: im.p[(oy + j) * fw + ox + i] = tuple(px[si:si + 3])
            out[en] = im
    return out


def comparaison(all_ims, path):
    k = 4; cell = 32 * k + 8
    van = vanilla_icons(['Item_Whistle_Bone', 'Item_Ceramic_Bowl_Fired', 'Item_ClayJar_Fired', 'Item_Chamomile_Dried'])
    vn = [n for n in ['Item_Whistle_Bone', 'Item_Ceramic_Bowl_Fired', 'Item_ClayJar_Fired', 'Item_Chamomile_Dried'] if n in van]
    W = 16 + len(NAMES) * cell + 24 + len(vn) * cell
    H = 40 + 3 * (cell + 30) + 10
    cv = Canvas(W, H, INV_BG)
    cv.text('COMPARAISON DES TROIS VERSIONS (X4)', 16, 12, TXT, 2)
    y = 40
    for ver in 'ABC':
        cv.text(VERSIONS[ver], 16, y, DIM)
        for j, (n, label) in enumerate(NAMES):
            cv.img(all_ims[ver][n], 16 + j * cell, y + 12, k)
        y += cell + 30
    x0 = 16 + len(NAMES) * cell + 24
    cv.rect(x0 - 14, 36, 2, H - 46, (80, 80, 80))
    cv.text('JEU (VANILLA)', x0, 40, DIM)
    for j, n in enumerate(vn):
        cv.img(van[n], x0 + (j % 2) * cell, 52 + (j // 2) * (cell + 30), k)
        cv.text(n.replace('Item_', '').upper()[:20], x0 + (j % 2) * cell, 52 + (j // 2) * (cell + 30) + 32 * k + 4, DIM)
    cv.save(path)


def main():
    all_ims = {}
    for ver in 'ABC':
        d = os.path.join(OUT, ver)
        os.makedirs(d, exist_ok=True)
        ims = draw(ver)
        all_ims[ver] = ims
        for n, im in ims.items():
            im.save(os.path.join(d, 'Item_DBL_' + n + '.png'))
        print(ver, 'ok', len(ims), 'icones')
    if 'planches' in OPTS:
        for ver in 'ABC':
            planche(ver, all_ims[ver], os.path.join(OUT, 'planche_%s.png' % ver))
        comparaison(all_ims, os.path.join(OUT, 'comparaison.png'))
        print('planches ok')


if __name__ == '__main__':
    main()
