"""Cuit la lumière douce, l'occlusion ambiante et le relief des écailles dans la texture du dragon (Blender, Cycles).

Lancer (sans fenêtre, réglages d'usine ; jamais -y / --enable-autoexec) :
    blender -b --factory-startup -P blender_cuisson.py -- <rig.json> <relief.png> <dossier de sortie>
                                                          [--albedo <albedo.png>] [--blend <fichier.blend>]

rig.json (beau_commun.rig_mesh_json) : le maillage du jeu (dragon + selle) en pose de liaison, avec ses normales,
les UV de l'atlas (sens glTF : 0, 0 = haut gauche de l'image) et « wing » (face d'aile).
relief.png : la peinture de dragon_peinture.py en gris (écailles, plaques du ventre, veines, anneaux des cornes,
grain du cuir ; clair = bosse), à la taille de la texture voulue.

Sorties (dans le dossier) : ombre.u8 et relief.u8, les deux cartes cuites (octets bruts, une ligne après l'autre en
partant du haut de l'image) : ombre = ao × 255, relief = (relief borné - R_MIN) / (R_MAX - R_MIN) × 255 ;
cuisson.json : taille, formule (constantes ci-dessous), version de Blender, échantillons. beau_commun.bake_maps en
fait des PNG et make_dragon3d.baked_light les applique à chaque robe (même formule qu'en 3, sans Blender).
--albedo : la peinture SANS occlusion ; écrit aussi texture.png = albedo × lumière (3), pour les maquettes.

Le jeu ne lit qu'une texture (basicEffect.frag : ni normal map, ni reflet, ni AO ; blender.md « Les couches de
texture ») : on cuit donc dans la couleur, comme le demande style-pz.md § 5.
  1. Ciel et occlusion (cuisson « Diffuse », direct + indirect, sans la couleur ; diffus gris 40 % pour le
     rebond) : ciel doux qui vient d'en haut, éclairement d'une face libre 0,96 de côté, 1,08 dessus, 0,84 dessous
     (« dessus +8 à +12 %, dessous -15 % ») ; creux, dessous du cou, entre les pattes, sous la selle plus sombres.
     Le corps et la selle sont cuits SANS les ailes (elles bougent d'une image à l'autre, comme l'occlusion de
     dragon_peinture.py) ; les ailes avec tout le reste, sous un ciel moins orienté (on voit leurs deux faces).
  2. Relief (cuisson « Emit ») : la normale bosselée par relief.png (nœud Bump) comparée à la normale lisse, sous
     une lumière douce d'en haut, de l'avant et de la gauche (45°) : chaque écaille a un bord éclairé et un bord dans
     l'ombre, la lumière plate du jeu ne le ferait pas (relief = 1 + K (n_bosse · l - n · l)).
  3. Texture = albedo × E0 × teinte(ao) × relief : E0 = le ciel sans obstacle pour la normale du pixel (cuisson
     « Normal », repère de l'objet), ao = E / E0 (part du ciel vue, rebond compris), teinte(ao) = la même courbe que
     l'occlusion de dragon_peinture.py (0,45 + 0,55 ao^1,2, ombres un peu plus chaudes), relief borné à
     [0,75 ; 1,25] ; valeurs multipliées telles quelles (comme le jeu) ; marges de l'atlas remplies par dilatation.
"""
import math, json, sys, time
import bpy
import numpy as np

import os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # docs/outils : blend_propre
from blend_propre import save_blend   # noqa: E402  (sans le dossier personnel dans le .blend)

argv = sys.argv[sys.argv.index("--") + 1:]
opts = {}
for key in ("--albedo", "--blend"):
    if key in argv:
        i = argv.index(key)
        opts[key] = argv[i + 1]
        del argv[i:i + 2]
rig_path, relief_path, out_dir = argv[:3]
albedo_path, blend_path = opts.get("--albedo"), opts.get("--blend")
os.makedirs(out_dir, exist_ok=True)

SKY_A, SKY_B = 0.96, 0.18          # ciel : a + b * (hauteur de la direction) ; E(n) = a + 2/3 b n_z
SKY_B_AILES = 0.06
BUMP_DIST = 0.04                   # unités du modèle source (une écaille du dos : 0,11 ; 1 case = 1,17 unité)
K_RELIEF = 1.0
L_RELIEF = (0.5, -0.5, 1.0)        # Blender : +Z haut, -Y avant, +X gauche du dragon
SAMPLES = 96
E_MIN, E_MAX = 0.40, 1.12
R_MIN, R_MAX = 0.75, 1.25


def log(*a):
    print("[beau]", *a, flush=True)


t0 = time.time()
for ob in list(bpy.data.objects):
    bpy.data.objects.remove(ob, do_unlink=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "METAL"
    prefs.get_devices()
    gpus = [d for d in prefs.devices if d.type == "METAL"]
    for d in prefs.devices:
        d.use = d.type == "METAL"
    sc.cycles.device = "GPU" if gpus else "CPU"
except Exception:
    sc.cycles.device = "CPU"
sc.cycles.samples = SAMPLES
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 2
sc.cycles.diffuse_bounces = 1
sc.cycles.glossy_bounces = 0
sc.cycles.transmission_bounces = 0
sc.cycles.transparent_max_bounces = 0

data = json.load(open(rig_path))
relief = bpy.data.images.load(relief_path)
relief.colorspace_settings.name = "Non-Color"
W, H = relief.size


def to_blender(p):
    return (p[0], -p[2], p[1])        # source : +Y haut, +Z avant -> Blender : +Z haut, -Y avant


def make_object(name, which):
    fids = [i for i, w in enumerate(data["wing"]) if w == which]
    used = sorted(set(v for i in fids for v in data["faces"][i]))
    remap = {v: k for k, v in enumerate(used)}
    me = bpy.data.meshes.new(name)
    me.from_pydata([to_blender(data["verts"][v]) for v in used], [],
                   [tuple(remap[v] for v in data["faces"][i]) for i in fids])
    me.validate(clean_customdata=False)
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = used[me.loops[li].vertex_index]
            u, vv = data["uv"][v]
            uvl.data[li].uv = (u, 1.0 - vv)
    me.shade_smooth()
    # normales des sommets du jeu (lissées par groupe dans make_dragon3d), en normales personnalisées
    me.normals_split_custom_set_from_vertices([to_blender(data["normals"][v]) for v in used])
    ob = bpy.data.objects.new(name, me)
    sc.collection.objects.link(ob)
    return ob


def _target_node(nt, target):
    tg = nt.nodes.new("ShaderNodeTexImage")
    tg.image = target
    nt.nodes.active = tg
    tg.select = True


def mat_sky(name, target):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bs = nt.nodes.new("ShaderNodeBsdfDiffuse")
    bs.inputs["Color"].default_value = (0.4, 0.4, 0.4, 1.0)
    nt.links.new(bs.outputs[0], out.inputs["Surface"])
    _target_node(nt, target)
    return mat


def mat_relief(name, target):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    N, Lk = nt.nodes.new, nt.links.new
    out = N("ShaderNodeOutputMaterial")
    em = N("ShaderNodeEmission")
    rel = N("ShaderNodeTexImage"); rel.image = relief; rel.interpolation = "Cubic"
    bump = N("ShaderNodeBump")
    bump.inputs["Distance"].default_value = BUMP_DIST
    bump.inputs["Strength"].default_value = 1.0
    Lk(rel.outputs["Color"], bump.inputs["Height"])
    geo = N("ShaderNodeNewGeometry")
    ln = math.sqrt(sum(c * c for c in L_RELIEF))
    lv = tuple(c / ln for c in L_RELIEF)
    d1 = N("ShaderNodeVectorMath"); d1.operation = "DOT_PRODUCT"; d1.inputs[1].default_value = lv
    d0 = N("ShaderNodeVectorMath"); d0.operation = "DOT_PRODUCT"; d0.inputs[1].default_value = lv
    Lk(bump.outputs["Normal"], d1.inputs[0])
    Lk(geo.outputs["Normal"], d0.inputs[0])
    sub = N("ShaderNodeMath"); sub.operation = "SUBTRACT"
    Lk(d1.outputs["Value"], sub.inputs[0]); Lk(d0.outputs["Value"], sub.inputs[1])
    ma = N("ShaderNodeMath"); ma.operation = "MULTIPLY_ADD"
    ma.inputs[1].default_value = K_RELIEF; ma.inputs[2].default_value = 1.0
    Lk(sub.outputs[0], ma.inputs[0])
    Lk(ma.outputs[0], em.inputs["Strength"])
    em.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    Lk(em.outputs[0], out.inputs["Surface"])
    _target_node(nt, target)
    return mat


def sky(b):
    if sc.world is None:
        sc.world = bpy.data.worlds.new("ciel")
    w = sc.world
    w.use_nodes = True
    nt = w.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    mr = nt.nodes.new("ShaderNodeMath"); mr.operation = "MULTIPLY_ADD"
    mr.inputs[1].default_value = b; mr.inputs[2].default_value = SKY_A
    bg = nt.nodes.new("ShaderNodeBackground")
    out = nt.nodes.new("ShaderNodeOutputWorld")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Z"], mr.inputs[0])
    nt.links.new(mr.outputs[0], bg.inputs["Strength"])
    bg.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(bg.outputs[0], out.inputs["Surface"])


def target(name):
    im = bpy.data.images.new(name, W, H, alpha=True, float_buffer=True)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(np.full(W * H * 4, -1.0, dtype=np.float32))
    return im


def bake(ob, others_visible, kind, mat):
    bk = sc.render.bake
    bk.normal_space = "OBJECT"
    bk.normal_r, bk.normal_g, bk.normal_b = "POS_X", "POS_Y", "POS_Z"
    for o in sc.objects:
        o.select_set(o is ob)
        o.hide_render = not (o is ob or others_visible)
    ob.data.materials.clear()
    ob.data.materials.append(mat)
    bpy.context.view_layer.objects.active = ob
    bk.use_pass_direct, bk.use_pass_indirect, bk.use_pass_color = True, True, False
    bk.margin = 0
    bk.use_clear = False
    bk.target = "IMAGE_TEXTURES"
    bpy.ops.object.bake(type=kind)


def arr(im):
    a = np.empty(W * H * 4, dtype=np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(H, W, 4)


def merged(t1, t2, ch=0):
    a, b = arr(t1)[..., ch], arr(t2)[..., ch]
    E = np.where(a >= 0, a, np.where(b >= 0, b, np.nan))
    for _ in range(16):          # marges : dilatation (moyenne des voisins déjà remplis), puis moyenne
        miss = np.isnan(E)
        if not miss.any():
            break
        pad = np.pad(E, 1, constant_values=np.nan)
        stack = np.stack([pad[1 + dy:H + 1 + dy, 1 + dx:W + 1 + dx] for dy in (-1, 0, 1) for dx in (-1, 0, 1)])
        cnt = np.sum(~np.isnan(stack), axis=0)
        mean = np.where(cnt > 0, np.nansum(stack, axis=0) / np.maximum(cnt, 1), np.nan)
        E = np.where(miss, mean, E)
    cov = (a >= 0) | (b >= 0)
    return np.where(np.isnan(E), np.nanmean(E), E), cov


corps = make_object("corps_et_selle", 0)
ailes = make_object("ailes", 1)
tc_, ta_ = target("ciel_corps"), target("ciel_ailes")
sky(SKY_B)
bake(corps, False, "DIFFUSE", mat_sky("ciel_corps", tc_))
sky(SKY_B_AILES)
bake(ailes, True, "DIFFUSE", mat_sky("ciel_ailes", ta_))
log(f"ciel et occlusion cuits ({time.time() - t0:.0f} s, {sc.cycles.device})")
rc_, ra_ = target("relief_corps"), target("relief_ailes")
sc.cycles.samples = 16
bake(corps, True, "EMIT", mat_relief("relief_corps", rc_))
bake(ailes, True, "EMIT", mat_relief("relief_ailes", ra_))
log(f"relief cuit ({time.time() - t0:.0f} s)")
nc_, na_ = target("normale_corps"), target("normale_ailes")
bake(corps, True, "NORMAL", mat_sky("normale_corps", nc_))
bake(ailes, True, "NORMAL", mat_sky("normale_ailes", na_))

E, cov = merged(tc_, ta_)
R, _ = merged(rc_, ra_)
log(f"pixels cuits {cov.mean() * 100:.1f} % ; ciel : moyenne {E[cov].mean():.3f}, p5 {np.percentile(E[cov], 5):.3f}, "
    f"p95 {np.percentile(E[cov], 95):.3f} ; relief : p5 {np.percentile(R[cov], 5):.3f}, p95 {np.percentile(R[cov], 95):.3f}")
nz, _ = merged(nc_, na_, ch=2)                      # composante haute de la normale (0..1 -> -1..1)
nz = nz * 2.0 - 1.0
wing_px = (arr(na_)[..., 0] >= 0) & ~(arr(nc_)[..., 0] >= 0)
E0 = SKY_A + 2.0 / 3.0 * np.where(wing_px, SKY_B_AILES, SKY_B) * nz
ao = np.clip(E / E0, 0.0, 1.0)
log(f"part du ciel vue (ao) : moyenne {ao[cov].mean():.3f}, p10 {np.percentile(ao[cov], 10):.3f}, "
    f"p50 {np.percentile(ao[cov], 50):.3f}")
# cartes cuites : octets bruts, lignes du haut de l'image vers le bas (Blender range ses pixels depuis le bas)
Rb = np.clip(R, R_MIN, R_MAX)
np.round(ao[::-1] * 255.0).astype(np.uint8).tofile(os.path.join(out_dir, "ombre.u8"))
np.round((Rb[::-1] - R_MIN) / (R_MAX - R_MIN) * 255.0).astype(np.uint8).tofile(os.path.join(out_dir, "relief.u8"))
with open(os.path.join(out_dir, "cuisson.json"), "w") as fh:
    json.dump({"largeur": W, "hauteur": H, "blender": bpy.app.version_string, "echantillons": SAMPLES,
               "formule": {"ciel_a": SKY_A, "ciel_b": SKY_B, "ciel_b_ailes": SKY_B_AILES, "e0_min": E_MIN,
                           "e0_max": E_MAX, "relief_min": R_MIN, "relief_max": R_MAX},
               "pixels_cuits": round(float(cov.mean()), 4), "ao_moyenne": round(float(ao[cov].mean()), 4)},
              fh, indent=1)
log(f"cartes écrites : {out_dir} ({W} x {H}, {time.time() - t0:.0f} s)")

sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGB"
sc.render.image_settings.color_depth = "8"
sc.render.image_settings.compression = 100
sc.display_settings.display_device = "sRGB"
sc.view_settings.view_transform = "Raw"
sc.view_settings.look = "None"


def save(name, pix, path):
    im = bpy.data.images.new(name, W, H, alpha=False)
    im.colorspace_settings.name = "Non-Color"
    im.pixels.foreach_set(pix.ravel())
    im.save_render(path, scene=sc)


if albedo_path:                              # maquettes : la texture complète, calculée ici
    albedo = bpy.data.images.load(albedo_path)
    albedo.colorspace_settings.name = "Non-Color"
    k = 0.45 + 0.55 * ao ** 1.2
    fac = np.clip(E0, E_MIN, E_MAX)[..., None] * np.stack([k, k * (0.93 + 0.07 * ao), k * (0.88 + 0.12 * ao)],
                                                          axis=-1)
    fac *= Rb[..., None]
    outp = np.ones((H, W, 4), dtype=np.float32)
    outp[..., :3] = np.clip(arr(albedo)[..., :3] * fac, 0.0, 1.0)
    save("texture_cuite", outp, os.path.join(out_dir, "texture.png"))
    log(f"texture écrite : {os.path.join(out_dir, 'texture.png')}")
if blend_path:
    for o in sc.objects:
        o.hide_render = False
    corps.data.materials.clear(); corps.data.materials.append(bpy.data.materials["ciel_corps"])
    ailes.data.materials.clear(); ailes.data.materials.append(bpy.data.materials["ciel_ailes"])
    save_blend(blend_path)
