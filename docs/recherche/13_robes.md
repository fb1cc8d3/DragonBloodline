# Robes du dragon (Dragon Bloodline) — 12 versions, rendus comparables et faisabilité en jeu

Date : 2026-11-29. Rapport de l'agent d'étude des robes, tel qu'il a été rendu (chemins de travail retirés). Le dépôt
n'avait pas été modifié (seuls des outils copiés ont été lancés, avec `python3 -I -B`). Aucun jeu, Java ni
décompilateur lancé (le code du jeu a été lu avec le désassembleur Python `jd.py`, voir `outils/`).

> **Intégré en 0.4.2** (après ce rapport) : les quatre robes recommandées **R1, N3, G1, P3**, une texture chacune
> (`media/textures/DragonBloodline/DBL_Dragon.png`, `DBL_Dragon_N.png`, `_G`, `_P`), un script `model` par image et
> par robe (300 blocs dans `DBL_Models3D.txt`), robe tirée au hasard par le serveur à la création de chaque dragon
> (le sien comme les sauvages : Rouille 40 %, Noir 30 %, Gris 25 %, Pie 5 %), envoyée à tous, préchargement de
> toutes les robes ; les images 2D de secours restent celles de la Rouille pour toutes les robes. Les quatre palettes
> du jeu sont dans `robes_def.py` (racine du dépôt) et peintes par `make_dragon3d.py` ; R1 y reste identique octet
> pour octet à la texture de la 0.3.1. Les 12 versions et les outils de l'étude : `docs/outils/robes/`
> (`robes_versions.py`, `robes.py`, `rendu.py`, `robes_planches.py`…). Image des quatre robes sur fond neutre :
> `docs/images/robes.png`. Les planches et les incrustations dans la capture d'écran du joueur (privée) ne sont pas
> dans le dépôt.

Modèle 3D : « Low Poly Dragon Model 3D » de **bocdagla** (itch.io, **CC BY**), repeint et sellé par le mod —
crédit à garder partout où ces images sont montrées.

## 1. En bref

- **12 textures** (3 par robe), peintes par une copie de `dragon_peinture.py` à laquelle j'ai ajouté des motifs
  (bandes en sablier, taches blanches « pie », mouchetures, marques, lichen, reflet peint, bord des membranes,
  contre-ombrage). **R1 = la texture actuelle du mod, identique octet pour octet** (0 pixel différent sur 524 288) :
  même atlas, mêmes UV que les 75 `.glb` du mod (vérifié sur `DBLF_glide_00.glb`).
- Toutes ternes : saturation moyenne des textures 0,06 à 0,53 (vache du jeu 0,51, cerf 0,34, taureau noir 0,01).
- **Rendus** avec la caméra (30°, iso) et la lumière des objets 3D du jeu, même pose, même cap (187°), même
  échelle ; incrustés sur la capture du joueur **à côté** du dragon du jeu (au-dessus du champ, 126 px par case comme
  lui), plus fond neutre en vol et posé ; nuit simulée pour les Noirs.
- **Faisabilité** : 4 robes = **même maillage, une autre texture** : un script `model` de 7 lignes par image et par
  robe (comme le jeu : 97 scripts de modèle partagent le maillage `WorldItems/Magazine`), **aucun nouvel objet, aucun
  nouveau .glb** : on change le modèle d'un exemplaire de l'objet caché avec `item:setWorldStaticModel(nom)` (appel
  vanilla, `ServerCommands.lua:154`). Coût : +3 textures (1,6 Mo), +225 blocs de script (≈ 47 Ko), maillages partagés
  par le jeu, préchargement inchangé (≈ 4 s) si on précharge les 4 robes.
- **Forme** : corps +15 % et cornes +50 % = un 2e jeu de 75 `.glb` (+12,3 Mo) et des points de selle par forme
  (le cavalier monte de 0,15 case) ; mais **une taille différente (tout le dragon ×1,1) est gratuite** :
  `item:setWorldScale(k)` existe et est appliqué par le rendu.
- **Recommandation** : R1 (Rouille), **N3** (Noir), **G1** (Gris), **P3** (Pie) — planche d'ensemble.

## 2. Fichiers produits

Planches (PNG + JPEG, même nom ; dossier de travail, pas dans le dépôt : elles contiennent la capture du joueur) :
- `planches/planche_rouille.png` — R1, R2, R3
- `planches/planche_noir.png` — N1, N2, N3 (+ 2 rangées de nuit)
- `planches/planche_gris.png` — G1, G2, G3
- `planches/planche_pie.png` — P1, P2, P3
- `planches/planche_ensemble.png` — une version de chaque robe (R1, N3, G1, P3)
- `planches/planche_forme.png` — N3 forme actuelle / corps +15 % et cornes +50 %

Images seules : `rendus/<ID>_capture.png` (incrustation), `<ID>_vol.png` (vol plané, fond neutre),
`<ID>_sol.png` (posé), `N*_capture_nuit.png`, `N*_vol_nuit.png`, `forme_(origine|gros)_(capture|vol|sol).png`,
`forme_info.json`. Textures 1024 × 512 prêtes pour le jeu : `textures/<ID>.png` (R1 … P3). Dans le dépôt :
`docs/images/robes.png` (R1, N3, G1, P3 en vol, fond neutre).

⚠ Les `*_capture*.png` et les planches contiennent la capture d'écran du joueur (privée) : ne pas les mettre dans le
dépôt ; les rendus sur fond neutre et les textures n'en contiennent pas.

Outils (dossier de travail `outils/` ; copiés dans `docs/outils/robes/`, sauf `ajuste_photo.py` et
`voir_ajust.py`, qui travaillent sur la capture, et les copies de `make_dragon3d.py` et `dragon_peinture.py`, remplacées
par celles de la racine du dépôt ; `robes_def.py` y est renommé `robes_versions.py`) :
- `make_dragon3d.py` (copie identique), `sources/bocdagla_low_poly_dragon/` (copie des données source) ;
- `dragon_peinture.py` (**copie modifiée**, 254 lignes de diff) : `make_texture` coupé en `prepare_texture` (atlas +
  occlusion, 9 s) et `paint_texture` (couleurs, 5 s par texture) ; motifs `robe_base`, `robe_overlay`,
  `_pie_value`, `_speckle`, champ du bord libre des ailes `edge_field` ; sans clé `motif`, la peinture est celle
  d'origine ;
- `robes_def.py` (les 12 palettes et motifs), `robes.py` (prep / paint / check), `rendu.py`, `robes_planches.py`
  (calib / panels / forme / sheets / sheet_forme), `forme.py` (déformation), `ajuste_photo.py` + `voir_ajust.py`
  (recherche de la pose du dragon de la capture), `stats_tex.py`, `img.py`, `planche.swift` (mise en page et textes).
- Code du jeu relevé : `jeu/*.txt` du dossier de travail (désassemblages cités plus bas).

Tout refaire (depuis le dépôt, avec les outils copiés ; fichiers écrits dans `$DBL_ROBES_WORK`, sinon un dossier
temporaire) : `python3 -I -B docs/outils/robes/robes.py . prep && python3 -I -B docs/outils/robes/robes.py . paint all
&& python3 -I -B docs/outils/robes/robes_planches.py panels` (rendus sur fond neutre ; `calib`, les incrustations,
`forme`, `sheets` et `sheet_forme` demandent en plus la capture privée et `ajuste_photo.py`) (≈ 2 min sur 8 cœurs).

## 3. Les 12 versions (valeurs de texture ; en jeu, de jour, × 0,4 sur les côtés à × 0,775 sur le dessus)

Selle identique pour toutes (cuir patiné, tapis bleu passé : la selle de la famille). « u » = unité du modèle source
(échine de 9,0 u = 7,7 cases).

| Version | Corps / dos | Ventre | Membranes (sombre / claire / veine) | Cornes (base → pointe) | Œil | Motif |
|---|---|---|---|---|---|---|
| **R1** Rouille actuelle (0.3.1) | #BA5E3E / #844032 | #E2AE74 | #74342E / #B2604A / #5A2622 | #968468 → #EEE6CE | #E8B246 | aucun (peinture 0.3.1) |
| **R2** Rouille cuivrée à sabliers | #B4744C / #8C583A | #D8B68A | #7A4A34 / #B67C56 / #623A28 | #6C5640 → #D8C8A6 | #C89C40 | taches_dos 0.1 ; contre_ombre 0.3 ; poussiere 0.6 ; bandes #582E20 (force 1.0, 1.35/u, largeur 0.22, sablier 1.3) |
| **R3** Vieille rouille lichénée | #964C3E / #6C362E | #C69C76 | #96623E / #D29C64 / #5C3026 | #605040 → #CEC4AC | #C48C3A | taches_dos 0.65 ; dos_plus 0.2 ; lichen #80846E (force 0.32) |
| **N1** Noir suie mat | #504A46 / #3A3634 | #6C6660 | #363232 / #56504E / #282525 | #342E2A → #8C8274 | #A67C34 | taches_dos 0.3 ; terne 0.7 ; terne_membrane 0.7 ; poussiere 0.85 |
| **N2** Noir bleuté à reflets | #3C3E46 / #2A2B33 | #5C606A | #2A2B33 / #4A4E5A / #202128 | #383A42 → #9C9EA0 | #B0A654 | taches_dos 0.25 ; terne 0.9 ; terne_membrane 0.88 ; poussiere 0.6 ; reflet peint #707C8E (force 0.45) ; bord des membranes #687286 (force 0.55) |
| **N3** Noir à ventre ocre et marques de braise | #48403C / #34302E | #C69054 | #342E2C / #564A44 / #282321 | #342E2A → #8C8274 | #D47C2C | taches_dos 0.2 ; terne 0.85 ; terne_membrane 0.8 ; poussiere 0.75 ; marques #925434 (flancs + échine, 1.25/u) ; bord des membranes #965230 (force 0.6) |
| **G1** Gris ardoise contre-ombré | #80868C / #585E68 | #D6D2C6 | #5C626A / #9CA2A8 / #4C525C | #8C867A → #E2DCCC | #C4B05C | taches_dos 0.25 ; contre_ombre 0.6 ; dos_plus 0.25 ; terne 0.95 |
| **G2** Gris-vert de truite moucheté | #787E6C / #545C50 | #D0C6A2 | #5C645A / #989E8C / #464C42 | #6E685A → #D6D0BC | #BEA046 | taches_dos 0.2 ; contre_ombre 0.4 ; taches #383C34 (cellule 0.26 u, densité 0.6, zone dos) ; taches #CCCAAC (cellule 0.32 u, densité 0.5, zone flancs) |
| **G3** Gris de vase à bandes | #867E72 / #665E56 | #CCC2AA | #625A52 / #9A9286 / #4C443E | #645C50 → #D2CAB6 | #B49646 | taches_dos 0.1 ; contre_ombre 0.25 ; poussiere 0.6 ; bandes #403A34 (force 1.0, 1.3/u, largeur 0.26, sablier -0.4) ; bord des membranes #4A423C (force 0.55) |
| **P1** Pie noire | #4C4846 / #3A3634 | #64605C | #383434 / #5C5654 / #2C2828 | #847864 → #ECE4CE | #96703E | taches_dos 0.2 ; terne 0.8 ; terne_membrane 0.8 ; poussiere 0.7 ; pie #E4DECE (seuil 0.52, ventre +0.3, tête +0.04, membranes 0.85) |
| **P2** Pie rouge à face blanche | #A86042 / #7A4634 | #D6B68E | #743A30 / #AE664E / #582822 | #968468 → #EEE6CE | #B4823C | taches_dos 0.25 ; pie #E4DECE (seuil 0.57, ventre +0.42, tête +0.3, membranes 0.0) |
| **P3** Couverture tachetée (appaloosa) | #7A6E62 / #5C524A | #C4BAA6 | #60564E / #968C80 / #4A423C | #5C5246 → #D4CCB6 | #968C6E | taches_dos 0.15 ; pie #E4DECE (seuil 0.72, ventre +0.1, tête +0, membranes 0, arrière 0.68) ; taches #48403A (cellule 0.2 u, densité 0.5, dans le blanc) ; bord des membranes #C4BCAC (force 0.5) |

Mesures (moyenne des pixels du dragon dans la texture, selle exclue) : R1 S 0,53 V 0,50 · R2 0,48/0,48 · R3 0,47/0,46 ·
N1 0,12/0,25 · N2 0,10/0,23 · N3 0,20/0,25 · G1 0,06/0,44 · G2 0,15/0,41 · G3 0,17/0,41 · P1 0,12/0,43 · P2 0,34/0,56 ·
P3 0,16/0,55. Les Noirs sont peints plus clairs que le taureau noir du jeu (V 0,20) : nos objets 3D reçoivent moins de
lumière que les animaux (0,4 d'ambiance + 0,375), à V 0,20 ils seraient une tache noire.

Ce que j'ai regardé et corrigé sur les planches : bandes de R2 et G3 d'abord invisibles (trop fines, trop déformées)
→ plus larges, plus régulières ; lichen de R3 qui virait au rose → gris-vert, moins couvrant ; N2 trop bleu marine →
plus sombre et plus terne ; marques de N3 orange vif → braise éteinte, plus petites ; mouchetures de G2 trop fines
pour l'échelle du jeu → 2 fois plus grosses ; P2 : membranes et doigts des ailes roses/blancs → ailes rouille unies ;
P3 : trop de blanc à l'avant → blanc surtout à l'arrière. Pas de texture à l'envers (R1 = texture validée en jeu, mêmes
UV), pas de couture visible (motifs peints en 3D sur le modèle, pas dans l'image).

## 4. Rendus : comment ils sont faits

- Caméra du jeu (élévation 30°, `make_dragon3d.project`) ; lumière de `ItemModelRenderer` (ambiance 0,4 + lumière
  d'en haut 0,375, sans reflet) ; vol = `DBLF_glide_00` (ailes ouvertes), posé = `DBLF_idle_00`, cap 187° (celui du
  dragon de la capture) et 120° pour le posé ; 66 px par case ; mêmes cadres pour les 12.
- **Étalonnage sur la capture** : la luminance des pixels du dragon du jeu sur la photo vaut **1,57 ×** celle de notre
  rendu R1 (5 %, 50 %, 95 % : photo 55 / 91 / 124, rendu étalonné 51 / 92 / 126). Une partie vient du téléphone
  (route à 176/176/145). Incrustations : gain 1,57 identique sur les 3 canaux (un gain par canal appris sur le seul
  rouge teintait les gris en magenta) ; fond neutre : exposition 1,35. **Le jeu montre donc le dragon plus clair que la
  simulation** : les Noirs seront un peu moins noirs en jeu que sur fond neutre.
- **Incrustation à côté et non à la place** : j'ai cherché la pose du dragon de la capture (silhouettes des 20 images
  de vol + glide, caps 172–205°, 108–160 px par case) ; meilleure : `DBLF_fly_14`, cap 187°, 126 px/case, mais
  recouvrement 0,59 seulement (cou plus bas et ailes plus étalées sur la photo : image d'animation ou prise de vue un peu
  différentes). Remplacer le dragon aurait laissé des morceaux rouille ; la version est donc posée au-dessus du champ, à
  la même échelle et au même cap, le vrai dragon du jeu restant visible en dessous pour comparer.
- Nuit (Noirs) : lumière de case (0,22 ; 0,26 ; 0,40), valeur d'illustration (étude A1 de la 0.3.1, non mesurée en
  jeu), appliquée aussi à la photo.

## 5. Recommandation par robe

- **Rouille des collines : R1** (texture actuelle, validée en jeu : « les couleurs sont mieux » ; c'est Vieille-Rouille
  de la lettre). Si on veut un motif : R2 (sabliers du copperhead) ; R3 donne des ailes ambrées très différentes.
- **Noir de gouffre : N3** (ventre ocre visible quand il est posé, marques de braise discrètes : se reconnaît de jour
  sans être un jouet ; la nuit, comme les deux autres, il disparaît presque, ce qui colle à « sort la nuit » mais il
  faudra l'ombre au sol / un son pour la jouabilité). N1 si l'on préfère le plus sobre (proche du taureau noir du jeu).
  N2 est le plus « fantasy ».
- **Gris de rivière : G1** (seul ton froid des quatre robes, se distingue tout de suite, crédible : héron). G3 (bandes
  de couleuvre d'eau) si l'on veut un motif ; G2 (truite) est proche de G1 vu de loin.
- **Pie calcaire : P3** (couverture d'appaloosa : silhouette la plus reconnaissable, rare, chevaux du Kentucky). P1
  (pie noire comme les vaches du jeu) est très lisible mais son noir le rapproche du Noir de gouffre ; P2 (Hereford) le
  rapproche de la Rouille.
- Limite commune : l'atlas réutilise le côté gauche pour le droit, **les motifs sont symétriques** (même tache des
  deux côtés). Des motifs asymétriques demanderaient un atlas non replié (2 fois moins de pixels par case, ou une
  texture 2048 × 512) et de nouvelles UV dans les 75 `.glb` — pour toutes les robes.

## 6. Démonstration de forme (planche_forme)

N3, corps 15 % plus épais (chaque sommet s'écarte de l'échine de 15 % de sa distance, plein sur le tronc, en fondu vers
la queue et la tête ; pattes et ailes suivent la surface sans s'étirer) et cornes 50 % plus longues (depuis leur base,
sans fente). Maillage déformé dans la pose de liaison : les 75 images suivraient. Contrôle : la forme « origine »
refaite par mon chemin redonne `DBLF_glide_00.glb` du mod à 2,2 × 10⁻⁷ case près.

Mesures : selle (hanches du cavalier) au repos **0,800 → 0,860 étage** (+0,15 case : les pieds descendent, tout le
dragon remonte), en vol 0,836 → 0,895 étage au-dessus de l'origine. Coût :
- 75 nouveaux `.glb` par forme (**+12,3 Mo**, maillages non partagés entre formes), 75 scripts de modèle ;
- **points de selle et de gueule par forme** dans `DBL_ModelData.lua` (le Lua place le cavalier et le feu avec ces
  points ; il faudrait une table `points` par forme et la choisir avec la robe) ;
- selle : suit la peau automatiquement (elle fait partie du maillage), rien à refaire à la main ;
- images d'animation : refaites par `make_dragon3d.py` (moins d'une minute pour 75 images) ;
- préchargement : 75 maillages de plus à lire (le temps de chargement des maillages n'a pas été mesuré seul) ;
- 72 images 2D de secours de plus (1,6 Mo) si l'on veut la forme aussi sans l'option 3D.
- **Bien moins cher pour « gros » : `item:setWorldScale(1.1)`** sur l'objet caché : `ItemModelRenderer.renderMain`
  @809-829 multiplie la transformation par `InventoryItem.worldScale` ; tout le dragon (selle comprise) grandit autour
  de son origine (sol sous la selle) ; le Lua n'a qu'à multiplier les points de selle et de gueule (x, y, z) et
  l'envergure de l'ombre par le même facteur. Aucun fichier en plus.

## 7. Faisabilité en jeu (mesurée, rien d'intégré)

### 7.1 Aujourd'hui
- 75 `.glb` statiques (`media/models_X/DragonBloodline/DBLF_<anim>_<NN>.glb`, 12 325 316 octets), 1 texture
  (`DBL_Dragon.png`, 559 534 o), `DBL_Models3D.txt` (75 blocs `model`, 15 512 o, `texture = DragonBloodline/DBL_Dragon`),
  `DBL_Frames.txt` (75 objets cachés `ItemType = base:normal`, `WorldStaticModel = DragonBloodline.DBLF_…`, 13 220 o),
  `DBL_ModelData.lua` (animations, points de selle/gueule), 72 images 2D de secours (1 573 017 o). Mod : 16,7 Mo.
- `DBL_Render.lua` : un exemplaire par image (`instanceItem(key)`, cache `items`), dessiné par
  `Render3DItem(item, case, x, y, z, rot)` dans `RenderOpaqueObjectsInWorld` ; **préchargement** : toutes les images
  dessinées à 500 cases du joueur, 8 par image du jeu, au moins 3 fois chacune et au moins 4 s (mesuré en jeu :
  « 2296 draws in 4.0 s ») ; d'ici là, 2D.

### 7.2 Ce que dit le code du jeu (42.22.2)
- `ItemModelRenderer.renderMain` @15-58 : modèle = `ScriptManager.getModelScript(item.getWorldStaticItem())`, texture =
  `ModelScript.getTextureName()` : **la texture est dans le script de modèle**, pas dans l'objet.
- `InventoryItem.getWorldStaticItem()` lit d'abord **`modData.worldStaticModel`** de l'exemplaire, puis
  `worldStaticModelsByIndex[modelIndex]`, puis le script de l'objet ; `setWorldStaticModel(String)` →
  `setWorldStaticItem` écrit `modData.worldStaticModel` ; appelé tel quel par le Lua vanilla
  (`media/lua/client/ServerCommands.lua:154` et `:164`). Variante vanilla : `WorldStaticModelsByIndex = a;b;c` dans le
  script de l'objet + `item:setModelIndex(k)` (clés `Key1` dans `scripts/generated/items/key.txt`).
- `ModelManager` : un `Model` par clé (maillage + texture + shader + statique) ; `Model.<init>` charge le maillage par
  `MeshAssetManager.load(AssetPath(meshName))` et `AssetManager.load` rend l'asset existant pour un même chemin : **le
  même .glb sert à toutes les textures** (chargé une fois), seule la texture (`Texture.getSharedTexture`) s'ajoute.
- Teinte : `renderMain` @67-87 passe `ImmutableColor(item.getColorRed/Green/Blue)` ; `renderModel` → `Shader.setTint`
  (sauf si une texture masque `<texture>TINT.png` existe : alors `ItemSmartTexture.setTintMask`, recalculée à chaque
  dessin) ; `hue` vaut 1 pour un modèle statique. → une teinte **multiplie** toute la texture, selle comprise : bonne
  pour ±10 % de variation individuelle, pas pour des taches blanches ou un gris.
- Vêtement : si l'objet a un `ClothingItem` et que le script de modèle n'a pas de texture, `renderMain` @384-491 prend
  `ItemVisual.getTextureChoice` (texture par exemplaire). Possible, mais demande un XML de vêtement + GUID : plus de
  risque que la solution des scripts, pour rien de plus.
- `Render3DItem` (`LuaManager$GlobalObject`) : si le modèle est en chargement il ne dessine **rien** ; s'il n'y a pas de
  modèle (nom faux) il dessine **l'icône de l'objet** à la place.

### 7.3 Ce que coûteraient 4 robes (méthode recommandée : un script de modèle par image et par robe)
```
model DBLF_fly_00_N            /* généré par make_dragon3d.py, une boucle de plus */
{
    mesh = DragonBloodline/DBLF_fly_00,
    texture = DragonBloodline/DBL_Dragon_N,
    static = true, scale = 1.0, undoCoreScale = true,
}
```
```lua
-- DBL_Render.lua : un exemplaire par (image, robe) ; mêmes 75 objets cachés
local it = instanceItem(key)                                    -- "DragonBloodline.DBLF_fly_00"
if robe ~= "R" then it:setWorldStaticModel(key .. "_" .. robe) end
```
| Poste | Aujourd'hui | Avec 4 robes |
|---|---|---|
| `.glb` | 75 (12,3 Mo) | inchangé (maillages partagés) |
| Textures | 1 (0,56 Mo) | 4 (+1,6 Mo pour N3, G1, P3 ; 0,49 à 0,58 Mo chacune) ; mémoire vidéo +6 à 8 Mo (3 × 1024 × 512 RVBA, mipmaps comprises) |
| Scripts de modèle | 75 blocs, 15,5 Ko | 300 blocs, ≈ 62 Ko |
| Objets cachés | 75 | 75 (inchangé) |
| Préchargement | 75 exemplaires, ≥ 225 dessins, ≥ 4 s | 300 exemplaires, ≥ 900 dessins = 113 images du jeu (≈ 1,9 s à 60 i/s) < plancher de 4 s → **≈ 4 s si les 3 textures se chargent dans ce temps** (à vérifier par la ligne « 3D: model frames preloaded (N draws in X s) ») |
| Images 2D de secours | 72 (1,6 Mo) | ×4 (+4,7 Mo) ; ou une seule série teintée par `getRenderer():render(…, r, g, b, a)` (approximatif, ne fait pas de taches) |
| Réseau (MP) | — | un champ `robe` dans l'état du dragon envoyé aux clients ; sauvegardes 0.4 sans robe → Rouille |

Autres changements de code : choix de la robe (dragon de la famille : la robe de la lettre ; sauvages : tirage
pondéré, Pie rare) dans `DBL_Sim`/`DBL_Server`, `DBL_Render` (exemplaires et préchargement par robe, images 2D par robe),
`make_dragon3d.py` (boucle sur les robes : textures, scripts, images 2D), README/CREDITS.

### 7.4 Risques
1. **Préchargement** : `Render.drawWorld` marque le dragon « dessiné en 3D » dès qu'il appelle `Render3DItem`, même si
   le modèle charge encore (rien n'est alors dessiné) → une robe non préchargée = dragon **invisible** quelques images
   (pas de 2D). Il faut précharger toutes les robes (ou celles présentes) avant la 3D.
2. Un nom de modèle de robe faux → `Render3DItem` dessine l'icône `Item_DBL_Dragon` dans le ciel.
3. Non testé en jeu : `setWorldStaticModel` sur un exemplaire hors du monde (code lu : lu à chaque dessin depuis
   `modData`) ; à vérifier par un essai court avant d'écrire tout le reste.
4. Motifs symétriques (atlas replié) ; changer cela touche les 75 `.glb`.
5. Noirs de nuit presque invisibles (voulu par l'histoire, mais un Noir sauvage qui attaque la nuit doit rester
   repérable : ombre, cri).
6. Le jeu éclaire le dragon plus fort que la simulation (× 1,57 sur la photo, téléphone compris) : à revoir en jeu,
   surtout pour les Noirs et la Pie (blanc à #E4DECE, vu au plus #B0AC9F de jour selon la simulation).
7. Photo au téléphone : couleurs, moiré et balance des blancs indicatifs ; seules les comparaisons dans une même image
   comptent.

## 8. Sources
- Modèle 3D : bocdagla, « Low Poly Dragon Model 3D », https://bocdagla.itch.io/low-poly-dragon (CC BY), repeint et sellé
  par Dragon Bloodline.
- Code du jeu 42.22.2 (désassemblé avec `jd.py`, extraits dans le dossier de travail) : `ItemModelRenderer`
  (`renderMain`, `renderModel`, `checkSmartTexture`, `initTextureName`), `WorldItemModelDrawer.renderMain`,
  `ModelScript.getTextureName(Z)`, `InventoryItem` (`getWorldStaticItem`, `setWorldStaticItem`, `setWorldStaticModel`,
  `tryGetWorldStaticModelByIndex`, `setModelIndex`, `setColorRed`, `setWorldScale`, `getClothingItem`), `ModelManager`
  (`loadModelInternal`, `createModelKey`), `Model.<init>`, `AssetManager.load`, `LuaManager$GlobalObject.Render3DItem`.
- Scripts et Lua vanilla : `media/scripts/generated/models_items.txt` (97 modèles sur le maillage
  `WorldItems/Magazine`), `media/scripts/generated/items/key.txt` (`WorldStaticModelsByIndex`),
  `media/lua/client/ServerCommands.lua:154,164` (`setWorldStaticModel`).
- Dépôt : `make_dragon3d.py`, `dragon_peinture.py`, `DBL_Render.lua`, `docs/modele3d.md`, `docs/recherche/11_univers_histoire.md`
  (§ 4 B, § 6), CHANGELOG 0.3.1 ; mesures de style A1 de la 0.3.1 (notes de travail, hors dépôt).
- Capture d'écran du joueur (privée, hors dépôt), convertie en BMP par `sips`.

## 9. Les formes de la 0.4.3 (Massif, Élancé, Vieux bélier)

Rapport de l'agent des formes (2026-11-29), résumé sans les chemins de travail. Le joueur a choisi, après la
démonstration du § 6 et des essais : **Noir de gouffre = « Massif des gouffres »** (corps épais, cou court, cornes de
buffle, 12 % plus grand), **Gris de rivière = « Élancé »** (cou et queue de héron, ailes longues), **Pie calcaire =
« Vieux bélier »** (cornes enroulées, collerette) ; la Rouille des collines garde la forme actuelle. Outil :
`docs/outils/formes_dragon.py` (un seul fichier, Python standard, n'utilise que `make_dragon3d.py`,
`dragon_peinture.py` et le modèle de `sources/`).

**Méthode.**
- Déformation **par os** : chaque os a une échelle (épaisseur, longueur, épaisseur) dans son propre repère ; matrice
  de peau = W'_j · S_j · IBM_j ; la translation locale de chaque os enfant est multipliée par l'échelle de son parent,
  au repos et dans chaque clé d'animation. Le squelette s'allonge, les animations restent les mêmes rotations ; mêmes
  poids, mêmes faces : pas de trou.
- **Cornes** (une grande et une collerette de 4 pointes de chaque côté) recoupées deux fois pour pouvoir les courber
  (longueur, épaisseur, visée, arc, spirale ; la base ne bouge pas) ; **crête** du dos poussée hors de la selle ;
  **échelle générale** (massif × 1,12).
- **Selle refaite** sur chaque corps par `Saddle.build` de `make_dragon3d.py` (rayons lancés sur la peau du corps
  déformé, à la taille d'un personnage du jeu) : plus étirée de 40 % sur le massif comme dans la démonstration. Même
  nombre de sommets et de faces que la selle actuelle (vérifié à chaque génération) : chaque coin de face garde les UV
  de la selle actuelle, les textures N3, G1 et P3 restent justes. Point de selle (hanches du cavalier) recalculé sur
  le nouveau siège ; point **passager** par image (0,6 case derrière la selle, à la hauteur du dos ou de la
  couverture à cet endroit).
- **Preuve** : la forme actuelle, passée par exactement le même chemin (squelette mis à l'échelle × 1, selle refaite,
  UV transférées), redonne les **75 `.glb` du mod octet pour octet** et ses **75 points** de selle et de gueule
  (`formes_dragon.py <dépôt> <sortie> verifier`, 6,5 s). Refait depuis le dépôt à l'intégration : 75/75 identiques ; et
  `generer` redonne les 450 fichiers des trois formes intégrés au mod octet pour octet.

**Contrôle des 3 × 75 images** (`controle`) : aucun trou (écart nul à toutes les coutures) ; 5 à 23 triangles
retournés sur 3 682 au plus par image, presque tous de petites faces de sangles et d'étriers dont le sens suit le
nouveau corps ; croisements autour de la selle du même ordre que sur la forme actuelle (qui en a déjà, cachés) ;
aucun croisement visible en gros plan sur 4 images et 2 côtés.

**Mesures.**

| | Actuelle (R) | massif (N) | elance (G) | belier (P) |
|---|---|---|---|---|
| Échelle générale | 1 | 1,12 | 1 | 1 |
| Envergure en vol plané (cases) | 8,0 | 8,8 | 9,0 | 8,0 |
| Selle au repos / en vol (étage) | 0,800 / 0,818 | 0,957 / 0,993 | 0,841 / 0,850 | 0,779 / 0,793 |
| Passager, z moyen au repos / en vol (étage) | = selle | 0,908 / 0,893 | 0,777 / 0,755 | 0,755 / 0,729 |
| Gueule au repos (cases devant ; étage) | 2,46 ; 0,73 | 2,49 ; 0,73 | 2,85 ; 0,92 | 2,53 ; 0,68 |
| Gueule en vol | 2,86 ; 0,49 | 2,79 ; 0,53 | 3,50 ; 0,55 | 2,89 ; 0,44 |
| Tronc sous les jambes du cavalier (demi-largeur, case) | 0,43 | 0,53 | 0,35 | 0,39 |
| 75 `.glb` | 12,3 Mo | 13,3 Mo | 13,5 Mo | 13,5 Mo |
| Sommets / triangles | 4 478 / 3 292 | 4 816 / 3 682 | 4 898 / 3 682 | 4 914 / 3 682 |
| 72 images 2D | 1,6 Mo | 1,4 Mo | 2,0 Mo | 1,7 Mo |

Les + 390 triangles viennent des cornes recoupées. Génération : environ 25 s par forme (75 images 3D en 2 à 5 s,
images 2D en 20 s), 1 min 15 pour les trois sur 8 cœurs.

**Intégration (0.4.3).** Fichiers du paquet copiés tels quels dans `media/` : `models_X/DragonBloodline/<forme>/`,
`scripts/DragonBloodline/DBL_Models3D_<forme>.txt` (modèles `<image>_Nmassif`, `_Gelance`, `_Pbelier` : noms
nouveaux, rien n'est remplacé), `lua/shared/DragonBloodline/DBL_ModelData_<forme>.lua` (`SHAPES_DATA.<forme>`, même
contrat que `MODEL`, `scale = 1.0` : l'échelle est déjà dans les fichiers) et `DBL_SpriteData_<forme>.lua`
(`SHAPES_SPRITES.<forme>`, `folder`), `textures/DragonBloodline/<forme>/`. Dans `DBL_Robes.lua` : trois entrées de
`Robes.SHAPES` et le champ `shape` des robes N, G, P. Ce que la 0.4.3 ajoute au code de la 0.4.2 : images 2D lues
dans le dossier de la forme, passager assis sur le point `passenger` de l'image (`Render.passengerWorld`), cône du
souffle parti de la gueule de la forme (`Robes.mouthShift`, chez le joueur et sur le serveur), préchargement des
modèles de chaque robe dans sa forme, forme actuelle si les fichiers d'une forme manquent (`Robes.shapeOfRobe`).
Le cavalier garde la même pose de jeu : sur le massif, ses mollets entrent d'environ 0,1 case de plus dans les
flancs ; aux genoux, l'écart est de 0,02 case au plus.

**Images** : `docs/images/formes_vol.png`, `formes_sol.png` (rendus `formes_4_vol.png`, `formes_4_sol.png` de l'outil,
cap 200° en vol et 120° posé, même échelle, alignés sur la selle, fond neutre ; aucune capture d'écran).
