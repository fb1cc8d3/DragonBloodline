"""Allège le maillage de liaison (pose de repos) du dragon dans Blender, AVANT de poser les images.

Lancer (sans fenêtre, sans réglages ni extensions de l'utilisateur ; jamais -y / --enable-autoexec) :
    blender -b --factory-startup -P blender_decimer.py -- <entrée.json> <sortie.json> [<fichier.blend>]

Entrée (écrite par leger_commun.py) : deux pièces, « dragon » et « selle », chacune avec ses sommets soudés
(position de liaison), ses triangles, les UV de chaque coin, le rôle (matière) de chaque face et les os et poids de
chaque sommet, et « protect » (1 = sommet d'une corne, d'une griffe, d'un œil ou de la gueule) ; « ratios » = réglage de
chaque pièce.
Pour chaque pièce : un objet Blender (une matière par rôle, une couche d'UV, un groupe de sommets par os), puis le
modificateur Decimate :
  - ratio (nombre) ou {"mode": "collapse", "ratio": r} : mode « Collapse » (erreur quadrique), symétrie sur l'axe x
    (le dragon est exactement symétrique dans sa pose de liaison : le côté droit garde les UV repliées du côté
    gauche), triangles ; Blender interpole les UV des coins et les poids des os des sommets fusionnés ; les sommets
    « protect » sont presque gardés (groupe de sommets du modificateur, facteur « protection », 100 par défaut) ;
  - {"mode": "planar", "angle": degrés} : mode « Planar » (fond les faces presque coplanaires sans franchir une
    couture d'UV ni un changement de matière : aucun sommet ne bouge), puis Triangulate.
Sortie : même format.
Le .blend (facultatif) garde les deux pièces allégées, pour les regarder ou les retoucher.
"""
import json, os, sys
import bpy
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # docs/outils : blend_propre
from blend_propre import save_blend   # noqa: E402  (sans le dossier personnel dans le .blend)

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
blend = argv[2] if len(argv) > 2 else None
data = json.load(open(src))

for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)

out = {"parts": {}, "blender": bpy.app.version_string}
for name, part in data["parts"].items():
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in part["verts"]], [], [tuple(f) for f in part["faces"]])
    me.validate(clean_customdata=False)
    uvl = me.uv_layers.new(name="UVMap")
    slots = sorted(set(part["slot"]))
    for s in slots:
        me.materials.append(bpy.data.materials.new("role_%d" % s))
    mat_of = {s: i for i, s in enumerate(slots)}
    for pi, poly in enumerate(me.polygons):
        poly.material_index = mat_of[part["slot"][pi]]
        for k, li in enumerate(poly.loop_indices):
            uvl.data[li].uv = part["uv"][pi][k]
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    groups = {}
    for vi, g in enumerate(part["groups"]):
        for j, w in g:
            vg = groups.get(j)
            if vg is None:
                vg = groups[j] = ob.vertex_groups.new(name="os_%d" % j)
            vg.add([vi], float(w), "REPLACE")
    n_in = len(me.polygons)
    spec = data["ratios"][name]
    if not isinstance(spec, dict):
        spec = {"mode": "collapse", "ratio": spec}
    mods = []
    if spec["mode"] == "collapse":
        # erreur quadrique : fusionne des arêtes jusqu'à ne garder que « ratio » des triangles
        mod = ob.modifiers.new("allege", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = float(spec["ratio"])
        mod.use_symmetry = True
        mod.symmetry_axis = "X"
        mod.use_collapse_triangulate = True
        if any(part.get("protect", [])):
            # groupe « simplifiable » : 0 sur les cornes, griffes, yeux et gueule, 1 ailleurs ; facteur 100 : le coût
            # d'une fusion qui touche une pièce protégée est multiplié par 1 + (2 - poids des deux bouts) x 100
            vg = ob.vertex_groups.new(name="simplifiable")
            for vi, pr in enumerate(part["protect"]):
                vg.add([vi], 0.0 if pr else 1.0, "REPLACE")
            mod.vertex_group = "simplifiable"
            mod.vertex_group_factor = float(spec.get("protection", 100.0))
        mods.append(mod)
    else:
        # « planar » : fond les faces presque coplanaires (écart < angle), sans passer les coutures d'UV ni les
        # changements de matière ; la forme ne bouge pas (aucun sommet déplacé), puis triangles
        mod = ob.modifiers.new("allege", "DECIMATE")
        mod.decimate_type = "DISSOLVE"
        mod.angle_limit = __import__("math").radians(float(spec["angle"]))
        mod.delimit = {"UV", "MATERIAL"}
        mod.use_dissolve_boundaries = False
        mods.append(mod)
        tri = ob.modifiers.new("triangles", "TRIANGULATE")
        tri.quad_method = "BEAUTY"
        tri.ngon_method = "BEAUTY"
        mods.append(tri)
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    m2 = bpy.data.meshes.new_from_object(ev, preserve_all_data_layers=True, depsgraph=dg)
    names = [vg.name for vg in ob.vertex_groups]
    verts = [list(v.co) for v in m2.vertices]
    vgroups = [[[int(names[g.group][3:]), g.weight] for g in v.groups if g.weight > 0 and names[g.group].startswith("os_")]
               for v in m2.vertices]
    uv2 = m2.uv_layers[0].data
    faces, uvs, sl = [], [], []
    for poly in m2.polygons:
        vs = list(poly.vertices)
        ls = list(poly.loop_indices)
        for k in range(1, len(vs) - 1):          # (déjà des triangles ; un polygone resté serait coupé en éventail)
            idx = (0, k, k + 1)
            faces.append([vs[i] for i in idx])
            uvs.append([list(uv2[ls[i]].uv) for i in idx])
            sl.append(slots[poly.material_index])
    out["parts"][name] = {"verts": verts, "faces": faces, "uv": uvs, "slot": sl, "groups": vgroups,
                          "triangles_avant": n_in, "triangles_apres": len(faces)}
    # le .blend garde la pièce allégée à la place de l'objet d'origine
    for m_ in mods:
        ob.modifiers.remove(m_)
    ob.data = m2
    print("pièce %s : %d -> %d triangles, %d sommets" % (name, n_in, len(faces), len(verts)))

with open(dst, "w") as fh:
    json.dump(out, fh)
if blend:
    save_blend(blend)
