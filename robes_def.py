"""Les quatre robes du dragon (0.4.2) : Rouille des collines, Noir de gouffre, Gris de rivière, Pie calcaire.

Version réduite des palettes de l'étude des robes (docs/recherche/13_robes.md : 12 versions, 3 par robe ; le
joueur a choisi R1, N3, G1 et P3). Chaque robe = PALETTE_ROUILLE (dragon_peinture.py) dont on change les
couleurs du corps, du ventre, des ailes, des cornes et des yeux, + un « motif » (dragon_peinture.robe_base /
robe_overlay). La selle (cuir, sangles, acier, tapis bleu passé) est la même pour toutes : la selle de la famille.
R1 n'a ni couleur changée ni motif : c'est la texture de la 0.3.1, identique octet pour octet.

Couleurs = valeurs de TEXTURE : en jeu, de jour, elles sont vues x 0,4 (côtés à l'ombre) à x 0,775 (dessus
éclairé) (ItemModelRenderer : ambiance 0,4 + lumière 0,375 d'en haut).

Utilisé par make_dragon3d.py (ROBES_JEU : lettre de la robe dans le mod, version, nom de la texture)."""
import dragon_peinture as P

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


# ---------------------------------------------------------------- Rouille des collines
robe("R1", "Rouille des collines", "Rouille actuelle (0.3.1)",
     "Rouille et sang séché, dos plus sombre, ventre ocre en plaques, membranes sombres veinées, cornes os sale.",
     {})
# ---------------------------------------------------------------- Noir de gouffre
NOIR_OS = {"os_base": (52, 46, 42), "os_milieu": (90, 82, 74), "os_pointe": (140, 130, 116),
           "griffe_base": (40, 36, 34), "griffe_pointe": (120, 112, 100)}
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

# ---------------------------------------------------------------- Gris de rivière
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
# ---------------------------------------------------------------- Pie calcaire
PIE_BLANC = (228, 222, 206)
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


ORDER = ["R1", "N3", "G1", "P3"]

# Les robes du mod : lettre (champ « robe » des dragons, DBL_Robes.lua), version peinte, nom de la texture
# (media/textures/DragonBloodline/<nom>.png). « R » garde le nom de la 0.3 (DBL_Dragon) et les modèles sans suffixe ;
# les autres modèles s'appellent <image>_<lettre> (DBL_Models3D.txt).
ROBES_JEU = [("R", "R1", "DBL_Dragon"), ("N", "N3", "DBL_Dragon_N"), ("G", "G1", "DBL_Dragon_G"),
             ("P", "P3", "DBL_Dragon_P")]


def palette(rid):
    return ROBES[rid]
