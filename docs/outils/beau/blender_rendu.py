"""Rendus comparables du dragon dans Blender : caméra du jeu, lumière du jeu.

Lancer (sans fenêtre, réglages d'usine ; jamais -y / --enable-autoexec) :
    blender -b --factory-startup -P blender_rendu.py -- <travail.json>

travail.json = {"shots": [ {...}, ... ]}, un plan par image :
  glb        une image du dragon (.glb du mod ou refait par beau.py)
  texture    sa texture (PNG de l'atlas)
  cap        cap du dragon en degrés, comme le Lua (0 = est, 90 = sud)
  lumiere    lumière de la case [r, g, b] (jour = [1, 1, 1])
  cible      point visé, dans le repère du .glb (cases : +X avant, +Y haut, -Z gauche)
  ortho      largeur vue par la caméra, en cases (même valeur = même échelle)
  res        [largeur, hauteur] en pixels
  sortie     PNG RVBA (fond transparent)
  echant     échantillons par pixel (anticrénelage ; 16 par défaut)
  fond       (facultatif) incrustation : {"image", "boite": [x, y, l, h] (recadrage, pixels depuis le haut gauche),
             "place": [x, y] (coin haut gauche du rendu dans le recadrage), "gain": gain du rendu, un nombre ou
             [r, g, b] (étalonnage photo), "nuit": [r, g, b] (le décor aussi la nuit), "sortie": PNG RVB,
             "largeur": largeur finale (réduction)}

Caméra (style-pz.md § 7, docs/modele3d.md « Comment le jeu place le modèle ») : orthographique, 30° au-dessus de
l'horizon, regard vers le nord-ouest (45°) ; monde Blender : X = est, Y = nord, Z = haut ; 1 unité = 1 case.
Lumière (docs/modele3d.md « Lumière du jeu sur le modèle », basicEffect.frag) : couleur = texture ×
min(1, lumière de la case × (0,4 + 0,375 × max(0, n · l))), l = (0, 5, -2) dans le repère du .glb (elle tourne avec
le dragon), sans reflet ; les deux faces d'un triangle gardent la même normale. Les valeurs de la texture sont
multipliées telles quelles (comme le jeu, sans passage en lumière linéaire) : texture « Non-Color », sortie « Raw ».
"""
import json, math, sys
import bpy
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:]
job = json.load(open(argv[0]))

AMB, KEY = 0.4, 0.375
LG = (0.0, 5.0, -2.0)                       # repère du .glb
L_OBJ = (LG[0], -LG[2], LG[1])              # repère de l'objet dans Blender (import glTF : x, -z, y)
_n = math.sqrt(sum(c * c for c in L_OBJ))
L_OBJ = tuple(c / _n for c in L_OBJ)


def log(*a):
    print("[beau]", *a, flush=True)


def clear():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras):
        for x in list(coll):
            if x.users == 0:
                coll.remove(x)


def game_material(tex_path, light, expo=1.0):
    mat = bpy.data.materials.new("lumiere_du_jeu")
    mat.use_nodes = True
    nt = mat.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    N = nt.nodes.new
    L = nt.links.new
    out = N("ShaderNodeOutputMaterial")
    em = N("ShaderNodeEmission")
    img = N("ShaderNodeTexImage")
    im = bpy.data.images.load(tex_path, check_existing=True)
    im.colorspace_settings.name = "Non-Color"
    img.image = im
    img.interpolation = "Linear"
    img.extension = "EXTEND"
    geo = N("ShaderNodeNewGeometry")
    # normale vraie (Cycles la retourne vers la caméra sur les faces vues de dos : on la remet)
    s1 = N("ShaderNodeMath"); s1.operation = "MULTIPLY_ADD"; s1.inputs[1].default_value = -2.0; s1.inputs[2].default_value = 1.0
    L(geo.outputs["Backfacing"], s1.inputs[0])
    nflip = N("ShaderNodeVectorMath"); nflip.operation = "SCALE"
    L(geo.outputs["Normal"], nflip.inputs[0]); L(s1.outputs[0], nflip.inputs["Scale"])
    vt = N("ShaderNodeVectorTransform"); vt.vector_type = "NORMAL"; vt.convert_from = "WORLD"; vt.convert_to = "OBJECT"
    L(nflip.outputs["Vector"], vt.inputs[0])
    nn = N("ShaderNodeVectorMath"); nn.operation = "NORMALIZE"
    L(vt.outputs[0], nn.inputs[0])
    dt = N("ShaderNodeVectorMath"); dt.operation = "DOT_PRODUCT"; dt.inputs[1].default_value = L_OBJ
    L(nn.outputs["Vector"], dt.inputs[0])
    mx = N("ShaderNodeMath"); mx.operation = "MAXIMUM"; mx.inputs[1].default_value = 0.0
    L(dt.outputs["Value"], mx.inputs[0])
    k = N("ShaderNodeMath"); k.operation = "MULTIPLY_ADD"; k.inputs[1].default_value = KEY; k.inputs[2].default_value = AMB
    L(mx.outputs[0], k.inputs[0])
    kl = N("ShaderNodeVectorMath"); kl.operation = "SCALE"; kl.inputs[0].default_value = tuple(light)
    L(k.outputs[0], kl.inputs["Scale"])
    mn = N("ShaderNodeVectorMath"); mn.operation = "MINIMUM"; mn.inputs[1].default_value = (1.0, 1.0, 1.0)
    L(kl.outputs["Vector"], mn.inputs[0])
    col = N("ShaderNodeVectorMath"); col.operation = "MULTIPLY"
    L(img.outputs["Color"], col.inputs[0]); L(mn.outputs["Vector"], col.inputs[1])
    ex = N("ShaderNodeVectorMath"); ex.operation = "SCALE"; ex.inputs["Scale"].default_value = expo
    L(col.outputs["Vector"], ex.inputs[0])
    L(ex.outputs["Vector"], em.inputs["Color"])
    em.inputs["Strength"].default_value = 1.0
    L(em.outputs[0], out.inputs["Surface"])
    return mat


def setup_scene():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 0
    sc.cycles.use_adaptive_sampling = False
    sc.render.film_transparent = True
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.image_settings.color_depth = "8"
    sc.render.image_settings.compression = 90
    vs = sc.view_settings
    sc.display_settings.display_device = "sRGB"
    vs.view_transform = "Raw"           # valeurs écrites telles quelles (pas de courbe d'affichage)
    vs.look = "None"
    vs.exposure = 0.0
    vs.gamma = 1.0
    if sc.world is None:
        sc.world = bpy.data.worlds.new("monde")
    sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Strength"].default_value = 0.0
    return sc


def camera(sc, target, ortho, res):
    cam = bpy.data.cameras.new("camera_du_jeu")
    cam.type = "ORTHO"
    cam.ortho_scale = ortho
    cam.clip_start, cam.clip_end = 0.1, 400.0
    ob = bpy.data.objects.new("camera_du_jeu", cam)
    sc.collection.objects.link(ob)
    el, az = math.radians(30.0), math.radians(45.0)
    back = (math.cos(el) * math.sin(az), -math.cos(el) * math.cos(az), math.sin(el))   # vers le sud-est, en haut
    ob.location = tuple(target[i] + back[i] * 100.0 for i in range(3))
    ob.rotation_euler = (math.radians(60.0), 0.0, math.radians(45.0))
    sc.camera = ob
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    return ob


def glb_to_world(p, cap):
    """Point du repère .glb -> monde Blender, dragon au cap « cap » posé à l'origine."""
    x, y, z = p[0], -p[2], p[1]                      # import glTF (Y haut -> Z haut)
    a = -math.radians(cap)                            # cap du jeu (vers le sud) -> rotation autour de Z
    return (x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z)


def load_png(path):
    im = bpy.data.images.load(path, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    a = np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1]   # lignes du haut vers le bas
    bpy.data.images.remove(im)
    return a


def save_png(path, arr, alpha=False):
    h, w = arr.shape[:2]
    im = bpy.data.images.new("sortie", w, h, alpha=True)
    im.colorspace_settings.name = "Non-Color"
    rgba = np.ones((h, w, 4), dtype=np.float32)
    rgba[..., :arr.shape[2]] = arr
    im.pixels[:] = rgba[::-1].ravel()
    im.filepath_raw = path
    im.file_format = "PNG"
    sc = bpy.context.scene
    old = (sc.render.image_settings.color_mode, sc.render.image_settings.compression)
    sc.render.image_settings.color_mode = "RGBA" if alpha else "RGB"
    sc.render.image_settings.compression = 90
    im.save_render(path, scene=sc)
    sc.render.image_settings.color_mode, sc.render.image_settings.compression = old
    bpy.data.images.remove(im)


def resize(arr, w):
    """Réduction par moyenne de boîtes (facteur entier ou non) en numpy."""
    h0, w0 = arr.shape[:2]
    h = int(round(h0 * w / w0))
    ys = (np.arange(h + 1) * h0 / h).astype(int)
    xs = (np.arange(w + 1) * w0 / w).astype(int)
    c = np.cumsum(np.cumsum(np.pad(arr, ((1, 0), (1, 0), (0, 0))), axis=0), axis=1)
    s = c[ys[1:]][:, xs[1:]] - c[ys[:-1]][:, xs[1:]] - c[ys[1:]][:, xs[:-1]] + c[ys[:-1]][:, xs[:-1]]
    area = ((ys[1:] - ys[:-1])[:, None] * (xs[1:] - xs[:-1])[None, :])[..., None]
    return s / area


def compose(shot, render_path):
    f = shot["fond"]
    bg = load_png(f["image"])[..., :3]
    x0, y0, w, h = f["boite"]
    bg = bg[y0:y0 + h, x0:x0 + w].copy()
    light = np.array(shot["lumiere"], dtype=np.float32)
    if f.get("nuit"):
        bg = bg * np.array(f["nuit"], dtype=np.float32)
    dr = load_png(render_path)
    rgb, a = dr[..., :3] * np.array(f.get("gain", 1.0), dtype=np.float32), dr[..., 3:4]
    px, py = f["place"]
    rh, rw = rgb.shape[:2]
    ys0, xs0 = max(0, py), max(0, px)
    ys1, xs1 = min(h, py + rh), min(w, px + rw)
    sub = bg[ys0:ys1, xs0:xs1]
    rr = rgb[ys0 - py:ys1 - py, xs0 - px:xs1 - px]
    aa = a[ys0 - py:ys1 - py, xs0 - px:xs1 - px]
    bg[ys0:ys1, xs0:xs1] = sub * (1 - aa) + np.clip(rr, 0, 1) * aa
    if f.get("largeur"):
        bg = resize(bg, f["largeur"])
    save_png(f["sortie"], np.clip(bg, 0, 1))


sc = setup_scene()
for shot in job["shots"]:
    clear()
    bpy.ops.import_scene.gltf(filepath=shot["glb"])
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    mat = game_material(shot["texture"], shot.get("lumiere", (1, 1, 1)), shot.get("expo", 1.0))
    for ob in obs:
        ob.rotation_mode = "XYZ"
        ob.rotation_euler = (0.0, 0.0, -math.radians(shot["cap"]))
        ob.data.materials.clear()
        ob.data.materials.append(mat)
    cam = camera(sc, glb_to_world(shot["cible"], shot["cap"]), shot["ortho"], shot["res"])
    sc.cycles.samples = shot.get("echant", 16)
    sc.render.filepath = shot["sortie"]
    bpy.ops.render.render(write_still=True)
    log("rendu", shot["sortie"])
    if shot.get("fond"):
        compose(shot, shot["sortie"])
        log("incrustation", shot["fond"]["sortie"])
