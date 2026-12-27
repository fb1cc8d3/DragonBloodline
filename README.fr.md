# Dragon Bloodline — mod Project Zomboid (Build 42)

<img src="docs/images/banniere.fr.png" width="100%" alt="Dragon Bloodline : un dragon sellé crache du feu sur une grange, au-dessus des toits du comté de Knox, au crépuscule. Depuis deux siècles, des familles des collines gardent des dragons dans le Creux. En juillet 1993, elles sont mortes ou ont tourné, et leurs dragons sont sortis chasser.">

[English](README.md) · **Français**

*Depuis plus de deux siècles, quelques familles des collines du comté de Knox gardent des dragons dans les gouffres
calcaires qu'elles appellent le Creux. En juillet 1993, les familles sont mortes ou ont tourné, et leurs dragons sont
sortis chasser.*

Des dragons survolent désormais le comté, et celui qui vous voit à découvert peut piquer sur vous. Choisissez le
métier **Dragonnier** et ils vous épargnent : vous avez **votre propre dragon**, que vous sifflez, montez au-dessus
des toits et faites cracher du feu sur les morts. Nourrissez-le, caressez-le, volez ensemble : votre lien et votre
compétence **Dressage de dragon** débloquent ce qu'il sait faire.

Version **0.10.25** · Build 42.22+ · solo · multijoueur en test · 6 langues · Mod ID `DragonBloodline` · Workshop : bientôt

Du même auteur : [la série Knox](https://steamcommunity.com/sharedfiles/filedetails/?id=3851413692), cinq mods sur la nuit du 4 juillet 1993 dans le comté de Knox ; avec
[Knox Parachute](https://steamcommunity.com/sharedfiles/filedetails/?id=3851407334), sautez de votre dragon en vol.

## En 30 secondes

- **Devenez Dragonnier** (nouveau métier, 8 points) : les dragons vous épargnent, et votre propre dragon attend à son
  nid.
- **Sifflez, montez, volez** : flèche gauche pour appeler et monter, touches de déplacement pour diriger, flèches haut
  et bas pour l'altitude ; votre dragon passe seul au-dessus des toits.
- **Crachez le feu** (flèche droite) sur les zombies en dessous ; à partir du niveau 5, de vrais incendies.
- **Prenez soin de lui** : lien, faim (il mange de la viande), santé et humeur, avec sa fiche et ses moodles ;
  soignez-le avec les onguents du Creux.
- **Son feu sert aussi d'outil** : il cuit du coke, il mue (écailles de mue), et le sifflet de la famille appelle
  votre dragon. Avec le mod Knox Parachute, sautez de son dos en vol.
- **Apprenez le Dressage de dragon** (nouvelle compétence, de 0 à 10) : chaque niveau débloque l'altitude, la vitesse,
  le souffle, un passager…
- **Les autres, à l'abri** : les dragons sauvages piquent sur qui reste à découvert. De vieux papiers, trois livres
  et une cassette vidéo racontent l'histoire des familles du Creux.
- **Écoutez la radio** : sur 27,2 MHz, un vieil homme des familles parle pendant les premiers jours, et le bulletin
  d'urgence du jeu signale les dragons sauvages qui sont vraiment passés.

## Installer

1. Abonnez-vous sur le Workshop (bientôt), ou copiez le dossier `mod/` de [ce dépôt](https://github.com/fb1cc8d3/DragonBloodline) dans
   `~/Zomboid/Workshop/DragonBloodline` (Windows : `C:\Users\<nom>\Zomboid\Workshop\DragonBloodline`).
2. Menu principal > Mods : cochez **Dragon Bloodline**. Partie existante : Charger > la partie > « Choisir les Mods ... ».
3. Il marche seul, sans ordre de chargement. Les dragons sauvages arrivent dans les minutes qui suivent.

<details><summary>Installer une version téléchargée sur GitHub</summary>

Pour essayer une version précise (un tag) sans le Workshop :

1. Sur GitHub, ouvrez **Tags**, choisissez la version (par exemple `v0.8.0`) et téléchargez **Source code (zip)**.
2. Dézippez-le : vous obtenez un dossier `DragonBloodline-0.8.0/`. Le jeu n'a besoin que de son dossier `mod/` (`Contents/`,
   `preview.png`, `workshop.txt`) ; le reste est la documentation.
3. Copiez `mod/` dans votre dossier `Zomboid/Workshop/` et renommez-le `DragonBloodline` :
   - Windows : `C:\Users\<nom>\Zomboid\Workshop\DragonBloodline`
   - macOS et Linux : `~/Zomboid/Workshop/DragonBloodline` (sur macOS : Finder > Aller > Aller au dossier…)

   Vérifiez le chemin : `Zomboid/Workshop/DragonBloodline/Contents/mods/DragonBloodline/42/mod.info`.
4. Menu principal > Mods : cochez **Dragon Bloodline**, comme plus haut.

Une seule copie à la fois : si vous êtes abonné sur le Workshop, ou si une ancienne copie est déjà dans
`Zomboid/Workshop/`, désabonnez-vous ou retirez-la d'abord, sinon le jeu voit le mod deux fois. Revenir à une version
plus ancienne peut abîmer une partie jouée avec une plus récente : copiez d'abord votre sauvegarde. En multijoueur, le
serveur et chaque joueur doivent avoir exactement cette version : une copie prise sur GitHub ne se télécharge pas
toute seule.

</details>

## Comment l'obtenir

À la création du personnage, choisissez le métier **Dragonnier** (icône : tête de dragon grise). Il coûte
**8 points**, comme Vétéran, et donne :

| | Quoi | Détail |
|---|---|---|
| <img src="docs/images/icone_trait_dragonnier.png" width="32" alt="Icône du trait : tête de dragon rouge en pixel art"> | trait **Présenté au Creux** | les dragons ne vous attaquent pas, et vous pouvez appeler et monter votre propre dragon ; il vient avec le métier, jamais seul |
| | **Dressage de dragon** +2 | vous commencez au niveau 2 |
| | **Élevage** +1 | la compétence du jeu |
| <img src="docs/images/icone_lettre_meme.png" width="32" alt="Lettre pliée fermée par un cachet de cire à la flamme"> | **Lettre de Mémé** | dans votre inventaire dès le départ ; elle donne le nom de votre dragon |
| <img src="docs/images/icone_mod.png" width="32" alt="Petit dragon rouge en vol"> | **votre dragon** | il attend à son nid, avec un nom tiré au hasard |

Un rappel s'affiche une fois, juste après la création. Sans le trait, impossible d'appeler ou de monter un dragon.

### Votre dragon

- **Il n'est qu'à vous** et ne disparaît jamais. Son nom est l'un des 30 du mod (Vieille-Rouille, Suie, Braise,
  Gnôle, Mabel, Boone…). Un autre Dragonnier ne peut pas le monter, et les dragons sauvages ne se montent pas du tout.
- **Son nid** est un point invisible à 100 cases de l'endroit où vous avez reçu votre dragon. Appelé, il vient de là
  (ou de plus près), se pose à 2 à 5 cases devant vous et vous attend 7 min 30 (2 heures de jeu) avant de rentrer.
- **En multijoueur**, il appartient à votre compte : un nouveau Dragonnier sur le même compte retrouve le même dragon.
  En solo, il y a un dragon par partie.

<img src="docs/images/ou_ca_se_passe_appel.png" width="480" alt="Schéma vu de dessus, à l'échelle : votre dragon vient de son nid, à 100 cases au plus, et se pose devant vous ; loupe sur la distance de 4,5 cases pour monter">

### Sa robe

Chaque dragon, le vôtre comme les sauvages, reçoit à sa création une **robe** tirée au hasard : ses couleurs, sa forme,
un petit avantage et un caractère. Elle ne change jamais.

| Robe | Chance | Forme | Avantage (réglages par défaut) | Caractère |
|---|---|---|---|---|
| **Rouille des collines** | 40 % | habituelle | l'endurance baisse 20 % moins vite | *Calme* : son stress monte 30 % moins vite |
| **Noir de gouffre** | 30 % | *Massif des gouffres* : corps épais, cou court, cornes de buffle, 12 % plus grand | souffle qui porte 15 % plus loin et enflamme un zombie de plus ; endurance 10 % plus courte | *Ombrageux* : stress × 1,5 (× 0,8 la nuit) |
| **Gris de rivière** | 25 % | *Élancé* : cou et queue de héron, ailes longues | vole 15 % plus vite ; endurance 10 % plus courte | *Docile* : lien gagné × 1,5 |
| **Pie calcaire** | 5 % | *Vieux bélier* : cornes enroulées, collerette | 4 souffles d'avance au lieu de 3 | *Robuste* : santé regagnée × 2 |

Le caractère ne joue que sur votre dragon : les dragons sauvages n'ont pas de besoins. Avec l'option de partie *Robes
des dragons* décochée, tous les dragons sont des Rouilles de forme habituelle, sans aucun effet de robe, et leurs
écailles de mue aussi (0.10.19).

<details><summary>Les quatre formes, en vol et posées (rendus)</summary>

<img src="docs/images/formes_vol.png" width="860" alt="Les quatre dragons sellés en vol plané, à la même échelle, sur fond gris : de gauche à droite la Rouille des collines (forme habituelle), le Noir de gouffre massif aux cornes de buffle, le Gris de rivière élancé au long cou et aux longues ailes, la Pie calcaire vieux bélier aux cornes enroulées">

<img src="docs/images/formes_sol.png" width="860" alt="Les quatre dragons sellés posés, à la même échelle : Rouille, Noir massif plus haut et plus épais, Gris élancé à la longue queue, Pie au bélier à collerette">

*De gauche à droite : Rouille des collines, Noir de gouffre, Gris de rivière, Pie calcaire. Modèles 3D du mod rendus
hors du jeu, avec la caméra et la lumière des objets du jeu, sur un fond neutre.*

<img src="docs/images/vol_dragon.png" width="400" alt="Animation : le dragon rouille sellé, à la peau écaillée, bat des ailes en vol">
<img src="docs/images/rendu_dragon.png" width="480" alt="Dragon couleur rouille posé, peau écaillée, ailes veinées basses, selle de cuir patinée sur le dos">

*Le cycle de vol (20 images, 12 par seconde comme dans le jeu) et le dragon posé avec sa selle. Rendus, pas des
captures en jeu.*

</details>

## Dans le jeu

1. **Créez un Dragonnier** et lisez la Lettre de Mémé : clic droit > *Inspecter*.
2. **Appelez** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Il se pose dehors, au sol, même si vous
   entrez dans une maison entre-temps (0.10.24 ; avant, il pouvait se poser dans la chambre). Resté sur un toit, il se
   rappelle.
3. **Montez** (à 4,5 cases au plus, au même étage) : flèche gauche, ou clic droit > *Monter sur le dragon*.
4. **Volez** : les touches de déplacement dirigent (au sol, avancer fait décoller) ; les flèches haut et bas changent
   l'altitude, de 2 à 7 étages au-dessus du sol selon votre niveau (ou du toit d'une tour, où le dragon peut aussi se
   poser : 0.10.20 ; par-dessus les plus hautes, jamais au-dessus de l'étage 31, le plus haut d'une carte : 0.10.21) ; la touche de course va plus vite à partir du niveau 3. Au-dessus de vous : « Vieille-Rouille
   (Rouille des collines)  -  endurance 73 %  -  feu 2/3 ».
5. **Souffle de feu** (à partir du niveau 2) : flèche droite, ou clic droit > *Souffle de feu*. Jusqu'à 6 zombies
   devant le dragon prennent feu, jamais sous un toit. À partir du niveau 5, bâtiments et arbres prennent aussi
   vraiment feu (4 feux du jeu au plus par souffle), et le feu se propage.
6. **Posez-vous** : flèche bas jusqu'au sol. **Descendez** : flèche gauche, ou clic droit > *Descendre du dragon*.
   Votre dragon attend 7 min 30, puis rentre à son nid.
7. **Occupez-vous de lui** : près de votre dragon posé, clic droit > *son nom* > *Info*, *Caresser*, *Nourrir*,
   *Soigner*, *Faire cuire du coke* ou *Renommer ton dragon (Rouille des collines)*, la robe entre parenthèses.

En multijoueur, n'importe quel autre joueur peut **monter derrière** un Dragonnier de niveau 4 ou plus dont le lien
avec son dragon est d'au moins 60 : clic droit > *Monter derrière le dragonnier*. Le passager ne pilote pas, ne crache
pas de feu et ne gagne pas d'XP.

Votre dragon **se fatigue** en vol (5 min au niveau 0, environ 9 min au niveau 10, deux fois plus vite en montée ou
avec la touche de course) et récupère en 2 min au sol ; il ne décolle pas sous 30 %, même posé contre un bâtiment
(avant la 0.10.23, les touches tenues vers sa façade le faisaient grimper jusqu'au toit). Il garde **3 souffles**
d'avance et en refait un toutes les 20 minutes de jeu.

<details><summary>Le menu clic droit, l'endurance et le souffle en chiffres</summary>

| Entrée du menu | Quand elle apparaît | Grisée si |
|---|---|---|
| *Appeler un dragon* | Dragonnier, votre dragon n'est pas posé à moins de 6 cases | pas dehors ou en véhicule (« Sors dehors pour appeler un dragon ») |
| *Monter sur le dragon* | un dragon posé à moins de 6 cases (le vôtre d'abord) | pas Dragonnier, pas votre dragon, dragon sauvage, en véhicule, à plus de 4,5 cases, à un autre étage ou dragon trop nerveux (raison dans l'info-bulle) |
| *nom de votre dragon* > *Info*, *Caresser*, *Nourrir*, *Soigner*, *Faire cuire du coke (8 charbons pour 4)*, *Renommer ton dragon (Rouille des collines)* | votre dragon à moins de 12 cases, pas au nid | voir [docs/jeu.md](docs/jeu.md) |
| *Descendre du dragon* | monté | en l'air (« Pose-toi d'abord (descends jusqu'au sol) ») |
| *Sauter (parachute)* (à la place de *Descendre du dragon*) | monté, en l'air, Knox Parachute actif et un parachute plié sur le dos | à moins de 3 étages du sol (« Trop bas pour sauter : monte encore ») |
| *Siffler* (clic droit sur le Sifflet du Creux) | l'objet dans l'inventaire | Dragonnier pas dehors |
| *Info* | monté | — |
| *Souffle de feu* | monté | — (avant le niveau 2, sans charge ou trop tôt : refusé avec un message) |
| *Monter derrière le dragonnier* | multijoueur, un dragon posé avec un Dragonnier en selle, à moins de 6 cases | en l'air, place prise, en véhicule, à plus de 4,5 cases ou à un autre étage, Dragonnier sous le niveau 4, lien sous 60 |
| *Descendre du dragon* (passager) | passager | en l'air |

| Ce qui se passe | Par défaut |
|---|---|
| Vol de croisière | plein → vide en 5 min au niveau 0 ; 4 % de consommation en moins par niveau (≈ 5 min 25 au niveau 2, ≈ 9 min 15 au niveau 10) |
| Montée, ou vol avec la touche de course | consommation × 2 |
| Chaque souffle | − 5 % d'endurance |
| À 25 %, puis à 0 % | « Ton dragon fatigue : pose-toi bientôt », puis il descend se poser tout seul |
| Repos | posé (même avec vous en selle) ou au nid : vide → plein en 2 min |
| Décollage | pas sous 30 % (« Ton dragon est trop fatigué pour décoller ») |
| Souffles d'avance | 3 ; un de plus toutes les 20 minutes de jeu (≈ 1 min 15 réelle) |
| Délai entre deux souffles | 6 s (niveaux 2 à 4), 4 s (5 à 7), 3 s (8 à 10) |

</details>

### Le souffle qui cuit (0.9)

Le feu de votre dragon sert aussi d'outil, comme pour les familles du Creux.

- **Coke** : près de votre dragon posé, clic droit > *son nom* > *Faire cuire du coke (8 charbons pour 4)*. Huit
  charbons de bois de votre inventaire deviennent quatre cokes, pour une charge de souffle (niveau 2 du Dressage).
- **Écailles de mue** : un dragon bien soigné (lien 40, au moins la moitié de sa santé) perd parfois une écaille de sa
  couleur quand vous le caressez, une par jour de jeu au plus (deux avec un lien de 80). On en trouve aussi, très
  rarement, à la cueillette dans les bois et les champs, et là où un dragon sauvage s'est reposé, avec des os.
- **Onguents du Creux** : trois recettes faites avec des objets du jeu, que tout le monde peut préparer. Donnez-les à
  votre dragon par clic droit > *son nom* > *Soigner*.
- **Sifflet du Creux** : le Dragonnier reçoit celui de sa famille avec la Lettre de Mémé. Clic droit > *Siffler*
  appelle votre dragon. Un survivant qui n'a jamais été présenté fait venir un dragon sauvage, qui pique sur lui (en
  solo seulement, par défaut).
- **Saut en parachute** : avec le mod Knox Parachute et un parachute plié sur le dos, la touche d'appel (ou clic
  droit > *Sauter (parachute)*) vous fait sauter de votre dragon en vol, à 3 étages au moins du sol, ou du toit d'une
  tour (0.10.18). La voile s'ouvre comme pour toute chute, et votre dragon rentre à son nid. Posé sur un fleuve ou un
  lac, même au milieu de l'Ohio, vous êtes mené à terre (0.10.17).
- **Tertre** (option *Le dragon peut mourir*) : six pierres en tertre (le cairn du jeu), dressées à moins de 3 cases
  de là où votre dragon est mort, dans les 30 jours, font commencer le suivant au lien 40.

<details><summary>Les recettes et les soins en chiffres</summary>

| Recette | Ingrédients | Effet |
|---|---|---|
| *Préparer un cataplasme d'argile du Creux* (Premiers soins 3) | mortier et pilon (gardés), 1 argile, 3 consoudes fraîches ou séchées | +0,25 de santé |
| *Préparer un onguent au saindoux* | mortier et pilon (gardés), 1 saindoux, 2 consoudes ou plantains, 1 jarre d'argile cuite | +0,15 de santé, trois fois ; la jarre revient vide |
| *Préparer une fumée de camomille* | 3 camomilles séchées, 1 charbon de bois, un bol (gardé) | humeur −20, nervosité deux fois plus courte |

Il faut 2 heures de jeu entre deux soins qui guérissent, et 1 heure entre deux fumées. Chaque soin donne +1 de lien,
et +1 XP de Dressage sur votre propre dragon. Avec l'option *Nourrir le dragon d'un autre*, vous pouvez aussi soigner
le dragon d'un autre joueur. Une cuisson de coke coûte une charge, 5 % d'endurance et la faim d'un souffle, et donne
+2 XP de Dressage.

</details>

### Prendre soin de votre dragon

<img src="docs/images/soins_fiche.png" width="600" alt="La fiche du dragon, fenêtre sombre du jeu : à gauche l'image du dragon noir massif ; à droite son nom, Suie, sa robe et sa forme, cinq barres (lien, satiété, santé, calme, endurance), trois cases de souffle dont deux pleines, le niveau de Dressage du cavalier et son caractère, et les boutons Renommer et Nourrir">

*La fiche de votre dragon (Info), dessinée hors du jeu avec les textes et les couleurs du mod.*

Votre dragon a un **lien** avec vous, la **faim**, la **santé** et l'**humeur**, tenus par le serveur (en solo, par
votre jeu). Nourrissez-le de viande (crue ou cuite, pas pourrie, pas en boîte), caressez-le, volez ensemble : à 60 de
lien il accepte un passager, à 80 il vient deux fois plus vite et griffe les zombies collés à vous. S'il a faim, son
endurance est plafonnée ; affamé, il ne crache plus de feu et ne décolle plus. Gravement blessé par des zombies ou du
feu quand il est posé, il s'enfuit à son nid pour 12 heures de jeu (ou meurt, si *Le dragon peut mourir* est cochée).
Trop nerveux, il refuse un moment d'être monté. En vol, une colonne de **moodles du dragon** à côté des vôtres montre
ce qui ne va pas. En multijoueur, ses besoins sont figés quand vous n'êtes pas connecté.

<details><summary>Les besoins en chiffres, les moodles du dragon</summary>

| Besoin | Monte avec / baisse avec | Ce que ça change |
|---|---|---|
| **Lien** (0 à 100, départ 30) | le nourrir, le caresser (une fois par heure de jeu), voler ensemble, brûler des zombies / affamé, pas vu depuis 3 jours de jeu, brûlé par ses propres feux | sous 20 : il peut ignorer le sifflet ; 40 et plus : endurance qui baisse 10 % moins vite ; 60 et plus : il accepte un passager ; 80 et plus : il vient deux fois plus vite et griffe un zombie collé à vous toutes les 3 s, au sol |
| **Faim** | environ un tiers de sa jauge de faim par jour de jeu, plus le vol et le souffle / la viande | a faim : endurance au plus 75 % ; affamé : plus de feu, plus de décollage, perd du lien et de la santé |
| **Santé** | le repos / les zombies collés à lui posé, le feu sous lui, la famine | blessé : vitesse et endurance − 20 % ; à 0 : il s'enfuit à son nid pour 12 heures de jeu (ou meurt) |
| **Humeur** | le repos, les caresses, la nourriture / les zombies autour de lui posé, les blessures, la faim, votre longue absence | nerveux : il vient deux fois moins vite ; trop nerveux : il refuse d'être monté pendant 10 minutes de jeu |

Comptez 1,5 à 2,5 kg de viande par jour de jeu ; au nid, il chasse un peu seul (sa faim reste sous la moitié).

<img src="docs/images/soins_moodles.png" width="760" alt="Les huit icônes des moodles du dragon en forme d'écaille (tête, aile essoufflée, viande affamé, cœur brisé blessé, œil nerveux, selle barrée trop nerveux, cœur vert fidèle, nid), la colonne en vol avec le nom Suie et une bulle d'aide, et la ligne au-dessus du cavalier : Suie (Noir de gouffre), endurance 18 %, pas de feu, affamé">

*Les moodles du dragon et la ligne au-dessus du cavalier, dessinés hors du jeu avec les icônes et les textes du mod.*

</details>

Tous les chiffres, le menu, la fiche et les moodles : [docs/jeu.md](docs/jeu.md).

### La compétence Dressage de dragon

Une vraie compétence du jeu, de 0 à 10, dans la fenêtre des compétences sous *Activités agricoles*. Son info-bulle
donne chaque niveau :

| Niveau | Débloque | Niveau | Débloque |
|---|---|---|---|
| 0 | appeler et monter ; 2 étages ; vitesse × 0,7 ; pas de course | 6 | pleine vitesse : 7 cases/s, 12,6 avec la touche de course |
| 1 | 3 étages | 7 | 7 étages |
| 2 (départ) | le souffle de feu, toutes les 6 s, sur les zombies seulement | 8 | un souffle toutes les 3 s |
| 3 | la course en vol ; vitesse × 0,85 | 9 | votre dragon se fatigue 10 % moins vite |
| 4 | 5 étages ; un passager (lien 60) | 10 | vitesse × 1,1 |
| 5 | de vrais incendies ; un souffle toutes les 4 s | | |

**L'XP**, pour le Dragonnier seulement : le vol (1 par 10 s), les zombies enflammés, les atterrissages en douceur,
les appels, les caresses et les repas de votre dragon. Environ 7 h 30 de vol mènent du niveau 2 au niveau 10 ; les
trois **Manuels du dragonnier** accélèrent. Avec *Progression du dragonnier* décochée, tout est débloqué dès le départ.

### Touches (Options > Mods > Lignée du dragon)

| Action | Touche par défaut |
|---|---|
| *Dragon : appeler / monter / descendre* | flèche gauche |
| *Dragon : prendre de l'altitude* (au sol : décoller) | flèche haut |
| *Dragon : perdre de l'altitude* (jusqu'à se poser) | flèche bas |
| *Dragon : souffle de feu* | flèche droite |
| Diriger / voler plus vite (× 1,8, à partir du niveau 3) | les touches de déplacement / la touche de course du jeu |

### Options de partie (page « Lignée du dragon »)

28 options, dont *Nombre de dragons sauvages* (1), *Chance d'attaque (%)* (35), *Les dragonniers sont épargnés*
(oui), *Le souffle brûle bâtiments et arbres* (oui), *Objets de l'histoire dans le butin* (1), *Robes des dragons*
(oui) et *Le dragon peut mourir* (non).

<details><summary>Les 28 options de partie</summary>

| Option | Défaut | Plage | Effet |
|---|---|---|---|
| *Nombre de dragons sauvages* | 1 | 0 à 5 | dragons qui survolent votre région ; 0 = aucun (les Dragonniers gardent leur dragon) |
| *Heures entre deux passages* | 4 | 0,25 à 72 | temps moyen, en heures de jeu, entre deux passages d'un même dragon sauvage |
| *Chance d'attaque (%)* | 35 | 0 à 100 | chance qu'un dragon qui vous voit dehors pique sur vous ; 0 empêche aussi l'attaque d'un dragon posé |
| *Blessures des dragons* | 1 | 0 à 5 | multiplie les blessures des griffes et du feu ; à 0, les griffes vous font encore tomber |
| *Les dragonniers sont épargnés* | oui | — | les dragons n'attaquent jamais un Dragonnier |
| *Vitesse de vol* | 1 | 0,5 à 3 | multiplie la vitesse du dragon monté ; en multijoueur, 15 cases/s au plus |
| *Le souffle brûle bâtiments et arbres* | oui | — | vrais feux du jeu à partir du niveau 5 (4 au plus par souffle) ; ils se propagent selon l'option du jeu *Propagation du feu* ; les dragons sauvages n'en allument pas |
| *Petites flammes au sol* | oui | — | 1 à 3 petites flammes de 4 à 8 s qui ne s'étendent jamais (solo) ; elles comptent dans la limite de zombies ci-dessous |
| *Progression du dragonnier* | oui | — | décochée : tout est débloqué dès le départ, comme au niveau 10 (l'endurance et les charges s'appliquent toujours) |
| *XP du Dressage de dragon* | 1 | 0 à 10 | multiplie l'XP que donne le mod |
| *Multiplicateur d'XP : Dressage de dragon* | 1 | 0 à 1000 | utilisé seulement si l'option du jeu *Utiliser le multiplicateur global* est décochée |
| *Souffles d'avance* | 3 | 1 à 10 | charges de souffle de votre dragon |
| *Minutes pour regagner un souffle* | 20 | 1 à 600 | minutes de jeu pour une charge |
| *Zombies enflammés par souffle* | 6 | 0 à 50 | les plus proches devant le dragon, petites flammes au sol comprises |
| *Objets de l'histoire dans le butin* | 1 | 0 à 10 | multiplie la chance de trouver les objets de l'histoire (0 = jamais) ; seulement les meubles que le jeu n'a pas encore remplis |
| *Robes des dragons* | oui | — | décochée : tous Rouille, forme habituelle, sans effet de robe |
| *Faim de ton dragon* | 1 | 0 à 10 | vitesse à laquelle votre dragon a faim ; 0 = jamais |
| *Blessures de ton dragon* | 1 | 0 à 10 | multiplie ce qui le blesse ; 0 = invulnérable |
| *Lien avec ton dragon* | 1 | 0 à 10 | vitesse à laquelle le lien monte et baisse ; 0 = il ne bouge plus |
| *Le dragon peut mourir* | non | — | cochée : il meurt à 0 de santé (votre prochain appel en fait venir un nouveau, lien 30 : « Un autre dragon du Creux a répondu à ton sifflet ») ; décochée : il s'enfuit à son nid pour 12 heures de jeu |
| *Humeur de ton dragon* | oui | — | décochée : il reste toujours calme |
| *Nourrir le dragon d'un autre* | non | — | multijoueur ; cochée : clic droit sur le dragon posé d'un autre > *Dragon d'un autre* > *Nourrir*, *Soigner* (ou *Info*) ; vous gagnez votre propre lien avec lui |
| *Souffle de cokerie* | oui | — | votre dragon posé cuit 8 charbons de bois en 4 cokes pour une charge de souffle |
| *Écailles de mue* | oui | — | écailles à la caresse, à la cueillette (s'il y a des dragons sauvages) et aux reposoirs |
| *Reposoirs des sauvages* | oui | — | un sauvage qui s'est posé laisse parfois des os et une écaille ; jamais en ville |
| *Le sifflet attire les sauvages* | En solo seulement | Jamais, En solo seulement, Toujours | un survivant jamais présenté qui siffle dehors fait piquer un sauvage sur lui, une fois par jour de jeu au plus |
| *Saut en parachute (Knox Parachute)* | oui | — | avec le mod Knox Parachute, sauter de son dragon en vol (3 étages au moins) |
| *La radio du Creux* | oui | — | la fréquence des familles (27,2 MHz) et la ligne du bulletin d'urgence après un vrai passage de sauvage ; la fréquence se crée au chargement de la partie |

Le mod relit chaque option au moment où il s'en sert : une nouvelle valeur compte tout de suite (sauf *Objets de
l'histoire dans le butin*, appliquée au chargement de la partie, *Heures entre deux passages*, qui compte au
prochain départ du dragon, et la fréquence de *La radio du Creux*, créée au chargement : la décocher la fait
taire au chargement suivant). Dans une partie existante en solo, ces options ne se changent que par le mode debug.

</details>

### Options du joueur

- Options > Mods > Lignée du dragon > *Journal de test (console.txt)* (non) : le mod écrit ses lignes
  `[DragonBloodline]` dans `~/Zomboid/console.txt` même sans `-debug`, pour les rapports de bug.
- L'option du jeu *Affichage des objets 3D* (Options > Affichage et performances, oui) : décochée, le dragon est
  dessiné en images 2D et cache son cavalier en vol.

## Les dragons sauvages

Ils viennent **là où vous êtes**, de jour comme de nuit, par tous les temps. Durées pour la journée par défaut du jeu
(1 heure de jeu = 3 min 45 réelles) :

| Ce qui se passe | Par défaut |
|---|---|
| Dragons sauvages | 1 (option de partie, de 0 à 5) |
| Premier passage d'une nouvelle partie | entre 45 s et 7 min 30 |
| Ensuite | toutes les 9 à 21 minutes réelles (15 en moyenne) |
| Passage | une ligne droite qui passe à 18 cases de vous au plus, à 11-15 m de haut, en 30 s environ |
| Piqué | s'il vous voit **dehors** (pas dans un bâtiment ni un véhicule) à moins de 30 cases : 35 % de chances ; « Un dragon fond sur toi ! » ; il renonce si vous vous abritez, ou après 15 s |
| Coup | griffes (55 % : 1 ou 2 blessures, sans infection zombie, et vous tombez) ou feu (45 % : 1 à 3 brûlures) |
| Repos | une fois sur quatre, il se pose 2 à 6 min, à 10-30 cases de vous, et attaque quiconque s'approche à moins de 6 cases, sauf un Dragonnier |

Un Dragonnier n'est jamais attaqué (par défaut : option *Les dragonniers sont épargnés*) : le dragon le salue d'un grognement. Votre propre dragon n'attaque personne.

<img src="docs/images/ou_ca_se_passe_sauvage.png" width="480" alt="Schéma vu de dessus, à l'échelle, d'un passage de dragon sauvage : le trajet, qui commence et finit à 90 cases de vous, le cercle de 40 cases où il peut chercher où se poser, celui de 30 cases où il peut vous repérer">

## L'histoire

À sept ans, chaque enfant des familles du Creux est « présenté au Creux » : le dragon apprend son odeur. Un seul par
génération reçoit le sifflet de la famille. En 1958, l'armée a ouvert un dossier, « BRAISE », puis l'a classé. En
juillet 1993, les familles sont mortes ou ont tourné, et leurs dragons sont sortis chasser.

Les papiers s'ouvrent avec clic droit > *Inspecter*, comme les prospectus du jeu ; les trois Manuels sont des livres
de compétence (clic droit > *Lire*). Chaque feuillet du Registre parle d'une des quatre familles, tirée au hasard
quand il apparaît. Avec le mod Knox Visitor du même auteur, un carnet du nid sur deux a une ligne de plus.

<details><summary>Tous les objets de l'histoire (19), et comment les obtenir</summary>

| | Objet | Comment l'avoir | Ce que c'est |
|---|---|---|---|
| <img src="docs/images/icone_lettre_meme.png" width="32" alt="Lettre pliée, cachet de cire rouille à la flamme"> | **Lettre de Mémé** | donnée au nouveau Dragonnier | la lettre de votre grand-mère : comment siffler votre dragon, et son nom |
| <img src="docs/images/icone_page_bible.png" width="32" alt="Page déchirée et roussie, flamme dans la marge"> | **Feuillet du Registre du Creux** (« Page de Bible de famille » avant la 0.8) | butin | les héritiers du sifflet d'une famille (Pruitt, Sexton, Spurlock ou Akers), ses dragons et son sifflet |
| <img src="docs/images/icone_carnet_nid.png" width="32" alt="Carnet de cuir noir marqué au fer d'une flamme"> | **Carnet du nid** | butin | le carnet de celui qui nourrissait le dragon des Sexton, jusqu'au 8 juillet 1993 |
| <img src="docs/images/icone_note_braise.png" width="32" alt="Note de l'armée au coin roussi, tampon rouge à la flamme"> | **Note du dossier BRAISE** | butin, au bunker seulement | une note de l'armée du 14 novembre 1958, tamponnée « CLASSÉ » : l'original |
| | **Fiche de renvoi du dossier BRAISE** | butin | la fiche laissée dans les archives du camp à la place du dossier |
| | **Copie d'un acte de 1789** | butin | une vente de terres, et une note dans la marge |
| | **Lettre d'un éditeur de Louisville** | butin | 1961 : une maison d'édition refuse un manuscrit d'Ada Pruitt |
| | **Page du livre de comptes de la forge** | butin | le maréchal-ferrant de Coalfield, en 1882 |
| | **Étiquette de sac de chaux** | butin | « Chaux du Creux », Pruitt & fils |
| | **Courtepointe de Présentation** | butin | une courtepointe d'enfant au bord roussi (un souvenir : rien à lire) |
| <img src="docs/images/icone_manuel_1.png" width="32" alt="Livre rouille, flamme sur le plat"> | **Manuel du dragonnier I - "Le sifflet et la selle"** | butin | livre de Dressage de dragon, niveaux 3-4 (XP × 5 au plus) |
| <img src="docs/images/icone_manuel_2.png" width="32" alt="Livre noir, flamme sur le plat"> | **Manuel du dragonnier II - "Vents, toits et atterrissages"** | butin, plus rare | niveaux 5-6 (XP × 8 au plus) |
| <img src="docs/images/icone_manuel_3.png" width="32" alt="Livre gris-bleu, flamme sur le plat"> | **Manuel du dragonnier III - "Le feu qui cuit"** | butin, encore plus rare | niveaux 7-8 (XP × 12 au plus) |
| | **Sifflet du Creux** | donné au nouveau Dragonnier ; butin | le sifflet d'os d'une famille : *Siffler* appelle votre dragon |
| | **VHS faite maison : Films de famille 1958-1966** | butin | des films de famille recopiés sur cassette : à regarder dans un magnétoscope branché sur une télé |
| | **Écaille de mue (Rouille des collines)**, **Écaille de mue (Noir de gouffre)**, **Écaille de mue (Gris de rivière)**, **Écaille de mue (Pie calcaire)** : une par robe | votre dragon, à la caresse ; cueillette ; reposoirs des sauvages | grande comme une main, dure comme de la corne |

</details>

<details><summary>Spoiler : la Lettre de Mémé</summary>

> Mon petit,
>
> Si tu lis ça, c'est que le téléphone ne marche plus et que je ne suis pas rentrée de Muldraugh.
>
> Sors, loin des toits, et siffle comme je t'ai appris : deux notes, la deuxième plus basse. *(nom de votre dragon)*
> viendra. Ta bête connaît ton odeur depuis le soir de ta Présentation, et ces bêtes-là n'oublient jamais.
>
> Ne la laisse pas jeûner. Un dragon qui a faim ne connaît plus personne.
>
> Les autres bêtes du Creux sont sorties. Elles ne te feront rien, tu es de la famille. Ceux qui n'ont jamais été
> présentés, si : qu'ils restent sous un toit.
>
> Et ne dis rien aux soldats. Ils sont déjà venus une fois, en 58.
>
> Je t'embrasse fort.
> Mémé

Les autres papiers sont à découvrir en jeu. L'histoire, les conseils de l'écran de chargement et les Manuels en
détail : [docs/histoire.md](docs/histoire.md).

</details>

### La radio du Creux (0.10)

- **La fréquence des familles, 27,2 MHz** : réglez dessus un talkie-walkie Premium Technologies, tactique ou de
  l'Armée américaine, le poste radio nomade de l'armée ou un radioamateur (les postes FM ne descendent pas si bas).
  Pendant les dix premiers jours de la partie, un vieil homme des familles du Creux y parle toutes les deux heures, de
  6 h à 22 h, puis toutes les trois heures ; ce qu'il dit change avec les jours. Ensuite, la fréquence se tait.
- **Le bulletin d'urgence** (l'AEBS du jeu, sur sa fréquence FM habituelle) : quand un dragon sauvage est vraiment
  passé dans les deux dernières heures de jeu, le bulletin de l'heure suivante a une ligne de plus, juste après son
  début (0.10.19), avec le côté de la carte (0.10.20 : le vrai ; il disait toujours « du centre » avec le jeu 42.23) :
  « Contact aérien de grande taille, secteur du nord-est. Non mécanique. Aucun transpondeur. » Une seule fois par
  passage.
- **La cassette** *Films de famille 1958-1966* : dans un magnétoscope branché sur une télé, comme les cassettes du
  jeu. Une fois vue, elle est rangée sous l'onglet *VHS du Creux* de la fenêtre Littérature (0.10.19).
- Option de partie *La radio du Creux* (cochée). En multijoueur, la radio parle la langue du serveur pour tout le
  monde (l'anglais si le mod n'a pas cette langue) ; la cassette se lit dans la langue de chaque joueur.

<details><summary>Spoiler : qui parle sur la fréquence des familles</summary>

Earl Pruitt, né en 1938 (le feuillet des Pruitt). Des nouvelles les trois premiers jours, puis il lit le nom des
familles (jours 4 à 7), puis on n'entend plus que son sifflet (jours 8 à 10, avec une dernière phrase), puis le
silence. Ses répliques :
[docs/histoire.md](docs/histoire.md#la-radio-du-creux-010).

</details>

### Où trouver les objets de l'histoire

<img src="docs/images/ou_trouver_histoire.png" width="640" alt="Carte du comté : Coalfield au sud-est de Brandenburg, le bunker de March Ridge, sept réserves de l'armée et trois salles de contrôle">

*Les lieux rares. Librairies, bibliothèques, églises, fermes et maisons sont dans presque toutes les villes.*

Ces objets sont **rares**. Chance qu'**un** meuble contienne l'objet, avec le préréglage *Apocalypse* :

<details><summary>Tous les lieux et leur chance</summary>

| Objet | Où chercher | Villes | Chance |
|---|---|---|---|
| Feuillet du Registre du Creux | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (au sud-est de Brandenburg ; 16 maisons) | ≈ 4,7 % |
| | vitrine d'antiquités des prêteurs sur gages | Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 2 % (première vitrine) |
| | étagères métalliques des églises | 36 églises, dans presque toutes les villes | ≈ 1,2 % |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 1,2 % |
| Carnet du nid | armoires à outils des remises de ferme | campagne (110 fermes) | ≈ 2,4 % |
| | granges : étagères métalliques, caisses, autres meubles | campagne (185 granges) | ≈ 0,2 à 0,65 % |
| Note du dossier BRAISE | bunker de la guerre froide de March Ridge (sous-sol) : rangements, casiers | March Ridge | ≈ 1,3 % / ≈ 0,7 % |
| Fiche de renvoi du dossier BRAISE | comptoirs des réserves de l'armée et des salles de contrôle | camps de l'armée entre Louisville et Valley Station (Knox Boundary Camp), près de Brandenburg, Echo Creek, Riverside et Rosewood (voir la carte) | ≈ 2,4 % |
| | étagères des surplus de l'armée | Louisville, Irvington, Muldraugh + 3 hors ville | ≈ 0,13 % |
| Copie d'un acte de 1789 | bureau du maire de **West Point** | West Point (une seule pièce) | ≈ 4,7 % |
| | bureau du shérif, étagères et tables des salons des vieilles maisons de Coalfield | Coalfield | ≈ 2,4 % / ≈ 1,2 % |
| Lettre d'un éditeur de Louisville | cartons de livres, souvenirs de famille, bureaux des chambres | partout | 0,16 % ou moins |
| Page du livre de comptes de la forge | comptoirs de la forge du vieux Coalfield | Coalfield | ≈ 7 % |
| | étagères de la forge d'aujourd'hui (une seule sur la carte) | hors ville, au sud-est de Riverside | ≈ 2,4 % |
| Étiquette de sac de chaux | armoires à outils des remises de ferme ; granges | campagne (110 fermes, 185 granges) | ≈ 1,2 % ; ≈ 0,2 à 0,65 % |
| Courtepointe de Présentation | commodes, tables de chevet et armoires des chambres des vieilles maisons de Coalfield | Coalfield (22 maisons) | ≈ 2,4 % |
| Sifflet du Creux | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (16 maisons) | ≈ 1,2 % |
| | vitrine d'antiquités des prêteurs sur gages | Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 0,6 % (première vitrine) |
| | granges : étagères métalliques, autres meubles | campagne (185 granges) | ≈ 0,1 % |
| Films de famille 1958-1966 (VHS) | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (16 maisons) | ≈ 1 % |
| | étagères des salons des parcs de mobile homes ; vitrine d'antiquités des prêteurs sur gages | parcs de mobile homes ; Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 0,3 % |
| Manuels I / II / III | étagère « agriculture » de chaque librairie (une par librairie) | 20 librairies, dont 11 à Louisville | ≈ 2,4 / 1,9 / 1,4 % |
| | étagère « nature » de chaque bibliothèque (une par bibliothèque) | 29 bibliothèques, dont 12 à Louisville | ≈ 2,4 / 1,9 / 1,4 % |
| | étagères des chambres des vieilles maisons de Coalfield | Coalfield (22 maisons) | ≈ 1,2 / 0,7 / 0,5 % |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 0,5 / 0,24 / 0,12 % |


Le feuillet du Registre, le Carnet du nid, les Manuels, le sifflet, la cassette et plusieurs papiers de la 0.8 se trouvent aussi, plus
rarement (environ 0,1 % ou moins), dans les placards, greniers, garages, cabanes, cartons de livres et de linge, et
dans la vitrine d'antiquités des prêteurs sur gages (≈ 0,2 à 0,6 %). L'option de partie *Objets de l'histoire dans le butin* multiplie ces chances (0 = jamais, 10 = fréquent).
La Lettre de Mémé n'est pas du butin. Les seules recettes du mod sont les trois onguents du Creux (plus haut).

</details>

Tous les lieux, la chance de chaque meuble et les coordonnées : [docs/ou-trouver.md](docs/ou-trouver.md).

## Multijoueur

> **Multijoueur : en test.** Essayé sur un seul ordinateur (un serveur local et deux jeux), pas encore par des joueurs
> sur des ordinateurs différents. Sauvegardez votre monde avant, et [signalez les bugs](#signaler-un-bug).

- **Pour les joueurs, rien ne change**, sauf le passager. Tout le monde voit les mêmes dragons au même endroit, les
  blessures des dragons restent, les incendies du souffle brûlent chez tout le monde. Chaque Dragonnier a son dragon,
  lié à son compte.
- **Le serveur décide** : les dragons sauvages, votre dragon (propriétaire, nom, nid, endurance, charges, besoins),
  l'XP, les vrais incendies, les zombies enflammés, le butin, la Lettre de Mémé et le sifflet, les cokes, les écailles
  et les onguents (objets retirés et donnés par lui), la radio du Creux (le jeu ne diffuse que depuis le serveur). L'ordinateur du Dragonnier pilote
  sans attendre ; le serveur vérifie la vitesse et l'altitude selon son niveau.
- **Serveur** : `Mods=DragonBloodline` dans `Zomboid/Server/<serveur>.ini` (et `WorkshopItems=` une fois le mod
  publié). Laissez `AntiCheatNoClip` désactivé (le défaut).
- **Un Dragonnier qui se déconnecte en vol** : avec un passager, le dragon se pose à la verticale (au-dessus d'un toit
  plat, au sol à côté ; au-dessus de l'eau, sur la rive la plus proche) et le passager descend sans dégâts ; sans
  passager, il rentre au nid. Un dragon appelé par un Dragonnier parti avant son arrivée rentre au nid.
- **Jamais laissé sur l'eau** : un personnage ne peut pas faire un pas sur l'eau ; posé là (descente d'un dragon posé
  sur un fleuve, retour dans la partie au-dessus de l'eau, même après une coupure en chemin), il est mené à la rive la
  plus proche, 10 cases toutes les 1,5 s. Au milieu d'un grand fleuve (l'Ohio fait près de 300 cases de large), sans
  rive en vue, il part vers le dernier endroit sec survolé, et vers une rive dès qu'il en voit une (0.10.17). Monter
  sur un dragon arrête la marche (0.10.18). Un dragon resté posé sur l'eau répond à l'appel de son Dragonnier depuis la
  rive.
- **Serveur figé ou ralenti, ou connexion d'un cavalier coupée un instant** (sauvegarde, chargement de la carte,
  machine trop chargée, Wi-Fi) : les cavaliers gardent leur siège, et la copie de leur dragon sur le serveur les
  rattrape en moins d'une seconde (0.10.21). Avant, chaque cavalier perdait son siège en plein vol au bout de 8 s de
  gel ; et à pleine vitesse, une seule image lente du serveur ou une coupure du réseau de 1,5 s pouvait laisser la
  copie du serveur bloquée en arrière, jusqu'à la perte du siège. Depuis la 0.10.23, elle suit aussi un cavalier qui
  descend juste après (épuisé, ou plus haut que son palier ne le permet) : elle pouvait rester jusqu'à 13 étages
  sous lui.
- **Les autres cavaliers bien assis** : après un gel du serveur, une image très lente de votre jeu, ou un joueur que
  le jeu retire du monde puis remet, un autre joueur monté (Dragonnier ou passager) était vu debout sur son dragon,
  et il « marchait » en l'air pendant le vol, avec des bruits de pas, jusqu'à sa descente. Il garde maintenant la pose
  du cavalier dans votre jeu, et se rassoit dès que son dragon s'arrête (0.10.22).
- **État (0.10.25)** : essayé sur serveur dédié depuis la 0.7.1, et aussi en partie hébergée depuis la 0.8.0 (détail
  ci-dessous). Les 0.10.5 à 0.10.25 ont été essayées avec le jeu 42.23.0 dans les trois modes.

<details><summary>Résultats des essais, version par version</summary>

Vérifié hors jeu par un banc d'essai, puis essayé le 2026-12-05 avec un serveur dédié local et deux jeux sur le même ordinateur : l'appel, le passager, le vol, le souffle, la griffe qui défend, la déconnexion en vol et la reconnexion marchent. Le premier message au serveur, perdu à la connexion, est corrigé en 0.7.2 (vérifié en jeu le jour même). La 0.8.0 a été essayée le même jour sur serveur dédié et en partie hébergée : les papiers tirés par le serveur arrivent chez le joueur avec la même famille, et le message du dragon remplacé s'affiche. Pas encore essayé à deux sur deux ordinateurs. La 0.9.0 a été essayée en jeu le 2026-12-06, en solo, sur serveur dédié et en partie hébergée : cokerie, mue, onguents, sifflet, saut avec Knox Parachute, reposoir et tertre marchent, et ce que le serveur crée ou retire arrive chez le joueur. L'onguent au saindoux montrait un usage de moins chez le joueur : corrigé dans la 0.9.0 avant sa sortie. La 0.10.0 a été essayée le 2026-12-06 de la même façon : la fréquence des familles, la ligne du bulletin d'urgence et la cassette arrivent chez les joueurs ; la radio d'un serveur parlait anglais ou mélangeait deux langues : corrigé avant la sortie. La 0.10.1 a été essayée le 2026-12-06 en solo, sur un serveur dédié réglé en espagnol et en partie hébergée : les onguents prennent les bons ingrédients des deux côtés, la ligne du bulletin n'est dite qu'une fois par passage, et Earl parle espagnol à un joueur dont le jeu est en français. Par défaut, le sifflet d'un survivant n'attire pas de sauvage en multijoueur (option *Le sifflet attire les sauvages*). La 0.10.5 a été essayée le 2026-12-18 avec le jeu 42.23.0, sur serveur dédié, en partie hébergée et en solo : le cavalier s'assoit de nouveau (la 42.23 avait changé l'appel du passage à travers les murs) ; monter et descendre ne retirent plus au personnage ce que le serveur avait noté (lettre, sifflet, autres mods) ; un dragon posé sous une ligne électrique reste posé et prend un passager ; un cavalier parti en plein vol revient au sol sans dégâts.

</details>

<details><summary>Pour l'administrateur du serveur</summary>

- Les options de partie sont sur la même page, « Lignée du dragon ».
- Activé, `AntiCheatNoClip` ramène en arrière un cavalier près des murs et des toits : laissez-le désactivé (le
  défaut).
- Conseillé : ajoutez `-DragonBloodline.ride` à `ClientCommandFilter`, sinon le journal `cmd` du serveur enregistre
  chaque message de vol (10 par seconde et par Dragonnier).
- La vitesse de vol est plafonnée à 15 cases/s, sous l'anti-triche de vitesse du jeu (20) ; le souffle suit les règles
  de feu du serveur (`NoFire`, `SafehouseAllowFire`).
- Avec `SafehouseAllowTrepass` désactivé, un cavalier qui se pose dans l'abri d'un autre joueur est mis à pied au bout
  de 3 s, et le jeu l'en fait sortir comme à pied (0.10.24). Le survol reste permis.
- Si *Utiliser le multiplicateur global* est décochée, réglez aussi *Multiplicateur d'XP : Dressage de dragon*.

</details>

Qui exécute quoi, lignes du journal, comment tester à plusieurs : [docs/multijoueur.md](docs/multijoueur.md).

## Compatibilité

- **Jeu** : Build 42.22 ou plus récent (vérifié en 42.22.2 et en 42.23.0).
- **Partie existante** : ajoutez-le quand vous voulez ; pour devenir Dragonnier, créez un nouveau personnage.
- **Après un plantage** du jeu ou du serveur : votre dragon revient avec votre personnage (nom, robe, lien, besoins), à
  son nid ; appelez-le (0.10.25 ; avant, un dragon tout neuf pouvait le remplacer).
- **Retirer le mod** : ⚠️ ne le retirez pas d'une partie où un personnage a le trait : le jeu ne sait
  plus relire ce personnage (vu en jeu, solo, 42.23.0). Faites d'abord une copie de la sauvegarde.
- **Fichiers du jeu** : aucun n'est remplacé. Le mod ajoute un métier, un trait, une compétence, 22 objets
  (papiers, Manuels, sifflet, écailles, onguents, cassette), 3 recettes, 59 objets techniques cachés (les images du
  dragon 3D), 6 sons et des conseils de chargement. Il enveloppe deux fonctions du jeu : l'affichage d'un papier lu
  (pour ses propres papiers) et le bulletin horaire de l'AEBS.
- **Knox Parachute** (même auteur) : sauter de son dragon en vol avec un parachute plié (option *Saut en parachute*).
- **Autres mods** : aucun conflit connu. Les mods qui veulent se servir du feu d'un dragon ont une petite API
  (`DragonBloodline.API`, [docs/developper.md](docs/developper.md)).

## Comment ça marche

Le dragon n'est pas un animal du jeu (ceux-là ne quittent jamais le sol) : c'est une fiche sauvegardée avec la
partie, que le serveur fait voler, dessinée comme un modèle 3D changé 12 fois par seconde. Le souffle se sert des feux
et des brûlures du jeu : tout le monde voit la même chose.

Le détail, avec le code du jeu vérifié pour chaque point : [docs/technique.md](docs/technique.md).

## Limites connues

| Problème | Ce qui se passe |
|---|---|
| Multijoueur en test | essayé sur un seul ordinateur, pas encore à deux sur deux ordinateurs ; vos retours sont bienvenus |
| Aucune animation du jeu à califourchon | le cavalier a la pose du conducteur de voiture |
| *Affichage des objets 3D* décochée | le dragon en 2D cache son cavalier en vol |
| Écran partagé | seul le premier joueur de chaque ordinateur est géré |
| ⚠️ Retirer le mod d'une partie avec le trait | voir [Compatibilité](#compatibilité) |
| Contrôle de vitesse du serveur | il laisse encore une marge (un tricheur pourrait voler à environ 20 cases/s) ; il sera resserré après un essai à deux |
| Poids du mod | environ 97 Mo : quatre formes de 59 images 3D détaillées chacune |

<details><summary>Pas encore vus en jeu</summary>

Une partie entière sans mode debug, le vol haut depuis la correction des cases noires, les Manuels II et III, une
ancienne sauvegarde, le multijoueur sur deux ordinateurs, les icônes définitives ; une écaille et une cassette ramassées
par un joueur (le jeu les tire bien : vu le 2026-12-06) ⏳. Vus le 2026-12-06 : les quatre nouvelles langues, le
Manuel I, la faim, tout le programme d'Earl, l'API utilisée par un autre mod.

</details>

Toutes les limites : [docs/technique.md](docs/technique.md#limites-connues) ; les essais :
[docs/essais.md](docs/essais.md).

## Langues

Anglais, français, espagnol (aussi pour le Mexique, le Chili et l'Argentine), portugais du Brésil, russe, chinois
simplifié. Les quatre dernières sont traduites par IA : corrections bienvenues. Une phrase qui manque reste en
anglais. En chinois, les papiers et les 30 noms de dragon restent en anglais : la fenêtre des imprimés du jeu n'a pas
de caractères chinois.

## Questions fréquentes

<details><summary>Six questions courantes : pas de dragon, pas de feu, pas de décollage, pas d'objets de l'histoire, dragon invisible, ligne du journal</summary>

**Je ne peux pas appeler de dragon.** Il faut le métier *Dragonnier* (un nouveau personnage) et être dehors. Si votre
dragon est déjà posé ou en route : « Un dragon est déjà là ».

**Mon dragon ne crache pas de feu.** Il faut le niveau 2 de Dressage de dragon, une charge (« feu 0/3 » : environ
1 min 15 par charge) et le délai de votre niveau ; un dragon affamé refuse aussi.

**Mon dragon ne décolle pas.** Son endurance est sous 30 % (laissez-le se reposer 2 minutes), ou il est affamé :
nourrissez-le.

**Je ne trouve jamais les objets de l'histoire.** Ils sont rares exprès : voir
[Où trouver les objets de l'histoire](#où-trouver-les-objets-de-lhistoire) et l'option *Objets de l'histoire dans le
butin*.

**Le dragon reste invisible, ou une icône flotte dans le ciel.** Vérifiez que *Affichage des objets 3D* est cochée,
puis regardez `~/Zomboid/console.txt` (cochez d'abord *Journal de test (console.txt)*).

**Le journal dit « mod "DragonBloodline" overrides media/registries.lua ».** Ce n'est pas un conflit : le jeu exécute
le fichier de chaque mod séparément.

</details>

## Signaler un bug

Ouvrez une [Issue sur GitHub](https://github.com/fb1cc8d3/DragonBloodline/issues) ou écrivez dans la discussion du Workshop, avec la version du jeu, la version du mod, la
liste de vos mods et les lignes de `~/Zomboid/console.txt` autour de l'erreur (cochez d'abord *Journal de test
(console.txt)*, ou lancez le jeu avec `-debug`). Essayez si possible avec ce mod seul.

## Sources, crédits et droits

Le dragon est un modèle d'un autre auteur, modifié pour ce mod :

> « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), sous licence Creative Commons
> Attribution (CC BY ; version actuelle CC BY 4.0 : https://creativecommons.org/licenses/by/4.0/deed.fr).
> Modifications : retravaillé dans Blender (cornes plus longues, crête de piques, ailes festonnées, queue en fer de
> lance, surface lissée), nouvelle texture peinte sur un nouveau dépliage UV, quatre robes et trois formes, normales
> lissées,
> re-posé (ailes basses au repos, mouvements de queue et de cou), selle ajoutée, chaque image des animations figée en
> modèle 3D immobile et en images 2D, icône, affiche et aperçu.

Tout le reste (code, textures, feu, sons, textes de l'histoire, la plupart des icônes) a été fait pour ce mod ;
quelques objets gardent une icône ou un modèle du jeu. Code du jeu vérifié,
documentation de la communauté, mods étudiés et outils : [docs/sources.md](docs/sources.md). Pour développer :
[docs/developper.md](docs/developper.md).

© 2026 fb1cc8d3. Tous droits réservés : merci de ne pas réenvoyer ce mod ni l'inclure dans un modpack sans
accord. Le modèle de bocdagla garde sa licence CC BY. Project Zomboid est un jeu de The Indie Stone ; ceci est un mod
de fan non officiel.
