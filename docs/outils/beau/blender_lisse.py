"""Version « Lisse » : subdivise une fois le maillage du dragon (pose de liaison) dans Blender, même squelette.

Lancer (sans fenêtre, réglages d'usine ; jamais -y / --enable-autoexec) :
    blender -b --factory-startup -P blender_lisse.py -- <entrée.json> <sortie.json> [<fichier.blend>] [--garder 0.5]

Entrée / sortie (beau_commun.export_source, ou la sortie d'un autre script de ce dossier) : sommets soudés en pose de
liaison (repère du fichier source : +Y haut, +Z avant, +X gauche), faces, rôle (« slot ») et pièce (« part ») de chaque
face, os et poids de chaque sommet (« groups »).

Ce que fait le script :
  - un objet, un groupe de sommets par os, rôle et pièce gardés en attributs de face ;
  - plis vifs (« crease ») là où la forme doit rester nette : arêtes partagées par plus de deux faces (attache des
    membranes aux os des ailes), sommets des pointes (cornes, griffes : bout et arêtes gardés, la pointe ne
    rétrécit pas ; et les sommets « pointes » de l'entrée) ; bords libres des membranes lissés, coins gardés
    (« Preserve Corners ») ;
  - modificateur Subdivision Surface (Catmull-Clark, 1 niveau, surface limite) appliqué : chaque triangle devient
    3 quadrilatères (6 triangles) ; Blender interpole les poids des os ;
  - triangles (« Beauty ») ; --garder r (facultatif) : modificateur Decimate « Collapse » (symétrie gauche / droite)
    qui ne garde que r des triangles, pour un dragon lisse mais moins lourd ;
  - sortie au même format (rôles et pièces par face, poids par sommet ; 4 os au plus par sommet, normalisés par
    beau_commun.dragon_from) ; le .blend garde l'objet pour le regarder ou le retoucher.
"""
import json, os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # docs/outils : blend_propre
from blend_propre import save_blend   # noqa: E402  (sans le dossier personnel dans le .blend)
import bmesh

argv = sys.argv[sys.argv.index("--") + 1:]
keep = None
if "--garder" in argv:
    i = argv.index("--garder")
    keep = float(argv[i + 1])
    del argv[i:i + 2]
src, dst = argv[0], argv[1]
blend = argv[2] if len(argv) > 2 else None
data = json.load(open(src))


def log(*a):
    print("[beau]", *a, flush=True)


for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

SLOTS = sorted(set(data["slot"]))
PARTS = sorted(set(data["part"]))
me = bpy.data.meshes.new("dragon")
me.from_pydata([tuple(v) for v in data["verts"]], [], [tuple(f) for f in data["faces"]])
me.validate(clean_customdata=False)
if len(me.polygons) != len(data["faces"]):
    raise RuntimeError("faces perdues à la création du maillage")
a_slot = me.attributes.new("slot_id", "INT", "FACE")
a_part = me.attributes.new("part_id", "INT", "FACE")
a_slot.data.foreach_set("value", [SLOTS.index(s) for s in data["slot"]])
a_part.data.foreach_set("value", [PARTS.index(p) for p in data["part"]])
ob = bpy.data.objects.new("dragon", me)
bpy.context.scene.collection.objects.link(ob)
groups = {}
for vi, g in enumerate(data["groups"]):
    for name, w in g:
        vg = groups.get(name) or ob.vertex_groups.new(name=name)
        groups[name] = vg
        vg.add([vi], float(w), "REPLACE")

# plis vifs
pointy = {SLOTS.index(s) for s in ("horn", "claw") if s in SLOTS}
slot_of = [SLOTS.index(s) for s in data["slot"]]
vert_slots = [set() for _ in me.vertices]
for p in me.polygons:
    for v in p.vertices:
        vert_slots[v].add(slot_of[p.index])
edge_faces = {}
for p in me.polygons:
    for ek in p.edge_keys:
        edge_faces.setdefault(ek, []).append(p.index)
ce = me.attributes.get("crease_edge") or me.attributes.new("crease_edge", "FLOAT", "EDGE")
cv = me.attributes.get("crease_vert") or me.attributes.new("crease_vert", "FLOAT", "POINT")
ev = []
n_nm = 0
for e in me.edges:
    fs = edge_faces.get(tuple(sorted(e.vertices)), [])
    sharp = len(fs) > 2
    n_nm += sharp
    ev.append(1.0 if sharp else 0.0)
ce.data.foreach_set("value", ev)
# pointes : sommets qui n'appartiennent qu'à des faces de corne ou de griffe
vv = [1.0 if (s and s <= pointy) else 0.0 for s in vert_slots]
for i in data.get("pointes", []):           # pointes signalées par le script précédent (fer de lance de la queue)
    vv[i] = 1.0
cv.data.foreach_set("value", vv)
log(f"entrée : {len(me.vertices)} sommets, {len(me.polygons)} faces ; {n_nm} arêtes à plus de 2 faces (pli vif), "
    f"{int(sum(vv))} sommets de pointe")

mod = ob.modifiers.new("lisse", "SUBSURF")
mod.subdivision_type = "CATMULL_CLARK"
mod.levels = mod.render_levels = 1
mod.use_creases = True
mod.use_limit_surface = True
mod.boundary_smooth = "PRESERVE_CORNERS"
mod.uv_smooth = "NONE"
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.modifier_apply(modifier="lisse")

bm = bmesh.new()
bm.from_mesh(ob.data)
bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
bm.to_mesh(ob.data)
bm.free()
if keep:
    dec = ob.modifiers.new("allege", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = keep
    dec.use_symmetry = True
    dec.symmetry_axis = "X"
    dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="allege")
me = ob.data
log(f"sortie : {len(me.vertices)} sommets, {len(me.polygons)} triangles")

names = {vg.index: vg.name for vg in ob.vertex_groups}
out_groups = []
for v in me.vertices:
    g = sorted(((names[x.group], x.weight) for x in v.groups if x.weight > 1e-5), key=lambda t: -t[1])[:4]
    if not g:
        raise RuntimeError(f"sommet {v.index} sans os")
    out_groups.append([[n, w] for n, w in g])
sl = [0] * len(me.polygons)
pa = [0] * len(me.polygons)
me.attributes["slot_id"].data.foreach_get("value", sl)
me.attributes["part_id"].data.foreach_get("value", pa)
out = {"verts": [list(v.co) for v in me.vertices],
       "faces": [list(p.vertices) for p in me.polygons],
       "slot": [SLOTS[i] for i in sl], "part": [PARTS[i] for i in pa],
       "groups": out_groups, "bones": data.get("bones"), "parents": data.get("parents"),
       "blender": bpy.app.version_string}
with open(dst, "w") as fh:
    json.dump(out, fh)
if blend:
    save_blend(blend)
log(f"écrit : {dst}")
