# Le dragon 3D (v0.2) : fabrication et repères

Le jeu sait dessiner un modèle 3D n'importe où dans le monde avec la fonction Lua `Render3DItem`, mais seulement
un modèle **sans squelette** (`ItemModelRenderer.renderModel` s'arrête si le modèle n'est pas `static`).
`make_dragon3d.py` prend donc le dragon animé de bocdagla (CC BY, `sources/bocdagla_low_poly_dragon/`) et fige
chaque image de ses animations en un modèle immobile ; le Lua les enchaîne comme un dessin animé.

« V » = vérifié dans le code du jeu 42.22.2 (`projectzomboid.jar`, lu avec `docs/recherche/outils/jd.py` ;
`@n` = position dans le code compilé), « D » = déduit, à confirmer par le test en jeu.

## Régénérer

```sh
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .     # ~15 s, 4 cœurs
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod          # icône, affiche, ombre, sons
```

Option : `--palette origine|alt1|alt2|alt3` (palettes de l'auteur) au lieu du rouge par défaut ; seule la
texture `DBL_Dragon.png` change (mêmes modèles, mêmes coordonnées de texture).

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
4. **Couleurs** : une seule texture (le jeu n'en prend qu'une par modèle), `DBL_Dragon.png` 128 × 16 : 16 bandes
   verticales de couleur unie ; chaque face prend le milieu d'une bande (U), V = 0,5, ce qui rend le résultat
   insensible à un retournement vertical de l'image. Rôles : corps rouge, dos plus sombre, ventre doré (faces
   tournées vers le bas), membranes rouge foncé, os des ailes, cornes et griffes ivoire, yeux, gueule, cuir,
   sangles, acier, tapis, galon.
5. **Taille** : envergure 8 cases en vol plané (échelle 0,852 case par unité du fichier source) ; selle à
   0,80 étage (1,96 case) au repos ; pieds à la hauteur 0 au repos, en marche et en attaque (décalage par
   animation), au début du décollage ; vol et plané gardent le décalage du repos.
6. **Fichiers** : un `.glb` par image (un nœud, un maillage, une primitive, une matière, positions, normales,
   UV, indices 16 bits ; normales lissées entre faces de moins de 40°), relus et vérifiés (en-tête, morceaux
   alignés sur 4 octets, vues dans le tampon, min/max des positions, indices, normales unitaires, UV dans
   [0, 1], données relues = données écrites).

| Animation | Source | Images | Images/s | Boucle |
|---|---|---|---|---|
| `fly` | Flying_loop (1,67 s) | 20 | 12 | oui |
| `glide` | Flying_loop à 0 s (ailes à plat) | 2 | 1 | oui |
| `takeoff` | GroundToFly (0,83 s) | 10 | 10,8 | non (à l'envers pour se poser) |
| `idle` | Idle_loop (5 s) | 16 | 3,2 | oui |
| `walk` | Walk_menacing_loop (1,67 s) | 16 | 9,6 | oui |
| `attack` | Attack (0,92 s) | 11 | 10,9 | non |

75 images, 3 292 triangles chacune (dragon 2 004, selle 1 288), environ 126 Ko chacune, 9,4 Mo en tout.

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
4. **Couleurs** : rouge, ventre doré, selle brune sur tapis bleu ; des couleurs mélangées voudraient dire une
   texture retournée de gauche à droite.
5. **Chargement** : chaque image se charge au premier dessin (`Loading`, rien d'affiché pendant ce temps) ;
   « objets 3D au sol » coupé → images 2D du Lua. Regarder aussi la profondeur (dragon caché ou non derrière
   les bâtiments, D) et la lumière de nuit (couleur de la case passée à `Render3DItem`).

## Images 2D de secours

Mêmes images rendues en 2D (`DBL_<anim>_<i>_<dir>.png`, 48 px par case, caméra du jeu : 30° au-dessus de
l'horizon, 45° de côté ; direction 0 = est puis sens horaire) : vol 6 images, plané 1, repos 1, décollage 1
(ailes levées), × 8 directions. Ancrage (ax, ay) = point de selle ; `DBL_SpriteData.lua` donne taille et ancrage.
