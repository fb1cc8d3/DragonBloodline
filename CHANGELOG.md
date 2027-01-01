# Journal des versions

Légende des tests en jeu : ✅ vérifié · ❌ problème · ⏳ pas encore testé

## 0.10.42 — 2027-01-01 « Le titre sur l'image »

### Ce qui change pour les joueurs
- **L'image du Workshop porte le nom du mod**, comme celles des autres mods de l'auteur : le dragon posé, sur le fond des
  menus du jeu, sous le titre « DRAGON BLOODLINE » en police pixel. L'image du menu Mods du jeu (`poster.png`) est la même.
  Rien d'autre ne change en jeu.

### Technique
- `mod/preview.png` (512 × 512 au lieu de 256 × 256) et `poster.png` : une seule image, choisie par l'auteur parmi trois
  versions, faite par `make_banniere_dragon.swift` (`CARRES=1 SEULEMENT=3`) à partir de `docs/images/rendu_dragon.png`.
- `make_assets.py` n'écrase plus ces deux images : il écrit l'affiche sans titre directement dans `docs/images/affiche.png`
  (image du README), au lieu de `poster.png` copié ensuite. Vérifié sur une copie du dépôt : l'affiche sort identique à
  l'octet près, et tous les autres sons et images aussi. La fonction `downscale2`, devenue inutile, est retirée.
- `docs/developper.md` : la façon de refaire les deux images.
- `DBL.VERSION` (`DBL_Core.lua`), `mod.info`, README, page du Workshop : 0.10.42.

### Tests en jeu
Banc de pz-modkit 0.5.176, jeu 42.23.0, avec la série Knox et Deadhide ; aucune erreur Lua.
- ✅ Serveur dédié (bob et alice), partie hébergée (l'hôte et alice), solo : 0.10.42 chargée sur chaque serveur et dans chaque
  jeu ; le dragon répond à l'appel, on monte, il vole au-dessus du fleuve, on redescend sur la rive. Vu sur les images.
- ✅ L'image du menu Mods, lue comme la lit le menu du jeu (`getTexture(modInfo:getPoster(0))`) : `poster.png` 512 × 512 dans
  chaque jeu, et dessinée à l'écran avec son titre dans les trois modes.
- ✅ Bancs hors jeu : 0 échec sur 14.

## 0.10.41 — 2027-01-01 « Sur le Workshop »

### Ce qui change pour les joueurs
- **Le mod est sur le Steam Workshop** : [3868167774](https://steamcommunity.com/sharedfiles/filedetails/?id=3868167774). Les deux
  README y mènent, au lieu de « bientôt ». Rien ne change en jeu.

### Technique
- `mod/workshop.txt` : `id=3868167774` (écrit par le premier envoi, privé, de la 0.10.40), `visibility=public`.
- `DBL.VERSION` (`DBL_Core.lua`), `mod.info`, README, page du Workshop : 0.10.41.
- Le dépôt GitHub devient public le même jour, à la demande de l'auteur. Avant : copie neuve du dépôt GitHub contrôlée (140
  commits, seule la branche `main`, auteur et adresse anonymes partout, aucune donnée personnelle ni aucun secret dans l'historique).

### Tests en jeu
Banc de pz-modkit 0.5.176, jeu 42.23.0, avec la série Knox et Deadhide ; aucune erreur Lua du mod.
- ✅ Serveur dédié (bob et alice), partie hébergée (l'hôte et alice), solo : 0.10.41 chargée sur chaque serveur et dans chaque
  jeu ; le dragon répond à l'appel, on monte, il vole au-dessus du fleuve, on redescend sur la rive. Vu à l'image dans les trois modes.
- ✅ Hors jeu : les 14 bancs (`tests/tout.sh`) ; pz-modkit 0.5.176 : ni erreur ni avertissement ; page Workshop contrôlée.

## 0.10.40 — 2027-01-01 « Les icônes du Creux »

### Ce qui change pour les joueurs
- **Les huit objets de la 0.9 ont enfin leurs icônes.** Les quatre écailles de mue (une par robe), le sifflet du Creux, le
  cataplasme d'argile, l'onguent au saindoux et la fumée de camomille montraient des icônes du jeu en attendant : un éclat de
  silex, un sifflet d'os, des herbes écrasées, une jarre d'argile, de la camomille séchée. Ils ont maintenant celles du mod, dans
  le style « marque du Creux » des autres objets : version B « gros plan », choisie par l'auteur parmi trois. Chaque écaille a la
  couleur de sa robe ; posée au sol, elle montre son icône.

### Technique
- `media/textures/Item_DBL_Ecaille_R/N/G/P.png`, `Item_DBL_Sifflet.png`, `Item_DBL_Cataplasme.png`, `Item_DBL_Onguent.png`,
  `Item_DBL_Fumee.png` (32 × 32) ; `DBL_Crafts.txt` : `Icon = DBL_…` pour les huit objets. Les modèles 3D restent ceux du jeu.
- `docs/outils/icones/style_090.py` : le script qui dessine les trois versions, pixel par pixel. Il redonne les huit icônes à
  l'octet près. La version du 06/12/2026 avait été retouchée une quarantaine de fois sans garder le script : il a été refait en
  rejouant ces retouches dans l'ordre. Il cherche maintenant les modules du dépôt à côté de lui, et plus dans un dossier de la machine.
- `DBL.VERSION` (`DBL_Core.lua`), `mod.info`, README, page du Workshop : 0.10.40. README : les icônes définitives sont vues en jeu.
- Historique du dépôt réécrit le 01/01/2027, à la demande de l'auteur : les quatre anciens `.blend` nettoyés en 0.10.38 y sont
  remplacés par leur version propre, de la 0.6.0 à la 0.10.37. Le contenu de chaque version ne change pas, mais les numéros des
  commits à partir de la 0.6.0 changent.

### Tests en jeu
Banc de pz-modkit 0.5.175, jeu 42.23.0, avec la série Knox et Deadhide ; aucune erreur Lua du mod.
- ✅ Serveur dédié (bob et alice), partie hébergée (l'hôte et alice), solo : 0.10.40 chargée partout ; les huit objets donnés
  affichent chacun le fichier `Item_DBL_*.png` du mod, 32 × 32, dans chaque jeu (8 sur 8, quatre fois).
- ✅ À l'image, dans les jeux de bob, de l'hôte et du solo : les huit icônes, en vraie taille et agrandies, avec leur nom français.
  En solo, les écailles posées au sol montrent leur icône.
- ✅ Appel, montée, vol au-dessus du fleuve, descente, dans les trois modes ; vu sur une image par seconde, parce que le film de la
  fenêtre sortait noir.
- La liste de la fenêtre d'inventaire ne se dessine pas sur les images du banc (cadre et poids seuls) : les icônes y ont été vues
  dans un panneau qui dessine la texture de chaque objet.
- Hors jeu : `sh tests/tout.sh`, les 14 bancs passent ; pz-modkit 0.5.175 : aucune erreur, aucun avertissement, les mêmes 5 remarques.

## 0.10.39 — 2026-12-31 « Sans debug »

Une partie entière a été jouée sans mode debug, comme un joueur, dans les trois modes. Elle a trouvé un seul défaut, corrigé ici.

### Ce qui change pour les joueurs
- **Plus d'avertissement dans le journal du jeu quand Earl donne un secteur à la radio.** Dans une langue traduite, la ligne
  « Activité aérienne à basse altitude, secteur… » faisait écrire au jeu un avertissement avec une exception Java
  (`Missing arguments for "IGUI_DBL_AEBS_LowAir"`) dans `console.txt`. La ligne entendue à la radio était déjà juste ; seul le journal
  change.

### Technique
- `DBL_Radio.lua` : `Radio.text` donne le nom du côté de la carte à `getTextOrNull(clé, côté)` dans le même appel. Avec la clé seule, un
  texte qui contient `%1` fait écrire au jeu `Translator.reportMissingArgumentsFromPastAbuse` avec une `MissingFormatArgumentException`
  et rend le texte avec « %1$s » (mesuré sur 42.23.0, avec et sans mode debug). Le nom du côté est cherché par une petite fonction,
  `zoneName`, la même qu'avant pour la ligne en anglais.
- `tests/sim_dbl.lua` : le côté doit être donné au jeu avec la clé, et la ligne doit rester entière.
- `DBL.VERSION` (`DBL_Core.lua`), `mod.info`, README, page du Workshop : 0.10.39. README : l'état des essais et la liste « Pas encore vu
  en jeu » (la partie sans debug et le vol haut au-dessus des maisons ont été vus).

### Partie sans mode debug (0.10.38, avant la correction)
Banc de pz-modkit 0.5.175, jeu 42.23.0 ; filmée, chaque film regardé puis effacé.
- ✅ Solo, partie neuve par les menus du jeu (Apocalypse, Riverside, métier Dragonnier) : le trait « Présenté au Creux » et le Dressage de
  dragon +100 % à la création ; le rappel au départ ; la lettre et le sifflet ; le niveau 2.
- ✅ Journal : 112 lignes `[DragonBloodline]` avec l'option *Journal de test*, aucune sans elle.
- ✅ Appel grisé à l'intérieur ; dehors, le dragon se pose à 3,5 cases et porte le nom de la lettre ; montée ; vol à l'altitude 3,8 ; la
  ligne d'état ; la colonne des moodles et la bulle « Très essoufflé ».
- ✅ Au plus haut au-dessus d'un toit, aucune case noire (jamais revu depuis la 0.6.1).
- ✅ Le souffle met le feu à deux zombies sur quatre ; posé, le dragon repart seul après 2 heures de jeu et 60 s réelles.
- ✅ Soins : le menu, la fiche, la caresse (lien 33 → 37,8), le repas (faim 0,10 → 0,06), le coke (8 charbons pour 4, une charge en moins ;
  refusé sans charbon).
- ✅ Un dragon sauvage salue le cavalier ; Earl parle à la radio ; à 23 h, le dragon se voit et la ligne se lit.
- ✅ Retour au menu, puis partie reprise sans debug : même personnage, même dragon, même lien.
- ✅ Serveur dédié (bob) et partie hébergée (l'hôte), sans debug : créés Dragonnier par l'écran du jeu ; appel, montée, vol, souffle,
  descente, menu de soins. Aucune erreur Lua du mod.
- ❌ → corrigé ici : l'avertissement de la ligne radio, ci-dessus.
- ⏳ La fluidité (pas mesurée) ; un onguent fabriqué puis Soigner ; une journée sans le nourrir ; un Manuel du dragonnier trouvé et lu.

### Tests en jeu de la 0.10.39
Banc de pz-modkit 0.5.175, jeu 42.23.0, avec la série Knox et Deadhide ; aucune erreur Lua du mod.
- ✅ Serveur dédié, partie hébergée, solo : 0.10.39 chargée sur le serveur et dans chaque jeu ; appel, montée, vol au-dessus du fleuve,
  descente sur la rive. Filmé en dédié et en hébergé ; en solo, une image par seconde (le film de cette fenêtre sortait noir).
- ✅ Les lignes radio des trois annonces, sur deux côtés de la carte, lues en français sur le serveur et dans chaque jeu : entières, et
  aucune ligne « Missing arguments » dans les journaux. Témoin, dans la même partie solo : l'ancien appel, sans le côté, fait encore
  écrire l'avertissement.
- En partie hébergée, le jeu d'alice s'est fermé seul pendant l'essai, sans erreur ni déconnexion vue par l'hôte ; revenu, il est resté
  en jeu et a lu les lignes radio sans avertissement.
- Hors jeu : `sh tests/tout.sh`, les 14 bancs passent ; pz-modkit 0.5.175 : aucune erreur, aucun avertissement, les mêmes 5 remarques ;
  page du Workshop : 7 232 caractères.

## 0.10.38 — 2026-12-31 « Page du Workshop »

Rien ne change en jeu : cette version prépare la page du Workshop et le dépôt pour la sortie.

### Ce qui change pour les joueurs
- **La page du Workshop tient dans la limite de Steam.** Sa description faisait 8 021 caractères, et Steam en accepte 8 000 ; elle en fait
  maintenant 7 232. Le paragraphe sur les anciennes versions (0.8 à 0.10.27), que les joueurs du Workshop n'auront jamais eues, est
  remplacé par un lien vers ce journal.
- La page dit la version du mod (« Version 0.10.38 », dans *Compatibility*), comme les pages de la série Knox.

### Technique
- `docs/outils/leger/blender/*.blend` : les quatre fichiers de Blender gardaient le dossier de la machine où ils ont été faits, que Blender
  écrit dans le navigateur de fichiers de l'atelier « Shading » de son interface de départ. Ils sont réenregistrés sans lui ; le dragon
  et la selle n'ont pas changé (sommets, faces, UV, groupes d'os, matières). Seule la matière « Material » de la scène de départ, qui ne
  servait à rien, n'y est plus.
- `docs/outils/blend_propre.py` : `save_blend`, avec lequel les quatre scripts Blender de `docs/outils/` (`blender_decimer.py`,
  `blender_silhouette.py`, `blender_lisse.py`, `blender_cuisson.py`) enregistrent maintenant leur `.blend`. Le `.blend` est compressé,
  `grep` ne voit pas ce chemin : `zstd -dc fichier.blend | strings | grep /Users/` ne doit rien rendre.
- Vérifié en relançant Blender : `blender_decimer.py`, ancien et nouveau, sur la même entrée, donne le même maillage à l'octet près ;
  `fabriquer.py tout` redonne `maillage.json` et `cuisson.json` à l'identique (les deux cartes cuites par Cycles ne bougent que d'un
  niveau sur 255, sur 0,001 % des pixels, comme d'un rendu à l'autre). Aucun des `.blend` refaits n'a le chemin.
- `DBL.VERSION` (`DBL_Core.lua`), `mod.info`, README : 0.10.38.

### Tests en jeu
Banc de pz-modkit, jeu 42.23.0, avec la série Knox et Deadhide ; filmés, aucune erreur Lua du mod.
- ✅ Serveur dédié, partie hébergée, solo : 0.10.38 chargée sur le serveur et dans chaque jeu (le serveur dédié reçoit « mod 0.10.38 »
  dans le « hello » de bob et d'alice) ; lignée donnée, dragon appelé, posé près du joueur, montée, vol au-dessus du fleuve, descente :
  le cavalier est posé sur la rive.
- Hors jeu : `sh tests/tout.sh`, les 14 bancs passent ; pz-modkit 0.5.172 : aucune erreur, aucun avertissement, les mêmes 5 remarques.

## 0.10.37 — 2026-12-29 « Deux touches »

### Ce qui change pour les joueurs
- **La deuxième touche d'une action ne dirigeait pas le dragon.** Dans *Options > Touches*, chaque action du jeu peut en avoir deux : la deuxième
  vous faisait marcher à pied, mais le dragon restait sur place. Les deux dirigent maintenant le vol, et les deux font courir ou
  sprinter. Si vous y avez mis une touche du dragon, une flèche par exemple, elle garde son rôle : la flèche haut fait monter, sans avancer.
- **La fiche du dragon ouverte en selle restait à l'écran après la descente**, jusqu'à 35 cases du dragon. Elle se ferme maintenant à
  5 cases, comme quand vous l'ouvrez à pied.

### Technique
- `DBL_Ride.lua` : `getCore():getKey(nom)` ne rend que la première touche ; `gameKeyDown` regarde aussi `getAltKey(nom)` (0 = aucune), pour
  avancer, reculer, gauche, droite, courir et sprinter, sauf si c'est une des quatre touches du dragon (`isDragonKey`).
- Bancs : le faux jeu connaît la deuxième touche ; quatre versions cassées de plus.
- `DBL_Care.lua` : « en selle » est lu à chaque image, plus une seule fois à l'ouverture de la fiche.

### Tests en jeu
Banc de pz-modkit, jeu 42.23.0, avec la série Knox et Deadhide ; aucune erreur Lua du mod. Les touches ont été imitées dans le jeu, pas
appuyées sur un clavier.
- ✅ Serveur dédié, partie hébergée, solo : en selle, chacune des six actions avec sa deuxième touche seule, et la première touche seule ;
  la flèche haut mise en deuxième touche pour avancer : le dragon monte sans avancer ; environ 7 cases par seconde, 12,5 en courant, comme avant.
- ✅ Les trois modes : fiche ouverte en selle, elle reste pendant le vol, et se ferme quand on s'éloigne après la descente.

## 0.10.36 — 2026-12-28 « Sur la rive »

### Ce qui change pour les joueurs
- **Un objet lourd lâché en selle au-dessus de l'eau était perdu.** Un groupe électrogène ou une enclume qui quitte vos mains en vol
  tombe sous vous ; au-dessus d'un fleuve, il finissait sur l'eau, où personne ne peut aller le prendre. Il va maintenant sur la rive
  la plus proche. Loin de toute rive (plus de 45 cases), il reste perdu. Pareil pour un objet fabriqué en vol quand votre sac est plein.
- **Un ponton, ou un plancher bâti sur l'eau, n'est plus pris pour de l'eau.** Au retour d'une déconnexion en vol, le jeu
  vous emmenait sur la rive ; vous restez où vous êtes.
- **Au milieu d'un très grand lac, à plusieurs**, le trajet jusqu'à la rive pouvait finir plus loin que la rive la plus proche. Le jeu la
  redemande maintenant au serveur au bon moment.

### Technique
- `Server.squareBelow` (`DBL_Server.lua`) passe par `Sim.bodySpot`, comme le corps d'un mort en selle. Loin de tout bâtiment, un serveur n'a aucune
  case en l'air : la case du cavalier est celle de l'eau, à l'étage 0, qu'il ne faut pas prendre pour un sol.
- `Sim.isWater` : une case « eau et sol » (`hasFloorOverWater`) n'est de l'eau que si aucune case à côté n'est praticable (un rocher seul).
- Marche vers la rive (`DBL_Ride.lua`) : trois bonds de 10 cases en font souvent 29,9999, et le serveur n'était redemandé qu'au quatrième. Le
  faux jeu des bancs à plusieurs (`tests/mp/pz_stubs.lua`) arrondit maintenant les nombres comme le jeu.
- Bancs : objet lourd au-dessus de l'eau avec et sans case en l'air, ponton, rocher ; quatre versions cassées de plus.

### Tests en jeu
Banc de pz-modkit, jeu 42.23.0, avec la série Knox et Deadhide ; filmés, aucune erreur Lua du mod.
- ✅ Solo, serveur dédié, partie hébergée : groupe électrogène lâché en selle au-dessus d'un fleuve, retrouvé sur la rive ; joueur posé sur un
  plancher bâti au-dessus de l'eau, il y reste et y marche.
- ✅ Les trois modes : dragon posé, lien à 90, il griffe un zombie collé à son maître. À plusieurs, le zombie était conduit par le jeu de l'autre
  joueur : mort sur le serveur et dans les deux jeux.
- ⏳ Le très grand lac n'a été vérifié que hors jeu.

## 0.10.35 — 2026-12-28 « À table »

### Ce qui change pour les joueurs
- **Monter juste après une reconnexion, sur un serveur qui rame : le dragon s'en allait sans vous.** L'écran vous disait en selle, vous
  restiez à pied et il fallait le rappeler. Vous montez maintenant, et votre passager garde sa place aussi.
- **Le menu *Nourrir* n'a plus qu'une ligne par sorte de viande.** Avec vingt steaks sur vous, il montrait vingt lignes « Steak ». Il
  dit aussi l'état de la viande (cru, cuit, congelé) : un steak cuit nourrit plus. Les favoris passent en dernier.
- **Nourrir votre dragon s'entend**, comme pour les animaux du jeu.

### Technique
- « hello » (`DBL_Server.lua`) : renvoyé toutes les 3 s jusqu'à la réponse, il était lu après « mount » quand le serveur ramait plus de 3 s, et pris
  pour un retour en jeu. Le serveur garde maintenant l'objet joueur monté (`riderIs`, `passengerIs`) : le même ne rend pas son siège.
- `Care.addMeats` : `Food.getName(joueur)`, le nom de l'inventaire ; `getDisplayName` ne dit pas l'état. Son : `GiveFoodAnimal`.
- Bancs : scénario `bj` (multijoueur), menus et son du repas (solo).
- `tests/tout.sh` lance ses bancs côte à côte, et compte comme un échec un banc qui ne rend pas de code.

### Tests en jeu
- ✅ Solo, serveur dédié et partie hébergée (2026-12-28, 42.23.0), filmés, sans erreur Lua du mod.
- ✅ Seize viandes sur soi : quatre lignes (lapin, steak cru, congelé, cuit), pour son dragon et pour celui d'un autre.
- ✅ Le bruit du repas s'entend une fois chez chaque joueur.
- ✅ Serveur figé 3,7 s au retour en jeu, puis montée : le dragon s'en allait avec l'ancien code, le joueur est en selle avec le nouveau
  (dédié et hébergé). Le gel et le message renvoyé sont provoqués par le banc.
- ⏳ La place du passager gardée dans le même cas : vérifiée hors jeu seulement.

## 0.10.34 — 2026-12-28 « Serveur plein »

### Ce qui change pour les joueurs
- **Des dragons posés ralentissaient un serveur très peuplé, pour tout le monde.** Deux fois par seconde, chacun faisait relire tous
  les zombies du serveur, deux fois de suite. Il ne regarde plus que les cases autour de lui. Avec dix dragons posés et 10 000 zombies,
  leur part passe de près de la moitié du temps du serveur à 2 %.
- **Les dragons restés au nid coûtaient aussi, même sans leur propriétaire.** Ils étaient comparés à chaque joueur en ligne, dix fois par
  seconde. Avec 300 comptes et 60 joueurs en ligne, leur part passe de 13 % à 3 %.
- En jeu, rien d'autre ne change : le dragon craint, supporte et griffe les mêmes zombies qu'avant.

### Technique
- `zombiesNear` (`DBL_Server.lua`) : `IsoGridSquare.getMovingObjects` sur les cases autour, au lieu de `getZombieList`. `needsTick` ne
  cherche plus qu'une fois et compte dans le résultat les zombies collés.
- `DBL.holdAccounts` et `DBL.releaseAccounts` (`DBL_Net.lua`) : la liste des comptes en ligne n'est lue qu'une fois par pas du serveur ;
  entre deux pas, un message relit la vraie liste. `sendStates` ne garde que les dragons dont il a quelque chose à dire.
- Mesures : moteur Lua du jeu hors jeu, 60 joueurs. Limite notée : après un souffle, la garde des zombies en feu parcourt encore tous les
  zombies pendant 6 s (3 à 5 ms par tic à 10 000 zombies).
- `docs/` : nombres et coordonnées corrigés.
- Banc multijoueur : scénario `ct`, un dragon posé au milieu des zombies et cent dragons de comptes absents.

### Tests en jeu
- 42.23.0, solo, serveur dédié à deux et partie hébergée, filmé, sans erreur Lua du mod : 30 zombies autour du dragon, les mêmes trouvés par
  les cases et par la liste entière, santé et humeur qui baissent, griffe. Sur le serveur dédié, avec 1 650 zombies : 0,5 ms par recherche
  au lieu de 4,7.

## 0.10.33 — 2026-12-28 « Bien dit »

### Ce qui change pour les joueurs
- **L'option de la radio du Creux disait que tous les talkies-walkies captent Earl.** Ceux de Toys-R-Mine, de ValuTech et
  l'artisanal ne descendent pas à 27,2 MHz : elle nomme maintenant les postes qui marchent.
- **En chinois, des phrases disaient le contraire** : « Le dragon n'est pas blessé » se lisait « Le dragon est blessé », car la
  police chinoise du jeu n'a pas le caractère « 没 » (« pas ») et ne dessine rien à sa place.
- **Les écailles de mue parlaient de « pelage »** en espagnol, en portugais et en chinois ; l'option du sifflet citait une autre option
  sous un mauvais nom en russe et en chinois.
- **En français, les textes ne vous accordent plus au masculin** (métier, trait, touches, alertes, lettre de Mémé). Le nom du
  trait « Présenté au Creux » reste tel quel.

### Technique
- Deux clés que plus rien n'utilisait sont retirées : `ContextMenu_DBL_Rename`, `IGUI_DBL_SheetTitle`.
- Limite notée : le défi « Un véritable cataclysme : CDDA » vide l'inventaire au départ, la lettre et le sifflet du métier avec.

### Tests en jeu
- 42.23.0, solo, serveur dédié à deux (un joueur en chinois) et partie hébergée, sans erreur Lua du mod : [docs/essais.md](docs/essais.md).

## 0.10.32 — 2026-12-28 « À votre goût »

### Ce qui change pour les joueurs
- **La course en vol suit vos options du jeu.** « Bascule pour sprinter » est cochée d'origine : à pied, un appui suffit pour
  sprinter. En selle, il fallait tenir la touche. Un appui lance maintenant la course en vol, un second l'arrête ; elle
  s'arrête aussi quand vous montez ou descendez.
- **La ligne au-dessus du cavalier disparaît avec l'interface** : quand vous la masquez pour une capture (touche du jeu), et
  derrière le menu pause.
- **Les couleurs « bon » et « mauvais » de vos options d'accessibilité comptent aussi pour le dragon** : ses moodles, leur
  petite flèche et les alertes au-dessus du cavalier les prennent. Aux couleurs d'origine, rien ne change.
- **L'onglet des souffles (« 2/3 ») n'est plus rogné** par le moodle du dessous quand les lettres du jeu sont grandes.

### Technique
- `Ride.running` : la touche tenue, ou `isForceRun` / `isForceSprint`, l'état que le jeu garde pour ses bascules, commandes
  coupées comprises. Remis à faux dans `freshMount` et `release`.
- `Ride.drawLabel` : rien si `ISUIHandler.visibleUI` n'est pas vide. `OnPreUIDraw` part même quand l'interface est masquée.
- `Moodles.chosen` et `Moodles.tone` : du gris vers `getBadHighlitedColor()`, un quart par degré, seulement si la couleur n'est
  pas celle d'origine.
- Essais hors jeu ajoutés à `tests/sim_dbl.lua` : bascules, couleurs, interface masquée.

### Tests en jeu
- 42.23.0, solo, serveur dédié à deux et partie hébergée, sans erreur Lua du mod : [docs/essais.md](docs/essais.md).

## 0.10.31 — 2026-12-28 « Moins fort »

### Ce qui change pour les joueurs
- **Les sons du mod suivent enfin le réglage *Volume des sons* du jeu.** Ils l'ignoraient : à 2 sur 10, ils arrivaient à
  pleine force, et même à 0 on les entendait. C'est un défaut du jeu, qui touche les sons de tous les mods. Ils se taisent
  maintenant à 0, et baissent avec le reste. À 8 sur 10, ils sont donc un peu moins forts qu'avant.

### Technique
- Volume : `lua/client/DragonBloodline/DBL_Volume.lua`. Le jeu joue un fichier `.wav` dans un groupe à part
  (`FMODManager.channelGroupInGameNonBankSounds`), dont il ne règle jamais le volume. On recopie le réglage dans le volume par son
  du jeu (`GameSound:setUserVolume`), qui ne compte que si `SystemDisabler.setEnableAdvancedSoundOptions(true)`. Le jeu
  remet cette option à faux en quittant la partie : son bouton *Advanced* ne doit pas apparaître dans les options (lu dans le code).
- Nouvel essai hors jeu `tests/test_volume.lua` : 6 sons, 5 mutations sur 5.

### Tests en jeu
- 42.23.0, solo, serveur dédié à deux et partie hébergée, sans erreur Lua du mod : [docs/essais.md](docs/essais.md).

## 0.10.30 — 2026-12-28 « Bien en selle »

Relecture du corps du personnage (blessures, froid, vêtements, traits).

### Ce qui change pour les joueurs

- **Jambes du cavalier** : quand vous ne touchiez à rien, le jeu faisait de temps en temps un petit geste (se redresser, bouger,
  frissonner de froid) et les jambes se repliaient en tailleur sur la selle, même en plein vol. Le frisson, lui, ne
  s'arrêtait plus. Les gestes restent, les jambes ne quittent plus la selle. Pareil pour le passager.

### Technique

- `media/AnimSets/player/sitext/DBL_RideExt5.xml`, `DBL_RideExtShift.xml`, `DBL_RideExtShiver.xml` : les trois gestes assis
  du jeu qui prennent les cuisses, rejoués avec les os du haut du corps quand `DBL_Riding` est vrai, finis par `ExtFinishing`.
- Hors jeu : `tests/test_anims.py` (nouveau) ; 711 mutations. `tests/tout.sh` (nouveau) lance tous les bancs et compte les échecs.
- Banc multijoueur réparé : il échouait depuis la 0.10.29 (faux objet au sol sans `getWorldItem`), sans que ce soit vu. Le mod
  n'était pas en cause. Le scénario du reposoir vérifie aussi que les traces sont gardées.

### Tests en jeu

- ✅ 28/12/2026, jeu 42.23.0, banc de pz-modkit, trois modes, filmé, posé et en vol : les trois gestes, jambes en selle, puis retour à la
  pose. Avec la 0.10.29, même scène en solo : assis en tailleur aux trois. Sur serveur dédié, l'autre jeu joue le nouveau geste.
- ⏳ Le passager (même pose, même variable), pas filmé.

## 0.10.29 — 2026-12-28 « Les os restent »

### Ce qui change pour les joueurs

- **Serveur qui nettoie les objets au sol** (option du jeu *Basculer la liste des objets supprimés en objets conservés*) : les os
  et les écailles laissés par les dragons sauvages disparaissaient un jour de jeu plus tard. Ils restent, comme ce que pose un
  joueur. Rien ne change sans cette option.

### Technique

- `DBL_Server.lua` (`Server.layTrace`) : `setIgnoreRemoveSandbox(true)` après `AddWorldInventoryItem`, comme
  `ISDropWorldItemAction` et `ItemSpawner` ; un mod qui pose lui-même un objet au sol n'est pas protégé.
- Hors jeu : `sim_dbl` ; 711 mutations. (Le banc multijoueur échouait dans cette version : réparé en 0.10.30.)

### Tests en jeu

- ✅ 28/12/2026, jeu 42.23.0, banc de pz-modkit, trois modes, filmé : nettoyage réglé sur « tout sauf la liste » après une heure. Zone
  quittée, 3 heures de jeu plus tard : un marteau posé sans protection a disparu, l'os et l'écaille du dragon sauvage sont là.

## 0.10.28 — 2026-12-28 « La fiche en grand »

Relecture des réglages du joueur et du monde.

### Ce qui change pour les joueurs

- **Fiche du dragon avec une grande police** (option du jeu, ou grand écran) : la phrase « ce n'est pas ton dragon… » sortait
  du cadre, et le mot de la satiété passait sous le bouton *Nourrir*. La fiche s'élargit selon ses textes, aussi pour un
  long nom.
- La fiche du dragon d'un autre joueur s'appelait « Ton dragon ». Elle dit « Dragon d'un autre », avec sa robe, comme le menu.
- **Partie qui commence à 7 h** : le dragon neuf avait déjà un tiers de sa faim, et un jour d'absence, dès la première
  minute. Il commence repu, comme aux autres heures de départ.
- **Jours très courts** (1 ou 2 minutes) : le dragon appelé repartait 2 à 7 secondes après s'être posé, et 5 à 10 secondes
  après votre descente. Il attend maintenant une minute réelle au moins. Rien ne change dès que 2 heures de jeu durent plus.
- **Textes, dans toutes les langues** :
  - en nourrissant ou en soignant le dragon d'un autre joueur, on lisait « Ton dragon n'a pas faim » : c'est « le dragon » ;
  - l'aide de départ parlait de la flèche gauche même après avoir choisi une autre touche ; elle dit la vôtre ;
  - affamé ou très essoufflé, le dragon déjà posé demandait « pose-toi » ;
  - README : avec `NoFire` sur un serveur, le souffle n'allume ni sol ni bâtiment, mais les zombies touchés brûlent quand même ;
  - « Fidèle » promettait un passager, que le dragonnier ne peut prendre qu'au niveau 4 de Dressage (*Progression* cochée).

### Technique

- `DBL_Care.lua` (`Care.barWidth`, `S:render`) : barres de 200 pixels ou plus, selon le plus long de leurs textes ; elles ne
  rétrécissent pas tant que la fiche est ouverte, donc les boutons ne bougent pas à chaque mot.
- `DBL_Needs.lua` (`Needs.newbornMinute`) : à un départ à 7 h, `GameTime.getWorldAgeHours` saute de 0 à 24 heures à la première
  image, après `OnNewGame`. Les deux premières minutes de jeu d'un nouveau dragon donnent le départ de ses besoins.
- `DBL_Sim.lua` (`Sim.waitForRider`, `Sim.CALLED_WAIT_S`) : l'attente se compte en heures de jeu **et** en secondes posées.
- Hors jeu : `sim_dbl` (fiche en grande police, saut de 24 heures) ; textes d'un dragon d'autrui et d'un dragon au
  sol (`sim_lore`) ; 710 mutations.

### Tests en jeu

- ✅ 28/12/2026, jeu 42.23.0, banc de pz-modkit, filmé. Solo, partie commencée à 7 h : l'âge du monde passe de 0 à 24 heures à la
  première image, le dragon neuf reste repu.
- ✅ Serveur dédié, police 3x : la fiche du dragon d'un autre joueur, phrase entière et bon titre ; la sienne, boutons à droite.
- ✅ Jour d'une minute, trois modes, filmé : le dragon appelé attend 60 secondes, et 60 encore après la descente, puis repart.
- ✅ Serveur dédié : un joueur nourrit le dragon d'un autre et lit « Le dragon roussit la viande… » ; l'aide de départ nomme la
  touche choisie (K, Alt gauche, pavé numérique).

## 0.10.27 — 2026-12-28 « Des jours sans redémarrer »

Relecture des parties et des serveurs qui durent, et de ce que le jeu garde d'une partie à l'autre.

### Ce qui change pour les joueurs

- **Serveur allumé plusieurs jours sans redémarrage : tous les dragons se figeaient**, chez tous les joueurs, jusqu'au
  redémarrage suivant. Cela arrivait au bout de 9 jours environ avec quatre joueurs près d'un dragon, d'un peu plus d'un jour
  à trente.
- **La touche choisie pour monter, descendre, cracher ou agir ne se perd plus.** Il suffisait d'ouvrir les Options du jeu quand
  le mod n'était pas actif (au menu principal, dans une partie ou sur un serveur sans lui) et de cliquer sur *Accepter* : elles
  revenaient aux flèches. C'est un défaut du jeu, qui touche tous les mods ; le dragon garde maintenant sa propre copie.
- L'horloge de l'ordinateur remise en arrière pendant la partie : en vol sur un serveur, le cavalier était posé au sol au
  bout de 9 secondes et le dragon rentrait ; à terre, l'appel et le souffle restaient sans réponse le temps du recul. Plus rien ne
  change.
- Un souffle demandé trop tôt après le précédent était refusé sans un mot. Le dragon répond : « Laisse-le reprendre son
  souffle ! » (dans les neuf dossiers de langue).
- Serveur avec beaucoup de comptes : les dragons au nid des joueurs absents coûtent deux fois moins de calcul.

### Technique

- `DBL_Net.lua` (`Net.seq`) : les numéros d'ordre des messages passaient par `Net.num`, qui refuse tout ce qui dépasse 10
  millions ; `DBL_NetClient.lua` et `Server` (« ride ») prennent maintenant `Net.seq`.
- `DBL_Core.lua` (`DBL.ms`) : une heure qui ne recule pas, prise à la place de `getTimestampMs` partout, sauf pour le numéro de
  session `Ride.flagsS`.
- `DBL_Server.lua` (`Server.careStep`) : un dragon au nid est traité deux fois par seconde au lieu de dix ; 500 comptes :
  5 ms au lieu de 10 (machine Lua du jeu, hors jeu).
- Quand on accepte les Options sans le mod, le jeu (42.23) vide `ModOptions.ini` si aucun mod actif n'a de réglages
  (`MainOptions` ne l'a alors pas lu) ; sinon il y recolle les lignes des mods inactifs sans fin de ligne, et ne sait plus les
  relire. `DBL_Client.lua` (`readOptions`, `keepOptions`) garde sa propre copie, `DragonBloodline_options.ini`, et relit les deux avant le jeu.
- Hors jeu : scénarios `nq` et `hr` de `sim_mp`, repos au nid dans `sim_dbl`, `tests/sim_reglages.lua` (nouveau) ; 695 mutations.

### Tests en jeu

- ✅ 28/12/2026, jeu 42.23.0, banc de pz-modkit, filmé. Serveur dédié et partie hébergée : numéros de message au-delà de 10 millions,
  puis l'horloge du joueur reculée d'une heure en plein vol, puis celle du serveur : le cavalier reste en selle, l'autre joueur
  voit le dragon à sa vraie place. « Laisse-le reprendre son souffle ! » : les trois modes.
- ✅ Solo : touches choisies, Options acceptées dans une partie sans le mod (`ModOptions.ini` tombe à 0 octet), retour avec le
  mod sans relancer le jeu : les quatre touches et la case sont là.
- ⏳ Un serveur vraiment laissé allumé des jours ; la charge de centaines de comptes en jeu.

## 0.10.26 — 2026-12-28 « Ce qui est mort le reste »

Relecture des deux versions précédentes.

### Ce qui change pour les joueurs

- Avec l'option **« Le dragon peut mourir »** : un dragon mort depuis le dernier arrêt normal revenait vivant si le jeu ou
  le serveur plantait ensuite. Il reste mort, et le suivant est bien « un autre dragon du Creux ».
- Après deux plantages de suite, le nouveau dragon pouvait prendre la robe de celui qui était mort. Il garde la sienne.
- Dragon appelé en parachute au milieu d'un large fleuve, sans rive proche : le jeu ne rame plus pendant la descente.
- Multijoueur, serveur figé un instant : appuyer deux fois pour monter (devant ou derrière), descendre ou sauter ne donne
  plus de faux refus (« siège pris » alors qu'on y est assis).
- Un cavalier ou un passager téléporté par un administrateur (ou en mode debug) était remis en selle aussitôt : la
  téléportation n'avait aucun effet. Il reste où on l'a mis, au sol, et le dragon rentre.
- Onguent au saindoux : réunir deux jarres entamées par le menu du jeu perdait un soin. Le menu ne le propose plus.
- En solo, plusieurs repas, cuissons de coke ou soins mis en file, puis le temps accéléré : seul le premier comptait, les
  autres se perdaient, souvent sans un mot. Ils comptent tous. Sur un serveur, de même après un gel du réseau.
- Multijoueur : un souffle lancé pendant que le serveur se fige plus de 5 s coûtait sa charge, mais une fois sur deux les
  zombies tenus par le jeu d'un ami ne brûlaient pas. Ils brûlent toujours (le jet, lui, peut manquer chez cet ami).
- Un nouveau personnage sans le métier *Dragonnier* lisait encore les messages du dragon du personnage mort (enfui, reposé,
  de retour). Il n'en reçoit plus.
- Serveur réglé pour continuer quand il est vide : un dragon à bout de forces, dont le cavalier se faisait couper en vol,
  restait au nid tout le temps de l'absence en plus des 12 heures prévues. Il y reste 12 heures.
- *Faire cuire du coke* prenait aussi les charbons mis en favori. Ils restent au joueur.
- Multijoueur, serveur figé un instant : demander à monter puis entrer dans une voiture mettait en selle au volant. La selle
  est refusée, le dragon attend au sol.
- L'infobulle de *Nourrir le dragon d'un autre* dit aussi que l'option permet de le soigner.
- Un souffle lancé en selle, dragon posé et fatigué, affichait « pose-toi bientôt » ou « il descend se poser ». Ces textes ne
  viennent plus qu'en vol.
- « Trop nerveux : il refuse d'être monté pendant quelques minutes » était faux après une longue absence : cela pouvait
  durer des heures. L'icône et les README disent maintenant « tant qu'il n'est pas calmé ».
- Derrière l'écran de mort, les dragons volaient les ailes figées et sans bruit.
- Multijoueur, option « Le dragon peut mourir » : l'icône « mal en point » du dragon mort pouvait revenir.
- L'option *Souffle de cokerie* citait une compétence sous un nom qui n'existe pas (portugais, russe, chinois).
- Un administrateur invisible n'est plus attaqué par les dragons sauvages, comme il ne l'est pas par les zombies.
- Multijoueur : si le jeu n'arrive à asseoir le personnage que trop tard, à plus de 8 cases, le dragon attend au sol au
  lieu de partir sans cavalier.
- Un dragon sauvage pouvait blesser un joueur qui dort dehors sans le réveiller : écran noir jusqu'au matin, ou jusqu'à
  presque mourir. Le coup réveille, comme celui d'un zombie.
- Monter (devant ou derrière) depuis un banc, une chaise ou un lit : le personnage volait assis sur son meuble, ou couché. Il se
  lève d'abord, puis prend la pose de selle.
- Monter en traînant un cadavre : tout le vol se faisait debout, penché sur le corps. C'est refusé, comme le jeu refuse les
  autres actions : lâchez le corps d'abord.
- Monter en visant : le personnage restait debout, en garde, jusqu'à la descente, même le bouton relâché, et son inventaire
  répondait mal. La visée est lâchée et il s'assoit, comme pour monter en voiture.
- En selle, *Marcher ici* (ou une action qui fait d'abord marcher, comme ramasser un objet éloigné) ne faisait rien, puis plus
  rien ne démarrait : ni manger, ni se bander. Une fois descendu, le personnage partait seul. La demande est maintenant oubliée.
  Pareil avec *Monter à cheval* du mod Horse Mod, demandé depuis le dragon.
- Prendre une arme en vol avec un générateur ou une enclume dans les mains laissait l'objet suspendu en l'air : en solo
  partout, sur un serveur le long des lignes électriques et contre les bâtiments. Il tombe au sol, sous le dragon, comme l'objet
  fabriqué en vol qui ne tient plus dans le sac. Avec une touche de la barre rapide, solo ou multijoueur, l'arme ne venait pas et l'objet
  restait dans l'inventaire : il tombe aussi.
- Avec le mod Horse Mod, on pouvait monter sur le dragon sans descendre de cheval, et les deux se disputaient le personnage.
  C'est refusé : descendez de cheval d'abord.
- En solo, un animal enflammé par les petites flammes que le souffle laisse au sol pouvait allumer un vrai incendie, même avec
  l'option « Le souffle brûle bâtiments et arbres » décochée. Il ne propage plus le feu, comme les zombies.
- Multijoueur : le passager qui avait gardé son menu ouvert pendant que le dragonnier descendait, puis cliquait sur *Descendre du
  dragon*, était mené au pied de l'immeuble où ils s'étaient posés. L'option ne fait plus rien une fois descendu.
- Monter en pêchant : la pêche s'arrête, au lieu de garder sa pose en selle.
- Griffé assis sur un meuble, couché, au sport, à la corde ou à l'échelle, ou en s'occupant d'un animal, le personnage tombait
  plus tard, une fois debout et sans raison. En pêchant debout, la pêche s'arrête et il tombe tout de suite ; assis, il reste
  assis.
- Option du jeu *Propagation du feu* : un zombie pris dans le cône du souffle ne propageait plus jamais le feu, même celui
  d'un cocktail Molotov lancé bien plus tard, et le jeu passait ce défaut à d'autres zombies. Seul le feu du dragon ne se
  propage pas.
- Descendu de selle juste après y être monté, le personnage se relevait la fois suivante où il s'asseyait par terre.
- Un dragon enfui ne se calmait pas à son nid : il revenait parfois trop nerveux pour être monté. Il se calme pendant ses
  12 heures d'absence (il ne guérit toujours pas : il revient à 0,3 de santé).
- *Faire cuire du coke* avec un dragon fatigué affichait « pose-toi bientôt » ou « il descend se poser », alors qu'il est au
  sol. L'infobulle de ses icônes d'endurance est juste aussi quand il est posé.
- Manette : *Nourrir* et *Renommer* (dans la fiche du dragon et au menu) ouvraient un menu et une fenêtre que la manette ne
  pouvait pas commander. Dans la fiche, B ne fermait plus rien dès qu'un bouton était choisi : en selle, la manette y restait
  bloquée. Et une fiche fermée pendant qu'on renommait le dragon reprenait la manette.
- *Renommer*, dans la fiche ouverte en selle, ne faisait rien tant que le menu du dragon n'avait pas servi à pied.
- *Soigner* prenait parfois l'onguent mis en favori alors qu'il y en avait un autre. Le favori passe en dernier.
- Mourir en vol (blessure, maladie, tir), devant ou derrière : le corps restait suspendu dans le ciel avec tout l'équipement, hors
  de portée du personnage suivant. Il est maintenant au sol, sous le dragon, ou sur la rive au-dessus de l'eau.
- Un dragon sauvage réveillé par un survivant resté immobile tout près tournait parfois 15 s autour de lui, puis repartait sans
  l'avoir touché. Il frappe.
- Multijoueur : une viande, un charbon ou un onguent tenu en main puis donné au dragon restait dessiné dans la main pour les
  autres joueurs.
- Option du butin de l'histoire changée sur un serveur en marche : elle ne comptait qu'au redémarrage suivant. Elle est prise en
  compte en 10 minutes de jeu, pour les meubles pas encore ouverts.
- Six infobulles d'objets (sifflet, page de Bible, courtepointe…) avaient des lignes trop longues, qui sortaient de l'écran. Elles
  sont coupées, dans les 9 langues.
- Les textes de la compétence et de l'option d'XP citent aussi les soins (+1) et le coke cuit au souffle (+2), qui en
  donnaient déjà.

### Technique

- `Backup.forget` (`DBL_Backup.lua`) : la copie d'un dragon mort devient `{ n = n + 1, dead = true }` au lieu d'être
  effacée ; `Backup.restore` retire alors le dragon de la partie reprise et note `st.lost[compte]`. La robe de la copie
  est toujours reprise : les numéros de dragon reculent avec la partie, deux dragons d'un compte peuvent avoir le même.
- `Backup.step` réécrit la marque `dead` toutes les 10 s jusqu'au dragon suivant : changer un vêtement suffisait à la
  perdre (barre d'accès rapide du jeu, `transmitModData`).
- État `called` (`DBL_Sim.lua`) : l'endroit où se poser est cherché à l'appel puis une fois par seconde, aussi quand il n'y
  en a pas ; depuis la 0.10.24 il l'était alors à chaque image, jusqu'à 45 cases autour.
- `DBL_Server.lua` : `H.mount` et `H.board` ne répondent rien à qui est déjà assis (`isRiderOf`, `isPassengerOf`) ; une descente ou un saut
  redemandé dans les 10 s (`noteLeft`, `justLeft`) est ignoré ; `Net.SEAT_REFUSED` (`DBL_Net.lua`, `DBL_Ride.lua`) et
  `standDown` : le dragon refusé à l'assise attend posé. Un souffle visé à un étage hors de -32 à 31 est refusé.
- `DBL_Ride.lua` (`movedAway`) : en selle, le joueur ne bouge que par `hold` ; à plus de 10 cases de la dernière place
  posée, un autre l'a déplacé : selle quittée (`abort`), puis posé au sol une fois la carte chargée (`Ride.rejoinStep`).
  Sauf au coin d'un abri proche (`sentOutOfSafehouse`) : c'est le renvoi des intrus par le jeu, et le survol est permis.
- `DBL_Sim.lua` (`isPrey`) : à découvert, ni invisible ni fantôme, aux quatre endroits où un sauvage choisit une proie.
- `DBL_Server.lua` (`tooSoon`, `noteCare`) : la limite d'un repas, d'une cuisson ou d'un soin toutes les 2,5 s ne vaut plus que
  sur un serveur, en moyenne, avec trois gestes d'avance au plus.
- `H.struck` (`DBL_NetClient.lua`) : `forceAwake` si le joueur dort (le jeu ne réveille seul que sous 10 de santé) ; pas de
  `setBumpType` dans les états longs sans `to_bumped.xml` (`NO_FALL`), où il restait en attente jusqu'à l'état `idle`, ni sous
  une voile de Knox Parachute, ni en voiture. La pêche n'est pas dans la file d'actions : `FishingFinished` l'arrête (là, et à
  la montée) ; elle ramène assis qui pêchait assis (`isSitOnGround`). Vérifié avec la vraie machine à états du jeu.
- `Dragon.hush`, `Dragon.unhush` (`DBL_Dragon.lua`) : `setFireSpreadProbability(0)` note la valeur du jeu, rendue 30 s après
  au plus tôt et jamais pendant que le zombie brûle. `IsoZombie.resetForReuse` ne la remet pas à neuf (essayée hors jeu).
- `DBL_Care.lua` : B ferme la fiche sans condition ; `onGainJoypadFocus` d'une fiche fermée rend la manette au personnage.
- `Sim.canMount` et `Sim.canBoard` refusent un joueur qui traîne un corps (`isDraggingCorpse`), avec le texte du jeu
  `IGUI_CantDoWhileDragging` ; `sit` lâche un corps pris entre la demande et la réponse (`setDoGrappleLetGo`).
- `forceGetUp` n'est effacé par le jeu qu'en sortant d'un état assis ou couché : remis à faux 1 s après la descente.
- `onRename` regarde `getJoypadData`, pas `getJoypadFocus` : le jeu ferme le menu et rend la manette avant d'appeler l'option.
- `sit` (`DBL_Ride.lua`) : `sitonfurniture` et `onbed` n'acceptent pas `EventSitOnGround`, ils ne mènent qu'à `getup` ;
  `forceGetUp` d'abord, la pose au contrôle suivant (0,5 s). Vérifié hors jeu avec la vraie machine à états du jeu.
- `sit` : `nullifyAiming()` d'abord (l'état `aim` n'accepte pas `EventSitOnGround`, et `setBlockMovement(true)` coupe la lecture
  de la touche). `dropWalk` : `isCurrentActionPathfinding()` puis `ISTimedActionQueue.clear`, toutes les 0,5 s, devant et
  derrière ; les marches qu'un autre mod dérive de celles du jeu, qu'il ne reconnaît pas, par leur classe mère (`SuperType`). Vérifié hors jeu avec les vraies classes et les vraies actions du jeu.
- `Server.installFalls` (`DBL_Server.lua`) : `ISUnequipAction.complete`, `forceDropHeavyItems` et `Actions.addOrDropItem` posent
  l'objet sur `getCurrentSquare()`, une case sans sol en l'air ; il va sur la case du sol (`Server.squareBelow`). Un serveur a
  de telles cases à l'étage 2 le long des fils et contre les murs (essai du 2026-12-28, serveur dédié : générateur posé à
  l'étage 2). `ISInventoryPaneContextMenu.dropItem` (barre rapide, `Ride.installHeavy`) : `ISUnequipAction` sans raison, au
  lieu de « drop » et d'un transfert que le jeu refuse, ce qui vidait la file.
- `layDead` (`DBL_Ride.lua`) : le jeu ne fait plus tomber un mort et crée son corps là où il est, environ 2 s plus tard ; posé au
  sol dès `OnPlayerDeath`, que le jeu annonce avant `OnTick`, en une fois (`Sim.bodySpot` : `offWater`, sinon `lastDry`).
  En multijoueur, une seconde après, le serveur envoie à tous l'endroit de la mort, celui de sa copie du joueur : au-dessus de
  l'eau, le corps y revenait. `Server.layBodies` pose aussi cette copie, et la tient 5 s (essai du 2026-12-27, serveur dédié).
- `Sim.onHorse` (`canMount`, `canBoard`, `canSit`) : variable `HorseRiding` de Horse Mod. `guardSpread` (`DBL_Fire.lua`) lit aussi
  `cell:getAnimals()` ; essayé avec les vraies classes du jeu : 13 animaux sur 40 allumaient un feu, 0 maintenant.
- `Ride.dismount`, `Ride.leave` : rien si le joueur n'est plus en selle (une option de menu garde sa fonction).
- `Needs.pass` : `ctx.resting` vaut aussi pour un dragon enfui, sauf pour la santé. `staminaEvents` de la cokerie sans joueur.
- `Care.onFeed`, `onRename` : `setJoypadFocus` sur le menu et la boîte (`prevFocus` : retour à la fiche).
- API : `giveItem(joueur, type, 0/0)` donne un objet (50 avant) ; `dragonOf` et `useBreath` rendent rien, sans erreur, pour
  autre chose qu'un joueur sur un serveur.
- `DBL_NetClient.lua` : `H.breathFx` enflamme les zombies de ce jeu avant de chercher la copie du dragon ; `H.dst` ignore un
  dragon retiré (`NC.gone`). `DBL_World.lua` : les dragons sont animés aussi quand le joueur est mort.
- `DBL_Server.lua` (`riderToTell`) : les textes sur l'endurance, la fuite et le retour vont à `playerByAccount` seulement s'il a
  le métier ; en solo, tous les personnages ont le même compte. `needsTick` ne pose plus la fuite quand `d.needsAt` a plus
  de deux minutes de jeu de retard : `needsMinute`, juste après, fige l'absence puis la pose.
- `DBL_Ride.lua` (`canSit`) : la voiture est aussi contrôlée quand la réponse du serveur arrive. `DBL_Crafts.lua`
  (`charcoalOf`) : sans les favoris, au menu et sur le serveur.
- `tests/mp/process.lua` : le `pairs` des bancs suit celui de Kahlua (une clé effacée pendant le parcours est vue avec nil).
- `DBL_LardSalve` : `cantBeConsolided = true`, contrôlé par `tests/sim_lore.lua`.
- `tests/mp/scenarios.lua` : scénarios `sl` (demandes répétées pendant un gel, assise tardive, souffle hors de la carte),
  `tp` (téléportation), `ab` (survol d'un abri interdit), `vo` (ce que voit le voisin) et `mo` (mort au-dessus de l'eau) ; `tests/mutations_04.py` :
  84 mutations de plus, et trois anciennes remises à jour (leur code avait changé).
- README, `docs/jeu.md`, `docs/technique.md`, page Workshop : relus phrase par phrase contre le code.
- `tests/sim_secours.lua` : 12 situations, 21 mutations, toutes attrapées ; `tests/sim_dbl.lua` compte les recherches.

### Tests en jeu

Filmés, 27 et 28/12/2026, jeu 42.23.0.

- ✅ Solo, serveur dédié et partie hébergée : mort du dragonnier en vol au-dessus du fleuve, le corps est sur la rive avec ses
  affaires ; à plusieurs, aussi celle du passager, et le dragonnier reste en selle.
- ✅ Serveur dédié : monter depuis une chaise, en visant, en appuyant trois fois ; refus avec un cadavre traîné ; téléportation en
  selle ; objet lourd et barre rapide en vol, tout tombe au sol pour tous ; « Marcher ici » oublié devant et derrière, puis une
  pomme mangée ; viande donnée, main vide chez l'autre joueur ; cinq cuissons de suite, charbons favoris gardés ; souffle sur neuf
  zombies, propagation à 0 puis rendue.
- ✅ Solo : objet lourd en vol ; repas et cuissons en file, temps ×5 et ×40, tous comptés ; quatre vaches en feu dans le souffle,
  propagation 0 ; dragon trop nerveux après quarante jours d'absence.
- ✅ Solo avec Horse Mod : refus à cheval ; « monter à cheval » demandé depuis la selle, oublié.
- ✅ Monde commencé en 0.10.25, passé en 0.10.26 : le dragon est là, posé, et vole.
- ⏳ Vérifiés hors jeu seulement : l'administrateur invisible et le dragon sauvage, le dormeur griffé, la pêche, la manette, les
  plantages de suite, l'option « Le dragon peut mourir ».

## 0.10.25 — 2026-12-27 « Il se souvient de vous »

Suite de la chasse aux bugs, cette fois en tuant pour de vrai un jeu et un serveur, puis en relançant le même monde.
Rien ne change dans une partie en cours, ni après un arrêt normal.

### Ce qui change pour les joueurs

- **Après un plantage, votre dragon revient** : le jeu écrit le personnage souvent, mais les données où vivent les
  dragons seulement à l'arrêt normal (serveur, partie hébergée) ou à la sauvegarde (solo). Après un plantage, une coupure
  de courant ou un jeu fermé de force, le personnage gardait tout et trouvait un dragon tout neuf : autre nom, autre
  robe, lien 30. Il retrouve maintenant le sien : nom, robe, nid, lien, faim, santé, humeur, endurance et souffles, à
  quelques minutes près sur un serveur, quelques secondes en solo. Il attend à son nid : appelez-le.
- Une partie déjà commencée est protégée dès la première minute de jeu avec cette version.
- **Knox Parachute** : remonter sur le dragon rappelé sous la voile, au dernier étage avant le sol, laissait la voile
  ouverte (dessin, vent, pose) pendant tout le vol. On ne monte plus qu'une fois les pieds au sol et la voile fermée,
  comme cavalier ou comme passager.

### Technique

- `DBL_Backup.lua` (nouveau, serveur et solo) : copie du dragon dans `player:getModData().DBL_backup`, toutes les 10 s
  réelles et à sa création ; numéro gardé aussi dans `DBL.store().backups[compte]`. `Backup.restore`, au premier
  `Server.ensureDragon` d'un compte depuis le démarrage : la copie gagne seulement si son numéro est plus grand ; ses
  heures sont décalées de l'écart avec l'heure du monde ; valeurs bornées (`player:transmitModData()`, que la barre
  d'accès rapide du jeu appelle, remplace la table du serveur par celle du joueur). `Backup.forget` à la mort du dragon
  (`Server.flee`).
- `DBL_Sim.lua` (`Sim.canMount`, `Sim.canBoard`, partagées avec le serveur) : refus « Approche-toi » tant que
  `KnoxParachute.wearsOpen(joueur)` est vrai.
- `tests/sim_secours.lua` (nouveau) : 8 situations, 15 mutations, toutes attrapées. `tests/sim_dbl.lua` : voile ouverte,
  2 mutations.
- `docs/technique.md`, `docs/multijoueur.md` (§ 7), README anglais et français. « Retirer le mod » : essayé en jeu, le
  personnage qui a le trait n'est plus relu ; l'avertissement le dit.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.139 puis 0.5.140, films `Films/DragonBloodline/chasse_194` à `chasse_200`.
0 erreur Lua du mod.

- ❌ Témoin, 0.10.24, serveur dédié tué : dragon marqué remplacé par un neuf ; personnage, objets et lignée revenus.
- ✅ **Serveur dédié** tué, bob en vol à z 4 (`chasse_194`) : dragon noir « Braise », lien 71, revenu à son nid ; bob
  au sol, santé intacte ; appelé, monté, envolé (`chasse_195`).
- ✅ **Partie hébergée**, jeu de l'hôte fermé sans sauvegarde : dragon revenu et appelé (`chasse_196`).
- ✅ **Solo**, jeu tué en vol à z 6,5 : dragon revenu, personnage posé sur le toit sous lui ; appelé (`chasse_197`).

Knox Parachute, saut du dragon à 8 étages, dragon rappelé sous la voile, touche d'action appuyée sans arrêt :

- ❌ Témoin, sans la correction, serveur dédié (`chasse_198_voile_en_selle_avant`) : remonté avant le sol, voile
  ouverte pendant tout le vol qui suit.
- ✅ **Serveur dédié** (12 appuis, `chasse_198_rappel_sous_voile`), **partie hébergée** (18 appuis, `chasse_199`) et
  **solo** (13 appuis, `chasse_200`) : en selle une fois posé, voile fermée.

## 0.10.24 — 2026-12-26 « Il se pose dehors »

Reprise de la chasse aux bugs après la pause du 22/12, par une relecture avec des yeux neufs qui déroule des situations
de jeu entières (sauvegarde, options, mort, plusieurs joueurs, objets) au lieu de lire fichier par fichier. Le défaut le
plus facile à rencontrer : un dragon appelé qui se posait dans la chambre, ou en plein ciel. Rien ne change dans le
monde ni dans une partie en cours ; un dragon resté coincé sur un toit ou en l'air peut être rappelé.

### Ce qui change pour les joueurs

- **Le dragon appelé se pose dehors, au sol** : appelé dehors, puis son dragonnier monté à l'étage d'une maison pendant
  le trajet (une dizaine de secondes), il se posait à cet étage, dans la chambre. Une fois ressorti, on ne pouvait ni
  le monter (« Approche-toi du dragon ») ni le rappeler (« Un dragon est déjà là »), pendant 2 heures de jeu. Même
  chose au sous-sol, et en plein ciel quand on l'appelait pendant une descente en parachute. Il garde maintenant
  l'endroit choisi dehors, au niveau du sol.
- **Un dragon posé à un autre étage que vous se rappelle** : resté sur un toit alors que vous êtes dans la rue (ou
  l'inverse), il décolle et vient se poser près de vous, même juste au-dessus de votre tête (la touche d'action voulait
  alors le monter, et le menu n'avait pas « Appeler un dragon »).
- **Il pose d'abord son passager** : son dragonnier coupé en vol, puis revenu et qui l'appelle pendant qu'il descend
  poser son passager, l'emportait avec lui. L'appel attend, avec un message.
- **Solo, après un plantage du jeu** : le jeu n'écrit pas le personnage et le monde au même moment. Le dragon pouvait
  rester monté par personne, figé en l'air pour toujours ; le personnage, être emmené à l'ancienne place du dragon ou
  tomber du ciel. Le dragon repart, et le personnage est reposé au sol, là où il est.
- **Petits feux du souffle** (solo) : éteints avant que l'endroit ne se décharge derrière vous ; après un plantage, l'un
  d'eux pouvait brûler pour toujours.
- **Vitesse de vol à 3** (option) : la course coûte de nouveau le double d'endurance au palier 10.
- **Serveurs qui interdisent les abris aux intrus** (`SafehouseAllowTrepass` désactivé) : posé dans l'abri d'un autre
  joueur, un cavalier y restait tant qu'il gardait la selle, alors qu'à pied le jeu l'en fait sortir. Il est mis à pied
  au bout de 3 secondes, avec un message, et le jeu l'en fait sortir comme les autres. Le survol reste permis. Par
  défaut, les abris sont ouverts : rien ne change.
- **Sifflet resté dans une caisse ou au sol** : l'option « Siffler » est grisée, au lieu de jouer le son, d'être refusée
  et de bloquer l'appel 10 s.

### Technique

- `DBL_Sim.lua` :
  - `Sim.callSpot(player, d)` : où poser un dragon appelé. L'étage est celui du sol sous le dragonnier (`DBL.floorZ`),
    plus l'étage où il est ; à l'abri, l'endroit déjà choisi est gardé (`Sim.CALL_KEEP`, 30 cases), sinon un endroit
    du rez-de-chaussée dehors (`Sim.CALL_WIDE`, 16 cases) ; rien de dégagé, à ses pieds ; sur l'eau, la rive. Plus de
    repli à 3 cases devant lui sans regarder la case ;
  - état `called` : endroit recalculé aussi quand le sol sous le dragonnier change d'étage ; sans endroit, il vient
    au-dessus de lui et cherche encore, une fois par seconde ;
  - `Sim.otherLevel(player, d)` : dragon posé à un autre étage que le sol sous le dragonnier ; `Sim.call` accepte
    alors le rappel, et la touche d'action et le menu (`DBL_Client.lua`, `ownLanded`) le proposent ;
  - `Sim.call` refuse tant qu'un passager est à bord, avec la clé du message en deuxième résultat
    (`IGUI_DBL_DropsPassenger`, 6 langues).
- `DBL_Ride.lua` :
  - `Ride.resume`, solo : la selle n'est reprise que sur un dragon `mounted` à 8 cases au plus (`SEAT_MAX_DIST`) ; tout
    autre dragon encore monté est libéré (comme `Server.startCleanup`) ; un personnage sauvé en selle sans ce dragon
    passe par `Ride.rejoinStep` ;
  - `Ride.update` : un cavalier endormi ne pilote pas. Le menu du jeu ne propose pas de dormir en selle (vu en jeu à
    90 % de fatigue), un autre mod pourrait.
- `DBL_Server.lua` : dans `Server.mountedStep`, un « saut » se compte au-delà de 3 fois la vitesse de vol (40 cases/s au
  moins), plus à 40 cases/s fixes ; dans `Server.checkSeats`, `trespassing(d, rider)` : dragon posé sur une case où
  `SafeHouse.isSafehouseAllowTrepass` rend faux pour son cavalier, trois contrôles de suite (un par seconde) :
  `Server.riderLost`, qui pose aussi un passager (`IGUI_DBL_NotYourSafehouse`, 6 langues).
- `DBL_Fire.lua` : `FAR_FIRE`, 35 cases. `DBL_Client.lua` : `onFillInventoryMenu` cherche le sifflet dans l'inventaire et
  les sacs du joueur.
- Bancs : section « situations » de `tests/sim_dbl.lua` (9 situations) ; 16 mutations de plus (604 en tout), toutes
  attrapées ; quatre anciennes ne trouvaient plus leur texte et visent le nouveau code.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.135, films `Films/DragonBloodline/chasse_180` à `chasse_193`. 0 erreur Lua du mod
dans les trois modes.

- ❌ Témoin, 0.10.23 en solo (`chasse_180`) : appelé dehors, dragonnier monté à l'étage 3 s plus tard : posé dans la
  chambre (étage 1, dans le bâtiment) ; ressorti, ni montable ni rappelable.
- ✅ Même essai en 0.10.24, en solo (`chasse_181`), en dédié (`chasse_185`) et en partie hébergée (alice, invitée,
  `chasse_190`) : posé dehors, au sol, à deux cases de l'endroit de l'appel ; montable dès la sortie.
- ✅ Dragon posé sur le toit, juste au-dessus de son dragonnier (1 case, étage 4) : « Appeler un dragon » dans le menu,
  la touche l'appelle, il se pose à côté, montable, 3 à 5 s plus tard, en solo (`chasse_189`), en dédié (`chasse_187`)
  et en partie hébergée (`chasse_191`).
- ✅ Dragonnier parti, dragon qui descend de z 14 avec un passager : appel refusé, « Il pose d'abord son passager »,
  passager déposé, puis rappel accepté. En dédié (`chasse_186`, alice vraiment en selle, déposée à la même case) et en
  partie hébergée (`chasse_192`, message vu à l'écran d'alice).
- ✅ Abri d'un autre joueur, intrus interdits : survol (4 s sur place) permis ; posé, mis à pied au bout de 3 s avec le
  message, puis sorti par le jeu en 6394,7499, comme un intrus à pied (témoin). En dédié (`chasse_188`) et en partie
  hébergée (`chasse_193`). Avant la correction, en dédié : posé en selle plus de 12 s, jamais sorti.
- ✅ Saut du dragon en parachute à z 7,8, rappelé 1,5 s plus tard à z 5,9 (solo, `chasse_182`) : il se pose au sol, à côté
  du dragonnier qui se pose.
- ✅ Reprises après un plantage (solo, `chasse_183`) : dragon monté par personne, libéré, puis rappelé ; personnage sauvé
  en selle à z 7,7 avec un dragon au nid, puis inconnu : posé au sol en moins de 0,6 s, santé intacte. L'état a été
  recréé dans le jeu, puis la fonction de reprise appelée : pas de vrai plantage.
- ✅ Dormir en selle (solo, `chasse_184`) : l'option n'est pas dans le menu à 90 % de fatigue (le même menu à pied ne la
  montrait pas non plus : témoin non concluant) ; endormi de force à z 4, il reste en selle, à la même hauteur. Le jeu
  l'a parfois réveillé aussitôt.

## 0.10.23 — 2026-12-22 « Cloué au sol »

Le tour 19 de la chasse aux bugs, tiré d'une relecture de la 0.10.21 par un agent avec des yeux neufs, puis d'une
relecture de la 0.10.23 elle-même avant sa publication. Le défaut que les joueurs peuvent voir : un dragon qui ne peut
pas décoller grimpait sur un bâtiment proche. Les autres touchent au serveur en multijoueur. Rien ne change dans le
monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Cloué au sol, même contre un mur** : un dragon épuisé, sous 30 % d'endurance ou affamé, posé à moins de deux
  cases d'un bâtiment, montait le long de sa façade quand on tenait les touches vers lui, jusqu'au toit (z 25,56 en
  5 s contre une tour de 29 étages au banc, 29,13 dans le jeu). Il reste maintenant au sol, avec son message (« trop
  fatigué pour décoller », ou « trop faim »), en solo comme en multijoueur, et s'arrête devant le bâtiment s'il glisse
  encore vers lui en se posant. Un dragon en forme décolle et passe par-dessus comme avant.
- **Multijoueur, serveur lent** : 1 s après une image lente du serveur, un cavalier qui descendait (épuisé, ou
  au-dessus du plafond de son palier) avait sa copie du serveur jusqu'à 13 étages plus bas que lui. Elle le suit
  maintenant, même quand un passager monte ou descend à ce moment-là.

### Technique

- `DBL_Ride.lua` : `Ride.clearance(d, ground, ix, iy, underOnly)` ; dans `Ride.update`, un dragon posé et retenu au
  sol (`Dragon.takeOffBlock`, ou épuisé : `held`) ne regarde que la colonne sous la selle, ni devant les touches, ni
  dans le sens de son élan. Depuis la 0.10.21, la case à 1,5 case dans la direction des touches comptait comme sous
  lui : `overRoof` vrai, plus de blocage, et la montée automatique le hissait jusqu'au toit. Il ne bouge pas au sol,
  sauf l'élan d'un atterrissage : une façade à 1,5 case dans le sens de cet élan l'arrête (`Ride.vx`, `Ride.vy` à 0,
  comme en 0.10.22), sans compter sous lui. Sans cet arrêt, il glissait au-dessus d'elle, puis montait sur le toit
  (banc : élan de 6 cases/s, z 29,81 ; relecture avant publication).
- `DBL_Server.lua` :
  - `Server.limitRide` : dragon posé qui ne peut pas décoller, la hauteur permise vient de la colonne sous lui
    (`Sim.feetNeeded(x, y, 0, 0, ground)`), pas du cap annoncé (une selle annoncée à z 12 était gardée, le cap tourné
    vers une tour à 1,4 case) ;
  - `Server.limitRide` : « posé » avec la même marge que chez le cavalier (selle + 0,02 étage, contre 0,05) : une
    copie entre les deux était posée et retenue pour le serveur, en vol pour le cavalier, qui montait devant une
    façade ; elle finissait 7 étages sous lui (banc, endurance 20 % ; relecture avant publication) ;
  - `Server.limitRide` : le plafond et la descente minimale (0,9 étage/s) se comptent toujours sur le temps écoulé
    depuis le dernier message accepté (`vdt`) ; seule la borne horizontale prend celui depuis la position notée au
    gel (`from.el`) ;
  - `H.ride` : messages de vol comptés depuis la position notée au gel (`r.stallN`, remis à zéro quand elle est notée,
    `Server.stalled`) ; plus de 12 par seconde (+ 15), la fenêtre de rattrapage se ferme (journal « catch-up window
    closed »). Un jeu modifié qui inondait le serveur (100 messages/s) la gardait ouverte jusqu'à 8 s, chaque message
    jeté par le seau de jetons repoussant sa fermeture, et des bonds de 196 cases d'un message à l'autre étaient pris.
    Une vraie file d'attente n'est jamais coupée, si longue soit-elle : un jeu envoie 10 messages par seconde en vol,
    ceux qui attendaient pendant le gel compris ;
  - `seatChanged` remet la fenêtre à zéro : un nouveau cavalier monté pendant la fenêtre profitait de la position
    notée pour le précédent (bond de 36 cases pris d'un coup) ; exposée en `Server.seatChanged` pour les bancs.
    Seulement quand la selle change : `seatChanged(d, passengerOnly)`, que `H.board` et `Server.releasePassenger`
    appellent avec `true`, laisse la fenêtre ouverte au cavalier (avant, après une image lente de 3 s, sa copie avait
    20,8 cases de retard 0,5 s plus tard ; relecture avant publication) ;
  - commentaire de `Server.limitRide` corrigé : depuis la 0.10.21, un bond trop grand est raboté, pas refusé, et le
    siège ne se perd qu'après 8 s sans aucun message accepté.
- Bancs :
  - `tests/sim_dbl.lua` : dragon à 20 % d'endurance et épuisé, posé à 1,4 case de la tour de 29 étages, touches vers
    elle 5 s (reste à z 0,81) ; lancé vers elle (colonne sous la selle seule) ; serveur, selle annoncée à z 12 avec et
    sans cap ; dragon en forme au même endroit, toujours par-dessus la tour ; jeu qui inonde le serveur pendant la
    fenêtre (bonds de 2,8 cases au plus 1,5 s après l'image lente, à 10 et à 100 messages/s) ; descente au-dessus du
    plafond et épuisé après une image lente de 1 s (copie à 0,00 étage du cavalier) ; nouveau cavalier pendant la
    fenêtre ; dragon retenu, lancé vers la tour à 3 et 6 cases/s (arrêté avant elle, au sol) ; serveur, copie à la
    selle + 0,04 sous un cavalier qui monte devant la tour (moins d'un étage d'écart) ; passager descendu juste après
    une image lente de 3 s (copie à 0,0 case du cavalier 0,5 s après) ;
  - `tests/sim_dbl.lua` et `tests/sim_lore.lua` : graine du hasard (`ZombRand`) affichée au départ, et rejouée avec
    `DBL_SEED=<n>`. Lua 5.4 et plus en tirent une au hasard à chaque lancement : le banc solo a échoué une fois sur 67
    lancements sans qu'on puisse revoir l'échec (240 graines fixées ensuite avec `lua -e`, avant ce changement :
    aucun échec). La graine est lue dans un bloc `do … end` : le bloc principal du banc solo est à la limite de
    200 variables locales de Lua, et une ligne `local` de plus l'empêchait de se charger ;
  - `tests/mutations_04.py` : avant les mutations, chaque banc est compilé (`luac -p`) puis lancé une fois sans
    mutation, et rien n'est lancé s'il échoue. Le banc solo qui ne se chargeait plus faisait échouer chacune de ses
    mutations, comptées « attrapées » (relecture avant publication) ;
  - `tests/mutations_04.py` : 11 mutations de la 0.10.23 (588 en tout), toutes attrapées. Deux anciennes (décollage
    sous 30 %, descente de l'épuisé) ne trouvaient plus leur texte dans `Server.limitRide` : elles visent le nouveau
    code ; une mutation introuvable ou pas attrapée fait maintenant finir le lanceur en échec.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.132 et 0.5.133, films `Films/DragonBloodline/chasse_170` à `chasse_179`.

- ❌ Témoin, 0.10.22 en solo (`chasse_170`) : dragon à 10 % d'endurance posé à 1,4 case du socle de 3 étages de la tour
  de Louisville (12780,5, 1510,6), touches tenues vers lui 6 s : il monte le long du socle, avance dessus, puis monte
  le long de la tour jusqu'à z 29,13, son endurance tombant de 10 à 7 %. (Un premier essai à 20 % ne montrait rien :
  reposé 20 s au sol, le dragon était repassé à 35 % avant l'essai. L'endurance est maintenant fixée dans le même
  appel que l'essai.)
- ✅ Même essai en 0.10.23 : il reste au sol à la hauteur de sa selle, le message « Ton dragon est trop fatigué pour
  décoller » à l'écran, et regagne son endurance, en solo (`chasse_171`), en dédié (`chasse_173`, le serveur dit
  `canFly` faux) et en partie hébergée (`chasse_175`).
- ✅ Au même endroit, en forme (solo, `chasse_172`) : il décolle et passe au-dessus du bâtiment (z 29,97).
- ✅ Après la relecture avant publication : dragon à 10 % d'endurance posé à 2,2 cases du même socle, lancé vers lui
  à 6 cases/s sans touche (l'élan d'un atterrissage) : il glisse 0,7 case et s'arrête à 1,5 case du mur, z de selle
  tout du long, en solo (`chasse_177`), en dédié (`chasse_178`) et en partie hébergée (`chasse_179`) ; la copie du
  serveur est au même endroit, à la même hauteur. (La rue derrière le personnage est sombre dans les films : le jeu
  assombrit ce qui sort de son champ de vision.)
- ✅ Deux cavaliers à toute vitesse, image lente de 0,7 s puis serveur figé 9,6 s, en dédié (`chasse_174`) et en
  partie hébergée (`chasse_176`) : sièges gardés, aucun bond raboté ; à la reprise, 86 à 103 messages de chaque
  cavalier jetés par le seau de jetons (la file d'attente), et la fenêtre de rattrapage n'est pas fermée par le
  nouveau compte (aucune ligne « catch-up window closed »).
- ✅ Erreurs Lua : 0 dans les trois modes, aussi pour les essais de la relecture. Anti-triche : 2 lignes « Speed » du
  jeu pour alice à la reprise du gel en dédié (le jeu, comme en 0.10.21), aucune en partie hébergée.
- ⏳ À surveiller : en partie hébergée, après le gel, le sol reste noir quelques secondes dans le jeu d'alice (carte
  pas encore reçue), et son propre personnage n'y est pas dessiné pendant environ 3 s (le jeu dessine un personnage
  avec sa case). Pas lié à cette version.
- Vu au banc hors jeu seulement : la descente pendant la fenêtre de rattrapage, le jeu modifié qui inonde le serveur,
  le nouveau cavalier pendant la fenêtre (un vrai jeu ne fait pas les deux derniers).

### Limites connues (pour une version suivante)

Trouvées par la relecture de la 0.10.23, déjà là en 0.10.22 :

- Un jeu modifié qui envoie 10 messages par seconde par rafales (3 toutes les 300 ms) garde la fenêtre de rattrapage
  ouverte jusqu'à 8 s après une image lente du serveur : chaque rafale fait jeter un message au seau de jetons, et
  le compte reste sous 12 par seconde. La copie du serveur peut alors sauter de 200 cases d'un message à l'autre, dans
  la portée d'un vol depuis la position notée. Piste : borner chaque bond accepté par l'avance du numéro `q`.
- Un message forgé qui avance un dragon retenu de 1,6 case, dans un bâtiment, y garde la selle annoncée (z 12). Piste :
  prendre aussi la colonne sous la copie d'avant, et garder la plus basse.
- Le jeu du cavalier apprend « ne peut pas décoller » au plus une fois par seconde (`dst`) : si la faim passe 0,8
  pendant qu'on tient les touches vers une façade proche, le dragon y monte chez le cavalier, et la copie du serveur
  reste au sol. Piste : renvoyer `dst` tout de suite quand le serveur rabote un décollage refusé.
- Les seuils 12 messages/s + 15 ne sont pas protégés par un essai : 10 + 5 passent aussi tous les bancs.

## 0.10.22 — 2026-12-22 « Les autres cavaliers bien assis »

Le tour 18 de la chasse aux bugs. Pendant les essais du serveur figé de la 0.10.21, les autres joueurs montés étaient
vus debout sur leur dragon. Corrigé et essayé en jeu dans les trois modes, puis relu par un agent avec des yeux neufs
avant la publication : un cas que la correction rendait possible (une copie laissée assise) est paré aussi. Rien ne
change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Les autres cavaliers bien assis** : après un gel du serveur, une image très lente de son jeu, ou un joueur que le
  jeu retire du monde puis remet, un autre joueur monté (Dragonnier ou passager) était vu debout sur son dragon :
  immobile au repos, et « en marche » en l'air pendant le vol, avec ses bruits de pas, jusqu'à sa descente (plus de
  15 minutes à l'essai). Le jeu n'envoie l'état assis d'un joueur qu'au moment où il s'assoit ou se relève, et une
  copie remise à zéro chez les autres ne le retrouvait jamais. Chaque jeu garde maintenant la pose du cavalier à ces
  copies, quel que soit leur état (debout, en marche, en course, en train de tourner), et les rassoit dès que le jeu le
  permet : dragon arrêté, en moins d'une seconde. Votre propre personnage ne change pas.

### Technique

- Nouveaux nœuds d'animation `media/AnimSets/player/<état>/DBL_RideCopy_<état>.xml` pour les états `idle`, `movement`,
  `run`, `sprint`, `turning`, `turningIdle180` et `turningMovement180` : `Bob_IdleDriving`, priorité 9, condition
  `DBL_RideCopy` vraie, sans événement de pas (`Footstep`). Priorité 9 : au-dessus des nœuds du jeu (sans priorité),
  sous les nœuds `KP_Canopy` de Knox Parachute (10), qui passent devant si un passager saute avant que « seat »
  arrive (avec 10, l'égalité laissait le choix au jeu).
- `DBL_Ride.lua` :
  - `pinRemote` pose `DBL_RideCopy` (vrai) sur chaque copie d'un joueur monté, et `Ride.pinRemotes` la remet à faux
    quand il n'est plus sur un dragon. Le joueur de ce jeu ne l'a jamais : debout après une descente, il garde ses
    animations ;
  - `keepSeated` : une copie qui n'est plus assise depuis `RESEAT_MS` (0,5 s, `Ride.standing`) reçoit
    `setMoving(false)`, `forceGetUp` faux et `EventSitOnGround`. Le délai couvre un état « relevé » du jeu qui
    arriverait avant le message « seat » du mod, par un autre canal. Sa ligne de journal n'est plus fabriquée sans
    journal, et dit ce qui se passe (« sit event sent », la copie ne s'assoit qu'à l'arrêt du dragon) ;
  - relecture : si « seat » arrive plus de 0,5 s après l'état « relevé » du jeu (paquet perdu, renvoyé), ou si le jeu
    du joueur a refusé le siège, la copie était rassise et restait assise à l'endroit de la selle, sans plus jamais
    recevoir d'état « relevé ». Les copies rassises sont notées (`Ride.reseated`) ; une copie notée et encore assise
    quand son joueur n'est plus sur un dragon est relevée (`forceGetUp` vrai, `Ride.gettingUp`), puis `forceGetUp`
    est remis à faux une fois debout ou après `GETUP_MS` (3 s, `endGetUps` : une sécurité, le jeu le fait lui-même en
    entrant dans `getup`).
- Mesuré en partie hébergée, image par image :
  - en vol, le jeu tient en `movement` une copie dont la position du réseau avance (isMoving tiré du réseau, un
    `setMoving(false)` de Lua n'y change rien) ; `movement/to_idle.xml` demande isMoving faux, et
    `idle/to_sitonground.xml` part de `idle` seulement : la copie ne se rassoit qu'à l'arrêt du dragon (5 à 9 s d'un
    vol en ligne droite), d'où la pose par les nœuds d'animation ;
  - dragon posé : rassise en 0,6 s ;
  - le jeu suit la variable sans changement d'état : pose du cavalier en 0,23 s, retour à `Bob_Idle` en 0,14 s ;
  - une copie hors de l'écran n'est pas animée : sa pose suit quand elle revient à l'écran.
- Bancs :
  - `tests/mp/process.lua` :
    - isMoving d'une copie tiré de sa position du réseau (plus de 0,05 case d'un paquet au suivant, sans la hauteur) ;
    - `EventSitOnGround` sur une copie lu à sa mise à jour suivante (`pz_stubs.lua`, `reportEvent`) ;
    - l'état assis n'est plus renvoyé au repos (seulement avec `H.sitSyncAtRest`) : le jeu ne le fait pas ;
    - `forceGetUp` relève une copie assise.
  - `tests/mp/scenarios.lua` :
    - e : copies de A et B remises à zéro chez C en plein vol, la pose du cavalier attendue en 0,5 s (immédiate),
      et sur 97 % des images au moins ;
    - g : remises à zéro, dragon posé, rassises en 2 s au plus (0,55 s) ; après la descente, ni assises ni en pose de
      cavalier.
    - (relecture) une copie tenue à plus de 0,5 case de sa position du réseau bouge (vu en jeu : 1,5 s en `movement`
      à 1,3 case de la selle) ; le jeu remet `forceGetUp` à faux en relevant une copie ; un `EventSitOnGround` en
      attente est perdu quand la copie est retirée du monde.
    - rc (nouveau) : chez un observateur, copie remise à zéro et rassise ; descente avec les commandes du serveur vers
      lui retenues 1,5 s et la position du cavalier à la selle : la copie doit être relevée, puis assise par le jeu à
      la montée suivante sans être rassise.
    - z : l'usure du vol mesurée aussi sur place, tics de 0,1 s contre 0,3 s. En croisière, un tic compté 0,25 s au
      lieu de 0,3 s usait moins par tic, mais sa vitesse gonflée le comptait parfois comme un effort : les deux
      s'annulaient presque (rapport 1,18 pour un seuil de 1,2) et deux mutations de la 0.10.5 n'étaient plus
      attrapées. Sur place : 0,98 juste, 0,81 avec le tic plafonné.
    - tt : l'altitude que le serveur garde pour le message forgé à z 33 est lue à la sortie de `Server.limitRide`, et
      le message doit y passer (8 essais). Envoyé 60 ms après un vrai message, il était souvent jeté par le seau de
      jetons, ou lu dans la même image qu'un vrai message qui ramenait la copie avant la mesure : le plafond de
      l'étage 31 retiré sur le serveur n'était plus vu.
  - Mod de référence : `keepSeated` et `DBL_RideCopy`, et 3 mutations de plus (23, toutes attrapées) : copie jamais
    rassise, `DBL_RideCopy` pas posée, pas retirée à la descente. La mutation « cases 3 × 3 à floor(z) » passe à la
    graine 4 : avec la graine 1, A restait visible sur 97,2 % des images, juste au-dessus du seuil.
  - `tests/mutations_04.py` : 5 mutations de la 0.10.22 (577 en tout), toutes attrapées. Pas de mutation de
    `RESEAT_MS` (sans lui, la copie relevée par le jeu avant « seat » est rassise plus tôt, puis relevée par nous :
    la même fin) ni de `endGetUps` (le jeu remet `forceGetUp` à faux lui-même). La mutation « DBL.VERSION pas changé »
    suit la version.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.130 (0.5.131 pour la relecture), avec les mods Knox et Deadhide. Films
`chasse_158` à `chasse_169` dans `Films/DragonBloodline/`.

- ❌ puis ✅ Partie hébergée, l'hôte cavalier et alice passagère, serveur figé 9,5 s en plein vol :
  - avant (`chasse_158`, 0.10.21) : l'hôte vu debout par alice après le gel ;
  - la rassise seule (`chasse_159`) : copies rassises seulement à l'arrêt du dragon, 5,5 à 10,5 s debout. La première
    remise à zéro est venue avant le gel, d'une image très lente chez alice (5 images par seconde) ;
  - après (`chasse_160`) : chaque copie en `movement` en plein vol joue `Bob_IdleDriving` à 100 %, puis se rassoit à
    l'arrêt ;
  - gel du serveur dragon posé (`chasse_161`) : pose en 0,05 s, rassises en 0,6 s ;
  - descentes du passager puis du cavalier, sur la terre ferme (`chasse_162`) : copies debout (`Bob_Idle`),
    `DBL_Riding` faux.
- ✅ Serveur dédié, bob cavalier et alice passagère, serveur figé 9,5 s en plein vol (`chasse_163`) : les deux copies
  remises à zéro, l'une 2,7 s après le début du gel, gardent `Bob_IdleDriving` en `idle` comme en `movement`, et se
  rassoient à l'arrêt du dragon. Juste après le retour d'une copie, son premier nœud d'animation peut rester 0,3 s
  avant la pose. Descentes sur un toit de l'étage 7 (`chasse_164`) : copies debout (`Bob_Idle`).
- ✅ Solo (`chasse_165`) : montée, vol, pose et descente ; le joueur assis pendant le vol, debout après, et
  `DBL_RideCopy` jamais posée sur lui.
- Après la relecture (sonde `c_d1` chez l'observateur : copie relevée par `forceGetUp`, rassise par le mod, puis
  commandes du mod retenues pendant la descente, rendues 1,5 s après l'état « relevé » du jeu) :
  - ✅ partie hébergée (`chasse_166`) et dédié (`chasse_168`) : `forceGetUp` relève la copie (le jeu le remet à faux
    en entrant dans `getup`, `isSitOnGround` vrai pendant 1,9 s) ; rassise par le mod 0,5 s après ; à la descente,
    la copie tenue sur la selle, à 1,3 case de sa position du réseau, reste en `movement` : le jeu ne l'assoit pas,
    elle n'est jamais laissée assise. Rendue, elle tombe de la hauteur de la selle (`Bob_FallLanding_Heavy`, sans
    dégâts) : seulement avec « seat » en retard ; dans l'ordre normal, elle se relève de la selle au sol sans chute ;
  - ✅ partie hébergée, copie relevée en plein vol (`chasse_167`) : `Bob_IdleDriving` à 100 % en `movement` avec les
    nœuds de priorité 9, puis rassise ;
  - ✅ solo (`chasse_169`) : vol, pose, descente ; aucune copie rassise ni relevée, `forceGetUp` faux.
- ✅ Erreurs Lua : 0 dans les trois modes (serveur et jeux), avant et après la relecture. Sur le serveur dédié, les
  8 traductions qu'il ne lit jamais (le jeu). Au second essai en dédié, 3 lignes « Speed » pour alice à la préparation
  du banc (sa téléportation), pas du mod. L'anti-triche « Speed » du jeu monte à 5/4 pour alice, simple joueuse, à la reprise après le gel
  du serveur dédié (100 cases/s d'un coup, action « expulser ») : elle n'est pas expulsée. Comme en 0.10.21, c'est le
  jeu, pour tout joueur rapide pendant un gel ; aucune ligne dans la partie hébergée.
- Une erreur de sonde, pas du mod : la descente d'une passagère par la fonction du cavalier (`Ride.dismount`) la
  libérait chez elle sans le dire au serveur. La touche passe par `Ride.leave`, la bonne fonction.

## 0.10.21 — 2026-12-22 « Les tours de Louisville »

Le tour 17 de la chasse aux bugs, dans les tours du centre de Louisville (18, 20, 24, 25 et 29 étages, lues dans les
fichiers de la carte du jeu 42.23.0), puis sur un serveur figé ou trop chargé. Dix défauts, vus en jeu ou trouvés en
les corrigeant, sont corrigés et essayés en jeu dans les trois modes. Deux existaient bien avant cette version : un
bond refusé bloquait la copie du serveur derrière le cavalier, et une seule image lente de 700 ms suffisait. Rien ne
change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Tours de plus de 15 étages** : la recherche des toits s'arrêtait à l'étage 15. Le dragon entrait dans la tour, et
  son « sol » était pris aux étages de la tour (dragonnier passé dans la tour de 29 étages, un bureau de l'étage 26 à
  l'écran). Elle va maintenant jusqu'à l'étage 31, le plus haut d'une carte : le dragon passe par-dessus.
- **Au-dessus de la tour de 29 étages** : le plafond (le toit, l'étage 28, + 7 + la selle) menait le dragon à z 35,81.
  Le jeu ne met jamais un personnage plus haut que l'étage 31 : le dragonnier restait assis dans le vide à 31,00. Le
  dragon ne monte plus au-dessus de l'étage 31, dans le jeu du cavalier comme sur le serveur.
- **Le serveur au-dessus de l'étage 18** : il ignorait chaque message de vol plus haut que l'étage 15 + 3. Sa copie
  restait figée dans la tour 7 s, puis sautait de 58 cases. Sa borne est maintenant l'étage 31 + 3.
- **Contre la façade d'une tour** : le dragon freinait à 30 % de sa vitesse en montant, et entrait dans la tour. Il
  s'arrête maintenant et monte. Arrêté contre le mur, il regarde devant lui dans la direction des touches, sinon il
  repartait dedans. Le serveur aussi regarde devant le cap d'un cavalier arrêté : sa copie restait 21,7 étages plus
  bas, puis sautait.
- **Dragons qui volent seuls** (passage d'un sauvage, appel, piqué, remontée, décollage, pose) : ils volaient à leur
  altitude de croisière (4,5 à 6 étages) à travers tout bâtiment plus haut. Ils montent maintenant au-dessus des toits
  (5 étages par seconde), s'arrêtent devant un mur tant qu'ils montent, et se posent quand même sur leur case.
- **Dragon noir, puis invisible, le long d'une façade nord** : il était dessiné avec la case du socle de 3 étages sous
  lui, et les étages de la tour au-dessus de cette case passaient par-dessus lui (dragon noir de l'étage 11 à
  l'étage 18, puis le dragonnier assis dans le vide). Il est maintenant dessiné avec la case d'air de son étage quand
  elle est éclairée comme le sol.
- **Le dragon d'un autre joueur, ou un sauvage, tout noir** : une case que ce joueur n'a jamais vue a une lumière de 0
  dans son jeu, même dehors en plein jour (le toit d'un bâtiment plus haut que lui, l'air au-dessus). Un dragon qui
  passait au-dessus était dessiné en silhouette noire sur un parc ensoleillé. Quand rien n'est éclairé dans sa
  colonne, il prend maintenant la lumière de la case du joueur.
- **Serveur figé quelques secondes** (sauvegarde, chargement de la carte, machine trop chargée) : à la reprise, aucun
  message de vol n'était lu depuis plus de 8 s, et tous les cavaliers perdaient leur siège en plein vol (posés au sol,
  dragons rentrés au nid). Le silence d'un cavalier ne compte plus que si le serveur a aussi tourné au moins 20 images
  sans message de lui.
- **Copie du serveur bloquée derrière le cavalier** (défaut ancien) : un message de vol trop loin de la copie du
  serveur était refusé, sans rien changer. Le message suivant était donc encore trop loin, et l'écart ne se refermait
  pas : le saut permis grandit de 15 cases/s, et le cavalier vole presque aussi vite. Au bout de 8 s sans message
  accepté, il perdait son siège. Il suffisait d'une coupure de son réseau de 1,5 s à pleine vitesse, ou de quelques
  images lentes sur un serveur chargé (serveur dédié : 51 et 46 refus de suite, les deux cavaliers posés au sol). La
  copie avance maintenant de ce qui est permis vers ce point, et rattrape le cavalier en moins d'une seconde.
- **Après un gel ou une image lente** (plus de 400 ms) : le serveur note où était sa copie. Pendant la lecture des
  messages en attente, une position est permise si elle est à portée de ce point sur le temps écoulé, quel que soit
  l'ordre des messages : la copie reprend tout de suite la vraie position, au lieu de la rattraper en 4 s. Défaut
  ancien aussi : une seule image de 700 ms laissait la copie 64 cases derrière un cavalier à pleine vitesse. Un bond
  forgé ne peut pas en profiter après la file d'attente, ni au-delà de 20 s sur un serveur qui rame sans cesse.

### Technique

- `DBL_Core.lua` : `DBL.SCAN_TOP = DBL.TOP_LEVEL` (31 ; 15 avant), soit 0,07 ms par `Sim.feetNeeded` (5 colonnes) au
  lieu de 0,04, mesurés sur un serveur dédié. `DBL.skyCap(z)` borne une altitude à l'étage 31.
- `DBL_Ride.lua` :
  - `Ride.clearance(d, ground, ix, iy)` : à l'arrêt, devant lui = la direction des touches ;
  - `Ride.update` : un toit sous lui ou à 1,5 case devant, plus haut que ses pieds, l'arrête (vitesse à 0, l'élan
    aussi) ;
  - le plafond, le toit à passer et l'altitude sont bornés par `DBL.skyCap`.
- `DBL_Sim.lua` : `Sim.feetAhead` (sous lui et à 1,5 case : `hard` ; sur la route de la prochaine seconde : `ahead` ;
  pas au-delà de sa cible) et `Sim.overRoofs` (montée à 5 étages/s, sur place tant qu'un toit est sous lui ou tout
  près, jamais au-dessus de l'étage 31). `Sim.update` l'appelle après le pas, pour les états en vol, si l'état n'a pas
  changé pendant le pas.
- `DBL_Server.lua` :
  - message de vol refusé au-dessus de `DBL.TOP_LEVEL + 3` (18 avant) ; plafond borné par `DBL.skyCap` ;
  - `Server.limitRide` : cavalier presque arrêté (vitesse ≤ 0,5), le regard devant pour les toits suit son cap
    (`args.a`, `args.b`) ;
  - `Server.frameCheck(now)`, appelée par `Server.onTick` et par chaque message de vol (les messages passent parfois
    avant l'image du serveur) : une image plus de 400 ms après la précédente (`SLOW_MS`) appelle `Server.stalled`.
    Celle-ci note la reprise (`Server.resumeMs`) et, pour chaque cavalier, la position de la copie et l'heure de son
    dernier message accepté (`r.stallX`, `r.stallY`, `r.stallMs`, pendant 8 s) ; une autre image lente dans la fenêtre
    garde ce point, 20 s au plus (`ANCHOR_MAX_MS`) ;
  - `Server.checkSeats` : un cavalier est perdu après 8 s **et** 20 images du serveur sans message accepté
    (`RIDE_TIMEOUT_TICKS`, `r.rideTick`, `Server.ticks`) ;
  - `H.ride` : un bond est permis s'il est à portée du point noté (15 cases/s depuis lui), et `Server.limitRide` compte
    alors la vitesse depuis ce point (`from`). La fenêtre se ferme au premier message accepté plus d'1 s après la
    dernière image lente (`STALL_SETTLE_MS`) et 500 ms sans message jeté par le seau de jetons (`RATE_QUIET_MS`, `r.rateMs` :
    un serveur dédié lit sa file en plusieurs images) ;
  - `H.ride` : un bond au-delà de ce qui est permis n'est plus refusé ; la position est ramenée à ce qui est permis
    depuis la copie (puis bornée par `Server.limitRide`). Le journal des messages de vol range les bonds dans
    « limited ».
- `DBL_Render.lua` : `lightSquare` prend :
  - la case d'air de l'étage du dragon si elle est éclairée (au moins 0,01) et pas moins que le sol (marge 0,05) ;
  - sinon le sol, s'il est éclairé ;
  - sinon la case du joueur (`getCurrentSquare`).
  
  Le jeu remet les cases « pas vues » à chaque image (`setIsSeen` ne tient pas), et la lumière écrite dans leur
  `ColorInfo` (`getLightInfo`) ne change pas le dessin du modèle : essayés en jeu, sans effet.
- Bancs :
  - `tests/sim_dbl.lua` :
    - une tour de 29 étages : par-dessus, jamais dedans ; plafond à l'étage 31 en selle ; une selle d'avant à 35,8
      ramenée à 31 ; un sauvage passé par-dessus ; pose sur le toit ;
    - le dessin : case d'air de son étage ; case d'air pas éclairée laissée pour le sol ; sauvage au-dessus de cases
      jamais vues dessiné avec la case du joueur, ou avec le sol s'il est éclairé ; au-dessus du toit de la tour, toit
      et air jamais vus, jamais éclairé par une pièce de la tour (`Render.lightSquare`, ouverte aux bancs : 14 étages
      au-dessus du joueur, le sauvage est hors de l'écran). Sans ce cas, la mutation de la 0.10.19 (sol borné à
      l'étage 7) n'était plus attrapée depuis que la case d'air de son étage passe d'abord.
  - `tests/mp/world.lua` : une tour de 29 étages ; `getLightLevel` des cases.
  - `tests/mp/scenarios.lua` :
    - tt : la tour de 29 étages, le serveur suit jusqu'à l'étage 31 ;
    - sg, en huit cas, le siège gardé et la copie du serveur à jour à chaque fois :
      - le serveur figé six fois 9,5 s en plein vol : messages perdus, ou en attente, l'image du serveur avant ou
        après eux, lus dans l'ordre ou non (un message du milieu de la file d'abord) ;
      - un second gel de 1,5 s juste après la file ;
      - le serveur lent 30 s (une image toutes les 1,5 s) ;
      - deux images lentes de 700 ms ;
      - la file lue en plusieurs images, 4 commandes du mod par image, comme un serveur dédié : la copie à jour au plus
        0,5 s après la fin de la file du cavalier (0,1 s mesuré ; 1 s de plus sans `RATE_QUIET_MS`) ;
      - le réseau du cavalier coupé 1,5 s, serveur normal ;
      - des bonds forgés, de 60 cases après la file et de 350 cases sur un serveur lent, placés les premiers de
        l'image : refusés.
  - `tests/mp/net.lua` : `proc.dueMax` (commandes du mod lues par image) et `holdFrom`/`holdUntil` (réseau d'un
    joueur coupé, ses paquets arrivent ensuite ensemble, dans l'ordre). `dueMax` comptait d'abord tous les paquets :
    seul, le cas passait ; dans la série complète, les états de zombies du banc (un paquet par zombie toutes les
    200 ms, bien plus que le jeu : 805 sur 1181 dans la file) saturaient le serveur, et la file du cavalier ne se
    vidait jamais. En jeu, la lecture en plusieurs images visait les commandes du mod (17 messages de vol à la
    reprise).
  - L'autotest du banc multijoueur (`lua tests/sim_mp.lua --selftest`) était cassé depuis la 0.10.5 : le scénario d
    lisait des données du vrai mod (`DragonBloodline.Ride`, la marque `DBL_passenger`) que le mod de référence n'a
    pas, et les scénarios tc, pt et eau (radio, toit plat, lac) n'étaient pas marqués comme propres au vrai mod. Ces
    passages sont sautés pour le mod de référence : il passe tous les scénarios, et ses 20 mutations sont attrapées.
    Il fait maintenant partie de la série des bancs lancée avant chaque version.
  - `tests/mutations_04.py` : 32 mutations de la 0.10.21, toutes attrapées. Quatre tests passaient d'abord pour une
    mauvaise raison et ont été refaits :
    - une mutation attrapée par une erreur de syntaxe ;
    - un bond forgé jeté par le seau de jetons, pas par la règle visée (il est maintenant lu le premier de l'image) ;
    - un bond forgé de 200 cases sur un serveur lent, permis par la vraie règle (350 cases maintenant) ;
    - le réseau coupé, avec des paquets mélangés : le plus récent passait souvent le premier (dans l'ordre maintenant,
      comme dans le jeu).
    Le seuil de 400 ms n'a plus de mutation : depuis le rattrapage, 400 ms ou 1 s ne changent presque rien (2,1 cases
    d'écart 0,5 s après une image de 700 ms, au lieu de 1,9).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.129, avec les mods Knox et Deadhide. Films `chasse_130` à `chasse_157` dans
`Films/DragonBloodline/`.

- ❌ puis ✅ Solo, tour de 29 étages :
  - avant (`chasse_130`, `chasse_131`) : dragonnier passé dans la tour, puis assis dans le vide au-dessus de
    l'étage 31 ;
  - après (`chasse_133`, `chasse_134`) : par-dessus, plafond à 31 en selle ;
  - dragon posé sur le toit de l'étage 28 et descente de selle (`chasse_136`, `chasse_136b`) ;
  - sauvage passé par-dessus (`chasse_135`).
- ❌ puis ✅ Serveur dédié :
  - avant (`chasse_132`) : la copie du serveur figée dans la tour ;
  - après (`chasse_137`) : le serveur suit jusqu'à 30,81 ; un sauvage forcé à passer reste au-dessus des toits (79
    tics au-dessus d'un bâtiment, aucun dedans).
- ✅ Partie hébergée, par-dessus la tour du sud au nord (`chasse_138`) : jusqu'à 30,81, la copie du serveur suit.
- ❌ puis ✅ Partie hébergée, façade nord :
  - avant (`chasse_139`) : dragon noir puis invisible ;
  - après (`chasse_140`) : visible pendant toute la montée.
- ❌ puis ✅ Partie hébergée, vu par alice :
  - le dragon de l'hôte le long de la façade nord (`chasse_143`) : rien ne se voit autour d'alice, tout le quartier
    est fait de cases qu'elle n'a jamais vues (lumière 0 dans son jeu, 1,00 dans celui de l'hôte) ;
  - un sauvage figé au-dessus du socle de la tour, toute sa colonne jamais vue : avant (`chasse_144`), silhouette
    noire ;
    après (`chasse_145`, code du mod rechargé), éclairé et entier, alice au niveau 2, plus bas que le toit.
- ❌ puis ✅ Serveur figé ou lent en plein vol (boucle Lua sur le serveur), les deux cavaliers à toute vitesse :
  - partie hébergée, gel de 9,5 s, avant : les deux sièges gardés grâce au premier correctif (le silence compté
    depuis la reprise), mais la vraie position refusée (« jump of 131.0 tiles », 49 refus) et la copie du serveur
    restée en arrière ;
  - avec le « crédit », remplacé ensuite (`chasse_146` en partie hébergée, `chasse_147` en dédié) : sièges gardés,
    aucun refus dans ces deux films, mais le banc mélangeait la file et le crédit tombait trop tôt ;
  - serveur dédié, une image de 700 ms, avant (`chasse_151`) : 23 et 10 refus, copies du serveur figées au moins 4 s ;
  - serveur dédié, file lue en plusieurs images, avant (`chasse_152`) : 5 refus (« 26.4 from the stall point ») ;
  - serveur dédié chargé (les bancs tournaient à côté), avant (`chasse_153`) : images lentes de 0,5 à 1,3 s, puis 51 et
    46 bonds refusés de suite ; les deux cavaliers posés au sol au bout de 12 s (sains et saufs), dragons repartis ;
  - après, serveur dédié (`chasse_154`) : images lentes de 0,4 à 1,3 s, image de 700 ms, gel de 9,7 s : aucun bond
    refusé, aucun siège perdu ;
  - après, partie hébergée (`chasse_156`) : images de 0,7 à 1,5 s et gel de 9,7 s : de même ;
  - après, solo (`chasse_157`) : image de 700 ms et jeu figé 9,6 s en vol : siège gardé.
  
  Pendant un gel, le sol devient noir dans le jeu d'alice : le serveur figé n'envoie plus la carte. L'anti-triche
  « Speed » du jeu se déclenche pour alice à la reprise : c'est le jeu, comme pour tout joueur.
- ✅ Copie du serveur reculée de 25 cases pendant le vol (sonde sur le serveur, comme après une coupure du réseau), en
  dédié (`chasse_155`) et en partie hébergée (`chasse_156`) : « jump of 27.6 tiles (allowed 8.0): kept 8.0 tiles
  toward it », copie à moins de 2 cases du cavalier en 3 s, sièges gardés.
- ✅ Solo, sauvage au-dessus du socle (`chasse_148`) : éclairé, par la case d'air de son étage (lumière 0,50). Le
  secours par la case du joueur n'a pas servi dans ce cadre.
- ✅ Erreurs Lua du mod : 0 dans les trois modes. Les seules erreurs relevées venaient des sondes. Sur le serveur
  dédié, 8 traductions manquantes : un serveur dédié ne lit pas ces fichiers (le jeu).
- ⏳ Le dragon noir vu une fois dans `chasse_135` ne s'est pas reproduit (sans doute le défaut des cases jamais vues,
  corrigé ici).
- ⏳ Le secours par la case du joueur n'a pas été filmé en solo ni sur serveur dédié. C'est le même code dans le jeu
  de chaque joueur.

## 0.10.20 — 2026-12-22 « Le haut des tours »

Le tour 16 de la chasse aux bugs : deux défauts vus pendant les essais en jeu de la 0.10.19, et trois autres trouvés
en les corrigeant. Ils sont corrigés et essayés en jeu dans les trois modes. Rien ne change dans le monde ni dans une
partie en cours.

### Ce qui change pour les joueurs

- **Au-dessus d'une tour** (un toit plat plus haut que l'étage 7, comme le parking de Louisville, toit à l'étage 9) :
  - le sol du vol s'arrêtait à l'étage 7, et le toit comptait comme un obstacle. Le dragon ne s'y posait donc jamais,
    et on ne pouvait pas y descendre de selle (« Posez-vous d'abord ») ;
  - l'altitude permise se comptait aussi depuis l'étage 7. Au niveau 1 (3 étages), le dragon ne montait plus du tout
    au-dessus du toit.
  
  Maintenant, l'altitude se compte depuis le toit, le dragon s'y pose, et vous y descendez de selle. Le serveur
  compte de même.
- **Souffle sur le toit d'une tour** : le jet visait l'étage 7, deux étages sous le toit, dans la tour, ses lumières
  aussi. Il vise maintenant le toit.
- **Ligne de l'AEBS** (passage d'un sauvage) : avec le jeu 42.23, elle disait toujours « secteur du centre ». Ce jeu
  donne comme bornes de la carte tout le monde possible (-250 à 250 cellules), et chaque passage tombait au milieu.
  Elle dit maintenant le vrai côté de la carte : « secteur du nord » pour un passage au-dessus de Louisville.
- **Monter dès l'arrivée du dragon appelé** : sa copie chez le joueur pouvait garder 0,03 étage de retard sur sa pose.
  Monté à ce moment-là, il ne comptait pas comme posé, et la descente de selle était refusée tant qu'on n'appuyait pas
  sur la touche pour descendre. Il est maintenant remis à hauteur de selle à la montée.

### Technique

- `DBL_Ride.lua` :
  - `Ride.update` : le sol du vol est `DBL.floorZ(…, true)` (jusqu'à l'étage 31), et le plafond se compte depuis lui ;
  - `Ride.breathe` vise `DBL.floorZ(…, true)` ;
  - `Ride.begin` remet le dragon à hauteur de selle s'il est à moins de 0,25 étage au-dessus.
- `DBL_Server.lua` : `groundAt` (vol, descente de selle) cherche jusqu'en haut avec la carte. Sans la carte, le sol
  annoncé pour le vol reste borné à l'étage 7.
- `DBL_Fire.lua` : les lumières du jet sont à `DBL.floorZ(…, true)`.
- `DBL_Radio.lua` : `Radio.mapBounds` prend les cellules qui ont des données (`IsoMetaGrid.getCellData` ; 4 065
  cellules de 0,0 à 77,62 pour « Muldraugh, KY »), les cherche une fois et les garde (`Radio.bounds`). Sans grille ni
  cellule de données : `getCellMinX`… comme avant, sans les garder.
- `DBL_RadioServer.lua` : `RS.findBounds` au démarrage (`OnServerStarted`, et `OnGameStart` en solo) ; 63 ms sur un
  serveur dédié, 154 ms en solo. Pas pendant `OnLoadRadioScripts` : la grille n'y avait pas encore toutes ses cellules
  (bornes jusqu'à la cellule 55 au lieu de 62, vu sur un serveur dédié), et ces bornes fausses auraient été gardées.
- Bancs :
  - `tests/sim_dbl.lua` :
    - au-dessus de la tour du banc (toit à l'étage 9) : plafond à 9 + le palier + la selle ; dragon posé sur le toit,
      descente de selle à l'étage 9 ; montée avec 0,03 étage de retard ; souffle visé à l'étage 9, lumières à
      l'étage 9 ; rien ne change au-dessus d'une rue ou d'un toit en pente ;
    - AEBS : grille de -30 à 30 cellules, données de 0 à 9 : bornes 0 à 3000, balayage une seule fois, « North
      sector » ; rien de gardé pendant le chargement des scripts radio, bornes cherchées au début d'une partie
      solo ; sans cellule de données, `getCellMinX`… sans les garder.
  - `tests/mp/world.lua` : une tour à toit plat à l'étage 9. `tests/mp/pz_stubs.lua` : la grille de cellules
    (`getMinX`… à -10 et 10, données de 0 à 3) et `getCellMinX`…, `getCellSizeInSquares`.
  - `tests/mp/scenarios.lua`, nouveau scénario tc :
    - bornes du serveur gardées au démarrage ;
    - au-dessus de la tour, sol du serveur à 9 ;
    - plafond du palier 1 gardé par le serveur ; 3 étages de trop rabattus au plafond ;
    - à côté de la tour, il redescend.
  - `tests/mutations_04.py` : 21 mutations de la 0.10.20.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.128, avec les mods Knox et Deadhide. Films `chasse_123` à `chasse_129` dans
`Films/DragonBloodline/`.

- ✅ Solo, bornes : 0,0 à 19968,16128 (154 ms) ; Muldraugh « centre », 13000,1500 « nord ». Un sauvage passé en
  6437,7499 : « ouest » au journal.
- ✅ Solo, parking de Louisville, palier 1 (`chasse_123`, `chasse_129`) : montée de 11,00 à 12,85 (9 + 3 + la selle) ;
  avant, le plafond était 10,85. Dragon posé sur le toit à 9,81, descente de selle, cavalier à l'étage 9.
- ✅ Solo, souffle sur le toit (`chasse_124`) : « visé 12627,4,1972,5 étage 9 », flammes sur le toit.
- ✅ Serveur dédié, bornes au démarrage : « map bounds 0,0 -> 19968,16128 (kept, 63 ms) ». Avant, pendant le
  chargement des scripts radio, elles allaient jusqu'à 14336 : grille incomplète.
- ✅ Dédié, AEBS (`chasse_125`, bob sur 96,2 MHz) : « Contact aérien de grande taille, secteur du nord. Non
  mécanique. Aucun transpondeur. » au-dessus de bob.
- ✅ Dédié, alice au palier 1 sur le toit (`chasse_126`, `chasse_127`) : montée à 12,81, et le serveur garde 12,81
  (aucune ligne « ridealt ») ; dragon posé à 9,81 ; « dismount by alice from dragon #3 accepted » ; alice à
  l'étage 9.
- ✅ Partie hébergée, alice (`chasse_128`, `chasse_128b`) : bornes gardées dès le démarrage ; montée sur le dragon
  tout juste arrivé, déjà posé (9,98, selle 0,98) ; montée à 12,98, et le serveur garde 12,98 ; descente de selle sur
  le toit.
- ✅ Erreurs Lua du mod : 0 dans les trois modes. Les seules erreurs relevées venaient des sondes.
- ⏳ Un serveur sans les cases sous un cavalier au-dessus d'une tour. Il compte alors depuis l'étage 7.

## 0.10.19 — 2026-12-22 « Ce qui se voit »

Le tour 15 de la chasse aux bugs : une relecture des fichiers pas encore relus (dessin du dragon, robes, moodles, radio
du Creux, cassette, options). Les défauts trouvés sont corrigés et essayés en jeu ou sur les bancs hors jeu. Rien ne
change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Option « Robes » décochée** : tous les dragons sont alors montrés en Rouille des collines. Mais l'écaille de mue
  donnée à la caresse, celle d'un reposoir de sauvage et celles de la cueillette suivaient encore la robe tirée au
  sort (Noir de gouffre, Gris d'orage). Elles sont maintenant de la Rouille, comme le dragon montré. Pour les autres
  mods, `API.dragonOf` et le signal « après un souffle » donnent aussi la robe montrée.
- **Ombre et lumière au-dessus d'une tour** : au-dessus d'un toit plus haut que l'étage 7 (le parking de Louisville,
  toit à l'étage 9), l'ombre du dragon tombait à l'étage 7, deux étages plus bas à l'écran, et le dragon était éclairé
  par une case de l'étage 7. L'ombre est maintenant sur le toit, et la lumière celle du toit.
- **Earl, le jour 3** : l'appel des familles commence ce jour-là par « Je vais lire les noms. » ; Earl disait « Comme
  hier. Les noms. » dès 6 h, puis une heure sur deux. Le jour 3 dit maintenant toujours la première, les jours 4 à 6
  la seconde.
- **Ligne de l'AEBS** (passage d'un sauvage) : elle est dite juste après l'intro du bulletin, et non à la fin. Le jeu
  remplace le bulletin à chaque heure de jeu (37,5 s avec des journées de 15 min) et le sien fait 7 à 9 lignes de 1,5
  à 5 s : en dernier, la ligne pouvait être coupée, alors que le passage était noté dit.
- **Fenêtre Littérature** : l'onglet de la cassette « Films de famille 1958-1966 » montrait le nom de sa clé
  (`IGUI_LiteratureUI_RecordedMedia_DBL-VHS`). Il dit maintenant « VHS du Creux », dans les 9 langues du mod.
- **Option « Objets de l'histoire »** : son infobulle nomme aussi le Sifflet du Creux et la cassette.
- **Moodles du dragon** : leur cadre couvrait 32 px de la colonne des moodles du personnage (marge de droite de 44 px
  au lieu de 12). Et la fiche du dragon n'est plus refaite à chaque image, mais toutes les 250 ms au plus (0,0105 ms
  par image au lieu de 0,12 ms, mesurés en jeu). L'étiquette au-dessus du cavalier suit la même règle.

### Technique

- `DBL_Render.lua` : `lightSquare` et l'ombre de `Render.drawWorld` : `DBL.floorZ(…, true)` (jusqu'à l'étage 31).
- `DBL_Server.lua` : `Robes.of(d)` au lieu de `d.robe` pour l'écaille de mue (`H.pet`), l'écaille du reposoir
  (`Server.leaveTrace`), `API.dragonOf` et les signaux « après un souffle » (`H.breath`, `toolBreath`).
- `DBL_Forage.lua` : `Forage.robes()`, les robes des écailles de cueillette : `Forage.ROBES` si `DBL.Robes.on()`,
  sinon la Rouille seule ; `Forage.defs()` l'utilise.
- `DBL_Moodles.lua` : `M.PAD_RIGHT` 12 (44 avant) ; `M.CACHE_MS = 250` : `E:current()` garde `Dragon.sheetData`
  (par dragon) ; joueur, métier, mort et montée sont relus à chaque image.
- `DBL_Ride.lua` : `Ride.drawLabel` garde l'étiquette (`Ride.labelCache`) 250 ms (`LABEL_MS`), par dragon.
- `DBL_Radio.lua` : `Radio.bulletin`, partie `names` : la première émission le jour 3, la seconde ensuite.
- `DBL_RadioServer.lua` : `RS.aebsLine` insère la ligne à l'index 1 de `bc:getLines()` (la liste du bulletin, un
  `java.util.ArrayList`, vérifiée en jeu) ; sans elle, à la fin comme avant.
- Traductions : `IGUI_LiteratureUI_RecordedMedia_DBL-VHS` (`IG_UI.json`, 9 langues) ; infobulle de `LoreLoot`
  (`Sandbox.json`, 9 langues) ; commentaire de `sandbox-options.txt`.
- Bancs :
  - `tests/sim_dbl.lua` :
    - robes décochées : écaille de mue, écaille du reposoir, cueillette (Rouille seule), `API.dragonOf`, signaux
      d'un souffle et de `API.useBreath` ; robes cochées pour les essais d'une robe tirée ;
    - au-dessus d'une tour à l'étage 9 : case de lumière à l'étage 9, ombre à moins de 48 px du toit à l'écran ;
    - moodles : cadre hors de la colonne du jeu ; fiche refaite une fois en 5 images, 4 à 10 fois par seconde ;
    - Earl : jour 3, toujours la première émission ; jours 4 à 6, la seconde ;
    - AEBS : la ligne après l'intro ; sans `getLines`, à la fin avec son grésillement ;
    - mue : toutes les écailles comptées pour « deux dans la journée » et « option décochée » (robes décochées, une
      mue de trop donnerait une Rouille, pas une Grise : la mutation 393 n'était plus attrapée).
  - `tests/sim_lore.lua` : la clé de l'onglet des cassettes dans les 9 langues.
  - `tests/mp/scenarios.lua`, scénario v : écaille de mue d'un dragon tiré Noir de gouffre : Noir avec les robes,
    Rouille sans elles ; reposoir avec les robes.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.127, avec les mods Knox et Deadhide. Films `chasse_117` à `chasse_122` dans
`Films/DragonBloodline/`.

- ✅ Solo, parking de Louisville (`chasse_117`) : dragon à l'étage 11,6, toit à l'étage 9 : ombre sur le toit
  (sol 9 au lieu de 7, 192 px plus haut à l'écran en zoom 2).
- ✅ Solo, robes décochées (`chasse_118`, `chasse_118b`) : dragon tiré Noir de gouffre, montré Rouille ;
  `API.dragonOf` : R ; caresse : « Une écaille de mue tombe », « Écaille de mue (Rouille des collines) » dans
  l'inventaire, aucune Noir.
- ✅ Solo, Earl (`chasse_119`) : jour 3 à 6 h, au talkie-walkie sur 27,2 MHz (« Fréquence des familles ») : « Ici
  Earl. Je vais lire les noms. »
- ✅ Serveur dédié, Earl (`chasse_120`, bob) : jour 3 à 6 h, même début ; « Earl on air (names, day 3, 6 h) ».
- ✅ Dédié, AEBS (`chasse_121`, bob sur 96,2 MHz) : bulletin de l'heure suivante, la ligne du mod juste après l'intro
  (vrai `WeatherChannel.FillBroadcast` lu sur le serveur : ligne 2 sur 9 à 11).
- ✅ Partie hébergée, robes décochées (`chasse_122`, alice, invitée) : son dragon (Noir de gouffre) montré Rouille,
  écaille Rouille dans la copie du serveur et dans son jeu ; AEBS et Earl : comme sur le dédié.
- ✅ Fenêtre Littérature : « VHS du Creux » en solo, chez bob et alice (dédié), chez l'hôte et alice (hébergée).
- ✅ Dédié, option « Radio du Creux » décochée dans le fichier du serveur : « option off: no families' frequency » ;
  la ligne de l'AEBS relit l'option à chaque bulletin.
- ✅ Solo, coût : `E:current()` des moodles 0,0105 ms par appel (0,12 ms avant) ; `Dragon.sheetData` 0,116 ms.
- Aucune erreur Lua du mod dans les trois modes.
- Pas vu en jeu ⏳ : une partie solo rechargée avec l'option « Radio du Creux » décochée (le banc ne reprend pas une
  partie solo) ; le cadre des moodles sous la souris (le banc ne bouge pas la souris).

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 521 sur 521 (`tests/mutations_04.py`, dont 16 pour la 0.10.19 ; la version mise à jour ; la 393, plus
attrapée après le changement de l'essai de la mue, l'est de nouveau, et les 10 mutations de la mue ont été rejouées).

## 0.10.18 — 2026-12-22 « Du haut des tours »

Le tour 14 de la chasse aux bugs : une relecture de la 0.10.17. Les défauts trouvés touchent les toits des tours
(au-dessus de l'étage 7), la montée sur un dragon pendant une marche vers la rive et les demandes faites au serveur au
milieu d'un grand fleuve. Ils sont corrigés et essayés en jeu ou sur les bancs hors jeu. Rien ne change dans le monde
ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Saut en parachute au-dessus d'une tour** (avec Knox Parachute) : la hauteur du saut était comptée depuis l'étage 7
  au plus. Au-dessus du toit plat d'une tour de Louisville (toit à l'étage 9), un dragon à 1,98 étage du toit en
  comptait 3,98 : le saut était permis. Or Knox Parachute ne s'ouvre seul qu'à 2 étages de vide, et le cavalier
  tombait sur le toit. Le saut est maintenant compté depuis le toit, dans le jeu du joueur comme sur le serveur
  (« Trop bas pour sauter : monte encore »), et au-dessus d'un toit en pente, depuis son faîte.
- **Sur le toit d'une tour** : un personnage reposé par le mod au-dessus d'un toit plus haut que l'étage 7 (retour
  dans la partie après une coupure, dragon disparu en vol, selle reprise par le serveur) l'était à l'étage 7, dans la
  tour. Il l'est maintenant sur le toit. De même :
  - pour un passager posé sans place dégagée au sol ;
  - pour un dragon qui s'y pose avec son passager (il se posait un étage au-dessus du toit) ;
  - pour le tombeau d'un dragon mort au-dessus du toit (noté dans la tour, à l'étage 7).
- **Monter sur son dragon** (en selle ou en passager) arrête une marche vers la rive en cours et retire sa marque, et
  l'endroit sec repart du lieu de la montée. Avant, la marche et sa marque restaient, et l'endroit sec d'un vol
  d'avant, peut-être à des kilomètres, pouvait guider une marche plus tard au milieu d'un fleuve.
- **Moins de travail pour le serveur** (multijoueur) : au milieu d'un grand fleuve, sans rive en vue, la marche vers
  la rive redemandait la rive au serveur toutes les 3 s, toute la marche durant. Or chaque demande lui coûte une
  recherche sur 100 cases (71 ms mesurés sur le serveur dédié, au milieu de l'Ohio). Elle ne la redemande plus que
  toutes les 30 cases parcourues, et seulement si le jeu du joueur ne voit toujours pas de rive. La recherche d'une
  case sèche est aussi plus rapide sur l'eau (au milieu de l'Ohio, en solo : 9 ms au lieu de 13,5 ms à 45 cases).
- Une réponse du serveur (la rive) arrivée quand le personnage est assis dans un véhicule (le bateau d'un autre mod)
  est ignorée, comme la marche elle-même.

### Technique

- `DBL_Core.lua` : `DBL.jumpGround(x, y, z)`, le sol d'un saut : `DBL.floorZ(x, y, z, true)` (jusqu'à l'étage 31) ;
  au-dessus d'un toit en pente (un étage occupé entre ce sol et z, `DBL.occupiedTop`), l'étage au-dessus de lui.
- `DBL_Ride.lua` :
  - `Ride.jumpBlock`, `Ride.jump` (sol annoncé `g`) et le journal du saut : `DBL.jumpGround`.
  - `Ride.forcedOff`, `Ride.abort`, `Ride.rejoinStep` : `DBL.floorZ(…, true)`.
  - `freshMount` (dans `Ride.begin` et `Ride.boardBegin`) : `Ride.ashore` et `DBL_ashore` retirés (la marque part au
    serveur avec la montée) ; `Ride.lastDry` = la case sèche la plus proche à 45 cases (`Sim.nearestDry`), sinon rien ;
    `Ride.dryNoteAt` remis à zéro.
  - Marche `far` : `Ride.ashore.ax`, `ay`, où le serveur a été demandé en dernier. `Ride.ashoreStep` le redemande
    (`Ride.askShore`, qui rend maintenant vrai s'il a envoyé) quand le jeu ne voit pas de rive et qu'il est à 30 cases
    au moins de là (`FAR_ASK_TILES`), et toujours au plus une fois toutes les 3 s (`SHORE_ASK_MS`).
  - `Ride.onShore` : rien dans un véhicule.
- `DBL_Server.lua` :
  - `groundAt(x, y, z, claimed, jump)` : pour un saut (`H.jump`), `DBL.jumpGround` ; quand le serveur n'a pas la case,
    le sol annoncé, qu'il croit, est borné à l'étage 31 (`DBL.TOP_LEVEL`) au lieu de 7.
  - `Server.noteGrave` : `DBL.floorZ(…, true)`.
- `DBL_Sim.lua` :
  - `Sim.passengerGround` et `Sim.landWithPassenger` : `DBL.floorZ(…, true)`.
  - `dryOutdoor` regarde d'abord `isFree(false)`, faux sur l'eau : une case d'eau coûte deux appels au jeu au lieu de
    cinq.
- Bancs :
  - `tests/sim_dbl.lua` :
    - tour à l'étage 9 : retour dans la partie, dragon disparu, selle reprise ; passager sans case dégagée au sol,
      dragon posé avec son passager ; tombeau ;
    - saut au-dessus de cette tour : à 2,2 étages du toit, refusé dans le jeu et sur le serveur (aussi sur un serveur
      sans la case, avec un sol annoncé à 9) ; à 3,5 étages, permis ;
    - toit en pente du bâtiment du banc : saut compté depuis l'étage 3 ;
    - montée : marque, marche et endroit sec d'un vol d'avant effacés ;
    - réponse « shore » dans un véhicule : ignorée ;
    - retour au nid à pile ou face : 40 tirages, bornes 8 à 32 (20 tirages bornés de 4 à 16 échouaient une fois sur
      400 : vu le 2026-12-22).
  - `tests/sim_mp.lua` :
    - scénario d : montée en passager avec une vieille marque et un endroit sec lointain, effacés dans le jeu et dans
      la copie du serveur ;
    - scénario eau, grand lac : le jeu ne voit qu'à 5 cases, le serveur aussi pendant 8 s, puis à 100 cases ; deux
      demandes au moins, 4,4 s au moins entre deux, la réponse du serveur suivie.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.126, avec les mods Knox et Deadhide. Films `chasse_112` à `chasse_116` dans
`Films/DragonBloodline/`.

- ✅ Solo, tour de Louisville (`chasse_112`) : en selle au-dessus du toit à l'étage 9, à z 10,98 (la 0.10.17 comptait
  depuis l'étage 7) : « Trop bas pour sauter : monte encore » ; à z 12,6 (option Progression désactivée : plafond plus
  haut), saut permis ; avec Knox Parachute, « Atterrissage réussi » sur le toit à l'étage 9 ; guet fini, pas de marque.
- ✅ Solo, montée (`chasse_113`) : une vieille marque de marche et un endroit sec à des kilomètres, posés avant la
  montée : effacés ; l'endroit sec repart du lieu de la montée.
- ✅ Serveur dédié, milieu de l'Ohio (`chasse_114`, bob) : saut à l'étage 4 au-dessus de 11506,6473 ; le serveur est
  demandé quatre fois en 13,6 s, toutes les 4,5 s (30 cases, trois bonds) ; ses réponses (rives à 92 et 69 cases),
  plus loin que l'endroit sec survolé, sont laissées comme prévu ; à terre en 11505,6603 ; aucune ligne d'anti-triche.
  Coût d'une demande pour le serveur : 71,2 ms (seuls 57 % des cases à 100 cases chargées).
- ✅ Dédié, montée (`chasse_115`) : la vieille marque de bob dans la copie du serveur est effacée à la montée ; alice
  monte en passagère : sa marque est effacée dans son jeu et sur le serveur.
- ✅ Partie hébergée (`chasse_116`) : admin (l'hôte) puis alice (passagère) montent avec une vieille marque dans leur
  jeu et dans la copie du serveur : effacées des deux côtés ; l'endroit sec repart du lieu de la montée.
- ✅ Solo, coût au milieu de l'Ohio : `Sim.nearestDry` à 45 cases, 9 ms (13,5 ms avant) ; à 100 cases, 35 à 39 ms (40
  ms avant).
- Aucune erreur Lua dans les trois modes.
- Pas vu en jeu ⏳ (hors jeu seulement) : retour dans la partie, dragon disparu, selle reprise, passager et tombeau
  au-dessus d'une tour ; serveur sans la case sous un saut ; toit en pente ; réponse « shore » dans un véhicule.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 505 sur 505 (`tests/mutations_04.py`, dont 21 pour la 0.10.18 ; 4 cibles mises à jour, puis rejouées).

## 0.10.17 — 2026-12-22 « Pas dans le fleuve »

Le tour 13 de la chasse aux bugs : un saut en parachute au-dessus de l'Ohio, puis une relecture de cette correction.
Un défaut vu en jeu et trois trouvés à la relecture, corrigés et essayés en jeu. Rien ne change dans le monde ni dans
une partie en cours.

### Ce qui change pour les joueurs

- **Saut en parachute au-dessus de l'eau** (avec Knox Parachute) : la voile ne cherche la terre qu'à 8 cases ; au
  milieu d'un fleuve ou d'un lac, le personnage se posait sur l'eau et n'en bougeait plus (un personnage sur l'eau ne
  peut pas faire un pas). Une fois posé, il est mené à la rive la plus proche, par bonds de 10 cases toutes les 1,5 s,
  comme après une descente de selle sur l'eau. De même s'il quitte la partie (ou si la partie solo est sauvegardée)
  pendant la descente : il est mené à la rive à son retour.
- **Au milieu d'un grand fleuve** (relecture) : l'Ohio fait près de 300 cases de large au nord de West Point ; au
  milieu, la rive est à près de 150 cases, plus loin que ce que voient le jeu du joueur (45) et le serveur (100). Un
  personnage posé là (saut, dragon perdu, coupé en vol, partie rechargée) restait sur l'eau, depuis la 0.10.16 pour
  les autres cas. Il part maintenant, par les mêmes bonds, vers le dernier endroit sec survolé, et vers une rive dès
  qu'il en voit une.
- **Pause pendant la descente** (solo, relecture) : une pause de plus d'une minute finissait le guet de l'atterrissage
  (le jeu ne compte pas le temps de la pause) ; le personnage se posait alors sur l'eau, bloqué. Le guet, et le retour
  dans la partie, ne comptent plus le temps de la pause.
- **Toit d'une tour** (relecture) : posé en parachute sur un toit au-dessus de l'étage 7, le personnage était vu « en
  l'air » ; coupé dans la minute, il revenait reposé dans la tour. Le toit compte maintenant comme le sol.
- Un personnage assis dans un véhicule (le bateau d'un autre mod) n'est plus tiré hors de lui vers la rive.

### Technique

- `DBL_Ride.lua` :
  - `Ride.finishJump` pose la marque `DBL_ashore` (partie au serveur avec les autres marques, par `release`) et guette
    l'atterrissage (`Ride.jumpWatch`, 160 s au plus, `JUMP_WATCH_MS`). `Ride.jumpStep` (à chaque image) : posé depuis
    1 s (`JUMP_SETTLE_MS`), sur l'eau à l'étage 0, `setDown` ; sans rive ni endroit sec où aller, nouvel essai toutes
    les 2 s (`JUMP_RETRY_MS`) ; ailleurs, la marque est retirée ; mené à la rive, remonté, mort, dans un véhicule ou
    guet trop long : fin du guet (sur l'eau, la marque reste). Journal : `landed by parachute on water at …`.
  - Horloge des guets `Ride.now` (`tickClock`, au début de `onTick`) : avance avec les images, 250 ms au plus par image
    (`TICK_GAP_MS`), rien quand `isGamePaused()`. Le guet du saut et la fenêtre du retour (`Ride.rejoinUntil`,
    `Ride.rejoinTryAt`) la suivent ; les bonds vers la rive gardent l'horloge du système (l'anti-triche compte celle-là).
  - `Ride.noteDry` (en selle, cavalier ou passager, toutes les 0,5 s) : `Ride.lastDry`, une case sèche à 2 cases sous
    lui ; au-dessus de l'eau, gardée dans `DBL_dryX`, `DBL_dryY` et envoyée au serveur (`keepFlags` : `dx`, `dy`), une
    fois par traversée (à plus de 30 cases de la dernière envoyée). Aussi au saut. `Ride.resume` l'oublie.
  - `setDown` sans rive à 45 cases : marche `far` vers cet endroit (celui du jeu, sinon celui des données du
    personnage, revenues du serveur) ; `Ride.ashoreStep` cherche une rive après chaque bond (`Sim.offWater`) et la
    prend si elle est plus près ; `Ride.onShore` (réponse du serveur) remplace une marche `far` plus longue.
  - `Ride.ashoreStep`, `Ride.jumpStep`, `Ride.rejoinStep` : rien pour un personnage dans un véhicule.
- `DBL_Core.lua` : `DBL.floorZ(x, y, z, high)` cherche jusqu'à l'étage 31 (`DBL.TOP_LEVEL`) quand `high` ; le guet du
  saut s'en sert.
- `DBL_Server.lua` : `H.flags` garde `dx`, `dy` (deux nombres, sinon ignorés) dans la copie du serveur ; un message
  sans eux ne les efface pas.
- Bancs :
  - `tests/sim_dbl.lua` :
    - saut par `Ride.jump` au-dessus du lac, Knox Parachute simulé ; pas déplacé sous la voile, mené à la rive une fois
      posé ; posé sur la terre ferme : pas déplacé, marque retirée ;
    - grand lac de 120 cases : endroit sec noté et gardé ; pause de 375 s pendant la descente (sans images, puis images
      en pause), guet gardé ; mené à la rive par bonds ;
    - endroit sec au coin du lac : la rive vue en chemin est prise ;
    - sans endroit sec connu : nouvel essai, puis mené ; guet fini sur l'eau : marque gardée ;
    - toit d'une tour à l'étage 9 ;
    - véhicule.
  - Scénario eau de `tests/sim_mp.lua` :
    - cas 11 : marque envoyée au serveur dès le saut ; posé sur le lac puis mené à la rive ; coupé pendant la descente,
      revenu avec la copie du serveur : mené à la rive ;
    - cas 12 : endroit sec envoyé une fois en 6 s au-dessus du grand lac ; revenu au milieu sans rive vue par le
      serveur (`SHORE_FAR` ramené à 50) : mené à la rive, bonds de 10 cases à 1,5 s au moins ; endroit sec au coin :
      la rive du serveur est suivie.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.124, avec les mods Knox et Deadhide. Films `chasse_101` à `chasse_111` dans
`Films/DragonBloodline/`. Lieu : l'Ohio au nord de West Point.

- ❌ Témoin sur la 0.10.16, solo (`chasse_101`) : saut à 3,85 étages au-dessus du fleuve (11506,6569, à 40 cases de la
  rive) ; la voile s'ouvre, le personnage se pose sur l'eau (11506,6567) ; la marche du jeu vers la rive ne part pas.
- Près de la rive (40 cases) :
  - ✅ Solo (`chasse_102`) : posé sur l'eau, mené à la rive (11474,6602) par bonds de 10 cases, marque retirée.
  - ✅ Serveur dédié (`chasse_103`, bob) : saut à 6 étages, posé sur l'eau, mené à la rive (45 cases) ; aucune ligne
    d'anti-triche ; marque retirée de la copie du serveur.
  - ✅ Dédié, coupé pendant la descente (`chasse_104`, `chasse_105`) : la copie du serveur garde la marque (bob à
    l'étage 3 au-dessus de l'eau) ; revenu sur l'eau, mené à la rive.
  - ✅ Partie hébergée (`chasse_106`, alice invitée) : posée sur l'eau, menée à la rive, marque retirée chez l'hôte.
- Au milieu du fleuve (vers 11506,6450 : rive à près de 150 cases) :
  - ✅ Solo (`chasse_107`) : saut, puis pause de 73 s pendant la descente (1 `OnTick`, 8 729 `OnTickEvenPaused`,
    horloge du mod arrêtée) ; guet toujours en cours après la pause ; mené à terre sur 152 cases, la rive prise dès
    qu'elle est en vue (11505,6603).
  - ✅ Dédié (`chasse_108`) : saut à l'étage 6 ; le serveur ne voit pas de rive (« no dry ground within 100 tiles ») ;
    mené vers l'endroit sec survolé, puis la rive (11505,6603) ; aucune ligne d'anti-triche.
  - ✅ Dédié, coupé en plein vol au-dessus du milieu (`chasse_109`, `chasse_110`) : la copie du serveur garde bob en
    selle et l'endroit sec ; revenu (son jeu neuf n'a rien noté), il est mené vers l'endroit de la copie du serveur,
    puis la rive ; aucune ligne d'anti-triche.
  - ✅ Partie hébergée (`chasse_111`, alice) : saut à l'étage 6, menée à terre (11503,6603), endroit sec gardé chez
    l'hôte, marque retirée.
- Aucune erreur Lua dans les trois modes.
- Pas vu en jeu ⏳ : partie solo sauvegardée pendant la descente ; toit d'une tour au-dessus de l'étage 7 ; véhicule
  (hors jeu seulement).

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 484 sur 484 (`tests/mutations_04.py`, dont 27 pour la 0.10.17 ; 10 cibles mises à jour, puis rejouées).

## 0.10.16 — 2026-12-21 « Pas sur l'eau »

Le tour 12 de la chasse aux bugs : un Dragonnier coupé en plein vol au-dessus de l'Ohio, avec une passagère. Trois
défauts corrigés, tous vus en jeu, puis une relecture du correctif (huit défauts de plus, dans le correctif
lui-même ou à côté). Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Passager au-dessus de l'eau** : quand le Dragonnier quitte la partie, meurt ou saute en vol au-dessus d'un fleuve
  ou d'un lac, le dragon se posait sur l'eau et y libérait son passager. Or un personnage posé sur l'eau ne peut plus
  faire un pas : la passagère restait au milieu de l'Ohio, à 47 cases de la rive, et le dragon rentrait au nid. Il va
  maintenant se poser sur la rive la plus proche (45 cases au plus), à 12 cases/s au plus : à la vitesse d'un appel
  (18 cases/s), l'anti-triche de vitesse du serveur notait le passager porté.
- **Descendre d'un dragon posé sur l'eau** (et dragon perdu de vue, selle reprise par le serveur) : le personnage
  restait sur l'eau. Il est maintenant posé à côté du dragon, puis mené à la rive par bonds de 10 cases toutes les
  1,5 s (un seul bond de plus de 20 cases ferait réagir l'anti-triche d'un serveur).
- **Retour dans la partie au-dessus de l'eau** : un Dragonnier coupé en vol au-dessus d'un fleuve revenait à l'étage 0,
  sur l'eau, bloqué : seul un personnage revenu en l'air était reposé. Il est mené à la rive, comme un personnage coupé
  (ou une partie solo sauvegardée) pendant qu'il y était mené.

Après la relecture :

- **Coupé pendant qu'il est mené à la rive** (multijoueur) : la marque n'était écrite que dans le jeu du joueur ; à son
  retour, le serveur lui rendait sa propre copie du personnage, sans elle, et il restait sur l'eau. Elle est maintenant
  aussi dans la copie du serveur.
- **Rive loin** (milieu d'un grand lac, de l'Ohio en aval) : le jeu d'un joueur ne voit qu'environ 46 cases autour de
  lui, et ne cherchait la rive qu'à 45 cases. Au-delà, il la demande au serveur, qui la cherche à 100 cases ; le dragon
  qui porte un passager la cherche aussi à 100 cases.
- **Lâché à quelques cases de la rive après un vol rapide** : le personnage était posé sur la rive dans la même seconde
  que le vol (jusqu'à 15 cases/s, plus le saut) : de quoi faire réagir l'anti-triche. Le premier bond attend 1,5 s.
- **Déplacé pendant la marche vers la rive** (un administrateur, un autre mod) : le personnage était ramené de force
  vers la rive d'avant. La marche s'arrête dès qu'il est déplacé, ou dès qu'il touche le sec.
- **Mort ou nouveau personnage** pendant la marche : le nouveau personnage pouvait être tiré vers la rive du précédent.
- **Dragon resté posé sur l'eau** : son Dragonnier, mené à la rive, ne pouvait plus l'appeler (« déjà posé », refusé à
  moins de 60 cases). L'appel est accepté, et le dragon vient sur la rive.
- **Descendre quand le dragon a disparu** (perdu de vue) : le personnage était lâché sur place, au-dessus de l'eau
  compris ; il est posé comme pour un dragon disparu en vol (au sol, ou mené à la rive).
- Un personnage sur un pont, ou sur un toit au-dessus de l'eau, n'est pas tiré vers la rive.
- L'aide du Dragonnier (une fois par personnage, 4 s après l'arrivée) partait au serveur par un message à part, sans
  la marque de la marche vers la rive : elle l'effaçait de la copie du serveur. Elle part avec les autres marques.

### Technique

- `DBL_Sim.lua` : `Sim.SHORE_RADIUS` (45), `Sim.isWater`, `Sim.nearestDry` (anneaux de cases autour du point : dehors,
  hors bâtiment, sol plein, libre, pas d'eau ; la plus proche du premier anneau qui en a une), `Sim.offWater`.
  `Sim.landWithPassenger` cherche la rive au-dessus de l'eau (journal `dragon #… lands with its passenger off the
  water, at x,y (n tiles)`) ; état « landing » : `PASSENGER_SPEED` (12 cases/s) quand le dragon porte un passager
  (`d.soft`).
- `DBL_Ride.lua` : `setDown` (pose le personnage, ou le mène à la rive), `Ride.ashore` et `Ride.ashoreStep`
  (`SHORE_STEP` = 10 cases, `SHORE_MS` = 1,5 s), marque `DBL_ashore` dans les données du personnage tant qu'il y est
  mené. `placeBeside` (dragon posé sur l'eau, rien de sec à côté), `Ride.forcedOff`, `Ride.abort`, `Ride.dropPassenger`
  et `Ride.rejoinStep` passent par `setDown`. `Ride.rejoinStep` : un personnage revenu à son sol sur l'eau est mené à la
  rive (nouvel essai toutes les 0,5 s pendant 10 s si la rive n'est pas encore chargée, `REJOIN_TRY_MS`) ;
  `Ride.resume` reprend une marche notée, solo compris (`Ride.rejoinStep` tourne aussi en solo).
- Relecture : `DBL_ashore` part au serveur avec les autres marques (`flags`, champ `a`), et la copie du serveur la
  garde (`setFlags`). Les `flags` portent la session du jeu et un numéro (`s`, `q`) : deux messages envoyés dans la même
  image (descente, puis marche vers la rive) arrivent dans n'importe quel ordre, le serveur ne garde que le dernier.
  `Sim.SHORE_FAR` (100) : rive cherchée par le serveur (`Sim.landWithPassenger`, et nouvelle commande `shore` : un jeu
  qui n'a rien trouvé à 45 cases la demande, au plus toutes les 3 s ; le serveur répond avec la rive, toutes les 2 s au
  plus par joueur, depuis la position de sa copie du personnage ; `Ride.onShore` la suit si le joueur est toujours sur
  l'eau, à 102 cases au plus). `leadAshore` : premier bond 1,5 s après le vol, sauf pour un personnage déjà immobile
  (`still` : descente d'un dragon posé, retour dans la partie). `Ride.ashoreStep` s'arrête si le personnage a bougé de
  plus de 2 cases depuis le dernier bond, ou dès qu'un bond le pose au sec. `Ride.resume` et la mort effacent la marche
  en cours ; seule la marque du personnage la reprend. `Sim.call` accepte un dragon posé sur l'eau à moins de 60 cases.
  `setDown` et `Ride.rejoinStep` ne mènent à la rive que depuis l'étage 0. `Ride.dismount` sans dragon passe par
  `Ride.abort`. `DBL_Client.lua` : l'aide passe par `Ride.keepFlags(player, true)` (champ `h`), plus par son propre
  `flags`.
- Bancs : `tests/mp/world.lua` (un lac, 600..659 × 600..659, cases `water` jamais libres) ; scénario eau (dragon posé
  sur la rive avec son passager, vitesse mesurée ; passager lâché, dragon disparu, selle reprise : bonds vers la rive ;
  retours en l'air et à l'étage 0 au-dessus du lac, coupé en chemin ; témoin qui ne vient pas d'un dragon, pas déplacé) ;
  `tests/sim_dbl.lua` (lac 700..739 : descente d'un dragon posé sur l'eau ; partie rechargée en chemin ; dragon resté
  sur le lac, appelé de la rive). Relecture : un grand lac (820..939 × 820..939, rive à 60 cases du milieu) ; scénario
  eau, cinq cas de plus : coupé en chemin puis revenu avec la copie du serveur, lâché à 5 cases de la rive (pas de bond
  dans la seconde du vol), déplacé par un administrateur en chemin, nouveau personnage, rive demandée au serveur au
  milieu du grand lac (et dragon posé avec son passager sur sa rive) ; un sixième : l'aide vue pendant la marche.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.122, avec les mods Knox et Deadhide. Les leçons sont dans pz-modkit 0.5.123 et 0.5.124. Films
`chasse_86` à `chasse_92` dans `Films/DragonBloodline/`. Lieu : la rive de l'Ohio au nord de West Point (11504,6603).

- ❌ Témoin sur la 0.10.15, serveur dédié (`chasse_86`) : bob coupé au-dessus du fleuve, alice derrière lui ; le dragon
  se pose sur l'eau (11537,6570) et y libère alice, puis rentre au nid. Collision vers ses quatre cases voisines, et la
  marche du jeu vers la rive (46,7 cases) ne fait pas un pas. `chasse_87` : un joueur posé sur l'eau ne bouge plus.
- ❌ Premier essai de la 0.10.16, dédié : alice posée sur la rive, mais le serveur note `speed=20.79 > limit=20` pour
  elle, portée à 18 cases/s. D'où le plafond de 12 cases/s.
- ❌ Dédié, 0.10.16 avant le correctif de `Ride.rejoinStep` : bob coupé en vol au-dessus du fleuve revient à l'étage 0
  sur l'eau (11499,6587), bloqué, alors que son jeu savait qu'il revenait du dragon n° 2.
- ✅ Passager au-dessus de l'eau : dragon posé sur la rive, à 15 cases en dédié (`chasse_88`, alice derrière bob) et à
  16 cases en partie hébergée (`chasse_90`, l'hôte derrière alice coupée) ; passager libéré au sec, libre vers la terre.
  En dédié, aucune ligne d'anti-triche de vitesse.
- ✅ Dragonnier revenu au-dessus de l'eau : mené à la rive en deux bonds (16 cases), en dédié (`chasse_89`, bob) et en
  partie hébergée (`chasse_91`, alice invitée) ; en dédié, aucune ligne d'anti-triche.
- ✅ Solo (`chasse_92`) : dragon posé sur l'Ohio, descente de selle, personnage mené à la rive (12,5 cases, deux bonds).
- Aucune erreur Lua dans les trois modes.
- En partie hébergée, ni la console de l'hôte ni son chat d'administrateur n'écrivent de ligne d'anti-triche (pas même
  pour la téléportation de 560 cases d'alice par une sonde) : la vitesse n'est jugée que sur le serveur dédié.
- Après la relecture (films `chasse_93` à `chasse_100`), sur l'Ohio au même endroit :
  - ✅ coupé pendant la marche vers la rive (à 40 cases), en dédié (bob, `chasse_95`, `chasse_96`) et en partie hébergée
    (alice invitée, `chasse_97`, `chasse_98`) : la copie du serveur garde `DBL_ashore`, le joueur revient sur l'eau et
    il est mené à la rive par bonds de 10 cases ; la marque est effacée de la copie du serveur une fois au sec. En
    dédié, aucune ligne d'anti-triche.
  - ✅ dragon resté posé sur l'eau, appelé de la rive : il vient (16 à 40 cases) et se pose à côté, en dédié
    (`chasse_93`), en partie hébergée (`chasse_99`) et en solo (`chasse_100`).
  - ✅ cavalier coupé en selle sur un dragon posé sur l'eau (dédié, `chasse_94`) : revenu à l'étage 0, mené à la rive.
  - ✅ solo (`chasse_100`) : descente à 22 cases de la rive, premier bond 1,5 s après la descente, puis la rive.
  - Leçon du banc : un film en cours s'arrête quand un jeu du banc relancé passe son écran « Cliquez pour commencer »
    (ou ouvre sa fenêtre) ; le retour se filme une fois le jeu entré.
- Pas vu en jeu ⏳ : partie solo sauvegardée pendant la marche vers la rive, rive pas encore chargée au retour, rive à
  plus de 45 cases demandée au serveur et aide vue pendant la marche (hors jeu seulement).

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 457 sur 457 attrapées (`tests/mutations_04.py`, dont 30 pour la 0.10.16, 11 d'entre elles pour la
relecture ; cibles mises à jour : une ligne de `Ride.abort`, le numéro de version, l'envoi des marques `flags` et l'aide,
puis rejouées). Témoins : sans la recherche de la rive, le scénario eau échoue (« dragon posé sur l'eau avec son passager ») ;
sans la branche « eau » de `Ride.rejoinStep`, il échoue aussi (« cavalier revenu à z 0 sur le lac : laissé sur l'eau »).

## 0.10.15 — 2026-12-21 « Une griffe sur deux »

Le tour 11 de la chasse aux bugs (reprise le 2026-12-21) : un essai en jeu de la griffe contre des zombies à la santé du jeu (pz-modkit
0.5.121), et deux relectures neuves (vieilles sauvegardes ; coupures en plein vol). Cinq défauts corrigés, dont trois
vus en jeu. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **La griffe de défense** (lien 80) : en multijoueur, le dragon griffe vraiment un zombie toutes les 3 s. Le zombie
  tué par le jeu qui le contrôle reste vivant sur le serveur encore 3 à 7 s : la griffe suivante retombait sur lui, déjà
  mort chez le joueur. Une griffe sur deux était perdue, et ce mort blessait encore le dragon posé. Vu sur un serveur
  dédié : chaque zombie était demandé deux fois, à 3,3 s d'écart.
- **Passager au-dessus d'un toit plat** : quand le Dragonnier quitte la partie, meurt ou saute en vol, le dragon se
  pose et libère son passager. Au-dessus d'un toit plat (un magasin, un parking), il se posait sur le toit et y laissait
  le passager, qui n'a pas forcément de dragon à appeler, ni d'escalier pour descendre. Il se pose maintenant au sol à
  côté, à 16 cases au plus ; sur le toit seulement si rien n'est dégagé. Vu sur un serveur dédié.
- **Appelant parti** : en multijoueur, un dragon appelé dont le Dragonnier quitte la partie avant son arrivée allait se
  poser près du joueur le plus proche, et l'y attendait 2 heures de jeu. Il rentre maintenant au nid. Un Dragonnier
  revenu après une courte coupure (nouveau numéro en ligne) reste celui qui l'a appelé.
- **Vieilles sauvegardes** :
  - une partie d'avant la 0.10.5 arrêtée pendant un appel : le dragon ne connaissait plus son appelant et allait
    vers le premier joueur venu. C'est maintenant son propriétaire ;
  - lettre et sifflet : un personnage qui les a déjà (sacs compris) n'en reçoit plus un second quand les listes de la
    partie portent un ancien nom (renommage par un administrateur avant la 0.10.10, listes déplacées à tort par la
    0.10.11-12) ;
  - en solo, un personnage recréé en 0.9.0 à 0.10.5 sous le nom d'un mort n'avait jamais reçu le sifflet (la liste du
    mort le lui refusait) : il le reçoit dans la minute.

### Technique

- `DBL_Server.lua` : `clawed` (zombie du serveur → heure de la griffe et numéro en ligne), `noteClawed` dans
  `Server.defend` (multijoueur), `clawedLately` dans `zombiesNear` (10 s) ; un zombie griffé ne compte plus ni pour la
  griffe, ni pour la santé et l'humeur du dragon. `Server.startCleanup` : `callern = owner` pour un dragon de son
  propriétaire « called » (ou « landing » appelé) sans `callern`.
- `DBL_Sim.lua` : `Sim.passengerGround` et `Sim.PASSENGER_RADII` (4, 8, 12, 16) ; `Sim.landWithPassenger` cherche le
  sol aussi au-dessus d'un toit plat (`g > 0`). `Sim.focus`, état « called » : appelant cherché par son compte seul
  (numéro noté à nouveau), sinon `Sim.sendHome` (journal `dragon #… called by …, who left: back to its nest`).
- `DBL_Ride.lua` : `Ride.dropPassenger` et `Ride.rejoinStep` (passager, `Ride.rejoinPassenger`) passent par
  `Sim.passengerGround`.
- `DBL_LoreServer.lua` : `Lore.whistleGiven` se fie à la seule marque en solo ; `checkLegacy` regarde l'inventaire
  (`containsTypeRecurse`) avant une livraison tardive et note alors marque et liste (`Lore.noteGiven`) sans rien donner.
- Bancs : `tests/mp/world.lua` (mort d'un zombie connue du serveur `H.deathLagMs` plus tard ; un magasin à toit plat
  en 400..409) ; `tests/mp/pz_stubs.lua` et `tests/sim_lore.lua` (`containsTypeRecurse`) ; scénarios s (deux zombies
  collés, mort connue 5 s plus tard : deux griffes, deux morts), y (appelant revenu, appelant parti, partie 0.10.4
  redémarrée) et pt (nouveau : passager au-dessus du toit plat) ; `sim_lore.lua` 4d quater (listes sous un ancien nom ;
  personnage recréé en 0.10.5). Le test 0.10.12 garde la marque du sifflet en solo (le jeu ne l'efface pas en solo).
- Deux tests renforcés après la suite de mutations (deux mutations d'avant ne se voyaient plus, cachées par les
  correctifs) : le scénario y vérifie aussi un dragon qui se pose (« landing ») près de son appelant revenu sous un
  autre numéro après un redémarrage (le compte seul le retrouve) ; le test 0.10.10 de `sim_lore.lua` range la lettre
  hors de l'inventaire avant le renommage (seules les listes doivent alors empêcher une seconde lettre).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit 0.5.121, avec les mods Knox et Deadhide. Les leçons sont dans pz-modkit 0.5.122. Films `chasse_77` à `chasse_85` dans
`Films/DragonBloodline/`. Zombies à la santé du jeu (`health="game"` : 1,0 à 3,3).

- ❌ Témoins sur la 0.10.14, serveur dédié : la griffe demande chaque zombie deux fois (`chasse_77` ; « killed here »
  puis « already dead here » 3,3 s plus tard) ; le cavalier coupé au-dessus d'un toit plat laisse alice sur le toit,
  à l'étage 2 (`chasse_78`).
- ✅ Griffe, 0.10.15 : trois zombies, trois griffes à 3,2-3,4 s d'écart, aucun « already dead » : serveur dédié
  (`chasse_79`), partie hébergée (`chasse_82`) ; solo inchangé (`chasse_85`, le serveur tue lui-même).
- ✅ Passager au-dessus du toit plat, 0.10.15 : dragon posé au sol à côté du bâtiment, passager libéré à z 0, dehors :
  serveur dédié (`chasse_80`, alice derrière bob) et partie hébergée (`chasse_83`, l'hôte derrière alice, coupée).
- ✅ Appelant parti, serveur dédié (`chasse_81`) : bob appelle à 340 cases du nid puis quitte ; 12 s plus tard
  (départ vu par le serveur), « called by bob, who left: back to its nest ».
- ✅ Partie 0.10.4 arrêtée pendant un appel (état mis par une sonde : « called », numéro, sans compte), vrai
  redémarrage du serveur dédié, alice seule connectée : le dragon retrouve son appelant (bob), absent, et rentre au nid
  au lieu d'aller vers alice. Pas filmé : rien ne se voit (le dragon rentre avant d'être vu).
- ✅ Lettre et sifflet, solo (`chasse_84`, états mis par une sonde) : personnage recréé en 0.10.5 sous le nom d'un
  mort, sifflet reçu dans la minute ; listes sous un ancien nom et marques effacées, objets gardés : rien de plus, marques
  et listes notées sous le nom actuel.
- Mesuré, sans défaut : un administrateur coupé en plein vol revient sans le no-clip, et sans mouvements bloqués
  (dédié, 42.23.0). Le jeu remet le no-clip à zéro à la connexion.
- Aucune erreur Lua dans les trois modes.
- Écartés après examen : une réserve d'XP d'avant la 0.10.8 versée à un autre personnage du même compte, rendu
  dragonnier plus tard par un administrateur (cas très rare, une correction risquerait de jeter une réserve légitime) ;
  en multijoueur, le personnage recréé en 0.9.0 à 0.10.5 sous le nom d'un mort reste sans sifflet : la marque peut y
  être effacée par le jeu, et se fier à l'inventaire redonnerait un sifflet à qui range le sien dans une caisse.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 427 sur 427 attrapées (`tests/mutations_04.py`, dont 10 pour la 0.10.15 ; les mutations 384 et 408
rejouées après le renforcement de leurs tests). Témoins : avec le `DBL_Server.lua` de la 0.10.14,
le scénario s échoue (« griffés 1 et 0 fois en 4 s ») ; sans la recherche du sol, le scénario pt échoue (passager posé
sur le toit plat, étage 2).

## 0.10.14 — 2026-12-18 « Refus en retard »

Le tour 10 de la chasse aux bugs : une relecture neuve des demandes au serveur (monter, descendre, sauter), de leurs
réponses et des morts en vol. Un défaut trouvé, dans les réponses en retard de la 0.10.5. Rien ne change dans le monde
ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Saut refusé sur un réseau lent** : en multijoueur, le jeu oublie une demande restée 3 s sans réponse du serveur. Une
  réponse « selle libérée » arrivée ensuite compte encore pendant 15 s (0.10.5). Mais quand la réponse était un refus
  (par exemple « Pose-toi d'abord » : le serveur ne voit pas le parachute sur le dos), la demande de saut restait quand
  même en attente de réponse. Si le serveur reprenait la selle dans ces 15 s, le jeu prenait cela pour l'acceptation du
  saut, et le dragonnier était lâché en l'air au lieu d'être posé au sol. Le serveur reprend la selle, par exemple,
  quand aucun message de vol ne lui est arrivé depuis 8 s (réseau figé). Vu sur un serveur dédié avec la 0.10.13 :
  « jumped from dragon #2 … z=3.85 », chute de près de 4 étages. Un refus efface maintenant aussi la demande en retard,
  et le dragonnier dont le serveur reprend la selle est posé au sol à la verticale, sans dégâts.

### Technique

- `DBL_Ride.lua`, `Ride.onAnswer` : un refus efface `Ride.late` quand il vise cette demande, sinon `Ride.pending`. Le
  serveur répond dans l'ordre, donc un refus arrivé après les 3 s d'attente est celui de la demande déjà oubliée.
- Bancs : `sim_mp.lua`, scénario v. Réseau à 1,9 s dans chaque sens, et copie du serveur sans le parachute. Le saut est
  refusé après l'attente : halo « Pose-toi d'abord », dragonnier toujours en selle, ni demande en attente ni demande en
  retard.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_69` à `chasse_76` dans
`Films/DragonBloodline/`. Pour avoir un refus en retard sans ralentir le réseau, une sonde envoie la demande de saut
avec une attente déjà vieille de 3,2 s ; le serveur la refuse, car son personnage ne porte pas de parachute. Une sonde
du serveur reprend ensuite la selle 1,5 s après le refus, avec la même fonction que la reprise après 8 s sans message de
vol (`Server.riderLost`).

- ❌ Témoin, serveur dédié, 0.10.13 (`chasse_71`) : refus, puis selle reprise. Résultat : « jumped from dragon #2 …
  z=3.85 », et alice tombe (z 3,46 deux secondes plus tard).
- ✅ Serveur dédié, 0.10.14 : même essai, avec la selle reprise 1,5 s après le refus (`chasse_70`) et 11,6 s après
  (`chasse_69`). Le refus efface la demande en retard (« late nil »), puis « seat on dragon #2 removed by the server
  (rider seat taken back): put down at z=0 ».
- ✅ Partie hébergée, 0.10.14 (`chasse_73`) : même résultat.
- ✅ Solo, 0.10.14 (`chasse_75`) : la réponse arrive tout de suite (pas de retard possible). Le refus puis la selle
  reprise donnent « put down at z=0 ».
- ✅ Mort du dragonnier en plein vol, à 3 étages : le mort est encore `getSpecificPlayer(0)` au moment d'`OnPlayerDeath`.
  La relecture se demandait si le garde-fou de la 0.10.13 pouvait manquer la vraie mort du joueur ; ce n'est pas le cas.
  - Serveur dédié (`chasse_72`) et partie hébergée (`chasse_74`) : la mise à jour du vol voit la mort la première
    (« ride aborted: rider dead »).
  - Solo (`chasse_76`) : `OnPlayerDeath` la voit le premier (« ride aborted: rider died »).
  - Le vol finit dans les deux cas.
- Aucune erreur Lua dans les trois modes.
- Écarté après examen : les autres pistes de la relecture (500 graines du banc multijoueur au hasard, sans défaut ;
  limites d'effet négligeable). Une demande en retard jamais servie garderait sa place : le serveur répond à chaque
  saut, accepté ou refusé, et le jeu ne perd pas ces messages.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (42.23 et 42.22) ;
mutations : 417 sur 417 attrapées (`tests/mutations_04.py`, dont 1 pour la 0.10.14 : le refus qui n'efface que la
demande en attente). Témoin : avec le refus de la 0.10.13 remis (mutation 417), le scénario v échoue (demande de saut
restée en retard).

## 0.10.13 — 2026-12-18 « Pas un joueur »

Le tour 9 de la chasse aux bugs : une relecture neuve des changements de la 0.10.12 (le personnage vu en dernier, la
mort d'un animal, le joueur du siège), de la selle et du suivi des joueurs. Deux défauts dans la correction de la
0.10.12, et un plus ancien. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Personnage non joueur mort avant que le dragonnier soit vu** : la 0.10.12 ne prenait plus la mort d'un personnage
  non joueur d'un autre mod pour celle du dragonnier une fois celui-ci vu par le serveur. Avant, si : sur un serveur,
  pour un compte resté hors ligne depuis le démarrage, ou en solo dans la première seconde après le chargement. Le nom
  noté passait à celui du personnage non joueur et la réserve d'XP de vol était perdue. Vu sur un serveur dédié avec la
  0.10.12 : « character of alice renamed: Real Alice -> Guadalupe Brewer », 16 XP jetés. Seul un joueur en ligne est
  maintenant suivi.
- **Selle** : un personnage non joueur d'un autre mod (un survivant, un compagnon) près du dragonnier n'est plus emporté
  sur la selle pendant le vol. Le jeu lance pour lui aussi la mise à jour du joueur, avec le numéro de joueur 0 ; le
  mod le prenait pour le dragonnier de cette machine. Vu en solo avec la 0.10.12 : posé 49 fois sur la selle, emporté à
  48,6 cases et jusqu'à 6,7 niveaux de haut.
- **Serveur** : le serveur ne garde plus en mémoire le personnage d'un joueur parti.

### Technique

- `DBL_Skill.lua` :
  - `Skill.forget` sans personnage vu sur ce compte : ne suit un renommage que pour un joueur en ligne (`isOnline`,
    `DBL.onlinePlayers()`) ;
  - `Skill.pruneSeen` retire de `lastSeen` les joueurs qui ne sont plus en ligne ;
  - `Skill.seenBy`, pour les bancs.
- `DBL_Server.lua` : `Server.payXp` (chaque seconde) et le pas du serveur sans joueur appellent `Skill.pruneSeen`. Un
  serveur dédié vide est en pause (`PauseEmpty`, réglage par défaut) et ne lance aucun `OnTick` : l'objet part alors à
  l'arrivée du joueur suivant (vu en jeu).
- `DBL_Ride.lua` : `pin` et le gestionnaire d'`OnPlayerDeath` ne regardent que `getSpecificPlayer(0)`. Un `IsoPlayer`
  créé en Lua a aussi le numéro 0 et reçoit `OnPlayerUpdate` (362 fois en 3 s, vu en solo). `OnPlayerDeath`, lui, n'est
  pas parti en jeu pour un personnage non joueur ni pour une vache : ce second garde-fou est une précaution.
- Bancs :
  - `sim_dbl.lua` : personnage non joueur près du cavalier, ni déplacé ni pris pour lui à sa mort ;
  - `sim_lore.lua` : mort d'un personnage non joueur avant que le joueur soit vu ; mort d'une vache renommée du nom du
    dragonnier, avec nom noté et réserve gardés ;
  - `sim_mp.lua`, scénario y : objet du joueur parti oublié, joueur en ligne noté, serveur vide.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_62` à `chasse_68` dans
`Films/DragonBloodline/`. Le personnage non joueur est un `IsoPlayer` créé en Lua (`IsoPlayer.new` avec
`SurvivorFactory.CreateSurvivor()`), comme le font les mods de survivants.

- ❌ Témoin, serveur dédié, 0.10.12 : personnage non joueur du compte alice, hors ligne depuis le démarrage, mort :
  « character of alice renamed: Real Alice -> Guadalupe Brewer », 16 XP jetés.
- ✅ Serveur dédié, 0.10.13 :
  - même mort : nom noté et réserve gardés ;
  - vraie mort d'alice : elle est encore en ligne au moment d'`OnCharacterDeath`, et son nom noté est effacé
    (`chasse_62`) ;
  - alice part et le serveur reste vide : le serveur est en pause et garde l'objet (`chasse_63`) ;
  - bob entre : l'objet d'alice est oublié (`chasse_64`).
  - Aucune erreur Lua.
- ❌ Témoin, solo, 0.10.12 : personnage non joueur à 4 cases pendant un vol, emporté sur la selle (`chasse_66`).
- ✅ Solo, 0.10.13 : même vol ; le personnage non joueur bouge au plus de 0,1 case, reste au sol, jamais sur la selle ;
  le dragonnier vole à 4 niveaux (`chasse_65`). Aucune erreur Lua.
- ✅ Partie hébergée, 0.10.13 (`chasse_67`) :
  - morts de personnages non joueurs sous le compte carol (jamais venue) et sous celui d'alice (en ligne) : nom noté et
    réserve gardés ;
  - alice part, l'hôte reste : son objet est oublié, son nom noté gardé pour son retour.
  - Aucune erreur Lua.
- Vu aussi :
  - Une vache renommée (`setCustomName`, comme « Renommer » du menu des animaux) rend ce nom par `getFullName` (solo,
    0.10.12). C'est pourquoi le filtre des animaux de la 0.10.12 reste.
  - Juste après sa création, `getFullName` d'une bête sans nom lève une erreur (données pas encore là) ; le mod lit les
    noms sous `pcall`.
  - Un personnage non joueur et une vache tués sous un dragonnier en vol, sur la 0.10.12 : aucun `OnPlayerDeath`, le vol
    continue (`chasse_68`).
- Écarté après examen : les autres recherches d'un joueur par son seul numéro en ligne (effet négligeable).

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 416 sur 416 attrapées (`tests/mutations_04.py`, dont 5
pour la 0.10.13). Deux mutations de la 0.10.12, recouvertes par le nouveau garde-fou, sont maintenant visées par un
autre banc :
- le filtre des animaux, par la vache renommée du nom du dragonnier (`sim_lore.lua`) ;
- la note du personnage vu, par `Skill.seenBy` (`sim_mp.lua`, scénario y).

Témoins : les nouveaux cas échouent sur le code de la 0.10.12 (`sim_dbl.lua` : personnage non joueur posé sur la selle ;
`sim_lore.lua` : 2 vérifications ; `sim_mp.lua` : `Skill.seenBy` absent).

## 0.10.12 — 2026-12-18 « Pas une vache »

Le tour 8 de la chasse aux bugs : une relecture neuve des changements de la 0.10.11, de l'API, des films, du dragon, de
la lettre, des touches, des options de partie, des scripts, de la naissance et de la propriété des dragons, du vol et du
feu. Un défaut, dans la correction de la 0.10.11, et deux petits défauts plus anciens. Rien ne change dans le monde ni
dans une partie en cours.

### Ce qui change pour les joueurs

- **Mort d'un animal** : la mort d'une vache, d'un lapin ou de tout autre animal du jeu près d'un dragonnier n'est plus
  prise pour la sienne. Dans le Build 42, les animaux sont des joueurs pour le jeu (`IsoAnimal` hérite d'`IsoPlayer`),
  lancent le même évènement de mort, et portent tous le nom de compte « Bob ». La 0.10.11 les prenait pour un renommage
  suivi d'une mort :
  - en solo, les listes de la lettre et du sifflet passaient au nom de l'animal (vu en jeu) ;
  - en multijoueur, cela touchait le joueur dont le compte s'appelle « Bob » : réserve d'XP de vol perdue, et seconde
    lettre et second sifflet dès que le jeu efface ses marques (au premier vêtement changé).

  Même chose pour un personnage non joueur d'un autre mod.
- **Ancienne réserve d'XP** : la réserve par compte d'une partie de la 0.10.7 part aussi à la création d'un nouveau
  personnage ; elle était celle d'un personnage mort.
- **Multijoueur** : un joueur qui reprend, dans la seconde, le numéro en ligne d'un dragonnier qui vient de partir ne
  reçoit plus l'XP de vol de ce dragon.

### Technique

- `DBL_Skill.lua` :
  - `OnCharacterDeath` écarte `IsoAnimal` ;
  - `Skill.forget` ne suit un renommage (`followName(player, true)`) que pour le personnage vu en dernier sur ce
    compte (`lastSeen`, en mémoire seulement, noté par `followName` et `newCharacter`) ;
  - `Skill.newCharacter` vide aussi `xpBank[compte]`.
- `DBL_Server.lua` : `riderOf` et `passengerOf` cherchent le joueur du siège par son numéro **et** son nom, pour
  `Server.mountedStep`, la défense du cavalier et `Server.holdSeated`.
- Bancs :
  - `sim_dbl.lua` : mort d'un animal et d'un personnage non joueur ; mort d'avant vue après la création du suivant ;
    réserve de la 0.10.7 à la création d'un nouveau personnage ; renommé sans autre XP ensuite ;
  - `sim_lore.lua` : listes intactes après la mort d'un animal juste après le chargement, et d'un personnage non joueur ;
  - `sim_mp.lua`, scénario y : numéro repris dans la seconde.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_57` à `chasse_61` dans
`Films/DragonBloodline/`. La sonde crée une vache à 3 cases du dragonnier et la tue comme le jeu (`ISKillAnimal` :
`setHealth(0)` puis `killed`).

- ❌ Témoin, solo, 0.10.11 : « character of sp renamed: Jewell Hickson -> Vache Angus » ; listes de la lettre et du
  sifflet passées à « solo|Vache Angus », nom noté effacé.
- ✅ Solo : aucune ligne « renamed », nom noté et listes intacts.
- ✅ Serveur dédié, dragonnier du compte « Bob » :
  - `OnCharacterDeath` part bien sur le serveur pour la vache (compte « Bob », `IsoPlayer` vrai) ;
  - aucun renommage ; marques effacées ensuite : toujours une lettre et un sifflet ;
  - vraie mort d'alice renommée juste avant : nom noté effacé.
  - Aucune erreur Lua.
- ✅ Partie hébergée : même essai près de l'hôte, même résultat. Aucune erreur Lua.
- Vu aussi : un animal du jeu a « Bob » pour nom de compte, en solo, sur le serveur dédié et sur celui d'une partie
  hébergée.
- Écarté après examen (relecture du tour 8) : rien de faux dans l'API, les films, le dragon, la lettre, le client, les
  28 options de partie (nom, défaut, bornes, traductions), les scripts, la naissance, la propriété, le nettoyage et les
  besoins d'un dragon dont le propriétaire est hors ligne, les tombeaux, le vol et le feu.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 411 sur 411 attrapées (`tests/mutations_04.py`, dont 6 pour la
0.10.12 ; une de la 0.10.10, le suivi du nom chaque seconde, attrapée par un nouveau cas de `sim_dbl.lua` : renommé sans
autre XP ensuite). Témoins : les nouveaux cas échouent sur le code de la 0.10.11 (`sim_lore.lua` : 3 vérifications ; `sim_dbl.lua` ;
`sim_mp.lua` : XP de vol donnée à celui qui a repris le numéro).

## 0.10.11 — 2026-12-18 « Dans la même seconde »

Le tour 7 de la chasse aux bugs : une relecture neuve des changements de la 0.10.10 et de ce que les tours précédents
n'avaient pas couvert (le dessin des dragons, les humeurs, le monde, les robes, les modèles et les images, les scripts,
les options de partie à leurs extrêmes, les traductions, la sauvegarde, le coût par image). Un défaut, dans la
correction de la 0.10.10. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Personnage renommé par un administrateur** : il garde sa réserve d'XP de vol même si de l'XP lui arrive dans la
  seconde qui suit le renommage (vol, atterrissage, souffle). La 0.10.10 ne voyait le renommage qu'une fois par
  seconde, et une XP arrivée avant jetait encore la réserve sous l'ancien nom.
- **Nouveau personnage** : une réserve laissée sur le compte par un personnage d'avant (mort sans que le serveur l'ait
  vu) est vidée à sa création, même s'il porte le même nom. C'était le dernier cas connu où un personnage pouvait
  hériter de l'XP d'un autre.

### Technique

- `DBL_Skill.lua` : `Skill.addXp` (branche de la réserve) et `Skill.forget` suivent le nom (`Skill.followName`) avant
  de comparer ; `followName` accepte un personnage qui vient de mourir (`evenDead`, pour `forget`) ;
  `Skill.newCharacter` (`OnNewGame`) vide la réserve du compte.
- Bancs : `sim_dbl.lua` (XP dans la seconde qui suit un renommage : réserve entière versée ; renommé puis mort dans la
  même seconde : réserve et nom noté effacés ; nouveau personnage du même nom : réserve vidée à sa création).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_52` à `chasse_56` dans
`Films/DragonBloodline/`. Le renommage et l'XP (ou la mort) tombent dans le même appel sur le serveur : le prénom
changé sur sa copie du personnage, ce que fait le paquet de la fenêtre Statistiques du joueur, puis 2 XP.

- ✅ Serveur dédié : réserve de 16 XP, renommage et 2 XP de plus dans la même seconde : 24 XP sous le nouveau nom, puis
  versées ; renommage et mort dans la même seconde : réserve et nom noté effacés ; réserve laissée par un « mort pas
  vu », puis nouveau personnage : vidée à sa création (« dropped: a new character »). Aucune erreur Lua.
- ✅ Partie hébergée : les deux premiers cas. Aucune erreur Lua.
- ✅ Solo : les trois cas, le nouveau personnage dans la même partie (réapparition après la mort). Aucune erreur Lua.
- ✅ Serveur dédié, reconnexion : alice quitte et revient avec 16 XP en réserve : pas d'`OnNewGame`, réserve gardée
  puis versée (`chasse_56`).
- Vu aussi : `OnNewGame` part sur le serveur dédié, sur celui d'une partie hébergée et en solo à la création de chaque
  personnage (« new character for … »).
- Écarté après examen (relecture du tour 7) : nouveau personnage pris pour un renommé, `OnNewGame` à la reconnexion,
  écran partagé, dessin des dragons, humeurs (fichiers et paramètres des bulles), robes, 4 formes × 59 images et
  modèles, 4 × 72 images 2D, sons et objets du jeu cités par les scripts, clés de traduction, options de partie aux
  extrêmes, sauvegarde et redémarrage, messages réseau, limites de Kahlua, coût par image : rien de faux.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 405 sur 405 attrapées (`tests/mutations_04.py`, dont 3 pour la
0.10.11 ; deux anciennes de la réserve reciblées ; une de la 0.10.8 attrapée par un nouveau cas de `sim_dbl.lua` : partie
de la 0.10.9, sans nom noté, avec la réserve d'un autre personnage). Témoin : `sim_dbl.lua` sur le `DBL_Skill.lua` de la 0.10.10
(réserve du renommé perdue : +1,00 au lieu de +2,00).

## 0.10.10 — 2026-12-18 « Sous un autre nom »

Le tour 6 de la chasse aux bugs : une relecture neuve des changements de la 0.10.9 et des parties les moins relues (les
soins, les messages du serveur au joueur, les fabrications, le butin, la radio, les commandes reçues par le serveur).
Aucune régression, aucune faille dans les commandes ; un défaut, qui demande un administrateur, vu en jeu sur la 0.10.9
avant d'être corrigé. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Personnage renommé par un administrateur** (fenêtre Statistiques du joueur) : il garde l'XP de vol que le serveur
  avait en réserve, et ne reçoit ni une seconde Lettre de Mémé ni un second Sifflet du Creux. Jusqu'à la 0.10.9, le
  mod le reconnaissait à son nom : renommé, il perdait sa réserve et, en multijoueur, recevait une lettre et un sifflet
  de plus dans la minute (les marques posées sur le personnage sont effacées par le jeu au premier vêtement changé, et
  les listes de la partie ne connaissaient que l'ancien nom).

### Technique

- `DBL_Skill.lua` : le serveur note le nom du personnage de chaque compte (`names`, `Skill.followName`). Un autre nom
  sans mort entre les deux est un renommage : la réserve (`xpKept`) et les listes de la lettre et du sifflet suivent le
  nouveau nom. La mort efface la note (`Skill.forget`) ; un nouveau personnage la refait (`Skill.newCharacter`), il
  n'est donc jamais pris pour un renommé.
- `DBL_Server.lua` : `Skill.followName` chaque seconde (`Server.payXp`, avant la réserve) ; `OnNewGame` appelle
  `Skill.newCharacter` (sur le serveur et en solo ; ce fichier n'est pas chargé par le jeu d'un joueur).
- `DBL_LoreServer.lua` : `Lore.renamed` déplace les marques des listes vers le nouveau nom ; `Lore.checkLegacy` suit le
  nom avant de regarder la lettre et le sifflet.
- Bancs : `sim_dbl.lua` (personnage renommé : réserve versée ; nom effacé à la mort ; personnage recréé passé par
  `OnNewGame`) ; `sim_lore.lua` (personnage renommé dont les marques sont effacées : une lettre et un sifflet, listes au
  nouveau nom ; nouveau personnage après une mort : sa propre lettre).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_44` à `chasse_51` dans
`Films/DragonBloodline/`. Le renommage est celui de la fenêtre du jeu (`setForename`, puis `sendPlayerStatsChange`),
lancé par un administrateur : le serveur le refuse à un joueur sans ce rôle (`chasse_44`, `chasse_45` : l'hôte du banc
n'avait que le rôle « user » ; il l'a reçu par `/setaccesslevel`).

- ❌ Témoin sur la 0.10.9 (partie hébergée, `chasse_46`) : alice, renommée, perd ses 32 XP de réserve (« dropped: it
  was Miles Fincher's ») et reçoit une seconde lettre et un second sifflet.
- ✅ Partie hébergée : alice renommée garde ses 32 XP (« renamed », puis versées) ; ni lettre ni sifflet de plus, même
  quand ses marques sont effacées ; les listes passent au nouveau nom. Aucune erreur Lua.
- ✅ Serveur dédié : rider, administrateur, renomme alice après qu'elle a retiré sa ceinture (marques effacées) : une
  lettre, un sifflet, réserve de 32 XP suivie puis versée. Puis alice meurt : la note de son nom est effacée, et son
  nouveau personnage est vu comme tel (« new character for alice »), pas comme un renommé. Aucune erreur Lua.
- ✅ Solo : réserve de 32 XP suivie après le renommage puis versée ; une lettre, un sifflet. Aucune erreur Lua.
- Comme pour les 0.10.8 et 0.10.9, la réserve a été remplie en forçant `Skill.inWorld` à « hors du monde ».
- Écarté après examen (relecture du tour 6) : réserve en partie hébergée et en solo, versements en double, animaux
  (`IsoAnimal`), dragon épuisé sur un toit ou sur l'eau, propriété du dragon et distances dans les commandes, nombres
  non finis, objets d'inventaire retirés, messages du serveur dans le désordre, soins, fabrications, butin, radio,
  limites de Kahlua : rien de faux.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 402 sur 402 attrapées (`tests/mutations_04.py`, dont 8 pour la
0.10.10). Témoins : `sim_dbl.lua` et `sim_lore.lua` sur les fichiers de la 0.10.9 (réserve perdue : +0,00 ; deux
lettres et deux sifflets).

## 0.10.9 — 2026-12-18 « Garder et se poser »

Le tour 5 de la chasse aux bugs : une relecture neuve des changements de la 0.10.8 et de parties pas encore relues.
Deux défauts, vus en jeu sur la 0.10.8 avant d'être corrigés. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **XP de Dressage de dragon** : l'XP du vol que le serveur garde en réserve ne se perd plus quand le cavalier retire
  un vêtement ou marque une recette en favori. Depuis la 0.10.8, elle était dans les données du personnage, et le jeu
  lui-même (la barre d'accès rapide, à chaque changement de vêtement) renvoie au serveur toute la copie du joueur, qui
  l'effaçait. Elle meurt toujours avec le personnage : le suivant du même compte ne la reçoit pas.
- **Dragon épuisé** : il se pose même si le cavalier tient la touche « avancer ». Jusqu'à la 0.10.8, le décollage
  automatique le faisait remonter dès qu'il descendait près du sol : il volait sans fin à moins d'un étage au-dessus
  de la selle, sans jamais se poser ni se reposer.

### Technique

- `DBL_Skill.lua` : la réserve d'XP passe dans les données de la partie, sur le serveur seulement
  (`xpKept[compte] = { n, who = nom complet }`), et plus dans les données du personnage. Elle est vidée à la mort
  (`OnCharacterDeath`, nouvelle fonction `Skill.forget`) et refusée à un personnage d'un autre nom (personnage recréé
  dont la mort aurait été manquée). La réserve `DBL_xpKept` de la 0.10.8 (jamais publiée) n'est plus lue : une vieille
  copie du jeu pourrait la renvoyer. `DBL_startGiven` reste dans les données du personnage : s'il est effacé par le
  jeu, rien ne change (le test du niveau de `Skill.grantStart` laisse de côté un personnage déjà servi).
- `DBL_Server.lua` (`Server.payXp`) : un cavalier mort que l'évènement aurait manqué (`isDead()`) perd sa réserve.
- `DBL_Ride.lua` : pas de décollage automatique pour un dragon épuisé.
- Bancs : `sim_dbl.lua` (personnage d'un autre nom ; mort par l'évènement et par `isDead` ; réserve 0.10.8 pas lue ;
  réserve 0.10.7 versée une fois ; dragon épuisé, « avancer » tenu) ; `tests/mp/scenarios.lua` (k : le jeu renvoie ses
  données au milieu de la réserve, comme la barre d'accès rapide ; l : dragon épuisé, « avancer » tenu).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_35` à `chasse_43` dans
`Films/DragonBloodline/`.

- ❌ Témoins sur la 0.10.8 : la réserve de rider passe de 8 XP à rien quand il retire sa ceinture (`chasse_35`) ; le
  dragon épuisé, « avancer » tenu, reste à 1,70 étage et ne se pose jamais (`chasse_36`).
- ✅ Serveur dédié : réserve de 8 XP gardée après un T-shirt retiré, puis versée ; dragon épuisé posé à la hauteur de
  la selle (0,81) et immobile, « avancer » tenu ; mort avec une réserve : le serveur la vide (« dropped: the character
  died »), le nouveau personnage reçoit le trait d'un administrateur et son niveau 2 (150 XP), rien de la réserve.
  Aucune erreur Lua.
- ✅ Partie hébergée : la même chose avec alice, invitée (ceinture retirée). Aucune erreur Lua.
- ✅ Solo : dragon épuisé posé, « avancer » tenu ; réserve de 8 XP vidée à la mort. Aucune erreur Lua.
- Comme pour la 0.10.8, la réserve a été remplie en forçant `Skill.inWorld` à « hors du monde » sur le serveur.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 394 sur 394 attrapées (`tests/mutations_04.py`, dont 6 pour la
0.10.9 ; quatre anciennes de la réserve reciblées). Témoins : `sim_dbl.lua` et le scénario l de `sim_mp.lua` sur le
`DBL_Ride.lua` de la 0.10.8 (dragon épuisé resté à 1,65 étage) ; le scénario k sur les fichiers de la 0.10.8 (réserve
effacée par le renvoi du jeu : 4 XP au lieu de 5 à 6).

## 0.10.8 — 2026-12-18 « Ce qui est à lui »

Le tour 4 de la chasse aux bugs : une relecture neuve de ce que personne n'avait encore relu (le souffle et les feux,
les besoins du dragon, la compétence, les humeurs, le dessin, les robes, le monde) et de la 0.10.7. Un défaut, rare,
dans l'XP de la compétence. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **XP de Dressage de dragon** : l'XP gagnée en vol pendant que le serveur ne peut pas la donner (la copie du cavalier
  sur le serveur n'est « pas dans le monde ») attend dans les données du personnage, et plus dans celles du compte. Un
  dragonnier mort en plein vol ne laisse plus cette XP au personnage suivant du même compte.
- **Niveau de départ** : un personnage qui a la lignée sans le métier (donnée par un administrateur, ou partie 0.3)
  reçoit son niveau 2 même si un autre personnage du même compte l'a déjà reçu avant de mourir.

### Technique

- `DBL_Skill.lua` : la réserve d'XP (`DBL_xpKept`) et la marque « niveau de départ donné » (`DBL_startGiven`) passent
  des données de la partie, par compte (`xpBank`, `skillGranted`), aux données du personnage, dans la copie du
  serveur (comme `DBL_whistle` ; le jeu du joueur ne l'écrase plus depuis la 0.10.5). Une réserve d'une partie de la
  0.10.7 est versée une fois, comme avant ; l'ancienne marque n'est plus lue (un personnage déjà servi est au niveau 2
  au moins, et le test du niveau le laisse de côté).
- Bancs : `sim_dbl.lua` (personnage recréé sur le même compte : pas la réserve du mort, son propre niveau de départ ;
  réserve d'une partie 0.10.7 versée une seule fois).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_28` à `chasse_34` dans
`Films/DragonBloodline/`.

- ✅ Serveur dédié : rider vole, la réserve se remplit dans ses données sur le serveur puis lui est versée ; il meurt
  en plein vol avec 3 XP en réserve ; son nouveau personnage (même compte, jeu relancé) reçoit le trait d'un
  administrateur, et avec lui son niveau de départ (150 XP, niveau 2, aussi dans son jeu), rien de la réserve du mort,
  alors que l'ancienne marque du compte est dans la partie. Aucune erreur Lua.
- ✅ Partie hébergée : la même chose avec alice, invitée (12 XP en réserve à sa mort ; sa nouvelle venue reçoit 150
  XP). Aucune erreur Lua.
- ✅ Solo : niveau de départ donné dans une partie qui a l'ancienne marque du compte ; réserve du personnage et
  réserve d'une partie 0.10.7 versées une seule fois, l'ancienne effacée. Puis, dans une autre partie, mort en plein
  vol avec 8 XP en réserve et nouveau personnage dans la même partie (après la mort, comme le joueur) : le trait lui
  donne 150 XP, rien de la réserve. Aucune erreur Lua du mod.
- À savoir : en 42.23, sur ce banc, la copie du cavalier sur le serveur garde la case du sol même à 5 étages : elle
  reste « dans le monde » et l'XP du vol est donnée tout de suite. Pour essayer la réserve, les essais forcent
  `Skill.inWorld` à « hors du monde » sur le serveur (comme le banc hors jeu) ; tout le reste est le vrai chemin.
- Écarté après examen (relecture du tour 4) : feux au sol (solo seulement), charge prédite du souffle, cônes du
  joueur et du serveur, sauvegarde des feux, états calculés par le serveur, tailles des humeurs, clés de traduction,
  options : rien de faux.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 388 sur 388 attrapées (`tests/mutations_04.py`, dont 4
pour la 0.10.8 ; deux anciennes de la réserve reciblées). Témoin : le banc sur le `DBL_Skill.lua` de la 0.10.7 verse
la réserve du mort au personnage recréé (+1,00 XP).

## 0.10.7 — 2026-12-18 « Chaque passage »

Le tour 3 de la chasse aux bugs. Une relecture du nid, de la cueillette, du registre, de la VHS, du saut, du passager
et de la sauvegarde n'a rien trouvé de nouveau, et les essais en jeu non plus. Une relecture des changements de la
0.10.6, à la recherche de régressions, en a trouvé une dans la radio. Rien ne change dans le monde ni dans une partie
en cours.

### Ce qui change pour les joueurs

- **Radio** : le bulletin d'urgence (AEBS) annonce de nouveau chaque passage d'un dragon sauvage. Depuis la 0.10.6,
  quand le bulletin tombait après le départ du sauvage au loin (une heure de jeu sépare deux bulletins, un passage
  dure une demi-minute : c'est le cas courant), son passage suivant n'était jamais annoncé : avec un seul sauvage,
  environ un passage sur deux restait muet.
- **Partie commencée avant la 0.10.6** : un passage déjà annoncé n'est plus annoncé une seconde fois quand un autre
  sauvage passe entre-temps (une fois au plus, juste après la mise à jour).

### Technique

- `DBL_RadioServer.lua` (`RS.aebsLine`) : `markTold` seulement si le passage n'est pas fini (`seen.ended`) ; la 0.10.6
  notait « déjà dit » un sauvage reparti au loin, après que `RS.onChanged` avait vidé sa clé.
- `DBL_RadioServer.lua` (`RS.onChanged`) : une partie sans `radioTold` (0.10.5 et avant) y reprend, au premier
  changement d'état, le dernier passage s'il a été dit et que son sauvage vole encore. La condition de la 0.10.1
  (le dernier passage seul) ne servait plus qu'à ce cas : `radioTold` seul décide maintenant.
- Bancs : `sim_dbl.lua` (bulletin tombé après le départ au loin, puis passage suivant ; partie de la 0.10.5 où un
  autre sauvage passe avant le changement d'état du premier).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide. Films `chasse_23` à `chasse_27` dans
`Films/DragonBloodline/`.

- ✅ Serveur dédié, solo et partie hébergée, avec les vraies `RS.onChanged` et `RS.aebsLine` et un vrai sauvage
  d'essai : passage puis départ au loin avant le bulletin ; le bulletin dit le passage ; le sauvage n'est pas noté
  « déjà dit » au loin ; son passage suivant est dit, puis pas redit. Deux sauvages et l'AEBS : comme en 0.10.6.
  Aucune erreur Lua.
- ✅ Tour 3, sur la 0.10.6 (le code essayé n'a pas changé ici) :
  - serveur dédié : saut en parachute de Knox Parachute, sans le mode dieu, à 5,8 étages ; voile ouverte, posé sans
    blessure, dragon rentré au nid. Le message de vol envoyé dans l'image du saut est ignoré par le serveur, comme
    prévu ;
  - six feuillets du Registre, un carnet du nid et la VHS créés par le serveur arrivent chez alice avec leur texte ;
    sur 400 tirages, les quatre familles sortent à parts égales ;
  - un feuillet lu : la fenêtre de l'imprimé s'ouvre avec sa mise en page et son texte en français ;
  - écailles de mue dans la recherche du jeu, sur le serveur et dans les deux jeux : 13 zones de forêt et de
    campagne, aucune de ville.
- Écarté après examen : un dragon qui se pose sur un point à une case derrière lui, décalé de 5 à 15°, tourne autour
  en solo jusqu'à son repli de 25 s (il se pose quand même). Aucun atterrissage réel ne vise si près : 4 cases au
  moins.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 384 sur 384 attrapées (`tests/mutations_04.py`, dont 2
pour la 0.10.7 ; quatre anciennes de l'AEBS reciblées, la condition de la 0.10.1 étant retirée).

## 0.10.6 — 2026-12-18 « Après le redémarrage »

Le second tour de la chasse aux bugs : les soins, la griffe, les recettes, les onguents et le coke ont été essayés en
jeu sur un serveur dédié (42.23.0), sans défaut. Une relecture du code hors vol a trouvé trois défauts, confirmés dans
le code puis vérifiés sur le vrai serveur. Le premier venait de la 0.10.5. Un quatrième, dans le vol, est apparu en
solo pendant la vérification. Une seconde relecture, du nid, de la cueillette, du registre, de la VHS, du saut, du
passager et de la sauvegarde, en a trouvé un cinquième, rare : le tombeau d'un dragon mort en vol. Rien ne change dans
le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Multijoueur, redémarrage du serveur** : un dragon sauvage qui fondait sur un joueur au moment de l'arrêt ne
  reprend plus son piqué sur le joueur le plus proche, qui n'avait eu ni l'alerte ni le tirage de la chance
  d'attaque ; il remonte. Un dragon appelé retrouve celui qui l'a appelé quand il revient, au lieu de se poser près du
  joueur le plus proche.
- **Personnage recréé sous le même nom** : un nouveau Dragonnier qui reprend le nom d'un mort (même compte, ou en
  solo) reçoit de nouveau le Sifflet du Creux avec la lettre.
- **Radio, plusieurs sauvages** (option « nombre de dragons » à 2 ou plus) : le bulletin d'urgence ne redit plus le
  passage d'un sauvage déjà annoncé quand un autre sauvage vole en même temps, et le passage pas encore annoncé de
  l'un n'est plus perdu.
- **Vol, cible derrière le dragon** : un dragon dont la cible est derrière lui fait demi-tour franchement. Pile
  derrière, il filait tout droit : un piqué allait se perdre 15 s plus loin. Presque derrière, il tournait au ralenti :
  un dragon appelé alors qu'il s'éloigne mettait près de 6 s à revenir, contre 3 s maintenant.
- **Tertre** (option « Le dragon peut mourir ») : un dragon qui meurt en vol peu après avoir quitté un toit a son
  tombeau au sol sous lui. Il était noté à l'étage de ce toit, en l'air, où aucun cairn ne pouvait le trouver.

### Technique

- `DBL_Server.lua` (`Server.startCleanup`) : un dragon en `dive` passe en `climb` ; le compte de l'appelant
  (`callern`) n'est plus effacé, seul son numéro l'est. La 0.10.5 effaçait la victime d'un piqué (`tgt`, `tgtn`) sans
  arrêter le piqué : `Sim.focus` rendait alors le joueur le plus proche.
- `DBL_Sim.lua` (`Sim.focus`) : la victime ou l'appelant reconnus au compte seul quand le numéro n'est plus connu ; un
  piqué sans victime connue renonce, comme un piqué dont la victime est partie.
- `DBL_LoreServer.lua` (`Lore.onNewGame`) : le sifflet est donné d'après les données du personnage seules ; la liste
  de la partie (compte et nom complet) ne sert plus qu'aux personnages d'avant la 0.9.0.
- `DBL_RadioServer.lua` : « déjà dit » gardé pour chaque sauvage (`radioTold`, clé `d<numéro>`, vidé à son départ au
  loin, sauvages retirés oubliés) ; le passage pas encore dit d'un sauvage n'est pas remplacé par celui d'un sauvage
  déjà dit.
- `DBL_Sim.lua` (`Sim.steer`) : le cap suivait la cible en mélangeant l'ancien cap et la direction de la cible, puis
  en le remettant à la longueur 1. Deux directions opposées ne donnent alors aucun virage, et presque opposées un
  virage très lent. Quand la cible est à moins de 18° de l'arrière, le dragon vise d'abord sa gauche.
- `DBL_Server.lua` (`Server.noteGrave`) : en vol, l'étage du tombeau est le sol sous le dragon (`DBL.floorZ`) ;
  `d.ground` garde l'étage du dernier endroit où il s'est posé.
- Bancs : scénario y (redémarrage pendant un piqué, appelant revenu sous un autre numéro), `sim_lore.lua`
  (personnage recréé sous le même nom), `sim_dbl.lua` (deux sauvages et la ligne de l'AEBS, partie sauvegardée par
  la 0.10.5 ; demi-tour, cible pile et presque pile derrière ; tombeau d'un dragon mort en vol).

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, serveur dédié à deux joueurs (rider, dragonnier, et alice), puis solo et partie
hébergée, avec les mods Knox et Deadhide. Films `chasse_10` à `chasse_22` dans `Films/DragonBloodline/`.

- ✅ Soins (0.10.5 et 0.10.6, rien n'y a changé) :
  - caresse : lien +2, humeur −10 ;
  - repas : steak cru et cuisse de poulet cuite mangés, avec lien, faim et humeur mis à jour sur le serveur et chez
    le cavalier ; steak pourri refusé et gardé ;
  - nom changé ;
  - alice ne peut ni caresser, ni nourrir, ni renommer le dragon de rider ;
  - griffe au lien 85 sur un zombie collé à rider à pied.
- ✅ Recettes : le cataplasme, l'onguent (la jarre d'argile détruite, le mortier gardé) et la fumée de camomille (le
  bol gardé), avec le même inventaire sur le serveur et chez le joueur.
- ✅ Soins avec les onguents : le cataplasme rend +0,25 de santé, un onguent 11 s plus tard est refusé (« trop tôt »),
  la fumée calme le dragon de 20, le coke transforme 8 charbons en 4 cokes.
- ✅ Redémarrage pendant un piqué :
  - le sauvage #2 piquait sur alice, il est sauvegardé en `dive` ;
  - au redémarrage : « dive -> climb », puis il passe et repart au loin, aucun coup ;
  - les numéros en ligne avaient changé (alice 0, rider 4).
- ✅ Création rejouée sur le serveur pour rider, dont la clé « compte|nom » était dans la liste des sifflets : lettre
  et sifflet donnés.
- ✅ Deux sauvages, avec la vraie `RS.aebsLine` sur des bulletins d'essai :
  - A est dit, puis B est dit ;
  - A n'est pas redit après des changements d'état mêlés ;
  - B est dit de nouveau après son départ au loin.
- ✅ Solo :
  - piqué d'un sauvage sur le joueur sans le trait Dragonnier : il frappe (griffe aux jambes) ; avec le trait,
    « cible à l'abri », comme voulu ;
  - personnage recréé sous le même nom : lettre et sifflet donnés de nouveau ;
  - deux sauvages et la ligne de l'AEBS : mêmes résultats qu'en dédié ;
  - demi-tour : avec l'ancien vol, un sauvage placé 8 cases devant le joueur, cap opposé, partait vers l'est sans
    frapper (de 6440 à 6605) ; avec le nouveau, il fait demi-tour et frappe (griffe au bras) ;
  - saut en parachute de Knox Parachute, sans le mode dieu : saut à 3,8 étages, voile ouverte, posé sans blessure.
    Le passager demande un second joueur : rien à essayer en solo ;
  - tombeau : un dragon appelé, en vol à z 5,3 au-dessus du sol (étage 0), avec l'étage 2 d'un toit gardé, meurt
    (vraie fonction de la mort, option levée le temps de l'essai) : tombeau noté à l'étage 0, sous lui.
- ✅ Partie hébergée (admin héberge, alice invitée) :
  - demi-tour : un sauvage placé 8 cases devant alice, cap opposé, fait demi-tour et la frappe (feu au cou et à la
    tête) ;
  - personnage d'alice recréé sous le même nom : lettre et sifflet donnés de nouveau ;
  - deux sauvages et la ligne de l'AEBS : mêmes résultats qu'en dédié ;
  - passager (pas refait depuis la 0.10.4) : alice, dragonnière au niveau 4, appelle son dragon, monte, l'hôte monte
    derrière elle ; vol de 10 s, l'hôte reste sur le dos du dragon, sans dégâts ; les deux descendent ;
  - saut en parachute de Knox Parachute (pas refait depuis la 0.10.4) : alice, sans le mode dieu, saute en vol à 5,8
    étages ; la voile s'ouvre, elle se pose sans blessure, et le dragon rentre au nid ;
  - aucune erreur Lua chez l'hôte ni chez alice.
- Écarté après examen :
  - un dragon qui porte un passager et se pose, rappelé à 60 cases ou plus par son propriétaire (le cavalier est déjà
    parti, mort ou en train de sauter : inatteignable) ;
  - un cavalier seul dont le jeu plante pendant qu'aucun autre joueur n'est connecté reste en selle sur le serveur
    jusqu'à son retour (rattrapé à son retour, par son compte, ou 8 s sans message de vol) ;
  - les menus grisés d'après des valeurs arrondies (santé, faim) ;
  - l'absence de réponse à une demande de soin arrivée moins de 2,5 s après la précédente (l'action dure 3 s) ;
  - le dragon posé qui repart après ses 2 heures d'attente, même quand on s'occupe de lui (voulu).

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 382 sur 382 attrapées (`tests/mutations_04.py`, dont
12 pour la 0.10.6 ; trois anciennes remises à jour : deux visaient du code changé, et celle de la 0.10.1 sur un
passage redit n'était plus attrapée, « déjà dit » par sauvage couvrant son cas ; elle l'est de nouveau grâce au cas
d'une partie sauvegardée par la 0.10.5, ajouté au banc).

## 0.10.5 — 2026-12-18 « Le jeu a changé »

Une chasse aux bugs sur le banc de pz-modkit, avec le jeu 42.23.0 (serveur dédié à deux joueurs, partie hébergée,
solo), plus une relecture du code. Six défauts corrigés. Rien ne change dans le monde ni dans une partie en cours.

### Ce qui change pour les joueurs

- **Jeu 42.23** : le cavalier s'assoit de nouveau en selle et le vol marche. Depuis la 42.23, le jeu refusait l'appel
  qui permet au cavalier de traverser les murs (forme à deux arguments supprimée) : l'erreur revenait à chaque image
  (2 103 fois en un vol), le cavalier n'était jamais assis.
- **Multijoueur** : monter ou descendre n'efface plus ce que le serveur garde sur votre personnage (la marque de la
  lettre et du sifflet du Creux, et les données des autres mods). L'aide du début de partie non plus.
- **Fils électriques** : un dragon posé sous une ligne électrique ne s'envole plus tout seul dès qu'on monte en selle ;
  il reste posé et un passager peut monter derrière. Un zombie sous une ligne électrique n'est plus « à l'abri » du
  souffle. Les têtes de lampadaires comptent de la même façon.
- **Multijoueur** : un nouveau joueur qui reçoit le numéro d'un dragonnier qui vient de partir n'hérite plus de ses
  délais (son appel répondait « trop tôt ») ni d'un dragon en piqué sur l'ancien joueur.
- **Réseau lent** : la réponse du serveur à un saut en parachute qui arrive après 3 s fait bien sauter ; le cavalier
  n'est plus reposé au sol comme si le serveur lui avait repris la selle.
- **Serveur qui rame** : le vol de croisière ne compte plus comme un effort (l'endurance baissait jusqu'à deux fois
  plus vite) ; endurance, XP de vol et faim suivent le temps vraiment écoulé.

### Technique

- `DBL_Ride.lua` (`setNoClip`) : la forme forcée `setNoClip(on, true)` seulement avant la 42.23
  (`getCore():getGameVersion()`), sinon `setNoClip(on)`. En multijoueur, le jeu 42.23 la refuse à un joueur sans droits
  (mesuré : `isNoClip()` reste faux, avec `setNoClip(true)` comme avec `setCheat(CheatType.NO_CLIP, true)`) : le mod
  ne la redemande pas à chaque image et vole sans (le cavalier est replacé sur la selle à chaque image, comme en solo
  sans debug depuis la 0.6). En solo, la forme à un argument marche (vu en jeu).
- `DBL_Ride.lua` (`keepFlags`), `DBL_Client.lua`, `DBL_Server.lua` (`H.flags`) : « en selle », « passager » et « aide
  montrée » partent par une commande « flags » ; le serveur écrit ces clés seules dans sa copie. Avant,
  `transmitModData()` envoyait toute la copie du jeu, qui remplaçait celle du serveur (vu en jeu : une clé écrite par
  le serveur seul disparaissait à la montée et à la descente). Le serveur ne déduit pas ces clés des sièges : il libère
  le siège d'un cavalier muet depuis 9 s avant de voir son départ (vu en jeu), et « en selle » doit rester pour le
  retour.
- `DBL_Server.lua` : les délais anti-répétition gardent le nom du compte avec le numéro en ligne (le serveur redonne
  les numéros à chaque connexion) ; `DBL_Sim.lua` : la victime d'un piqué (`tgtn`) et l'appelant (`callern`) aussi.
- `DBL_Core.lua` (`occupiedTop`) : les tuiles `appliances_com_01_*` (fils, haut des poteaux) et celles qui ont la
  propriété `streetlight` ne comptent plus comme un toit. Les « accents » des toits (`roofs_accents_*`) n'ont aucune
  propriété : on ne peut pas reconnaître un toit aux siennes, d'où cette liste courte (relevé en jeu de tous les objets
  posés en hauteur sans sol ni mur autour de deux joueurs).
- `DBL_Ride.lua` (`lateIs`) : une descente ou un saut oubliés après 3 s sans réponse (`Ride.late`) restent reconnus
  15 s.
- `DBL_Server.lua` : le vol monté (`Server.mountedStep`) reçoit le temps réel du tic (au plus 1 s), et non le pas de la
  simulation plafonné à 0,25 s.
- Bancs : `sim_dbl.lua` et `sim_mp.lua` acceptent `42.22` (`--game 42.22`) pour l'ancienne forme de `setNoClip` ; le
  banc multijoueur refuse la forme à deux arguments en 42.23 et le no-clip à un joueur sans droits, fige un jeu
  (`H:hang`) et connaît les propriétés de quelques tuiles. Nouveaux scénarios y (numéro repris par un nouveau venu) et z
  (jeu figé en plein vol puis retour, clé du serveur gardée, croisière avec un serveur lent) ; le scénario c vérifie
  qu'une clé du serveur survit à la montée, le v qu'un saut répondu après 3 s fait sauter ; `sim_dbl.lua` vérifie les
  fils et les lampadaires.

### Tests en jeu

Jeu 42.23.0, banc de pz-modkit, avec les cinq mods Knox et Deadhide. Films dans `Films/DragonBloodline/`
(`chasse_01` à `chasse_09`).

- **Serveur dédié** (rider, dragonnier, et alice) ✅ : appel, montée, décollage, vol, atterrissage ; le serveur et alice
  voient le même état ; une clé écrite par le serveur seul reste après une montée, une descente et une nouvelle montée ;
  « en selle » posé puis effacé sur le serveur ; rider quitte le jeu en plein vol (jeu arrêté) puis revient : son jeu
  voit « en selle » (dragon 1), il est au sol avec toute sa santé, la clé est restée ; dragon posé sous une ligne
  électrique : il reste posé quand rider monte ; alice monte derrière (au niveau 4 de Dressage et lien 60, les
  conditions du jeu), vol à deux jusqu'à z 5,8 et retour au sol ; souffle au niveau 5 : 4 arbres allumés par le
  serveur, le feu vu par le serveur, rider et alice ; descente des deux. Aucune erreur du mod.
- **Partie hébergée** (admin héberge, riderh, nouveau dragonnier) ✅ : lettre, sifflet et aide notés par le serveur ;
  appel, montée, vol, descente : « en selle » posé puis effacé, la lettre, le sifflet et l'aide restent.
- **Solo** ✅ : appel, montée (no-clip actif), vol jusqu'à z 7, descente (no-clip rendu). Aucune erreur.
- ❌ trouvé puis corrigé pendant l'essai : la première version de la correction des clés déduisait « en selle » des
  sièges ; le serveur l'effaçait quand il libérait le siège d'un cavalier muet, avant son départ.
- ⏳ seulement sur le banc hors jeu : la réponse tardive à un saut (il faut plus de 3 s de latence), le serveur qui
  rame, le nouveau venu qui reprend un numéro. Pas refaits en jeu cette fois : le saut en parachute de Knox Parachute,
  le passager en partie hébergée et en solo.

**Hors jeu** ✅ : `tests/sim_dbl.lua` (42.23 et 42.22), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec les vraies
données en 42.23 et 42.22, sans, et son autotest) ; mutations : 370 sur 370 attrapées (`tests/mutations_04.py`, dont
19 pour la 0.10.5, qui remplacent les 5 de la 0.10.4 : les lignes qu'elles cassaient ont changé ; celle de la version
mise à 0.10.5). `lint_mod` de pz-modkit 0.5.107 (jeu 42.23) : 0 erreur, 0 avertissement, 2 notes voulues (lumières du
souffle posées par chaque jeu, zombie tué par le dragon pas compté au cavalier) ; sur la 0.10.4, il trouve les 6 appels
de `setNoClip` à deux arguments et les 2 `transmitModData()` qui effaçaient les clés du serveur. `check_kahlua` : 99
locales au plus.

## 0.10.4 — 2026-12-08 « Le serveur s'en souvient »

En multijoueur, un cavalier qui se reconnectait après avoir quitté le jeu en plein vol ne retrouvait pas la
protection prévue pour ce cas (`Ride.resume` : reposé au sol à la verticale, sans dégâts). Ce jeu notait bien « en
selle » (`DBL_mounted`) ou « passager » (`DBL_passenger`) dans les données du personnage, mais seulement dans sa copie à
lui. Or, au retour d'un joueur, c'est la copie du serveur qui revient. L'aide du début de partie (`DBL_hinted`)
revenait pour la même raison à chaque connexion. Trouvé par pz-modkit 0.5.22 (`lint_mod`, contrôle `multiplayer`),
qui a appris ce piège avec un mod d'essai. En vérifiant la correction en jeu, un second piège est apparu : un envoi
fait pendant la création du joueur n'arrive jamais au serveur. pz-modkit 0.5.23 le contrôle maintenant aussi. Rien ne
change en solo.

- `DBL_Ride.lua` : `keepFlags(player)` envoie les données du personnage au serveur (`player:transmitModData()`, en
  multijoueur seulement) à chaque changement de `DBL_mounted` ou `DBL_passenger` : en selle (`Ride.begin`), à la
  libération, en passager (`Ride.boardBegin`), à la mort du passager.
- `DBL_Ride.lua` (`Ride.resume`) : au retour d'un joueur en multijoueur, l'effacement des deux drapeaux part au premier
  tick (`Ride.keepLater`, envoyé par `onTick`), et non pendant `OnCreatePlayer`. Mesuré sur le banc de pz-modkit avec
  un mod sonde (42.22.2, deux arrivées et un retour) : ni `transmitModData()` ni une commande envoyés pendant
  `OnGameStart` ou `OnCreatePlayer` ne sont arrivés au serveur, 3 fois sur 3 ; tout ce qui part du premier `OnTick`
  est arrivé. Avant la correction, le serveur gardait l'ancien dragon et le rendait au retour suivant.
- `DBL_Client.lua` : `DBL_hinted` est envoyé au serveur (il est écrit 4 s après la création du joueur, donc après le
  premier tick).
- `DBL_Fire.lua`, `DBL_World.lua` : un commentaire `pz-modkit: ignore` avec la raison, là où pz-modkit 0.5.22 ne voit
  pas la garde du mod : feux au sol en solo seulement, `frame0` et l'âge d'une flamme jamais négatifs, `a.t` qui ne
  fait qu'avancer.
- Banc multijoueur (`tests/mp/`) : les données du joueur ont une copie par côté (`transmitModData` envoie la table
  entière) ; un envoi fait pendant `OnGameStart` ou `OnCreatePlayer` est perdu, comme dans le jeu ; un joueur peut
  arriver avec des données gardées par le serveur. Les scénarios c et d vérifient que le serveur a `DBL_mounted` et
  `DBL_passenger` ; le nouveau scénario x fait revenir un cavalier sauvegardé en selle et vérifie que son jeu le voit,
  efface le drapeau chez lui et sur le serveur, et n'envoie rien trop tôt.

**Tests** :

- Hors jeu ✅ : `tests/sim_dbl.lua` (avec les vraies données), `tests/sim_lore.lua`, `tests/sim_mp.lua` (avec et sans
  les vraies données, nouveau scénario x compris) et son autotest passent ; `lint_mod` de pz-modkit 0.5.23 (tous les
  contrôles) : 0 erreur, 0 avertissement, 0 note (6 lignes marquées) ; `check_kahlua` : rien au-dessus de 200 locales
  (99 au plus) ; mutations : 356 sur 356 attrapées (`tests/mutations_04.py`, dont 5 pour la 0.10.4 ; celle de la
  version mise à 0.10.4).
- En jeu (2026-12-08, 42.22.2, banc de pz-modkit, serveur dédié avec deux joueurs ; « en selle » mis à la main dans
  le jeu de bob, avec l'envoi que fait `keepFlags` : un dragon monté n'a pas été refait) :
  - **Serveur dédié** ✅ : le serveur a reçu `DBL_mounted` ; bob est parti puis revenu : son jeu a vu « en selle »
    (`Ride.rejoinFrom` = le numéro du dragon, rendu par le serveur), l'a effacé, et l'effacement est arrivé au
    serveur ; au retour suivant, plus rien (`Ride.rejoinFrom` vide). Aucune erreur du mod sur le serveur ni chez les
    deux joueurs.
  - ❌ puis corrigé : la première version de la correction effaçait le drapeau pendant `OnCreatePlayer` ; le serveur
    le gardait (vu en jeu), d'où l'envoi au premier tick.
  - **Pas vu** ⏳ : un vrai départ en plein vol sur un dragon monté, puis le retour ; le solo ne change pas.

## 0.10.3 — 2026-12-07 « Personne n'a la main »

En solo, un zombie arrivé exactement sur le cavalier posé n'était plus décalé (correction de la 0.5.3) : le jeu
levait de nouveau son erreur à chaque image (`LungeState`, « Forward Direction cannot be zero length vector »).
Trouvé par pz-modkit 0.4.3 (`lint_mod`, contrôle `multiplayer`), qui connaît maintenant ce piège du solo. Rien ne
change en multijoueur, ni dans le monde, ni dans une partie en cours.

- `DBL_Ride.lua` (`Ride.nudgeZombie`) : la garde « pas une copie distante » (`z:isRemoteZombie()`) ne vaut plus
  qu'en multijoueur (`isClient() and z:isRemoteZombie()`). En solo, personne n'a la main sur les zombies et le jeu
  les dit **tous** distants (`IsoZombie.isRemoteZombie` → `IsoGameCharacter.isRemote` → son `NetworkComponent`) :
  aucun n'était décalé. Le même piège avait été vu en jeu le 07/12 dans un autre mod (le chef d'orchestre de
  pz-modkit).
- `DBL_NetClient.lua` (`NC.igniteIds`, `H.claw`) et `DBL_Fire.lua` (feux au sol) : un commentaire
  `pz-modkit: ignore` avec la raison, là où le contrôle ne voit pas la garde du mod : ces deux fonctions ne
  tournent que sur le jeu d'un joueur en multijoueur (`DBL.mode() == "client"`), les feux au sol qu'en solo.
- `tests/sim_dbl.lua` : le faux zombie se dit distant en solo, comme dans le jeu ; le zombie collé est essayé en solo
  (décalé) puis comme jeu d'un joueur en multijoueur (sa copie distante n'est pas touchée, le sien est décalé). Sans
  la correction, le banc s'arrête : « solo : zombie collé au cavalier pas décalé (0.000 case) ».

**Tests** :

- Hors jeu ✅ : `tests/sim_dbl.lua` (avec les vraies données), `tests/sim_lore.lua` et `tests/sim_mp.lua` passent ;
  `lint_mod` (tous les contrôles, `api` compris) : 0 erreur, 0 avertissement, 0 note (3 lignes marquées) ;
  `check_kahlua` : rien au-dessus de 200 locales ; mutations : 351 sur 351 attrapées (`tests/mutations_04.py`, dont 1
  pour la 0.10.3 ; celle de la version, qui visait encore la 0.10.1, mise à 0.10.3).
- En jeu (2026-12-07, 42.22.2, banc de pz-modkit 0.4.3 ; le vrai `Ride.nudgeZombie` appelé sur un vrai zombie posé
  exactement sur le joueur, l'état « en selle » mis à la main : un dragon monté et posé n'a pas été refait) :
  - **Solo** ✅ (`-debug`) : le zombie se dit distant (`isRemoteZombie()` = `true`, numéro en ligne -1), et il est
    décalé de 0,15 case ; avec la garde d'avant, il ne l'aurait pas été.
  - **Serveur dédié, deux joueurs** ✅ : chez l'admin, un zombie qu'il contrôle (`isRemoteZombie()` = `false`) est
    décalé de 0,15 case ; un zombie contrôlé par l'autre joueur (`true` chez l'admin) n'est pas touché. Aucune erreur
    du mod sur le serveur ni chez les deux joueurs.

## 0.10.2 — 2026-12-06 « Aussi en Argentine »

Un joueur dont le jeu est en espagnol d'Argentine voyait le mod en anglais. La langue « Español (Argentina) » du jeu
(`AR`) ne reprend pas l'espagnol d'elle-même : son `language.json` n'a pas de clé `base`, comme `ES_MX` et `ES_CL`,
que le mod recopie déjà. Il manquait le dossier `AR`. Trouvé par pz-modkit (`check_translations`), corrigé par son
outil `fix_translations`. Rien d'autre ne change, ni dans le monde ni dans une partie en cours.

- `Translate/AR/` : copie exacte de `ES` (11 fichiers), comme `ES_MX` et `ES_CL`.
- `DBL_Radio.lua` : `AR` dans `Radio.LANGS` : un serveur réglé en espagnol d'Argentine fait parler sa radio
  (fréquence des familles, bulletin d'urgence, Earl) en espagnol.
- `tests/sim_lore.lua` : `AR` contrôlé comme copie exacte de `ES` et lu par `Radio.parseJson` ; le nombre de langues
  affiché est compté (il était écrit « 8 »).
- README (langues), `docs/technique.md`, `docs/developper.md`, `docs/sources.md`, `workshop.txt`.

**Tests** :

- Hors jeu ✅ : `tests/sim_lore.lua`, `tests/sim_dbl.lua` et `tests/sim_mp.lua` passent.
- En jeu ⏳ : pas encore essayé avec un jeu en espagnol d'Argentine.

## 0.10.1 — 2026-12-06 « Une fois par passage »

Trois corrections, trouvées en essayant en jeu ce qui ne l'avait jamais été et en relisant la 0.10.0. Rien de neuf
à régler.

**Onguents du Creux : les bons ingrédients**
- La camomille séchée et le saindoux étaient comptés en portions de nourriture, pas en objets : une seule camomille
  entamée suffisait pour la fumée. Chaque ingrédient consommé compte maintenant en objets entiers
  (`flags[ItemCount]`) : 3 camomilles, 1 saindoux, 3 consoudes…
- La jarre d'argile de l'onguent au saindoux n'était pas retirée : elle restait dans l'inventaire, et l'onguent vide en
  rendait une autre. Elle est maintenant prise (vide) à la fabrication et rendue quand l'onguent est fini.
- Le mortier et le bol restent gardés.

**Écailles de mue : jamais en ville**
- Le jeu ajoute de lui-même des zones à tout objet de cueillette, y compris la ville, les parcs de mobile homes et les
  routes : l'écaille pouvait sortir en ville, contre ce que dit la doc. Le mod les retire de ses trois écailles juste
  avant que le jeu fasse ses tables (`onAddForageDefs`), sans toucher aux objets du jeu.

**Bulletin d'urgence : une fois par passage**
- Un sauvage qui se posait puis redécollait pendant son passage pouvait être annoncé une deuxième fois. Le même
  sauvage n'est plus redit tant qu'il n'est pas reparti au loin ; son passage suivant le sera.

**Tests en jeu** (2026-12-06, 42.22.2, `-debug`)
- ✅ Solo : les trois onguents fabriqués par la vraie fenêtre de fabrication du jeu prennent les bons objets ; le
  journal écrit « 12 removed: TownZone,TrailerPark,Nav,ForagingNav » ; plus d'écaille dans la table de ville, et la
  pièce d'or du jeu garde ses zones.
- ✅ Serveur dédié, réglé en espagnol : Earl et la ligne du bulletin en espagnol chez un joueur dont le jeu est en
  français, nom du secteur compris ; ligne dite une fois par passage (repos et redécollage pas redits, nouveau passage
  redit, puis un vrai bulletin sans ligne) ; onguents : mêmes objets chez le serveur et chez le joueur.
- ✅ Partie hébergée : les mêmes (sauf la langue).
- Trouvé : la langue d'un serveur dédié vient de Java (`-Duser.language=es -Duser.country=ES`), pas de son
  `options.ini`. Écrit dans `docs/multijoueur.md`.
- Vu aussi, en solo, ce qui manquait des versions précédentes : Earl les jours 4 à 11, la cassette tirée par le vrai
  butin du jeu (≈ 1 % par étagère de salon à Coalfield), un dragon trop nerveux puis calmé, sa fuite et son retour,
  la robe Pie calcaire, la nuit, les images 2D, la fiche. Détail : [docs/essais.md](docs/essais.md).
- ⏳ Une écaille et une cassette ramassées par un joueur dans le monde ; une partie sans mode debug ; deux
  ordinateurs.

**Hors jeu** : bancs solo, histoire et multijoueur OK ; 9 mutations de plus (350 en tout), toutes attrapées.

## 0.10.0 — 2026-12-06 « La radio du Creux »

La radio du jeu raconte les premiers jours. Sur la fréquence des familles, un vieil homme du Creux parle, puis lit
les noms, puis siffle, puis se tait. Le bulletin d'urgence du jeu signale les dragons sauvages qui sont vraiment
passés. Et une cassette vidéo de famille rejoint le butin. Une option nouvelle (28 en tout).

**La fréquence des familles, 27,2 MHz** (option *La radio du Creux*, cochée)
- Une chaîne de radio du mod (bande CB, catégorie amateur), comme la balise de Knox Visitor. Elle se reçoit sur les
  talkie-walkies Premium Technologies, tactique et de l'Armée américaine, le poste radio nomade de l'armée et les
  radioamateurs ; pas sur les postes FM.
- Earl Pruitt (né en 1938, le feuillet des Pruitt) y parle pendant les dix premiers jours de la partie. Jours 0 à 2 :
  trois émissions de nouvelles qui tournent, toutes les deux heures de 6 h à 22 h. Jours 3 à 6 : il lit le nom des
  familles, le sien en dernier. Jours 7 à 9 : son sifflet seul, toutes les trois heures. Ensuite, le silence.
- Si la fréquence est déjà prise par un autre mod, le mod ne la remplace pas et Earl se tait.

**Le bulletin d'urgence (AEBS)**
- Quand un dragon sauvage est vraiment passé (il entre en vol : passage, piqué, montée, atterrissage, décollage), le
  bulletin horaire suivant du jeu finit par une ligne de plus, s'il date de moins de 2 heures de jeu. La ligne est
  tirée parmi trois et donne le côté de la carte avec les noms de zone du bulletin du jeu : « Contact aérien de grande
  taille, secteur du nord-est. Non mécanique. Aucun transpondeur. »
- Une seule fois par passage. Une erreur dans cette ligne n'empêche jamais le bulletin du jeu.

**La cassette « Films de famille 1958-1966 »** (`DragonBloodline.DBL_FamilyFilms`)
- Une VHS maison comme celles du jeu (icône et modèle de `VHS_Home`) : dix images d'un film muet de famille, à
  regarder dans un magnétoscope branché sur une télé. Elle fait passer l'ennui comme les autres cassettes.
- Butin rare : salons des vieilles maisons de Coalfield (≈ 1 % par meuble), étagères des parcs de mobile homes
  (≈ 0,3 %), vitrine d'antiquités des prêteurs sur gages, souvenirs de famille (chances de `loot_chance.py`,
  préréglage Apocalypse).
- L'objet n'a pas de `MediaCategory` : le butin du jeu lui donnerait une cassette au hasard, ou le retirerait. Son
  `OnCreate` lui pose la cassette du mod, d'une catégorie à part (`DBL-VHS`) que le jeu ne tire jamais au hasard.

**Multijoueur** : le serveur seul diffuse.
- `DBL_RadioServer.lua` s'arrête chez un joueur. La chaîne, les émissions d'Earl et la ligne de l'AEBS sont faites
  sur le serveur, et le jeu envoie chaque ligne à tous les joueurs.
- La radio parle dans la langue du serveur (celle du jeu en solo). Un serveur dédié ou hébergé ne charge pas les
  traductions des mods (essai du 06/12/2026) : il lit alors lui-même nos fichiers `Translate/<langue>/IG_UI.json`
  (`getModFileReader`, `Radio.parseJson`). Une langue que le mod n'a pas : tout en anglais (`Radio.EN`, contrôlé mot
  pour mot contre `Translate/EN/IG_UI.json`), y compris le côté de la carte (`Radio.ZONE_EN`, les noms anglais du jeu) :
  jamais une ligne à moitié traduite.
- Chaque machine enregistre la cassette et la lit dans sa langue.

**Traductions** : 28 textes de radio et 12 de la cassette (`Recorded_Media.json`, nouveau) dans les 8 dossiers.
`check_translations.py` : 0 erreur. Le sifflet est écrit entre astérisques (`*deux notes sifflées…*`), comme les
descriptions des cassettes du jeu : entre `< >`, le contrôle le prenait pour une balise.

**Tests**
- Banc solo : scénario 15. Programme d'Earl heure par heure sur 13 jours (81 émissions, silence au jour 10), chaîne
  et option, fréquence prise, émission en cours pas coupée, fichier serveur arrêté chez un joueur, ligne de l'AEBS
  après un vrai passage (branché sur `DBL_Server.lua`), une seule fois, pas après 2 heures, option, côtés de la carte,
  sans bornes de carte, erreur rattrapée ; langue (jeu traduit avec « %1$s », serveur qui lit nos fichiers une seule
  fois, clé absente, langue inconnue, fichier illisible : jamais de ligne mélangée) ; cassette (entrée `RecMedia`,
  `OnCreate`).
- Banc multijoueur : scénario w (radio sur le serveur seul, cassette sur les deux machines, passage noté par le
  serveur seul). Le harnais connaît `OnLoadRadioScripts` et `OnInitRecordedMedia`.
- Banc de l'histoire : la cassette (objet VHS sans `MediaCategory`), `Radio.EN` = EN, les 28 clés dans les 8 langues,
  `Radio.parseJson` relit nos 8 `IG_UI.json` comme le banc (1 864 textes), `Radio.LANGS` = nos dossiers,
  `Radio.ZONE_EN` = les noms anglais du jeu, « %1 » dans chaque ligne de l'AEBS, pas de « [ » (balises du jeu), WHIPPOORWILL jamais nommé, mots interdits aussi
  dans les options et la cassette.
- Mutations : 23 de plus, dont 2 sur le banc multijoueur. Suite complète : 341 sur 341 attrapées.
- Tests en jeu (2026-12-06, 42.22.2, `-debug`, français) : solo ✅, serveur dédié ✅, partie hébergée ✅. Chaîne à
  27,2 MHz, Earl reçu sur un talkie-walkie, ligne de l'AEBS après un vrai passage de sauvage (heure de bulletin venue
  d'elle-même), cassette créée par le serveur, mise dans une télé et lue par les actions du jeu (10 lignes chez le
  joueur). Trouvé pendant l'essai et corrigé avant la version : sur les deux serveurs, Earl en anglais et une ligne de
  l'AEBS mélangée (« Low-altitude air activity, du centre sector. ») ; en solo, « secteur du nord-est$s » (le jeu rend
  « %1 » sous la forme « %1$s »). Revu en jeu après correction : tout en français. Pas vus ⏳ : une cassette trouvée
  dans un vrai meuble, les jours 3 à 9 d'Earl, un serveur dans une autre langue. Détail : [essais.md](docs/essais.md).

## 0.9.0 — 2026-12-06 « Le souffle qui cuit »

Le feu du dragon devient un outil, comme pour les familles du Creux : il cuit du coke, il mue, on le soigne avec les
onguents de Mémé, et le sifflet de la famille devient un vrai objet. Avec Knox Parachute, on peut sauter du dragon en
vol. Cinq options nouvelles (27 en tout), et une petite API pour les mods qui voudront se servir du feu d'un dragon.

**Souffle de cokerie** (option *Souffle de cokerie*, cochée)
- Menu du dragon posé > *Faire cuire du coke (8 charbons pour 4)* : 8 charbons de bois de l'inventaire, sacs compris
  (`Base.Charcoal` ou `Base.CharcoalCrafted`), donnent 4 cokes (`Base.Coke`), le rendement du four à dôme du jeu
  (`MakeCoke`). Cela coûte une charge de souffle, 5 % d'endurance et la faim d'un souffle, et demande le niveau 2 du
  Dressage de dragon. Action de 3 s ; +2 XP de Dressage.
- Le jet est court et bas, sans feu au sol, et il est montré à tous les joueurs proches, le propriétaire compris.
- Grisé avec la raison : moins de 8 charbons, souffle pas encore appris, dragon affamé, pas de charge.

**Écailles de mue** (option *Écailles de mue*, cochée) : une par robe (Rouille des collines, Noir de gouffre, Gris de
rivière, Pie calcaire)
- Votre dragon en perd une quand vous le caressez, s'il a un lien d'au moins 40 et la moitié de sa santé : une fois
  sur cinq, une par jour de jeu au plus (deux avec un lien de 80). « Ton dragon gronde doucement. Une écaille de mue
  tombe »
- Très rarement à la cueillette, dans les bois et les champs, comme les objets anciens du jeu (catégorie
  « Artifacts », chance 1). On n'y trouve que la Rouille, le Noir et le Gris, et seulement s'il y a des dragons
  sauvages (`DBL_Forage.lua`, événement du jeu `preAddItemDefs`).
- Aux reposoirs des sauvages (plus bas). Pour l'instant, c'est un souvenir et une matière pour les autres mods.

**Onguents du Creux** : trois recettes, avec des objets du jeu seulement, que tout le monde peut faire
- *Cataplasme d'argile du Creux* (Premiers soins 3, mortier) : 1 argile + 3 consoudes → +0,25 de santé à votre dragon.
- *Onguent au saindoux* (mortier) : 1 saindoux + 2 consoudes ou plantains + 1 jarre d'argile cuite → +0,15, trois
  usages ; la jarre revient vide.
- *Fumée de camomille* : 3 camomilles séchées + 1 charbon de bois, dans un bol gardé → humeur −20, nervosité deux fois
  plus courte.
- Menu du dragon > *Soigner* > l'onguent. Il faut 2 heures de jeu entre deux soins qui guérissent et 1 heure entre
  deux fumées. Chaque soin donne +1 de lien, et +1 XP de Dressage sur son propre dragon. Avec l'option *Nourrir le
  dragon d'un autre*, on peut aussi soigner le dragon d'un autre (ses entrées : Info, Nourrir, Soigner).

**Sifflet du Creux** (`DBL_HollowWhistle`, modèle du sifflet d'os du jeu)
- Le Dragonnier reçoit celui de sa famille avec la Lettre de Mémé. Un personnage d'avant la 0.9.0 le reçoit à la
  minute suivante.
- D'autres sifflets restent dans les maisons des familles : salons des vieilles maisons de bois près de Brandenburg,
  souvenirs de famille (greniers, placards, prêteurs sur gages), granges, affaires de chasse. Butin vérifié avec
  `pz_where.py`.
- Clic droit sur l'objet > *Siffler* : le Dragonnier appelle son dragon, comme avec la touche.
- Un survivant qui n'a jamais été présenté attire un dragon sauvage, qui pique sur lui (option *Le sifflet attire les
  sauvages* : *Jamais*, *En solo seulement* par défaut, *Toujours*). Cela arrive une fois par jour de jeu au plus,
  dehors seulement, et jamais si la chance d'attaque est 0. Sinon, « Rien ne répond ». Les voisins entendent le sifflet.

**Saut en parachute avec Knox Parachute** (option *Saut en parachute (Knox Parachute)*, cochée)
- Un cavalier qui porte un parachute plié de Knox Parachute peut sauter de son dragon en vol, à 3 étages au moins
  au-dessus du sol. Il saute avec la touche d'appel, ou avec clic droit > *Sauter (parachute)* à la place de
  *Descendre*. Plus bas, l'entrée est grisée (« Trop bas pour sauter : monte encore »).
- Le serveur libère la selle et le dragon repart à son nid (ou se pose doucement s'il porte un passager). Knox
  Parachute ouvre la voile comme pour toute chute. Rien ne change dans Knox Parachute.

**Reposoirs des sauvages** (option *Reposoirs des sauvages*, cochée)
- Un sauvage qui s'est posé et repart calmement laisse une fois sur trois, là où il s'est posé, des os (crâne de cerf,
  gros os). Une fois sur quatre, il y a aussi une écaille de mue de sa robe.
- Il n'y en a jamais en ville ni dans les parcs de mobile homes, ni deux à moins de 40 cases en 3 jours de jeu. Le
  serveur pose les objets au sol.

**Tertre** (option *Le dragon peut mourir*)
- Là où votre dragon est mort, son tombeau est noté. Six pierres en tertre (le cairn de pierres du jeu) dressées à
  moins de 3 cases dans les 30 jours font commencer le dragon suivant au lien 40 au lieu de 30 : « Le tertre est
  dressé. Le prochain dragon du Creux le saura ». À sa mort, le message le dit : « Six pierres en tertre, là où il
  est tombé : le Creux s'en souviendra »

**API pour les autres mods** (`DBL_API.lua`, `DragonBloodline.API`, version 1)
- `onBreath(fn)` ou `Events.OnDragonBreath.Add(fn)` : après chaque souffle, avec le dragon, le cavalier, le point visé
  et les cases qui prennent feu.
- `addBurnFilter(fn)` : une case protégée des vrais feux du souffle (la forge d'un autre mod).
- `dragonOf(player)` (copie en lecture seule), `useBreath(player, why)` (souffle « outil » du dragon posé),
  `giveItem(player, type, n)`, `scaleType(robe)`.
- Les fonctions écoutées tournent dans un pcall : l'erreur d'un autre mod ne casse pas le souffle. Chez un joueur en
  multijoueur, les fonctions du serveur répondent `nil` ou `false` (`useBreath` : `IGUI_DBL_ServerOnly`, traduit dans
  les 8 langues). Détail : [docs/developper.md](docs/developper.md).

**Multijoueur** : le serveur décide de tout.
- Il vérifie la distance, le propriétaire, les délais et les objets.
- Il retire les charbons et les onguents, chez lui et chez le joueur (`sendRemoveItemFromContainer`).
- Il crée les cokes et les écailles et les envoie au joueur (`sendAddItemToContainer`). Les usages de l'onguent sont
  synchronisés par `UseAndSync`. Son `UseDelta` vaut 0.33333334 (le flottant le plus proche de 1/3), pas 0.33 : le
  jeu renvoie les usages au joueur par le paquet ItemStats, qui tronque (`(int)(3 × 0,66) = 1`). Avec 0.33, le joueur
  voyait un usage de moins que le serveur après chaque soin (trouvé pendant l'essai sur serveur dédié).
- Le jet de la cokerie part à tous les joueurs proches.
- Le sifflet attire les sauvages seulement en solo par défaut.

**Icônes** : style « marque du Creux » (0.4) ; trois versions proposées sur une page de choix. En attendant le choix
⏳, les nouveaux objets montrent des icônes du jeu, comme ceux de la 0.8 : sifflet d'os, herbes écrasées (cataplasme),
jarre d'argile cuite (onguent au saindoux), camomille séchée (fumée), éclat de silex (écailles).

**Traductions** : 8 dossiers (EN, FR, ES, ES_CL, ES_MX, PTBR, RU, CN), `Recipes.json` nouveau partout.
`check_translations.py` : 0 erreur. En chinois, « écaille » s'écrit 鱗 (le caractère simplifié 鳞 manque aux polices
du jeu) et le lien se dit 感情, comme ailleurs dans le mod.

**Tests**
- Banc solo : scénario 14. Il couvre l'API, la cokerie, la mue, les onguents, le sifflet, le saut, les reposoirs
  (branchés sur le départ des sauvages), le tertre et la cueillette ; chaque refus est aussi forgé côté serveur. Les
  objets créés par le serveur (`AddItem(type)`) et les objets posés au sol sont maintenant simulés.
- Banc multijoueur : scénario v. Nouveaux stubs : vêtements portés, mods actifs, objets à usages et `UseAndSync`,
  zones de la carte, objets au sol, sprites.
- Banc de l'histoire (`sim_lore.lua`) : deux contrôles nouveaux. Chaque objet à usages doit survivre au calcul du
  paquet ItemStats (flottants 32 bits, troncature) pour chaque nombre d'usages. `DBL.VERSION` (envoyé dans « hello »)
  doit être égal à `modversion` de `mod.info` : il était resté à 0.8.0, corrigé.
- Mutations : 41 de plus, dont 11 sur le banc multijoueur et 2 sur le banc de l'histoire (onguent à 0.33,
  `DBL.VERSION` oublié). 11 anciennes mutations ont été précisées, parce que le code de la 0.9 reprend leurs lignes.
  `mod.info` est maintenant relié dans chaque copie. Suite complète : 318 sur 318 attrapées.
- `check_readme.py` : 0 erreur. Les chances du sifflet viennent de `loot_chance.py` (préréglage Apocalypse).
- Tests en jeu (2026-12-06, 42.22.2, `-debug`, avec Knox Parachute) : solo, serveur dédié et partie hébergée ✅,
  détail dans [docs/essais.md](docs/essais.md). Solo : menus, cokerie, trois onguents, mue, sifflet (un sauvage
  pique), saut, reposoir (et refus en ville), tertre. Serveur dédié : tout cela, avec ce que le serveur crée ou retire
  vu des deux côtés ; le sauvage appelé par le sifflet et la voile du sauteur sont vus par l'autre joueur. Partie
  hébergée : cokerie, onguent au saindoux, sifflet, saut. Pas vus ⏳ : les onguents fabriqués depuis le menu de
  fabrication, une écaille en cueillette, l'API utilisée par un autre mod.

## 0.8.0 — 2026-12-05 « Le Registre du Creux »

L'histoire ne se contredit plus, et elle s'enrichit : quatre familles, cinq papiers de plus, un souvenir, deux
conseils de chargement. Le métier s'appelle **Hollow Rider** en anglais (« Dragonnier » ne change pas). Une seule
règle de jeu nouvelle : après la mort de votre dragon (option *Le dragon peut mourir*), le suivant le dit.

**Dix contradictions corrigées** (page « Le feu qui cuit » du 05/12/2026, choix de l'auteur)
- C1 : blessé, le dragon s'enfuit « à son trou », plus « au Creux » (chaque famille a son trou ; le Creux est le
  vallon).
- C2 : conseil de chargement « Les dragons sauvages portent encore la selle de leur dernier cavalier. Personne n'est
  venu la leur ôter. »
- C3 : la Note du dossier BRAISE (« copie unique ») ne se trouve plus qu'au bunker de March Ridge. Les comptoirs de
  l'armée et les surplus ont la nouvelle **Fiche de renvoi du dossier BRAISE**.
- C4 : le Carnet du nid parle du trou des Sexton (« il ») ; Vieille-Rouille (« elle ») reste aux Pruitt.
- C5 : « la vache de la semaine » ; le reste, il le chasse (le dragon mange en jeu 1,5 à 2,5 kg de viande par jour).
- C6 : le repas : « Ton dragon roussit la viande, puis l'avale ».
- C7 : les feuillets nomment les **héritiers du sifflet** ; « tous nos enfants sont présentés, le sifflet ne passe
  qu'à un seul ».
- C8 : après la mort du dragon, le premier appel réussi dit « Un autre dragon du Creux a répondu à ton sifflet ». Le
  serveur note la mort (`store.lost[compte]`, `Server.flee`), marque le dragon suivant (`d.replaced`,
  `Server.ensureDragon`) et choisit le message (`H.call`).
- C9 : conseil de chargement « Au Creux, on ne refuse jamais une place à table, ni sur la selle. » (le passager).
- C10 : monter un sauvage : « Une bête du Creux te laisse passer. Elle ne porte que celui qu'elle a choisi. »
- Le conseil « Les dragonniers sifflent deux notes » devient « Chaque famille du Creux a son sifflet : deux notes,
  trois, ou une seule, longue. »

**Le Registre du Creux** (`DBL_Lore.lua`, `Lore.VARIANTS`)
- La « Page de Bible de famille » devient le **Feuillet du Registre du Creux**. Le serveur tire au hasard, à la
  création de l'objet, l'une des quatre familles : Pruitt (l'ancien texte, même identifiant : les pages déjà
  trouvées le gardent), Sexton (Noir de gouffre), Spurlock (Gris de rivière, la Salt River), Akers (Pie calcaire :
  « les pierres dorment au fond du trou, dans un nid de sable chaud »). Les dragons nommés sont des noms que votre
  dragon peut porter (le banc vérifie qu'ils suivent `IGUI_DBL_DragonName<n>` dans chaque langue).
- Un objet qui a déjà son imprimé le garde : la variante n'est jamais tirée deux fois.
- **Pont avec Knox Visitor** : si ce mod est actif (`getActivatedMods`), un Carnet du nid sur deux a la variante où
  « une lumière est tombée, loin derrière les collines » le soir du 4 juillet. Rien de plus, aucun mot d'ovni.

**Cinq papiers et un souvenir** (même fenêtre des imprimés, clic droit > *Inspecter*) ; icônes et modèles d'objets
du jeu pour l'instant
- Fiche de renvoi du dossier BRAISE (`DBL_EmberCopy`) : réserves de l'armée, salles de contrôle, surplus.
- Copie d'un acte de 1789 (`DBL_LandDeed`) : bureau du maire de West Point, bureau du shérif et salons du vieux
  Coalfield, souvenirs de famille. « Item : deux vaches par hiver, portées au trou du haut, à perpétuité. »
- Lettre d'un éditeur de Louisville (`DBL_PublisherLetter`, 1961) : qui a écrit le Manuel. L'infobulle des Manuels
  dit maintenant « Écrit par Ada Pruitt ». L'éditeur, « Hite & Barlow », est inventé (aucune maison réelle de ce
  nom, recherche du 05/12/2026).
- Page du livre de comptes de la forge (`DBL_FarrierLedger`, 1882) : forge du vieux Coalfield et forge
  d'aujourd'hui.
- Étiquette de sac de chaux (`DBL_LimeLabel`) : « Chaux du Creux », Pruitt & fils ; granges et remises de ferme.
- Courtepointe de Présentation (`DBL_ShowingQuilt`) : un souvenir sans texte (objet ordinaire, infobulle) ; chambres
  du vieux Coalfield, linge, souvenirs de famille.
- Butin vérifié avec `pz_where.py` et `loot_chance.py` : chaque liste est tirée par des pièces de la carte (la liste
  « histoire » des bibliothèques, presque jamais tirée, a été écartée).

**Hollow Rider** (anglais seulement) : métier, Manuels (« Hollow Rider's Manual »), options, touches, messages,
`mod.info`, README anglais, page Workshop. « the dragon rider » (nom commun) devient « the rider ». Les autres
langues gardent leur mot.

**Langues** : tous les textes nouveaux en FR, EN, ES (copié dans ES_MX et ES_CL), PTBR, RU, CN (CN : papiers en
anglais, comme avant). Glossaire du mod complété (§ 7).

**Bancs**
- `tests/sim_lore.lua` : 13 objets ; 13 imprimés (variantes comprises) mesurés sur leur feuille dans chaque langue ;
  6 conseils ; noms des dragons des feuillets ; tirage des variantes, variante gardée, carnet de Knox seulement avec
  Knox Visitor ; note BRAISE seulement au bunker ; règles de l'histoire (pas de magie, de virus expliqué, de mot
  d'ovni ni de légende amérindienne) en FR et EN.
- `tests/sim_dbl.lua` : après la mort du dragon, le message du nouveau dragon, une seule fois.
- `tests/mutations_04.py` : 10 mutations de plus (C8 : mort pas notée, dragon pas marqué, message habituel, marque
  jamais effacée ; variantes jamais tirées, imprimé retiré au second `onCreate`, carnet de Knox sans Knox Visitor,
  note BRAISE de retour dans les bureaux de l'armée, mot d'ovni, dragon du Registre hors des noms du mod).

Tests (2026-12-05) :
- ✅ bancs hors jeu : `sim_lore.lua`, `sim_dbl.lua` et `sim_mp.lua` OK ; mutations : 277 sur 277 attrapées (dont les 10 nouvelles) ; contrôle des traductions :
  0 erreur ; `check_readme.py` : 0 erreur.
- ✅ en jeu, solo (42.22.2, `-debug`, français, avec Knox Visitor) : 60 feuillets créés → Pruitt 14, Sexton 16,
  Spurlock 17, Akers 13 ; 30 carnets → 18 variantes de Knox ; les 11 imprimés nouveaux ou changés ouverts dans la
  fenêtre du jeu, texte entier sur la feuille, titres et noms en français ; la courtepointe sans imprimé ; C8 : « Ton
  dragon est mort », puis au rappel « Un autre dragon du Creux a répondu à ton sifflet », une seule fois (l'appel
  suivant : message habituel). Vu à la lecture et corrigé : dans les deux carnets, le « : » de « Si je ne remonte
  pas : » passait seul en début de ligne (virgule à la place).
- ✅ serveur dédié local (deux jeux sur le même Mac) : 20 papiers créés par le serveur dans l'inventaire du joueur
  arrivent chez lui avec la même variante (20 sur 20, dont 5 carnets de Knox sur 6) ; un feuillet Spurlock créé par
  le serveur s'ouvre chez le joueur avec son texte ; C8 : le serveur note la mort, crée le dragon suivant, et le
  joueur voit le message.
- ✅ partie hébergée : pareil (20 sur 20 ; C8, journal du serveur hébergé : « answers in place of the dead one »).
- ⏳ à deux sur deux ordinateurs ; icônes propres des nouveaux objets (icônes du jeu pour l'instant).

## 0.7.2 — 2026-12-05

En multijoueur, le premier message du jeu au serveur (« hello ») n'est plus perdu à la connexion. Rien ne change en
solo.

**Le premier « hello » perdu** ❌ → corrigé
- Vu à l'essai multijoueur local du 2026-12-05 avec la 0.7.1 (serveur dédié local et deux jeux sur un Mac). Le
  « hello » demande au serveur l'état des dragons, crée le dragon d'un nouveau Dragonnier et libère les sièges restés
  à son nom. Envoyé pendant la création du joueur (`OnCreatePlayer`), il n'arrivait jamais au serveur : 5 connexions
  sur 5. Il ne passait qu'au 2e essai, 5 s plus tard.
- Une première correction (envoi au premier tick), essayée en jeu le même jour, n'envoyait plus aucun « hello », ni
  chez J1 ni chez J2. Pendant l'écran « Cliquez pour commencer », les états des dragons (`st`) arrivent déjà, alors
  que `OnTick` ne tourne pas encore : ils marquaient le serveur comme « entendu » et arrêtaient les essais.
- Correction : le premier « hello » part au premier tick du jeu (`DBL_NetClient.lua`, `NC.onTick`), puis il est
  renvoyé toutes les 3 s (10 essais au plus ; avant : 5 s et 6 essais) tant que `snap`, la réponse du serveur, n'est
  pas arrivé. Les états `st` n'arrêtent plus les essais. Lignes du journal chez le joueur : `hello sent to the
  server`, puis `hello sent again (no answer yet), try …`.
- `DBL.VERSION`, envoyée dans « hello » et écrite par le serveur (`hello from … (mod …)`), disait encore 0.6.1 : elle
  dit 0.7.2.

**Vu à l'essai multijoueur local avec la 0.7.1** (2026-12-05, serveur dédié local et deux jeux sur un Mac) :
- ✅ connexion et reconnexion ; appel ; passager (lien d'au moins 60) ; vol ; souffle : 7 vrais feux, les mêmes chez
  les deux joueurs ; déconnexion en vol avec un passager : descente à la verticale, sans blessure ; griffe de
  défense (lien 80) : le zombie meurt sur le serveur et chez les deux joueurs ;
- ❌ le premier « hello » perdu et `DBL.VERSION` restée à 0.6.1 (corrigés ci-dessus).

**Banc multijoueur** (`tests/sim_mp.lua`, `tests/mp/`)
- Il modélise les deux comportements du vrai jeu vus à l'essai : une commande envoyée pendant `OnCreatePlayer` est
  perdue ; l'écran « Cliquez pour commencer » dure 0,5 s, pendant lesquelles les messages du serveur arrivent mais
  `OnTick` ne tourne pas.
- Nouveau contrôle au bilan : chaque arrivée d'un joueur (reconnexions comprises) a un « hello » reçu par le serveur
  et un `snap` en retour.
- L'ancien code (0.7.1) échoue au scénario (0) ; la première correction échoue au bilan (6 arrivées sans « hello ») ;
  la 0.7.2 passe.
- Le mod de référence et le mod d'autotest envoient eux aussi « hello » au premier tick. La mutation « cases 3 × 3 à
  floor(z) seulement » du mod de référence se lance avec la graine 1 au lieu de 5.

**README et docs**
- Sections « Multijoueur » et « Limites connues » (anglais et français) : l'essai local remplace « jamais essayé en
  jeu » ; la griffe qui défend sort de la liste « Pas encore vus en jeu » ; l'exemple d'installation parle de la 0.7.2.
- [docs/multijoueur.md](docs/multijoueur.md) : message `hello` (§ 4), banc (§ 8), état des tests et lignes du
  journal (§ 0) ; même état dans `essais.md`, `essais_0.6.md`, `technique.md`, `jeu.md`, `sources.md` et
  `developper.md`. `technique.md` et `essais_0.6.md` donnaient encore 53 Mo pour le mod : il pèse 97 Mo depuis la
  0.7.0.
- `tests/mp/LISEZMOI.md` : le banc 0.7.2 (commande perdue, « Cliquez pour commencer », contrôle du bilan, 96
  vérifications de l'autotest).
- **Page Workshop** (`mod/workshop.txt`) : la ligne de version parle de la 0.7.2 ; le multijoueur est « essayé sur un
  serveur dédié local avec deux jeux sur un ordinateur », plus « pas encore essayé sur un vrai serveur ».

Tests :
- ✅ bancs hors jeu : solo, histoire, multijoueur `--real` ;
- ✅ autotest du banc multijoueur (`--selftest`) : faux réseau (96 vérifications), mod de référence, 20 mutations sur
  20 attrapées ;
- ✅ 2 mutations de plus (`tests/mutations_04.py`) : le « hello » envoyé pendant `OnCreatePlayer` (attrapée au
  scénario 0) et le « hello » arrêté par les états reçus pendant « Cliquez pour commencer » (attrapée au bilan) ;
- ✅ toutes les mutations (`tests/mutations_04.py`), relancées sur la 0.7.2 : 267 sur 267 attrapées ;
- ✅ contrôle du README : 0 erreur ;
- ✅ vu en jeu (2026-12-05, l'après-midi, serveur dédié local et deux jeux sur un Mac, mods recopiés depuis `main`) :
  avant le clic sur « Cliquez pour commencer », J2 avait déjà reçu 2 états de dragon (la cause est confirmée). Après le
  clic, chaque jeu écrit `hello sent to the server` au premier tick, puis `snap received` 0,2 s (J1) et 0,7 s (J2)
  plus tard, sans renvoi. Le serveur écrit `hello from invite#4 (mod 0.7.2): dragon rider = true, own dragon #2` et
  `hello from admin#0 (mod 0.7.2)`. Aucune erreur Lua dans les journaux des deux jeux et du serveur.

## 0.7.1 — 2026-12-05

Les images de présentation montrent le dragon de la 0.7. Rien ne change dans le jeu : ni Lua, ni modèle, ni texture.

- **Dans le mod** : l'icône (`icon.png`), l'affiche (`poster.png`) et l'aperçu Workshop (`mod/preview.png`, 256 × 256,
  33 Ko), refaits par `make_assets.py`, même composition (ciel du soir, toits, cavalier, souffle de feu).
- **Images du README et des docs** (`docs/images/`) : bannière B (anglais et français), affiche, icône, dragon posé,
  vol et attaque animés, planche et animation des images 2D, les quatre robes, les quatre formes en vol et posées,
  fiche du dragon (français et anglais) ; et la planche `apercu_dragon3d.png` à la racine. Mêmes outils, mêmes
  cadrages : seul le dragon change. Les rendus sont un peu plus grands (le dragon de la 0.7 l'est de 2,8 %) ; la
  planche des robes passe de 1140 × 1004 à 1156 × 1032 pixels.
- **Outils** : `docs/outils/robes/robes.py mod` prend les quatre textures du mod (`prep` et `paint` repeignaient
  l'ancien dragon) ; `image_readme.py` lit la taille des rendus au lieu de la supposer. Commandes :
  [docs/developper.md](docs/developper.md).
- Les textes alternatifs du README restent justes : ils ne décrivent rien que le nouveau dragon n'ait plus.
- Bloc « Installer une version téléchargée sur GitHub » : l'exemple parle de la 0.7.1.

Tests :
- ✅ bancs hors jeu : solo (`real`), histoire (avec le contrôle des traductions), multijoueur `--real` ;
- mutations pas relancées : aucun fichier Lua ne change (265 sur 265 en 0.7.0) ;
- ✅ contrôle du README : 0 erreur ;
- ⏳ en jeu : l'icône et l'affiche dans le menu Mods.

## 0.7.0 — 2026-12-05

Le dragon plus beau : la version D (« silhouette lisse ») de la page de comparaison, choisie par le joueur sans
retouche. Rien ne change dans les règles du jeu ni dans la logique du code Lua : seules les données du modèle
(`DBL_ModelData*.lua`, `DBL_SpriteData*.lua`), écrites par les scripts, sont refaites.

**Le nouveau dragon**
- Le modèle de bocdagla est retravaillé dans Blender, sur le même squelette (les animations ne changent pas) :
  grandes cornes 30 % plus longues et collerette 20 % ; crête de piques sur le cou et la queue (rien sous la selle) ;
  bord des ailes festonné entre les doigts ; fer de lance au bout de la queue. Puis une subdivision lisse tout le
  corps (plus de facettes), et la moitié des triangles est retirée.
- 7 780 triangles par image au lieu de 3 292 (dragon 6 492, selle 1 288) ; 8 020 pour les formes.
- Textures 2048 × 1024 au lieu de 1024 × 512 (132 pixels par case sur la peau au lieu de 67) : les quatre robes sont
  repeintes, avec les mêmes palettes ; l'ombre douce, l'occlusion et le relief des écailles sont cuits par Blender
  (Cycles).
- Les trois formes gardent leurs cornes de la 0.6 (longueur ramenée corne par corne) et prennent la crête de piques.
  Le vieux bélier perd sa crête de peau, qui faisait double emploi avec les piques. Ses cornes enroulées ne croisent
  ni le cou, ni les piques, ni les pattes, sur aucune des 59 images (en 0.6.2, la patte avant passait à travers une
  corne dans une image de l'attaque). Seul défaut trouvé : la base de chaque grande corne, là où elle tourne, se
  replie un peu sur elle-même contre le crâne (14 paires de triangles par corne), invisible sur les gros
  plans.
- Le dragon est 2,8 % plus grand pour la même envergure de 8 cases (ailes lissées un peu moins larges). Selle au
  repos à 0,81 étage (0,80 avant). Les données Lua (selle, gueule, passager), les images 2D de secours et l'image de
  la fiche du dragon sont refaites pour les quatre formes.
- Le mod pèse **97,3 Mo** (53,0 Mo en 0.6.2) : 78,8 Mo de modèles 3D, 8,4 Mo de textures des robes.
- Le préchargement (236 modèles en au moins 4 s, `WARM_MS`) ne change pas : sa durée ne se mesure pas hors jeu.
- Les images de présentation (icône, affiche, aperçu, images du README) montrent encore le dragon de la 0.6 : elles
  seront refaites.

**Fabrication**
- `docs/outils/beau/fabriquer.py` lance les étapes Blender depuis le modèle de bocdagla du dépôt et écrit
  `sources/dragon_retravaille/` : le maillage et les cartes cuites, versionnés. `make_dragon3d.py` les lit sans
  Blender et refuse des cartes faites pour un autre atlas.
- `make_dragon3d.py --origine` redonne les fichiers de la 0.6.2 octet pour octet (140 sur 140).
- Détails : [docs/modele3d.md](docs/modele3d.md), commandes : [docs/developper.md](docs/developper.md).

**README**
- Nouveau bloc repliable « Installer une version téléchargée sur GitHub » (« Install a version downloaded from
  GitHub ») à la fin de la section Installer, comme dans les README de la série Knox.

Tests :
- ✅ bancs hors jeu : solo (`real`), histoire (avec le contrôle des traductions), multijoueur `--real`. Aucun
  contrôle ne compte les triangles ni la taille des fichiers : rien à changer ;
- ✅ formes : la forme habituelle refaite par `formes_dragon.py` redonne les 59 `.glb` du mod ; aucune couture
  ouverte ;
- ✅ mutations (`tests/mutations_04.py`), relancées sur la 0.7.0 : 265 sur 265 attrapées ;
- ✅ contrôle du README : 0 erreur ;
- ✅ vu en jeu (2026-12-05, solo, **sans `-debug`**) : le dragon est jugé bon par le joueur ; `console.txt` : aucune
  erreur du mod (journal de test décoché, donc pas de durée de préchargement) ;
- ⏳ en jeu, point par point ([docs/essais_0.7.md](docs/essais_0.7.md)) : durée du chargement, les 4 robes, selle
  et cavalier, souffle, images 2D
  ([docs/essais_0.7.md](docs/essais_0.7.md)).

## 0.6.2 — 2026-12-05

Trois retouches de texte trouvées à la relecture du README public. Rien ne change dans le jeu.

- **Info-bulle de l'option « Les dragonniers sont épargnés »**, dans les 8 dossiers de langue : elle parlait encore
  de l'ancien nom du trait (« la lignée des dragonniers », « the Dragon Rider Bloodline trait »). Elle nomme
  maintenant le trait **Présenté au Creux** et le métier **Dragonnier**, avec les mots du jeu dans chaque langue
  (trait, rasgo, traço, черта, 特质). C'est bien ce trait que l'option teste (`DBL.isRider`, `DBL_Core.lua`).
- **`DBL_LoreLoot.lua`** : un commentaire contenait un chemin de l'ordinateur de l'auteur. Il renvoie maintenant à
  `docs/ou-trouver.md`.
- **Page Workshop (`mod/workshop.txt`)** : le dragon mange la viande crue **ou cuite** (`DBL_Needs.lua`,
  `Needs.MEAT_TYPES`), pas seulement crue ; la ligne de version parle de la 0.6.2.

Tests :
- ✅ bancs hors jeu : solo (`real`), histoire (avec le contrôle des traductions), multijoueur `--real` ;
- ✅ mutations (`tests/mutations_04.py`), relancées sur la 0.6.2 : 265 sur 265 attrapées ;
- ✅ contrôle du README : 0 erreur ;
- ⏳ en jeu : l'info-bulle, sur la page d'options « Lignée du dragon » d'une nouvelle partie
  ([docs/essais_0.6.md](docs/essais_0.6.md)).

## 0.6.1 — 2026-12-04

Le dragon complet revient, et les taches noires sur le sol en vol haut disparaissent.

**Le dragon complet revient**
- La version allégée D de la 0.6.0, vue en jeu, faisait « des blocs de pixel ». La 0.6.1 reprend les modèles
  complets de la 0.5.3 : 3 292 triangles par image au lieu de 1 958, repos en 16 images et attaque en 11.
- La marche, jamais affichée, reste retirée. Le mod pèse 53,0 Mo (36,4 Mo en 0.6.0, 64,0 Mo en 0.5.3).
- Au démarrage, le jeu précharge 236 modèles du dragon (192 en 0.6.0).
- Les outils de l'allègement restent dans `docs/outils/leger/`, mais ne sont plus appliqués au mod.
- Un dragon plus beau qu'avant est en préparation : plusieurs versions sur une page de comparaison, au choix du
  joueur.

**Plus de taches noires sur le sol en vol haut** ❌ → corrigé
- Vu en jeu avec la 0.6.0 (vidéo du joueur) : au-dessus du 2e étage, des carrés noirs apparaissaient sur le sol
  autour du dragon.
- La cause est prouvée dans le code du jeu :
  - pour garder le cavalier visible, le mod crée des cases d'air vides autour de lui, à sa hauteur ;
  - le jeu traite une case d'étage comme un plafond quand il n'y a aucune case juste en dessous
    (`FBORenderCutaways$ChunkLevelData.calculateOccludingSquares`) ;
  - le sol caché par ce « plafond » n'est plus dessiné et reste noir (`FBORenderOcclusion.isOccluded`).
- Correction : quand le mod crée une case d'air à l'étage 2 ou plus, il remplit aussi la colonne en dessous jusqu'à
  l'étage 1 (`DBL_Ride.lua`, `fillBelow`). Ce sont des cases vides : elles ne bloquent rien et ne sont pas
  sauvegardées.

**Vu en jeu avec la 0.6.0** (2026-12-04, 19 h 41, partie A, solo, **sans `-debug`**, journal de test décoché ;
`console.txt` : aucune erreur du mod) :
- ✅ le dragon devient nerveux près des zombies ;
- ✅ le souffle ; la jauge d'endurance baisse ; le dragon se fatigue ;
- ❌ les taches noires au sol en vol haut (corrigées ci-dessus) ;
- ❌ le dragon allégé, trop anguleux (remplacé ci-dessus).

Tests :
- ✅ bancs hors jeu : solo (`real`), histoire, multijoueur `--real` ;
- ✅ nouveau contrôle du banc solo : chaque case d'air créée à l'étage 2 ou plus a une case en dessous (1 456 cases
  vérifiées, 0 sans case en dessous) ;
- ✅ 2 mutations de plus : la case d'air sans colonne en dessous, et la colonne arrêtée à l'étage juste en dessous.
  Les deux sont attrapées (276 à 287 cases sans case en dessous sans la correction).
- ✅ toutes les mutations (`tests/mutations_04.py`), relancées sur la version finale : 265 sur 265 attrapées.
- ✅ contrôle du README : 0 erreur ; contrôle des traductions : 0 erreur.
- ⏳ en jeu : voler haut au-dessus de la forêt et de la ville, regarder le dragon de près
  ([docs/essais_0.6.md](docs/essais_0.6.md)).

## 0.6.0 — 2026-12-04

La version « stable » : jouer sans mode debug, un mod plus léger, quatre langues de plus, et les corrections d'une
relecture complète. Rien de cette version n'a encore été vu en jeu ⏳ : la liste à cocher est dans
[docs/essais_0.6.md](docs/essais_0.6.md).

**Jouer sans mode debug**
- **Vol en solo sans `-debug`** : sans le mode debug, le jeu refuse au personnage le « passage à travers les murs »
  (vérifié dans le code du jeu : `PlayerCheats.isCheatAllowed`). Le mod coupe donc les collisions du personnage tant
  qu'il est en selle (`setCollidable(false)`), puis les lui rend quand il descend. Ce n'est pas une triche du jeu :
  plus de saut de clôture ni de choc contre un mur en vol bas.
- **Nouvelle option du joueur « Journal de test (console.txt) »** (Options > Mods > Lignée du dragon), décochée : le
  mod écrit ses lignes de test sans `-debug`, pour signaler un bug. Les erreurs du mod s'écrivent maintenant toujours
  dans `console.txt`.

**Un mod plus léger : 36,4 Mo au lieu de 64,0 Mo (−43 %)**
- L'animation de marche du dragon était fabriquée mais jamais affichée : ses 64 modèles 3D ne sont plus livrés.
- Les objets techniques qui portent les images du dragon 3D sont **cachés** : ils n'apparaissent plus dans la liste
  des objets du mode debug. Vérifié dans le code du jeu : cela ne change ni leur création ni le dessin du dragon.
- **Version « D », choisie sur la page de comparaison** :
  - maillage du dragon simplifié dans **Blender** (environ −40 % de triangles, symétrie gardée ; cornes, griffes,
    gueule, queue et selle protégées) ;
  - 8 images au lieu de 16 pour le repos, et 8 au lieu de 11 pour l'attaque ;
  - **le vol garde ses 20 images**.
- Au démarrage, le jeu précharge **192 modèles du dragon au lieu de 300**. C'est aussi moins de mémoire.
- Les outils et les fichiers Blender de cet allègement sont dans `docs/outils/leger/`. La version D se refait à
  l'identique, octet pour octet.

**Quatre langues de plus**
- Espagnol (aussi pour le Mexique et le Chili), portugais du Brésil, russe et chinois simplifié. Le nom et la
  description du mod sont traduits dans la liste des mods (français compris).
- En chinois, les 4 papiers de l'histoire restent en anglais : les polices des papiers du jeu n'ont pas de
  caractères chinois. Les noms du dragon restent aussi en anglais.
- Traductions faites avec l'aide d'une IA ; les corrections sont bienvenues.

**Corrections (relecture complète)**
- Images 2D (objets 3D décochés) : le dragon disparaissait quand il volait vers le nord (le « % » du Lua du jeu
  garde le signe).
- Manette : après la fiche du dragon, les boutons restaient bloqués.
- « Info » est grisée quand le dragon est trop loin pour sa fiche (5 cases).
- Fiche ouverte en selle : « Mets pied à terre » au lieu de « Ton dragon doit être posé ».
- Le cavalier ne tombe plus si son dragon disparaît en plein vol.
- Multijoueur : les moodles d'un dragon mort disparaissent. Les moodles du dragon ne s'affichent que pour le premier
  joueur d'un écran partagé, s'il est Dragonnier.
- Nourrir le dragon d'un autre ne donne plus d'XP de Dressage, comme l'annonce l'option.
- Moins de travail à chaque image : les zombies ne sont surveillés qu'en selle ; le serveur ne simule plus à chaque
  tic les dragons au nid.
- Serveur plus sûr : sol annoncé borné, « hello » répété sans effet sur les besoins, nom forgé trop long refusé.
- Moins de cases créées très haut en vol bas au-dessus d'un toit plat.
- L'état du dragon (faim, nervosité…) arrive au propriétaire au plus 0,25 s après la seconde d'attente.
  - Un premier essai de la relecture ne le comparait plus qu'une fois par seconde, ce qui ajoutait jusqu'à 1 s de
    retard.
  - Le banc multijoueur l'a vu sur 3 graines sur 12. Corrigé avant la sortie.
- Trois textes disaient faux, corrigés dans les 6 langues :
  - le moodle « Mal en point » : le dragon peut aussi mourir si l'option de partie le permet ;
  - la description de la compétence et celle de l'option d'XP : caresser et nourrir son dragon donnent aussi de l'XP.

**Documentation**
- README à jour : vol sans debug, journal de test, langues, XP, Manuels, sources, dragon allégé.
- Page Steam récrite (elle datait de la 0.3).
- Liste d'essais en jeu : [docs/essais_0.6.md](docs/essais_0.6.md).

Tests :
- ✅ bancs hors jeu :
  - solo (`real` et données d'essai), histoire et 8 dossiers de langue : OK ;
  - multijoueur `--real` : 20 graines sur 20 ;
  - multijoueur avec données d'essai : 8 graines ;
  - multijoueur, réseau lent (150 ms ± 100 ms) : 3 graines ;
  - `--selftest` : OK.
- ✅ contrôle des traductions : 0 erreur ; contrôle du README : 0 erreur.
- ✅ la version D refaite par `docs/outils/leger/versions_legeres.py verifier` est identique au mod (201 fichiers).
- ✅ mutations (`tests/mutations_04.py`), relancées sur la version finale : 263 sur 263 attrapées.
- Bancs adaptés :
  - 192 modèles préchargés attendus ;
  - la faim comparée à 0,001 près (une minute de jeu peut tomber pendant le contrôle) ;
  - vitesse du Gris à ±0,35 case/s (position lue entre deux images ; 16 graines mesurées de 14,28 à 14,69 pour
    14,49).
- ⏳ tout en jeu : [docs/essais_0.6.md](docs/essais_0.6.md) (partie solo sans debug d'abord, puis à deux).

**Premier essai en jeu de la 0.6.0** (2026-12-04, 19 h 27, nouvelle partie, solo, **avec `-debug`**, Dragonnier, avec
les 5 mods Knox ; `console.txt`). Aucune erreur du mod. Vu dans le journal :
- ✅ la 0.6.0 chargée : `hello … (mod 0.6.0)`, `preloading 192 dragon model frames`, aucune ligne `3D model item
  missing` ;
- ✅ le métier : trait et compétence trouvés, Lettre de Mémé donnée, dragon à robe Rouille, nid en 10967,9604 ;
- ✅ le sifflet (dragon venu de 100 cases, posé), un second sifflet dragon posé (« il est déjà là »), monter et
  descendre (3 fois) ;
- ✅ 5 vols de 11 à 37 s (et 3 petits sauts de 1 à 4 s) : cavalier tenu assis (descente laissée par le jeu entre 0,000 et 0,016 étage), jamais
  `rider was standing` ; montée au-dessus des toits (niveaux 2 et 4) ; atterrissages en douceur ;
- ✅ 3 souffles (1, 3, puis 0 zombie ; charges 2 → 0), feux dessinés au sol, pas de vrai incendie au niveau 2 ;
- ✅ caresser (lien 34), nourrir (lapin cru : faim 0,07 → 0,04, récompense × 0,30 car il n'avait presque pas faim),
  renommer ;
- ✅ XP de Dressage pour le sifflet, le souffle, le vol, l'atterrissage, la caresse et le repas ;
- ✅ brouillard épais (0,83) : le dragon pâli (opacité 0,54) ;
- un dragon sauvage passe sans attaquer le Dragonnier.

⏳ Encore à faire : toute la partie A **sans `-debug`** (collisions coupées en selle, murs, clôtures, endurance,
partie reprise en selle), la faim après une journée, la nervosité, le Manuel, les images 2D vers le nord, la nuit,
la robe Pie, une vieille partie, la manette, le multijoueur.

**Vu en jeu par hasard, avec la 0.5.3** (2026-12-04, partie d'essai de Knox Visitor, solo, `-debug`, personnage sans
le métier ; `console.txt`) :
- ✅ **attaque d'un dragon sauvage**, jamais vue avant : un Gris de rivière passe, voit le joueur à 29 cases (tirage 16
  sous 35 %), pique, griffe l'avant-bras droit, remonte puis repart vers son nid ; aucune erreur du mod
- ✅ dans un **brouillard épais** (0,82) : le dragon est pâli comme le reste (lumière 0,88, opacité 0,55)
- ✅ le soir, même monde rechargé : le même Gris voit le joueur à 29 cases (tirage 23 sous 35 %), pique et **crache
  du feu** à 2,5 m (haut du torse, main gauche), remonte puis repart ; le feu ne prend pas au sol ; aucune erreur du
  mod. Brûlures non vues : le joueur était en mode dieu.

## 0.5.3 — 2026-11-29

Après le test en jeu de la 0.5.2 (journal du joueur).

- **Plus d'erreur du jeu avec les zombies collés au cavalier** : posé au milieu des zombies, 54 lignes d'erreur
  `Forward Direction cannot be zero length vector` (`LungeState.execute` → `setForwardDirection`, 27 fois). Le cavalier
  n'a pas de collision (no-clip, pour voler) : un zombie qui l'attaque peut arriver exactement sur sa position, et son
  état « lunge » se tourne alors vers un vecteur nul. Un zombie contrôlé par ce jeu, à moins de 5 cm du cavalier ou du
  passager, est maintenant décalé de 15 cm sur le côté du dragon (`Events.OnZombieUpdate`, qui part après la mise à
  jour du zombie : corrigé pour l'image suivante). Une copie distante (multijoueur) n'est pas touchée.
- Banc solo : zombie posé sur le cavalier décalé ; copie distante et joueur à pied non touchés (la version sans le
  décalage y échoue).

**Test en jeu de la 0.5.2** (2026-11-29, solo, `-debug` ; `console.txt`) :
- ✅ partie sauvegardée en selle : la monture reprend au chargement (`ride resumed`)
- ✅ descendu puis remonté : plus de cavalier qui se relève (aucune ligne `rider was standing`)
- ✅ dragon posé au milieu des zombies : blessé jusqu'à 0 en environ 2 minutes, puis enfui à son nid pour 12 heures de
  jeu (« Il s'est enfui »), le cavalier posé au sol sans dégâts — comme prévu
- ❌ erreurs du jeu avec les zombies collés au cavalier (corrigé ici)

Tests :
- ✅ bancs hors jeu solo (`real` et données d'essai), multijoueur (`--real`), `--selftest`, histoire : OK
- Test en jeu de la 0.5.3 (2026-11-29, solo, `-debug`, nouveau personnage Dragonnier, robe Rouille ; `console.txt`) :
  - ✅ appel depuis le nid, monté, souffle (1 zombie enflammé), vol, posé environ 75 s au milieu des zombies, descendu
  - ✅ erreurs `LungeState` : **1** seule (contre 27 en 0.5.2), sans ligne de décalage au même moment : le zombie
    n'était déjà plus collé quand le mod regarde (juste après la mise à jour du zombie) ; cas d'une image, sans effet
  - ⏳ la fiche (Info) ; la faim ; le retour du dragon 12 heures après une fuite

## 0.5.2 — 2026-11-29

Après le test en jeu de la 0.5.1 : « le personnage s'est remis à marcher sur le dragon ».

- **Le cavalier reste assis** : descendu puis remonté une seconde plus tard, il se relevait sans fin (journal : `rider
  was standing: sat down again` 40 fois en 40 s) et « marchait » sur le dragon. Le jeu relève un personnage assis
  dès que `forceGetUp` **ou** `isMoving` est vrai (`media/actiongroups/player/sitonground/to_getup.xml`, vérifié), et
  `isMoving` est mis par la marche automatique du jeu (`PathFindBehavior2.update`, `IsoGameCharacter.pathToAux`) sans
  être remis à faux quand on l'annule. Avant de faire asseoir le cavalier (ou le passager), le mod annule maintenant le
  chemin en cours, coupe la marche automatique et remet `isMoving` et `forceGetUp` à faux, comme le jeu dans
  `ISSitOnGround` (`setAutoWalk(false)`).
- Journal : la ligne `rider was standing` dit maintenant l'état du personnage (`state`, `moving`, `forceGetUp`), pour
  comprendre tout de suite s'il se relève encore.
- Bancs : le faux jeu suit ces règles (un personnage qui « bouge » ne s'assoit pas et se relève) ; nouveau cas
  « remonter pendant une marche automatique » (la 0.5.1 y échoue : « assis false, moving true »).

**Test en jeu de la 0.5.1, suite** (2026-11-29, solo, `-debug` ; `console.txt`) :
- ✅ **Nourrir** : viande de lapin donnée, retirée par le serveur, faim −0,03, récompenses au prorata (× 0,30), lien
  34,4 ; +0,6 XP
- ✅ souffle : 6 zombies enflammés au plus (5 et 6), un zombie de trop éteint par les petites flammes ; vols, montée
  au-dessus d'un toit, atterrissages doux, un dragon sauvage posé non loin puis reparti
- ❌ cavalier qui se relève après une remontée rapide (corrigé ici)

Tests :
- ✅ bancs hors jeu solo (`real` et données d'essai), multijoueur (`--real`), `--selftest`, histoire : OK
- ⏳ en jeu : descendre et remonter tout de suite (et après « Aller ici ») : le cavalier reste assis ; la fiche (Info) ;
  la faim, les blessures, la nervosité

## 0.5.1 — 2026-11-29

Après le premier test en jeu de la 0.5.0 : « j'ai l'impression que le clic gauche ne fonctionne plus ; je ne vois pas
l'affichage habituel du clic gauche ».

- **Clic gauche rendu au monde** : la colonne des moodles du dragon (0.5.0) était un élément d'interface invisible de
  la taille de tout l'écran du joueur. Le jeu donne un clic d'abord à l'élément d'interface sous la souris
  (`UIManager.updateMouseButtons` → `isOverElement` → `onConsumeMouseButtonDown`, vérifié dans le code du jeu 42.22.2) :
  le clic gauche dans le monde ne marchait plus, même colonne cachée. L'élément se place maintenant autour de ses seules
  icônes à chaque image (comme les moodles du jeu, un clic sur une icône reste à elle), et se range hors de l'écran
  (1 × 1) quand la colonne n'a rien à montrer ; la bulle d'aide et le nom sont dessinés autour, le survol est calculé à
  la main.
- Banc solo : le cadre de l'élément doit rester petit quand la colonne se montre, et hors de l'écran quand elle est
  cachée (la version 0.5.0 y échoue : « 1920x1080 en 0,0 »). Les autres mods relus : aucun élément d'interface de ce
  genre.

**Test en jeu de la 0.5.0** (2026-11-29, solo, `-debug`, nouveau personnage Dragonnier ; `console.txt`) :
- ✅ aucune erreur ; dragon du personnage créé à son nid, robe Noir de gouffre ; 300 modèles préchargés en 4 s
- ❌ clic gauche dans le monde bloqué (corrigé ici)

Tests :
- ✅ bancs hors jeu solo (`real` et données d'essai), multijoueur (`--real`), `--selftest`, histoire : OK
- Test en jeu de la 0.5.1 (2026-11-29, solo, `-debug`, nouveau personnage Dragonnier ; `console.txt`) :
  - ✅ aucune erreur ; dragon du personnage : Gris de rivière (forme Élancé) ; appel depuis le nid, posé, monté,
    43 s de vol, 3 souffles (charges 2, 1, 0), atterrissage doux (+3 XP), descente
  - ✅ **Caresser** : réponse du serveur « ok », lien 30 → 33, humeur 0, +2 XP de Dressage
  - ✅ le clic gauche dans le monde marche de nouveau ; les icônes « Écailles » de la colonne des moodles s'affichent
    (confirmé par le joueur)
  - ⏳ la fiche (Info) ; nourrir, faim, blessures, nervosité

## 0.5.0 — 2026-11-29

**Ton dragon comme un animal** : la partie « dragon » de la progression (choix 2C) et ses besoins (choix 3B), suite du
[plan 0.5](docs/plan_0.5.md). Le joueur a demandé de commencer la 0.5 et la testera plus tard. Mécanique écrite par un
agent, interface choisie par le joueur sur trois pages de variantes (fiche **B** avec des barres, en vol **C + A** :
colonne d'« humeurs » du dragon dans le coin et ligne colorée au-dessus du cavalier, icônes style **« Écailles »**),
puis relecture neuve (15 points, dont un bloquant, tous corrigés).

- **Quatre besoins**, décidés par le serveur (les dragons sauvages n'en ont pas) :
  - **lien** (par compte, 0 à 100 ; 30 pour un dragon neuf, 60 pour un dragon d'une partie 0.4) : monte en le
    nourrissant (au prorata de la viande), en le caressant (une fois par heure de jeu), en volant et en brûlant des
    zombies ensemble ; baisse s'il est affamé, négligé ou brûlé par ses propres feux. Sous 20, il ignore le sifflet une
    fois sur deux ; à 40, endurance 10 % plus longue ; à 60, il accepte un passager (avec le niveau 4) ; à 80, il arrive
    2 fois plus vite et griffe le zombie collé à son cavalier, en selle ou à pied à côté de lui ;
  - **faim** (temps de jeu, vol, souffle) : au-dessus de la moitié, endurance limitée à 75 % ; très affamé, il ne souffle
    plus et ne décolle plus ; on le nourrit de viande (valeur nutritive du jeu) ;
  - **santé** : posé, les zombies collés le blessent (5 zombies : environ 2 minutes réelles) ; guérit au repos ; blessé,
    plus lent ; à 0, il s'enfuit au nid 12 heures de jeu (option « Le dragon peut mourir », décochée) ;
  - **humeur** : zombies autour (10 zombies : nerveux en environ 2 min 30 réelles), faim, blessures, absence ; nerveux, il
    vient moins vite ; très nerveux, il refuse d'être monté 10 minutes de jeu.
  - Multijoueur : le dragon d'un joueur déconnecté est figé ; au nid, il chasse un peu seul (faim plafonnée à la moitié).
- **Caractère des robes** : Rouille calme, Noir ombrageux (tranquille la nuit), Gris docile (lien × 1,5), Pie robuste
  (guérit 2 fois plus vite).
- **Menu clic droit** sur ton dragon posé : Info, Caresser, Nourrir > tes viandes, Renommer (grisés avec la raison) ;
  actions chronométrées ; le serveur retire la viande ; XP de Dressage. Option « Nourrir le dragon d'un autre ».
- **Fiche du dragon** (Info) : barres colorées (lien, satiété, santé, calme, endurance, souffle) ; des mots pour un
  cavalier débutant, des chiffres dès le niveau 3, le caractère de la robe au niveau 5.
- **En vol** : une colonne d'icônes « Écailles » du dragon à côté des humeurs du personnage, seulement quand un besoin
  pose problème, avec bulle d'aide (4 s d'office pour la manette) ; ligne au-dessus du cavalier colorée par morceau.
- **6 options** : faim, dégâts, lien (× 1), « Le dragon peut mourir », humeur, nourrir le dragon d'un autre.
- **Corrigé par la relecture** : la viande était refusée presque toujours (numéros d'objets du jeu au-delà de 10
  millions) ; conserves de viande ouvertes acceptées ; récompenses d'un repas sans rapport avec la viande ; entrée de
  menu manquante ; dragon affamé pendant la déconnexion ; zombies trop punitifs ; états recalculés différemment chez le
  joueur ; et d'autres points mineurs.

Tests :
- ✅ bancs hors jeu : solo (`real` et données d'essai, scénarios 11 et 12), multijoueur (`--real`, scénario s), `--selftest`,
  histoire : OK ; 243 versions cassées sur 243 attrapées ; numéros d'objets réalistes dans les bancs
- ⏳ en jeu (le joueur testera plus tard) : nourrir et caresser (animation, durée, viande retirée), la fiche (barres,
  boutons, manette), la colonne d'icônes (place, taille, écran partagé, clics), la ligne colorée, la faim sur une journée
  de jeu, la fuite au nid, une partie 0.4.3 chargée en 0.5.0 (lien 60), la griffe (lignes `claw:` du journal), le
  multijoueur

## 0.4.3 — 2026-11-29

**Une forme 3D par robe.** Le joueur : « les modèles 3D devraient être différents aussi ». Un agent a fait 3 formes par
robe en déformant le modèle du mod (proportions des os, cornes, crête, échelle ; mêmes UV), vérifiées sur les 75 images
d'animation et rendues sur une capture du jeu (page de choix privée) ; choix du joueur : **Massif des gouffres** pour le
Noir, **Élancé** pour le Gris, **Vieux bélier** pour la Pie ; la Rouille garde la forme actuelle
([recherche 13](docs/recherche/13_robes.md) § 9).

- Noir de gouffre, Massif des gouffres : tronc très épais, cou court, grosses cornes de buffle, 12 % plus grand.
- Gris de rivière, Élancé : cou et queue de héron, ailes longues et étroites (9 cases d'envergure), tête fine.
- Pie calcaire, Vieux bélier : cornes enroulées, collerette de pointes, crête usée.
- La selle est refaite à taille humaine sur chaque corps (mêmes UV : les textures des robes restent justes) ; le
  cavalier, le passager (assis sur un point du dos propre à chaque forme, il ne flotte plus au-dessus), la gueule (le
  souffle part de la gueule de chaque forme) et les hauteurs du serveur (posé, plafond, descente, toits) suivent la forme.
- Images 2D de secours par forme, avec la couleur de la robe.
- 3 × 75 modèles 3D de plus, tous préchargés : le mod passe de 18 à 62 Mo. Option « Robes » décochée : tout comme avant.
- Outil `docs/outils/formes_dragon.py` : refait les 450 fichiers des formes à l'identique et vérifie que la forme
  actuelle ne change pas (75 .glb identiques octet pour octet).
- À savoir : la portée du souffle compte maintenant depuis la gueule (l'Élancé crache un peu plus loin : +0,4 case posé,
  +0,6 en vol) ; la selle plus haute du Massif lui donne +0,13 case de portée posé.

Tests :
- ✅ bancs hors jeu : solo (`real` et données d'essai, scénario 10 étendu aux formes), multijoueur (`--real`, nouveau
  scénario r : chaque joueur voit la bonne forme, passager sur son point, souffle depuis la gueule), `--selftest`,
  histoire : OK ; 95 versions cassées sur 95 attrapées
- ⏳ en jeu : temps de préchargement et mémoire (225 modèles de plus), pas d'icône dans le ciel, les trois formes
  affichées, jambes du cavalier sur le Massif, passager sur chaque dos, flammes depuis la gueule de l'Élancé, images 2D,
  option décochée et partie 0.4.2 inchangées

## 0.4.2 — 2026-11-29

**Plusieurs types de dragons : les robes.** Demande du joueur : « vu qu'il peut y avoir plusieurs dragons dans le jeu,
il faudrait plusieurs types de dragons ». Choix du joueur : les robes changent les couleurs **et** les
caractéristiques ; la robe est tirée au hasard, la Pie calcaire est rare. Un agent a peint et rendu 3 versions de
chaque robe, posées sur une capture du jeu (page de choix privée) : le joueur a choisi **R1, N3, G1, P3**
([recherche 13](docs/recherche/13_robes.md)).

- **Quatre robes**, tirées par le serveur à la naissance de chaque dragon (le sien comme les sauvages) :
  - Rouille des collines (40 %, R1 : le dragon d'avant) : endurance qui baisse 20 % moins vite ;
  - Noir de gouffre (30 %, N3 : noir brun, ventre ocre, marques de braise éteinte) : souffle avec 15 % de portée et
    un zombie de plus, endurance 10 % plus courte ;
  - Gris de rivière (25 %, G1 : gris ardoise, ventre clair) : 15 % plus rapide, endurance 10 % plus courte ;
  - Pie calcaire (5 %, P3 : couverture blanche tachetée) : une charge de souffle de plus (4).
  Chaque caractéristique est appliquée chez le joueur et vérifiée par le serveur.
- Robe affichée dans le texte du dragon monté (« Suie (Noir de gouffre)  -  endurance … ») et dans « Renommer ».
- Même modèle 3D pour toutes : une texture par robe (300 modèles de script, tous préchargés). Images 2D de secours
  (option 3D du jeu coupée) : Rouille pour toutes.
- Option « Robes des dragons » (cochée par défaut ; décochée : tous Rouille, sans différence, comme en 0.4.1).
  Parties d'avant : un dragon sans robe devient Rouille (le joueur garde le dragon qu'il connaît).
- Le code est prêt pour une **forme 3D par robe** (demandée ensuite par le joueur ; formes choisies sur une autre page :
  Massif des gouffres, Élancé, Vieux bélier) : elles viendront en 0.4.3.
- Corrigé en chemin : en solo, un zombie enflammé par le souffle et debout sur une petite flamme d'un souffle
  précédent était éteint (présent depuis la 0.4.0) ; un angle de 360° renvoyé au dessin du dragon ramené à 0.

Tests :
- ✅ bancs hors jeu : solo (`real` et données d'essai, scénario 10), multijoueur (`--real`, scénario q), `--selftest`,
  histoire : OK ; 81 versions cassées sur 81 attrapées ; 20 000 tirages : 40,3 / 30,2 / 24,8 / 4,8 %
- ⏳ en jeu : les couleurs des robes (les Noirs la nuit), pas d'icône dans le ciel au préchargement, temps de
  préchargement, le texte du dragon monté, l'option décochée, le multijoueur

## 0.4.1 — 2026-11-29

Après le test en jeu de la 0.4.0 (capture d'écran du joueur) : le texte au-dessus du cavalier s'affichait
« Suie ? endurance 80 % ? feu 1/3 ».

- **Texte du dragon monté** : le séparateur « · » était écrit dans le code Lua ; le jeu affiche « ? » pour un
  caractère non ASCII d'une chaîne du code (les textes accentués des traductions, eux, s'affichent bien). Séparateur
  ASCII « - » : « Suie  -  endurance 80 %  -  feu 1/3 ».
- Banc de l'histoire : nouvelle vérification, aucun caractère non ASCII dans les chaînes du code Lua du mod (la
  version cassée de la 0.4.0 y échoue). Les autres mods (Knox Parachute, Plasma Saber, Retro Ray Gun) relus : aucun.
- Question du joueur, « pourquoi j'ai vu un autre dragon ? » : c'est un dragon sauvage (option « Dragons
  sauvages », 1 par défaut ; journal : `new dragon #2 wild=true`, `dragon #2 away -> pass`, puis `pass -> away`
  une minute plus tard). Il passe à découvert, n'attaque pas un Dragonnier (option « Les dragonniers sont
  épargnés ») et ne se monte plus depuis la 0.4.

Tests :
- ✅ bancs hors jeu solo, multijoueur et histoire : OK
- ✅ en jeu (capture de la 0.4.0) : le texte affiche le nom choisi (« Suie »), l'endurance et les charges ; le
  séparateur reste à revoir en 0.4.1 ⏳

## 0.4.0 — 2026-11-29

**L'univers du dragon, première partie.** Demande du joueur : « améliorer le lore du dragon ; il pourrait avoir des
caractéristiques un peu comme les autres animaux, avec une genre de compétence à acquérir ; le dragon est tellement
cheaté que 4 points ce n'est pas cher ; mets plusieurs agents ». Quatre recherches
([08](docs/recherche/08_animaux_du_jeu.md) animaux du jeu, [09](docs/recherche/09_competence_et_cout_du_trait.md)
compétence et coût des traits, [10](docs/recherche/10_dragon_actuel_equilibrage.md) le dragon de la 0.3.2 et ses
abus, [11](docs/recherche/11_univers_histoire.md) l'univers), puis une page de choix (quatre choix, trois versions
chacun) : le joueur a choisi **1C, 2C, 3B, 4B** ([plan](docs/plan_0.4.md)). Deux agents ont écrit la mécanique et
l'histoire en parallèle, un troisième trois styles d'icônes (choix du joueur : objets « Marque du Creux », métier
« tête grise », [recherche 12](docs/recherche/12_icones.md)) ; puis une relecture neuve (10 problèmes, tous corrigés).

- **Métier « Dragonnier »** (−8 points, comme Vétéran) : il donne le trait, renommé « Présenté au Creux », +2 en
  Dressage de dragon et +1 en Élevage. Le trait ne se choisit plus seul ; un personnage qui l'avait le garde (et
  reçoit une fois le niveau 2 de départ).
- **Compétence « Dressage de dragon »** (`media/perks.txt`, catégorie Activités agricoles, 0 à 10) : XP donnée par
  le serveur en volant, en enflammant des zombies (4 au plus par souffle), en atterrissant en douceur, en appelant
  son dragon ; gardée en réserve en multijoueur quand le joueur est en plein ciel (le jeu refuse l'XP à un joueur
  hors du monde) et versée dès qu'il y revient. Paliers : 2 étages au début, 3 au niveau 1, le souffle au niveau 2,
  la course au niveau 3, 5 étages et le passager au niveau 4, les vrais incendies au niveau 5, 7 étages au niveau 7,
  souffle plus fréquent au niveau 8 ; vérifiés aussi par le serveur. Option « Progression » décochée : tout comme au
  niveau 10.
- **Ton dragon** : un seul par compte, avec un nom tiré au hasard (30 noms, FR et EN) qu'on peut changer (clic droit
  > Renommer) ; il rentre à son nid au lieu de disparaître et revient de là quand on siffle (100 cases au plus) ;
  seul son propriétaire le monte (un passager derrière lui) ; les dragons sauvages ne se montent plus. Parties 0.3 :
  le dragon de famille qu'on montait est adopté ; en multijoueur, jamais par le numéro en ligne d'un autre.
- **Endurance en vol** : environ 5 minutes de vol au début (moins vite vidée avec le niveau), montée et course × 2,
  souffle −5 % ; avertissement à 25 %, atterrissage forcé à 0 (le serveur le fait descendre), pas de décollage sous
  30 % ; remonte posé ou au nid. Pourcentage affiché au-dessus du cavalier.
- **Souffle à charges** : 3 charges, une de plus toutes les 20 minutes de jeu ; délai de 6 s, 4 s puis 3 s selon le
  niveau ; 6 zombies enflammés au plus par souffle (petites flammes au sol comprises) ; jamais un zombie sous un toit
  ou dans un bâtiment ; direction du souffle vérifiée par le serveur.
- **Histoire « Les Familles du Creux »** : Lettre de Mémé donnée au Dragonnier à sa création (elle nomme son dragon,
  dans la langue de chaque joueur), Page de Bible de famille, Carnet du nid, Note du dossier BRAISE (à lire avec
  « Inspecter ») ; Manuel du dragonnier vol. 1 à 3 (livres de compétence, niveaux 3-4, 5-6, 7-8, × 5, 8, 12) ;
  butin rare (Coalfield, fermes, armée, bunker de March Ridge, librairies) ; 4 conseils d'écran de chargement.
- **Options** : Progression, XP du Dressage de dragon, multiplicateur d'XP du jeu pour la compétence (obligatoire),
  charges et recharge du souffle, zombies par souffle, objets de l'histoire dans le butin.
- **Multijoueur** : le serveur décide du niveau, de l'XP, de l'endurance, des charges, du propriétaire, du nom, du
  sol sous le dragon et des objets donnés ; nouveaux messages (`docs/multijoueur.md` § 11).
- **Corrigé en chemin** : le cône des vrais incendies sautait des cases quand le cap était en diagonale (un arbre droit
  devant ne brûlait pas).
- README mis à jour (devenir Dragonnier, compétence, ton dragon, endurance, souffle, histoire, où trouver les objets
  avec les chances, sources) ; outils des icônes dans `docs/outils/icones/`.

Tests :
- ✅ bancs hors jeu : solo (`real` et données d'essai, nouveaux scénarios 6 à 9), multijoueur (`--real`, scénarios j à p,
  graines 1 à 12, latences hautes), `--selftest`, histoire (`tests/sim_lore.lua`) : OK ; 51 versions cassées sur 51
  attrapées (`tests/mutations_04.py`) ; `check_readme.py` : 0 erreur
- Test en jeu du 2026-11-29 (42.22.2, solo, `-debug`, nouveau personnage Dragonnier ; `console.txt`) :
  - ✅ aucune erreur ; la compétence `DBL_DragonHandling` est chargée par le jeu ; personnage au niveau 2
  - ✅ à la création : son dragon créé à son nid (100 cases) et la Lettre de Mémé donnée avec le nom de ce dragon
  - ✅ appel depuis le nid (100 cases), posé, monté ; 50 s de vol jusqu'à z = 3,8 ; montée au-dessus d'un toit
  - ✅ XP donnée par le serveur : +2 l'appel, +1 toutes les 10 s de vol, +3 l'atterrissage en douceur, +1 et +3 pour
    les zombies brûlés
  - ✅ souffle au niveau 2 : 3 charges (2, 1, 0), une revenue un peu moins d'une minute réelle plus tard ; sans vrai
    incendie (niveau 5 pas atteint) ; 1 puis 3 zombies enflammés ; endurance 92 → 74 %, remontée à 86 % posé
  - ✅ renommer son dragon (réponse du serveur « ok »)
  - Remarque : en solo, le journal dit « 0 set on fire here » : c'est le serveur (même machine) qui enflamme ; ce
    compteur ne sert qu'en multijoueur
- ⏳ en jeu, à tester :
  - l'écran de création (icône et description du métier), la lecture de la Lettre de Mémé, la compétence dans la
    fenêtre des compétences (à confirmer par le joueur)
  - les paliers (altitude, souffle, passager) et la montée de niveau en volant ; aucune erreur si l'administrateur
    coupe le multiplicateur global d'XP
  - l'endurance (avertissement, atterrissage forcé), les charges du souffle, 6 zombies au plus, rien sous un toit
  - renommer son dragon ; le dragon qui rentre au nid et revient au sifflet
  - lire les objets de l'histoire ; un Manuel du dragonnier
  - une partie de la 0.3 chargée en 0.4 ; le multijoueur

## 0.3.2 — 2026-11-29

**Le joueur monté reste visible en plein ciel.** Trouvé avec Knox Parachute (test en jeu du 2026-11-29 : au-dessus
de la rue, on ne voyait que la voile, pas le parachutiste) ; même règle du jeu pour le cavalier, que le dragon
peut monter jusqu'à 7 étages (journal du test de la 0.3.1 : 20 s de vol à z = 5,28).

- Cause (code du jeu 42.22.2) : le jeu ne dessine un personnage que si **sa case** est à l'écran, et il place
  cette case à l'écran à l'étage de la case (`FBORenderCell.renderPlayer` → `IsoObject.isOnScreen` →
  `IsoGridSquare.IsOnScreen`). Au-dessus d'un champ ou d'une rue, il n'y a pas de case à l'étage du cavalier : sa
  case est celle du sol (`IsoMovingObject.setCurrentSquareFromPosition` descend jusqu'à la première case qui
  existe), plusieurs étages plus bas à l'écran. La caméra suit le cavalier : haut dans le ciel, en zoom rapproché,
  cette case sort de l'image et le cavalier n'est plus dessiné. Probablement une partie du « personnage qui
  disparaît de temps en temps » du test de la 0.2.2 (l'autre partie, le toit, est corrigée en 0.2.3). Près d'un
  toit, la case descendue pouvait aussi être celle d'une pièce sous le toit.
- Correction (`Ride.keepVisible`, à chaque image) : des cases vides sont créées autour du siège du joueur monté
  de ce jeu (cavalier ou passager), à son étage et là où il sera dans 0,25 s, avec le même `ensureSquares` que
  pour les joueurs montés des autres (0.3.0). Le vol ne change pas (le cavalier est tenu sur la selle).
- `DBL.VERSION` (envoyée au serveur dans « hello ») était restée à 0.3.0 en 0.3.1 : maintenant 0.3.2.
- Journal : `air squares created around this player in flight: N (z=…)`, toutes les 10 s au plus.
- Bancs : le banc solo crée maintenant des cases (`createNewGridSquare`) et prend la case du joueur comme le jeu
  (la première qui existe en dessous) ; nouvelle vérification « cavalier dessiné chez lui » : sans la
  correction, sa case est jusqu'à 6,3 étages sous lui (620 images). Banc multijoueur : même vérification pour le
  cavalier et le passager (vol) et pour le passager resté seul (déconnexion du cavalier) ; mod de référence mis à
  jour. Pas de version cassée de plus dans l'autotest : chaque client y crée déjà des cases autour de l'autre
  joueur monté, à 0,6 case, ce qui couvre aussi le sien ; c'est le banc solo qui attrape ce défaut.

Tests :
- ✅ bancs hors jeu solo (`real` et données d'essai), multijoueur (`--real`) et `--selftest` : OK
- Test en jeu du 2026-11-29 (42.22.2, solo, `-debug`, de jour ; `console.txt`) :
  - ✅ aucune erreur ; dragon appelé de 70 cases, posé, monté ; 3 min de vol jusqu'à z = 5,42 ; montée
    automatique au-dessus des toits (`feet must clear level 3`) ; posé et descendu sans dégâts
  - ✅ cases créées autour du cavalier en vol (`air squares created …`) : 1 874 en 3 min de vol
  - ✅ souffle : vrais feux sur l'herbe, des maisons (rez-de-chaussée et toits), 2 à 4 zombies enflammés par souffle
  - ✅ le cavalier reste visible en vol haut (confirmé par le joueur)
  - ⏳ le passager en multijoueur
  - Remarque : environ 600 cases créées par minute de vol ; coût en mémoire ⏳ à surveiller (on pourrait n'en
    créer qu'au-dessus de 2 étages du sol, ou une seule case au lieu de 3 × 3)

## 0.3.1 — 2026-11-28

Demande du joueur : « la qualité du dragon n'est pas top, il dénote beaucoup dans le décor de Project Zomboid »
(plusieurs agents). Trois agents : mesure du style des modèles du jeu (couleurs, texture, ombrage), recherche
de meilleurs modèles de dragon sous licence libre, nouvelle texture du modèle actuel.

- **Texture peinte** (nouveau `dragon_peinture.py`, appelé par `make_dragon3d.py`) au lieu de 16 bandes de
  couleur unie : dépliage UV neuf (le modèle d'origine n'en avait pas d'utilisable), 1024 × 512, écailles
  rouille et sang séché ternis, ventre ocre en plaques, membranes plus sombres veinées, cornes et griffes
  couleur os sale, poussière vers le bas, usure claire sur les arêtes, occlusion ambiante cuite.
- **Ombrage lissé** par groupe (peau 80°, os des ailes 70°, cornes et griffes 45°, membranes 30°) : plus de
  facettes de « papier plié » sur le corps.
- **Selle patinée** (cuir grainé, acier terni, tapis bleu passé) ; ses normales pointaient vers l'intérieur
  (le dessus ne recevait que la lumière ambiante en jeu) : corrigé.
- Couleurs calées sur l'éclairage des objets 3D du jeu (`ItemModelRenderer.DoRender` : 0,4 × lumière de la case
  + 0,375 × lumière d'en haut, sans reflet) et sur une photo d'écran du test 0.2.1.
- Inchangés : les 75 images, les noms d'objets et de modèles, l'échelle, l'orientation, les points de selle et de
  gueule (`DBL_ModelData.lua` identique octet pour octet). Modèles : 9,4 → 12,3 Mo (sommets dédoublés aux bords
  des îlots ; triangles inchangés) ; images 2D de secours en PNG à palette.
- Icône, affiche, aperçu et images du README régénérés.
- Pour plus tard (recherche : modèles candidats) : « European Dragon » de Regina Cachoa (CC BY 4.0, peint à la
  main) serait un vrai saut de qualité (cou, tête, ailes, pattes), mais demande un compte Sketchfab pour le
  télécharger et une passe de décimation.

Tests :
- ✅ bancs hors jeu solo (`real`) et multijoueur : OK
- Test en jeu du 2026-11-28 (42.22.2, solo, `-debug`, de jour ; `console.txt` et l'avis du joueur) :
  - ✅ aucune erreur du mod ; les 75 modèles préchargés en 4 s
  - ✅ « le dragon s'affiche bien, les couleurs sont mieux » : texture dans le bon sens (pas de bandes), mieux
    intégrée au décor
  - ✅ vol jusqu'à 7 étages, cavalier tenu sur la selle (jamais debout) ; montée automatique au-dessus d'un toit
    (`roof ahead or below: feet must clear level 3`), jamais « dans un bâtiment » (corrections 0.2.2 et 0.2.3)
  - ✅ vrais incendies du souffle sur arbres, murs, herbe, et deux maisons (toit + pièce sous le toit) ; petites
    flammes au sol éteintes à la sauvegarde
  - ⏳ de nuit et dans le brouillard, attaque d'un dragon sauvage, multijoueur

## 0.3.0 — 2026-11-28

**Multijoueur**, à la demande du joueur : sur un serveur (dédié ou « Héberger »), tout le monde voit les mêmes
dragons, et **n'importe quel joueur** (sans le trait) peut monter **derrière un dragonnier** comme passager.
Travail fait par plusieurs agents : trois recherches dans le code du jeu 42.22.2
([05](docs/recherche/05_mp_reseau.md), [06](docs/recherche/06_mp_vol_anticheat.md),
[07](docs/recherche/07_mp_effets.md)), un plan ([docs/multijoueur.md](docs/multijoueur.md)), une réalisation,
un banc d'essai multijoueur écrit séparément, sans voir la réalisation, puis une relecture par un agent neuf.

- **Le serveur fait voler les dragons libres** (sauvages, appelés, posés) dans son `OnTick` (10 Hz) et envoie
  leur état aux joueurs proches (4 fois par seconde et à chaque changement) ; chaque joueur affiche une copie
  lissée (prédiction avec la vitesse, rattrapage en 0,3 s). Code partagé : `DBL_Sim.lua` (simulation pour
  plusieurs joueurs), `DBL_Net.lua` (messages, appel direct en solo), `server/DBL_Server.lua`,
  `client/DBL_NetClient.lua`.
- **Le dragon monté est piloté par l'ordinateur du dragonnier** (aucun délai sur les touches) ; il envoie sa
  position 10 fois par seconde (2 au sol) ; le serveur vérifie (bon joueur, saut plausible, débit) et relaie.
- **Passager** : flèche gauche ou clic droit « Monter derrière le dragonnier » quand le dragon est posé avec
  son dragonnier en selle ; assis derrière la selle, déplacements bloqués comme le cavalier ; il descend quand
  le dragon est posé, ou en même temps que le dragonnier. Si le dragonnier se déconnecte ou meurt en vol, le
  serveur pose le dragon avec le passager, qui descend sans dégâts.
- **Joueurs montés vus par les autres** : le jeu efface chez les autres un joueur qui est sur une case
  inexistante (`PlayerPacket.processClient`, vérifié), et il n'y a pas de cases en plein ciel. Chaque
  ordinateur crée donc des cases vides sur le trajet des joueurs montés qu'il voit, les tient sur leur siège
  et leur donne la pose du cavalier (la variable d'animation n'est pas synchronisée par le jeu).
- **Blessures des dragons sur le serveur** (le jeu efface en moins de 2 s une blessure posée par un client),
  puis `sendDamage` ; le renversement et le texte se font chez la victime.
- **Souffle** : vrais incendies allumés par le serveur (cibles choisies par le dragonnier, vérifiées) ;
  flammes, lumières et sons chez chaque joueur proche ; chaque ordinateur enflamme les zombies qu'il gère
  (`isRemoteZombie`). Petites flammes au sol cosmétiques : solo seulement.
- **Sons** joués en local en multijoueur (`playSoundImpl`) : `playSound` est relayé aux voisins par le jeu et
  s'entendrait en double.
- Un dragon sauvage vise le joueur à découvert le plus proche (un joueur à l'abri tout près ne cache plus les
  autres) ; si la victime d'un piqué quitte la partie ou meurt, il renonce au lieu de frapper un autre joueur.
- Relecture par un agent neuf (aucun appel au jeu inexistant, solo identique) ; corrigé ensuite :
  - vitesse plafonnée à 15 cases/s en multijoueur : avec l'option « Vitesse de vol » au-dessus de 1,6 (et la
    course), l'anti-triche « Speed » du jeu (20 cases/s) aurait expulsé le dragonnier et le passager ;
  - le serveur libère le siège d'un dragonnier qui n'envoie plus rien pendant 8 s (sinon, siège pris à jamais
    et passager suspendu si l'« abort » se perdait) ;
  - flèche gauche d'un joueur sans le trait : monter derrière un dragonnier passe avant « monter sur un dragon
    posé » (qui lui répondait « pas de la lignée ») ;
  - zombies enflammés par les autres joueurs : propagation du feu bloquée par le serveur pendant 6 s autour de
    l'impact ;
  - un état reçu après le retrait d'un dragon ne recrée plus un dragon figé en l'air ;
  - la protection « retour en jeu en plein ciel » ne touche plus que les joueurs sauvegardés sur un dragon ;
  - en solo, la liste des dragons retirés ne grossit plus.
- Le no-clip est remis à chaque image de vol (un serveur peut le couper) ; jamais `sendPlayerExtraInfo`, ni
  god mode forcé, ni `teleportTo` (anti-triche).
- Un joueur qui revient en jeu sauvegardé en plein ciel, sans dragon, est reposé au sol sans dégâts.
- Nouvelles traductions (FR, EN) : monter derrière le dragonnier, siège pris, pas de dragonnier, etc.
- Bancs d'essai : `tests/sim_dbl.lua` (solo) inchangé et vert ; nouveau `tests/sim_mp.lua` (un serveur et trois
  joueurs, chacun dans son propre Lua, faux réseau qui suit les règles du jeu ; `--selftest` le vérifie
  lui-même). Corrigés pendant la réalisation grâce aux essais hors jeu : le dragon appelé qui se posait près du
  mauvais joueur, des copies en retard de 2 cases, le dragonnier qui disparaissait chez les autres en montée
  ou en descente, et (banc multijoueur) un joueur en voiture qui cachait au dragon sauvage un joueur dehors.

Tests :
- ✅ banc solo avec les vrais fichiers et avec les données de test : OK (résultats identiques à la 0.2.3)
- ✅ banc multijoueur : tous les scénarios sur 12 tirages, latence 0 à 260 ms, données de test et vraies
  (et 8 tirages après les corrections de la relecture)
- ⏳ en jeu (partie hébergée, puis un 2e ordinateur) : voir README « Multijoueur » ; à vérifier d'abord : le
  passager et le dragonnier sont visibles chez les autres en plein ciel, à la bonne hauteur, assis ; pas de
  dégâts de chute ; les blessures d'un dragon sauvage restent ; les incendies brûlent chez tous

## 0.2.3 — 2026-11-28

Après le test de la 0.2.2 : le cavalier disparaissait et le toit s'effaçait au-dessus d'un grand bâtiment ;
demande du joueur : le feu doit brûler maisons, bâtiments et arbres.

- **Le dragon passe au-dessus des toits.** Cause, vue dans le journal et la vidéo : un toit en pente n'est pas
  un sol pour le jeu (`TreatAsSolidFloor`), le dragon pouvait donc voler à hauteur du toit (cavalier à
  z = 3,37 au-dessus d'un toit à l'étage 3). Le jeu croyait alors le cavalier dans le bâtiment : il retirait
  le toit autour de lui, ou le dessinait par-dessus le cavalier, qui disparaissait. Maintenant, à chaque
  image, le mod cherche le plus haut étage occupé sous le cavalier, sous la tête du dragon et sur le trajet
  de la prochaine seconde ; les pieds du dragon passent un étage au-dessus. Il monte tout seul (5 étages/s)
  et freine s'il est déjà à hauteur du toit. On ne peut ni descendre dans un toit, ni descendre du dragon
  au-dessus (« Pose-toi d'abord »), sauf sur un toit plat. Au-dessus d'un grand bâtiment, l'altitude peut
  dépasser 7 étages.
- **Le souffle du cavalier brûle bâtiments et arbres.** Nouvelle option de partie « Le souffle brûle
  bâtiments et arbres » (cochée par défaut), qui remplace « Le souffle met le feu au sol » (décochée par
  défaut, seulement le point visé). Dans le cône du souffle, au plus 4 vrais feux du jeu
  (`IsoFireManager.StartFire`, comme l'outil « allumer un feu » du mode debug), au plus près de l'impact,
  0,35 s après le souffle : d'abord les bâtiments (le toit, pour que le feu se voie, et l'étage sous le toit,
  pour qu'il brûle l'intérieur), puis les arbres, les murs, et ce qui brûle seul (herbe). Le reste est le
  feu du jeu : propagation selon l'option « Propagation du feu », murs, toits, sols et meubles brûlés, arbres
  calcinés (`IsoGridSquare.BurnWalls`). Jamais à moins de 2,5 cases du cavalier. Les dragons sauvages n'en
  allument pas. Une partie existante prend la valeur par défaut (le jeu ignore l'ancienne option,
  `SandboxOptions.load`).
- Nouvelles lignes de journal pour le prochain test : `roof ahead or below: feet must clear level N`,
  `breath set real fires: roof x,y,z ; building … ; tree …`, `rider square is inside a building at …`.
- Banc d'essai : un bâtiment de 2 étages avec un toit en pente et un arbre ; nouveau scénario (survol du toit :
  pieds du dragon jamais sous l'étage 3 ; descente et pied à terre refusés au-dessus ; souffle sur le
  bâtiment : toit et étage en feu, rien près du cavalier ; arbre en feu ; option décochée : aucun feu).

Tests :
- ✅ banc d'essai hors jeu avec les vrais fichiers : OK
- ⏳ en jeu : survoler une maison et un grand bâtiment (le toit reste, le cavalier reste visible, le dragon
  monte avant le bâtiment) ; souffle sur une maison et sur des arbres (ils brûlent) ; se poser à côté d'une
  maison et en descendre

Tests de la 0.2.2 (2026-11-28, jeu 42.22.2, solo, `-debug`, de jour, sans brouillard ; `console.txt` et deux
vidéos de l'utilisateur) :
- ✅ aucune erreur du mod ; aucune ligne `rider was standing` : le cavalier reste assis en dirigeant, en
  tournant et en crachant du feu (vidéo)
- ✅ souffle sur une foule : jusqu'à 5 zombies enflammés par souffle, 1 à 5 petites flammes au sol
- ❌ au-dessus d'un grand bâtiment, le cavalier n'est plus visible (selle vide) et le jeu retire par moments
  le toit autour de lui : le dragon volait à hauteur du toit (corrigé en 0.2.3)
- ❌ demande : le souffle ne brûle ni les maisons ni les arbres (ajouté en 0.2.3)
- ⏳ demande : transporter un autre joueur en plus du dragonnier

## 0.2.2 — 2026-11-28

Correction après le premier test en jeu de la 0.2 (0.2.1, voir ses tests ci-dessous).

- **Le cavalier ne se lève plus en plein vol.** En 0.2.1, il se mettait par moments debout sur le dragon.
  Cause, vérifiée dans le jeu : un personnage assis se relève dès qu'une touche de déplacement est enfoncée
  (`PlayerSitOnGroundState.execute` : `IsoPlayer.pressedMovement` → variable `forceGetUp` →
  `sitonground-sitting/to_getup.xml`), et ces touches dirigent le dragon. `setIgnoreMovement` ne suffit pas
  (`pressedMovement` ne le regarde pas, et le jeu le remet à false quand le personnage se relève). Le mod
  appelle maintenant aussi `setBlockMovement(true)` en selle (retiré en descendant, à la mort, ou si le
  dragon disparaît), le remet toutes les demi-secondes avec `setIgnoreMovement(true)`, et refait asseoir le
  cavalier s'il s'est quand même relevé. Le mod lit les touches lui-même (`isKeyDown`) : le pilotage ne
  change pas.
- Nouvelle ligne de journal pour le prochain test : `rider was standing: sat down again (xN)` (première fois,
  puis toutes les 20 fois).
- Banc d'essai : il applique maintenant la règle du jeu (assis + touche de déplacement → debout, sauf
  déplacements bloqués) et vérifie que le cavalier reste assis en dirigeant le dragon. Sans la correction,
  il échoue sur ce point.

Tests :
- ✅ banc d'essai hors jeu avec les vrais fichiers : OK (et échoue sans la correction)
- ⏳ en jeu : le cavalier reste assis en tournant, en accélérant, en montant et en descendant ; aucune ligne
  `rider was standing` dans `console.txt`

Tests de la 0.2.1 (2026-11-28, jeu 42.22.2, solo, `-debug`, de jour : lumière 0,82, pas de brouillard ;
Retro Ray Gun et Plasma Saber aussi chargés ; `console.txt` et deux vidéos de l'utilisateur) :
- ✅ aucune erreur du mod dans `console.txt`
- ✅ préchargement des 75 modèles : `model frames preloaded (2296 draws in 4.0 s)` ; aucune icône d'objet dans
  le ciel sur les vidéos
- ✅ dragon appelé (venu de 70 cases), posé (selle à 0,8 étage), monté ; vol jusqu'à 7,8 étages, posé puis
  reparti ; le cavalier est tenu sur la selle (chute du jeu au plus 0,017 étage par image, rattrapée)
- ✅ dragon en vrai 3D dessiné par le jeu, bien orienté (la tête devant, le souffle sort de la gueule), ailes
  qui battent, selle visible, taille correcte par rapport aux maisons
- ✅ cavalier assis dans la selle avec la pose de conducteur… la plupart du temps
- ❌ … mais il se met par moments debout sur le dragon en vol (corrigé en 0.2.2)
- ✅ souffle de feu : jet de flammes depuis la gueule, fumée, 1 à 4 petits feux au sol par souffle (puis
  éteints), jusqu'à 3 zombies enflammés par souffle ; au plus 182 quads par image et 6 lumières à la fois
- ✅ les bâtiments passent devant le dragon : derrière un toit proche (rendu transparent par le jeu près du
  joueur), la partie cachée du dragon est pâlie
- ⏳ nuit et brouillard, attaque d'un dragon sauvage, descente du dragon (pas faite pendant ce test), pattes
  au sol quand il est posé (pas filmé), sons, reprise d'une partie sauvegardée en vol, partie sans `-debug`

## 0.2.1 — 2026-11-28

Corrections de textes trouvées par la passe de documentation (skill `pz-mod-docs`, quatre agents et un
relecteur, README refait). Aucun changement de comportement.

- Option « Heures entre deux passages » : « 4 = environ 15 minutes réelles » (et non 10) — la journée dure
  1 h 30 par défaut dans le jeu 42.22 (`DayLength = 4`, `Sandbox/Apocalypse.lua`).
- Option « Vitesse de vol » : environ 12,6 cases/s avec la touche de course (7 × 1,8), et non 12.
- Touches d'altitude renommées « Dragon : prendre de l'altitude » / « Dragon : perdre de l'altitude » (on les
  confondait avec monter sur le dragon et en descendre) ; les touches enregistrées ne changent pas.
- Crédit du modèle de bocdagla complété dans `CREDITS.txt` et la description Workshop : lien vers la licence
  CC BY (exigé par la licence) et mention que l'icône, l'affiche et l'aperçu sont des rendus du modèle.
- Description Workshop : nom exact de l'option du jeu (« Display 3D Items »), ligne « Mod ID » retirée (le jeu
  l'ajoute lui-même).
- Commentaires du code mis à jour (`make_dragon3d.py`, nom de l'option du jeu).

Tests :
- ✅ JSON des traductions valides ; banc d'essai hors jeu avec les vrais fichiers : OK
- ⏳ test en jeu (voir la 0.2.0)

## 0.2.0 — 2026-11-27

À la demande du joueur : un rendu « au top » avec un vrai modèle 3D de dragon si possible, un feu bien
plus beau, une selle et une queue qui bouge. Travail fait par plusieurs agents : quatre recherches
(dans [docs/recherche/](docs/recherche/README.md)), puis trois réalisations en parallèle (modèle 3D,
affichage et cavalier, feu), regroupées ici.

- **Dragon en vrai 3D**, dessiné par le jeu (`Render3DItem` dans `RenderOpaqueObjectsInWorld`, comme le
  bouchon de pêche) : lumière du jeu, nuit, brouillard, caché par les bâtiments. Modèle « Low Poly Dragon
  Model 3D » de bocdagla (CC BY, crédité dans CREDITS.txt, le README et la page Workshop), repeint en rouge
  (ventre doré, ailes rouge foncé, cornes ivoire).
- **Animations** : vol (20 images), plané (2), décollage (10, joué à l'envers pour se poser), repos (16),
  marche (16), attaque (11) ; chaque image est un modèle immobile `.glb` (75 au total) porté par un objet
  caché. La queue ondule en vol et balaie au repos, le cou bouge, le corps suit les battements d'ailes.
  Rotation continue (plus de 8 directions). Les modèles sont préchargés hors de l'écran au début.
- **Selle** : tapis à bordure dorée, siège en cuir, sangles à boucles, étriers, sacoches ; elle suit le dos
  à chaque image.
- **Cavalier** : posé sur la selle de l'image affichée (il suit le mouvement du dos), tourné comme le
  dragon, dans la pose du conducteur de voiture (`Bob_IdleDriving`, mains en avant comme sur des rênes)
  grâce à des nœuds d'animation du mod (variable `DBL_Riding`). Plus d'images trouées : la profondeur du
  jeu gère qui cache qui.
- **Souffle de feu** refait : jet de flammes animées en mélange additif qui suit la gueule, traits de
  feu, braises qui retombent, fumée, lueur et anneau à l'impact, flammes du jeu au sol ; vraies lumières
  orange du jeu le long du jet (au plus 6) ; 1 à 3 petits feux au sol de 4 à 8 s qui ne se propagent pas
  (nouvelle option « petites flammes au sol », oui par défaut), éteints avant chaque sauvegarde ; les
  zombies enflammés ne propagent plus le feu ; sons du jeu ajoutés (allumage, impact).
- **Secours 2D** quand l'option du jeu « Objets au sol en 3D » est décochée : images du même dragon
  (8 directions ; vol, plané, repos, décollage).
- Ombre au sol seulement quand le dragon est à plus d'un étage du sol.
- Nouveaux scripts : `make_dragon3d.py` (remplace `make_dragon.py`), `make_fire.py` ; `make_assets.py`
  utilise le nouveau modèle pour l'icône et l'affiche.

Tests :
- ✅ chaque `.glb` relu et vérifié par le script ; données Lua chargées par Lua 5.5
- ✅ banc d'essai hors jeu avec les vrais fichiers (`lua tests/sim_dbl.lua … real`), plusieurs passages :
  cavalier sur la selle de l'image 3D dessinée (961 images sur 961), mouvement de la selle suivi
  (± 0,025 étage), cap continu ; option 3D décochée : images 2D, cavalier sur leur selle ; animations
  dessinées : vol, plané, décollage, repos, attaque ; souffle : au plus 202 images de feu par image
  (budget 320), au plus 6 lumières, feux au sol éteints (après 10 s, à la sauvegarde, au rechargement),
  mode additif toujours rendu ; 5 zombies enflammés sans propagation
- ⏳ test en jeu, à vérifier d'abord : le dragon regarde dans le sens du vol (sinon `yawSign` ou
  `yawOffsetDeg` dans DBL_ModelData.lua), ses pieds touchent le sol au repos, sa taille (~8 cases
  d'envergure), ses couleurs ; préchargement (lignes « 3D: preloading » / « preloaded », pas d'icône de
  sac dans le ciel) ; brouillard, nuit, caché par les bâtiments ; pose et position du cavalier, montée et
  descente ; souffle (lueur, lumière au sol, flammes du jeu, petits feux qui s'éteignent, sauvegarde
  pendant un feu) ; attaque d'un dragon sauvage ; sons ; performances

## 0.1.1 — 2026-11-27

Suite au test de la 0.1.0 : dragon posé, le cavalier était dessiné environ 1 m trop bas (le trou en forme
de cavalier montrait le décor, le personnage apparaissait en dessous) ; le dragon restait net et vif dans
un brouillard épais.

Cause trouvée dans le code du jeu : le jeu met à jour les personnages (dont la chute) APRÈS l'événement
OnPlayerUpdate, puis déclenche OnTick, puis dessine (IngameState : IsoWorld.update → onTick → dessin).
La 0.1.0 remettait le cavalier sur la selle dans OnPlayerUpdate : la chute du jeu passait ensuite. En vol, le
cavalier paraissait bien placé : sans doute parce que le jeu ne le fait pas tomber sans sol juste dessous
(à confirmer par la ligne de test « rider pinned »).
L'outil de vol du mode debug du jeu remet la hauteur dans OnTick, comme le fait maintenant le mod.

- Le cavalier est remis sur la selle dans OnTick (après la chute calculée par le jeu, juste avant
  l'affichage), et aussi avant sa mise à jour ; la vitesse de chute est remise à zéro à chaque image.
- La nuit, le dragon et son ombre s'assombrissent (lumière du jour du jeu) ; dans le brouillard, ils
  deviennent un peu transparents (jusqu'à 45 % visibles dans le brouillard le plus épais).
- Lignes de test : « rider pinned: game fall drop max … » (de combien le jeu fait descendre le cavalier,
  toutes les 5 s) et « weather: daylight … fog … » (une fois par heure de jeu).

Tests :
- ✅ simulation Lua hors jeu : le jeu simulé fait tomber le cavalier de 0,3 étage à chaque mise à jour ;
  au moment du dessin, il est bien sur la selle (vérifié à chaque image), en vol comme posé
- ⏳ test en jeu

## 0.1.0 — 2026-11-27

Première version.

- Trait **Lignée de dragonniers** (4 points) : seuls ces personnages peuvent appeler et monter un dragon ;
  les dragons ne les attaquent pas (option).
- **Dragons sauvages** : passent au-dessus de la région du joueur (1 dragon, un passage toutes les
  4 heures de jeu en moyenne) ; s'ils repèrent un personnage à découvert à moins de 30 cases, ils peuvent
  piquer sur lui (35 %) : griffes (1 ou 2 blessures, sans infection, chute) ou feu (1 à 3 brûlures).
  À l'abri (bâtiment, véhicule), le dragon renonce. Un passage sur 4, le dragon se pose un moment ; il
  attaque qui s'approche à moins de 6 cases (sauf la lignée).
- **Appel** (flèche gauche ou clic droit, dehors) : un dragon arrive et se pose à côté du dragonnier.
- **Vol** : touches de déplacement du jeu pour diriger (course = plus vite), flèches haut / bas pour
  l'altitude (jusqu'à 7 étages), flèche droite pour le souffle de feu (enflamme les zombies devant),
  descendre jusqu'au sol pour se poser, flèche gauche pour descendre du dragon. Le vol reprend après le
  chargement d'une partie sauvegardée en l'air.
- Dragon rouge rendu depuis un modèle 3D original : 8 directions, 3 positions d'ailes en vol, posé
  au sol, version « montée » trouée pour laisser voir le cavalier ; ombre au sol, flammes et fumée.
- Sons synthétisés : rugissement, grondement, 3 battements d'ailes, feu, griffes, sifflet d'appel.
- Options de partie : nombre de dragons, heures entre deux passages, chance d'attaque, blessures,
  dragonniers épargnés, vitesse de vol, le souffle met le feu au sol.
- Anglais et français.

Tests :
- ✅ simulation Lua hors jeu (API du jeu simulée, sans `next`, `math.random` ni `table.sort` comme Kahlua) :
  appel → atterrissage → en selle → vol à 6 étages → souffle (5 zombies enflammés dans le cône) →
  atterrissage → refus de descendre en l'air → descente (au sol, temps de chute 0) ; reprise du vol après
  un rechargement ; mort en vol ; personnage ordinaire : appel refusé, attaque aux griffes, aucune
  blessure à l'abri pendant 2000 s ; 10 arguments à chaque appel de dessin

Test en jeu du 2026-11-27 (42.22.2, solo, -debug, triches Invisible et God Mode cochées, brouillard épais,
Retro Ray Gun et Plasma Saber aussi chargés), d'après console.txt et deux vidéos :
- ✅ aucune erreur du mod dans le journal
- ✅ trait trouvé, personnage de la lignée reconnu
- ✅ appel : le dragon arrive de 70 cases et se pose à côté du personnage ; second appel : « already landed »
- ✅ en selle, vol au-dessus de la ville, battements d'ailes, ombre au sol, taille cohérente avec le décor
- ✅ souffle de feu : flammes jusqu'au sol, 2 zombies enflammés à chaque souffle (portée 9,7 et 9,9 :
  vol à environ 2 étages au-dessus du sol)
- ✅ le jeu a une case sous le personnage en vol (aucune ligne « no square under rider »)
- ✅ en vol, le cavalier se voit à travers l'image trouée
- ✅ atterrissage : image « posé » avec le cavalier
- ❌ posé, le cavalier est dessiné environ 1 m trop bas (corrigé en 0.1.1)
- ❌ le dragon n'est pas pris dans le brouillard (net et vif) ; il le serait de même la nuit (corrigé en 0.1.1)
- ⏳ descendre du dragon, attaque d'un dragon sauvage, dragon au repos, sons, options de partie,
  reprise du vol après chargement
