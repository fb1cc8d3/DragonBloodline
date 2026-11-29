"""Chemins communs des outils des robes (docs/outils/robes/).

Les outils utilisent make_dragon3d.py et dragon_peinture.py de la racine du dépôt (ceux qui font le mod) et
écrivent leurs fichiers (cache de l'atlas, textures d'essai, rendus, planches) dans un dossier de travail hors du
dépôt : la variable d'environnement DBL_ROBES_WORK, sinon <dossier temporaire>/dbl_robes. Les fonctions qui
incrustent les rendus dans une capture d'écran (robes_planches.py calib, et les images « capture ») ont besoin
d'une photo privée, dans <travail>/photo/, et de ajuste_photo.py : ni l'une ni l'autre ne sont dans le dépôt."""
import os, sys, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))      # docs/outils/robes -> racine du dépôt
if REPO not in sys.path:
    sys.path.insert(1, REPO)
WORK = os.environ.get("DBL_ROBES_WORK") or os.path.join(tempfile.gettempdir(), "dbl_robes")
for sub in ("cache", "textures", "rendus", "planches", "photo"):
    os.makedirs(os.path.join(WORK, sub), exist_ok=True)
