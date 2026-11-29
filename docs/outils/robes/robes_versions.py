"""Étude des robes (0.4.2) : les 12 versions de robes : 3 par robe (Rouille des collines, Noir de gouffre, Gris de rivière, Pie calcaire).

Chaque version = PALETTE_ROUILLE (dragon_peinture.py) dont on change les couleurs du corps, du ventre, des
ailes, des cornes et des yeux, + un « motif » (voir dragon_peinture.robe_base / robe_overlay). La selle
(cuir, sangles, acier, tapis bleu passé) est la même pour toutes : c'est la selle de la famille.

Couleurs = valeurs de TEXTURE : en jeu, de jour, elles sont vues x 0,4 (côtés à l'ombre) à x 0,775 (dessus
éclairé) (ItemModelRenderer : ambiance 0,4 + lumière 0,375 d'en haut)."""
import dragon_peinture as P   # (celui de la racine du dépôt : chemins.py)

BASE = P.PALETTE_ROUILLE

# unités du modèle source : échine de 9,0 unités (bout de la queue -> museau), 1 unité = 0,852 case
ROBES = {}
INFO = {}


def robe(rid, robe_name, nom, resume, couleurs, motif=None):
    pal = dict(BASE)
    pal.update(couleurs)
    if motif:
        pal["motif"] = motif
    ROBES[rid] = pal
    INFO[rid] = dict(robe=robe_name, nom=nom, resume=resume)


# ---------------------------------------------------------------- Rouille des collines (endurant, calme)
robe("R1", "Rouille des collines", "Rouille actuelle (0.3.1)",
     "Rouille et sang séché, dos plus sombre, ventre ocre en plaques, membranes sombres veinées, cornes os sale.",
     {})
robe("R2", "Rouille des collines", "Rouille cuivrée à sabliers",
     "Cuivre et fauve, bandes châtaigne en sablier (larges sur les flancs, fines sur le dos) comme le "
     "copperhead des collines du Kentucky ; ventre fauve clair ; membranes cuivrées.",
     {"peau": (180, 116, 76), "peau2": (166, 106, 70), "dos": (140, 88, 58), "ventre": (216, 182, 138),
      "ventre_creux": (160, 126, 92), "flanc": (200, 156, 112),
      "membrane_sombre": (122, 74, 52), "membrane_claire": (182, 124, 86), "veine": (98, 58, 40),
      "os_base": (108, 86, 64), "os_milieu": (176, 152, 118), "os_pointe": (216, 200, 166),
      "oeil": (200, 156, 64), "usure": (214, 172, 128)},
     {"taches_dos": 0.1, "contre_ombre": 0.30, "poussiere": 0.6,
      "bandes": {"couleur": (88, 46, 32), "bord": (66, 34, 24), "force": 1.0, "freq": 1.35, "largeur": 0.22,
                 "sablier": 1.3, "flou": 0.025, "warp": 0.12, "graine": 211, "tete": True}})
robe("R3", "Rouille des collines", "Vieille rouille lichénée",
     "Sang-de-bœuf brun, dos taché, givré de lichen gris sur l'échine ; membranes ambrées plus claires que le "
     "corps (on voit le jour au travers), veines sombres bien marquées.",
     {"peau": (150, 76, 62), "peau2": (138, 72, 60), "dos": (108, 54, 46), "ventre": (198, 156, 118),
      "ventre_creux": (146, 108, 82),
      "membrane_sombre": (150, 98, 62), "membrane_claire": (210, 156, 100), "veine": (92, 48, 38),
      "os_base": (96, 80, 64), "os_milieu": (166, 150, 124), "os_pointe": (206, 196, 172),
      "oeil": (196, 140, 58), "usure": (192, 164, 134)},
     {"taches_dos": 0.65, "dos_plus": 0.2,
      "givre": {"couleur": (128, 132, 110), "force": 0.32, "echelle": 6.0, "seuil": 0.6}})

# ---------------------------------------------------------------- Noir de gouffre (gros, ombrageux, nocturne)
NOIR_OS = {"os_base": (52, 46, 42), "os_milieu": (90, 82, 74), "os_pointe": (140, 130, 116),
           "griffe_base": (40, 36, 34), "griffe_pointe": (120, 112, 100)}
robe("N1", "Noir de gouffre", "Noir suie mat",
     "Charbon brun très terne, sans reflet ; ventre gris ardoise ; membranes presque noires ; cornes de "
     "corne sombre ; yeux ambre éteint. Poussière grise bien visible, comme sur le taureau noir du jeu.",
     dict(NOIR_OS, **{"peau": (80, 74, 70), "peau2": (72, 68, 65), "dos": (58, 54, 52), "ventre": (108, 102, 96),
                      "ventre_creux": (72, 68, 64), "membrane_sombre": (54, 50, 50), "membrane_claire": (86, 80, 78),
                      "veine": (40, 37, 37), "oeil": (166, 124, 52), "gueule": (84, 44, 42),
                      "usure": (118, 112, 104), "poussiere": (138, 128, 112)}),
     {"taches_dos": 0.3, "terne": 0.7, "terne_membrane": 0.7, "poussiere": 0.85})
robe("N2", "Noir de gouffre", "Noir bleuté à reflets",
     "Noir de corbeau : écailles bleu nuit, dessus des écailles éclairci bleu acier (reflet peint, le jeu "
     "n'a pas de brillance), ventre gris bleu ; liseré clair au bord des membranes ; cornes ardoise.",
     {"peau": (60, 62, 70), "peau2": (55, 57, 65), "dos": (42, 43, 51), "ventre": (92, 96, 106),
      "ventre_creux": (60, 62, 72), "membrane_sombre": (42, 43, 51), "membrane_claire": (74, 78, 90),
      "veine": (32, 33, 40), "os_base": (56, 58, 66), "os_milieu": (100, 102, 110), "os_pointe": (156, 158, 160),
      "griffe_base": (40, 40, 46), "griffe_pointe": (130, 132, 136), "oeil": (176, 166, 84),
      "gueule": (84, 46, 52), "usure": (120, 130, 146), "poussiere": (134, 128, 116)},
     {"taches_dos": 0.25, "terne": 0.9, "terne_membrane": 0.88, "poussiere": 0.6,
      "reflet": {"couleur": (112, 124, 142), "force": 0.45},
      "membrane_bord": {"couleur": (104, 114, 134), "largeur": 0.09, "force": 0.55}})
robe("N3", "Noir de gouffre", "Noir à ventre ocre et marques de braise",
     "Noir brun, ventre ocre, une rangée de marques couleur braise éteinte le long des flancs et de l'échine "
     "(comme une salamandre), bord des membranes rouille ; yeux orangés.",
     dict(NOIR_OS, **{"peau": (72, 64, 60), "peau2": (66, 60, 56), "dos": (52, 48, 46), "ventre": (198, 144, 84),
                      "ventre_creux": (140, 98, 58), "membrane_sombre": (52, 46, 44), "membrane_claire": (86, 74, 68),
                      "veine": (40, 35, 33), "oeil": (212, 124, 44), "gueule": (96, 46, 36),
                      "usure": (122, 108, 96), "poussiere": (136, 124, 106)}),
     {"taches_dos": 0.2, "terne": 0.85, "terne_membrane": 0.8, "poussiere": 0.75,
      "marques": {"couleur": (146, 84, 52), "force": 0.85, "freq": 1.25, "th_flanc": 1.3, "rayon": 0.2,
                  "rayon_dos": 0.13, "haut": 0.26, "queue_fin": 0.55},
      "membrane_bord": {"couleur": (150, 82, 48), "largeur": 0.12, "force": 0.6}})

# ---------------------------------------------------------------- Gris de rivière (pêcheur, rapide, docile)
robe("G1", "Gris de rivière", "Gris ardoise contre-ombré",
     "Dos gris ardoise, flancs qui pâlissent jusqu'à un ventre blanc cassé (comme un héron ou un poisson vu "
     "d'en dessous), membranes grises translucides, cornes ivoire, œil jaune pâle.",
     {"peau": (128, 134, 140), "peau2": (118, 124, 132), "dos": (88, 94, 104), "ventre": (214, 210, 198),
      "ventre_creux": (162, 158, 148), "flanc": (180, 180, 176),
      "membrane_sombre": (92, 98, 106), "membrane_claire": (156, 162, 168), "veine": (76, 82, 92),
      "os_base": (140, 134, 122), "os_milieu": (196, 190, 176), "os_pointe": (226, 220, 204),
      "griffe_base": (70, 70, 70), "griffe_pointe": (180, 178, 170), "oeil": (196, 176, 92),
      "gueule": (110, 70, 70), "usure": (176, 178, 176), "poussiere": (160, 150, 132)},
     {"taches_dos": 0.25, "contre_ombre": 0.6, "dos_plus": 0.25, "terne": 0.95})
robe("G2", "Gris de rivière", "Gris-vert de truite moucheté",
     "Gris olive, dos semé de petites taches sombres, flancs de taches claires en grain de riz (brochet, "
     "truite) ; ventre crème ; membranes gris-vert mouchetées.",
     {"peau": (120, 126, 108), "peau2": (110, 118, 102), "dos": (84, 92, 80), "ventre": (208, 198, 162),
      "ventre_creux": (152, 142, 112), "flanc": (164, 164, 140),
      "membrane_sombre": (92, 100, 90), "membrane_claire": (152, 158, 140), "veine": (70, 76, 66),
      "os_base": (110, 104, 90), "os_milieu": (170, 164, 146), "os_pointe": (214, 208, 188),
      "oeil": (190, 160, 70), "usure": (170, 172, 152)},
     {"taches_dos": 0.2, "contre_ombre": 0.4,
      "mouchetis": [
          {"couleur": (56, 60, 52), "cellule": 0.26, "rayon": 0.4, "densite": 0.6, "zone": "dos", "force": 0.85,
           "membranes": True, "couleur_membrane": (64, 70, 62), "force_membrane": 0.55, "graine": 411},
          {"couleur": (204, 202, 172), "cellule": 0.32, "rayon": 0.38, "densite": 0.5, "zone": "flancs",
           "force": 0.8, "graine": 421}]})
robe("G3", "Gris de rivière", "Gris de vase à bandes",
     "Gris-brun de vase, larges bandes sombres en travers du dos qui s'amincissent sur les flancs (couleuvre "
     "d'eau du Kentucky), ventre crème ; bord des membranes plus sombre.",
     {"peau": (134, 126, 114), "peau2": (124, 116, 106), "dos": (102, 94, 86), "ventre": (204, 194, 170),
      "ventre_creux": (150, 140, 120), "flanc": (166, 158, 142),
      "membrane_sombre": (98, 90, 82), "membrane_claire": (154, 146, 134), "veine": (76, 68, 62),
      "os_base": (100, 92, 80), "os_milieu": (166, 158, 140), "os_pointe": (210, 202, 182),
      "oeil": (180, 150, 70), "usure": (176, 168, 152)},
     {"taches_dos": 0.1, "contre_ombre": 0.25, "poussiere": 0.6,
      "bandes": {"couleur": (64, 58, 52), "bord": (50, 44, 40), "force": 1.0, "freq": 1.3, "largeur": 0.26,
                 "sablier": -0.4, "flou": 0.03, "warp": 0.12, "graine": 231, "ventre0": 1.35, "ventre1": 1.95,
                 "tete": True},
      "membrane_bord": {"couleur": (74, 66, 60), "largeur": 0.12, "force": 0.55}})

# ---------------------------------------------------------------- Pie calcaire (taches blanches, rare, vit vieux)
PIE_BLANC = (228, 222, 206)
robe("P1", "Pie calcaire", "Pie noire",
     "Noir et blanc en grandes plaques irrégulières, comme les vaches pie noire du jeu ; plus de blanc au "
     "ventre et aux pattes ; certaines membranes blanchâtres ; cornes ivoire.",
     {"peau": (76, 72, 70), "peau2": (70, 66, 64), "dos": (58, 54, 52), "ventre": (100, 96, 92),
      "ventre_creux": (70, 66, 62), "membrane_sombre": (56, 52, 52), "membrane_claire": (92, 86, 84),
      "veine": (44, 40, 40), "os_base": (132, 120, 100), "os_milieu": (198, 188, 164), "os_pointe": (236, 228, 206),
      "oeil": (150, 112, 62), "usure": (128, 122, 114), "poussiere": (150, 138, 118)},
     {"taches_dos": 0.2, "terne": 0.8, "terne_membrane": 0.8, "poussiere": 0.7,
      "pie": {"couleur": PIE_BLANC, "couleur_membrane": (206, 198, 184), "seuil": 0.52, "echelle": 0.9,
              "graine": 311, "bord": 0.03, "ventre": 0.3, "pattes": 0.2, "tete": 0.04, "dos": 0.12, "warp": 0.7,
              "membrane": 0.85}})
robe("P2", "Pie calcaire", "Pie rouge à face blanche",
     "Rouille brun et blanc comme une vache Hereford : face blanche, ventre et pattes blancs, taches blanches "
     "sur le cou et les flancs ; membranes rouille unies.",
     {"peau": (168, 96, 66), "peau2": (152, 88, 62), "dos": (122, 70, 52), "ventre": (214, 182, 142),
      "ventre_creux": (160, 124, 92),
      "membrane_sombre": (116, 58, 48), "membrane_claire": (174, 102, 78), "veine": (88, 40, 34),
      "oeil": (180, 130, 60), "usure": (210, 170, 132)},
     {"taches_dos": 0.25,
      "pie": {"couleur": PIE_BLANC, "couleur_membrane": (214, 196, 176), "seuil": 0.57, "echelle": 0.8,
              "graine": 337, "bord": 0.03, "ventre": 0.42, "pattes": 0.25, "tete": 0.3, "dos": 0.2, "warp": 0.6,
              "membrane": 0.0, "os_ailes": False}})
robe("P3", "Pie calcaire", "Couverture tachetée (appaloosa)",
     "Avant gris-brun, arrière-train et queue blancs semés de taches sombres, comme les chevaux appaloosa "
     "des haras du Kentucky ; membranes gris-brun au bord clair.",
     {"peau": (122, 110, 98), "peau2": (112, 102, 92), "dos": (92, 82, 74), "ventre": (196, 186, 166),
      "ventre_creux": (146, 136, 118),
      "membrane_sombre": (96, 86, 78), "membrane_claire": (150, 140, 128), "veine": (74, 66, 60),
      "os_base": (92, 82, 70), "os_milieu": (158, 148, 128), "os_pointe": (212, 204, 182),
      "oeil": (150, 140, 110), "usure": (186, 178, 162)},
     {"taches_dos": 0.15,
      "pie": {"couleur": PIE_BLANC, "seuil": 0.72, "echelle": 1.1, "graine": 353, "bord": 0.05, "ventre": 0.1,
              "pattes": 0.12, "dos": -0.05, "warp": 0.5, "arriere": 0.68, "arriere_z": (0.4, -1.2)},
      "mouchetis": [{"couleur": (72, 64, 58), "cellule": 0.2, "rayon": 0.36, "densite": 0.5, "dans_pie": True,
                     "force": 0.9, "graine": 451}],
      "membrane_bord": {"couleur": (196, 188, 172), "largeur": 0.07, "force": 0.5}})

ORDER = ["R1", "R2", "R3", "N1", "N2", "N3", "G1", "G2", "G3", "P1", "P2", "P3"]
ROBE_ORDER = [("Rouille des collines", ["R1", "R2", "R3"]), ("Noir de gouffre", ["N1", "N2", "N3"]),
              ("Gris de rivière", ["G1", "G2", "G3"]), ("Pie calcaire", ["P1", "P2", "P3"])]


def palette(rid):
    return ROBES[rid]
