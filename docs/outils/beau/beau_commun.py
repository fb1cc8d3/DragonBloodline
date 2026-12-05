"""Dragon « plus beau » (étude après la 0.6.2, dans le mod depuis la 0.7) : ce qui est commun aux scripts de
docs/outils/beau/.

Python standard. Importe make_dragon3d.py et dragon_peinture.py du dépôt (sans les modifier) :
  - export_source : le maillage du dragon de bocdagla en pose de liaison (sommets soudés, faces, rôle et pièce de
    chaque face, os et poids de chaque sommet, position des os) en JSON, pour Blender ;
  - dragon_from : relit un maillage retravaillé par Blender (make_dragon3d.retouched_dragon : même squelette, mêmes
    animations) ; make_dragon3d.Rig refait alors tout comme pour le mod : rôles des faces, selle collée à la
    nouvelle peau, atlas d'UV, normales lissées, points de selle et de gueule, images posées ;
  - peinture : la texture de make_dragon3d (dragon_peinture.py) à la taille voulue, sans l'occlusion (elle est
    cuite par Blender, blender_cuisson.py), plus une carte de relief peinte avec les mêmes écailles ;
  - bake_maps : la cuisson Blender, rangée comme make_dragon3d.baked_light la lit (cartes PNG + cuisson.json) ;
  - images posées (.glb comme le mod) et mesures (triangles, sommets, octets des 59 images).
Le premier argument de la ligne de commande doit être le dossier du dépôt.
"""
import json, os, sys

REPO = os.path.abspath(sys.argv[1])
sys.path.insert(0, REPO)
import make_dragon3d as M      # noqa: E402
import dragon_peinture as P    # noqa: E402
import robes_def as RD         # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
MOD42 = os.path.join(REPO, "mod", "Contents", "mods", "DragonBloodline", "42")
MEDIA = os.path.join(MOD42, "media")
SADDLE_SLOTS = ("leather", "strap", "steel", "blanket", "trim", "seat", "dark")

_D = {}


def source():
    """Le dragon de bocdagla (lu une fois)."""
    if "d" not in _D:
        _D["d"] = M.Dragon(M.SRC_GLB)
    return _D["d"]


def rest_positions(d):
    W = d.world(d.pose(None, 0))
    jm = d.joint_mats(W)
    return [M.xf(M.blend(jm, j, w), p) for p, j, w in zip(d.pos, d.joints, d.weights)]


# ---------------------------------------------------------------- vers Blender et retour
def export_source(path, d=None):
    """Maillage du dragon (sans selle : Rig la refait sur la peau) en pose de liaison, sommets soudés comme
    Rig.build_mesh (position, os, poids) ; repère du fichier source (+Y haut, +Z avant, +X gauche)."""
    d = d or source()
    rest = rest_positions(d)
    slots, parts, dom = M.classify_faces(d, rest)
    weld, verts, groups, src = {}, [], [], []
    for i, p in enumerate(d.pos):
        k = (tuple(round(x, 5) for x in p), tuple(d.joints[i]), tuple(round(w, 5) for w in d.weights[i]))
        if k not in weld:
            weld[k] = len(verts)
            verts.append(list(p))
            groups.append([[d.jname[j], w] for j, w in zip(d.joints[i], d.weights[i]) if w > 0])
        src.append(weld[k])
    faces = [[src[i] for i in f] for f in d.faces]
    bones = {}
    for k, j in enumerate(d.skin_joints):
        m = M.inv_affine(d.ibm[k])
        bones[d.names[j]] = [m[12], m[13], m[14]]
    data = {"verts": verts, "faces": faces, "slot": [M.SLOTS[s] for s in slots], "part": parts,
            "groups": groups, "bones": bones, "parents": {d.names[c]: d.names[p] for c, p in d.parent.items()}}
    with open(path, "w") as fh:
        json.dump(data, fh)
    return data


def dragon_from(data, d=None):
    """Dragon source retravaillé : mêmes os, mêmes animations ; sommets, faces, poids et rôles venus de Blender."""
    return M.retouched_dragon(d or source(), data)


def rig_of(d):
    return M.Rig(d)


def rig_mesh_json(rig, path):
    """Maillage final (dragon + selle) en pose de liaison, avec les UV de l'atlas : pour la cuisson Blender.
    UV au sens glTF (0, 0 = coin haut gauche de l'image)."""
    nd = rig.n_dragon_faces
    dpart = rig.paint["dpart"]
    faces = []
    for f in rig.faces:     # sens des faces : celui de la normale des sommets (le jeu dessine les deux faces)
        a, b, c = (rig.vsrc[i][0] for i in f)
        g = M.cross(M.vsub(b, a), M.vsub(c, a))
        n = [sum(rig.vsrc[i][1][k] for i in f) for k in range(3)]
        faces.append(list(f) if M.dot(g, n) >= 0 else [f[0], f[2], f[1]])
    data = {"verts": [list(v[0]) for v in rig.vsrc], "normals": [list(v[1]) for v in rig.vsrc],
            "uv": [list(u) for u in rig.uv], "faces": faces,
            "slot": [M.SLOTS[s] for s in rig.face_slots],
            "wing": [1 if (i < nd and dpart[i] == "wing") else 0 for i in range(len(rig.faces))]}
    with open(path, "w") as fh:
        json.dump(data, fh)


# ---------------------------------------------------------------- images posées
def all_frames(d, rig):
    """Les 59 images (comme le mod), au repère du jeu."""
    raw, info = M.build_frames(d, rig)
    fr, ref = M.normalise(rig, raw)
    return fr, info


def write_glb(path, frame, rig):
    data = M.glb_bytes(frame.name, frame.pos, frame.nrm, rig.uv, rig.faces)
    with open(path, "wb") as fh:
        fh.write(data)
    return M.check_glb(path, frame.pos, rig.faces)


def frame_bytes(frames, rig):
    """Octets des .glb de toutes les images (sans les écrire)."""
    return sum(len(M.glb_bytes(f.name, f.pos, f.nrm, rig.uv, rig.faces)) for a in frames for f in frames[a])


def frame_points(fr):
    """Points du Lua de chaque image (selle et gueule, repère du contrat : cases avant, cases gauche, étages)."""
    out = {}
    for a, lst in fr.items():
        for f in lst:
            out[f.name] = {"selle": M.contract_point(f.saddle), "gueule": M.contract_point(f.mouth)}
    return out


# ---------------------------------------------------------------- peinture (Python, dragon_peinture.py)
# Carte de relief : la peinture du mod avec une palette grise (mêmes écailles, mêmes plaques du ventre, mêmes veines
# et anneaux) ; clair = bosse, sombre = creux. Sert à Blender (nœud Bump) pour cuire le relief dans la texture.
G0 = (200, 200, 200)
RELIEF = {k: G0 for k in P.PALETTE_ROUILLE}
RELIEF.update(ventre_creux=(120, 120, 120), veine=(244, 244, 244), dos=G0, sombre=(150, 150, 150))


def paint_maps(rig, W, H, palettes, log=print):
    """Peint la texture (et la carte de relief) sur l'atlas du rig, à W x H pixels (mêmes UV : l'atlas est mis à
    l'échelle), SANS occlusion ambiante (Blender la cuit). palettes = {nom: palette} ; renvoie {nom: octets RVB}."""
    k = W / M.TEX_W
    if abs(H / M.TEX_H - k) > 1e-9:
        raise ValueError("même rapport largeur / hauteur que l'atlas du mod")
    pt = M.scaled_paint(rig, k)
    prep = P.prepare_texture(pt, W, H, int(round(M.UV_PAD * k)), log=log, occlusion=False)
    return {name: P.paint_texture(pt, prep, pal, log=log) for name, pal in palettes.items()}


def bake_maps(rig, W, H, work, out_dir, albedo=None, blend=None, log=print):
    """Cuisson Blender (blender_cuisson.py) pour l'atlas du rig, à W x H pixels : relief peint (palette grise),
    lumière douce et occlusion cuites ; écrit dans out_dir ce que lit make_dragon3d.baked_light : cuisson_ombre.png,
    cuisson_relief.png (gris 8 bits) et cuisson.json (empreinte de l'atlas, formule, version de Blender).
    work : dossier des fichiers de passage (rig.json, relief.png, octets bruts). albedo : chemin d'une peinture sans
    occlusion, pour que Blender écrive aussi la texture complète (work/texture.png, maquettes)."""
    os.makedirs(work, exist_ok=True)
    os.makedirs(out_dir, exist_ok=True)
    rel = os.path.join(work, "relief.png")
    write_rgb(rel, W, H, paint_maps(rig, W, H, {"relief": RELIEF}, log=log)["relief"])
    mj = os.path.join(work, "rig.json")
    rig_mesh_json(rig, mj)
    extra = (["--albedo", albedo] if albedo else []) + (["--blend", blend] if blend else [])
    blender("blender_cuisson.py", mj, rel, work, *extra, log=log)
    info = json.load(open(os.path.join(work, "cuisson.json")))
    if (info["largeur"], info["hauteur"]) != (W, H):
        raise RuntimeError("cuisson : taille inattendue")
    cartes = {}
    for key in ("ombre", "relief"):
        raw = open(os.path.join(work, key + ".u8"), "rb").read()
        if len(raw) != W * H:
            raise RuntimeError(f"cuisson : carte {key} incomplète")
        cartes[key] = f"cuisson_{key}.png"
        with open(os.path.join(out_dir, cartes[key]), "wb") as fh:
            fh.write(P.png_bytes(W, H, raw, ch=1))
    out = {"atlas": M.atlas_fingerprint(rig), "cartes": cartes, "largeur": W, "hauteur": H,
           "formule": info["formule"], "blender": info["blender"], "echantillons": info["echantillons"],
           "pixels_cuits": info["pixels_cuits"], "ao_moyenne": info["ao_moyenne"],
           "fait_par": "docs/outils/beau/blender_cuisson.py (Cycles), cartes : beau_commun.bake_maps"}
    with open(os.path.join(out_dir, "cuisson.json"), "w") as fh:
        json.dump(out, fh, indent=1, ensure_ascii=False)
        fh.write("\n")
    return out


def robe_palettes():
    """Palette de chaque robe du mod (lettre -> (palette, nom de texture))."""
    out = {}
    for letter, rid, tname in RD.ROBES_JEU:
        out[letter] = (P.PALETTE_ROUILLE if letter == "R" else RD.palette(rid), tname)
    return out


def write_rgb(path, W, H, rgb):
    P.write_png_rgb(path, W, H, rgb)


# ---------------------------------------------------------------- Blender
def blender(script, *args, log=print):
    """Lance un script Blender sans fenêtre, réglages d'usine (jamais -y / --enable-autoexec)."""
    import subprocess
    exe = os.environ.get("BLENDER") or "blender"
    cmd = [exe, "-b", "--factory-startup", "-P", os.path.join(HERE, script), "--"] + [str(a) for a in args]
    res = subprocess.run(cmd, capture_output=True, text=True)
    lines = [ln for ln in res.stdout.splitlines() if ln.startswith("[beau]")]
    for ln in lines:
        log(ln)
    if res.returncode != 0 or "Traceback" in res.stderr or "Error:" in res.stdout and not lines:
        sys.stderr.write(res.stdout[-4000:] + res.stderr[-4000:])
        raise RuntimeError("Blender a échoué : " + script)
    return res
