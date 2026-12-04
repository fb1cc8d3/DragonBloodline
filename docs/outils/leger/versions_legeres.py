"""Versions plus légères du dragon de Dragon Bloodline (étude 0.6) : fabrique, mesure et applique.

Usage (Python standard + Blender pour les maillages allégés ; <dépôt> = dossier qui contient make_dragon3d.py) :
    python3 -I -B versions_legeres.py <dépôt> generer <version> <sortie> [<travail>]
    python3 -I -B versions_legeres.py <dépôt> verifier <sortie> [<travail> [<version>]]
    python3 -I -B versions_legeres.py <dépôt> appliquer <version> [<travail> [<sortie de generer>]]

versions : actuel (référence), A (moins d'images), B (maillage allégé), C (les deux), D (B + repos et attaque à
           8 images : la version livrée depuis la 0.6) — voir leger_commun.VERSIONS.
generer   : écrit dans <sortie> (rangé comme 42/media) les .glb des 4 formes, DBL_Models3D*.txt, DBL_Frames.txt,
            DBL_ModelData*.lua, et <sortie>/mesures.json. Les images 2D de secours ne changent pas.
verifier  : fabrique la version (par défaut D, la version livrée) et la compare octet pour octet aux fichiers du
            mod ; compte aussi les .glb du mod que la version ne fabrique pas (il ne doit y en avoir aucun).
appliquer : fabrique la version puis la copie dans le mod du dépôt (mod/Contents/mods/DragonBloodline/42/media),
            en retirant les .glb DBLF_* qui n'existent plus. Ensuite : les 5 bancs (README, « Pour développer »).
<travail> : dossier des fichiers de Blender (maillages allégés, .blend) ; par défaut docs/outils/leger/blender du
            dépôt : les maillages allégés déjà faits y sont relus et Blender n'est pas relancé.
(0.6) appliquer refuse une <sortie de generer> vide ou faite pour une autre version : sinon il retirait tous les .glb.
"""
import filecmp, json, os, shutil, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # python3 -I n'ajoute pas ce dossier
import leger_commun as L   # noqa: E402  (lit sys.argv[1] = dépôt)

MEDIA = os.path.join(L.REPO, "mod", "Contents", "mods", "DragonBloodline", "42", "media")
WORK = os.path.join(L.REPO, "docs", "outils", "leger", "blender")   # maillages allégés et .blend gardés dans le dépôt


def generate(vkey, out, work):
    os.makedirs(out, exist_ok=True)
    meas = L.write_version(vkey, out, work)
    meas["octets_glb"] = sum(f["octets_glb"] for f in meas["formes"].values())
    meas["modeles_precharges"] = sum(f["images"] for f in meas["formes"].values())   # 1 robe par forme
    with open(os.path.join(out, "mesures.json"), "w") as fh:
        json.dump(meas, fh, indent=1, ensure_ascii=False)
    return meas


def generated_files(out):
    for root, _, fs in os.walk(out):
        for f in fs:
            if f != "mesures.json":
                p = os.path.join(root, f)
                yield os.path.relpath(p, out)


def verify(out, work, vkey="D"):
    generate(vkey, out, work)
    same, diff = 0, []
    made = set(generated_files(out))
    for rel in sorted(made):
        dst = os.path.join(MEDIA, rel)
        if os.path.isfile(dst) and filecmp.cmp(os.path.join(out, rel), dst, shallow=False):
            same += 1
        else:
            diff.append(rel)
    mod_glb, extra = 0, []
    for root, _, fs in os.walk(os.path.join(MEDIA, "models_X")):
        for f in fs:
            if f.endswith(".glb"):
                mod_glb += 1
                rel = os.path.relpath(os.path.join(root, f), MEDIA)
                if rel not in made:
                    extra.append(rel)
    res = {"version": vkey, "identiques": same, "differents": diff, "glb_du_mod": mod_glb, "glb_en_trop": extra}
    print(json.dumps(res, ensure_ascii=False))
    return res


def copy_into(gen, media):
    """Copie une version déjà fabriquée (dossier gen) dans un dossier media du mod ; retire les .glb DBLF_* qui
    n'en font plus partie."""
    keep = set(generated_files(gen))
    mdir = os.path.join(media, "models_X", L.MODULE)
    for root, _, fs in os.walk(mdir):
        for f in fs:
            rel = os.path.relpath(os.path.join(root, f), media)
            if f.startswith("DBLF_") and f.endswith(".glb") and rel not in keep:
                os.remove(os.path.join(root, f))
    for rel in keep:
        os.makedirs(os.path.dirname(os.path.join(media, rel)), exist_ok=True)
        shutil.copyfile(os.path.join(gen, rel), os.path.join(media, rel))
    return len(keep)


def check_generated(vkey, gen):
    """(0.6) Refuse une sortie vide ou d'une autre version : copy_into retirerait alors tous les .glb du mod."""
    try:
        with open(os.path.join(gen, "mesures.json")) as fh:
            meas = json.load(fh)
    except (OSError, ValueError):
        sys.exit(f"{gen} : pas de mesures.json, ce n'est pas une sortie de « generer »")
    glb = sum(1 for rel in generated_files(gen) if rel.endswith(".glb"))
    if meas.get("version") != vkey or glb == 0 or glb != meas.get("modeles_precharges"):
        sys.exit(f"{gen} : version {meas.get('version')}, {glb} .glb ; attendu la version {vkey} et "
                 f"{meas.get('modeles_precharges')} .glb : rien n'est copié")


def apply(vkey, work, gen=None):
    tmp = None
    if gen is not None:
        check_generated(vkey, gen)
    else:
        tmp = gen = tempfile.mkdtemp(prefix="dbl_version_")
        generate(vkey, gen, work)
        check_generated(vkey, gen)
    n = copy_into(gen, MEDIA)
    if tmp:
        shutil.rmtree(tmp)
    print(f"version {vkey} appliquée dans {MEDIA} ({n} fichiers)")


def main():
    cmd = sys.argv[2]
    if cmd == "generer":
        vkey, out = sys.argv[3], os.path.abspath(sys.argv[4])
        work = os.path.abspath(sys.argv[5]) if len(sys.argv) > 5 else WORK
        print(json.dumps(generate(vkey, out, work), ensure_ascii=False))
    elif cmd == "verifier":
        out = os.path.abspath(sys.argv[3])
        work = os.path.abspath(sys.argv[4]) if len(sys.argv) > 4 else WORK
        res = verify(out, work, sys.argv[5] if len(sys.argv) > 5 else "D")
        if res["differents"] or res["glb_en_trop"]:
            sys.exit(1)
    elif cmd == "appliquer":
        vkey = sys.argv[3]
        work = os.path.abspath(sys.argv[4]) if len(sys.argv) > 4 else WORK
        gen = os.path.abspath(sys.argv[5]) if len(sys.argv) > 5 else None     # version déjà fabriquée (generer)
        apply(vkey, work, gen)
    else:
        sys.exit("commande inconnue : " + cmd)


if __name__ == "__main__":
    main()
