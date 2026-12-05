"""Fabrique le dragon retravaillé du mod (0.7) : les étapes Blender, depuis le modèle de bocdagla du dépôt.

Usage (Python standard ; Blender 5.3 dans le PATH, ou BLENDER=<chemin> ; lancé sans fenêtre, réglages d'usine) :
    python3 -I -B docs/outils/beau/fabriquer.py <dépôt> maillage [--travail DOSSIER]
    python3 -I -B docs/outils/beau/fabriquer.py <dépôt> cuisson [--travail DOSSIER]
    python3 -I -B docs/outils/beau/fabriquer.py <dépôt> tout [--travail DOSSIER]

maillage : sources/bocdagla_low_poly_dragon/Dragon2.glb (pose de liaison, os, poids, rôle de chaque face)
           -> blender_silhouette.py (cornes plus longues, crête de piques, festons des ailes, fer de lance)
           -> blender_lisse.py --garder 0.5 (subdivision Catmull-Clark, puis la moitié des triangles gardée)
           -> sources/dragon_retravaille/maillage.json (versionné : make_dragon3d.py le lit sans Blender)
cuisson  : maillage.json -> maillage du jeu (make_dragon3d.Rig : selle, atlas, normales) -> relief peint en gris
           (dragon_peinture.py, 2048 x 1024) -> blender_cuisson.py (Cycles : lumière douce, occlusion, relief)
           -> sources/dragon_retravaille/cuisson_ombre.png, cuisson_relief.png, cuisson.json (versionnés ; l'empreinte
           de l'atlas dans cuisson.json : make_dragon3d.py refuse des cartes faites pour un autre maillage)
tout     : les deux. Ensuite : make_dragon3d.py, puis formes_dragon.py (docs/developper.md).

--travail : dossier des fichiers de passage (JSON, .blend à regarder dans Blender) ; par défaut un dossier temporaire.
Rien d'autre n'est écrit dans le dépôt, rien dans le mod.
"""
import json, os, sys, tempfile, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import beau_commun as B        # noqa: E402  (lit sys.argv[1] = dépôt)

M = B.M
STEP = sys.argv[2] if len(sys.argv) > 2 else ""
_a = sys.argv[3:]
WORK = None
if "--travail" in _a:
    WORK = os.path.abspath(_a[_a.index("--travail") + 1])
WORK = WORK or tempfile.mkdtemp(prefix="dbl_fabriquer_")
os.makedirs(WORK, exist_ok=True)
GARDER = "0.5"
CREDIT = ("Dragon : « Low Poly Dragon Model 3D » de bocdagla (CC BY 4.0), modifié pour Dragon Bloodline : "
          "silhouette retravaillée dans Blender (cornes, crête, ailes, queue), puis lissé")


def log(*a):
    print(*a, flush=True)


def _rows(key, rows):
    return f' "{key}": [\n' + ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in rows) + "\n ]"


def write_mesh(data, path):
    """maillage.json : métadonnées, puis une ligne par sommet / face / poids (diffs lisibles) ; 6 décimales."""
    head = {"modele": "Dragon Bloodline 0.7 : le dragon de bocdagla retravaillé dans Blender", "credit": CREDIT,
            "licence": "CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)",
            "recette": ["blender_silhouette.py", f"blender_lisse.py --garder {GARDER}"],
            "blender": data.get("blender"),
            "repere": "pose de liaison du fichier source : +Y haut, +Z avant, +X gauche du dragon (unités du modèle)",
            "sommets": len(data["verts"]), "triangles": len(data["faces"])}
    parts = [" " + json.dumps(k, ensure_ascii=False) + ": " + json.dumps(v, ensure_ascii=False) for k, v in head.items()]
    parts.append(_rows("verts", [[round(x, 6) for x in v] for v in data["verts"]]))
    parts.append(_rows("faces", data["faces"]))
    parts.append(' "slot": ' + json.dumps(data["slot"], separators=(",", ":")))
    parts.append(' "part": ' + json.dumps(data["part"], separators=(",", ":")))
    parts.append(_rows("groups", [[[n, round(w, 6)] for n, w in g] for g in data["groups"]]))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("{\n" + ",\n".join(parts) + "\n}\n")


def maillage():
    t0 = time.time()
    src = os.path.join(WORK, "source.json")
    B.export_source(src)
    sil = os.path.join(WORK, "silhouette.json")
    B.blender("blender_silhouette.py", src, sil, os.path.join(WORK, "silhouette.blend"), log=log)
    lis = os.path.join(WORK, "lisse.json")
    B.blender("blender_lisse.py", sil, lis, os.path.join(WORK, "lisse.blend"), "--garder", GARDER, log=log)
    data = json.load(open(lis))
    write_mesh(data, M.RETOUCHE_MESH)
    log(f"maillage : {len(data['verts'])} sommets, {len(data['faces'])} triangles -> {M.RETOUCHE_MESH} "
        f"({os.path.getsize(M.RETOUCHE_MESH) / 1e3:.0f} Ko, {time.time() - t0:.0f} s)")


def cuisson():
    t0 = time.time()
    d = M.load_dragon()
    rig = M.Rig(d)
    W, H = M.TEX_W * M.TEX_K, M.TEX_H * M.TEX_K
    info = B.bake_maps(rig, W, H, os.path.join(WORK, "cuisson"), M.RETOUCHE_DIR,
                       blend=os.path.join(WORK, "cuisson.blend"), log=log)
    sizes = ", ".join(f"{k} {os.path.getsize(os.path.join(M.RETOUCHE_DIR, v)) / 1e3:.0f} Ko"
                      for k, v in info["cartes"].items())
    log(f"cuisson : {W} x {H}, {info['pixels_cuits'] * 100:.1f} % de pixels cuits, ao moyenne {info['ao_moyenne']:.3f} "
        f"({sizes}) -> {M.RETOUCHE_DIR} ({time.time() - t0:.0f} s)")


if __name__ == "__main__":
    if STEP in ("maillage", "tout"):
        maillage()
    if STEP in ("cuisson", "tout"):
        cuisson()
    if STEP not in ("maillage", "cuisson", "tout"):
        sys.exit(__doc__)
    log(f"fichiers de passage : {WORK}")
