# Icônes de la 0.4 : trois styles à choisir

Dossier de travail : un dossier temporaire de la session ; les scripts sont copiés dans `docs/outils/icones/` (sans `comparaison_jeu.py`, qui met des icônes du jeu à côté des nôtres).
(appelé `icones/` ci-dessous). Aucun dépôt n'a été touché. Toutes les images ont été dessinées par les scripts Python de
`icones/outils/` (bibliothèque standard, lancés avec `python3 -I -B`) : aucune image téléchargée, aucune marque.

## 1. Les icônes du jeu (mesuré dans les fichiers, B42.22.2)

**Fichiers consultés** (lecture seule) dans `…/ProjectZomboid/Project Zomboid.app/Contents/Java/media/` :
- `texturepacks/UI2.pack` et `UI.pack` : les icônes d'objets et de métiers n'existent que dans ces packs. Format lu
  octet par octet : `PZPK`, version 1, pages (nom, entrées `nom x y w h ox oy fw fh`, taille + PNG). Mon lecteur :
  `icones/outils/packread.py` (`list` / `extract`). Index complets : `icones/jeu/ui2_index.txt` (4 981 images),
  `icones/jeu/ui_index.txt` (972). Icônes extraites pour comparaison : `icones/jeu/ref/` (26 objets, 24 métiers).
- `scripts/generated/characters/character_professions.txt` (`IconPathName = profession_veteran2`, etc.).
- `scripts/generated/items/literature.txt` (icônes des livres, lettres, carnets).
- `lua/client/OptionScreens/CharacterCreationProfession.lua` l. 296 et 1036-1060 (liste des métiers).
- `lua/client/ISUI/ISInventoryPane.lua` l. 2310-2315, 2460-2465, 2554, 2813-2814, 2842 (liste d'inventaire).
- Dans le dépôt : `trait_dbl_dragonrider.png` (18 × 18, rouge `#be2c28`), `Item_DBL_Dragon.png` (32 × 32),
  `DragonBloodline/DBL_Dragon.png` (couleur moyenne de la peau du dragon : `#734d3b`, rouille).

**Objets** (mesures de `icones/outils/measure.py` et `palette.py` sur 26 icônes) :
- **32 × 32 px**, transparence franche (aucun pixel semi-transparent), 5 à 25 couleurs (souvent 6 à 12).
- **Contour sombre de 1 px** tout autour (100 % des bords), gris presque noir `#1b1b1b` pour les papiers, ou teinte
  sombre de l'objet pour les livres (`#160c0c` sur un livre rouge).
- **Objets posés en biais** : bords en escalier 2:1 (feuille tournée de 26,6°, lettres `Item_LetterHandwritten1/2`,
  `Item_Paperwork1`) ; livres vus de 3/4, plat en haut, tranche des pages en bas à droite (`Item_Book2…14`).
- Aplats + une ombre intérieure le long du bord gauche/bas (« `bd` ») ; saturation moyenne 0,0-0,2 (papiers) et
  0,45-0,62 (livres) ; exemple `Item_Book14` : plat `#5c332f`, ombre `#381e1c`, pages `#776e4b`/`#ada37a`, lignes de
  titre `#d5d0c5`.
- **Livres de compétence : les volumes partagent une seule icône** (`BookHusbandry1` à `5` → `Icon = Book14`,
  `BookCarpentry1…` → `Book8`) ; seul le nom (« vol. 1 ») les distingue. J'ai quand même donné à nos 3 volumes une
  marque visible (voir chaque style) ; il suffit de mettre la même image aux trois pour faire exactement comme le jeu.
- **Taille affichée** : `ISInventoryPane` dessine l'icône en `min(hauteur de ligne − 2, 32)` avec une ligne de
  `max(18, police) × zoom` : **≈ 16 px dans la liste par défaut**, 32 px seulement avec le zoom. La lisibilité à 16 px
  compte donc plus que le détail à 32 px (les planches montrent les deux).

**Métiers** :
- **64 × 64 px**, et **les 24 métiers du jeu utilisent exactement 4 gris** : `#000000`, `#747474`, `#b9b9b9`,
  `#ffffff` (saturation 0), contour noir 1 px, dessin « objet » (épi de maïs, lasso, hache, insigne du vétéran).
- Liste de la création du personnage : ligne de 70 px, icône dessinée telle quelle à x = 8, nom à x = 74 (gris 0,9),
  ligne choisie teintée rouille (0,7 ; 0,35 ; 0,15 à 30 %).

## 2. Les trois styles

Noms de fichiers proposés (comme `Item_DBL_Dragon.png` du mod) : `Item_DBL_LettreMeme`, `Item_DBL_PageBible`,
`Item_DBL_CarnetNid`, `Item_DBL_NoteBraise`, `Item_DBL_Manuel1/2/3` (script : `Icon = DBL_LettreMeme`, le jeu ajoute
`Item_`) et `profession_dbl_dragonnier` (64 × 64 ; `IconPathName = profession_dbl_dragonnier`, à poser dans
`media/textures/` — le jeu a lui-même un `media/textures/profession_tailor.png` libre ; à confirmer en jeu).

### A — Fidèle au jeu
- **Idée** : on ne voit pas la différence avec les icônes vanilla. Feuilles en biais 2:1, livres en 3/4, aplats,
  ombre intérieure à gauche/en bas, contour `#1b1b1b`, 6 à 12 couleurs ; métier en 4 gris exacts du jeu.
- **Objets** : lettre crème pliée en trois (pan du milieu à l'ombre, plis visibles, encre brune) ; page de Bible jaunie,
  bord de reliure déchiré, en-tête à filets rouges, lignes réglées avec des noms à l'encre bleu-noir ; carnet de terrain
  kaki usé (coins clairs), élastique, étiquette, **écaille rouille glissée comme marque-page** ; note BRAISE gris
  clair, lignes tapées, trombone, tampon rouge ; manuel relié rouille (`#7e3526`), lignes de titre crème, petite
  flamme dorée ; volumes : **1, 2 ou 3 nervures dorées sur le dos**.
- **Métier** : tête de dragon de profil (cornes vers l'arrière, crête, gueule ouverte, dents), 4 gris.
- **Palette** : papiers `#dcc6a0` `#e8d9a8` `#dadbd6`, encre `#4a3420`, rouge `#8a2c22`/`#b0352a`, carnet `#6b6440`,
  livre `#7e3526`/`#4e1f17`, pages `#b5a77f`, or `#c99a45`.
- **Avantages** : se fond parfaitement dans l'inventaire et dans la liste des métiers (mêmes 4 gris, même contour) ;
  sobre, réaliste ; aucun risque de « faire mod ».
- **Limites** : la lettre de Mémé ressemble beaucoup aux lettres du jeu à 16 px ; les objets ne forment pas un
  ensemble reconnaissable ; les 3 volumes sont identiques à 16 px (nervures visibles seulement à 32 px).

### B — Encre et papier ancien
- **Idée** : des illustrations de vieux livre. Objets **vus de face**, contour à l'encre sépia `#2f2116` (pas noir),
  ombres en **hachures**, papier jauni avec rousseurs, seul rouge : rubriques, tampon.
- **Objets** : lettre pliée en trois (pli creux + arête claire, coin corné, signature) ; page de Bible déchirée à
  gauche, titre rouge, cadre du registre de famille avec 4 noms et années ; carnet en cuir brun hachuré, ficelle et
  boucle, étiquette, écaille rouge qui dépasse ; note tapée à la machine, agrafe, tampon rouge de travers à l'encre
  usée ; manuel de face en cuir brun, cadre doré, vignette de dragon gravée, **étiquette avec le chiffre romain
  I / II / III**.
- **Métier** : médaillon ovale gravé (ex-libris) : tête de dragon crème hachurée sur fond à traits horizontaux.
- **Palette** : papier `#ecdcb4` `#d6bf8e` `#b8975f`, rousseurs `#c9a46c`, encre `#2f2116` `#6a4b33`, rouge `#8e3324`,
  cuir `#5c3321` `#6e4a2c`, or `#c8a25a`.
- **Avantages** : très lisible à 32 px, charme « archives de famille » ; volumes lisibles (I, II, III) dès 32 px.
- **Limites** : vue de face, donc tranche nettement avec les objets du jeu (tous en biais) ; à 16 px, la lettre, la
  page et la note deviennent trois rectangles crème proches (seuls les accents rouges les séparent) et carnet/manuels
  deux rectangles bruns ; le médaillon coloré détonne dans la liste des métiers (tout le reste est gris).

### C — La marque du Creux
- **Idée** : la même perspective que le jeu, mais une palette rouille / suie / braise, des papiers **roussis (un coin
  brûlé)** et **la même petite flamme** (la marque des familles) sur chaque objet.
- **Objets** : lettre pliée fermée par un **cachet de cire rouille à la flamme** ; page de Bible déchirée et roussie,
  flamme dessinée dans la marge ; carnet en cuir noir usé, **flamme marquée au fer**, élastique rouille, écaille ; note
  BRAISE de l'armée, coin roussi, **tampon rouge droit avec la flamme** ; manuels aux **trois robes des dragons** :
  vol. 1 Rouille des collines (`#8e3b25`), vol. 2 Noir de gouffre (`#35302d`), vol. 3 Gris de rivière (`#5d6f78`),
  flamme braise sur le plat, 1/2/3 nervures braise sur le dos.
- **Métier** : **marque au fer ronde** : disque de suie, anneau rouille et braise, tête de dragon rouille à l'œil de
  braise et cornes os.
- **Palette** : contour `#1e1412`, suie `#3a2a24`, rouille `#9c4428` `#6a2a1a` `#c0603a`, braise `#f0a040` `#ffd98a`
  `#c8622a`, os/papier `#e6d9bb` `#cdb993` `#9e835c`.
- **Avantages** : les objets du mod se reconnaissent d'un coup d'œil, même à 16 px (la flamme reste visible) ; les trois
  volumes se distinguent à 16 px par leur couleur, avec un vrai sens dans l'histoire ; reste dans la perspective et le
  contour du jeu ; couleur du métier cohérente avec l'icône rouge du trait.
- **Limites** : plus saturé que les papiers du jeu (mais comme les carnets et livres colorés du jeu, saturation 0,6) ;
  le métier en couleur sera le seul en couleur dans la liste (choix voulu ou non) ; la flamme partout est un « clin
  d'œil » un peu plus appuyé que le ton sobre de l'histoire (l'armée a appelé son dossier BRAISE, ça reste cohérent).

## 3. Fichiers produits

Icônes à la taille exacte du jeu (PNG RVBA 8 bits, transparence franche, contrôlées par `measure.py`) — 8 par style :
- `icones/styleA/` , `icones/styleB/` , `icones/styleC/` : `Item_DBL_LettreMeme.png`, `Item_DBL_PageBible.png`,
  `Item_DBL_CarnetNid.png`, `Item_DBL_NoteBraise.png`, `Item_DBL_Manuel1.png`, `Item_DBL_Manuel2.png`,
  `Item_DBL_Manuel3.png` (32 × 32) et `profession_dbl_dragonnier.png` (64 × 64).

Aperçus pour la page de choix (sans aucune image du jeu) :
- `icones/apercu_styleA.png`, `icones/apercu_styleB.png`, `icones/apercu_styleC.png` (1240 × 980) : objets ×4 avec
  leur nom ; taille réelle 32 px et 16 px ; 16 px agrandi ×4 (ce que l'œil voit dans la liste par défaut) ; métier
  ×4, taille réelle, et dans une liste des métiers imitée (ligne de 70 px, autres métiers = cases vides « JEU ») ;
  deux inventaires imités (lignes de 34 px avec icône 32, lignes de 18 px avec icône 16).
- `icones/apercu_comparaison.png` (1240 × 650) : les trois styles côte à côte (×3, 32 px, 16 px) et les trois métiers.
- `icones/jeu/comparaison_jeu_INTERNE.png` : **interne, à ne pas publier** (contient des icônes du jeu extraites) :
  nos icônes à côté de la lettre, du rapport, du journal, des papiers et du livre du jeu, et des métiers Éleveur et
  Vétéran. Elle confirme : A se confond avec le jeu, C garde la même perspective en plus coloré, B tranche.
- Les textes des planches sont en majuscules sans accents (petite police 5 × 7 maison).

Outils (`icones/outils/`, tous `python3 -I -B …`) : `packread.py` (lit/extrait les `.pack`), `png_rw.py` (PNG),
`pixlib.py` (dessin pixel), `commun.py` (repère 2:1 des feuilles, écriture simulée, tête de dragon, flamme),
`style_a.py` / `style_b.py` / `style_c.py` `<dossier>` (dessinent chaque style), `apercu.py <icones>` (planches),
`comparaison_jeu.py <icones>` (planche interne), `measure.py` / `palette.py` / `asciimap.py` (mesures),
`vue.py` (planche de travail), `font5x7.py` (police reprise de `pz_map.py` du skill).

## 4. Vérifications faites
- Chaque planche relue à l'œil (outil de lecture d'image) ; corrections faites : écriture qui faisait « damier »
  (lignes trop serrées), bord vieilli qui salissait l'écriture en B, tampon de C illisible (remplacé par un tampon
  droit), cornes trop droites (tête de chèvre) redessinées vers l'arrière, contour des cornes de C qui les effaçait,
  carnet noir de C invisible sur le fond sombre (éclairci), page de Bible et note de A trop proches (papier plus jaune
  pour la Bible, plus froid pour la note), nervures de volume en A (points invisibles remplacés par des nervures sur
  le dos).
- Contrôle technique : 24 PNG aux bonnes tailles, 0 pixel semi-transparent, contour sombre sur 98-100 % du bord,
  6 à 12 couleurs par objet, 4 couleurs exactes du jeu pour le métier A.

## 5. Recommandation
**Objets : style C** — c'est le seul où les objets de l'histoire se reconnaissent comme un ensemble et restent
distincts à 16 px (taille réelle de la liste par défaut), et où les trois volumes se distinguent sans lire le nom,
tout en gardant la perspective, le contour et la densité de couleurs du jeu.
**Métier : celui du style A** (tête de dragon en 4 gris), pour rester cohérent avec les 24 métiers du jeu, tous en
gris ; prendre le métier C si tu veux qu'il ressorte en rouille dans la liste (il va bien avec l'icône rouge du trait).
Si tu préfères une seule famille stricte : tout en C. Le style B est le plus « joli » à 32 px mais le moins lisible en
inventaire et le plus éloigné du jeu.
