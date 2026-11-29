# Dragon Bloodline — mod Project Zomboid (Build 42)

<img src="docs/images/affiche.png" width="320" alt="Un dragon rouge sellé, monté par un survivant, crache du feu au-dessus des toits au coucher du soleil">

Des dragons survolent le Kentucky. S'ils te croisent quand tu es dehors, ils peuvent piquer sur toi :
griffes ou feu. Les personnages nés dans une **famille de dragonniers** sont épargnés, et eux seuls
peuvent appeler un dragon, s'asseoir dans sa selle, voler et cracher du feu sur les zombies.

Version **0.3.2** · jeu 42.22 et plus · solo et **multijoueur** (nouveau en 0.3.0 : tous les joueurs voient les
mêmes dragons, et n'importe quel joueur peut monter derrière un dragonnier). Le solo a été testé en jeu
jusqu'à la 0.3.1 (42.22.2, mode debug) ; le multijoueur n'est vérifié que par le banc d'essai hors jeu, **pas
encore en jeu**.
Identifiants : Mod ID `DragonBloodline` · trait `dragonbloodline:dragonrider` · Workshop ID : pas encore publié.
L'état des tests en jeu de chaque version est dans [CHANGELOG.md](CHANGELOG.md).

*Le dragon est le modèle « Low Poly Dragon Model 3D » de bocdagla, sous licence CC BY, modifié pour ce
mod : crédit complet dans [Sources et outils](#ressources-de-tiers-incluses).*

## Aperçu

| | Quoi | Ce que c'est |
|---|---|---|
| <img src="docs/images/icone_trait_dragonnier.png" width="72" alt="Icône du trait : tête de dragon rouge en pixel art"> | **Lignée de dragonniers** (un trait) | trait à prendre à la création du personnage (4 points) : seul moyen de monter un dragon |
| <img src="docs/images/icone_mod.png" width="64" alt="Icône du mod : petit dragon rouge en vol"> | **Le dragon** (une créature, pas un objet) | dragon rouge de 8 cases d'envergure, avec une selle ; sauvage ou appelé par un dragonnier |

<img src="docs/images/vol_dragon.png" width="400" alt="Animation : le dragon rouille sellé, à la peau écaillée, bat des ailes en vol">

*Le cycle de vol (20 images, 12 par seconde comme dans le jeu). Rendu des modèles du mod avec l'angle de
caméra du jeu, sans son éclairage : ce n'est pas une capture en jeu. Dragon de bocdagla (CC BY), nouvelle
texture peinte (0.3.1), selle ajoutée, queue et cou animés.*

<img src="docs/images/rendu_dragon.png" width="480" alt="Dragon couleur rouille posé, peau écaillée, ailes veinées basses, selle de cuir patinée sur le dos">

*Le dragon posé, avec sa selle (tapis, siège en cuir, sangles, étriers, sacoches). Même crédit.*

<details><summary>Plus d'images</summary>

<img src="docs/images/attaque_dragon.png" width="400" alt="Animation : le dragon se cabre ailes levées et frappe des griffes">

*L'attaque (jouée une fois en jeu, ici en boucle).*

<img src="docs/images/sprites_2d.png" width="720" alt="Planche de huit images du dragon en vol vu dans huit directions">

*Images 2D de secours, utilisées quand l'option du jeu « Affichage des objets 3D » est décochée : 8
directions (est, sud-est, sud, sud-ouest / ouest, nord-ouest, nord, nord-est).*

<img src="docs/images/vol_2d.png" width="360" alt="Animation : le dragon en 2D vient vers le spectateur en battant des ailes">

*Le vol en images 2D de secours, direction sud-est, au rythme du jeu.*

<img src="apercu_dragon3d.png" width="720" alt="Planche de toutes les animations du dragon 3D et gros plans de la selle">

*Les animations (vol, repos et marche : une image sur deux ; plané, décollage, attaque) et la selle de près.*

<img src="apercu_feu.png" width="480" alt="Textures du souffle de feu sur fond de nuit et de jour">

*Les textures du souffle de feu (planche de développement, pas l'effet en jeu), de nuit en haut et de
jour en bas. Toutes faites par le mod, sans ressource de tiers.*

*Images du dragon : « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon),
licence CC BY ; modifié pour ce mod.*
</details>

## Installer

1. Le mod n'est pas encore sur le Workshop : placer le dossier `mod/` du dépôt dans
   `~/Zomboid/Workshop/DragonBloodline` (copie ou lien symbolique).
2. Menu principal > Mods : cocher **Dragon Bloodline**. Pour une partie existante : Charger > choisir la
   partie > « Choisir les Mods ... ».
3. Dépendances : aucune. Ordre de chargement : aucun.
4. Le trait se choisit à la création du personnage : dans une partie existante, il faut un nouveau
   personnage pour devenir dragonnier. Les dragons sauvages, eux, arrivent tout de suite.

## Comment l'obtenir

À la création du personnage, prendre le trait **Lignée de dragonniers** (4 points ; description : « Ta
famille monte les dragons depuis des générations. Tu peux appeler un dragon et voler sur son dos. Les
dragons ne t'attaquent pas. »). Il ne s'obtient pas en cours de partie, sauf en mode debug (*Stats du
joueur* > *Ajouter un trait* ⏳ non essayé avec ce trait). Aucune profession ne le donne.

Sans ce trait, impossible d'appeler ou de monter un dragon : « Seule une famille de dragonniers peut
monter un dragon ». Le mod n'a **aucun objet à trouver** : ni butin, ni recette.

Quatre secondes après la création d'un dragonnier, un rappel s'affiche une fois : « Lignée de
dragonniers : flèche gauche ou clic droit pour appeler un dragon ».

## Où ça se passe

**Partout, là où tu es**, de jour comme de nuit, par tous les temps : les dragons sauvages viennent à toi.
Durées pour la journée par défaut du jeu (1 h 30 réelle : 1 heure de jeu = 3 min 45).

<img src="docs/images/ou_ca_se_passe_sauvage.png" width="560" alt="Schéma vu de dessus : le trajet d'un dragon sauvage autour du joueur, avec les distances de repérage, de repos et de réveil">

| Ce qui se passe | Valeur par défaut |
|---|---|
| Nombre de dragons sauvages | 1 (option, de 0 à 5) |
| Premier passage d'une nouvelle partie | entre 45 s et 7 min 30 |
| Entre deux passages d'un même dragon | 9 à 21 min réelles (2,4 à 5,6 heures de jeu ; moyenne 4 heures de jeu, soit 15 min) |
| Trajet | ligne droite de 180 cases, qui passe à 18 cases de toi au plus |
| Hauteur, durée | 11 à 15 m de haut ; il traverse en une trentaine de secondes |
| Repos | à chaque passage, 25 % de chances qu'en arrivant à 40 cases de toi, il cherche où se poser au lieu de chasser : il se pose 2 à 6 min à 10-30 cases de toi (s'il ne trouve pas de place, il continue normalement). Posé, il attaque qui s'approche à moins de 6 cases (sauf un dragonnier) |
| Repérage | sinon, s'il te voit **dehors** (pas dans un bâtiment ni un véhicule) à moins de 30 cases : 35 % de chances qu'il pique sur toi (un seul tirage par passage) |
| Piqué | rugissement et « Un dragon fond sur toi ! » ; il renonce si tu t'abrites, ou après 15 s |
| Coup | griffes (55 % : 1 ou 2 blessures, sans infection zombie, et tu tombes) ou feu (45 % : 1 à 3 brûlures) |

Un **dragonnier** n'est jamais attaqué (option « Les dragonniers sont épargnés ») : le dragon le salue
d'un grognement. Il peut même monter un dragon sauvage posé.

**Le dragon appelé** par un dragonnier est le dragon le plus proche qui vole à moins de 150 cases ; à
défaut, un dragon sauvage parti au loin ; à défaut, le dragon de sa famille (même avec 0 dragon sauvage).
S'il était loin, il arrive d'environ 70 cases (une dizaine de secondes). Il se pose à ton étage, 2 à 5
cases devant toi, et attend 7 min 30 (2 heures de jeu) qu'on le monte.

<img src="docs/images/ou_ca_se_passe_appel.png" width="560" alt="Schéma vu de dessus : le dragon appelé arrive de 70 cases et se pose devant le joueur, avec la distance pour monter">

Rien n'est attaché à un lieu de la carte : pas de coordonnées ni de carte à consulter.


## Dans le jeu

1. **Créer un dragonnier** : trait *Lignée de dragonniers* à la création du personnage.
2. **Appeler** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Le personnage siffle ; un
   dragon arrive et se pose devant lui.
3. **Monter** (à 4,5 cases au plus, au même étage) : flèche gauche, ou clic droit > *Monter sur le dragon*. Le personnage
   s'assoit sur la selle, les mains en avant comme sur des rênes.
4. **Voler** : les touches de déplacement dirigent le dragon (avancer = vers le haut de l'écran ; au sol,
   avancer fait décoller), la touche de course va plus vite, flèche haut / flèche bas changent l'altitude
   (jusqu'à 7 étages, plus au-dessus d'un grand bâtiment). Le dragon passe toujours **au-dessus des
   toits** : devant un bâtiment, il monte tout seul (et ralentit s'il est déjà dessus) ; on ne peut pas
   descendre dans un toit ni se poser dessus (sauf un toit plat).
5. **Souffle de feu** : flèche droite, ou clic droit > *Souffle de feu* (une fois toutes les 3 s). Les
   zombies devant le dragon prennent feu ; le sol s'éclaire en orange ; de petites flammes restent quelques
   secondes au sol. Les **bâtiments, arbres, murs et herbes** touchés prennent vraiment feu (4 feux au plus
   par souffle) : ce sont des incendies du jeu, qui se propagent et détruisent (option de partie *Le
   souffle brûle bâtiments et arbres*, cochée par défaut).
6. **Se poser** : flèche bas jusqu'au sol. **Descendre** : flèche gauche, ou clic droit > *Descendre du
   dragon* (refusé en l'air : « Pose-toi d'abord (descends jusqu'au sol) »). Le dragon attend encore
   7 min 30, puis repart.

Un personnage **sans le trait** voit passer les dragons sauvages, et doit courir se mettre à l'abri quand
l'un d'eux pique sur lui. En multijoueur, il peut aussi **monter derrière un dragonnier** :

7. **Passager** (multijoueur) : quand un dragonnier est en selle et que son dragon est posé, n'importe quel
   autre joueur, à 4,5 cases au plus, monte derrière lui avec la flèche gauche ou clic droit > *Monter
   derrière le dragonnier*. Il s'assoit derrière la selle et suit le vol ; il ne pilote pas et ne crache pas
   de feu. Il descend quand le dragon est posé (flèche gauche, ou clic droit > *Descendre du dragon*) ; si
   le dragonnier descend, le passager descend aussi.

| Menu clic droit (dans le monde) | Quand il apparaît | Grisé si |
|---|---|---|
| Appeler un dragon | dragonnier, aucun dragon posé à moins de 6 cases | pas dehors (« Sors dehors pour appeler un dragon ») |
| Monter sur le dragon | un dragon posé à moins de 6 cases | pas de la lignée, en véhicule, à plus de 4,5 cases ou à un autre étage (raison dans l'info-bulle) |
| Descendre du dragon | monté | en l'air |
| Souffle de feu | monté | — |
| Monter derrière le dragonnier | multijoueur, un dragon posé avec un dragonnier en selle, à moins de 6 cases | en l'air, siège pris, à plus de 4,5 cases (raison dans l'info-bulle) |
| Descendre du dragon (passager) | passager | en l'air |

### Touches (Options > Mods > Lignée du dragon)

| Action | Touche par défaut |
|---|---|
| Dragon : appeler / monter / descendre | flèche gauche |
| Dragon : prendre de l'altitude (au sol : décoller) | flèche haut |
| Dragon : perdre de l'altitude (jusqu'à se poser) | flèche bas |
| Dragon : souffle de feu | flèche droite |
| Diriger le dragon | les touches de déplacement du jeu |
| Voler plus vite (× 1,8) | la touche de course ou de sprint du jeu |

### Options de partie (page « Lignée du dragon »)

Le mod relit chaque option au moment où il s'en sert : une nouvelle valeur compte tout de suite (pour
« Heures entre deux passages », au départ suivant du dragon). Dans une partie existante en solo, ces options
ne se changent que par le mode debug.

| Option | Défaut | Plage | Effet |
|---|---|---|---|
| Nombre de dragons sauvages | 1 | 0 à 5 | dragons qui viennent survoler ta région ; 0 = aucun (un dragonnier peut toujours appeler le dragon de sa famille) |
| Heures entre deux passages | 4 | 0,25 à 72 | temps moyen, en heures de jeu, entre deux passages d'un même dragon |
| Chance d'attaque (%) | 35 | 0 à 100 | chance qu'un dragon qui te voit dehors pique sur toi ; 0 empêche aussi l'attaque d'un dragon posé |
| Blessures des dragons | 1 | 0 à 5 | multiplie les dégâts des griffes et du feu ; à 0, les griffes te font encore tomber |
| Les dragonniers sont épargnés | oui | — | les dragons n'attaquent jamais un dragonnier |
| Vitesse de vol | 1 | 0,5 à 3 | vitesse du dragon monté (1 = 7 cases/s, environ 12,6 avec la touche de course) ; en multijoueur, 15 cases/s au plus (anti-triche du jeu) |
| Le souffle brûle bâtiments et arbres | oui | — | le souffle du dragon monté allume de vrais feux du jeu (toits et étages des bâtiments, arbres, murs, herbe ; 4 au plus par souffle) qui se propagent selon l'option du jeu « Propagation du feu » ; les dragons sauvages n'en allument pas. Remplace « Le souffle met le feu au sol » (0.2.2 et avant) : une partie existante prend la valeur par défaut |
| Petites flammes au sol | oui | — | 1 à 3 petites flammes de 4 à 8 s qui ne s'étendent jamais |

### Options du jeu

| Option | Défaut | Effet |
|---|---|---|
| Options > Affichage et performances > **Affichage des objets 3D** | oui | cochée : le dragon est en 3D ; décochée : images 2D (le dragon cache alors le cavalier en vol) |

## Comment ça marche

En une phrase : le dragon est un personnage invisible du mod, dessiné par le jeu à chaque image comme un
objet en 3D, et le joueur est maintenu assis sur sa selle pendant que ses touches dirigent le vol.
Vérifications faites dans le code du jeu 42.22.2 (classes et fichiers dans [Sources et outils](#code-du-jeu-42222)).

- **Le trait** : un identifiant déclaré dans `media/registries.lua` (`CharacterTrait.register`, obligatoire
  depuis la 42.13) et un bloc `character_trait_definition` ; l'icône se donne avec `Texture =`.
- **Le dragon n'est pas un objet du jeu** : les animaux du jeu ne quittent jamais le sol. Chaque dragon est
  une table Lua (position, état, minuteurs) gardée dans les données de la partie
  (`ModData.getOrCreate("DragonBloodline")`, sauvegardées avec elle). Il vole en temps réel (`OnTick`,
  arrêté en pause) ; les attentes (retour, repos, attente d'un dragon appelé) comptent en heures de jeu,
  donc accélérer le temps les raccourcit.
- **L'aspect du dragon (0.3.1)** : le modèle d'origine n'avait pas de vraie texture (chaque face lisait une
  couleur d'une petite palette), d'où un rouge saturé uni et des facettes dures qui juraient dans le décor.
  `dragon_peinture.py` lui donne un dépliage UV (435 îlots, le côté droit réutilise le gauche) et peint une
  texture de 1024 × 512 calculée en 3D (écailles, ventre ocre, ailes veinées, poussière, usure, ombres cuites) ;
  les normales sont lissées par groupe (peau 80°, os des ailes 70°, cornes 45°, membranes 30°). Le jeu éclaire
  un objet 3D posé avec 0,4 × la lumière de sa case, plus 0,375 × cette lumière venant d'en haut, sans reflet
  (`ItemModelRenderer.DoRender`, shader `basicEffect.frag`) : la texture est peinte plus claire en conséquence
  (vu en jeu en 0.3.1 : couleurs correctes, sens des UV bon ; `make_dragon3d.py --texture-v-inverse` existe au
  cas où un autre moteur lirait les UV à l'envers).
- **Le dragon en 3D** : `Render3DItem` dans l'événement `RenderOpaqueObjectsInWorld`, comme le bouchon de
  pêche du jeu (`Fishing/Bobber.lua`). Ce dessin a lieu pendant celui du monde, avant les personnages et le
  brouillard : le dragon reçoit la lumière du sol sous lui (il s'assombrit la nuit ⏳), le brouillard ⏳, et les
  bâtiments passent devant lui (vu en jeu en 0.2.1 : la partie du dragon derrière un toit proche est
  pâlie par ce toit, que le jeu rend transparent près du joueur). Il est animé comme un dessin animé : chaque image des
  animations est un modèle immobile `.glb` (format lu par le jeu), porté par un objet technique ; le mod
  change d'objet 12 fois par seconde en vol de croisière (jusqu'à environ 22 en montée ou au décollage, où
  les ailes battent plus vite). Rotation continue, pas 8 directions.
- **Préchargement** : le jeu charge les modèles en arrière-plan et ne dessine rien tant qu'un modèle n'est
  pas prêt (s'il ne le trouve pas, il dessine l'icône de l'objet : une « icône dans le ciel » serait le
  signe d'un modèle manquant). Au début de la partie, si l'option « Affichage des objets 3D » est cochée,
  le mod dessine donc toutes les images à 500 cases de là (+500 en x et en y), 8 par image du jeu, jusqu'à
  ce que 4 secondes se soient écoulées et que chaque image ait été dessinée au moins 3 fois ; en attendant,
  il montre les images 2D.
- **Secours 2D** : sans l'option « Affichage des objets 3D », 72 images 2D (vol 6 images, plané, repos et
  décollage 1 image chacun, × 8 directions) dessinées par-dessus la carte (`OnPreUIDraw`), assombries la
  nuit et pâlies dans le brouillard.
- **Ombre** : une ombre ronde au sol, dessinée par-dessus la carte (en 3D comme en 2D), seulement quand le
  dragon est à plus d'un étage du sol.
- **Voler** : le jeu sait garder un personnage en l'air ; son outil de déplacement du mode debug
  (`ISFastTeleportMove`) remet la hauteur dans `OnTick`. `OnTick` passe après la mise à jour des personnages
  (où le jeu calcule la chute) et avant le dessin : le mod y replace le cavalier sur la selle de l'image
  affichée, et remet à zéro le temps et la vitesse de chute (sinon il se blesserait à l'atterrissage). Il
  le fait aussi juste avant la mise à jour (`OnPlayerUpdate`). Les déplacements du joueur sont ignorés
  et bloqués (`setIgnoreMovement`, `setBlockMovement`) : ce sont ses touches que lit le mod (`isKeyDown`).
- **No-clip** : le mod active le passage à travers les murs (`setNoClip(true, true)`), mais le jeu n'en tient
  compte qu'en mode debug ou en multijoueur (`PlayerCheats.isCheatAllowed`). En solo normal, le cavalier
  garde donc les collisions entre deux remises en selle : ⏳ effet sur le vol à travers arbres et bâtiments
  pas encore vu (tous les tests ont été faits en `-debug`).
- **Le cavalier** : il est assis (`reportEvent("EventSitOnGround")`) ; trois nœuds d'animation du mod
  (`media/AnimSets/player/sitonground*/DBL_Ride*.xml`), activés par la variable `DBL_Riding` et plus
  prioritaires que ceux du jeu, jouent la pose du conducteur de voiture `Bob_IdleDriving` : aucune animation
  du jeu n'est à califourchon. Il est tourné comme le dragon (`setTargetAndCurrentDirection`). Le jeu fait
  relever un personnage assis dès qu'il appuie sur une touche de déplacement (`PlayerSitOnGroundState` :
  `IsoPlayer.pressedMovement` → `forceGetUp`) ; or ces touches dirigent le dragon. Le mod bloque donc les
  déplacements du personnage (`setBlockMovement(true)` : `pressedMovement` répond alors « non ») et le
  refait asseoir toutes les demi-secondes s'il s'est quand même relevé (en 0.2.1, sans ce blocage, il se
  mettait debout sur le dragon par moments).
- **Attaques** : blessures avec `setCut(true, true)` / `setScratched(true, true)`, dont le second argument
  empêche l'infection zombie ; chute comme dans le menu debug du jeu (`setBumpType("stagger")`).
- **Au-dessus des toits** : à chaque image, le mod cherche le plus haut étage occupé (un toit, un étage de
  bâtiment : une case qui a des objets, `getObjects()`) sous le cavalier, sous la tête du dragon et sur le
  trajet de la prochaine seconde (`DBL.occupiedTop`, `Ride.clearance`). Les pieds du dragon doivent passer
  un étage au-dessus : il monte tout seul (5 étages/s, plus vite que la descente) et freine s'il est déjà au
  niveau du toit. Raison, vue en jeu en 0.2.2 : à hauteur d'un toit en pente (un toit n'est pas un sol pour
  `TreatAsSolidFloor`, le dragon descendait donc jusqu'à l'étage sous le toit), le jeu croit le cavalier
  dans le bâtiment : il retire le toit autour de lui (comme quand on entre dans une maison) ou le dessine
  par-dessus le cavalier, qui disparaît. ✅ vu en jeu en 0.3.1 (jamais « dans un bâtiment »).
- **Cavalier visible en plein ciel** (0.3.2) : le jeu ne dessine un personnage que si **sa case** est à l'écran,
  et il place cette case à l'écran à l'étage de la case (vérifié : `FBORenderCell.renderPlayer`,
  `IsoGridSquare.IsOnScreen`). Au-dessus d'un champ ou d'une rue, il n'y a pas de case à l'étage du cavalier : sa
  case est celle du sol (`IsoMovingObject.setCurrentSquareFromPosition` descend jusqu'à la première case qui
  existe), plusieurs étages plus bas ; haut dans le ciel et en zoom rapproché, elle sort de l'écran et le cavalier
  disparaît (trouvé avec Knox Parachute, test en jeu du 2026-11-29). Le mod crée donc des cases vides autour du
  siège du joueur monté (cavalier ou passager), à son étage et sur sa route, comme il le fait pour les joueurs
  montés des autres (`getCell():createNewGridSquare`). ⏳ à vérifier en jeu.
- **Vrais incendies** : le souffle du cavalier cherche, dans son cône, ce que le jet touche en premier dans
  chaque colonne de cases (`getObjects()`, du haut vers le bas) : bâtiment (le toit, pour que le feu se
  voie, et l'étage sous le toit, `getRoom()`, pour qu'il brûle l'intérieur), arbre (`getTree()`), mur
  (`getWall()`), puis ce qui brûle seul (`IsoFire.CanAddFire(case, false)`, par exemple l'herbe). Il en
  allume 4 au plus, au plus près du point d'impact, jamais à moins de 2,5 cases du cavalier, quand le jet
  arrive (0,35 s), avec l'appel de l'outil « allumer un feu » du mode debug :
  `IsoFireManager.StartFire(cellule, case, true, 100)` (`media/lua/server/ClientCommands.lua`). La suite est
  celle du jeu : `IsoGridSquare.BurnWalls` noircit ou détruit murs, toits, sols, clôtures et meubles, et
  remplace un arbre par un arbre calciné ; le feu se propage selon l'option du jeu « Propagation du feu ».
  ⏳ à vérifier en jeu.
- **Le feu** : les flammes sont dessinées par-dessus la carte en mélange additif
  (`getRenderer():setDoAdditive(true)`, toujours coupé ensuite) : elles ajoutent de la lumière au lieu d'être
  collées dessus. Des lumières temporaires du jeu (`IsoLightSource` avec une durée de vie, ajoutées à
  `getCell():getLamppostPositions()`, comme l'éclair d'un coup de feu) éclairent le sol et les murs (au plus
  6 à la fois). Les petites flammes au sol sont des feux « permanents » du jeu (comme un feu de camp) : ils
  ne s'étendent pas et ne brûlent pas le sol. Comme le jeu les sauvegarderait, le mod les éteint après 4 à
  8 s, avant chaque sauvegarde (`OnSave` passe avant l'écriture du monde) et au retour d'une case
  déchargée. Les zombies enflammés ne propagent pas le feu (`setFireSpreadProbability(0)`).
- **Reprise** : une partie sauvegardée en plein vol reprend en selle au chargement (`OnCreatePlayer`) ⏳.
- **Lua du jeu (Kahlua)** : il n'a ni `next` ni `math.random` ; le mod utilise `ZombRand` /
  `ZombRandFloat`. (`table.sort` existe bien, dans `stdlib.lua` du jeu.)

## Compatibilité

- **Multijoueur** (0.3.0, ⏳ pas encore essayé en jeu) : serveur dédié ou partie hébergée (« Héberger »).
  Voir [Multijoueur](#multijoueur). Le mod doit être installé chez tous les joueurs et sur le serveur.
- **Écran partagé** : seul le premier joueur de chaque ordinateur est géré.
- **Partie existante** : le mod peut être ajouté en cours de partie (les dragons arrivent dans les minutes
  qui suivent) ; pour le trait, il faut un nouveau personnage.
- **Retirer le mod** : ⚠️ ne pas le retirer d'une partie où un personnage a le trait. Au chargement, le jeu
  ne retrouverait pas le trait et planterait probablement en chargeant ce personnage (lu dans le code du
  jeu, `CharacterTraits.load` ⏳ non essayé). Ne pas sauvegarder en plein vol avant de le retirer (le
  personnage retomberait ⏳ non essayé). Faire une copie de la sauvegarde avant.
- **Ce que le mod change dans le jeu de base** : aucun fichier du jeu remplacé, aucune fonction du jeu
  modifiée ; il ajoute 3 nœuds d'animation (actifs seulement en selle), 6 sons, 75 objets et 75 modèles.
- **Mods en conflit connus** : aucun connu. Testé (v0.1.0) avec Retro Ray Gun et Plasma Saber chargés. Le
  journal du jeu écrit « mod "DragonBloodline" overrides media/registries.lua » quand un autre mod (comme
  Retro Ray Gun) a aussi ce fichier : ce n'est pas un conflit, le jeu exécute le `registries.lua` de chaque
  mod séparément (`ModRegistries.init`, 42.22.2).

## Multijoueur

Ce qui change pour les joueurs : rien, sauf le **passager** (voir [Dans le jeu](#dans-le-jeu), point 7).
Tout le monde voit les mêmes dragons au même endroit, les blessures des dragons restent, les incendies du
souffle brûlent chez tout le monde.

Qui fait quoi (détail dans [docs/multijoueur.md](docs/multijoueur.md)) :

| Quoi | Qui |
|---|---|
| Dragons sauvages et appelés (vol, attaques, atterrissage) | le **serveur** (10 fois par seconde), qui envoie leur position aux joueurs proches 4 fois par seconde |
| Dragon monté (pilotage) | l'**ordinateur du dragonnier**, sans attendre le serveur ; il envoie la position 10 fois par seconde, le serveur la vérifie et la relaie |
| Blessures des dragons | le **serveur** (le jeu efface toute blessure posée par un joueur sur lui-même en moins de 2 s) |
| Vrais incendies du souffle | le **serveur** (un joueur ne peut pas allumer de feu) |
| Zombies enflammés par le souffle | l'ordinateur de chaque joueur, pour les zombies qu'il gère |
| Dessin du dragon, flammes, lumières, sons | chaque ordinateur, d'après les messages reçus |
| Petites flammes au sol (cosmétiques) | **solo seulement** : le jeu ne les montrerait qu'à celui qui les crée |

**Pour l'administrateur du serveur**

- Rien à régler pour jouer. En multijoueur, la vitesse de vol est plafonnée à 15 cases/s, sous la limite de
  l'anti-triche « Speed » du jeu (20 cases/s, `AntiCheatSpeed.validate`) : avec l'option « Vitesse de vol »
  au-dessus de 1,2 (avec la course) ou 2,1 (sans), le dragon ne va pas plus vite qu'en solo à 15 cases/s.
- Laisser `AntiCheatNoClip` désactivé (4, le défaut) : activé, même en simple journal, il ramène en arrière
  un joueur qui vole près des murs et des toits.
- Conseillé : ajouter `-DragonBloodline.ride` à l'option `ClientCommandFilter`, sinon le journal `cmd` du
  serveur enregistre chaque message de vol (10 par seconde et par dragonnier en vol).
- Un dragonnier qui se déconnecte, meurt, ou dont le jeu n'envoie plus rien pendant 8 s, en vol : le serveur
  pose le dragon à la verticale, avec le passager, qui descend sans dégâts ; puis le dragon repart.

**Tester à plusieurs** : héberger une partie depuis le menu (« Héberger ») suffit pour voler avec un vrai
serveur ; pour voir le passager et ce que voient les autres, il faut un **deuxième ordinateur** (ou un ami)
qui rejoint la partie. Les lignes `[DragonBloodline]` (mode debug) disent ce qui se passe : `hello from … dragon
rider = …` et `ride relay …` côté serveur, `snap received`, `remote rider … pinned …` côté joueurs.

## Limites connues

- Multijoueur pas encore essayé en jeu (vérifié seulement par le banc d'essai hors jeu, `tests/sim_mp.lua`).
- Un seul passager ; il ne pilote pas et ne crache pas de feu.
- Multijoueur en écran partagé : seul le premier joueur de chaque ordinateur est géré (renversement, textes).
- Pour qu'un joueur monté reste dessiné en plein ciel, chaque ordinateur crée des cases vides en l'air sur son
  passage : autour de son propre personnage (sinon le jeu ne le dessine plus, 0.3.2) et, en multijoueur, autour
  des autres (le jeu efface un joueur distant qui est sur une case inexistante, `PlayerPacket.processClient`) :
  coût en mémoire ⏳ à mesurer en jeu.
- Aucune animation du jeu n'est à califourchon : le cavalier a la pose du conducteur de voiture.
- Sans l'option « Affichage des objets 3D », le dragon est en images 2D et cache le cavalier en vol.
- On ne peut pas blesser ni tuer un dragon.
- L'animation de marche du dragon est préparée mais jamais affichée.
- Les 75 objets techniques apparaissent dans la liste d'objets du mode debug (ils ne sont pas marqués cachés).
- ⏳ En solo sans mode debug, le no-clip n'agit pas : à tester.

## Langues

| Langue | Code | Fichiers |
|---|---|---|
| Français | FR | `media/lua/shared/Translate/FR/` : `UI.json`, `IG_UI.json`, `ContextMenu.json`, `Sandbox.json` |
| Anglais | EN | `media/lua/shared/Translate/EN/` : mêmes fichiers |

## Questions fréquentes

- **Je ne peux pas appeler de dragon.** Il faut le trait *Lignée de dragonniers* (nouveau personnage) et
  être dehors. Si un dragon est déjà posé ou en route à moins de 60 cases : « Un dragon est déjà là ». Un
  second appel moins de 10 secondes après le premier est ignoré, sans message.
- **Je n'ai vu aucun dragon.** Le premier passe dans les 7 min 30 qui suivent le début de la partie, puis
  environ toutes les 15 minutes ; vérifier l'option « Nombre de dragons sauvages » (0 = aucun).
- **Le dragon reste invisible, ou une icône flotte dans le ciel.** Vérifier que l'option « Affichage des
  objets 3D » est cochée, et regarder `~/Zomboid/console.txt` (lignes `[DragonBloodline]` en mode debug).
- **Puis-je retirer le mod ?** Pas d'une partie où un personnage a le trait (voir Compatibilité).
- **Peut-on jouer à plusieurs ?** Oui depuis la 0.3.0 (⏳ pas encore essayé en jeu) : voir
  [Multijoueur](#multijoueur). Un joueur sans le trait peut monter derrière un dragonnier.

## Signaler un bug

Donner : la version du jeu, la version du mod, la liste des mods actifs, et les lignes autour de l'erreur
dans `~/Zomboid/console.txt` (le jeu lancé avec `-debug` ajoute les lignes `[DragonBloodline]`). Essayer
d'abord avec ce mod seul.

## Pour développer

| Dossier / fichier | Rôle |
|---|---|
| `mod/` | le mod tel que le jeu le lit (`~/Zomboid/Workshop/DragonBloodline` est un lien vers ce dossier) |
| `mod/.../42/CREDITS.txt` | crédit du modèle 3D du dragon (licence CC BY) |
| `.../media/registries.lua` | déclare le trait |
| `.../media/scripts/DragonBloodline/` | le trait, les sons, les modèles 3D (`DBL_Models3D.txt`) et un objet technique par image du dragon (`DBL_Frames.txt`) |
| `.../media/models_X/DragonBloodline/` | les 75 images du dragon en 3D (`.glb` immobiles) |
| `.../media/AnimSets/player/sitonground*/DBL_Ride*.xml` | la pose du cavalier |
| `.../media/lua/shared/DragonBloodline/DBL_Core.lua` | réglages, trait, mémoire des dragons, outils |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData.lua` | animations du dragon 3D, selle et gueule de chaque image (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_SpriteData.lua` | taille et ancrage des images 2D de secours (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_Net.lua` | messages entre joueurs et serveur (et appel direct en solo) |
| `.../media/lua/shared/DragonBloodline/DBL_Sim.lua` | vie des dragons : passages, attaques, appel, atterrissage (sur le serveur, ou en solo) |
| `.../media/lua/server/DragonBloodline/DBL_Server.lua` | le serveur : simulation, vérification des demandes, sièges, blessures, vrais incendies |
| `.../media/lua/client/DragonBloodline/DBL_NetClient.lua` | ce que reçoit un joueur : copies des dragons et lissage |
| `.../media/lua/client/DragonBloodline/DBL_World.lua` | animations des dragons |
| `.../media/lua/client/DragonBloodline/DBL_Ride.lua` | monter, voler, souffle de feu, descendre, passager, joueurs montés des autres |
| `.../media/lua/client/DragonBloodline/DBL_Render.lua` | dessin du dragon en 3D (ou en 2D), ombre au sol |
| `.../media/lua/client/DragonBloodline/DBL_Fire.lua` | le souffle : flammes, braises, fumée, lumières, petites flammes au sol |
| `.../media/lua/client/DragonBloodline/DBL_Client.lua` | touches, menu clic droit, messages |
| `make_dragon3d.py` (+ `dragon_peinture.py`) | prend le dragon de bocdagla (`sources/`), lui donne un dépliage UV et une texture peinte (écailles, ventre, ailes veinées, poussière, ombres cuites), lisse les normales, ajoute la selle et les mouvements de queue, fige chaque image des animations en `.glb`, écrit les données Lua et les images 2D de secours |
| `make_fire.py` | textures du feu |
| `make_assets.py` | sons, icône du trait, icône et affiche du mod, ombre |
| `sources/bocdagla_low_poly_dragon/` | le modèle d'origine et sa licence |
| `tests/sim_dbl.lua` | banc d'essai hors jeu (solo) : simule le jeu et déroule les scénarios |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu multijoueur : un serveur et trois joueurs, chacun dans son propre Lua, reliés par un faux réseau qui suit les règles du jeu (voir `tests/mp/LISEZMOI.md`) |
| `docs/` | recherches ([docs/recherche/](docs/recherche/README.md)), conventions du modèle 3D ([docs/modele3d.md](docs/modele3d.md)), images du README (`docs/images/`) et leur outil (`docs/outils/dragon_imgs.py`) |

Installation pour le développement : `ln -s "$PWD/mod" ~/Zomboid/Workshop/DragonBloodline`.

Régénérer les fichiers du mod, puis tester hors jeu :

```sh
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .
python3 -I make_fire.py mod/Contents/mods/DragonBloodline/42
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod
lua tests/sim_dbl.lua mod/Contents/mods/DragonBloodline/42/media/lua real
```

Régénérer les images du README (`O` = `docs/outils`, `M` = `mod/Contents/mods/DragonBloodline/42`) :

```sh
O=docs/outils; M=mod/Contents/mods/DragonBloodline/42
cp $M/poster.png docs/images/affiche.png
python3 -I -B $O/png_tools.py upscale $M/media/ui/Traits/trait_dbl_dragonrider.png docs/images/icone_trait_dragonnier.png 4
python3 -I -B $O/png_tools.py upscale $M/icon.png docs/images/icone_mod.png 2
python3 -I -B $O/dragon_imgs.py . docs/images still idle 0 340 96 rendu_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim fly 340 64 vol_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim attack 340 64 attaque_dragon.png 3
python3 -I -B $O/png_tools.py sheet docs/images/sprites_2d.png $M/media/textures/DragonBloodline/DBL_fly_1_{0..7}.png --scale 1 --cols 4 --gap 12 --bg 64784e
python3 -I -B $O/dragon_imgs.py . docs/images sprite2d fly 1 vol_2d.png 278
qlmanage -t -s 1000 -o docs/images $O/ou_ca_se_passe_sauvage.svg $O/ou_ca_se_passe_appel.svg   # puis retirer « .svg » du nom des PNG
```

`dragon_imgs.py` importe `make_dragon3d.py` sans le modifier, et `gif_writer.py` (animations APNG) ;
`png_tools.py` et `gif_writer.py` viennent du skill `pz-mod-docs` de l'auteur, copiés dans `docs/outils/`.
Les deux schémas « Où ça se passe » sont des SVG (`docs/outils/`) dessinés d'après `DBL_World.lua`, convertis
en PNG par Quick Look de macOS.

<details><summary>Les 75 objets techniques <code>DragonBloodline.DBLF_&lt;anim&gt;_&lt;NN&gt;</code> : une image du dragon 3D chacun</summary>

Ils ne servent qu'à `Render3DItem` (`DBL_Frames.txt` : `ItemType = base:normal`, `Weight = 0`,
`Icon = DBL_Dragon`, `WorldStaticModel = DragonBloodline.DBLF_<anim>_<NN>` → modèle
`models_X/DragonBloodline/DBLF_<anim>_<NN>.glb`, texture `DBL_Dragon`). Aucune table de butin ni recette
ne les cite : un joueur ne les trouve jamais dans le monde.

| Animation | Objets | Images | Vitesse | Usage |
|---|---|---|---|---|
| vol (`fly`) | `DBLF_fly_00` à `DBLF_fly_19` | 20 | 12 par s, en boucle | passage, appel, montée, vol monté |
| plané (`glide`) | `DBLF_glide_00`, `DBLF_glide_01` | 2 | 1 par s, en boucle | piqué, descente |
| décollage (`takeoff`) | `DBLF_takeoff_00` à `DBLF_takeoff_09` | 10 | 10,8 par s | décollage, à l'envers pour se poser |
| repos (`idle`) | `DBLF_idle_00` à `DBLF_idle_15` | 16 | 3,2 par s, en boucle | posé |
| marche (`walk`) | `DBLF_walk_00` à `DBLF_walk_15` | 16 | 9,6 par s, en boucle | jamais affichée |
| attaque (`attack`) | `DBLF_attack_00` à `DBLF_attack_10` | 11 | 10,9 par s, une fois | coup de griffes ou de feu |

Liste complète : DragonBloodline.DBLF_fly_00, DragonBloodline.DBLF_fly_01, DragonBloodline.DBLF_fly_02,
DragonBloodline.DBLF_fly_03, DragonBloodline.DBLF_fly_04, DragonBloodline.DBLF_fly_05,
DragonBloodline.DBLF_fly_06, DragonBloodline.DBLF_fly_07, DragonBloodline.DBLF_fly_08,
DragonBloodline.DBLF_fly_09, DragonBloodline.DBLF_fly_10, DragonBloodline.DBLF_fly_11,
DragonBloodline.DBLF_fly_12, DragonBloodline.DBLF_fly_13, DragonBloodline.DBLF_fly_14,
DragonBloodline.DBLF_fly_15, DragonBloodline.DBLF_fly_16, DragonBloodline.DBLF_fly_17,
DragonBloodline.DBLF_fly_18, DragonBloodline.DBLF_fly_19, DragonBloodline.DBLF_glide_00,
DragonBloodline.DBLF_glide_01, DragonBloodline.DBLF_takeoff_00, DragonBloodline.DBLF_takeoff_01,
DragonBloodline.DBLF_takeoff_02, DragonBloodline.DBLF_takeoff_03, DragonBloodline.DBLF_takeoff_04,
DragonBloodline.DBLF_takeoff_05, DragonBloodline.DBLF_takeoff_06, DragonBloodline.DBLF_takeoff_07,
DragonBloodline.DBLF_takeoff_08, DragonBloodline.DBLF_takeoff_09, DragonBloodline.DBLF_idle_00,
DragonBloodline.DBLF_idle_01, DragonBloodline.DBLF_idle_02, DragonBloodline.DBLF_idle_03,
DragonBloodline.DBLF_idle_04, DragonBloodline.DBLF_idle_05, DragonBloodline.DBLF_idle_06,
DragonBloodline.DBLF_idle_07, DragonBloodline.DBLF_idle_08, DragonBloodline.DBLF_idle_09,
DragonBloodline.DBLF_idle_10, DragonBloodline.DBLF_idle_11, DragonBloodline.DBLF_idle_12,
DragonBloodline.DBLF_idle_13, DragonBloodline.DBLF_idle_14, DragonBloodline.DBLF_idle_15,
DragonBloodline.DBLF_walk_00, DragonBloodline.DBLF_walk_01, DragonBloodline.DBLF_walk_02,
DragonBloodline.DBLF_walk_03, DragonBloodline.DBLF_walk_04, DragonBloodline.DBLF_walk_05,
DragonBloodline.DBLF_walk_06, DragonBloodline.DBLF_walk_07, DragonBloodline.DBLF_walk_08,
DragonBloodline.DBLF_walk_09, DragonBloodline.DBLF_walk_10, DragonBloodline.DBLF_walk_11,
DragonBloodline.DBLF_walk_12, DragonBloodline.DBLF_walk_13, DragonBloodline.DBLF_walk_14,
DragonBloodline.DBLF_walk_15, DragonBloodline.DBLF_attack_00, DragonBloodline.DBLF_attack_01,
DragonBloodline.DBLF_attack_02, DragonBloodline.DBLF_attack_03, DragonBloodline.DBLF_attack_04,
DragonBloodline.DBLF_attack_05, DragonBloodline.DBLF_attack_06, DragonBloodline.DBLF_attack_07,
DragonBloodline.DBLF_attack_08, DragonBloodline.DBLF_attack_09, DragonBloodline.DBLF_attack_10.
</details>

## Sources et outils

Tout ce sur quoi le mod s'appuie. Quand les sources se contredisent, c'est le code du jeu qui a raison.

### Ressources de tiers incluses

Une seule : le modèle 3D du dragon.

> « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), sous licence
> Creative Commons Attribution (CC BY ; l'auteur ne donne pas de version ; version actuelle CC BY 4.0 :
> https://creativecommons.org/licenses/by/4.0/deed.fr). Modifications : nouvelle texture peinte par les
> scripts du projet sur un nouveau dépliage UV (écailles rouille, ventre ocre, ailes veinées, cornes et griffes
> couleur os, poussière et ombres cuites), normales lissées, re-posé (ailes basses au repos, mouvements de queue et de
> cou ajoutés), selle ajoutée, chaque image des animations figée en modèle 3D immobile (.glb) et rendue en
> images 2D, icône, affiche et aperçu.

Phrase de la page de l'auteur (relue le 2026-11-28) : « You can use this file however you want as long as
you give credit :D License: Creative Commons Attribution ». Fichier d'origine, empreinte et date dans
`sources/bocdagla_low_poly_dragon/`. Le crédit est aussi dans `CREDITS.txt` et la description Workshop
(avec le lien vers la licence, depuis la 0.2.1).

Fait par le dépôt, sans ressource de tiers : la selle (`make_dragon3d.py`), les textures du feu
(`make_fire.py`, bruit procédural), les sons (synthétisés par `make_assets.py`), l'icône du trait
(dessinée pixel par pixel). Utilisés depuis le jeu sans être copiés : les flammes `Fire_02_*` / `Fire_03_*`,
les sons `CampfireLight`, `FlameTrapExplode`, `MolotovCocktailExplode`, l'animation `Bob_IdleDriving`.

### Code du jeu (42.22.2)

| Comportement | Vérifié dans |
|---|---|
| Trait = identifiant déclaré + bloc de script, icône par `Texture =` | `media/registries.lua` du mod (`CharacterTrait.register`) ; `CharacterTraitDefinitionScript.loadCharacterTraitDefinition` |
| Dragon dessiné en 3D pendant le dessin du monde | `LuaManager$GlobalObject.Render3DItem` ; `media/lua/shared/Fishing/Bobber.lua` ; `FBORenderCell.performRenderTiles` (`RenderOpaqueObjectsInWorld` avant les personnages et le brouillard) |
| Dessin d'un objet 3D, hauteur d'étage, échelle | `WorldItemModelDrawer.renderMain`, `ItemModelRenderer.renderMain` / `init`, `Core.DoPushIsoStuff`, `ModelScript.Load` (`undoCoreScale`) |
| Modèles `.glb` lus | `FileTask_LoadMesh.loadGLTF` ; exemple du jeu `media/models_X/IsoObject/stairs4.glb` |
| Chargement en arrière-plan (d'où le préchargement) | `ModelManager.loadAdditionalModel` |
| Option « Affichage des objets 3D » | `Core.isOption3DGroundItem` ; libellé `UI_optionscreen_perf_3Ditems` (`media/lua/shared/Translate/FR/UI.json`) |
| Rester en l'air | `media/lua/client/DebugUIs/ISFastTeleportMove.lua` (setZ et setLastZ dans OnTick) |
| Ordre mise à jour → OnTick → dessin | `IngameState.updateInternal` / `onTick` ; `IsoPlayer.updateInternal2` (OnPlayerUpdate avant la chute) |
| Chute et blessure à l'atterrissage | `IsoGameCharacter.updateFalling`, `shouldBeFalling`, `DoLand` |
| No-clip forcé, et seulement en debug ou multijoueur | `IsoPlayer.setNoClip(noClip, isForced)` ; `PlayerCheats.isSet` / `isCheatAllowed` |
| Multijoueur : quel code tourne où | `GameServer.doMinimumInit`, `GameLoadingState.enter` (dossiers `server/` lus partout), `CoopMaster.launchServer` (« Héberger » = autre processus), `IngameState.updateInternal` sur le serveur (`OnTick` à 10 Hz) |
| Multijoueur : messages | `sendClientCommand`, `sendServerCommand`, `OnClientCommand`, `OnServerCommand` (`LuaManager$GlobalObject`, `GameClient`, `GameServer`), `TableNetworkUtils` (ce qui passe dans un message), `ServerOptions.MaxPacketsPerSecond`, `ClientCommandFilter` |
| Personnage dessiné seulement si sa case est à l'écran (calculé à l'étage de la case) ; sa case : celle de son étage, sinon la première qui existe en dessous | `FBORenderCell.renderPlayer`, `IsoObject.isOnScreen`, `IsoGridSquare.IsOnScreen`, `IsoMovingObject.setCurrentSquareFromPosition`, `IsoCell.createNewGridSquare` |
| Multijoueur : position des joueurs | `PlayerPacket.processClient` (joueur distant retiré du monde si sa case n'existe pas, vérifié), `NetworkPlayerAI.set` / `setStatic` (z envoyé arrondi à l'étage), `IsoCell.createNewGridSquare` (`server/BuildingObjects/ISBuildingObject.lua`) |
| Multijoueur : anti-triche | `AntiCheatSpeed.validate` (20 cases/s à l'horizontale), `AntiCheatNoClip` (désactivé par défaut), `AntiCheatPower`, `ExtraInfoPacket` (jamais `sendPlayerExtraInfo`) |
| Multijoueur : blessures, feu, sons | `NetworkPlayerManager.update` / `NetworkPlayerAI.syncDamage` (le serveur renvoie les blessures toutes les 2 s), `sendDamage` ; `IsoFireManager.StartFire` (rien sur un client) ; `IsoZombie.isRemoteZombie` ; `FMODSoundEmitter.playSound` (relayé aux voisins) / `playSoundImpl` (local) ; `VariableSyncPacket` (variables d'animation non synchronisées sauf `addVariableToSyncList`) |
| Cavalier assis, pose de conducteur | `media/lua/shared/TimedActions/ISSitOnGround.lua` (`EventSitOnGround`, `forceGetUp`) ; `media/AnimSets/player/sitonground*` ; `media/AnimSets/player-vehicle/idle/default.xml` ; `media/anims_X/Bob/Bob_IdleDriving.x` ; `AnimNode` (`m_ConditionPriority`) ; `PlayerSitOnGroundState` (`execute` : `pressedMovement` → `forceGetUp` ; `exit` remet `setIgnoreMovement(false)`) ; `media/actiongroups/player/sitonground-sitting/to_getup.xml` ; `IsoPlayer.pressedMovement` / `setBlockMovement` ; `IsoGameCharacter.setTargetAndCurrentDirection` |
| Blessures sans infection | `BodyPart.setCut(boolean, boolean)`, `setScratched(boolean, boolean)` |
| Chute du personnage frappé | `media/lua/client/DebugUIs/DebugContextMenu.lua` (`setBumpType("stagger")`, `BumpFall`) |
| Feu en mélange additif | `SpriteRenderer.setDoAdditive` (`AdditiveStyle`), `Core.EndFrameUI`, `TextureDraw.Create`, `media/shaders/default.frag` |
| Lumières temporaires | `IsoLightSource`, `IsoCell.getLamppostPositions`, `LightingJNI.checkLights`, `EffectsManager.startMuzzleFlash` |
| Petites flammes qui ne s'étendent pas | `IsoFire` (feux permanents, `setLifeStage`, `update`, `save`) ; `media/lua/server/Camping/SCampfireGlobalObject.lua` |
| Zombies en feu sans propagation | `IsoGameCharacter.SetOnFire`, `SpreadFire`, `setFireSpreadProbability` |
| Vrais incendies (bâtiments, arbres) | `IsoFireManager.StartFire` (vérifie `IsoFire.CanAddFire`) ; `IsoFire.CanAddFire` (eau, déjà en feu, déjà brûlé, `Fire_IsSquareFlamable`) ; `IsoGridSquare.BurnWalls` (murs, toits `roofs_`, sols `floors_burnt_`, clôtures, arbres calcinés) ; `media/lua/server/ClientCommands.lua` (feu du mode debug) ; option du jeu `FireSpread` |
| Toits : cavalier vu dans le bâtiment | `IsoGridSquare.getObjects`, `getRoom`, `TreatAsSolidFloor` ; vu en jeu (0.2.2) |
| Ancienne option de partie ignorée | `SandboxOptions.load` (nom inconnu : ligne de journal, valeur ignorée) |
| Feux éteints avant la sauvegarde | `GameWindow.save` (`OnSave` avant l'écriture du monde) |
| Retirer le mod avec le trait | `CharacterTraits.load` (trait introuvable) ⏳ |
| Options de touches | `media/lua/client/PZAPI/ModOptions.lua` |
| Durée de journée par défaut (1 h 30) | `media/lua/shared/Sandbox/Apocalypse.lua` (`DayLength = 4`) ; `Translate/FR/Sandbox.json` (option 4) |
| Lua du jeu (Kahlua) | `se/krka/kahlua/j2se/MathLib` (`atan2` oui, `random` non) ; `BaseLib` (pas de `next`) ; `stdlib.lua` (`math.min`, `math.max`, `table.sort`) |
| Tags Workshop | `media/WorkshopTags.txt` |

### Documentation et outils de la communauté

| Source | Rôle pour ce mod |
|---|---|
| Umbrella — https://github.com/PZ-Umbrella/Umbrella (définitions de l'API Lua, version 42.22.2) | vérifier que chaque fonction du jeu appelée par le mod existe |
| pz-scripts-data — https://github.com/PZ-Wiki-Modding/pz-scripts-data, dans PZ-API-Docs — https://github.com/PZ-Wiki-Modding/PZ-API-Docs | vérifier les clés des scripts (trait, objets, modèles, sons) |
| PZwiki — https://pzwiki.net | extraits de recherche seulement : le site refuse la lecture automatique |
| PZwiki, OnClientCommand — https://pzwiki.net/wiki/Lua_Events/OnClientCommand ; forum TIS, « multiplayer coding questions » — https://theindiestone.com/forums/index.php/topic/15256-multiplayer-coding-questions/ | contexte pour les messages client ↔ serveur (tout le reste est vérifié dans le code du jeu) |
| Annonce du multijoueur B42 — https://projectzomboid.com/blog/news/2025/12/unstable-42-mp-released/ ; anti-triche, défauts — https://wiki.supercraft.host/wiki/project-zomboid/security_and_anti_cheat/ | contexte ; défauts des options d'anti-triche (confirmés dans `ServerOptions`) |

### Mods d'autres auteurs étudiés

| Mod (numéro Workshop) | Ce qui a servi |
|---|---|
| « Horse Mod [B42.20+/MP] » (3661336777), https://steamcommunity.com/sharedfiles/filedetails/?id=3661336777 | preuve qu'un animal monté est possible en B42 ; rien copié |
| « True Action Dancing B42 » (3650071729), https://steamcommunity.com/sharedfiles/filedetails/?id=3650071729 | exemple d'animations de personnage ajoutées par un mod (AnimSets et `anims_X`) ; en 0.3, exemple d'effet appliqué en local puis envoyé au serveur ; rien copié |
| « Project Arcade » (3645980077), https://steamcommunity.com/sharedfiles/filedetails/?id=3645980077 | multijoueur : fichiers `server/` protégés, relais d'un son à tous les joueurs, son joué en local (`playClip`) ; rien copié |
| « Spiffomon 3D B42 MP » (3522453285), https://steamcommunity.com/sharedfiles/filedetails/?id=3522453285 | multijoueur : le serveur décide (inventaire) ; rien copié |
| « Barricades Rebuilt » (3795855624), https://steamcommunity.com/sharedfiles/filedetails/?id=3795855624 | multijoueur : demande au serveur au lieu d'agir sur le client ; rien copié |
| « Viewpoint True Ballistics » (3812864848) et « Project Viewpoint: True Weathers & Lighting » (3813908957), https://steamcommunity.com/sharedfiles/filedetails/?id=3812864848 | multijoueur : relais d'effets limité par joueur (80 ms) et aux joueurs proches, « hello » du client, synchro périodique ; rien copié |
| « [B42]PROJECT RV Interior » (3543229299) et 3816856700 | joueur déplacé par `setX` + `setLastX`, hauteur tenue à chaque image ; rien copié |
| « US Military Grenades [B42] » (3745718141) | feu allumé par le serveur sur demande d'un joueur ; rien copié |

### Outils

| Outil | Rôle |
|---|---|
| `make_dragon3d.py`, `make_fire.py`, `make_assets.py` | modèles, données, images 2D, textures du feu, sons, icônes, affiche |
| `tests/sim_dbl.lua` (+ `tests/fixtures/`) | banc d'essai hors jeu, solo (Lua 5.5) |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu, multijoueur : `lua tests/sim_mp.lua mod/Contents/mods/DragonBloodline/42/media/lua` (options `--seed`, `--latency`, `--jitter`, `--real`) ; `--selftest` vérifie le faux réseau lui-même (mod minimal, mod de référence, 20 mutations) |
| `docs/recherche/outils/` : `disasm.py`, `jd.py`, `xref.py`, `find_ref.py`, `lvt.py` | lire le code du jeu (`projectzomboid.jar`) ; seuls des noms de classes et de méthodes sont cités ici, aucun code du jeu n'est recopié |
| `docs/recherche/outils/` : `api.py`, `inspect_gltf.py`, `render_glb.py`, `xpose.py`, `xscan.py`, `gen_fire.py`, `sim_preview.py`, `pngio.py` | signatures Umbrella, modèles `.glb`, poses des animations du personnage, maquette du feu |
| `docs/outils/dragon_imgs.py` | images du dragon de ce README |
| `docs/outils/` : `png_tools.py`, `gif_writer.py` (copiés du skill `pz-mod-docs` de l'auteur), `ou_ca_se_passe_*.svg` | icônes agrandies, planches, animations APNG, sources des deux schémas |
| Skill `pz-mod-docs` de l'auteur (hors dépôt) : `anim_check.swift`, `check_readme.py` | contrôle des animations APNG et de ce README |

### Recherches

[docs/recherche/](docs/recherche/README.md) : dragon 3D comme animal du jeu, formats et façons d'afficher un
modèle 3D, modèles de dragons et textures sous licence libre, feu ; multijoueur (05 réseau, 06 vol et
anti-triche, 07 effets). [docs/multijoueur.md](docs/multijoueur.md) : le plan de la 0.3 et ses écarts. [docs/modele3d.md](docs/modele3d.md) :
conventions du modèle 3D (axes, échelle, rotation).

### Tests en jeu

Version 0.1.0 testée le 2026-11-27 (jeu 42.22.2, solo, `-debug`, triches Invisible et God Mode cochées,
Retro Ray Gun et Plasma Saber aussi chargés) : `~/Zomboid/console.txt` et deux vidéos de l'utilisateur.
Versions 0.2.1 et 0.2.2 testées le 2026-11-28 (jeu 42.22.2, solo, `-debug`, de jour, sans brouillard, les
mêmes mods chargés) : `~/Zomboid/console.txt` et quatre vidéos de l'utilisateur. Version 0.3.1 testée en solo
le 2026-11-28 (même configuration) : `~/Zomboid/console.txt` et l'avis du joueur (aspect du dragon, vol, toits,
incendies). Le multijoueur (0.3.0) n'est pas encore essayé en jeu ; il passe le banc solo et le banc
multijoueur (12 tirages, latence 0 à 260 ms). Détail dans [CHANGELOG.md](CHANGELOG.md).

### Droits

© 2026 fb1cc8d3. Tous droits réservés (dépôt privé), sauf le modèle de bocdagla, qui garde sa licence
CC BY. Project Zomboid est un jeu de The Indie Stone ; ce mod n'est pas officiel.
