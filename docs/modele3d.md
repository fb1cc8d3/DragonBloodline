# Le dragon 3D (v0.2, texture peinte) : fabrication et repères

Le jeu sait dessiner un modèle 3D n'importe où dans le monde avec la fonction Lua `Render3DItem`, mais seulement
un modèle **sans squelette** (`ItemModelRenderer.renderModel` s'arrête si le modèle n'est pas `static`).
`make_dragon3d.py` prend donc le dragon animé de bocdagla (CC BY, `sources/bocdagla_low_poly_dragon/`) et fige
chaque image de ses animations en un modèle immobile ; le Lua les enchaîne comme un dessin animé.

« V » = vérifié dans le code du jeu 42.22.2 (`projectzomboid.jar`, lu avec `docs/recherche/outils/jd.py` ;
`@n` = position dans le code compilé), « D » = déduit, à confirmer par le test en jeu.

## Régénérer

```sh
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .     # ~40 s, 8 cœurs (texture comprise)
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod          # icône, affiche, ombre, sons
```

`make_dragon3d.py` importe `dragon_peinture.py` (atlas, normales, occlusion, peinture ; Python standard).
Options : `--palette origine|alt1|alt2|alt3` (couleurs tirées des palettes de l'auteur, ternies) au lieu de la
rouille par défaut ; seule la texture `DBL_Dragon.png` change (mêmes modèles, mêmes UV).
`--texture-v-inverse` : texture écrite retournée de haut en bas (voir « Texture » plus bas).

## Ce que fait le script

1. **Lit** `Dragon2.glb` (données : JSON et tableaux de nombres, rien n'est exécuté ; pas de lien externe).
2. **Pose** chaque image : l'animation source, échantillonnée, plus des rotations ajoutées aux os avant la peau :
   - queue : onde latérale qui court vers le bout (fouet en vol : 5 à 16° par os ; balancement au repos) —
     le vol d'origine ne bouge la queue que de haut en bas ;
   - cou : petit mouvement de tête au repos et en vol plané ;
   - repos : les ailes dressées de `Idle_loop` cachaient le cavalier ; elles prennent la pose basse de la marche
     (`Walk_menacing_loop` à 0,83 s) ; au décollage elles passent de cette pose à celle de l'animation ;
   - vol battu : le corps monte et descend de 0,06 case avec les battements.
3. **Selle** construite par le script (aucune licence en plus) : tapis bleu à galon doré, siège de cuir avec
   pommeau et troussequin, quartiers, deux sangles avec boucles d'acier, étrivières et étriers, sacoches.
   Elle est collée à la peau par lancer de rayons sur le dos (pose de repos) ; chaque sommet prend les poids
   d'os du point de peau sous lui : elle suit le dos à chaque image. Taille : pour un personnage du jeu
   (1,47 case de haut : corps de 0,98 unité × 1,5). Le **point de selle** est le creux du siège (hanches du
   cavalier).
4. **Texture peinte** (une seule : le jeu n'en prend qu'une par modèle), `DBL_Dragon.png` 1024 × 512 RVB,
   faite par `dragon_peinture.py` (détails plus bas, « Texture »). Le modèle d'origine n'a pas de vraies UV
   (chaque face pointe une case d'une palette 4 × 4) : le script en crée (atlas d'îlots). Les rôles des faces
   (peau, membrane, os des ailes, corne, griffe, œil, gueule ; cuir, siège, sangle, acier, tapis, galon de la
   selle) choisissent la matière peinte.
5. **Taille** : envergure 8 cases en vol plané (échelle 0,852 case par unité du fichier source) ; selle à
   0,80 étage (1,96 case) au repos ; pieds à la hauteur 0 au repos, en marche et en attaque (décalage par
   animation), au début du décollage ; vol et plané gardent le décalage du repos.
6. **Fichiers** : un `.glb` par image (un nœud, un maillage, une primitive, une matière, positions, normales,
   UV, indices 16 bits), relus et vérifiés (en-tête, morceaux alignés sur 4 octets, vues dans le tampon,
   min/max des positions, indices, normales unitaires, UV dans [0, 1], données relues = données écrites).
   Normales lissées par groupe : peau 80° (corps, cou, queue, tête, pattes : plus de facettes dures),
   os des ailes 70°, cornes et griffes 45°, membranes et yeux 30° (bords nets) ; selle 50° par pièce. Chaque
   pièce de la selle est un volume fermé, orienté vers l'extérieur (auparavant ses normales pointaient
   vers le dragon : le dessus de la selle ne recevait que la lumière ambiante).

| Animation | Source | Images | Images/s | Boucle |
|---|---|---|---|---|
| `fly` | Flying_loop (1,67 s) | 20 | 12 | oui |
| `glide` | Flying_loop à 0 s (ailes à plat) | 2 | 1 | oui |
| `takeoff` | GroundToFly (0,83 s) | 10 | 10,8 | non (à l'envers pour se poser) |
| `idle` | Idle_loop (5 s) | 16 | 3,2 | oui |
| `attack` | Attack (0,92 s) | 11 | 10,9 | non |

La marche (`walk`, Walk_menacing_loop, 16 images) n'est plus livrée depuis la 0.6 : le Lua ne la choisissait jamais
(`DBL_World.lua`, `target`), et ses 16 images × 4 formes pesaient 10 Mo.

`make_dragon3d.py` fabrique ces 59 images complètes : 3 292 triangles et 4 478 sommets chacune (dragon 2 004
triangles, selle 1 288), environ 164 Ko chacune, 9,7 Mo en tout (75 images et 12,3 Mo avant la 0.6) ; texture 0,56 Mo.

## Le dragon livré depuis la 0.6 : version allégée « D »

Après `make_dragon3d.py` et `docs/outils/formes_dragon.py`, `docs/outils/leger/versions_legeres.py . appliquer D`
remplace les images du mod par la version choisie par le joueur (page de comparaison de 4 versions, 2026-12-04) :

| Animation | Images livrées | Images/s | Change |
|---|---|---|---|
| `fly` | 20 | 12 | non |
| `glide` | 2 | 1 | non |
| `takeoff` | 10 | 10,8 | non |
| `idle` | **8** (une sur deux) | **1,6** | même durée de boucle |
| `attack` | **8** | **7,6** | mêmes instants, même durée |

- Maillage simplifié dans Blender 5.3, sans fenêtre (`docs/outils/leger/blender_decimer.py`) : dragon « Decimate
  Collapse » à 50 % avec la symétrie, pièces fragiles presque gardées (cornes, griffes, yeux, gueule, queue, peau sous
  la selle) ; selle « Decimate Planar » à 15° ; normales reprises du maillage complet. Les maillages allégés et les
  `.blend` sont gardés dans `docs/outils/leger/blender/` : l'outil les relit sans relancer Blender.
- Rouille : 1 958 triangles et 3 267 sommets par image (5,6 Mo pour 48 images) ; formes : 2 350 à 2 466 triangles.
- Toutes les images d'une forme gardent la même topologie, les mêmes UV et la même texture ; les points (selle,
  gueule, passager) et la hauteur des pieds restent ceux calculés sur les images complètes.
- 192 modèles en tout (48 × 4 formes), 24,9 Mo de `.glb` ; preuve : `versions_legeres.py . verifier <sortie>`
  refait la version D et la compare au mod octet pour octet.

## Texture (`dragon_peinture.py`)

- **Atlas** : faces groupées en îlots presque plans (normales à moins de 55° de la face de départ, pas de
  recouvrement, îlot creux refusé), projetés à plat, tournés au plus petit rectangle, rangés « ligne
  d'horizon » avec 4 pixels de marge recopiée (pas de liseré au filtrage). Le maillage est exactement
  symétrique en pose de liaison : le côté droit réutilise les îlots du côté gauche (deux fois plus de pixels).
  Densité : 67 pixels par case sur la peau (comme les animaux du jeu : vache, cerf en 256 × 256), 0,8 à 2 fois
  selon la pièce (selle plus fine, dessous de selle caché très peu).
- **Peinture** en 3D (pose de liaison), donc sans couture visible : écailles (cellules de Worley, plus
  grandes sur le dos, petites sur la tête et les pattes), ventre en plaques le long de l'échine, taches
  sombres sur le dos, variations lentes de teinte, poussière vers le bas et dans les creux, usure claire
  sur les arêtes saillantes ; membranes plus sombres près des os, plus claires au milieu, veines en rayons
  depuis le poignet ; cornes et griffes os sale (base sombre, pointe ivoire, anneaux) ; selle en cuir grainé
  et rayé, siège patiné, sangles sombres, acier terni et rouillé, tapis de laine bleu passé, galon ocre.
- **Occlusion ambiante** cuite dans la texture : 96 directions, cartes de profondeur 256 × 256 ; le corps et
  la selle ne sont pas assombris par les ailes (elles bougent d'une image à l'autre) ; les membranes
  prennent la moyenne de leurs deux faces ; un peu plus de lumière du ciel que du sol (dessous plus sombre).
- **Couleurs** : rouille et sang séché ternis (dos plus sombre, ventre ocre plus clair et plus chaud),
  peintes plus claires que la couleur voulue à l'écran car le jeu les montre à 40-78 % (paragraphe suivant).
- **Sens des UV** (D) : UV (0, 0) = coin haut gauche de l'image, comme glTF. Chaîne : l'importeur glTF
  d'Assimp retourne v (convention OpenGL), puis V `ImportedStaticMesh.processAiScene` refait V = 1 − v, comme
  pour les modèles .X/.FBX du jeu. Si le premier test montre un dragon aux couleurs mélangées par bandes
  horizontales, régénérer avec `--texture-v-inverse`.

## Lumière du jeu sur le modèle

- V `ItemModelRenderer.DoRender` (lumière de la case prise par `IsoGridSquare.interpolateLight` dans `init`) :
  ambiance = 0,4 × lumière de la case ; lumières 0 à 3 éteintes ; lumière 4 = 0,375 × lumière de la case,
  dans la direction (0, 5, −2) tournée de l'angle du modèle (elle tourne avec lui : d'en haut, un peu du côté
  gauche du dragon, D pour le côté).
- V `basicEffect.frag` : couleur = texture × min(1, ambiance + Σ lumière × max(0, n · l)), sans reflet ; les
  deux faces d'un triangle reçoivent la même normale.
- Conséquence : en plein jour la texture est montrée entre 40 % (faces dans l'ombre) et 78 % (dessus) ; la
  nuit, tout est multiplié par la lumière (bleutée) de la case. Le relief vient donc surtout de la texture
  (occlusion, creux des écailles), d'où sa peinture. Les aperçus (`scene_tris` avec une texture) imitent ce
  calcul ; les images de présentation (`make_assets.py`, `docs/outils/dragon_imgs.py`) l'exposent × 1,25.

## Comment le jeu place le modèle (`Render3DItem(objet, case, x, y, z, rot)`)

- V `LuaManager$GlobalObject.Render3DItem` @21 appelle `WorldItemModelDrawer.renderMain(objet, case, case, x,
  y, z, 0, rot, true)`. Si le modèle n'est pas prêt (`NoModel`, `Failed`), il dessine à la place l'icône 2D de
  l'objet (@43-431) : d'où l'icône `Item_DBL_Dragon.png`, qui signale un modèle qui ne se charge pas.
- V `WorldItemModelDrawer.renderMain` @12-24 : rien en 3D si l'option « objets 3D au sol » est coupée
  (`Core.isOption3DGroundItem`) → le Lua doit tester `getCore():isOption3DGroundItem()` et prendre alors les
  images 2D. @115-161 : z + 0,00175 étage. `renderAtlasTexture` @9-17 : avec rot >= 0, jamais d'image en cache,
  toujours la vraie 3D.
- V `ItemModelRenderer.renderMain` @15-46 : modèle = `ScriptManager.getModelScript(objet.getWorldStaticItem())` ;
  @786-829 : échelle = `scale` du script × `worldScale` de l'objet ; @882-904 : **rot >= 0 → angle = (0, rot, 0)**,
  rot < 0 → les rotations X, Y, Z enregistrées dans l'objet.
- V `ItemModelRenderer.init` @134-415 : transformation = identité (pas de correctif d'arme pour un modèle au sol),
  puis l'inverse d'une attache « world » s'il y en a une (pas chez nous), puis la transformation du nœud du
  maillage (`ProcessedAiScene.initMeshTransform` : nœud × parents ; identité dans nos fichiers).
- V `ItemModelRenderer$WorldModelCamera.Begin` : `Core.DoPushIsoStuff(x, y, z, 0, false)`, puis rotation de −π
  autour de Y, puis angle.x, **angle.y**, angle.z en **degrés** (× 0,0174533) autour de X, Y, Z.
- V `Core.DoPushIsoStuff` @296-451 : vue = échelle · Rx(30°) · Ry(135°) · T(−(x − camX), (z − camZ) × 2,44949,
  −(y − camY)) · S(−1,5 ; 1,5 ; 1,5) · Ry(π) · T(0 ; −0,48 ; 0). Un étage = 2,44949 unités, une case = 1 unité :
  le calcul redonne exactement `IsoUtils.XToScreen/YToScreen` (64 px et 32 px par case, 192 px par étage).
- D Le décalage T(0 ; −0,48 ; 0) (× 1,5 = 0,72 unité = 56,4 px) compense `IsoCamera.playerOffsetY = −56`
  (`PlayerCamera.center` @113-126 : le personnage est dessiné 56 px sous le centre de l'écran, la 3D est centrée).
  Personnages, portes et objets ont le même décalage. Conséquence : **l'origine du modèle s'affiche sur le point
  (x, y, z)** du monde.
- V `FileTask_LoadMesh.loadGLTF` @19-63 : étapes Assimp MAKE_LEFT_HANDED, LIMIT_BONE_WEIGHTS, TRIANGULATE,
  OPTIMIZE_MESHES, REMOVE_REDUNDANT_MATERIALS, JOIN_IDENTICAL_VERTICES, FIND_INSTANCES ; ni échelle ni rotation.
  D MAKE_LEFT_HANDED (Assimp) change z en −z. V `ImportedStaticMesh.processAiScene` : V = 1 − v d'Assimp (qui a
  déjà retourné v) et ordre des sommets des faces inversé ; `renderModel` @217-231 : `cullFace` −1 (défaut,
  `ModelScript.<init>`) → les deux faces sont dessinées.
- V `ModelScript.Load` @352-473 : `undoCoreScale = true` multiplie `scale` par 2/3. Preuve dans les fichiers du
  jeu : `media/models_X/IsoObject/stairs4.glb` (script `undoCoreScale = true`) mesure x −0,5..0,5 et
  y 0..2,449 : une case de large, un étage de haut, +Y en haut.

**Bilan** (avec `scale = 1.0`, `undoCoreScale = true`, `worldScale` 1) : 1 unité du `.glb` = 1,5 × 2/3 = **1 case** ;
+Y du `.glb` = le haut ; +X du `.glb` → direction (cos rot, sin rot) du monde ; +Z → (−sin rot, cos rot)
(monde du jeu : x vers l'est, y vers le sud). Le `.glb` est donc écrit **tête vers +X, gauche du dragon vers −Z,
origine au sol à la verticale de la selle au repos**, et :

```lua
rot = (MODEL.yawOffsetDeg + MODEL.yawSign * math.deg(math.atan2(dy, dx))) % 360   -- 0 = est, 90 = sud
-- yawOffsetDeg = 0, yawSign = 1 ; rot doit rester >= 0
```

Les points de `DBL_ModelData.lua` (selle, gueule) sont dans le repère du contrat : x = cases vers l'avant,
y = cases vers la gauche, z = étages. Position monde d'un point pour un cap (hx, hy) unitaire :
`X = x0 + p.x * hx + p.y * hy`, `Y = y0 + p.x * hy - p.y * hx`, `Z = z0 + p.z`.

Autres points vérifiés : la texture `DragonBloodline/DBL_Dragon` est lue dans `media/textures/…png`
(`Model.<init>`, `initTextureName`) ; `mesh = DragonBloodline/DBLF_x` sans extension cherche `.fbx`, puis `.glb`,
puis `.x` dans `media/models_X/` (`FileTask_AbstractLoadModel.checkExtensionType`) ; un `WorldStaticModel` sans
module n'est cherché que dans `Base` (`ScriptBucketCollection.getScript`), d'où `DragonBloodline.DBLF_x`.
`InventoryItem.getWorldStaticItem` lit d'abord `modData.worldStaticModel` : un seul objet suffirait aussi, en
changeant ce champ à chaque image.

## Premier test en jeu : ce qu'il faut regarder

1. **Sens** : dragon posé au cap 0 (est) puis 90 (sud) : la tête doit pointer vers le bas-droite puis le
   bas-gauche de l'écran. Si elle pointe à l'opposé ou tourne à l'envers : `yawSign = -1` (miroir d'Assimp
   différent de prévu) ou `yawOffsetDeg` = 90 / 180 / 270.
2. **Sol et origine** : posé à z = étage du sol, les pieds touchent le sol ; le cavalier placé au point de selle
   est assis dans le creux du siège. S'ils flottent ou s'enfoncent d'environ 0,3 étage, c'est le décalage
   −0,48 qui ne se compense pas comme prévu : corriger z.
3. **Taille** : envergure en vol plané ≈ 8 cases ; la selle (0,8 étage) passe au-dessus de la tête d'un
   personnage debout. Dragon 1,5 fois trop grand = `undoCoreScale` ignoré (mettre `scale = 0.6667`).
4. **Couleurs** : dragon brun rouille couvert d'écailles, ventre ocre, ailes plus sombres veinées, cornes os,
   selle de cuir brun sur tapis bleu passé. Des couleurs mélangées (bandes, morceaux de selle sur la peau)
   voudraient dire des UV lues à l'envers : régénérer avec `--texture-v-inverse`.
5. **Chargement** : chaque image se charge au premier dessin (`Loading`, rien d'affiché pendant ce temps) ;
   « objets 3D au sol » coupé → images 2D du Lua. Regarder aussi la profondeur (dragon caché ou non derrière
   les bâtiments, D) et la lumière de nuit (couleur de la case passée à `Render3DItem`).

## Images 2D de secours

Mêmes images rendues en 2D (`DBL_<anim>_<i>_<dir>.png`, 48 px par case, caméra du jeu : 30° au-dessus de
l'horizon, 45° de côté ; direction 0 = est puis sens horaire) : vol 6 images, plané 1, repos 1, décollage 1
(ailes levées), × 8 directions. Ancrage (ax, ay) = point de selle ; `DBL_SpriteData.lua` donne taille et ancrage.
