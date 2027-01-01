# Essais : ce qui a été vu en jeu, ce qui reste à voir

Le détail de chaque version (ce qui a changé, ce qui a été vu, ✅ / ❌ / ⏳) est dans le
[CHANGELOG](../CHANGELOG.md). La liste à cocher des prochains essais en jeu est dans
[essais_0.7.md](essais_0.7.md) (le nouveau dragon) et [essais_0.6.md](essais_0.6.md). Ce document résume l'état des essais et reprend la partie « Tests en jeu » de
l'ancien README.

## État de la version 0.10.40

- **Icônes définitives** (2027-01-01, 42.23.0, banc de pz-modkit, trois modes) : les huit objets de la 0.9 (quatre écailles de mue,
  sifflet du Creux, cataplasme, onguent, fumée) ont leur icône, version B « gros plan », choisie par l'auteur. Dans chaque jeu (bob,
  alice, l'hôte, le solo), l'objet donné affiche le fichier `Item_DBL_*.png` du mod, 32 × 32 ; vues à l'image, en vraie taille et
  agrandies, avec leur nom français ; en solo, les écailles posées au sol montrent leur icône. Appel, montée, vol, descente dans les
  trois modes. Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent.

## État de la version 0.10.39

- **Partie sans mode debug** (2026-12-31, 0.10.38, 42.23.0, banc de pz-modkit, filmée). En solo, partie neuve par les menus du jeu
  (Apocalypse, Riverside, métier Dragonnier) :
  - création : le trait « Présenté au Creux », le Dressage de dragon +100 %, le rappel au départ, la lettre et le sifflet, le niveau 2 ;
  - journal : 112 lignes `[DragonBloodline]` avec l'option *Journal de test*, aucune sans elle ;
  - appel : grisé à l'intérieur ; dehors, le dragon se pose à 3,5 cases, avec le nom de la lettre ;
  - vol : montée, altitude 3,8, ligne d'état (endurance, feu 3/3), moodle et bulle « Très essoufflé » ; au plus haut au-dessus d'un toit,
    aucune case noire ; le souffle met le feu à deux zombies sur quatre ; posé, le dragon repart seul après 2 heures de jeu et 60 s ;
  - soins : le menu (Info, Caresser, Nourrir, Soigner grisé sans blessure, Faire cuire du coke, Renommer), la fiche, la caresse
    (lien 33 → 37,8), le repas (faim 0,10 → 0,06), le coke (8 charbons pour 4, une charge en moins ; refusé sans charbon) ;
  - le monde : un dragon sauvage salue le cavalier, Earl parle à la radio, et à 23 h le dragon se voit et la ligne se lit ;
  - retour au menu, puis la partie reprise sans debug : même personnage, même dragon, même lien (39,3).
- **Serveur dédié et partie hébergée** (sans debug, comme tout joueur qui n'est pas l'hôte) : bob, puis l'hôte, créés Dragonnier par l'écran
  du jeu ; appel, montée, vol à l'altitude 3,8, souffle, descente, menu de soins. Aucune erreur Lua du mod.
- **Trouvé et corrigé** : la ligne radio « activité aérienne à basse altitude » faisait écrire au jeu, en français, un avertissement avec
  une exception (`Missing arguments for "IGUI_DBL_AEBS_LowAir"`). La ligne elle-même était juste. Corrigé en 0.10.39.
- **Pas vu** : la fluidité, sans mesure ; un onguent fabriqué puis Soigner ; une journée sans le nourrir (moodle de faim, endurance
  plafonnée à 75 %) ; un Manuel du dragonnier trouvé et lu.
- **0.10.39 en jeu** (2026-12-31, trois modes) : version chargée partout ; appel, montée, vol, descente ; les lignes radio entières, sans
  avertissement dans les journaux (le témoin, l'ancien appel, en fait encore écrire un). Détail dans le [CHANGELOG](../CHANGELOG.md).
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent.

## État de la version 0.10.38

- **0.10.38 en jeu** (2026-12-31, 42.23.0, banc de pz-modkit, trois modes, filmé) : version chargée sur le serveur et dans chaque jeu ;
  appel, montée, vol au-dessus du fleuve, descente sur la rive. Rien ne change en jeu dans cette version (page du Workshop, fichiers
  `.blend` des outils). Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent.

## État de la version 0.10.37

- **0.10.37 en jeu** (2026-12-29, 42.23.0, banc de pz-modkit, trois modes) : en selle, avancer, reculer, gauche, droite, courir et sprinter
  avec la deuxième touche seule, puis avec la première ; flèche haut en deuxième touche pour avancer, le dragon monte sans avancer. Touches imitées
  dans le jeu, pas appuyées sur un clavier. Fiche ouverte en selle : elle suit le vol, et se ferme quand on s'éloigne après la descente. Aucune
  erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent.

## État de la version 0.10.36

- **0.10.36 en jeu** (2026-12-28 et 29, 42.23.0, banc de pz-modkit, trois modes, filmé) : objet lourd lâché en selle au-dessus d'un fleuve,
  retrouvé sur la rive ; plancher bâti sur l'eau, on y reste ; griffe du dragon posé sur un zombie, conduit par l'autre joueur à plusieurs.
  Aucune erreur Lua du mod. Le trajet au milieu d'un très grand lac n'a été vérifié que hors jeu.
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent.

## État de la version 0.10.35

- **0.10.35 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : seize viandes, quatre lignes dans *Nourrir* ; bruit du
  repas chez les deux joueurs ; serveur figé 3,7 s au retour en jeu, puis montée : en selle (dédié et hébergé). La place du passager dans
  ce cas n'a été vérifiée que hors jeu. Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, les 14 bancs passent, avec le nouveau scénario `bj`.

## État de la version 0.10.34

- **0.10.34 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : dragon posé au milieu de 30 zombies (jusqu'à 160 sur le
  serveur dédié), les mêmes trouvés par les cases et par la liste entière ; santé, humeur et griffe comme avant. Un vrai serveur plein
  de joueurs n'a pas été essayé : les gains à 60 joueurs sont mesurés hors jeu. Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, tous les bancs passent, avec le nouveau scénario `ct`.

## État de la version 0.10.33

- **0.10.33 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes) : textes corrigés lus à l'écran en chinois et en français sur
  serveur dédié ; parties hébergée et solo sans erreur Lua du mod. Les autres langues n'ont pas été relues par une personne dont
  c'est la langue.
- **Hors jeu** : `sh tests/tout.sh`, tous les bancs passent.

## État de la version 0.10.32

- **0.10.32 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : en vol droit, 7 cases par seconde ; sprint en
  bascule, 12,6 ; second appui, 7. Bascules remises à faux à la descente. Interface masquée et menu pause : la ligne au-dessus
  du cavalier disparaît, et revient. Couleurs d'accessibilité en bleu et orange : moodles et alertes les prennent, puis
  retrouvent leurs teintes. En solo, avec les lettres du jeu en 4x, l'onglet « 3/3 » est entier. Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, tous les bancs passent, avec les bascules, les couleurs et l'interface masquée.

## État de la version 0.10.31

- **0.10.31 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes) : les sons des dragons suivent le réglage *Volume des
  sons* du jeu (silence à 0, un quart de la force à 2 par rapport à 8). Aucune erreur Lua du mod.
- **Hors jeu** : `sh tests/tout.sh`, tous les bancs passent, dont `test_volume` (5 mutations sur 5).

## État de la version 0.10.30

- **0.10.30 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : jambes du cavalier en selle pendant les
  petits gestes d'attente du jeu, aussi chez l'autre joueur. Aucune erreur Lua du mod.
- **Hors jeu** : `sim_dbl`, `sim_lore`, `sim_mp`, `sim_secours`, `sim_reglages` et `test_anims` passent ; 711 mutations.

## État de la version 0.10.29

- **0.10.29 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : os et écailles gardés au sol sur un serveur
  qui nettoie. Aucune erreur Lua du mod.
- **Hors jeu** : `sim_dbl`, `sim_lore`, `sim_secours` et `sim_reglages` passent ; `sim_mp` échouait (faux jeu incomplet, réparé
  en 0.10.30) ; 711 mutations.

## État de la version 0.10.28

- **0.10.28 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : la liste est dans le
  [CHANGELOG](../CHANGELOG.md) (0.10.28, « Tests en jeu ») : départ à 7 h, fiches avec la police 3x, jour d'une minute, dragon d'un
  autre joueur. Aucune erreur Lua du mod.
- **Hors jeu** : `sim_dbl`, `sim_lore`, `sim_mp`, `sim_secours` et `sim_reglages` passent ; 710 mutations.

## État de la version 0.10.27

- **0.10.27 en jeu** (2026-12-28, 42.23.0, banc de pz-modkit, trois modes, filmé) : la liste est dans le
  [CHANGELOG](../CHANGELOG.md) (0.10.27, « Tests en jeu ») : numéros de message géants, horloges reculées en vol, souffle trop tôt,
  touches gardées. Aucune erreur Lua du mod.
- **Hors jeu** : `sim_dbl`, `sim_lore`, `sim_mp`, `sim_secours` et `sim_reglages` passent ; 695 mutations.

## État de la version 0.10.26

- **0.10.26 en jeu** (2026-12-27 et 28, 42.23.0, banc de pz-modkit, trois modes, filmé) : la liste est dans le
  [CHANGELOG](../CHANGELOG.md) (0.10.26, « Tests en jeu ») : morts en vol, montées difficiles, objets lourds, repas et cuissons en
  file, souffle, Horse Mod, monde commencé en 0.10.25. Aucune erreur Lua du mod.
- **Hors jeu** : `sim_dbl`, `sim_lore`, `sim_mp` et `sim_secours` passent ; 690 mutations. Monter depuis un lit : vérifié avec la vraie
  machine à états du jeu 42.23.
- ⏳ En jeu : dragon mort puis plantage (option « Le dragon peut mourir »), administrateur invisible, dormir dehors et se faire
  griffer, monter depuis un lit, dragon rappelé après une fuite, *Nourrir* et *Renommer* à la manette.
  Pour essayer une attaque de dragon sauvage, décochez la triche Invisible : depuis la 0.10.26, il ne l'attaque plus.

## État de la version 0.10.25

- **0.10.25 en jeu** (2026-12-27, 42.23.0, banc de pz-modkit 0.5.139 ; films `Films/DragonBloodline/chasse_194` à
  `chasse_197`) : jeu ou serveur tué pour de vrai, puis le même monde relancé :
  - avant (0.10.24, dédié) : le personnage, ses objets et sa lignée reviennent, avec un dragon tout neuf ❌ ;
  - serveur dédié tué, bob en plein vol (z 4) : dragon revenu (nom, robe, lien 71, faim), bob au sol, santé intacte ;
    appelé, monté, envolé ✅ ;
  - partie hébergée, jeu de l'hôte fermé sans sauvegarde : dragon revenu, appelé ✅ ;
  - solo, jeu tué en plein vol (z 6,5) : dragon revenu, personnage posé sur le toit sous lui, santé intacte ✅ ;
  - erreurs Lua du mod : 0 dans les trois modes.

## État de la version 0.10.24

- **0.10.24 en jeu** (2026-12-26, 42.23.0, banc de pz-modkit 0.5.135 ; films `Films/DragonBloodline/chasse_180` à
  `chasse_193`) :
  - appelé dehors, dragonnier monté à l'étage 3 s plus tard : posé dehors, au sol, montable dès la sortie ✅ en solo, en
    dédié et en partie hébergée ; avant (0.10.23, solo, `chasse_180`), posé dans la chambre, ni montable ni rappelable ;
  - posé sur le toit juste au-dessus de son dragonnier : rappelé par la touche, posé à côté ✅ dans les trois modes ;
  - cavalier parti, dragon qui dépose son passager : appel refusé avec un message, passager déposé, rappel accepté ✅ en
    dédié et en partie hébergée ;
  - abri d'un autre joueur, `SafehouseAllowTrepass` à faux : survol permis, posé 3 s puis mis à pied, sorti par le jeu
    comme à pied ✅ en dédié et en partie hébergée ;
  - appelé en parachute (z 5,9) : posé au sol ✅ ; reprises après un plantage (état recréé) ✅ ; endormi de force en
    selle : reste en selle ✅ (solo) ;
  - erreurs Lua du mod : 0 dans les trois modes.
- **À surveiller** ⏳ : les petits feux du
  souffle éteints à 35 cases (banc hors jeu seulement) ; la vitesse de vol à 3 (banc hors jeu seulement).

## État de la version 0.10.23

- **0.10.23 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.132 et 0.5.133 ; films
  `Films/DragonBloodline/chasse_170` à `chasse_179`) :
  - dragon à 10 % d'endurance posé à 1,4 case du socle de la tour de Louisville (12780,5, 1510,6), touches vers lui
    6 s : il reste au sol (z de selle tout du long), avec « Ton dragon est trop fatigué pour décoller », et regagne son
    endurance ✅ en solo (`chasse_171`), en dédié (`chasse_173`) et en partie hébergée (`chasse_175`) ; avant (0.10.22,
    solo, `chasse_170`), il montait le long du socle puis de la tour jusqu'à z 29,13, son endurance tombant de 10 à
    7 % ;
  - au même endroit, en forme : il décolle et passe au-dessus du bâtiment (z 29,97) ✅ (solo, `chasse_172`) ;
  - après la relecture avant publication : dragon à 10 % posé à 2,2 cases du socle, lancé vers lui à 6 cases/s sans
    touche : il glisse 0,7 case, s'arrête à 1,5 case du mur et reste à la hauteur de sa selle, la copie du serveur au
    même endroit ✅ en solo (`chasse_177`), en dédié (`chasse_178`) et en partie hébergée (`chasse_179`) ;
  - deux cavaliers à toute vitesse, image lente de 0,7 s puis serveur figé 9,6 s : sièges gardés, aucun bond raboté,
    files d'attente de 86 à 103 messages jetés par le seau de jetons à la reprise sans fermer la fenêtre de
    rattrapage (aucune ligne « catch-up window closed ») ✅ en dédié (`chasse_174`) et en partie hébergée
    (`chasse_176`) ;
  - erreurs Lua du mod : 0 dans les trois modes ; anti-triche : 2 lignes « Speed » du jeu pour alice à la reprise du
    gel en dédié (le jeu, déjà vu en 0.10.21), aucune en partie hébergée.
- **À surveiller** ⏳ : en partie hébergée, après le gel, le sol reste noir quelques secondes dans le jeu d'alice
  (carte pas encore reçue) et son propre personnage n'y est pas dessiné pendant environ 3 s (le jeu dessine un
  personnage avec sa case) ; revenu ensuite (`chasse_176`, 23 à 27 s).
- **Pas vu en jeu**, seulement au banc hors jeu : la descente pendant la fenêtre de rattrapage (copie du serveur
  13 étages sous le cavalier avant), le jeu modifié qui inonde le serveur, le nouveau cavalier pendant la fenêtre.

## État de la version 0.10.22

- **0.10.22 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.130 puis 0.5.131 ; films
  `Films/DragonBloodline/chasse_158` à `chasse_169`) :
  - un cavalier et sa passagère, serveur figé 9,5 s en plein vol : les copies remises à zéro chez l'autre joueur
    gardent la pose de cavalier (`Bob_IdleDriving` à 100 % en `idle` comme en `movement`) et se rassoient à l'arrêt du
    dragon ✅ en partie hébergée (`chasse_160`) et en dédié (`chasse_163`) ; avant, debout puis « en marche » en l'air
    tout le vol (`chasse_158`), et la rassise seule ne tenait qu'à l'arrêt (`chasse_159`) ;
  - même gel, dragon posé : pose en 0,05 s, rassises en 0,6 s ✅ (partie hébergée, `chasse_161`) ;
  - descentes du passager puis du cavalier : copies debout, `DBL_Riding` faux ✅ en partie hébergée (terre ferme,
    `chasse_162`) et en dédié (toit de l'étage 7, `chasse_164`) ;
  - solo : montée, vol, pose et descente, `DBL_RideCopy` jamais posée sur le joueur ✅ (`chasse_165`, `chasse_169`) ;
  - relecture : copie relevée par `forceGetUp` chez l'observateur ✅ (le jeu remet la variable à faux) ; descente avec
    « seat » retenu 1,5 s chez l'observateur (sonde `c_d1`) : la copie reste en `movement`, jamais laissée assise ✅ en
    partie hébergée (`chasse_166`) et en dédié (`chasse_168`) ; copie relevée en plein vol : `Bob_IdleDriving` en
    `movement` avec les nœuds de priorité 9 ✅ (`chasse_167`) ;
  - erreurs Lua du mod : 0 dans les trois modes.
- **À surveiller** ⏳ : l'anti-triche « Speed » du jeu monte à 5/4 (action « expulser ») pour une passagère sans droits
  à la reprise d'un gel de 9,5 s en dédié, sans l'expulser ; jamais vu sans gel.
- **Connu, pas corrigé** : « seat » très en retard (paquet perdu) à une descente : la copie, debout à la hauteur de la
  selle, tombe au sol chez l'observateur (`Bob_FallLanding_Heavy`, sans dégâts).

## État de la version 0.10.21

- **0.10.21 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.129 ; films `Films/DragonBloodline/chasse_130` à
  `chasse_157`) :
  - tour de 29 étages de Louisville : par-dessus, jamais dedans ; plafond à l'étage 31 en selle ; dragon posé sur
    son toit et descente de selle ✅ en solo ; le serveur suit jusqu'à 30,81 ✅ en dédié et en partie hébergée ;
  - sauvage forcé à passer : au-dessus des toits, jamais dedans ✅ (dédié, solo) ;
  - montée le long de la façade nord : dragon visible du début à la fin ✅ (partie hébergée ; noir puis invisible
    avant) ;
  - sauvage au-dessus de cases jamais vues par le joueur : éclairé ✅ (partie hébergée, vu par alice ; silhouette noire
    avant) ; éclairé aussi en solo, par sa case d'air ✅ ;
  - serveur figé 9,5 s en plein vol, deux cavaliers à toute vitesse, avec une image lente de 700 ms avant et les
    images lentes naturelles d'une machine chargée (0,4 à 1,5 s) : sièges gardés, aucun bond refusé ✅ en dédié
    (`chasse_154`), en partie hébergée (`chasse_156`) et en solo (`chasse_157`) ; avant, une image de 700 ms laissait
    les copies du serveur figées au moins 4 s (`chasse_151`), une file lue en plusieurs images faisait refuser des
    bonds (`chasse_152`), et des bonds refusés de suite faisaient perdre leur siège aux deux cavaliers (`chasse_153`) ;
  - copie du serveur reculée de 25 cases pendant le vol (comme après une coupure du réseau) : bonds ramenés à 8 cases,
    copie à moins de 2 cases du cavalier en 3 s, sièges gardés ✅ en dédié (`chasse_155`) et en partie hébergée
    (`chasse_156`) ;
  - erreurs Lua du mod : 0 dans les trois modes.
- **Pas vu** ⏳ :
  - le secours par la case du joueur, filmé seulement en partie hébergée (c'est le même code dans le jeu de chaque
    joueur) ;
  - le dragon noir vu une fois en solo (`chasse_135`), pas reproduit.

## État de la version 0.10.20

- **0.10.20 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.128 ; films `Films/DragonBloodline/chasse_123` à
  `chasse_129`) :
  - bornes de la carte de l'AEBS : 0,0 à 19968,16128 ✅ en solo (154 ms), en dédié (63 ms, au démarrage) et en partie
    hébergée (gardées dès le démarrage) ; « secteur du nord » pour un passage en 13000,1500, entendu à la radio ✅
    (dédié) ;
  - au-dessus du toit du parking de Louisville (étage 9), au palier 1 : montée jusqu'à 9 + 3 étages + la selle ✅ dans
    les trois modes, sans rabat du serveur (aucune ligne « ridealt ») ✅ en dédié et en partie hébergée ;
  - dragon posé sur ce toit et descente de selle à l'étage 9 ✅ dans les trois modes ;
  - souffle sur ce toit : visé à l'étage 9, flammes sur le toit ✅ (solo) ;
  - monté dès l'arrivée du dragon appelé : posé, descente de selle sans appui sur « descendre » ✅ (partie hébergée).
- **Pas vu** ⏳ : un serveur sans les cases sous un cavalier au-dessus d'une tour (il compte alors depuis l'étage 7).

## État de la version 0.10.19

- **0.10.19 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.127 ; films `Films/DragonBloodline/chasse_117` à
  `chasse_122`) :
  - ombre du dragon sur le toit du parking de Louisville (étage 9) et non à l'étage 7 ✅ (solo) ;
  - robes décochées : dragon tiré Noir de gouffre montré Rouille, écaille de mue Rouille, `API.dragonOf` Rouille ✅ en
    solo et en partie hébergée (alice invitée, copie du serveur comprise) ;
  - Earl au jour 3 à 6 h : « Je vais lire les noms » ✅ en solo, en dédié et en partie hébergée ;
  - ligne de l'AEBS juste après l'intro du bulletin ✅ en dédié (bulletin entendu à la radio) et en partie hébergée ;
  - onglet « VHS du Creux » de la fenêtre Littérature ✅ dans les trois modes ;
  - option « Radio du Creux » décochée sur le serveur dédié : pas de fréquence des familles ✅ ;
  - moodles : 0,0105 ms par image au lieu de 0,12 ms ✅ (solo).
- **Pas vu** ⏳ : une partie solo rechargée avec l'option « Radio du Creux » décochée (le banc ne reprend pas une partie
  solo) ; le cadre des moodles sous la souris.

## État de la version 0.10.18

- **0.10.18 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.126 ; films `Films/DragonBloodline/chasse_112` à
  `chasse_116`) :
  - saut au-dessus du toit d'une tour de Louisville (étage 9) : refusé à 1,98 étage du toit, permis plus haut, posé sur
    le toit avec Knox Parachute ✅ (solo) ;
  - vieille marque de marche et endroit sec lointain effacés à la montée ✅ en solo, en dédié (cavalier et passagère,
    copie du serveur comprise) et en partie hébergée (hôte et passagère) ;
  - milieu de l'Ohio, dédié : serveur demandé toutes les 4,5 s (30 cases), à terre, aucune ligne d'anti-triche ✅ ;
  - coût de la recherche d'une rive au milieu de l'Ohio : 9 ms à 45 cases en solo (13,5 ms avant), 71,2 ms à 100 cases
    sur le serveur dédié.
- **Pas vu** ⏳ (hors jeu seulement) : retour dans la partie, dragon disparu, selle reprise, passager et tombeau
  au-dessus d'une tour ; serveur sans la case sous un saut ; toit en pente ; réponse « shore » dans un véhicule.

## État de la version 0.10.17

- **0.10.17 en jeu** (2026-12-22, 42.23.0, banc de pz-modkit 0.5.124, Ohio au nord de West Point ; films
  `Films/DragonBloodline/chasse_101` à `chasse_106`) : témoin sur la 0.10.16 ❌ (solo : saut en parachute au-dessus du
  milieu du fleuve, personnage posé sur l'eau, la marche du jeu vers la rive ne part pas). Sur la 0.10.17 :
  - saut au-dessus du milieu du fleuve, posé sur l'eau, mené à la rive ✅ en solo, en dédié (45 cases, aucune ligne
    d'anti-triche) et en partie hébergée (alice invitée) ;
  - coupé pendant la descente sous la voile (dédié) : marque dans la copie du serveur, revenu sur l'eau, mené à la rive ✅.
- **Relecture du 2026-12-22, en jeu** (films `chasse_107` à `chasse_111`) : au milieu de l'Ohio (rive à près de
  150 cases) :
  - solo : saut, pause de 73 s pendant la descente (1 `OnTick`, 8 729 `OnTickEvenPaused`, horloge du mod arrêtée), guet
    gardé, puis mené à terre sur 152 cases ✅ ;
  - dédié : saut à l'étage 6, le serveur ne voit pas de rive (« no dry ground within 100 tiles »), mené à terre ✅, aucune
    ligne d'anti-triche ; coupé en plein vol au-dessus du milieu, revenu : l'endroit sec de la copie du serveur, mené à
    terre ✅ ;
  - partie hébergée (alice invitée) : saut à l'étage 6, menée à terre ✅.
- **Pas vu** ⏳ : partie solo sauvegardée pendant la descente (hors jeu : le retour avec la marque) ; toit d'une tour
  au-dessus de l'étage 7 et véhicule (hors jeu seulement).

## État de la version 0.10.16

- **0.10.16 en jeu** (2026-12-21, 42.23.0, banc de pz-modkit 0.5.122, rive de l'Ohio au nord de West Point ; films
  `Films/DragonBloodline/chasse_86` à `chasse_92`) : témoins sur la 0.10.15 ❌ (dédié : passagère libérée sur l'eau au
  milieu du fleuve, sans pouvoir bouger ; un joueur posé sur l'eau ne fait plus un pas). Sur la 0.10.16 :
  - passager au-dessus de l'eau posé sur la rive ✅ en dédié (15 cases, aucune ligne d'anti-triche) et en partie
    hébergée (16 cases) ;
  - Dragonnier coupé en vol au-dessus de l'eau, revenu à l'étage 0 sur l'eau : mené à la rive en deux bonds ✅ en
    dédié et en partie hébergée (invitée) ;
  - descente d'un dragon posé sur l'eau : mené à la rive ✅ en solo.
- **Après la relecture** (films `chasse_93` à `chasse_100`) :
  - coupé pendant la marche vers la rive, à 40 cases : marque gardée par le serveur, mené à la rive au retour ✅ en dédié
    (aucune ligne d'anti-triche) et en partie hébergée (invitée) ;
  - dragon resté posé sur l'eau, appelé de la rive : il vient ✅ en dédié, en partie hébergée et en solo ;
  - cavalier coupé en selle sur un dragon posé sur l'eau : mené à la rive au retour ✅ en dédié ;
  - descente à 22 cases de la rive en solo : premier bond 1,5 s après, puis la rive ✅.
- **Pas vu** ⏳ : partie solo sauvegardée pendant la marche vers la rive ; rive pas encore chargée au retour ; rive à
  plus de 45 cases demandée au serveur ; aide vue pendant la marche (hors jeu seulement). En partie hébergée,
  l'anti-triche n'écrit aucune ligne : la vitesse n'est jugée qu'en dédié.

## État de la version 0.10.15

- **0.10.15 en jeu** (2026-12-21, 42.23.0, banc de pz-modkit 0.5.121, zombies à la santé du jeu ; films
  `Films/DragonBloodline/chasse_77` à `chasse_85`) : témoins sur la 0.10.14 ❌ (dédié : chaque zombie griffé demandé deux
  fois, une griffe sur deux perdue ; cavalier coupé au-dessus d'un toit plat, passagère laissée sur le toit). Sur la
  0.10.15 :
  - griffe : trois zombies, trois griffes à 3,2-3,4 s d'écart ✅ en dédié et en partie hébergée ; solo inchangé ✅ ;
  - passager au-dessus d'un toit plat posé au sol à côté ✅ en dédié et en partie hébergée ;
  - appelant parti avant l'arrivée de son dragon : retour au nid ✅ en dédié ;
  - partie 0.10.4 arrêtée pendant un appel puis vrai redémarrage : le dragon retrouve son propriétaire ✅ en dédié ;
  - lettre et sifflet d'une vieille partie (personnage recréé en 0.10.5 sous le nom d'un mort ; listes sous un ancien
    nom) ✅ en solo ;
  - mesuré sans défaut : un administrateur coupé en plein vol revient sans no-clip ni mouvements bloqués (dédié).
- **Pas vu** ⏳ : la griffe sur un zombie contrôlé par un autre joueur que le cavalier (le serveur l'oublie 10 s : un
  autre zombie est griffé entre-temps) ; un toit plat sans case dégagée à 16 cases (le dragon se pose alors sur le toit,
  hors jeu seulement) ; l'appelant revenu après une coupure pendant que son dragon arrive, seul sur le serveur (hors jeu
  seulement, `sim_mp.lua` scénario y).

## État de la version 0.10.14

- **0.10.14 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_69` à `chasse_76`) :
  témoin sur la 0.10.13 ❌ (dédié : un saut refusé après les 3 s d'attente, puis la selle reprise par le serveur ; le
  dragonnier est lâché à 3,85 étages). Sur la 0.10.14 :
  - le refus efface la demande en retard, et le dragonnier dont le serveur reprend la selle est posé au sol ✅ en dédié
    (selle reprise 1,5 s et 11,6 s après le refus), en partie hébergée et en solo ;
  - mort du dragonnier en plein vol : le vol finit, et le mort est encore `getSpecificPlayer(0)` à `OnPlayerDeath` ✅
    dans les trois modes.
- **Pas vu** ⏳ : un vrai réseau lent (le retard est fait par une sonde : demande envoyée avec une attente déjà vieille
  de 3,2 s ; hors jeu, `sim_mp.lua` le fait avec 1,9 s de délai dans chaque sens).

## État de la version 0.10.13

- **0.10.13 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_62` à `chasse_68`) :
  témoins sur la 0.10.12 ❌ (dédié : la mort d'un personnage non joueur d'un autre mod, sous le compte d'une joueuse
  hors ligne depuis le démarrage, remplace son nom noté et jette sa réserve d'XP ; solo : un personnage non joueur près
  du dragonnier est emporté sur la selle pendant le vol). Sur la 0.10.13 :
  - nom noté et réserve gardés à la mort d'un personnage non joueur ✅ en dédié et en partie hébergée ;
  - vraie mort d'une joueuse : nom noté effacé ✅ en dédié ;
  - le personnage non joueur reste au sol pendant le vol ✅ en solo ;
  - le personnage d'un joueur parti est oublié par le serveur ✅ en dédié (à l'arrivée du joueur suivant : un serveur
    vide est en pause) et en partie hébergée (tout de suite).
- **Pas vu** ⏳ : la mort d'un personnage non joueur sous le compte d'un dragonnier en solo, dans la première seconde
  après le chargement (hors jeu seulement, `sim_lore.lua`).

## État de la version 0.10.12

- **0.10.12 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_57` à `chasse_61`) :
  témoin sur la 0.10.11 ❌ (solo : une vache tuée près du dragonnier, ses listes de la lettre et du sifflet passent au
  nom de la vache). Sur la 0.10.12 : la mort d'une vache ne change ni le nom noté ni les listes ✅ en solo, en dédié
  (dragonnier du compte « Bob », celui des animaux ; pas de seconde lettre ensuite) et en partie hébergée ; vraie mort
  d'un personnage renommé : nom noté effacé ✅ en dédié.
- **Pas vu** ⏳ : le numéro en ligne repris dans la seconde (hors jeu seulement, `sim_mp.lua`).

## État de la version 0.10.11

- **0.10.11 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_52` à `chasse_56`) :
  renommage et XP dans la même seconde : la réserve suit le nouveau nom ✅ en dédié, en partie hébergée et en solo ;
  renommage et mort dans la même seconde : réserve et nom noté effacés ✅ dans les trois modes ; réserve laissée par un
  mort que le serveur n'a pas vu, vidée à la création du personnage suivant ✅ en dédié et en solo ; réserve gardée
  quand le joueur se reconnecte (pas d'`OnNewGame`) ✅ en dédié.
- **Pas vu** ⏳ : rien pour la 0.10.11.

## État de la version 0.10.10

- **0.10.10 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_44` à `chasse_51`) :
  témoin sur la 0.10.9 ❌ (personnage renommé par un administrateur : réserve d'XP perdue, seconde lettre, second
  sifflet). Sur la 0.10.10 : personnage renommé qui garde sa réserve, sans lettre ni sifflet de plus ✅ en partie
  hébergée, en dédié et en solo ; après une mort, le nouveau personnage n'est pas pris pour un renommé ✅ en dédié.
  Le renommage se fait par la fenêtre du jeu, avec le rôle d'administrateur (`/setaccesslevel` sur le banc).
- **Pas vu** ⏳ : rien pour la 0.10.10.

## État de la version 0.10.9

- **0.10.9 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_35` à `chasse_43`) :
  témoins sur la 0.10.8 ❌ (réserve d'XP effacée par un vêtement retiré ; dragon épuisé qui ne se pose pas, « avancer »
  tenu). Sur la 0.10.9 : réserve gardée après un vêtement retiré puis versée ✅ en dédié et en partie hébergée ; dragon
  épuisé posé, « avancer » tenu ✅ dans les trois modes ; réserve vidée à la mort, rien pour le nouveau personnage ✅
  dans les trois modes. La réserve a été remplie en forçant « hors du monde » sur le serveur, comme pour la 0.10.8.
- **Pas vu** ⏳ : rien pour la 0.10.9.

## État de la version 0.10.8

- **0.10.8 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_28` à `chasse_34`) :
  la réserve d'XP du vol dans les données du personnage, versée à son retour dans le monde ✅ ; dragonnier mort en
  plein vol avec une réserve, puis nouveau personnage du même compte : son niveau de départ, rien de la réserve du
  mort ✅ en dédié, en partie hébergée et en solo (nouveau personnage dans la même partie) ; niveau de départ malgré
  l'ancienne marque du compte, réserve d'une partie 0.10.7 versée une fois ✅ en solo. La réserve a été remplie en
  forçant « hors du monde » sur le serveur : en 42.23, la copie du cavalier en vol garde la case du sol.
- **Pas vu** ⏳ : rien pour la 0.10.8.

## État de la version 0.10.7

- **0.10.7 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit ; films `Films/DragonBloodline/chasse_25` à `chasse_27`) :
  un sauvage passe et repart au loin avant le bulletin ; le bulletin dit son passage, le sauvage n'est pas noté « déjà
  dit » au loin, son passage suivant est dit, puis pas redit ✅ en dédié, en solo et en partie hébergée ; deux sauvages
  et l'AEBS : inchangé ✅.
- **Tour 3 de la chasse aux bugs, sur la 0.10.6** (le code essayé n'a pas changé en 0.10.7 ; films `chasse_23` et
  `chasse_24`) : saut en parachute de Knox Parachute sur serveur dédié ✅ ; feuillets du Registre, carnet du nid et
  VHS créés par le serveur, avec leur texte chez alice ✅ (variantes à parts égales sur 400 tirages) ; feuillet lu,
  fenêtre de l'imprimé ✅ ; écailles de mue dans la recherche du jeu, sur le serveur et dans les deux jeux, en forêt
  et à la campagne, jamais en ville ✅.
- **Pas vu** ⏳ : rien pour la 0.10.7.

## État de la version 0.10.6

- **0.10.6 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit, serveur dédié à deux joueurs, solo, partie hébergée ;
  films `Films/DragonBloodline/chasse_10` à `chasse_22`) : soins (caresser, nourrir cru, cuit, refus du pourri, nom ;
  alice refusée), griffe au lien 85, les trois recettes, cataplasme, onguent trop tôt refusé, fumée, coke ✅ ; sauvage
  en piqué au moment de l'arrêt du serveur : au redémarrage il remonte, aucun coup ✅ ; création rejouée pour un nom
  déjà dans la liste des sifflets : lettre et sifflet ✅ ; deux sauvages : vraie ligne de l'AEBS, un passage dit une
  fois par sauvage ✅. En solo : piqué sur le joueur sans le trait (il frappe), avec le trait (« cible à l'abri »),
  personnage recréé sous le même nom, deux sauvages et l'AEBS ✅ ; demi-tour d'un sauvage dont la cible est pile
  derrière : l'ancien vol partait sans frapper, le nouveau revient et frappe ✅. En partie hébergée : demi-tour et coup
  sur l'invitée, personnage recréé, deux sauvages et l'AEBS, passager, saut en parachute de Knox Parachute ✅. En solo
  : saut en parachute ✅ (le passager demande un second joueur), tombeau d'un dragon mort en vol au sol sous lui ✅.
- **Hors jeu** : bancs solo et multijoueur en 42.23 et en 42.22, histoire, autotest OK ; mutations : voir le
  [CHANGELOG](../CHANGELOG.md).

## État de la version 0.10.5

- **0.10.5 en jeu** (2026-12-18, 42.23.0, banc de pz-modkit, avec les mods Knox et Deadhide ; films
  `Films/DragonBloodline/chasse_01` à `chasse_09`) : serveur dédié à deux joueurs ✅ (vol, clé du serveur gardée,
  départ en plein vol puis retour, dragon posé sous une ligne électrique, passager, souffle et vrais feux), partie
  hébergée ✅ (lettre, sifflet et aide gardés par le serveur après montée et descente), solo ✅ (no-clip à un argument).
- **Seulement hors jeu** ⏳ : réponse tardive à un saut, serveur qui rame, numéro repris par un nouveau venu. Pas
  refaits cette fois : saut en parachute de Knox Parachute, passager en partie hébergée et en solo.
- **Hors jeu** : bancs solo et multijoueur en 42.23 et en 42.22 (`42.22`, `--game 42.22`), histoire, autotest OK ;
  mutations : voir le [CHANGELOG](../CHANGELOG.md).

## État de la version 0.10.4

- **0.10.4 en jeu** (2026-12-08, 42.22.2, banc de pz-modkit, serveur dédié avec deux joueurs) : le serveur garde
  « en selle » ✅ ; au retour du joueur, son jeu le voit (copie du serveur), l'efface chez lui et sur le serveur ✅ ;
  au retour suivant, plus rien ✅. L'état « en selle » a été mis à la main (détail dans le
  [CHANGELOG](../CHANGELOG.md)).
- **Pas vu** ⏳ : un vrai départ en plein vol sur un dragon monté, puis le retour.
- **Hors jeu** : bancs solo, histoire et multijoueur (nouveau scénario x : retour en plein vol) OK ; mutations : 356
  sur 356 attrapées (`tests/mutations_04.py`, dont 5 pour la 0.10.4).

## État de la version 0.10.3

- **0.10.3 en jeu** (2026-12-07, 42.22.2, banc de pz-modkit 0.4.3) : le zombie collé au cavalier est de nouveau
  décalé en solo ✅ (il ne l'était plus depuis la 0.5.3 : en solo, `isRemoteZombie()` vaut `true` pour tous les
  zombies) ; en multijoueur, seuls ceux que ce jeu contrôle le sont ✅. Le vrai `Ride.nudgeZombie` a été appelé sur
  de vrais zombies, l'état « en selle » mis à la main (détail dans le [CHANGELOG](../CHANGELOG.md)).
- **Pas vu** ⏳ : la même chose sur un dragon vraiment monté et posé, avec un zombie arrivé seul sur le cavalier.
- **Hors jeu** : bancs solo (avec et sans les vraies données), histoire et multijoueur OK ; mutations : 351 sur 351
  attrapées (`tests/mutations_04.py`, dont 1 pour la 0.10.3).

## État de la version 0.10.1

- **0.10.1 en jeu** (2026-12-06, 42.22.2, `-debug`, avec les mods Knox ; actions lancées par la console de test,
  fabrication par la vraie fenêtre du jeu, `ISEntityUI.OpenHandcraftWindow` puis *Fabriquer*) :
  - **Solo** ✅ : les trois onguents prennent des objets entiers : cataplasme = 1 argile et 3 consoudes ; onguent au
    saindoux = 1 saindoux, 2 plantes et la jarre vide ; fumée = 3 camomilles séchées et 1 charbon ; mortier et bol
    gardés. Cueillette : « 12 removed: TownZone,TrailerPark,Nav,ForagingNav » au journal ; plus aucune écaille dans la
    table de ville (la pièce d'or du jeu garde ses zones) ; 20 000 tirages du jeu en ville : aucune écaille.
  - **Serveur dédié, réglé en espagnol** ✅ (« translator: language is ES ») : un joueur dont le jeu est en français
    entend Earl en espagnol à 14 h (6 lignes, de « Aquí Earl. » à « Earl, cambio y corto. ») ; la ligne de l'AEBS en
    espagnol, nom du secteur compris (« Actividad aérea a baja altitud, sector centro. No es una aeronave. ») ;
    aucune « Missing translation » pour nos clés. Passage dit une fois : un nouveau passage après un départ au loin
    est redit ; un repos puis un redécollage du même sauvage ne le sont pas (vraie `RS.aebsLine`, puis un vrai
    bulletin horaire sans ligne). Les trois onguents : le serveur et le joueur comptent les mêmes objets après chaque
    recette. Cueillette : « 12 removed » au journal du serveur. Aucune trace d'erreur.
  - **Partie hébergée** ✅ : zones de l'écaille sans ville ni route ; les trois onguents, mêmes comptes chez le serveur
    et chez l'hôte ; passage dit une fois (même essai), puis un vrai bulletin sans ligne. Aucune trace d'erreur.
  - **Trouvé** : la langue d'un serveur dédié ne vient pas de son `options.ini` (`language=ES` sans effet) mais de la
    langue de Java : `-Duser.language=es -Duser.country=ES` sur sa ligne de commande. Les essais de la 0.10.0 « en
    français » l'étaient parce que le système l'est.
- **Vus aussi le 2026-12-06, en solo** (`-debug`), ce qui manquait des versions précédentes : Earl les jours 4, 7, 8,
  10 et 11 de la partie (noms, sifflet, dernier bulletin, puis silence) ; la cassette tirée par le vrai butin du jeu
  (52 fois sur 5 000 remplissages d'une étagère de salon des vieilles maisons de Coalfield, ≈ 1 %, avec ses images) ;
  un dragon trop nerveux refuse d'être monté (« Ton dragon est trop nerveux pour être monté : laisse-le se calmer »),
  puis accepte une fois calmé ; sa fuite à santé 0 et son retour ; la robe Pie calcaire montée et descendue ; la nuit
  (23 h 30) ; les images 2D (objets 3D coupés) ; la fiche du dragon.
- **Trouvés et corrigés dans la 0.10.1** : la fabrication des onguents (camomille et saindoux comptés en portions, jarre
  jamais retirée : une jarre de plus à chaque onguent au saindoux) ; les écailles de cueillette en ville et sur les
  routes, contre ce que disait la doc ; la ligne de l'AEBS redite après un repos du sauvage (relecture).
- **Vus aussi le 2026-12-06 après-midi, en solo** (`-debug`, rien de changé dans le mod) :
  - **Les quatre nouvelles langues** ✅ : jeu en espagnol, portugais du Brésil, russe et chinois ; la fiche du dragon et
    la Lettre de Mémé ouvertes dans chacune ; aucune « Missing translation » pour nos clés ; les textes tiennent dans
    la fiche. En chinois, le nom du dragon et la lettre restent en anglais, comme prévu ([jeu.md](jeu.md)). En russe, la
    police manuscrite du jeu (`handwritten_cyrillic.fnt`) laisse un petit blanc après la lettre « з » (« з начит ») :
    défaut de la police du jeu (avance de 14 pour une largeur de 11), pas du mod ; les papiers russes du jeu l'ont aussi.
  - **Le Manuel du dragonnier I** ✅ : lu par la vraie action du jeu (`ISReadABook`), Dressage au niveau 2 : 260 pages
    sur 260, puis multiplicateur d'XP de Dressage × 5 (`maxMultiplier2`), comme prévu.
  - **La faim** ✅ : + 0,005 en 0,3 heure de jeu (0,33 par jour) ; au nid, elle s'arrête à 0,5 (il chasse un peu seul) ;
    appelé au sifflet, elle repart au-dessus : « a faim », endurance maximale 75 %, stress qui monte.
  - **Earl, tout le programme** ✅ : le joueur, talkie-walkie sur 27,2 MHz, entend les nouvelles (jour 0), l'appel des
    familles (jour 3 : « Earl. Comme hier. Les noms. »…), le sifflet (jour 7), le dernier bulletin (jour 9 : « Elle est
    venue. Je vais la nourrir. »), puis plus rien au jour 10.
  - **L'API utilisée par un autre mod** ✅ (le mod d'essai du banc, qui ne passe que par `DragonBloodline.API`) :
    `VERSION` 1 ; `dragonOf` rend une copie (la changer ne change pas le dragon) ; `giveItem` donne 2 charbons ;
    `scaleType("N")` ; `useBreath` refuse « pas posé » puis « trop loin », puis accepte le dragon posé à côté : une
    charge prise, le filtre de feu consulté, le signal reçu par `API.onBreath` et par `Events.OnDragonBreath`
    (`kind` = la raison donnée) ; une erreur volontaire dans une fonction écoutée est attrapée et écrite au journal,
    le souffle a lieu quand même. Aucune autre erreur du mod au journal.
- **Pas vus** ⏳ : une écaille et une cassette ramassées par un joueur dans le monde (le jeu les tire bien) ; une partie
  sans mode debug ; le multijoueur sur deux ordinateurs.
- **Hors jeu** : bancs solo, histoire et multijoueur OK ; mutations : 350 sur 350 attrapées (`tests/mutations_04.py`,
  dont 9 pour la 0.10.1 ; celle de la version mise à 0.10.1).

## État de la version 0.10.0

- **0.10.0 en jeu** (2026-12-06, 42.22.2, `-debug`, français, avec les mods Knox ; talkie-walkie 5 réglé par la console
  de test, télés de la carte ; heures de bulletin laissées venir d'elles-mêmes pour l'AEBS) :
  - **Solo** ✅ : la chaîne « Fréquence des familles » à 27,2 MHz ; Earl à 10 h le premier jour (5 lignes dans
    l'ordre, jusqu'à « Earl, terminé. ») ; un vrai passage de dragon sauvage noté, puis sa ligne à la fin du bulletin
    de l'AEBS (« Pertes de bétail signalées, secteur du centre. Évitez les terrains découverts. ») ; la cassette créée
    par le jeu (OnCreate) et lue sur une télé : ses 10 lignes.
  - **Serveur dédié** ✅ (deux jeux sur le même ordinateur) : Earl reçu par le joueur 2 (6 lignes) ; un vrai passage
    de sauvage noté par le serveur, puis la ligne de l'AEBS reçue par le joueur 1 ; la cassette créée par le serveur
    dans l'inventaire du joueur 2 (même identifiant, nom et 10 lignes chez le joueur), mise dans une télé et lue avec
    les actions du jeu : 10 lignes dans l'ordre.
  - **Partie hébergée** ✅ : Earl (6 lignes), la ligne de l'AEBS, la cassette donnée par le serveur et lue sur une
    télé (10 lignes).
  - **Trouvé et corrigé** : un serveur dédié ou hébergé ne charge pas les traductions des mods (« Missing
    translation » pour toutes nos clés au journal) ; Earl y parlait anglais et la ligne de l'AEBS mélangeait deux
    langues (« Low-altitude air activity, du centre sector. ») → le serveur lit lui-même nos fichiers de traduction,
    dans sa langue ; une langue que le mod n'a pas donne tout en anglais, côté de la carte compris. Revu en jeu sur
    les deux serveurs : tout en français. En solo, le jeu rend nos textes avec « %1$s » à la place de « %1 »
    (« secteur du nord-est$s ») → les deux formes sont remplacées, revu en jeu. 8 mutations de plus.
  - **Pas vus** ⏳ : une cassette trouvée dans un vrai meuble (chances calculées, pas vues) ; les jours 3 à 9 du
    programme d'Earl (vérifiés par le banc seulement) ; une radio réglée à la main par un joueur ; un serveur dans une
    autre langue que le français (vu avec la 0.10.1 : la langue d'un serveur dédié est celle de Java, pas celle de son
    `options.ini`).
  - **Remarques** : le journal d'un serveur affiche une fois « Missing translation » pour les 11 textes de la
    cassette ; sans effet, chaque joueur lit la cassette dans sa langue. Si l'horloge saute pendant un bulletin de
    l'AEBS (commande d'administrateur), le bulletin suivant remplace celui qui allait dire la ligne du dragon : c'est
    le jeu qui fait ça, et le passage n'est pas redit.
- **Hors jeu** : bancs solo (scénario 15), histoire et multijoueur (scénario w) OK ; mutations : 341 sur 341
  attrapées (`tests/mutations_04.py`, dont 23 pour la 0.10) ; contrôle des traductions sans erreur.

## État de la version 0.9.0

- **0.9.0 en jeu** (2026-12-06, 42.22.2, `-debug`, français, avec Knox Parachute et les autres mods Knox ; actions
  lancées par la console de test, menus du jeu ouverts par leurs vrais événements) :
  - **Solo** ✅ : menu du dragon (Soigner, Faire cuire du coke, entrées grisées avec leur raison) ; cokerie (8
    charbons → 4 cokes) ; cataplasme, onguent au saindoux (3 usages puis la jarre vide), fumée de camomille ; mue à la
    caresse (Noir de gouffre) ; sifflet d'un survivant (un sauvage pique) et du Dragonnier ; saut à 11 étages avec
    Knox Parachute (voile ouverte, dragon reparti) ; reposoir hors ville (os et écaille Rouille) et refus en ville ;
    tertre (dragon suivant au lien 40) ; trois recettes chargées par le jeu ; cueillette : Rouille, Noir et Gris
    inscrits, pas la Pie.
  - **Serveur dédié** ✅ (deux jeux sur le même ordinateur) : sifflet donné à un personnage d'avant la 0.9 ; cokerie
    (charbons retirés et cokes donnés des deux côtés) ; onguents ; mue (écaille chez le serveur et chez le joueur) ;
    sifflet d'un survivant : « Rien ne répond » par défaut, et avec *Toujours* un sauvage part de 60 cases, pique et
    brûle (vu par les deux joueurs) ; saut à 8 étages (selle libérée par le serveur, voile vue par l'autre joueur) ;
    reposoir vu par les deux joueurs ; mort du dragon, tombeau, cairn, message « Le tertre est dressé », dragon
    suivant au lien 40.
  - **Partie hébergée** ✅ : « hello » en 0.9.0, sifflet d'un personnage d'avant la 0.9, cokerie, onguent au saindoux
    (3 → 2 → 1 → jarre, pareil chez l'hôte et chez l'invité), sifflet de l'hôte (« Rien ne répond »), saut.
  - **Trouvé et corrigé** : sur serveur dédié, l'onguent au saindoux montrait un usage de moins chez le joueur
    (`UseDelta = 0.33` ; paquet ItemStats du jeu) → `UseDelta = 0.33333334`, revu en jeu sur les deux serveurs.
    `DBL.VERSION` était resté à 0.8.0 → corrigé. Deux contrôles nouveaux dans `tests/sim_lore.lua`.
  - **Icônes provisoires** (icônes du jeu, en attendant le choix) : le jeu trouve les six (`getTex` en solo :
    `Item_FlintAngular`, `Item_Whistle_Bone`, `Item_MashedHerbs`, `Item_ClayJar_Fired`, `Item_Chamomile_Dried`) ;
    l'onguent au saindoux y a 3 usages sur 3.
  - **Pas vus** ⏳ : les trois onguents fabriqués depuis le menu de fabrication (recettes chargées seulement), une
    écaille trouvée en cueillette (chance 1, comme la pièce d'or du jeu), l'API utilisée par un autre mod, les sons
    entendus à l'oreille (le jeu de test tourne sans son), les icônes définitives.
- **Hors jeu** : bancs solo (scénario 14), histoire et multijoueur (scénario v) OK ; mutations : 318 sur 318 attrapées (`tests/mutations_04.py`, dont 41 pour la 0.9) ; contrôle des traductions sans erreur.

## État de la version 0.8.0

- **0.8.0 en jeu** (2026-12-05, 42.22.2, `-debug`, français, avec Knox Visitor) : en solo, 60 feuillets créés
  donnent les quatre familles (Pruitt 14, Sexton 16, Spurlock 17, Akers 13) et 30 carnets donnent 18 variantes de
  Knox ; les 11 imprimés nouveaux ou changés s'ouvrent dans la fenêtre du jeu, texte entier sur la feuille ; la
  courtepointe n'a pas d'imprimé ; C8 : « Ton dragon est mort », puis au rappel « Un autre dragon du Creux a répondu
  à ton sifflet », une seule fois ✅. Sur serveur dédié local et en partie hébergée : les variantes tirées par le
  serveur arrivent chez le joueur (20 sur 20) et C8 marche ✅ ([multijoueur.md](multijoueur.md#état-des-tests)).
- **Hors jeu** : bancs solo, histoire et multijoueur OK ; mutations : 277 sur 277 attrapées (`tests/mutations_04.py`, dont 10 pour la 0.8) ; contrôle des traductions sans erreur.

## État de la version 0.7.2

- **Solo** : testé en jeu jusqu'à la 0.5.3 (42.22.2, avec le mode debug). La 0.6.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-04 (souffle, endurance, dragon nerveux près des zombies : ✅ ; taches noires au sol en vol
  haut et dragon allégé trop anguleux : ❌, corrigés en 0.6.1). La 0.7.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-05 : le nouveau dragon est jugé bon, aucune erreur du mod dans `console.txt` ✅ ; le détail
  point par point reste à faire ⏳ ([essais_0.7.md](essais_0.7.md)). La 0.7.1 ne change que les images de
  présentation (icône, affiche, aperçu, images du README), la 0.7.2 que le « hello » du multijoueur.
- **Hors jeu** : la 0.7.2 passe les bancs d'essai (solo, histoire, multijoueur `--real` et son autotest) ;
  elle attrape les 267 mutations sur 267 (`tests/mutations_04.py`) ; le contrôle des traductions (8 dossiers de
  langue) ne trouve aucune erreur.
- **Multijoueur** : écrit pour les serveurs dédiés et les parties hébergées, vérifié par le banc hors jeu qui sépare
  le serveur des joueurs. **Essayé en jeu le 2026-12-05** avec la 0.7.1 (serveur dédié local et deux jeux sur un
  Mac) : connexion, reconnexion, appel, passager, vol, souffle, déconnexion en vol et griffe de défense ✅ ; premier
  « hello » perdu 5 fois sur 5 ❌, corrigé en 0.7.2 et vérifié en jeu le jour même ✅. **Pas encore à deux sur deux
  ordinateurs** ⏳.
  Détail : [multijoueur.md](multijoueur.md#état-des-tests).

## Pas encore vu en jeu ⏳

La fiche du dragon à la manette ; les Manuels II et III ; une ancienne sauvegarde (0.3, 0.4) ; une écaille et une cassette ramassées par un
joueur ; les sons à l'oreille (le jeu d'essai tourne sans son) ; le multijoueur sur deux
ordinateurs (la griffe qui défend, lien 80, a été vue à l'essai multijoueur local). Vus le 2026-12-06 : les quatre
nouvelles langues, le Manuel I, la faim, tout le programme d'Earl, l'API par un autre mod, un dragon trop nerveux, sa
fuite et son retour, la nuit, la robe Pie calcaire, les images 2D, la fiche du dragon. La liste complète, point par
point, avec les limites encore à vérifier : [technique.md](technique.md#limites-connues).

Vues le 2027-01-01 (0.10.40) : les icônes définitives des huit objets de la 0.9. Vus le 2026-12-31 (0.10.38, sans mode debug, trois modes) : une partie entière, de la création du personnage à une
sauvegarde rechargée, et le vol haut au-dessus des maisons depuis la correction des cases noires (0.6.1), sans case
noire. Le détail est dans « État de la version 0.10.39 », plus haut.

Déjà vus avec la 0.5.3 (2026-12-04, solo, `-debug`) : l'attaque d'un dragon sauvage (piqué, griffes, puis souffle de
feu), le dragon pâli dans un brouillard épais, les soins (caresser, nourrir, renommer) et l'XP de Dressage.

## Tests en jeu, version par version

Version 0.1.0 testée le 2026-11-27 (jeu 42.22.2, solo, `-debug`, triches Invisible et God Mode cochées, Retro Ray
Gun et Plasma Saber aussi chargés) : `~/Zomboid/console.txt` et deux vidéos de l'utilisateur. Versions 0.2.1 et
0.2.2 testées le 2026-11-28 (jeu 42.22.2, solo, `-debug`, de jour, sans brouillard, les mêmes mods chargés) :
`~/Zomboid/console.txt` et quatre vidéos de l'utilisateur. Version 0.3.1 testée en solo le 2026-11-28 (même
configuration) : `~/Zomboid/console.txt` et l'avis du joueur (aspect du dragon, vol, toits, incendies). Version 0.3.2
testée en solo le 2026-11-29 (même configuration) : `~/Zomboid/console.txt` et l'avis du joueur (cavalier visible en
vol haut, souffle, incendies). Le multijoueur (0.3.0) a été essayé en jeu pour la première fois le 2026-12-05 (voir
plus bas).

La 0.4, le 2026-11-29, passe le banc solo (`real`), le banc multijoueur (`--real`, scénarios a à p), le banc de
l'histoire et les mutations ; la 0.4.2 (robes) passe les cinq bancs (solo avec et sans les vraies données,
multijoueur `--real` avec le scénario q, `--selftest`, histoire) et 81 mutations sur 81 ; la 0.4.3 (formes) les passe
aussi (scénario multijoueur r ; formes vérifiées avec les données du mod), avec 95 mutations sur 95 ; la 0.5
(besoins, relecture, interface du dragon) aussi (scénarios solo 11 et 12, scénario multijoueur s), avec 243
mutations sur 243 ; la 0.6 (stabilisation, allègement, langues) aussi, avec 263 mutations sur 263 (265 sur 265 en
0.6.1). Des essais en jeu en solo ont suivi pour les 0.4.0, 0.5.0 à 0.5.3 (`console.txt`, captures et avis du
joueur), puis pour la 0.6.0 sans `-debug` (voir plus haut). Détail dans le [CHANGELOG](../CHANGELOG.md).

Le 2026-12-05, essai multijoueur réel en local avec la 0.7.1 : un serveur dédié et deux jeux sur le même Mac (J1, et
J2 en Dragonnier), `console.txt` des deux jeux et journaux du serveur. Le premier « hello » y était perdu à chaque
connexion : la 0.7.2 le corrige (vérifié en jeu l'après-midi même : `snap` reçu 0,2 s et 0,7 s après le premier
« hello », sans renvoi, aucune erreur Lua), et le banc multijoueur modélise désormais ce que l'essai a montré (commande perdue
pendant `OnCreatePlayer`, écran « Cliquez pour commencer » où les messages du serveur arrivent avant le premier
tick). Détail dans le [CHANGELOG](../CHANGELOG.md) (0.7.2).

## Fichiers lus après un essai

`~/Zomboid/console.txt` (lignes `[DragonBloodline]`, écrites avec `-debug` ou avec l'option du joueur *Journal de
test (console.txt)*), les vidéos et captures du joueur (gardées privées, jamais dans le dépôt) et son avis. En
multijoueur, les lignes du serveur et des joueurs sont décrites dans [multijoueur.md](multijoueur.md).
