"""Version « Silhouette » : retravaille la forme du dragon dans Blender (pose de liaison), même squelette.

Lancer (sans fenêtre, réglages d'usine ; jamais -y / --enable-autoexec) :
    blender -b --factory-startup -P blender_silhouette.py -- <entrée.json> <sortie.json> [<fichier.blend>]

Entrée / sortie : comme blender_lisse.py (beau_commun.export_source : sommets soudés en pose de liaison, repère du
fichier source +Y haut, +Z avant, +X gauche ; faces ; rôle « slot » et pièce « part » de chaque face ; os et poids de
chaque sommet « groups » ; position des os « bones »).

Ce qui change (tout reste attaché aux mêmes os : les animations ne changent pas) :
  1. crête de piques le long du cou et de la queue : une petite pyramide tous les 0,17 (unités du modèle source)
     sur la ligne du dos, base enfoncée dans la peau, pointe penchée vers l'arrière ; hauteur qui croît de la nuque
     aux épaules et décroît vers le bout de la queue ; rien sur le dos entre les épaules et les hanches (la selle) ;
     rôle « griffe » (base sombre, pointe couleur os), poids de la peau sous la pique ;
  2. cornes : les deux grandes cornes 30 % plus longues, la collerette 20 %, le long de leur axe (base inchangée) ;
  3. ailes : chaque bord libre des membranes est coupé en trois et creusé vers l'intérieur (festons entre les
     doigts, profil en arc, 16 % de la longueur du bord) ;
  4. bout de la queue en fer de lance : une feuille plate en losange (4 triangles) au bout du dernier os.
"""
import json, os, math, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # docs/outils : blend_propre
from blend_propre import save_blend   # noqa: E402  (sans le dossier personnel dans le .blend)
import bmesh
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
blend = argv[2] if len(argv) > 2 else None
data = json.load(open(src))

SPINE = ["Head.001", "Head", "Body.003", "Body.002", "Tail", "Tail.001", "Tail.002", "Tail.003", "Tail.004", "Tail.Tip"]
CREST_NECK = (0.45, 1.95)        # portions de l'échine (unités depuis Head.001) qui reçoivent des piques
CREST_TAIL = (3.95, 7.35)
SPIKE_GAP = 0.17                 # écart entre deux piques, le long de l'échine
HORN_BIG, HORN_SMALL = 1.30, 1.20
SCALLOP = 0.16
SPADE_W = 0.24                   # demi-largeur du fer de lance (unités du modèle source)


def log(*a):
    print("[beau]", *a, flush=True)


SLOTS = sorted(set(data["slot"]) | {"claw"})
PARTS = sorted(set(data["part"]))
bones = {k: Vector(v) for k, v in data["bones"].items()}
chain = [bones[n] for n in SPINE]
seg_len = [(chain[i + 1] - chain[i]).length for i in range(len(chain) - 1)]
s_at = [0.0]
for L in seg_len:
    s_at.append(s_at[-1] + L)


def spine_param(p):
    """(abscisse le long de l'échine, point de l'axe, direction de l'axe vers la queue)."""
    best = None
    for i in range(len(chain) - 1):
        a, b = chain[i], chain[i + 1]
        t = b - a
        u = max(0.0, min(1.0, (p - a).dot(t) / t.length_squared))
        q = a + t * u
        d = (p - q).length
        if best is None or d < best[0]:
            best = (d, s_at[i] + u * seg_len[i], q, t.normalized())
    return best[1], best[2], best[3]


# ---------------------------------------------------------------- maillage bmesh (poids, rôles, pièces)
bm = bmesh.new()
dl = bm.verts.layers.deform.verify()
ls = bm.faces.layers.int.new("slot_id")
lp = bm.faces.layers.int.new("part_id")
gnames = sorted(set(n for g in data["groups"] for n, _ in g))
gidx = {n: i for i, n in enumerate(gnames)}
for co, g in zip(data["verts"], data["groups"]):
    v = bm.verts.new(co)
    for n, w in g:
        v[dl][gidx[n]] = w
bm.verts.ensure_lookup_table()
for f, s, p in zip(data["faces"], data["slot"], data["part"]):
    try:
        face = bm.faces.new([bm.verts[i] for i in f])
    except ValueError:      # face en double : on la garde quand même, sur des sommets copiés
        vs = []
        for i in f:
            nv = bm.verts.new(bm.verts[i].co)
            for k, w in bm.verts[i][dl].items():
                nv[dl][k] = w
            vs.append(nv)
        face = bm.faces.new(vs)
    face[ls] = SLOTS.index(s)
    face[lp] = PARTS.index(p)
bm.normal_update()
bm.verts.index_update()
n_in = len(bm.faces)
SL = {n: SLOTS.index(n) for n in SLOTS}
SKIN = {SL[n] for n in ("body", "dorsal", "belly") if n in SL}

# ---------------------------------------------------------------- 2. cornes (avant les piques : composantes nettes)
horn_faces = [f for f in bm.faces if f[ls] == SL["horn"]]
other_verts = set(v for f in bm.faces if f[ls] != SL["horn"] for v in f.verts)
parent = {}


def find(x):
    while parent.setdefault(x, x) != x:
        parent[x] = parent[parent[x]]
        x = parent[x]
    return x


for f in horn_faces:          # composantes reliées par leurs sommets propres (pas ceux de la base, sur la peau)
    vs = [v.index for v in f.verts if v not in other_verts]
    for v in vs[1:]:
        parent[find(v)] = find(vs[0])
comps = {}
for f in horn_faces:
    inner = [v.index for v in f.verts if v not in other_verts]
    if inner:
        comps.setdefault(find(inner[0]), set()).update(f.verts)
horns = []
for vs in comps.values():
    border = [v for v in vs if v in other_verts]
    if not border:
        continue
    root = sum((v.co for v in border), Vector()) / len(border)
    tip = max(vs, key=lambda v: (v.co - root).length)
    horns.append(((tip.co - root).length, root, tip.co.copy(), vs, set(border)))
horns.sort(key=lambda h: -h[0])
for k, (L, root, tip, vs, border) in enumerate(horns):
    f = HORN_BIG if k < 2 else HORN_SMALL
    ax = (tip - root).normalized()
    for v in vs:
        if v in border:
            continue
        t = (v.co - root).dot(ax)
        v.co = v.co + ax * t * (f - 1.0)
log(f"cornes : {len(horns)} (longueurs {', '.join(f'{h[0]:.2f}' for h in horns)})")

# ---------------------------------------------------------------- 1. crête de piques
# Une pique tous les SPIKE_GAP le long de l'échine : point de peau au-dessus de l'axe (rayon depuis l'axe, vers le
# haut de l'échine), petite pyramide à base losange enfoncée de 0,02 dans la peau, pointe penchée vers l'arrière.
# Ses sommets prennent les poids de la peau au point touché (elle suit la peau comme la selle). 4 triangles.
from mathutils.bvhtree import BVHTree
tree = BVHTree.FromBMesh(bm)


def skin_weights(face, p):
    """Poids d'os au point p d'une face (moyenne des sommets pondérée par la proximité)."""
    vs = face.verts
    ws = [1.0 / max(1e-6, (v.co - p).length) for v in vs]
    acc = {}
    for v, k in zip(vs, ws):
        for g, w in v[dl].items():
            acc[g] = acc.get(g, 0.0) + w * k
    best = sorted(acc.items(), key=lambda kv: -kv[1])[:4]
    tot = sum(w for _, w in best)
    return [(g, w / tot) for g, w in best]


def spike_height(s):
    if s <= CREST_NECK[1]:
        u = (s - CREST_NECK[0]) / (CREST_NECK[1] - CREST_NECK[0])
        return 0.09 + 0.09 * u
    u = (s - CREST_TAIL[0]) / (CREST_TAIL[1] - CREST_TAIL[0])
    return 0.17 - 0.11 * u


n_spikes = 0
faces_at_bvh = list(bm.faces)       # indices de l'arbre BVH (avant d'ajouter les piques)
for lo, hi in (CREST_NECK, CREST_TAIL):
    n = int((hi - lo) / SPIKE_GAP) + 1
    for k in range(n):
        s = lo + (hi - lo) * k / max(1, n - 1)
        i = max(j for j in range(len(s_at) - 1) if s_at[j] <= s)
        u = (s - s_at[i]) / seg_len[i]
        q = chain[i] + (chain[i + 1] - chain[i]) * u
        t = (chain[i + 1] - chain[i]).normalized()
        up = (Vector((0, 1, 0)) - t * t.y).normalized()
        hit = tree.ray_cast(q, up)
        if hit[0] is None:
            continue
        p, nrm, fi, dist = hit
        face = faces_at_bvh[fi]
        if face[ls] not in SKIN:
            continue
        h = spike_height(s)
        c = p - up * 0.02
        side = Vector((1.0, 0.0, 0.0))
        w = 0.32 * h
        base = [c + t * (-1.3 * w), c + side * w, c + t * (1.3 * w), c - side * w]
        apex = c + up * (h + 0.02) + t * (0.6 * h)
        wts = skin_weights(face, p)
        vs = []
        for co in base + [apex]:
            v = bm.verts.new(co)
            for g, ww in wts:
                v[dl][g] = ww
            vs.append(v)
        for a_, b_ in ((0, 1), (1, 2), (2, 3), (3, 0)):
            f = bm.faces.new((vs[a_], vs[b_], vs[4]))
            f[ls] = SL["claw"]
            f[lp] = face[lp]
        n_spikes += 1
log(f"crête : {n_spikes} piques")

# ---------------------------------------------------------------- 3. festons des membranes
bm.normal_update()
mem = SL.get("membrane")
bedges = [e for e in bm.edges if e.is_boundary and e.link_faces and e.link_faces[0][ls] == mem]
info = []
for e in bedges:
    f = e.link_faces[0]
    a, b = e.verts
    d = (b.co - a.co)
    inward = f.normal.cross(d).normalized()
    if (f.calc_center_median() - (a.co + b.co) / 2).dot(inward) < 0:
        inward = -inward
    info.append((a.co.copy(), b.co.copy(), inward, d.length))
n0 = len(bm.verts)
bmesh.ops.subdivide_edges(bm, edges=bedges, cuts=2, use_grid_fill=False)
bm.verts.index_update()
bm.verts.ensure_lookup_table()
new = [bm.verts[i] for i in range(n0, len(bm.verts))]
for v in new:
    best = None
    for a, b, inward, L in info:
        ab = b - a
        u = (v.co - a).dot(ab) / ab.length_squared
        dist = (a + ab * u - v.co).length
        if 0.0 < u < 1.0 and (best is None or dist < best[0]):
            best = (dist, u, inward, L)
    if best and best[0] < 1e-4:
        _, u, inward, L = best
        v.co = v.co + inward * (SCALLOP * L * 4 * u * (1 - u))
log(f"ailes : {len(bedges)} bords libres de membrane festonnés ({len(new)} sommets ajoutés)")

# ---------------------------------------------------------------- 4. fer de lance au bout de la queue
# Une feuille plate (losange, 4 triangles : le jeu dessine les deux faces) dans le plan de la queue, du milieu du
# dernier os jusqu'au-delà du bout, deux pointes sur les côtés ; rôle « peau » (écailles du dos), poids du bout.
tip, prev = bones["Tail.Tip"], bones["Tail.004"]
t = (tip - prev).normalized()
side = Vector((1.0, 0.0, 0.0))
F = prev + (tip - prev) * 0.35
Cn = prev + (tip - prev) * 0.80
Rt = tip + t * 0.30
Lb, Rb = Cn + side * SPADE_W - t * 0.06, Cn - side * SPADE_W - t * 0.06
gi = {n: i for i, n in enumerate(gnames)}
k4 = gi["Tail.004"]
kt = gi.get("Tail.Tip", k4)
vF, vC, vR, vL, vRb = (bm.verts.new(co) for co in (F, Cn, Rt, Lb, Rb))
for v, g in ((vF, [(k4, 1.0)]), (vC, [(k4, 0.6), (kt, 0.4)]), (vR, [(kt, 1.0)]),
             (vL, [(k4, 0.6), (kt, 0.4)]), (vRb, [(k4, 0.6), (kt, 0.4)])):
    for k, w in g:
        v[dl][k] = v[dl].get(k, 0.0) + w
tail_part = PARTS.index("tail")
for tri in ((vF, vL, vC), (vL, vR, vC), (vF, vC, vRb), (vC, vR, vRb)):
    f = bm.faces.new(tri)
    f[ls] = SL["dorsal"] if "dorsal" in SL else SL["body"]
    f[lp] = tail_part
spade_verts = [vF, vC, vR, vL, vRb]       # pointes à garder vives si le maillage est subdivisé ensuite
log("queue : fer de lance (4 triangles)")

bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3], quad_method="BEAUTY", ngon_method="BEAUTY")
bm.normal_update()
bm.verts.index_update()
me = bpy.data.meshes.new("dragon")
bm.to_mesh(me)
ob = bpy.data.objects.new("dragon", me)
bpy.context.scene.collection.objects.link(ob)
for n in gnames:
    ob.vertex_groups.new(name=n)
bm.verts.index_update()
bm.faces.index_update()
bm.verts.ensure_lookup_table()
out_groups = []
for v in bm.verts:
    g = sorted(((gnames[k], w) for k, w in v[dl].items() if w > 1e-5), key=lambda t: -t[1])[:4]
    if not g:
        raise RuntimeError(f"sommet {v.index} sans os")
    out_groups.append([[n, w] for n, w in g])
    for n, w in g:
        ob.vertex_groups[n].add([v.index], w, "REPLACE")
bm.faces.ensure_lookup_table()
out = {"verts": [list(v.co) for v in bm.verts],
       "faces": [[v.index for v in f.verts] for f in bm.faces],
       "slot": [SLOTS[f[ls]] for f in bm.faces], "part": [PARTS[f[lp]] for f in bm.faces],
       "groups": out_groups, "bones": data["bones"], "parents": data.get("parents"),
       "pointes": [v.index for v in (vR, vL, vRb)],
       "blender": bpy.app.version_string}
with open(dst, "w") as fh:
    json.dump(out, fh)
if blend:
    save_blend(blend)
log(f"sortie : {len(bm.verts)} sommets, {len(bm.faces)} triangles (entrée {n_in}) ; écrit : {dst}")
bm.free()
