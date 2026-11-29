"""Démonstration de forme : le même dragon avec un corps 15 % plus épais et des cornes 50 % plus longues.

On déforme le maillage dans la pose de liaison (avant le squelette), donc toutes les images d'animation
suivraient : chaque sommet s'écarte de l'échine (os de la queue au museau) de 15 % de sa distance, en
plein sur le tronc, en fondu vers le bout de la queue et vers la tête ; au-delà du rayon du corps (pattes,
ailes) on ne fait que suivre la surface (translation), sans étirer. La selle et son point (hanches du
cavalier) suivent la peau du dos. Les cornes s'allongent depuis leur base (la base ne bouge pas : pas de
fente). Les UV ne changent pas : la même texture sert.

Fonctions utilisées par robes_planches.py : frames(forme) -> {nom d'image: (Frame, faces, uv)} et les
hauteurs de selle (étages) pour comparer."""
import copy, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import chemins as C           # noqa: E402,F401  (racine du dépôt dans le chemin)
import make_dragon3d as M     # noqa: E402
import dragon_peinture as P   # noqa: E402

GIRTH = 1.15
HORN = 1.5

_CACHE = {}


def _spine(jb):
    pts = [jb[n] for n in P.SPINE]
    segs, s0 = [], 0.0
    for a, b in zip(pts, pts[1:]):
        L = P.length(P.vsub(b, a))
        segs.append((a, b, L, s0))
        s0 += L
    marks = {}
    acc = 0.0
    marks[P.SPINE[0]] = 0.0
    for n, (a, b, L, s) in zip(P.SPINE[1:], segs):
        acc += L
        marks[n] = acc
    return segs, marks


def _nearest(segs, p):
    best = None
    for a, b, L, s0 in segs:
        ab = P.vsub(b, a)
        t = P.dot(P.vsub(p, a), ab) / (L * L) if L > 1e-9 else 0.0
        t = 0.0 if t < 0 else (1.0 if t > 1 else t)
        q = P.vadd(a, P.vmul(ab, t))
        dd = P.dot(P.vsub(p, q), P.vsub(p, q))
        if best is None or dd < best[0]:
            best = (dd, q, s0 + t * L)
    return best[1], best[2], math.sqrt(best[0])


def deform_rig(rig, girth=GIRTH, horn=HORN, log=print):
    """Copie du rig avec le maillage (et la selle) déformés dans la pose de liaison."""
    pt = rig.paint
    jb = pt["joints_bind"]
    segs, marks = _spine(jb)
    # rayon du corps : 85e centile des distances à l'échine des points de peau du tronc
    rs = []
    for fi, f in enumerate(pt["dfaces"]):
        if pt["dpart"][fi] == "torso" and pt["dslot"][fi] in ("body", "dorsal", "belly"):
            for p in f:
                rs.append(_nearest(segs, pt["PB"][p])[2])
    rs.sort()
    Rb = rs[int(len(rs) * 0.85)]
    s_tail0, s_tail1 = marks["Tail.003"], marks["Tail"]          # fondu vers le bout de la queue
    s_neck0, s_neck1 = marks["Body.003"], marks["Head.001"]      # fondu vers la tête
    log(f"forme : rayon du corps {Rb:.2f} u, tronc plein de s = {s_tail1:.2f} à {s_neck0:.2f} u")

    def body_disp(p):
        q, s, r = _nearest(segs, p)
        w = P.smoothstep(s_tail0, s_tail1, s) * (1.0 - P.smoothstep(s_neck0, s_neck1, s))
        if w <= 0 or r < 1e-9:
            return (0.0, 0.0, 0.0)
        k = (girth - 1.0) * w * min(r, Rb) / r
        return P.vmul(P.vsub(p, q), k)

    # cornes : composantes connexes, base = sommets partagés avec la peau, axe = base -> pointe
    C = P.paint_context(pt, P.PALETTE_ROUILLE)
    horn_faces = [fi for fi, s in enumerate(pt["dslot"]) if s == "horn"]
    comp = {}
    for fi in horn_faces:
        root, L = C["tip"][fi]
        comp.setdefault((round(root[0], 5), round(root[1], 5), round(root[2], 5)), []).append(fi)
    horn_pos = {}   # position (arrondie) -> déplacement
    for key, fl in comp.items():
        root = key
        ps = set(p for fi in fl for p in pt["dfaces"][fi])
        tipv = max(ps, key=lambda p: P.length(P.vsub(pt["PB"][p], root)))
        axis = P.norm(P.vsub(pt["PB"][tipv], root))
        other = set(p for i, f in enumerate(pt["dfaces"]) if pt["dslot"][i] != "horn" for p in f)
        d0 = max([P.dot(P.vsub(pt["PB"][p], root), axis) for p in ps if p in other] or [0.0])
        for p in ps:
            dd = P.dot(P.vsub(pt["PB"][p], root), axis) - d0
            if dd > 0:
                horn_pos[tuple(round(x, 5) for x in pt["PB"][p])] = P.vmul(axis, dd * (horn - 1.0))
    r2 = copy.copy(rig)
    out = []
    for pb, nb, joints, weights, s in rig.vsrc:
        dp = body_disp(pb)
        if M.SLOTS[s] == "horn":
            h = horn_pos.get(tuple(round(x, 5) for x in pb))
            if h:
                dp = P.vadd(dp, h)
        out.append((P.vadd(pb, dp), nb, joints, weights, s))
    r2.vsrc = out
    sp, sj, sw = rig.saddle_bind
    r2.saddle_bind = (P.vadd(sp, body_disp(sp)), sj, sw)
    return r2


def build(forme):
    """Images (glide_00, idle_00, fly_*) du dragon d'origine ou déformé, comme make_dragon3d les écrirait."""
    if forme in _CACHE:
        return _CACHE[forme]
    if "rig" not in _CACHE:
        d = M.Dragon(M.SRC_GLB)
        _CACHE["d"], _CACHE["rig"] = d, M.Rig(d)
    d, rig = _CACHE["d"], _CACHE["rig"]
    r = rig if forme == "origine" else deform_rig(rig, log=lambda *a: None)
    raw, info = M.build_frames(d, r, only={"idle": None, "walk": None, "attack": None, "glide": [0], "fly": None})
    frames, ref = M.normalise(r, raw)
    out = {}
    for a, lst in frames.items():
        for f in lst:
            out[f.name] = (f, r.faces, r.uv)
    sad = {a: M.contract_point(lst[0].saddle)[2] for a, lst in frames.items()}
    _CACHE[forme] = (out, sad)
    return out, sad


if __name__ == "__main__":
    for fm in ("origine", "gros"):
        fr, sad = build(fm)
        print(fm, {k: round(v, 3) for k, v in sad.items()})
