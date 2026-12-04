# Dragon Bloodline — mod Project Zomboid (Build 42)

<img src="docs/images/affiche.png" width="320" alt="Un dragon rouge sellé, monté par un survivant, crache du feu au-dessus des toits au coucher du soleil">

Des dragons survolent le Kentucky. S'ils te croisent quand tu es dehors, ils peuvent piquer sur toi :
griffes ou feu. Choisis le métier **Dragonnier** à la création du personnage : les dragons t'épargnent, et tu as
**ton propre dragon**, avec un nom, que tu siffles, montes, fais voler et cracher du feu sur les zombies. Ce que
tu peux faire avec lui s'apprend : la compétence **Dressage de dragon** monte quand tu voles. Et quelques papiers
oubliés racontent l'histoire des **Familles du Creux**, qui gardaient ces dragons depuis deux siècles. Chaque dragon
a sa **robe** (0.4.2) et sa **forme** (0.4.3) : Rouille des collines, Noir de gouffre massif, Gris de rivière élancé ou
Pie calcaire au vieux bélier, chacune avec son avantage. Depuis la 0.5, **on s'occupe de son dragon** comme d'un
animal du jeu : il a faim (de viande), il peut être blessé ou nerveux, et votre **lien** grandit à force de le
caresser, de le nourrir et de voler ensemble ; sa **fiche** et ses **moodles** te disent comment il va.

Version **0.6.0** · jeu 42.22 et plus · solo et **multijoueur** (tous les joueurs voient les mêmes dragons ; un
joueur peut monter derrière un Dragonnier). Le solo a été testé en jeu jusqu'à la 0.5.3 (42.22.2, toujours avec le
mode debug). **La 0.6 n'est pas encore testée en jeu** ⏳, ni une partie sans mode debug, ni le multijoueur : elle
passe les bancs d'essai hors jeu (solo, multijoueur, histoire et les 8 dossiers de langue, 263 mutations sur 263
attrapées). Ce qui reste à essayer est dans [docs/essais_0.6.md](docs/essais_0.6.md).
Identifiants : Mod ID `DragonBloodline` · métier `dragonbloodline:dragonrider_job` · trait
`dragonbloodline:dragonrider` · compétence `DBL_DragonHandling` · Workshop ID : pas encore publié.
L'état des tests en jeu de chaque version est dans [CHANGELOG.md](CHANGELOG.md).

*Le dragon est le modèle « Low Poly Dragon Model 3D » de bocdagla, sous licence CC BY, modifié pour ce
mod : crédit complet dans [Sources et outils](#ressources-de-tiers-incluses).*

## Aperçu

| | Quoi | Ce que c'est |
|---|---|---|
| <img src="docs/images/icone_metier_dragonnier.png" width="64" alt="Icône du métier : tête de dragon grise de profil, gueule ouverte"> | **Dragonnier** (un métier, nouveau en 0.4) | métier à choisir à la création du personnage (coûte 8 points, comme Vétéran) : seul moyen d'avoir un dragon |
| <img src="docs/images/icone_trait_dragonnier.png" width="72" alt="Icône du trait : tête de dragon rouge en pixel art"> | **Présenté au Creux** (un trait) | donné par le métier Dragonnier : les dragons ne t'attaquent pas, et ton dragon te reconnaît (s'appelait « Lignée de dragonniers » avant la 0.4) |
| <img src="docs/images/icone_mod.png" width="64" alt="Icône du mod : petit dragon rouge en vol"> | **Le dragon** (une créature, pas un objet) | dragon rouge de 8 cases d'envergure, avec une selle ; sauvage, ou **le tien**, avec un nom |
| | **Dressage de dragon** (une compétence, nouveau en 0.4) | de 0 à 10, dans la fenêtre des compétences : chaque niveau débloque l'altitude, la vitesse, le souffle… |
| <img src="docs/images/icone_lettre_meme.png" width="64" alt="Icône : lettre pliée fermée par un cachet de cire à la flamme"> | **Lettre de Mémé** et 6 autres objets de l'histoire | des papiers à lire et trois livres, à trouver dans le comté : voir [L'histoire](#lhistoire--les-familles-du-creux) |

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

*Les animations (vol et repos : une image sur deux ; plané, décollage, attaque) et la selle de près, avec le maillage
complet de `make_dragon3d.py` ; depuis la 0.6, le mod livre un maillage allégé et moins d'images au repos et en
attaque (voir « Le dragon allégé » dans [Comment ça marche](#comment-ça-marche)).*

<img src="apercu_feu.png" width="480" alt="Textures du souffle de feu sur fond de nuit et de jour">

*Les textures du souffle de feu (planche de développement, pas l'effet en jeu), de nuit en haut et de
jour en bas. Toutes faites par le mod, sans ressource de tiers.*

*Images du dragon : « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon),
licence CC BY ; modifié pour ce mod. Icônes du métier et des objets de l'histoire : dessinées pixel par pixel
par les scripts du dépôt (`docs/outils/icones/`), choisies par le joueur sur une page de variantes (0.4).*
</details>

## Installer

1. Le mod n'est pas encore sur le Workshop : placer le dossier `mod/` du dépôt dans
   `~/Zomboid/Workshop/DragonBloodline` (copie ou lien symbolique).
2. Menu principal > Mods : cocher **Dragon Bloodline**. Pour une partie existante : Charger > choisir la
   partie > « Choisir les Mods ... ».
3. Dépendances : aucune. Ordre de chargement : aucun.
4. Le métier se choisit à la création du personnage : dans une partie existante, il faut un nouveau
   personnage pour devenir Dragonnier. Un personnage créé avant la 0.4 avec le trait le garde (voir
   [Devenir Dragonnier](#devenir-dragonnier-comment-lobtenir)). Les dragons sauvages, eux, arrivent tout de suite.

## Devenir Dragonnier (comment l'obtenir)

À la création du personnage, choisir le métier **Dragonnier** (icône : tête de dragon grise). Il coûte
**8 points**, comme Vétéran. Description en jeu : « Ta famille garde des dragons dans les gouffres du comté depuis
plus de deux siècles. Tu as été présenté au Creux à sept ans : tu connais le sifflet, la selle et le feu. Tu
commences avec une lettre de ta grand-mère. »

Ce que le métier donne :

| Quoi | Détail |
|---|---|
| Trait **Présenté au Creux** | « Tu as été présenté aux dragons du Creux quand tu avais sept ans. Tu connais le sifflet de ta famille : un dragon viendra, et il te portera. Les dragons ne t'attaquent pas. Les autres n'ont pas cette chance. » Il vient avec le métier : on ne peut ni l'enlever ni le prendre seul |
| **Dressage de dragon** +2 | tu commences au niveau 2 (voir [La compétence](#la-compétence--dressage-de-dragon-)) |
| **Élevage** +1 | la compétence du jeu |
| **Lettre de Mémé** | dans ton inventaire dès le départ ; elle cite le nom de ton dragon |
| **Ton dragon** | créé à son nid, avec un nom tiré au hasard (voir [Ton dragon](#ton-dragon)) |

**Changement de la 0.4** : jusqu'à la 0.3, le trait (« Lignée de dragonniers ») se prenait seul pour 4 points.
C'était trop bon marché pour ce qu'il donne : il est maintenant réservé au métier. Les **personnages créés
avant** gardent leur trait (même identifiant) et, à leur première partie en 0.4, reçoivent une fois le niveau 2 de
Dressage de dragon, la Lettre de Mémé (dans la minute de jeu qui suit) et leur propre dragon (celui de la famille
qu'ils montaient, s'il y en avait un).

Quatre secondes après la création d'un Dragonnier, un rappel s'affiche une fois : « Dragonnier : flèche gauche ou
clic droit pour siffler ton dragon ». Le métier ne s'obtient pas en cours de partie ; le trait peut être ajouté en
mode debug (*Stats du joueur* > *Ajouter un trait* ⏳ non essayé avec ce trait).

Sans le trait, impossible d'appeler ou de monter un dragon : « Seuls les Dragonniers, présentés au Creux, peuvent
monter un dragon ». En multijoueur, n'importe qui peut monter **derrière** un Dragonnier (à partir de son niveau 4).

## Ton dragon

Chaque Dragonnier a **un dragon à lui**, qui ne disparaît jamais (nouveau en 0.4).

- **Son nom** est tiré au hasard parmi 30 (Vieille-Rouille, Suie, Braise, Gnôle, Mabel, Boone…), dans la langue de
  chaque joueur (en chinois : en anglais, pour que la Lettre de Mémé, restée en anglais, puisse l'écrire). **Renommer** : clic droit près de ton dragon posé > « Renommer ton dragon », de 1 à 30
  caractères (sans « < » ni « > »). Réponse : « Ton dragon a un nouveau nom ».
- **Son nid** : quand il repart, il rentre à son nid, à 100 cases de l'endroit où tu as reçu ton dragon (un point
  invisible : rien n'est dessiné sur la carte), et il y reste jusqu'au prochain appel. Il s'y repose.
- **L'appel** : il vient de son nid, ou d'où il vole s'il est plus près, en partant de 100 cases au plus (une
  dizaine de secondes). Il se pose à ton étage, 2 à 5 cases devant toi, et attend 7 min 30 (2 heures de jeu) qu'on
  le monte, puis rentre au nid.
- **Toi seul** le montes : un autre Dragonnier voit « Ce n'est pas ton dragon ». Les **dragons sauvages ne se
  montent plus** : « Un dragon sauvage ne se laisse pas monter ».
- En multijoueur, il appartient à ton **compte** : si ton personnage meurt et que tu recrées un Dragonnier avec
  le même compte, tu retrouves le même dragon. En solo, il y a un dragon par partie.
- En selle, un petit texte au-dessus de ton personnage donne son nom, sa robe, son endurance et ses souffles :
  « Vieille-Rouille (Rouille des collines)  -  endurance 73 %  -  feu 2/3 » (en rouge orangé sous 25 % ou épuisé,
  avec « épuisé »). Depuis la 0.5, il dit aussi ce qui ne va pas : « a faim » ou « affamé », « blessé », « nerveux »
  (en rouge orangé seulement ce qui est grave), et une colonne de **moodles du dragon** s'ajoute à côté des tiens
  (voir [S'occuper de ton dragon](#soccuper-de-ton-dragon-05)).

<img src="docs/images/ou_ca_se_passe_appel.png" width="560" alt="Schéma vu de dessus : ton dragon arrive de son nid, à 100 cases au plus, et se pose devant le joueur, avec la distance pour monter">

### Sa robe et sa forme (0.4.2, 0.4.3)

Chaque dragon, **le tien comme les sauvages**, reçoit à sa création une **robe** tirée au hasard : ses couleurs, sa
**forme** (depuis la 0.4.3) et un petit avantage, parfois avec un défaut.

<img src="docs/images/formes_vol.png" width="860" alt="Les quatre dragons sellés en vol, à la même échelle, sur fond gris : de gauche à droite la Rouille des collines (forme habituelle), le Noir de gouffre massif aux cornes de buffle, le Gris de rivière élancé au long cou et aux longues ailes, la Pie calcaire vieux bélier aux cornes enroulées">

<img src="docs/images/formes_sol.png" width="860" alt="Les quatre dragons sellés posés, à la même échelle, sur fond gris : Rouille, Noir massif plus haut et plus épais, Gris élancé à la longue queue, Pie au bélier à collerette">

*De gauche à droite : Rouille des collines, Noir de gouffre (massif), Gris de rivière (élancé), Pie calcaire (vieux
bélier), à la même échelle, en vol plané et posés ; caméra et lumière des objets 3D du jeu, fond neutre.*

| Robe | Chance | Forme | Ce qu'elle change (réglages par défaut) |
|---|---|---|---|
| **Rouille des collines** | 40 % | la forme habituelle | l'endurance baisse **20 % moins vite** (consommation × 0,8 : 5 min de vol au niveau 0 deviennent 6 min 15) |
| **Noir de gouffre** | 30 % | **Massif des gouffres** : corps épais, cou court, cornes de buffle, 12 % plus grand (envergure 8,8 cases) | souffle : **portée + 15 %** (8 → 9,2 cases au sol, + 0,92 par étage) et **un zombie de plus** (7 au lieu de 6) ; endurance **10 % plus courte** (5 min → 4 min 30) |
| **Gris de rivière** | 25 % | **Élancé** : cou et queue de héron, ailes longues (envergure 9 cases) | **vitesse de vol + 15 %** (7 → 8,05 cases/s ; au niveau 8 en course : 12,6 → 14,5) ; endurance **10 % plus courte** |
| **Pie calcaire** | 5 % (rare) | **Vieux bélier** : cornes enroulées, collerette | **4 souffles d'avance** au lieu de 3 (une charge de plus que l'option « Souffles d'avance ») |

La forme suit le dragon partout : la selle est refaite sur chaque corps, le cavalier s'y assoit (selle posée à 0,957
étage sur le massif, 0,841 sur l'élancé, 0,779 sur le bélier, 0,800 sur la Rouille), le **passager** s'assoit sur le
dos, un peu plus bas que la selle, et le **souffle part de la gueule** : la portée se compte depuis là (l'élancé, au
long cou, crache 0,4 case plus loin posé, 0,64 en vol ; les autres, à quelques centièmes près, comme la Rouille). La
selle plus haute du massif lui donne aussi 0,13 case de portée de plus posé (la portée grandit avec la hauteur du
dragon).

- La robe s'affiche en selle à côté du nom (« Suie (Noir de gouffre)  -  endurance 73 %  -  feu 2/3 ») et dans le
  menu « Renommer ton dragon (Noir de gouffre) ». Elle ne change jamais.
- En multijoueur, le serveur la tire et l'envoie à tous : chacun voit la même robe et la même forme. Il vérifie
  aussi chaque avantage (vitesse permise, portée et zombies du souffle, charges, endurance) et tient la hauteur de
  selle de chaque forme (dragon posé, plafond, descente, passage des toits) ; un Gris reste sous le plafond de
  15 cases/s du multijoueur (au niveau 10 en course : 15 au lieu de 15,9).
- Option de partie **« Robes des dragons »** (cochée par défaut) ; décochée : tous les dragons ont la robe Rouille
  et la forme habituelle, **sans aucun effet de robe**, comme en 0.4.1.
- Partie d'avant la 0.4.2 : ton dragon et les dragons sauvages déjà là deviennent des Rouilles (ton dragon ne change
  pas de couleur).
- Sans l'option du jeu « Affichage des objets 3D » (images 2D de secours), chaque dragon a les images 2D de sa robe
  et de sa forme (0.4.3 ; en 0.4.2, tous étaient dessinés en Rouille).

### L'endurance

Ton dragon se fatigue en vol (nouveau en 0.4). Durées réelles, réglages par défaut :

| Ce qui se passe | Valeur |
|---|---|
| Vol de croisière | plein → vide en 5 min au niveau 0 de Dressage ; la consommation baisse de 4 % par niveau (niveau 2 : ≈ 5 min 25 ; niveau 10 : ≈ 9 min 15, avec le bonus du niveau 9) |
| Montée, ou vol avec la touche de course | consommation × 2 |
| Chaque souffle de feu | − 5 % |
| À 25 % | « Ton dragon fatigue : pose-toi bientôt » |
| À 0 % | « Ton dragon est épuisé : il descend se poser » : il descend tout seul jusqu'au sol, et ne remonte plus (sauf pour passer un toit) |
| Repos | posé (même avec toi en selle) ou au nid : vide → plein en 2 min |
| Redécoller | pas sous 30 % : « Ton dragon est trop fatigué pour décoller » ; épuisé, il attend d'être revenu à 30 % : « Ton dragon a repris son souffle » |

### Le souffle de feu, à charges

| Ce qui se passe | Valeur par défaut |
|---|---|
| Débloqué | au niveau 2 de Dressage (le niveau de départ du Dragonnier) ; avant : « Ton dragon ne crache pas encore de feu pour toi (Dressage de dragon 2) » |
| Souffles d'avance | 3 ; un de plus toutes les 20 minutes de jeu (≈ 1 min 15 réelle) ; à 0 : « Ton dragon n'a plus de feu : attends qu'il en refasse » |
| Délai entre deux souffles | 6 s (niveaux 2 à 4), 4 s (niveaux 5 à 7), 3 s (niveaux 8 à 10) |
| Zombies enflammés | les 6 plus proches dans le cône devant le dragon (± 32°, portée 8 cases + 0,8 par étage d'altitude) ; **jamais** un zombie dans un bâtiment ou sous un toit, un auvent ou un étage |
| Vrais incendies (bâtiments, arbres, murs, herbe) | à partir du niveau 5, si l'option « Le souffle brûle bâtiments et arbres » est cochée ; 4 au plus par souffle |
| Endurance | − 5 % par souffle |

## S'occuper de ton dragon (0.5)

<img src="docs/images/soins_fiche.png" width="600" alt="La fiche du dragon, fenêtre sombre du jeu : à gauche l'image du dragon noir massif ; à droite son nom, Suie, sa robe Noir de gouffre et sa forme Massif des gouffres, cinq barres (Lien Fidèle 62 en vert, Satiété A faim 38 % en orange, Santé En pleine forme 85 %, Calme Agité 55 %, Endurance Reposé 80 % en vert, avec de petits crans), trois cases de souffle dont deux pleines, le niveau de Dressage du cavalier et le caractère Ombrageux, et les boutons Renommer et Nourrir">

*La fiche de ton dragon (Info), lue par un cavalier de niveau 5. Image dessinée par les scripts du dépôt avec les
textes et les couleurs du mod, sur un fond neutre (`docs/outils/ui/`).*

Ton dragon a des **besoins**, comme les animaux du jeu : un **lien** avec toi, la **faim**, la **santé** et
l'**humeur**. C'est le serveur qui les tient (en solo, ton jeu) ; les dragons sauvages n'en ont pas. Tu les vois sur
sa **fiche**, et en vol dans une colonne de **moodles** du dragon, à côté des tiens.

### Ce qui monte, ce qui baisse

Valeurs par défaut (options de partie « Faim », « Blessures », « Lien », « Humeur ») :

| Besoin | Monte | Baisse | Ce que ça change |
|---|---|---|---|
| **Lien** (0-100 ; départ 30 ; dragon d'une partie d'avant la 0.5 : 60) | le nourrir : jusqu'à +3, au prorata de la faim retirée (+3 pour 0,1 de faim ou plus, un poulet entier ; +1,2 pour un steak ; presque rien pour un lardon) ; le caresser +2 (une fois par heure de jeu) ; +1 toutes les 2 minutes de vol ensemble ; +1 par souffle qui brûle des zombies | affamé −1 par heure de jeu (pas au nid) ; jamais vu depuis 3 jours de jeu −1 par jour ; blessé par **ses propres** flammes −2 (un feu de camp ou le Molotov d'un autre : il est blessé, mais ne t'en veut pas) | **< 20** : il ne vient qu'une fois sur deux au sifflet (« Ton dragon ne répond pas au sifflet ») ; **≥ 40** : endurance qui baisse 10 % moins vite ; **≥ 60** : il accepte un passager (avec le niveau 4) ; **≥ 80** : il arrive deux fois plus vite à l'appel et **te défend** : il griffe un zombie collé à toi toutes les 3 s, quand tu es en selle au sol, ou à pied à 2 cases au plus de lui posé |
| **Faim** (0 repu - 1) | +0,33 par jour de jeu ; +0,02 par minute de vol ; +0,01 par souffle ; **au nid, il chasse un peu seul** : sa faim n'y dépasse jamais 0,5 (revenu affamé, il redescend à 0,5) | le nourrir de viande | **> 0,5** : endurance au plus 75 % ; **> 0,8** (affamé) : il ne crache plus de feu, ne décolle plus, perd du lien et de la santé (pas au nid) |
| **Santé** (0-1) | repos (posé sans zombie autour, ou au nid) +0,1 par heure de jeu, × 1,5 s'il est repu | posé, **en temps réel** : −1/600 par seconde et par zombie collé à lui (5 zombies : de pleine santé à 0 en 2 minutes réelles) ; −0,02 par seconde sur un feu ; affamé −0,05 par heure de jeu | **< 0,5** (blessé) : vitesse et endurance −20 % ; **à 0** : il s'enfuit à son nid (s'il porte quelqu'un en l'air, il se pose d'abord) et ne vient plus pendant 12 heures de jeu, puis revient avec 0,3 de santé (option « Le dragon peut mourir », décochée par défaut ; cochée, il meurt à 0, et ton prochain appel en fait venir un nouveau) |
| **Humeur** (stress 0-100) | posé, **en temps réel** : +0,04 par seconde et par zombie à moins de 6 cases (10 zombies : nerveux, au-dessus de 60, en 2 min 30 réelles) ; chaque blessure (+2 pour 0,05 de santé perdue) ; faim > 0,5 +1 par heure de jeu ; toi absent depuis plus d'un jour +1 par heure | repos −5 par heure de jeu ; caresse −10 ; nourriture jusqu'à −5 (au prorata, comme le lien) | **> 60** : il vient deux fois moins vite ; **> 80** : « Ton dragon est trop nerveux pour être monté », pendant 10 minutes de jeu |

**Deux horloges.** Ce qui dure (faim, lien, absence, repos, la nervosité de 10 minutes) suit le **temps de jeu**,
une fois par minute de jeu : le temps passé au nid est rattrapé à ton retour, par heures, au calme (les zombies
présents à ce moment-là ne comptent pas pour les heures d'avant). Ce qui se passe sous tes yeux quand il est posé
(zombies collés, zombies autour, feux sous lui) suit le **temps réel**, deux fois par seconde : un combat dure le
même temps quelle que soit la durée des journées de ta partie.

**Quand tu n'es pas là (multijoueur).** Déconnecté, ton dragon est **figé** : pas de faim, pas de blessure, pas
d'absence ; s'il s'était enfui au nid, ses 12 heures attendent ton retour. Le temps d'un serveur resté vide ne compte
pas non plus. En solo, le temps ne passe que quand tu joues.

**Le caractère de sa robe** : Rouille des collines *calme* (son stress monte 30 % moins vite), Noir de gouffre
*ombrageux* (× 1,5, mais × 0,8 la nuit, de 21 h à 6 h), Gris de rivière *docile* (lien gagné × 1,5), Pie calcaire
*robuste* (santé regagnée × 2). Option « Robes » décochée : aucun caractère.

### Le menu

Clic droit près de ton dragon (à 12 cases au plus, posé ou en train d'arriver) > un sous-menu à son nom :

| Entrée | Ce qu'elle fait | Grisée si (raison dans l'info-bulle) |
|---|---|---|
| Info | ouvre la **fiche du dragon** | — |
| Caresser | une action d'environ 3 s : lien +2, humeur −10, +2 XP de Dressage ; une fois par heure de jeu | il vole (« Ton dragon doit être posé »), tu es à plus de 3 cases, déjà caressé (« reviens dans une heure ») |
| Nourrir > *les viandes de ton inventaire* | une action d'environ 3 s : le serveur retire la viande ; faim − sa valeur ; lien, humeur et XP au prorata (gain plein pour 0,1 de faim : lien +3, humeur −5, +2 XP) ; un repas toutes les 2,5 s au plus (« Laisse-le avaler ! ») | il vole, trop loin, pas de viande (crue ou cuite, pas pourrie), il n'a pas faim (moins de 5 %) |
| Renommer ton dragon (*robe*) | comme en 0.4 | il vole ; tu es à plus de 8 cases (« Approche-toi du dragon » : au-delà, le serveur refuserait le nom) |

**Le dragon d'un autre** (option « Nourrir le dragon d'un autre », multijoueur, décochée par défaut) : clic droit
près du dragon posé d'un autre dragonnier > *Dragon d'un autre (sa robe)* > **Info** (seulement sa robe et sa forme :
ses besoins ne vont qu'à son dragonnier) et **Nourrir**. Tu gagnes ton propre lien avec lui (en partant de 0), sans
XP de Dressage ; seul son dragonnier peut le caresser, le monter et le renommer.

**Quelles viandes** : tout objet du jeu de type viande (`FoodType` Meat, Beef, Poultry, Game, Venison, Sausage, Bacon :
steak, bœuf, porc, poulet, dinde, lapin, gibier, saucisses, bacon…), cru ou cuit, **pas pourri**, pas en boîte. Sa
valeur est celle du jeu (ce qu'elle nourrit un survivant, qui suit ce qu'il reste d'un morceau entamé), divisée par
10 : un steak −0,04, un morceau de bœuf (0,5 kg) −0,08, un poulet entier −0,16, une dinde entière −0,22. Il lui faut
donc environ 0,33 par jour (≈ 1,5 à 2,5 kg de viande), plus s'il vole beaucoup : l'option « Faim de ton dragon » règle
ce rythme (0 = jamais faim). Les grosses pièces rapportent donc plus de lien que les petites.

### La fiche du dragon

Clic droit > *son nom* > **Info** (aussi en selle). Comme la fiche des animaux du jeu, avec des barres (celles de la
fenêtre des clapiers) :

- **à gauche**, son image ; **à droite**, son nom souligné, sa robe et sa forme, puis cinq barres : **Lien**,
  **Satiété**, **Santé**, **Calme** (pas avec l'option « Humeur » décochée) et **Endurance**. Vert quand tout va bien,
  orange quand ça commence à poser problème (lien sous 40, faim, blessé, agité, endurance sous 50 %), rouge quand
  c'est grave (lien sous 20, affamé, santé sous 0,2, plus de 80 de stress ou trop nerveux, à bout de souffle) ;
- **Souffle** : une case orange par charge (grisées quand il ne peut pas cracher de feu) ; **Cavalier** : ton niveau
  de Dressage ; **État** en rouge s'il s'est enfui ou s'il est trop nerveux ;
- **ce que tu en sais dépend de ton niveau**, comme pour les animaux : sous le niveau 3, un mot (« Familier »,
  « A faim », « Blessé », « Agité ») et des barres par quarts ; à partir du niveau 3, les chiffres ; à partir du
  niveau 5, de petits crans aux paliers (lien 20, 40, 60, 80 ; faim 0,5 et 0,8…) et le **caractère** de sa robe ;
  les cases du souffle à partir du niveau 2 ;
- boutons **Renommer** et **Nourrir** (un petit menu de tes viandes), grisés avec la même raison que le menu ; la
  fenêtre se ferme quand tu t'éloignes à plus de 5 cases (35 en selle) ; à la manette, B la ferme (0.6 : la manette
  reprend la main sur le jeu). À pied, « Info » est grisé à plus de 5 cases de ton dragon (0.6).

### En vol : ses moodles et la ligne au-dessus de toi

<img src="docs/images/soins_moodles.png" width="760" alt="Les huit icônes des moodles du dragon en forme d'écaille : tête (souffle), aile essoufflée orange, viande sur fond rouge sombre (affamé), cœur brisé orange (blessé), œil jaune (nerveux), selle barrée rouge (trop nerveux), cœur vert (fidèle), nid rouge sombre (au nid). Dessous, la colonne en vol à taille réelle avec le nom Suie, la tête avec l'onglet 0/3 grisé, l'aile, la viande avec une flèche rouge et sa bulle d'aide « Affamé : Il ne crache plus de feu et refuse de décoller. Pose-toi et nourris-le. », et le cœur vert ; à droite, la ligne au-dessus du cavalier : Suie (Noir de gouffre), puis endurance 18 %, pas de feu, affamé en rouge orangé">

*Les moodles du dragon (style « Écailles ») et la ligne au-dessus du cavalier. Mêmes scripts, fond neutre.*

- **Une colonne de moodles du dragon**, à gauche de ceux de ton personnage, son nom au-dessus. Toujours en premier,
  **sa tête** (couleur de sa robe), avec un onglet « 2/3 » pour ses souffles (gris quand il ne peut pas cracher de
  feu). Puis, **seulement ce qui pose problème**, toujours dans le même ordre : endurance (essoufflé, très essoufflé,
  à bout de souffle), faim (a faim, affamé), blessure (trois degrés), nervosité (agité, trop nerveux), et son lien
  (fidèle ou inséparable en vert, méfiant en jaune). Les fonds suivent les couleurs des moodles du jeu, du jaune au
  rouge sombre. S'il s'est enfui au nid, un seul moodle : **Au nid**, avec les heures avant son retour.
- Un moodle qui **apparaît ou empire** tremble une seconde, a une flèche rouge 3 s et montre sa **bulle d'aide**
  4 s (pratique à la manette) ; à la souris, la bulle s'ouvre au survol. La colonne n'occupe que la place de ses
  icônes (0.5.1) : ailleurs, les clics vont au monde comme d'habitude. En 0.5.0, son cadre invisible couvrait tout
  l'écran et prenait les clics gauches (le jeu donne d'abord un clic à l'élément d'interface sous la souris :
  `UIManager.updateMouseButtons` → `onConsumeMouseButtonDown`).
- **Quand** : toujours en selle ; à pied, seulement si quelque chose est grave (rouge) ou s'il s'est enfui ; jamais
  pour un passager. Elle suit l'option du jeu « Taille des moodles » (32 à 128 px ; « selon la police » : 48 px en
  1x, 64 px en 2x).
- **La ligne au-dessus du cavalier** : « Suie (Noir de gouffre)  -  endurance 80 %  -  feu 2/3 », puis ce qui ne va
  pas (« a faim », « blessé », « nerveux »…) ; en **rouge orangé** seulement ce qui est grave : endurance basse ou
  épuisé, « pas de feu », affamé, blessé, très nerveux. Chaque morceau a sa couleur et une ombre, lisible sur la neige
  comme la nuit.

### Options

« Faim de ton dragon », « Blessures de ton dragon », « Lien avec ton dragon » (0 à 10, défaut 1), « Le dragon peut
mourir » (non), « Humeur de ton dragon » (oui), « Nourrir le dragon d'un autre » (non) : détail dans
[Options de partie](#options-de-partie-page--lignée-du-dragon-). La fiche et les moodles n'ont pas d'option : ils
suivent la « Taille des moodles » et la police du jeu.

### Comment ça marche (fiche, moodles, soins)

- **Une seule source** : `Dragon.sheetData(info, niveau)` (`DBL_Dragon.lua`) calcule tout ce que montrent la fiche
  (`bars`, `breath`), les moodles (`moodles`, dans l'ordre) et la ligne (`label`, morceaux et alertes), avec les seuils
  de `DBL_Needs.lua` ; l'interface ne calcule rien, et les bancs d'essai vérifient ces listes à chaque seuil.
- **La fiche** (`DBL_Care.lua`) est une `ISCollapsableWindowJoypad` qui reprend les mesures d'`ISAnimalUI` (avatar
  220 × 140, nom souligné, libellés alignés à droite) et les barres d'`ISHutchUI` (`drawProgressBar`, 200 px, vert,
  orange, rouge à 0,7).
- **Les moodles** (`DBL_Moodles.lua`) : les moodles du jeu sont dessinés en Java (`MoodlesUI`) et le Lua ne peut pas en
  ajouter ; le mod pose donc un élément d'interface sans fond sur l'écran de chaque joueur local, qui se place à
  gauche de la colonne du jeu (`UIManager.getMoodleUI`) et dessine chaque icône en trois couches comme le jeu : un fond
  blanc teinté par l'état, un cadre, un motif (`media/ui/DragonBloodline/Moodles/<32|48|64|96|128>/`).
- **Les états viennent du serveur** (multijoueur) : il envoie à ton jeu, avec les valeurs, ce qu'il a décidé (a faim,
  affamé, blessé, agité, peut voler, peut cracher du feu) ; ton jeu s'en sert pour la fiche, les moodles, la ligne, le
  décollage et le souffle (les valeurs arrondies au centième ne décident plus de rien).
- **Nourrir** : le serveur retrouve la viande par son numéro (un entier du jeu jusqu'à 2 147 483 647, vérifié comme
  tel), refuse une boîte de conserve par l'étiquette du jeu `ItemTag.HAS_METAL`, et applique les gains au prorata de la
  faim retirée.
- Le reste (temps, rattrapage, défense, fuite) est décrit dans [Comment ça marche](#comment-ça-marche).

### Limites

- **Pas encore testé en jeu** ⏳ : position de la colonne de moodles en écran partagé et avec beaucoup de moodles du
  jeu, taille avec « selon la police », couleurs réelles des fonds (approchées d'après le jeu), netteté des icônes,
  fiche à la manette, griffe en multijoueur (le journal le dira : lignes `claw:`).
- Un seul cavalier par ordinateur : en écran partagé, la colonne et la ligne ne sont là que pour le premier joueur
  en selle.
- La fiche d'un dragon qui n'est pas le tien ne montre que sa robe et sa forme.
- Le rythme de la faim (≈ 1,5 à 2,5 kg de viande par jour de jeu) est à juger en jeu : l'option « Faim » le règle.

### Sources

Code du jeu 42.22 lu pour cette partie : `ISAnimalUI` et `ISHutchUI` (fiche et barres), `ISCollapsableWindowJoypad`,
`ISAnimalContextMenu` (menu), `MoodlesUI` et `UIManager.getMoodleUI` (colonne des moodles), `ISUIElement.drawProgressBar`,
`InventoryItem.hasTag(ItemTag)` et `ItemTag.HAS_METAL`, `InventoryItemFactory.CreateItem` (numéros d'objets),
`IsoAnimal.updateStatsAway` (rattrapage). Icônes, fiche et images : dessinées par les scripts du dépôt
(`docs/outils/ui/`), aucune texture du jeu copiée ; police Noto Sans (licence OFL) pour les images du README
seulement, pas incluse. Détail dans [Sources et outils](#sources-et-outils).

## La compétence « Dressage de dragon »

Une vraie compétence du jeu (nouveau en 0.4), de 0 à 10, rangée dans la fenêtre des compétences sous
« 6. Activités agricoles », à côté de l'Élevage. Son info-bulle dit ce que débloque chaque niveau. Le Dragonnier
commence au **niveau 2**.

| Niveau | Débloque | Vitesse de vol (option « Vitesse de vol » à 1) |
|---|---|---|
| 0 | appeler et monter ton dragon ; voler jusqu'à 2 étages au-dessus du sol ; pas de course en vol | 4,9 cases/s (× 0,7) |
| 1 | 3 étages | 4,9 |
| 2 (départ) | le souffle de feu, un toutes les 6 s : il enflamme les zombies, sans allumer d'incendie | 4,9 |
| 3 | la course en vol | 5,95 (× 0,85) ; 10,7 en courant |
| 4 | 5 étages ; emmener un passager derrière toi (0.5 : si votre lien est d'au moins 60) | 5,95 ; 10,7 |
| 5 | le souffle allume de vrais incendies ; un souffle toutes les 4 s | 5,95 ; 10,7 |
| 6 | pleine vitesse | 7 (× 1) ; 12,6 |
| 7 | 7 étages | 7 ; 12,6 |
| 8 | un souffle toutes les 3 s | 7 ; 12,6 |
| 9 | ton dragon se fatigue 10 % moins vite | 7 ; 12,6 |
| 10 | vitesse × 1,1 | 7,7 ; 13,9 |

Les étages se comptent **au-dessus du sol** sous le dragon. Devant un bâtiment plus haut, le dragon monte quand même
tout seul au-dessus du toit. En multijoueur, la vitesse reste plafonnée à 15 cases/s (anti-triche du jeu). Avec
l'option de partie « Progression du dragonnier » décochée, tout est débloqué dès le départ, comme au niveau 10
(7 étages au-dessus du sol, vitesse × 1,1 avec la course, souffle toutes les 3 s, incendies, passager, endurance
qui baisse comme au niveau 10) ; l'endurance et les souffles d'avance s'appliquent toujours.

**Gagner de l'XP** (seulement le Dragonnier, jamais le passager) :

| Action | XP de base |
|---|---|
| 10 secondes de vol en selle (en l'air) | 1 |
| Un zombie enflammé par ton souffle | 1 (4 au plus par souffle) |
| Te poser en douceur (descendre toi-même au sol après au moins 15 s en l'air, sans être épuisé) | 3 |
| Appeler ton dragon (appel réussi) | 2 (une fois par heure de jeu au plus) |
| Caresser ton dragon (0.5) | 2 (une caresse par heure de jeu) |
| Nourrir **ton** dragon (0.5 ; rien pour le dragon d'un autre, 0.6) | jusqu'à 2 |

Le jeu multiplie ensuite comme pour ses compétences : × 1,33 pour le Dragonnier (bonus de départ de son métier),
Surdoué × 1,3, Lent d'esprit × 0,7, le Manuel du dragonnier en cours de lecture, le multiplicateur d'XP de la partie,
et l'option « XP du Dressage de dragon ». Un personnage d'avant la 0.4 (trait sans le métier) n'a pas de bonus de
départ : le jeu ne lui donnerait que 25 % de l'XP, le mod compense (× 4). En multijoueur, l'XP gagnée en plein
vol est gardée par le serveur et versée dès que tu es de nouveau « dans le monde » (au sol, ou près d'un
bâtiment) : tu la vois arriver en te posant.

XP pour atteindre chaque niveau (total) : 60, 150, 285, 480, 750, 1 110, 1 575, 2 160, 2 880, 3 750. Avec le vol
seul et les réglages par défaut, un Dragonnier passe du niveau 2 au niveau 10 en **environ 7 h 30 de vol** (calcul
d'après le code ⏳ à confirmer en jeu) ; enflammer des zombies et lire les Manuels va plus vite.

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
| Repos | à chaque passage, 25 % de chances qu'en arrivant à 40 cases de toi, il cherche où se poser au lieu de chasser : il se pose 2 à 6 min à 10-30 cases de toi (s'il ne trouve pas de place, il continue normalement). Posé, il attaque qui s'approche à moins de 6 cases (sauf un Dragonnier) |
| Repérage | sinon, s'il te voit **dehors** (pas dans un bâtiment ni un véhicule) à moins de 30 cases : 35 % de chances qu'il pique sur toi (un seul tirage par passage) |
| Piqué | rugissement et « Un dragon fond sur toi ! » ; il renonce si tu t'abrites, ou après 15 s |
| Coup | griffes (55 % : 1 ou 2 blessures, sans infection zombie, et tu tombes) ou feu (45 % : 1 à 3 brûlures) |

Un **Dragonnier** n'est jamais attaqué (option « Les dragonniers sont épargnés ») : le dragon le salue
d'un grognement. Depuis la 0.4, il ne peut plus monter un dragon sauvage : seulement le sien.

**Ton dragon**, appelé, vient de son nid (voir le schéma de [Ton dragon](#ton-dragon)). Il n'attaque personne.

Rien n'est attaché à un lieu de la carte pour les dragons : pas de coordonnées à consulter. Les objets de
l'histoire, eux, ont leurs lieux (section suivante).

## L'histoire : les Familles du Creux

Nouveau en 0.4. Depuis plus de deux siècles, quelques familles des collines du comté gardent des dragons dans
les gouffres calcaires, « le Creux ». À sept ans, chaque enfant est « présenté au Creux » : le dragon apprend son
odeur. En 1958, l'armée a ouvert un dossier, « BRAISE », puis l'a classé. En juillet 1993, les familles sont
mortes ou ont tourné, et leurs dragons sont sortis chasser.

L'histoire se lit dans des objets. Les quatre papiers s'ouvrent avec clic droit > **« Inspecter »**, dans la
fenêtre des imprimés du jeu (la feuille, ou le texte seul avec le bouton carnet), comme les prospectus et les
journaux. Les trois Manuels se lisent comme les livres de compétence du jeu (clic droit > « Lire »).

| | Objet | Comment l'avoir | Ce que c'est |
|---|---|---|---|
| <img src="docs/images/icone_lettre_meme.png" width="64" alt="Lettre pliée, cachet de cire rouille à la flamme"> | **Lettre de Mémé** (`DragonBloodline.DBL_MamawLetter`) | donnée au Dragonnier à sa création | la lettre de ta grand-mère, « pliée en quatre », qui dit comment siffler ton dragon ; elle le nomme |
| <img src="docs/images/icone_page_bible.png" width="64" alt="Page déchirée et roussie, flamme dans la marge"> | **Page de Bible de famille** (`DragonBloodline.DBL_BiblePage`) | butin : vieilles maisons, églises, mobile homes | la liste des enfants d'une famille « présentés au Creux », et ses dragons |
| <img src="docs/images/icone_carnet_nid.png" width="64" alt="Carnet de cuir noir marqué au fer d'une flamme"> | **Carnet du nid** (`DragonBloodline.DBL_NestNotebook`) | butin : remises de ferme, granges | le carnet de celui qui nourrissait « la bête du haut », jusqu'au 8 juillet 1993 |
| <img src="docs/images/icone_note_braise.png" width="64" alt="Note de l'armée au coin roussi, tampon rouge à la flamme"> | **Note du dossier BRAISE** (`DragonBloodline.DBL_EmberNote`) | butin : réserves de l'armée, bunker de March Ridge | une note de l'armée du 14 novembre 1958, tamponnée « CLASSÉ » |
| <img src="docs/images/icone_manuel_1.png" width="64" alt="Livre rouille, flamme sur le plat"> | **Manuel du dragonnier I - "Le sifflet et la selle"** (`DragonBloodline.DBL_RiderManual1`) | butin : librairies, bibliothèques, Coalfield | livre de Dressage de dragon, niveaux 3-4 (XP × 5 au plus) |
| <img src="docs/images/icone_manuel_2.png" width="64" alt="Livre noir, flamme sur le plat"> | **Manuel du dragonnier II - "Vents, toits et atterrissages"** (`DragonBloodline.DBL_RiderManual2`) | idem, plus rare | niveaux 5-6 (XP × 8 au plus) |
| <img src="docs/images/icone_manuel_3.png" width="64" alt="Livre gris-bleu, flamme sur le plat"> | **Manuel du dragonnier III - "Le feu qui cuit"** (`DragonBloodline.DBL_RiderManual3`) | idem, encore plus rare | niveaux 7-8 (XP × 12 au plus) |

Les Manuels marchent comme les livres du jeu : le bonus d'XP monte de 10 % de son maximum par dixième du livre lu,
et ne sert que pour les niveaux du volume. Un livre trop avancé : « Je ne comprends pas ... » (ou une phrase
voisine) ; un livre déjà dépassé : « Mmh, ce livre m'est inutile. » ou « Je sais déjà ceci ... ». Tous les textes
sont traduits dans les 6 langues du mod ; en chinois, les quatre papiers restent en anglais (voir [Langues](#langues)).

L'écran de chargement montre aussi quatre conseils du mod : « Un dragon sauvage ne te suit jamais sous un toit ni
dans une voiture. », « Les dragonniers sifflent deux notes, la deuxième plus basse. », « Le Manuel du dragonnier se
trouve parfois dans les librairies, les bibliothèques et les vieilles maisons de campagne. » et « En 1882, la
distillerie de Coalfield a « explosé ». Officiellement. »

<details><summary>Le texte de la Lettre de Mémé (dévoile un peu l'histoire)</summary>

> Mon petit,
>
> Si tu lis ça, c'est que le téléphone ne marche plus et que je ne suis pas rentrée de Muldraugh.
>
> Sors, loin des toits, et siffle comme je t'ai appris : deux notes, la deuxième plus basse. *(nom de ton dragon)*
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

Le nom est celui de ton dragon au moment où la lettre t'a été donnée (« Vieille-Rouille » si le jeu ne le connaît
pas). Les trois autres papiers sont à découvrir en jeu.
</details>

### Où trouver les objets de l'histoire

<img src="docs/images/ou_trouver_histoire.png" width="640" alt="Carte du comté : Coalfield au sud-ouest de Brandenburg, le bunker de March Ridge, sept réserves de l'armée et trois salles de contrôle">

*Les lieux rares (les librairies, bibliothèques, églises, fermes et maisons sont dans presque toutes les villes).*

Ces objets sont **rares**. La chance est celle d'un meuble, avec les réglages de partie par défaut (préréglage
Apocalypse : rareté × 0,6 pour les catégories « Mémentos », « Littérature diverse » et « Livres de compétences ») ;
chaque objet est tiré à part, 4 fois par meuble.

| Objet | Où chercher | Villes | Chance |
|---|---|---|---|
| Page de Bible de famille | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (lieu-dit sur la carte du jeu, au sud-est de Brandenburg ; 16 maisons) | ≈ 4,7 % par meuble |
| | vitrine d'antiquités des prêteurs sur gages | Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 2 % (première vitrine), moins pour les suivantes |
| | étagères métalliques des églises (un modèle d'étagère) | 36 églises, dans presque toutes les villes | ≈ 1,2 % par étagère |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 1,2 % par étagère |
| | placards, armoires, couloirs, greniers (souvenirs de famille) | partout | ≈ 0,01 à 0,1 % par meuble |
| Carnet du nid | armoires à outils des remises de ferme | campagne (110 fermes) | ≈ 2,4 % par armoire |
| | granges : étagères métalliques, caisses, autres meubles | campagne (185 granges) | ≈ 0,2 à 0,65 % par meuble |
| | cabanes de jardin, garages, placards (matériel de camping, affaires de chasse) | partout | 0,1 % ou moins |
| Note du dossier BRAISE | comptoirs des réserves de l'armée et des salles de contrôle | camps militaires du nord (entre Louisville et Valley Station), près de Brandenburg, d'Echo Creek, de Riverside et de Rosewood (voir la carte) | ≈ 2,4 % par comptoir |
| | bunker de la guerre froide de March Ridge (sous-sol) : rangements, casiers | March Ridge | ≈ 1,3 % (rangements), ≈ 0,7 % (casiers) par meuble |
| | étagères des surplus de l'armée | Louisville, Irvington, Muldraugh, et 3 hors ville | ≈ 0,13 % par étagère |
| Manuels I / II / III | étagère « agriculture » des librairies (une par librairie) | 20 librairies : Louisville (11), Rosewood (2), Brandenburg, Fallas Lake, Muldraugh, Riverside, Valley Station, West Point | ≈ 2,4 / 1,9 / 1,4 % par librairie |
| | étagère « nature » des bibliothèques (une par bibliothèque) | 29 bibliothèques : Louisville (12), Rosewood (4), Riverside (3), Ekron (2), Brandenburg, Irvington, March Ridge, Muldraugh, West Point… | ≈ 2,4 / 1,9 / 1,4 % par bibliothèque |
| | étagères des chambres des vieilles maisons de Coalfield | Coalfield (22 maisons) | ≈ 1,2 / 0,7 / 0,5 % par étagère |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 0,5 / 0,24 / 0,12 % par étagère |
| | cartons de livres (chambres, greniers, réserves) | partout | 0,1 % ou moins |

L'option de partie « Objets de l'histoire dans le butin » multiplie toutes ces chances (0 = jamais, 1 = normal,
10 = fréquent) ; elle ne change que les meubles que le jeu n'a pas encore remplis ⏳. La Lettre de Mémé n'est pas
du butin. Chaque liste de butin utilisée est vraiment tirée par des pièces de la carte du jeu 42.22.2
(`pz_where.py`). Sur la carte du jeu (touche M), Coalfield, March Ridge et les villes sont écrits ; les
coordonnées de la carte ci-dessus servent en mode debug (Téléporter) ou à un admin (`/teleportto x,y,z`) :
Coalfield ≈ 3454, 8208, 0 ; bunker de March Ridge ≈ 9958, 12626, −4.

Rien ne se fabrique : le mod n'a pas de recette.

## Dans le jeu

1. **Créer un Dragonnier** : métier *Dragonnier* à la création du personnage. Ta Lettre de Mémé est dans ton
   inventaire.
2. **Appeler** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Le personnage siffle (« Tu siffles :
   un dragon arrive ») ; ton dragon arrive de son nid et se pose devant toi.
3. **Monter** (ton dragon, à 4,5 cases au plus, au même étage) : flèche gauche, ou clic droit > *Monter sur le
   dragon*. Le personnage s'assoit sur la selle, les mains en avant comme sur des rênes.
4. **Voler** : les touches de déplacement dirigent le dragon (avancer = vers le haut de l'écran ; au sol,
   avancer fait décoller), flèche haut / flèche bas changent l'altitude, jusqu'à ce que permet ton niveau (2 à 7
   étages au-dessus du sol), la touche de course va plus vite à partir du niveau 3. Le dragon passe toujours
   **au-dessus des toits** : devant un bâtiment, il monte tout seul (et ralentit s'il est déjà dessus) ; on ne peut
   pas descendre dans un toit ni se poser dessus (sauf un toit plat). Surveille l'endurance dans le texte
   au-dessus de toi.
5. **Souffle de feu** (à partir du niveau 2) : flèche droite, ou clic droit > *Souffle de feu*. Les zombies devant
   le dragon prennent feu (6 au plus) ; le sol s'éclaire en orange ; de petites flammes restent quelques
   secondes au sol (en solo : un zombie qui y entre prend feu, dans la même limite de 6 par souffle). À partir du niveau 5, les **bâtiments, arbres, murs et herbes** touchés prennent vraiment feu
   (4 feux au plus par souffle) : ce sont des incendies du jeu, qui se propagent et détruisent (option de partie
   *Le souffle brûle bâtiments et arbres*, cochée par défaut). Chaque souffle use une charge (« feu 2/3 »).
6. **Se poser** : flèche bas jusqu'au sol. **Descendre** : flèche gauche, ou clic droit > *Descendre du
   dragon* (refusé en l'air : « Pose-toi d'abord (descends jusqu'au sol) »). Ton dragon attend encore
   7 min 30, puis rentre à son nid.
7. **Renommer** : à pied, près de ton dragon posé, clic droit > *son nom* > *Renommer ton dragon*.
8. **S'occuper de lui** (0.5) : à pied, à 3 cases au plus de ton dragon posé, clic droit > *son nom* > *Caresser*
   ou *Nourrir* > une viande de ton inventaire ; *Info* ouvre sa fiche ; en vol, ses moodles s'affichent à côté des
   tiens quand quelque chose ne va pas (voir [S'occuper de ton dragon](#soccuper-de-ton-dragon-05)).

Un personnage **sans le métier** voit passer les dragons sauvages, et doit courir se mettre à l'abri quand
l'un d'eux pique sur lui. En multijoueur, il peut aussi **monter derrière un Dragonnier** :

9. **Passager** (multijoueur) : quand un Dragonnier de niveau 4 ou plus, dont le lien avec son dragon est d'au moins
   60, est en selle et que son dragon est posé, n'importe quel autre joueur, à 4,5 cases au plus, monte derrière lui
   avec la flèche gauche ou clic droit >
   *Monter derrière le dragonnier*. Il s'assoit derrière la selle et suit le vol ; il ne pilote pas, ne crache pas
   de feu et ne gagne pas d'XP. Il descend quand le dragon est posé (flèche gauche, ou clic droit > *Descendre du
   dragon*) ; si le Dragonnier descend, le passager descend aussi.

| Menu clic droit (dans le monde) | Quand il apparaît | Grisé si |
|---|---|---|
| Appeler un dragon | Dragonnier, ton dragon n'est pas posé à moins de 6 cases | pas dehors (« Sors dehors pour appeler un dragon ») |
| Monter sur le dragon | un dragon posé à moins de 6 cases (le tien d'abord) | pas Dragonnier, pas ton dragon, dragon sauvage, en véhicule, à plus de 4,5 cases ou à un autre étage (raison dans l'info-bulle) |
| *Nom de ton dragon* > Info, Caresser, Nourrir, Renommer (0.5) | ton dragon à moins de 12 cases, pas au nid | voir [S'occuper de ton dragon](#soccuper-de-ton-dragon-05) |
| Descendre du dragon | monté | en l'air |
| Info (0.5) | monté | — |
| Souffle de feu | monté | — (avant le niveau 2, sans charge ou trop tôt : refusé avec un message) |
| Monter derrière le dragonnier | multijoueur, un dragon posé avec un Dragonnier en selle, à moins de 6 cases | en l'air, siège pris, à plus de 4,5 cases, Dragonnier sous le niveau 4 (« Ce dragonnier ne sait pas encore emmener un passager (Dressage de dragon 4) »), lien du dragon sous 60 (« Ce dragon n'accepte pas encore de passager (lien 60 avec son dragonnier) ») |
| Descendre du dragon (passager) | passager | en l'air |

### Touches (Options > Mods > Lignée du dragon)

| Action | Touche par défaut |
|---|---|
| Dragon : appeler / monter / descendre | flèche gauche |
| Dragon : prendre de l'altitude (au sol : décoller) | flèche haut |
| Dragon : perdre de l'altitude (jusqu'à se poser) | flèche bas |
| Dragon : souffle de feu | flèche droite |
| Diriger le dragon | les touches de déplacement du jeu |
| Voler plus vite (× 1,8, à partir du niveau 3) | la touche de course ou de sprint du jeu |

### Options de partie (page « Lignée du dragon »)

Le mod relit chaque option au moment où il s'en sert : une nouvelle valeur compte tout de suite (pour
« Heures entre deux passages », au départ suivant du dragon). Dans une partie existante en solo, ces options
ne se changent que par le mode debug ; une partie d'avant la 0.4 prend la valeur par défaut des nouvelles options.

| Option | Défaut | Plage | Effet |
|---|---|---|---|
| Nombre de dragons sauvages | 1 | 0 à 5 | dragons qui viennent survoler ta région ; 0 = aucun (les Dragonniers gardent leur dragon) |
| Heures entre deux passages | 4 | 0,25 à 72 | temps moyen, en heures de jeu, entre deux passages d'un même dragon sauvage |
| Chance d'attaque (%) | 35 | 0 à 100 | chance qu'un dragon qui te voit dehors pique sur toi ; 0 empêche aussi l'attaque d'un dragon posé |
| Blessures des dragons | 1 | 0 à 5 | multiplie les dégâts des griffes et du feu ; à 0, les griffes te font encore tomber |
| Les dragonniers sont épargnés | oui | — | les dragons n'attaquent jamais un Dragonnier |
| Vitesse de vol | 1 | 0,5 à 3 | multiplie la vitesse du dragon monté (1 = 7 cases/s à pleine vitesse, environ 12,6 avec la touche de course ; moins aux niveaux 0 à 5, voir la compétence) ; en multijoueur, 15 cases/s au plus (anti-triche du jeu) |
| Le souffle brûle bâtiments et arbres | oui | — | le souffle du dragon monté allume de vrais feux du jeu (toits et étages des bâtiments, arbres, murs, herbe ; 4 au plus par souffle), à partir du niveau 5 de Dressage ; ils se propagent selon l'option du jeu « Propagation du feu » ; les dragons sauvages n'en allument pas. Remplace « Le souffle met le feu au sol » (0.2.2 et avant) |
| Petites flammes au sol | oui | — | 1 à 3 petites flammes de 4 à 8 s qui ne s'étendent jamais (solo) ; un zombie qui y prend feu compte dans la limite « Zombies enflammés par souffle » (limite atteinte : elles s'éteignent) |
| **Progression du dragonnier** (0.4) | oui | — | la compétence débloque peu à peu altitude, vitesse, course, souffle, incendies et passager ; décochée : tout est débloqué dès le départ, comme au niveau 10 (l'endurance et les charges s'appliquent toujours) |
| **XP du Dressage de dragon** (0.4) | 1 | 0 à 10 | multiplie l'XP que donne le mod (vol, zombies, atterrissages, appels, caresses et repas de ton dragon) |
| **Multiplicateur d'XP : Dressage de dragon** (0.4) | 1 | 0 à 1000 | utilisé seulement si l'option du jeu « Utiliser le multiplicateur global » est décochée, comme les multiplicateurs par compétence du jeu |
| **Souffles d'avance** (0.4) | 3 | 1 à 10 | charges de souffle de ton dragon |
| **Minutes pour regagner un souffle** (0.4) | 20 | 1 à 600 | minutes de jeu pour une charge (20 ≈ 1 min 15 réelle avec la journée par défaut) |
| **Zombies enflammés par souffle** (0.4) | 6 | 0 à 50 | les plus proches devant le dragon, petites flammes au sol comprises ; 0 = le souffle n'enflamme aucun zombie |
| **Objets de l'histoire dans le butin** (0.4) | 1 | 0 à 10 | multiplie la chance de trouver les objets de l'histoire (0 = jamais) ; meubles pas encore remplis seulement ⏳ |
| **Robes des dragons** (0.4.2) | oui | — | chaque dragon (le tien comme les sauvages) reçoit à sa création une robe tirée au hasard, qui change ses couleurs, sa forme (0.4.3) et ses caractéristiques (voir [Sa robe et sa forme](#sa-robe-et-sa-forme-042-043)) ; décochée : tous Rouille, forme habituelle, sans aucun effet de robe (comme en 0.4.1) |
| **Faim de ton dragon** (0.5) | 1 | 0 à 10 | multiplie la vitesse à laquelle ton dragon a faim (le temps, le vol, le souffle) ; 0 = jamais faim. Au nid, il chasse un peu seul (sa faim n'y dépasse pas 0,5) ; en multijoueur, ses besoins ne bougent pas quand son dragonnier n'est pas connecté |
| **Blessures de ton dragon** (0.5) | 1 | 0 à 10 | multiplie ce qui le blesse (zombies collés à lui posé, en temps réel ; feux sous lui ; famine) ; 0 = invulnérable |
| **Lien avec ton dragon** (0.5) | 1 | 0 à 10 | multiplie la vitesse à laquelle le lien monte et baisse ; 0 = le lien ne bouge plus |
| **Le dragon peut mourir** (0.5) | non | — | cochée : à 0 de santé il meurt (ton prochain appel en fait venir un nouveau, lien 30) ; décochée : il s'enfuit à son nid pour 12 heures de jeu |
| **Humeur de ton dragon** (0.5) | oui | — | décochée : il reste toujours calme (jamais plus lent à l'appel, jamais trop nerveux pour être monté) |
| **Nourrir le dragon d'un autre** (0.5) | non | — | multijoueur ; cochée : clic droit sur le dragon posé d'un autre > *Dragon d'un autre* > *Nourrir* (ou *Info* : sa robe et sa forme) ; on gagne son propre lien avec lui ; seul son dragonnier peut le caresser, le monter et le renommer |

### Options du jeu

| Option | Défaut | Effet |
|---|---|---|
| Options > Affichage et performances > **Affichage des objets 3D** | oui | cochée : le dragon est en 3D ; décochée : images 2D (le dragon cache alors le cavalier en vol) |
| Options > Mods > Lignée du dragon > **Journal de test (console.txt)** (0.6) | non | cochée : le mod écrit ses lignes `[DragonBloodline]` dans `~/Zomboid/console.txt` même sans `-debug` (pour les essais et les rapports de bug). Décochée et sans debug : seulement ses erreurs. Un serveur n'a pas cette case : il n'écrit ses lignes qu'avec `-debug` |

## Comment ça marche

En une phrase : le dragon est un personnage invisible du mod, dessiné par le jeu à chaque image comme un
objet en 3D, et le joueur est maintenu assis sur sa selle pendant que ses touches dirigent le vol ; depuis la 0.4,
le serveur tient pour chaque Dragonnier son dragon, son endurance et ses charges, et la compétence du jeu
« Dressage de dragon » dit ce qu'il a le droit de faire.
Vérifications faites dans le code du jeu 42.22.2 (classes et fichiers dans [Sources et outils](#code-du-jeu-42222)).

**Le métier, le trait, la compétence (0.4)**

- **Le métier** : un identifiant déclaré dans `media/registries.lua` (`CharacterProfession.register`, comme le
  trait) et un bloc `character_profession_definition` calqué sur Vétéran (`Cost = -8`, `GrantedTraits`,
  `XPBoosts = DBL_DragonHandling=2;Husbandry=1`, même syntaxe que `character_professions.txt` du jeu). Le jeu ajoute
  lui-même le trait et les bonus à la description (`MainCreationMethods.lua`). L'icône (`IconPathName`) est un PNG
  libre de `media/textures/`, comme `profession_tailor.png` du jeu ⏳ affichage à vérifier en jeu.
- **Le trait** : un identifiant déclaré dans `media/registries.lua` (`CharacterTrait.register`, obligatoire
  depuis la 42.13) et un bloc `character_trait_definition` ; l'icône se donne avec `Texture =`. En 0.4,
  `IsProfessionTrait = true` et `Cost = 0` : le jeu le traite comme un trait « gratuit » (`CharacterTraitDefinition.isFree`),
  absent des deux listes de traits et impossible à retirer à l'écran de création (`CharacterCreationProfession.lua`,
  `populateTraitList`, `removeTrait`). Un personnage qui l'avait le garde : c'est le même identifiant.
- **La compétence** est un simple fichier `media/perks.txt` (`VERSION = 1`, un bloc `perk`). Le jeu le lit au
  démarrage, chez le joueur **et** sur le serveur, avant les scripts (`CustomPerks.init`, appelé par
  `GameWindow.initShared`, `Core.ResetLua` et `GameServer.doMinimumInit`) : le métier peut donc lui donner un bonus.
  Chaque palier est multiplié par 1,5 (`PerkFactory.AddPerk`). La fenêtre des compétences la range sous son parent
  (`ISCharacterInfo.lua`, `loadPerk`) et affiche `IGUI_perks_DBL_DragonHandling_Description<N>` pour chaque niveau
  (`ISSkillProgressBar.lua`). L'XP est sauvegardée avec le personnage, sous le nom de la compétence
  (`IsoGameCharacter$XP.savePerk` / `loadPerk`).
- **L'XP vient du serveur** : le mod appelle `addXp(joueur, compétence, n)` dans le code du serveur
  (`DBL_Server.lua`). Sur un serveur, c'est `GameServer.addXp` ; chez un joueur en multijoueur, `addXp` ne fait
  rien ; en solo, il donne l'XP sur place (`LuaManager$GlobalObject.addXp`). Le serveur renvoie toute l'XP au joueur
  une fois par seconde (`NetworkPlayerManager.update` → `NetworkPlayerAI.syncXp` → paquet `PlayerXp`) : une XP
  donnée par le jeu du joueur serait effacée. Piège : `addXp` ne fait rien si le personnage n'est pas « dans le
  monde » (`isExistInTheWorld`, testé en premier) ; sur le serveur, la copie d'un cavalier en plein air n'a pas de
  case (`IsoPlayer.updateRemotePlayer` : `removeFromSquare`, puis `ensureOnTile` aux étages zi et zi+1 seulement).
  Le mod garde donc l'XP gagnée hors du monde en réserve, par compte, dans les données de la partie, et la verse
  chaque seconde dès que c'est possible (`Skill.addXp`, `Skill.payBank`, `Server.payXp`). Multiplicateurs appliqués
  par le jeu : `IsoGameCharacter$XP.AddXP`
  (bonus de départ : 0 → × 0,25, 1 → × 1, 2 → × 1,33, sans bonus → × 0,25 ; Surdoué, Lent d'esprit, livre,
  multiplicateur de partie). Quand l'option du jeu « Utiliser le multiplicateur global » est décochée, le jeu lit
  `MultiplierConfig.<compétence>` sans vérifier qu'elle existe : sans l'option du mod
  `MultiplierConfig.DBL_DragonHandling`, chaque gain d'XP planterait (même parade que le mod Fletcher).
- **Les paliers** (`DBL_Skill.lua`, partagé) : le jeu du joueur les applique tout de suite (altitude, vitesse,
  course, souffle, incendies), et le serveur les revérifie avec le niveau qu'il connaît : il ramène une altitude
  ou une vitesse trop haute (`Server.limitRide`), refuse un souffle trop tôt ou un passager avant le niveau 4. Il
  ne croit ni le sol annoncé par le joueur (il le calcule lui-même, sauf là où il n'a pas la carte), ni une vitesse
  annoncée plus haute que celle du palier (elle sert à regarder les toits devant le dragon) ; épuisé, il fait
  lui-même descendre le dragon d'au moins 0,9 étage/s ; un souffle à plus de 60° du cap du dragon suit ce cap, et
  ses vrais feux doivent être dans le cône. Si `media/perks.txt` n'est pas chargé (`Perks.FromString` rend
  `Perks.MAX`), tout est débloqué, comme avec la progression décochée.
- **Personnages d'avant la 0.4** : au « bonjour » du joueur (aussi en solo), le serveur donne une fois le niveau 2
  (150 XP, sans multiplicateur) à un personnage qui a le trait sans bonus de départ (`Skill.grantStart`, marqué
  « donné » seulement quand le niveau est vraiment monté ; sinon il réessaie chaque seconde), et lui crée son dragon
  (`Server.ensureDragon`). En solo, il reprend le dragon de la famille sur lequel il est assis ou qu'il avait
  appelé ; en multijoueur, seulement celui que **son compte** montait à l'arrêt du serveur (`d.legacyRider`, noté
  au démarrage par `Server.startCleanup` ; ce dragon attend son cavalier au lieu de disparaître), jamais d'après le
  numéro en ligne, redonné à chaque connexion. Aucun dragon sauvage n'est effacé.

**Ton dragon, l'endurance, le souffle (0.4)**

- **Ton dragon** est un dragon comme les autres (une table Lua dans les données de la partie), avec en plus un
  propriétaire (`owner` : le nom du compte en multijoueur, jamais le numéro en ligne qui change à chaque connexion ;
  « sp » en solo), un nom (numéro d'un des 30 noms, traduit chez chaque joueur, ou le nom choisi), un nid, une
  endurance et des charges. Quand il repart, il ne disparaît plus : il se met à l'état « au loin » à la position
  de son nid et y reste (`DBL_Sim.lua`, `goAway`). L'appel le replace à 100 cases au plus du Dragonnier, dans la
  direction du nid. Le serveur n'envoie sa description (nom, endurance, charges) qu'à son propriétaire
  (message `dst`). Le nid peut être loin de tous : le passage à « au loin » est envoyé à tous les joueurs, et une
  copie dont le serveur ne donne plus de nouvelles depuis 5 s est oubliée (sinon elle resterait figée en l'air).
- **Renommer** : boîte de texte du jeu (`ISTextBox`, comme `ISAnimalUI.renameAnimal` pour les animaux, 30
  caractères) ; le serveur revérifie : propriétaire, dragon posé, 8 cases au plus, 1 à 30 caractères, sans
  caractère de contrôle ni « < > » (balises du texte du jeu).
- **Endurance et charges** sont décidées par le serveur à chaque tic (`Server.careStep`, `Server.mountedStep`) :
  il mesure la vitesse du dragon monté (montée au-dessus de 0,6 étage/s, ou vitesse au-dessus de celle du palier
  sans course × 1,15 = consommation double). Épuisé, le jeu du cavalier fait descendre le dragon ; le serveur ne
  le laisse plus monter et le fait descendre lui-même (0,9 étage/s au moins). Une charge retirée à l'avance chez le
  joueur lui est rendue après 2 s sans réponse du serveur, et le serveur redit le vrai nombre quand il ignore un
  souffle.
- **Les zombies du souffle** sont choisis par le serveur (`Dragon.breathZombies`) : les plus proches dans le cône,
  pas plus haut que le dragon, jamais à l'abri (case intérieure, bâtiment, pièce, ou quelque chose au-dessus :
  `isOutside`, `getBuilding`, `getRoom`, `DBL.occupiedTop`). Il envoie leurs numéros en ligne, et chaque joueur
  enflamme ceux que **son** jeu contrôle (`isRemoteZombie`) : un zombie enflammé par un autre jeu serait éteint au
  paquet suivant de son propriétaire. En solo, ils prennent feu sur place ; un zombie choisi par le serveur ne
  compte jamais dans la limite des petites flammes d'un souffle précédent (0.4.2 : avant, s'il se tenait sur l'une
  d'elles, il pouvait être éteint).

**Les robes (0.4.2)**

- **Même maillage, une autre texture** : le jeu prend la texture dans le script de modèle (`ModelScript`), pas dans
  l'objet ; le mod a donc un script `model` par image et par robe (192 blocs dans `DBL_Models3D.txt` depuis la 0.6 :
  `DBLF_fly_00` pour la Rouille, `DBLF_fly_00_N`, `_G`, `_P` pour les autres, même `mesh`, autre `texture`), et
  toujours un seul objet caché par image (48 depuis la 0.6). Chaque exemplaire reçoit le modèle de sa robe par
  `item:setWorldStaticModel(nom)` (appel du Lua du jeu, `ServerCommands.lua`) : `InventoryItem.getWorldStaticItem` lit
  d'abord `modData.worldStaticModel`. Le jeu ne charge chaque `.glb` qu'une fois pour toutes les textures
  (`AssetManager.load`) ; seules 3 textures s'ajoutent (1,6 Mo).
- **Préchargement de toutes les robes** : un modèle en cours de chargement n'est pas dessiné du tout ; sans
  préchargement, un dragon d'une robe pas encore vue serait invisible un instant. Le mod dessine donc au départ les
  modèles de toutes les robes (192 depuis la 0.6 : 48 images × 4 robes), même règle qu'avant (4 s au moins, chaque
  modèle 3 fois au moins).
- **Tirage** : `Robes.roll` (`DBL_Robes.lua`), avec `ZombRand(100)` : 0-39 Rouille, 40-69 Noir, 70-94 Gris, 95-99
  Pie ; fait par le serveur (ou le jeu en solo) dans `DBL.newDragon`, gardé dans le dragon (`robe` = R, N, G ou P),
  envoyé à tous dans l'état des dragons (champ `ro` de `st`, des messages relayés du cavalier `rs`, et de la
  description `dst` pour le propriétaire). Un dragon sans robe (sauvegarde d'avant) reçoit « R » au premier tic du
  serveur (`Robes.ensure`).
- **Les caractéristiques** sont lues dans la table `Robes.LIST` aux mêmes endroits chez le joueur et sur le serveur :
  consommation d'endurance (`Dragon.drain`), vitesse du dragon monté (`DBL_Ride.lua` ; serveur : `Server.maxSpeed`,
  qui borne aussi les messages forgés), portée du souffle (`Dragon.breathReach` ; le serveur garde au plus la portée
  de la robe + 1 case), zombies par souffle (`Dragon.breathMaxZombies`), charges (`Dragon.chargesMax`). Option
  décochée : `Robes.of` répond « R » et `Robes.stats` une table sans effet (`Robes.NEUTRAL`).

**Les formes (0.4.3)**

- **Une forme = un autre jeu de maillages** (48 depuis la 0.6, 75 en 0.4.3), tirés du même modèle de bocdagla : os mis
  à l'échelle (épaisseur, longueur) dans leur propre repère, au repos et dans chaque clé d'animation (le squelette
  s'allonge, les animations restent les mêmes rotations, mêmes poids, aucun trou), cornes recoupées puis courbées,
  crête, échelle générale (massif × 1,12), **selle refaite** sur la peau du corps déformé par la même fonction que la
  selle actuelle, avec les mêmes UV : les textures des robes s'appliquent telles quelles. La forme actuelle, passée
  par le même chemin sans déformation, redonne les 59 `.glb` complets de `make_dragon3d.py` octet pour octet et leurs
  points (`docs/outils/formes_dragon.py verifier`, juste après `make_dragon3d.py`, avant l'allègement de la 0.6).
- **Dans le mod** : `models_X/DragonBloodline/<forme>/DBLF_<anim>_<NN>.glb` (mêmes noms d'images, un sous-dossier par
  forme, comme les vêtements du jeu), un script de modèle par image (`DBL_Models3D_<forme>.txt` : `DBLF_fly_00_Nmassif`,
  `_Gelance`, `_Pbelier`, maillage de la forme, texture de la robe), la table de la forme
  (`DBL_ModelData_<forme>.lua` : `DragonBloodline.SHAPES_DATA.<forme>`, même contrat que `MODEL`, avec un point
  `passenger` par image) et ses images 2D (`DBL_SpriteData_<forme>.lua`, `textures/DragonBloodline/<forme>/`).
  **Aucun nouvel objet** : les objets cachés (un par image) servent toujours, le modèle est choisi par exemplaire
  (`setWorldStaticModel`, comme pour les robes).
- **Tout passe par la forme du dragon** (`Robes.SHAPES`, `Robes.shapeOf`) : dessin 3D (`DBL_Render.lua` : modèle,
  points de l'image affichée, rotation, envergure de l'ombre), images 2D (dossier de la forme), animations
  (`DBL_World.lua`, un cache par forme), selle du cavalier (`Render.saddleWorld`), siège du passager (point
  `passenger` de l'image, `Render.passengerWorld` ; la forme actuelle garde l'ancien siège : la selle reculée de 0,6
  case), hauteur de selle (`Robes.saddleLevels`) chez le joueur **et sur le serveur** (dragon posé, plafond
  d'altitude, descente, passage des toits, `Server.limitRide`, `DBL_Sim.lua`).
- **Souffle depuis la gueule** : `Robes.mouthShift` = gueule moyenne de la forme moins celle de la forme actuelle
  (images de repos posé, de vol sinon) ; le cône des zombies et des vrais feux part de là, chez le joueur
  (`Ride.breathe`, `Ride.burnTargets`) et sur le serveur quand le message n'a pas d'origine vraisemblable.
- **Préchargement** : les maillages d'une forme ne sont pas partagés avec la forme actuelle ; le mod précharge les
  modèles que le dessin demandera (192 depuis la 0.6 : 48 images × 4 robes, chacune dans sa forme), même règle
  qu'avant.
- **Option décochée** : toutes les robes reviennent à « R », donc à la forme actuelle. Une forme dont les fichiers
  manquent est remplacée par la forme actuelle (`Robes.shapeOfRobe`).

**Le dragon allégé (0.6)** (version « D », choisie par le joueur sur une page de comparaison)

- **Maillage simplifié dans Blender** (`docs/outils/leger/blender_decimer.py`, Blender 5.3 lancé sans fenêtre) :
  - dragon : « Decimate Collapse » à 50 %, avec la symétrie gauche/droite ; cornes, griffes, yeux, gueule, queue et
    peau sous la selle presque gardées ;
  - selle : « Decimate Planar » à 15°, qui fond les faces presque à plat sans déplacer un seul sommet ;
  - normales reprises du maillage complet ;
  - Rouille : 3 292 → 1 958 triangles (4 478 → 3 267 sommets) ; autres formes : 3 682 → 2 350 à 2 466 triangles ;
    toutes les images d'une forme gardent la même topologie, les mêmes UV et la même texture.
- **Moins d'images au repos et en attaque** : repos 16 → 8 images (1,6 par seconde au lieu de 3,2), attaque 11 → 8
  (7,6 au lieu de 10,9), mêmes instants des mêmes animations, mêmes durées. Le vol garde ses 20 images ; le plané et
  le décollage ne changent pas.
- **Résultat** : 48 images par forme, 192 modèles préchargés au lieu de 236, 24,9 Mo de `.glb` au lieu de 41,5. Le
  mod passe de 53,0 Mo (0.6 sans cet allègement) à 36,4 Mo (64,0 Mo en 0.5.3). C'est aussi ce que le jeu garde en
  mémoire : 32 octets par sommet plus les indices (`ImportedStaticMesh.processAiScene`).
- **Fabrication** : `docs/outils/leger/versions_legeres.py` refait la version D à partir de `make_dragon3d.py` et de
  `formes_dragon.py` (sans les modifier) et des maillages allégés gardés dans `docs/outils/leger/blender/` (`.blend`
  et `_sortie.json` : Blender n'est relancé que si on les retire). Seuls changent les `.glb`, `DBL_Models3D*.txt`,
  `DBL_Frames.txt` et `DBL_ModelData*.lua` ; les images 2D de secours et les textures restent les mêmes. Le Lua n'a
  pas changé : la liste de préchargement suit `M.anims`.

**Les besoins de ton dragon (0.5)**

- **Où** : toutes les règles et valeurs sont dans `DBL_Needs.lua` (partagé) ; le serveur (en solo, ton jeu) les
  applique de deux façons :
  - `Server.needsMinute`, une fois par minute de jeu (faim, lien, absence, repos, nervosité) : il rattrape le temps
    écoulé depuis `d.needsAt` par tranches d'une heure de jeu au plus, comme le jeu rattrape le temps de ses animaux
    loin du joueur (`IsoAnimal.updateStatsAway`, recherche 08). Les heures rattrapées prennent un contexte neutre
    (au calme, sans les zombies de maintenant) ; la dernière minute, celle du moment (un tic ordinaire, une ou deux
    minutes si le serveur a pris du retard, est tout entier « du moment ») ; `seenAt` est écrit après la boucle ;
  - `Server.needsTick`, toutes les 0,5 s, **en temps réel**, ce qui arrive à un dragon posé : zombies collés
    (`ZOMBIE_HIT_S` = 1/600 de santé par seconde et par zombie), zombies à moins de 6 cases (`STRESS_ZOMBIE_S` = 0,04
    de stress par seconde et par zombie), feu sous lui (`IsoGridSquare:has(IsoFlagType.burning)`, comme
    `FireFighting.lua`), défense, fuite.
- **Pourquoi ces chiffres** (relecture 0.5, point 6) : 10 zombies × 0,04 = 0,4 par seconde, donc 60 (nerveux) en
  150 s, 2 min 30 réelles (Rouille × 0,7 : 3 min 34 ; Noir × 1,5 : 1 min 40) ; 5 zombies collés × 1/600 = 1/120 par
  seconde, donc de 1 à 0 en 120 s ; chaque blessure ajoute du stress (`STRESS_PER_HURT` = 40 : +2 pour 0,05), et les
  zombies collés comptent aussi parmi ceux d'autour : avec 5 collés, nerveux en 1 min 50 environ. Le temps réel ne
  dépend pas de la durée des journées (une minute de jeu dure 2,5 s réelles avec la journée d'une heure, 3,75 s avec
  celle par défaut) ; la faim et le rattrapage restent en temps de jeu. « Trop nerveux » dure 10 minutes de jeu.
- **Propriétaire déconnecté** (multijoueur, point 5) : `frozen(d)` ; `Needs.freezeFor` avance `needsAt`, `seenAt`,
  `fledUntil` et `nervousUntil` du temps passé, donc rien ne bouge. À son retour (nouvel objet joueur sur le serveur,
  ou son `hello`), le temps où aucun tic n'a tourné (serveur resté vide sans pause) est figé lui aussi, même si la
  minute du serveur passe avant le `hello`. Au nid (`ctx.atNest`), la faim est plafonnée à 0,5 et il n'y a pas de
  famine.
- **Lien par compte** : `d.bond[nom du compte]`, jamais le numéro en ligne (le jeu range la confiance de ses animaux
  par numéro en ligne, qui change à chaque connexion : piège évité, recherche 08 § 4).
- **Effets** : là où le mod décide déjà, chez le joueur et revérifiés par le serveur (`Dragon.drain`, `Dragon.rest`,
  `Dragon.takeOffBlock` dans `Ride.update` et `Server.limitRide`, `Needs.canBreathe` dans `Ride.breathe` et `H.breath`,
  `Server.maxSpeed`, `Sim.canMount`, `Sim.passengerAllowed`, `Sim.callSpeed`, `H.call`).
- **Caresser, nourrir** : comme le menu des animaux du jeu (`ISAnimalContextMenu` : un sous-menu au nom de l'animal,
  `option.notAvailable` et une info-bulle pour la raison). Les actions sont des actions chronométrées de 150 (comme
  `ISFeedAnimalFromHand`, environ 3 s) **sans `complete`** : le jeu ne les rejoue pas sur le serveur (comme
  `ISPlantInfoAction`) ; à la fin, elles envoient `pet` ou `feed`. Le serveur retrouve la viande par son numéro
  (`getItemWithIDRecursiv`), la vérifie (`FoodType`, `isRotten`, `hasTag(ItemTag.HAS_METAL)`, `getHungerChange`) et la
  retire comme le font les commandes du jeu (`Remove`, puis `sendRemoveItemFromContainer`, `ClientCommands.lua`).
  Le numéro d'objet passe par `Net.itemId` (un entier de 32 bits : le jeu les tire entre 1 233 423 et 2 147 483 645,
  `InventoryItemFactory.CreateItem`, bien au-delà du plafond de `Net.num`) ; `hasTag` ne prend qu'un `ItemTag` en 42.22
  (une chaîne ferait une erreur). Lien, humeur et XP sont au prorata de la faim retirée (`FEED_FULL` = 0,1 : gain
  plein) et un joueur ne nourrit qu'une fois toutes les 2,5 s (`FEED_EVERY_MS`).
- **Défense** (lien 80) : le serveur choisit le zombie collé au cavalier en selle au sol, ou à son propriétaire à pied
  à 2 cases au plus de lui posé, au même étage (`DEFEND_OWNER_DIST`) ; le jeu qui le contrôle le tue (`Kill`), comme
  pour les zombies du souffle (un zombie tué par un autre jeu reviendrait au paquet suivant de son propriétaire).
  Journal : `claw: dragon #… asks the player who controls zombie … to kill it` (serveur), puis chez les joueurs
  `claw: zombie … killed here` ou `… is controlled by another player` (point 15, à vérifier en jeu).
- **Feu sous lui** : tout feu le blesse ; le lien ne baisse que si ce dragon a soufflé dans la minute (`r.breathMs`).
- **Fuite** : en l'air avec un cavalier ou un passager, il ne s'enfuit pas (il les lâcherait) : il se pose d'abord,
  puis le serveur libère le passager au sol (`canFleeNow`).
- **Partie d'avant la 0.5** : un dragon déjà connu commence au lien 60, pour qu'un cavalier de niveau 4 garde son
  passager ; un dragon neuf commence à 30.
- **Fiche, moodles et ligne au-dessus du cavalier** : une seule fonction, `Dragon.sheetData(info, niveau)`, donne
  tout ce qu'ils montrent (`bars`, `breath`, `moodles`, `label`) ; voir [S'occuper de ton dragon](#comment-ça-marche-fiche-moodles-soins).
  En multijoueur, la description reçue porte les états décidés par le serveur (`srv` : a faim, affamé, blessé, agité,
  peut voler, peut cracher du feu) : `Needs.isHungry`, `isStarving`, `isHurt`, `isRestless`, `canBreathe` et
  `Dragon.takeOffBlock` les prennent d'abord (point 7 : une faim de 0,802 arrive arrondie à « 0,80 »).

**L'histoire (0.4)**

- **Les papiers à lire** sont des objets de type littérature dont la fonction `OnCreate` (une fonction Lua du mod,
  appelée par le jeu à la création de l'objet, `InventoryItem.initialiseItem`) pose la donnée `printMedia`
  qu'utilisent les prospectus et journaux du jeu (`RecipeCodeHelper.setPrintMediaInfo`). Le jeu ajoute alors le
  menu « Inspecter » (`ISInventoryPaneContextMenu.doPrintMediaMenu`) et ouvre sa fenêtre des imprimés à la fin de
  la lecture (`ISReadABook:perform` → `displayPrintMedia` → `PZAPI/ui/organisms/PrintMedia.lua`). Textes :
  `Print_Media.json` (titre, mise en page) et `Print_Text.json` (texte). Pour ses seuls imprimés, le mod enveloppe
  `ISReadABook.displayPrintMedia` le temps de remplir deux repères (`{dragon}`, `{texte}`), puis rend la main au
  jeu ; les imprimés du jeu passent tels quels.
- **La Lettre de Mémé** est donnée comme le kit de départ du jeu (`media/lua/shared/Items/SpawnItems.lua`,
  `OnNewGame`) : sur le serveur (ou en solo), à la création du personnage, s'il a le métier ou le trait. Le nom du
  dragon est noté sur la lettre (nom choisi, ou clé du nom tiré au hasard, traduite par le jeu du lecteur). Une
  seule fois par personnage (marque sur le personnage et liste dans les données de la partie du serveur). Un
  Dragonnier d'avant la 0.4 la reçoit dans la minute de jeu qui suit sa connexion (`EveryOneMinute`) ; en
  multijoueur, le serveur l'envoie alors à son jeu (`sendAddItemToContainer`, comme `server/ClientCommands.lua`
  du jeu).
- **Le butin** : 27 entrées ajoutées à 16 listes de `ProceduralDistributions` (`OnPreDistributionMerge`), refaites
  quand l'option « Objets de l'histoire dans le butin » de la sauvegarde est connue (`OnInitGlobalModData`, puis
  `ItemPickerJava.Parse`), même méthode que le Retro Ray Gun du même auteur. Seul le serveur (ou le solo) tire le
  butin. Chance par meuble : `ItemPickerJava` (`doRollItemInternal`, `getActualSpawnChance`), calculée par
  `loot_chance.py`.
- **Les Manuels** sont des livres de compétence du jeu : `SkillTrained = DBL_DragonHandling`,
  `LvlSkillTrained` 3, 5, 7 et `NumLevelsTrained = 2`, pages et poids des livres d'Élevage du jeu (`BookHusbandry2`
  à 4). La lecture cherche `SkillBook[compétence]` (`ISReadABook.lua`) : le mod y ajoute la sienne, avec les
  multiplicateurs de l'Élevage (3, 5, 8, 12, 16 ; `XPSystem_SkillBook.lua`). Le jeu refuse un livre dont le dernier
  niveau est sous ton niveau + 1 (`Literature.getMaxLevelTrained` = premier niveau + nombre de niveaux − 1). Si la
  compétence manque, les livres prennent l'Élevage pour ne jamais planter le menu du jeu.
- **Les conseils de chargement** : le jeu prend toutes les clés `UI_quick_tip…` de `UI.json`, aussi celles des
  mods (`GameLoadingState.loadQuickTipList`, recherche 11) ⏳ vu en jeu.
- **Le texte au-dessus du cavalier** est écrit chez lui seul, à chaque image (`OnPreUIDraw`,
  `getTextManager():DrawStringCentre`).

**Le dragon, le vol, le feu (0.1 à 0.3)**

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
- **Collisions (0.6)** : le mod demande le passage à travers les murs (`setNoClip(true, true)`), mais le jeu n'en
  tient compte qu'en mode debug ou en multijoueur (`PlayerCheats.isCheatAllowed` = `Core.debug || client ||
  server`). Le vol marche quand même sans : le jeu met à jour les personnages (`OnPlayerUpdate`), règle les
  collisions (`IsoMovingObject.postupdate` ramène le personnage à sa dernière position, que le mod a déjà posée sur
  la selle), puis lance `OnTick`, où le mod replace encore le cavalier. Seuls des effets de bord restaient, en solo
  sans debug : un saut de clôture (`checkVaultOver`) ou un choc contre un mur (`checkHitWall`) si le personnage était
  monté en courant. Depuis la 0.6, le mod coupe les collisions du cavalier à chaque remise en selle
  (`setCollidable(false)`, lu seulement par `postupdate` ; le jeu le remet à vrai quand les déplacements ne sont plus
  ignorés) et les rend à la descente. ⏳ à voir en jeu sans `-debug` ([docs/essais_0.6.md](docs/essais_0.6.md)).
- **Le cavalier** : il est assis (`reportEvent("EventSitOnGround")`) ; trois nœuds d'animation du mod
  (`media/AnimSets/player/sitonground*/DBL_Ride*.xml`), activés par la variable `DBL_Riding` et plus
  prioritaires que ceux du jeu, jouent la pose du conducteur de voiture `Bob_IdleDriving` : aucune animation
  du jeu n'est à califourchon. Il est tourné comme le dragon (`setTargetAndCurrentDirection`). Le jeu fait
  relever un personnage assis dès qu'il appuie sur une touche de déplacement (`PlayerSitOnGroundState` :
  `IsoPlayer.pressedMovement` → `forceGetUp`) ; or ces touches dirigent le dragon. Le mod bloque donc les
  déplacements du personnage (`setBlockMovement(true)` : `pressedMovement` répond alors « non ») et le
  refait asseoir toutes les demi-secondes s'il s'est quand même relevé (en 0.2.1, sans ce blocage, il se
  mettait debout sur le dragon par moments). Le jeu relève aussi un personnage assis qui « bouge »
  (`media/actiongroups/player/sitonground/to_getup.xml` : `forceGetUp` **ou** `isMoving`), et `isMoving` reste vrai
  après une marche automatique annulée (recherche de chemin : `PathFindBehavior2.update`) : avant de le faire asseoir,
  le mod annule le chemin, coupe la marche automatique et remet `isMoving` et `forceGetUp` à faux, comme
  `ISSitOnGround` (0.5.2 : en 0.5.1, remonté une seconde après être descendu, il « marchait » sur le dragon).
  Un zombie qui attaque le cavalier quand le dragon est posé peut
  arriver exactement sur sa position (le cavalier est replacé sur la selle à chaque image) : l'état « lunge » du jeu lèverait alors une erreur à chaque image
  (`LungeState.execute` → `setForwardDirection`, vecteur nul). Depuis la 0.5.3, un tel zombie (contrôlé par ce jeu)
  est décalé de 15 cm sur le côté du dragon (`Events.OnZombieUpdate`).
- **Attaques** : blessures avec `setCut(true, true)` / `setScratched(true, true)`, dont le second argument
  empêche l'infection zombie ; chute comme dans le menu debug du jeu (`setBumpType("stagger")`).
- **Au-dessus des toits** : à chaque image, le mod cherche le plus haut étage occupé (un toit, un étage de
  bâtiment : une case qui a des objets, `getObjects()`) sous le cavalier, sous la tête du dragon et sur le
  trajet de la prochaine seconde (`DBL.occupiedTop`, `Ride.clearance` ; côté serveur `Sim.feetNeeded`, 0.4). Les
  pieds du dragon doivent passer un étage au-dessus : il monte tout seul (5 étages/s, plus vite que la descente) et
  freine s'il est déjà au niveau du toit. Raison, vue en jeu en 0.2.2 : à hauteur d'un toit en pente (un toit
  n'est pas un sol pour `TreatAsSolidFloor`, le dragon descendait donc jusqu'à l'étage sous le toit), le jeu croit
  le cavalier dans le bâtiment : il retire le toit autour de lui (comme quand on entre dans une maison) ou le dessine
  par-dessus le cavalier, qui disparaît. ✅ vu en jeu en 0.3.1 et 0.3.2 (jamais « dans un bâtiment »).
- **Cavalier visible en plein ciel** (0.3.2) : le jeu ne dessine un personnage que si **sa case** est à l'écran,
  et il place cette case à l'écran à l'étage de la case (vérifié : `FBORenderCell.renderPlayer`,
  `IsoGridSquare.IsOnScreen`). Au-dessus d'un champ ou d'une rue, il n'y a pas de case à l'étage du cavalier : sa
  case est celle du sol (`IsoMovingObject.setCurrentSquareFromPosition` descend jusqu'à la première case qui
  existe), plusieurs étages plus bas ; haut dans le ciel et en zoom rapproché, elle sort de l'écran et le cavalier
  disparaît (trouvé avec Knox Parachute, test en jeu du 2026-11-29). Le mod crée donc des cases vides autour du
  siège du joueur monté (cavalier ou passager), à son étage et sur sa route, comme il le fait pour les joueurs
  montés des autres (`getCell():createNewGridSquare`). ✅ vu en jeu en 0.3.2 (le cavalier reste visible en vol haut).
- **Vrais incendies** : le souffle du cavalier cherche, dans son cône (± 28°), ce que le jet touche en premier
  dans chaque colonne de cases (`getObjects()`, du haut vers le bas) : bâtiment (le toit, pour que le feu se
  voie, et l'étage sous le toit, `getRoom()`, pour qu'il brûle l'intérieur), arbre (`getTree()`), mur
  (`getWall()`), puis ce qui brûle seul (`IsoFire.CanAddFire(case, false)`, par exemple l'herbe). Il en
  allume 4 au plus, d'abord par sorte (bâtiment, arbre, mur, puis ce qui brûle seul), puis au plus près du point
  d'impact, jamais à moins de 2,5 cases du cavalier, quand le jet
  arrive (0,35 s), avec l'appel de l'outil « allumer un feu » du mode debug :
  `IsoFireManager.StartFire(cellule, case, true, 100)` (`media/lua/server/ClientCommands.lua`). La suite est
  celle du jeu : `IsoGridSquare.BurnWalls` noircit ou détruit murs, toits, sols, clôtures et meubles, et
  remplace un arbre par un arbre calciné ; le feu se propage selon l'option du jeu « Propagation du feu ».
  ✅ vu en jeu en 0.3.1 et 0.3.2 (herbe, arbres, murs, maisons : toit et pièce sous le toit). En 0.4, chaque case
  dont le centre est dans le cône est examinée (avant, un pas d'une case pouvait sauter un arbre droit devant en
  diagonale), et ces feux demandent le niveau 5.
- **Le feu** : les flammes sont dessinées par-dessus la carte en mélange additif
  (`getRenderer():setDoAdditive(true)`, toujours coupé ensuite) : elles ajoutent de la lumière au lieu d'être
  collées dessus. Des lumières temporaires du jeu (`IsoLightSource` avec une durée de vie, ajoutées à
  `getCell():getLamppostPositions()`, comme l'éclair d'un coup de feu) éclairent le sol et les murs (au plus
  6 à la fois). Les petites flammes au sol sont des feux « permanents » du jeu (comme un feu de camp) : ils
  ne s'étendent pas et ne brûlent pas le sol. Comme le jeu les sauvegarderait, le mod les éteint après 4 à
  8 s, avant chaque sauvegarde (`OnSave` passe avant l'écriture du monde) et au retour d'une case
  déchargée. Les zombies enflammés ne propagent pas le feu (`setFireSpreadProbability(0)`). Un zombie qui marche
  dedans prend feu (`IsoGameCharacter.FireCheck` : la case est marquée « burning », marque que `IsoFire.update`
  remet à chaque tic, on ne peut pas l'éviter) : en 0.4 il compte dans la limite du souffle (`Fire.capGroundFires` :
  ce qui reste après les zombies choisis par le serveur ; la limite atteinte, les flammes de ce souffle s'éteignent
  et un zombie de trop est éteint, `StopBurning`).
- **Reprise** : une partie sauvegardée en plein vol reprend en selle au chargement (`OnCreatePlayer`) ⏳.
- **Lua du jeu (Kahlua)** : il n'a ni `next` ni `math.random` ; le mod utilise `ZombRand` /
  `ZombRandFloat`. (`table.sort` existe bien, dans `stdlib.lua` du jeu.)

## Compatibilité

- **Multijoueur** (depuis la 0.3.0, ⏳ pas encore essayé en jeu) : serveur dédié ou partie hébergée (« Héberger »).
  Voir [Multijoueur](#multijoueur). Le mod doit être installé chez tous les joueurs et sur le serveur.
- **Écran partagé** : seul le premier joueur de chaque ordinateur est géré.
- **Partie existante** : le mod peut être ajouté en cours de partie (les dragons sauvages arrivent dans les
  minutes qui suivent) ; pour devenir Dragonnier, il faut un nouveau personnage. **Passer de la 0.3 à la 0.4** :
  les personnages qui ont le trait le gardent et reçoivent niveau 2, lettre et dragon (en multijoueur, le dragon de
  la famille qu'ils montaient à l'arrêt du serveur, sinon un dragon neuf ; voir
  [Devenir Dragonnier](#devenir-dragonnier-comment-lobtenir)) ⏳ à vérifier en jeu sur une sauvegarde 0.3.
- **Retirer le mod** : ⚠️ ne pas le retirer d'une partie où un personnage a le trait. Au chargement, le jeu
  ne retrouverait pas le trait et planterait probablement en chargeant ce personnage (lu dans le code du
  jeu, `CharacterTraits.load` ⏳ non essayé ; même question pour le métier ⏳). L'XP de Dressage de dragon, elle,
  serait simplement ignorée (`IsoGameCharacter$XP.load` saute une compétence inconnue). Ne pas sauvegarder en plein
  vol avant de le retirer (le personnage retomberait ⏳ non essayé). Faire une copie de la sauvegarde avant.
- **Ce que le mod change dans le jeu de base** : aucun fichier du jeu remplacé. Il ajoute 3 nœuds d'animation
  (actifs seulement en selle), 6 sons, 55 objets (48 techniques, cachés, + 7 de l'histoire), 336 scripts de modèle (48 images × 4 robes,
  plus 48 par forme), un métier, un trait,
  une compétence, une entrée de la table `SkillBook`, des objets dans 16 listes de butin et 4 conseils de
  chargement. Une seule fonction du jeu est enveloppée : `ISReadABook.displayPrintMedia`, pour les imprimés du mod
  seulement (les autres passent par la fonction d'origine).
- **Mods en conflit connus** : aucun connu. Testé (v0.1.0) avec Retro Ray Gun et Plasma Saber chargés. Le
  journal du jeu écrit « mod "DragonBloodline" overrides media/registries.lua » quand un autre mod (comme
  Retro Ray Gun) a aussi ce fichier : ce n'est pas un conflit, le jeu exécute le `registries.lua` de chaque
  mod séparément (`ModRegistries.init`, 42.22.2). Un autre mod qui remplacerait lui aussi
  `ISReadABook.displayPrintMedia` ⏳ non essayé.

## Multijoueur

Ce qui change pour les joueurs : rien, sauf le **passager** (voir [Dans le jeu](#dans-le-jeu), point 9).
Tout le monde voit les mêmes dragons au même endroit, les blessures des dragons restent, les incendies du
souffle brûlent chez tout le monde. Chaque Dragonnier a son dragon, lié à son compte.

Qui fait quoi (détail dans [docs/multijoueur.md](docs/multijoueur.md), § 11 pour la 0.4, § 12 pour la 0.5) :

| Quoi | Qui |
|---|---|
| Dragons sauvages et appelés (vol, attaques, atterrissage) | le **serveur** (10 fois par seconde), qui envoie leur position aux joueurs proches 4 fois par seconde |
| Dragon monté (pilotage) | l'**ordinateur du Dragonnier**, sans attendre le serveur ; il envoie la position 10 fois par seconde, le serveur la vérifie (vitesse et altitude du palier) et la relaie |
| Ton dragon : propriétaire, nom, nid, endurance, charges (0.4) | le **serveur** ; il envoie sa description à son propriétaire seulement |
| XP de Dressage de dragon (0.4) | le **serveur** (`addXp`) ; le jeu la renvoie au joueur chaque seconde ; gagnée en plein vol (copie du serveur hors du monde), elle est gardée et versée une fois posé |
| Paliers de la compétence (0.4) | l'ordinateur du Dragonnier tout de suite, **revérifiés par le serveur** |
| Blessures des dragons | le **serveur** (le jeu efface toute blessure posée par un joueur sur lui-même en moins de 2 s) |
| Vrais incendies du souffle | le **serveur** (un joueur ne peut pas allumer de feu) |
| Zombies enflammés par le souffle | le **serveur** les choisit (0.4) ; l'ordinateur de chaque joueur enflamme ceux qu'il gère |
| Lettre de Mémé, butin de l'histoire (0.4) | le **serveur** |
| Besoins de ton dragon : lien, faim, santé, humeur (0.5) | le **serveur**, une fois par minute de jeu avec le rattrapage du temps, et toutes les 0,5 s pour ce qui arrive à un dragon posé ; il les envoie à son propriétaire seulement (`dst`), avec les états qu'il a décidés (`sf`) ; figés quand son propriétaire n'est pas connecté |
| Caresser, nourrir (0.5) | l'**ordinateur du joueur** fait l'action (environ 3 s), le **serveur** vérifie, retire la viande de l'inventaire et applique |
| Défense (lien 80, 0.5) : cavalier en selle au sol, ou propriétaire à pied près de son dragon posé | le **serveur** choisit le zombie ; l'ordinateur qui le gère le tue |
| Fiche, moodles et ligne au-dessus du cavalier (0.5) | l'ordinateur de chaque joueur, d'après la description de son dragon et les états du serveur |
| Lecture des papiers et des Manuels (0.4) | chaque ordinateur affiche les textes dans sa langue ; le bonus d'XP du livre est posé par le serveur (`ISReadABook.checkMultiplier` ne tourne pas chez un joueur en multijoueur) ⏳ |
| Dessin du dragon, flammes, lumières, sons, texte au-dessus du cavalier | chaque ordinateur, d'après les messages reçus |
| Petites flammes au sol (cosmétiques) | **solo seulement** : le jeu ne les montrerait qu'à celui qui les crée |

**Pour l'administrateur du serveur**

- Rien à régler pour jouer. Les options de partie de la 0.4 sont sur la même page « Lignée du dragon ». Si vous
  décochez « Utiliser le multiplicateur global », réglez aussi « Multiplicateur d'XP : Dressage de dragon ».
- En multijoueur, la vitesse de vol est plafonnée à 15 cases/s, sous la limite de l'anti-triche « Speed » du jeu
  (20 cases/s, `AntiCheatSpeed.validate`) : avec l'option « Vitesse de vol » au-dessus de 1,2 (avec la course) ou
  2,1 (sans), le dragon ne va pas plus vite qu'en solo à 15 cases/s.
- Laisser `AntiCheatNoClip` désactivé (4, le défaut) : activé, même en simple journal, il ramène en arrière
  un joueur qui vole près des murs et des toits.
- Conseillé : ajouter `-DragonBloodline.ride` à l'option `ClientCommandFilter`, sinon le journal `cmd` du
  serveur enregistre chaque message de vol (10 par seconde et par Dragonnier en vol).
- Un Dragonnier qui se déconnecte, meurt, ou dont le jeu n'envoie plus rien pendant 8 s, en vol : s'il y a un
  passager, le serveur pose le dragon à la verticale et le passager descend sans dégâts ; sans passager, le dragon
  repart tout de suite. Puis il rentre au nid.

**Tester à plusieurs** : héberger une partie depuis le menu (« Héberger ») suffit pour voler avec un vrai
serveur ; pour voir le passager et ce que voient les autres, il faut un **deuxième ordinateur** (ou un ami)
qui rejoint la partie. Les lignes `[DragonBloodline]` (mode debug) disent ce qui se passe : `hello from … dragon
rider = …, own dragon #…`, `new dragon #… for …, nest at …`, `skill XP +…`, `ride relay …` (avec `limited … speed /
… altitude / … tired`), `breath #… from …` (zombies, charges, endurance) et `lore: letter given to …` côté serveur ;
`snap received`, `own dragon #…: stamina …`, `remote rider … pinned …` côté joueurs. 0.5 : `dragon #… fed by … rewards
x…`, `needs of dragon #… frozen for … game hour(s) (owner away)` ou `(owner back)`, `claw: …` (serveur et joueurs).

**État des tests** : multijoueur ⏳ pas encore essayé en jeu. Banc hors jeu (`tests/sim_mp.lua`, 0.4 :
scénarios j à p pour le dragon à soi, la compétence, l'XP, l'endurance, les charges, le nom, le nid et une partie
0.3 sur un serveur ; le serveur y suit la règle du jeu « hors du monde sans case » ; 0.4.2 et 0.4.3 : q et r pour les
robes et les formes ; 0.5 : s pour les besoins et les soins, dont les numéros d'objets réalistes, le prorata et la
limite de fréquence des repas, les états du serveur, le dragon figé de son propriétaire déconnecté et le retour après
un serveur resté vide) : OK le 2026-11-29.

## Limites connues

- **Pas encore vu en jeu** ⏳ (liste à cocher : [docs/essais_0.6.md](docs/essais_0.6.md)) : une partie sans mode
  debug ; la fiche (et à la manette), la faim sur une journée, la nervosité, le retour 12 heures après une fuite, la
  griffe ; les Manuels ; nuit, brouillard, attaque d'un dragon sauvage ; la robe Pie ; les images 2D ; une ancienne
  sauvegarde ; le multijoueur. Le rythme de la faim (≈ 1,5 à 2,5 kg de viande par jour de jeu) est à ajuster avec
  l'option « Faim » si c'est trop.
- Pas d'option pour couper l'endurance ou les charges : la « Progression du dragonnier » décochée ne les retire
  pas (mettre « Minutes pour regagner un souffle » à 1 rend les charges presque illimitées).
- Le texte « +1 Dressage de dragon » quand on gagne un niveau ne s'affiche peut-être pas chez le joueur en
  multijoueur (`HaloTextHelper` est local) ⏳.
- Le nid n'est qu'un point : rien n'est dessiné.
- Multijoueur pas encore essayé en jeu (vérifié seulement par le banc d'essai hors jeu, `tests/sim_mp.lua`). La limite
  de vitesse du serveur laisse encore de la marge (un tricheur pourrait voler à environ 20 cases/s) : elle sera
  resserrée après un essai à deux (compteur `fast` des lignes `ride relay`).
- Un seul passager ; il ne pilote pas, ne crache pas de feu et ne gagne pas d'XP.
- Multijoueur en écran partagé : seul le premier joueur de chaque ordinateur est géré (renversement, textes).
- Pour qu'un joueur monté reste dessiné en plein ciel, chaque ordinateur crée des cases vides en l'air sur son
  passage : autour de son propre personnage (sinon le jeu ne le dessine plus, 0.3.2) et, en multijoueur, autour
  des autres (le jeu efface un joueur distant qui est sur une case inexistante, `PlayerPacket.processClient`) :
  environ 600 cases par minute de vol (test de la 0.3.2). Elles ne sont pas sauvegardées et sont libérées quand le
  morceau de carte se décharge (le jeu garde seulement l'étage le plus haut du morceau). 0.6 : en vol bas, la
  vitesse verticale est bornée, pour ne plus en créer jusqu'à 15 étages trop haut.
- Aucune animation du jeu n'est à califourchon : le cavalier a la pose du conducteur de voiture.
- Sans l'option « Affichage des objets 3D », le dragon est en images 2D et cache le cavalier en vol.
- Robes et formes (0.4.2, 0.4.3) : pas encore vues en jeu ⏳ (couleurs réelles, surtout des Noirs la nuit ; durée
  du préchargement des 192 modèles, dont 144 maillages des formes : ligne « 3D: model frames preloaded » du journal ;
  mémoire). Les motifs sont symétriques (même tache des deux côtés : la texture sert aux deux flancs).
- Le cavalier garde la même pose sur toutes les formes : sur le massif, ses mollets entrent d'environ 0,1 case de plus
  dans les flancs ; sur l'élancé et le bélier, un peu moins qu'aujourd'hui.
- Le mod pèse environ 36 Mo depuis la 0.6 (64 Mo en 0.5.3, 18 Mo en 0.4.2) : les trois formes ajoutent 3 × 48
  maillages allégés (19 Mo) et 3 × 72 images 2D (5 Mo).
- Le dragon allégé (0.6) ⏳ pas encore vu en jeu : de très près, ses courbes sont un peu plus anguleuses (cou du Noir
  massif, dessous des pattes), et posé, il bouge un peu « par à-coups » (8 images de repos).
- Seuls les zombies collés à ton dragon posé, les feux sous lui et la famine le blessent (pas les armes des joueurs) ;
  il ne meurt que si l'option « Le dragon peut mourir » est cochée. Pas de soin par objet (bandage) : seulement le
  repos.
- Le dragon ne marche jamais au sol : l'animation de marche n'est plus livrée depuis la 0.6 (elle n'était jamais jouée).

## Langues

| Langue | Code | Fichiers |
|---|---|---|
| Anglais | EN | `media/lua/shared/Translate/EN/` : `UI.json`, `IG_UI.json`, `ContextMenu.json`, `Sandbox.json`, `ItemName.json`, `Tooltip.json`, `Print_Media.json`, `Print_Text.json` (métier « Dragon Rider », trait « Shown at the Hollow ») |
| Français | FR | `media/lua/shared/Translate/FR/` : mêmes fichiers, mêmes clés ; plus `Mod.json` |
| Espagnol (0.6) | ES, ES_MX, ES_CL | `media/lua/shared/Translate/ES/`, copié tel quel dans `ES_MX/` et `ES_CL/` ; plus `Mod.json` |
| Portugais du Brésil (0.6) | PTBR | `media/lua/shared/Translate/PTBR/` ; plus `Mod.json` |
| Russe (0.6) | RU | `media/lua/shared/Translate/RU/` ; plus `Mod.json` |
| Chinois simplifié (0.6) | CN | `media/lua/shared/Translate/CN/` : tout **sauf les papiers** (`Print_Media.json`, `Print_Text.json`) ; plus `Mod.json` |

Les traductions espagnole, portugaise, russe et chinoise sont **faites par IA, corrections bienvenues** (en
commentaire sur la page Workshop). Le jeu affiche le mod dans sa langue ; une phrase qui manque reste en anglais. Le
nom du mod reste « Dragon Bloodline » partout (la page d'options française s'appelle « Lignée du dragon »). Les mots
du jeu sont repris dans chaque langue (« Inspeccionar », « Кормить », moodles de la faim, options de partie…), les
villes aussi (« Малдро », « Коулфилд »). Les termes du mod (le Creux, Dragonnier, robes, formes, les 30 noms) sont
fixés dans un glossaire, `~/.claude/skills/pz-mod-docs/references/glossaire-dragon.md`.

**En chinois, les quatre papiers restent en anglais** (le reste est traduit) : la fenêtre d'un papier n'écrit
qu'avec les polices SDF du jeu, qui n'ont aucun caractère chinois (vérifié dans le jeu 42.22.2, comme pour Knox
Visitor). Pour que la Lettre de Mémé, en anglais, puisse écrire le nom du dragon, **les 30 noms du dragon restent en
anglais en chinois**, comme les noms des survivants dans le chinois du jeu.

Vérifié aussi :
- `ES_MX` et `ES_CL` ne reprennent pas `ES` tout seuls : sans la copie, ces joueurs verraient l'anglais ;
- `Mod.json` traduit la description de la liste des mods (aussi en français) ;
- la police chinoise du jeu n'a pas tous les caractères simplifiés : les mots ont été choisis parmi ceux qu'elle
  écrit ; il en manque encore quelques-uns (« 游戏 », « 小时 »…), comme dans les textes du jeu (⏳ à voir en jeu) ;
- la taille des papiers : le banc refait le retour à la ligne du jeu avec ses polices, pour chaque langue ; la
  feuille la plus remplie est la Lettre de Mémé (84 %) ; aucun tampon n'a dû bouger ;
- un conseil de chargement tient sur une ligne (1 280 pixels au plus ; le plus large, en russe, 1 093) ;
- contrôle : `python3 -I -B ~/.claude/skills/pz-mod-docs/scripts/check_translations.py . --game "<dossier Java du jeu>"`
  (0 erreur ; 25 avertissements voulus : papiers et noms en chinois, « Inseparable » identique en espagnol, police
  chinoise).

## Questions fréquentes

- **Je ne peux pas appeler de dragon.** Il faut le métier *Dragonnier* (nouveau personnage), ou le trait d'un
  personnage d'avant la 0.4, et être dehors. Si ton dragon est déjà posé ou en route à moins de 60 cases : « Un
  dragon est déjà là ». Un second appel moins de 10 secondes après le premier est ignoré, sans message.
- **Je ne peux pas monter ce dragon.** Seul le tien se monte : « Ce n'est pas ton dragon », « Un dragon sauvage ne
  se laisse pas monter ». Siffle le tien (flèche gauche).
- **Mon dragon ne crache pas de feu.** Il faut le niveau 2 de Dressage de dragon, une charge (« feu 0/3 » : attends
  environ 1 min 15 par charge) et le délai de ton niveau (6, 4 ou 3 s).
- **Mon dragon ne décolle pas.** Son endurance est sous 30 % : laisse-le posé (2 minutes pour le plein).
- **Je ne trouve jamais les objets de l'histoire.** Ils sont rares exprès : voir
  [Où trouver les objets de l'histoire](#où-trouver-les-objets-de-lhistoire) et l'option « Objets de l'histoire
  dans le butin ».
- **Je n'ai vu aucun dragon sauvage.** Le premier passe dans les 7 min 30 qui suivent le début de la partie, puis
  environ toutes les 15 minutes ; vérifier l'option « Nombre de dragons sauvages » (0 = aucun).
- **Le dragon reste invisible, ou une icône flotte dans le ciel.** Vérifier que l'option « Affichage des
  objets 3D » est cochée, et regarder `~/Zomboid/console.txt` (lignes `[DragonBloodline]` en mode debug).
- **Puis-je retirer le mod ?** Pas d'une partie où un personnage a le trait (voir Compatibilité).
- **Peut-on jouer à plusieurs ?** Oui depuis la 0.3.0 (⏳ pas encore essayé en jeu) : voir
  [Multijoueur](#multijoueur). Un joueur sans le métier peut monter derrière un Dragonnier de niveau 4 ou plus.

## Signaler un bug

Donner : la version du jeu, la version du mod, la liste des mods actifs, et les lignes autour de l'erreur
dans `~/Zomboid/console.txt` : cocher d'abord Options > Mods > Lignée du dragon > **Journal de test
(console.txt)** (ou lancer le jeu avec `-debug`), pour que le mod y écrive ses lignes `[DragonBloodline]`. Essayer
d'abord avec ce mod seul.

## Pour développer

| Dossier / fichier | Rôle |
|---|---|
| `mod/` | le mod tel que le jeu le lit (`~/Zomboid/Workshop/DragonBloodline` est un lien vers ce dossier) |
| `mod/.../42/CREDITS.txt` | crédit du modèle 3D du dragon (licence CC BY) |
| `.../media/registries.lua` | déclare le trait et le métier |
| `.../media/perks.txt` | la compétence « Dressage de dragon » (0.4) |
| `.../media/sandbox-options.txt` | les options de partie |
| `.../media/scripts/DragonBloodline/` | le trait (`DBL_Traits.txt`), le métier (`DBL_Professions.txt`), les objets de l'histoire (`DBL_Lore.txt`), les sons, les modèles 3D (`DBL_Models3D.txt` : un par image et par robe, 192 ; `DBL_Models3D_<forme>.txt` : les 48 de chaque forme, 0.4.3) et un objet technique par image du dragon (`DBL_Frames.txt`) |
| `.../media/textures/` | icônes du métier (`profession_dbl_dragonnier.png`) et des objets de l'histoire (`Item_DBL_*.png`) ; textures du dragon (`DragonBloodline/DBL_Dragon.png` pour la Rouille, `DBL_Dragon_N.png`, `_G`, `_P` pour les autres robes ; `DragonBloodline/<forme>/` : images 2D de secours de chaque forme) et du feu |
| `.../media/models_X/DragonBloodline/` | les 48 images du dragon en 3D (`.glb` immobiles, maillage allégé depuis la 0.6) ; `massif/`, `elance/`, `belier/` : les 48 de chaque forme (0.4.3) |
| `.../media/AnimSets/player/sitonground*/DBL_Ride*.xml` | la pose du cavalier |
| `.../media/lua/shared/DragonBloodline/DBL_Core.lua` | réglages, trait, mémoire des dragons, outils |
| `.../media/lua/shared/DragonBloodline/DBL_Skill.lua` | la compétence : paliers, XP (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_Dragon.lua` | ton dragon : propriétaire, nom, nid, endurance, charges, zombies du souffle (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_Needs.lua` | les besoins de ton dragon (0.5) : lien, faim, santé, humeur, leurs valeurs, effets, viandes |
| `.../media/lua/shared/DragonBloodline/DBL_Robes.lua` | les robes (0.4.2) : chances, caractéristiques, tirage, option, et la forme de chaque robe (images 3D, points, échelle) |
| `.../media/lua/shared/DragonBloodline/DBL_Lore.lua` | l'histoire : objets à lire, nom du dragon dans la lettre, compétence des livres (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData.lua` | animations du dragon 3D, selle et gueule de chaque image, suffixes des modèles de chaque robe (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_SpriteData.lua` | taille et ancrage des images 2D de secours (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData_<forme>.lua`, `DBL_SpriteData_<forme>.lua` | les formes (0.4.3) : animations, selle, gueule et passager de chaque image, suffixes des modèles ; images 2D (générés par `docs/outils/formes_dragon.py`) |
| `.../media/lua/shared/DragonBloodline/DBL_Net.lua` | messages entre joueurs et serveur (et appel direct en solo), comptes |
| `.../media/lua/shared/DragonBloodline/DBL_Sim.lua` | vie des dragons : passages, attaques, appel, atterrissage, nid (sur le serveur, ou en solo) |
| `.../media/lua/server/DragonBloodline/DBL_Server.lua` | le serveur : simulation, vérification des demandes, sièges, blessures, vrais incendies ; 0.4 : ton dragon, XP, paliers, endurance, charges, nom |
| `.../media/lua/server/DragonBloodline/DBL_LoreServer.lua` | la Lettre de Mémé (0.4) |
| `.../media/lua/server/DragonBloodline/DBL_LoreLoot.lua` | butin de l'histoire et table `SkillBook` des Manuels (0.4 ; tourne aussi chez les joueurs) |
| `.../media/lua/client/DragonBloodline/DBL_NetClient.lua` | ce que reçoit un joueur : copies des dragons et lissage, description de son dragon |
| `.../media/lua/client/DragonBloodline/DBL_World.lua` | animations des dragons |
| `.../media/lua/client/DragonBloodline/DBL_Ride.lua` | monter, voler, souffle de feu, descendre, passager, joueurs montés des autres, texte du dragon monté |
| `.../media/lua/client/DragonBloodline/DBL_Render.lua` | dessin du dragon en 3D (ou en 2D), ombre au sol |
| `.../media/lua/client/DragonBloodline/DBL_Fire.lua` | le souffle : flammes, braises, fumée, lumières, petites flammes au sol |
| `.../media/lua/client/DragonBloodline/DBL_Client.lua` | touches, menu clic droit (dont « Renommer »), messages |
| `.../media/lua/client/DragonBloodline/DBL_Care.lua` | s'occuper de son dragon (0.5) : sous-menu (et celui du dragon d'un autre), actions Caresser et Nourrir, fiche du dragon (B, avec des barres) |
| `.../media/lua/client/DragonBloodline/DBL_Moodles.lua` | les moodles du dragon (0.5) : colonne d'icônes à côté de celles du joueur, bulle d'aide |
| `.../media/ui/DragonBloodline/Moodles/<32\|48\|64\|96\|128>/` | les icônes des moodles du dragon (style « Écailles ») : fond, cadre et 11 motifs, dont la tête de chaque robe |
| `.../media/lua/client/DragonBloodline/DBL_LoreClient.lua` | affichage des papiers de l'histoire (0.4) |
| `make_dragon3d.py` (+ `dragon_peinture.py`, `robes_def.py`) | prend le dragon de bocdagla (`sources/`), lui donne un dépliage UV et une texture peinte (écailles, ventre, ailes veinées, poussière, ombres cuites) pour chaque robe (palettes et motifs de `robes_def.py` ; la Rouille est la peinture de la 0.3.1), lisse les normales, ajoute la selle et les mouvements de queue, fige chaque image des animations en `.glb`, écrit les scripts de modèle (un par image et par robe), les données Lua et les images 2D de secours (Rouille) |
| `make_fire.py` | textures du feu |
| `make_assets.py` | sons, icône du trait, icône et affiche du mod, ombre |
| `docs/outils/formes_dragon.py` | les formes des robes (0.4.3) : massif, élancé, vieux bélier (maillages, selle refaite, données, images 2D), preuve que la forme actuelle reste identique, contrôle, rendus du README |
| `docs/outils/robes/` | étude des robes (0.4.2, [recherche 13](docs/recherche/13_robes.md)) : les 12 versions (`robes_versions.py`), peinture et contrôle (`robes.py`), rendus sur fond neutre (`rendu.py`, `robes_planches.py`), démonstration de forme (`forme.py`), image du README (`image_readme.py`, `planche.swift`) ; fichiers écrits dans `$DBL_ROBES_WORK` (sinon un dossier temporaire) |
| `docs/outils/icones/` | icônes de la 0.4 : `style_c.py` (objets, style « Marque du Creux »), `style_a.py` (métier, tête grise) et les deux autres styles proposés |
| `docs/outils/ui/` | interface de la 0.5 (Swift) : maquettes de la fiche et des jauges (`main.swift`), icônes des moodles dans les trois styles proposés (`icones_main/`), images du README sur fond neutre (`readme_main/`) |
| `sources/bocdagla_low_poly_dragon/` | le modèle d'origine et sa licence |
| `tests/sim_dbl.lua` | banc d'essai hors jeu (solo) : simule le jeu et déroule les scénarios |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu multijoueur : un serveur et plusieurs joueurs, chacun dans son propre Lua, reliés par un faux réseau qui suit les règles du jeu (voir `tests/mp/LISEZMOI.md`) |
| `tests/sim_lore.lua` | banc d'essai de l'histoire (0.4) : scripts des objets, traductions des 8 dossiers de langue (0.6 : mêmes clés, `Mod.json`, pas de papiers en chinois, hauteur des papiers mesurée avec les polices du jeu), « % » de Kahlua sur des nombres positifs, listes de butin vraiment tirées, lettre donnée une fois par le serveur, livres |
| `tests/mutations_04.py` | casse une à une 263 règles des 0.4 à 0.6 (dont les corrections des relectures, les robes, les formes, les besoins et l'interface du dragon) dans une copie du Lua et des scripts, et vérifie que le banc échoue sur une vérification (les formes avec les données du mod : bancs `solo-real` et `mp-real`) |
| `docs/` | plan de la 0.4 ([docs/plan_0.4.md](docs/plan_0.4.md)), recherches ([docs/recherche/](docs/recherche/README.md)), conventions du modèle 3D ([docs/modele3d.md](docs/modele3d.md)), images du README (`docs/images/`) et leurs outils (`docs/outils/`) |

Installation pour le développement : `ln -s "$PWD/mod" ~/Zomboid/Workshop/DragonBloodline`.

Régénérer les fichiers du mod, puis tester hors jeu :

```sh
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .   # 4 robes (≈ 1 min) ; puis les formes et l'allègement (plus bas)
git diff --stat -- mod/Contents/mods/DragonBloodline/42/media/textures/DragonBloodline/DBL_Dragon.png   # rien : la Rouille ne change pas
python3 -I make_fire.py mod/Contents/mods/DragonBloodline/42
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod
python3 -I -B docs/outils/icones/style_c.py <dossier>   # puis copier les Item_DBL_*.png dans media/textures/
python3 -I -B docs/outils/icones/style_a.py <dossier>   # puis copier profession_dbl_dragonnier.png
L=mod/Contents/mods/DragonBloodline/42/media/lua
lua tests/sim_dbl.lua $L real
lua tests/sim_mp.lua $L --real
lua tests/sim_lore.lua $L
python3 -I tests/mutations_04.py "$PWD" <dossier de sortie hors du dépôt>   # chemin absolu du dépôt
```

L'interface du dragon (0.5) : icônes des moodles et images du README, avec les scripts Swift de `docs/outils/ui/`
(macOS ; police Noto Sans, licence OFL, à mettre dans `$DBL_UI_DIR/fonts/`, pas dans le dépôt) :

```sh
cd docs/outils/ui
export DBL_UI_DIR=<dossier de travail hors du dépôt>
swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift icones_main/main.swift -o /tmp/dbl_icones && /tmp/dbl_icones
#   puis copier $DBL_UI_DIR/icones/ecaille/<taille>/ dans media/ui/DragonBloodline/Moodles/<taille>/
swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift readme_main/main.swift -o /tmp/dbl_readme && /tmp/dbl_readme
#   docs/images/soins_fiche.png et soins_moodles.png (textes et icônes lus dans le mod)
```

Les maquettes (`main.swift`) se dessinent sur un fond neutre, ou sur `DBL_UI_FOND` (une image 1920 × 1080 à soi) : une
capture d'écran de joueur reste privée, jamais dans le dépôt ni dans le README ; `mesure_ui.py` mesure des copies
locales de textures du jeu, qui ne vont jamais dans le dépôt non plus.

Les robes (0.4.2) : une robe = une palette (et un motif) dans `robes_def.py`, une ligne de `ROBES_JEU` (lettre, palette,
nom de texture) et une ligne de `Robes.LIST` dans `DBL_Robes.lua` (chance et caractéristiques) ; `make_dragon3d.py`
peint la texture, écrit les scripts de modèle de la robe (un par image) et son suffixe (`robeModels` de `DBL_ModelData.lua`). La
texture de la Rouille doit rester identique octet pour octet (contrôle ci-dessus, ou `cmp` avec la version
précédente).

Les formes (0.4.3) sont faites par `docs/outils/formes_dragon.py` (Python standard ; il n'utilise que
`make_dragon3d.py`, `dragon_peinture.py` et le modèle de `sources/`) ; les textures des robes doivent être faites avant
(`make_dragon3d.py`) :

```sh
python3 -I -B docs/outils/formes_dragon.py . <sortie> generer      # massif elance belier (≈ 1 min 15 sur 8 cœurs)
python3 -I -B docs/outils/formes_dragon.py . <sortie> verifier     # preuve, avant l'allègement : la forme actuelle redonne les 59 .glb du mod
python3 -I -B docs/outils/formes_dragon.py . <sortie> controle     # trous, triangles retournés, croisements
python3 -I -B docs/outils/formes_dragon.py . <sortie> rendus       # images du README (formes_4_vol.png, formes_4_sol.png)
M=mod/Contents/mods/DragonBloodline/42/media
for d in models_X scripts lua textures; do cp -R <sortie>/$d/ $M/$d/; done   # puis les 5 bancs
```

Puis l'allègement de la 0.6 (version D), toujours en dernier : `make_dragon3d.py` et `formes_dragon.py` remettent les
59 images complètes.

```sh
python3 -I -B docs/outils/leger/versions_legeres.py . appliquer D            # maillages allégés relus dans docs/outils/leger/blender/
python3 -I -B docs/outils/leger/versions_legeres.py . verifier <sortie>      # preuve : D refait = le mod, octet pour octet ; puis les 5 bancs
```

Une forme = une entrée de `Robes.SHAPES` (table d'images 3D, images 2D, échelle, hauteur du cavalier, recul du
passager) et le champ `shape` de sa robe dans `Robes.LIST` (`DBL_Robes.lua`) ; son `robeModels` donne le suffixe de
ses modèles. L'échelle d'une forme est dans ses fichiers : `scale = 1.0`, pas de `setWorldScale` en plus.

Régénérer les images du README (`O` = `docs/outils`, `M` = `mod/Contents/mods/DragonBloodline/42`) :

```sh
O=docs/outils; M=mod/Contents/mods/DragonBloodline/42
cp $M/poster.png docs/images/affiche.png
python3 -I -B $O/png_tools.py upscale $M/media/ui/Traits/trait_dbl_dragonrider.png docs/images/icone_trait_dragonnier.png 4
python3 -I -B $O/png_tools.py upscale $M/icon.png docs/images/icone_mod.png 2
python3 -I -B $O/png_tools.py upscale $M/media/textures/profession_dbl_dragonnier.png docs/images/icone_metier_dragonnier.png 2
for p in LettreMeme:lettre_meme PageBible:page_bible CarnetNid:carnet_nid NoteBraise:note_braise Manuel1:manuel_1 Manuel2:manuel_2 Manuel3:manuel_3; do
  python3 -I -B $O/png_tools.py upscale $M/media/textures/Item_DBL_${p%%:*}.png docs/images/icone_${p##*:}.png 4
done
python3 -I -B $O/dragon_imgs.py . docs/images still idle 0 340 96 rendu_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim fly 340 64 vol_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim attack 340 64 attaque_dragon.png 3
python3 -I -B $O/png_tools.py sheet docs/images/sprites_2d.png $M/media/textures/DragonBloodline/DBL_fly_1_{0..7}.png --scale 1 --cols 4 --gap 12 --bg 64784e
python3 -I -B $O/dragon_imgs.py . docs/images sprite2d fly 1 vol_2d.png 278
qlmanage -t -s 1000 -o docs/images $O/ou_ca_se_passe_sauvage.svg $O/ou_ca_se_passe_appel.svg   # puis retirer « .svg » du nom des PNG
python3 -I -B $O/robes/robes.py . prep && python3 -I -B $O/robes/robes.py . paint R1 N3 G1 P3
python3 -I -B $O/robes/robes_planches.py panels R1 N3 G1 P3 && python3 -I -B $O/robes/image_readme.py docs/images/robes.png
python3 -I -B $O/formes_dragon.py . <sortie> rendus && cp <sortie>/rendus/formes_4_vol.png docs/images/formes_vol.png && cp <sortie>/rendus/formes_4_sol.png docs/images/formes_sol.png
```

La carte `docs/images/ou_trouver_histoire.png` est dessinée par `pz_map.py` du skill `pz-mod-docs` (hors dépôt) à
partir des fichiers de carte du jeu :
`pz_map.py --overview --by-label --width 900 --point 3454,8208,0,"Coalfield : Bible, Manuels" --point
9958,12626,-4,"Bunker de March Ridge : note BRAISE"` + une option `--point x,y,z,"Reserve de l'armee : note BRAISE"`
par réserve (12536,4240 ; 13436,4076 ; 14542,4013 ; 15588,3911 ; 1504,5524 ; 2618,10928 ; 5546,12468,−16) et
`--point x,y,0,"Salle de controle : note BRAISE"` par salle (4835,6279 ; 7170,12568 ; 12705,4392)
`--out ou_trouver_histoire.png`. Les coordonnées et les chances viennent de `pz_where.py --loot
$M/media/lua/server/DragonBloodline/DBL_LoreLoot.lua` et de `loot_chance.py --mod-loot … --item
DragonBloodline.<objet> --scripts $M/media/scripts`.

`dragon_imgs.py` importe `make_dragon3d.py` sans le modifier, et `gif_writer.py` (animations APNG) ;
`png_tools.py` et `gif_writer.py` viennent du skill `pz-mod-docs` de l'auteur, copiés dans `docs/outils/`.
Les deux schémas « Où ça se passe » sont des SVG (`docs/outils/`) dessinés d'après `DBL_World.lua` et (pour
l'appel, mis à jour en 0.4) `DBL_Sim.lua` / `DBL_Dragon.lua`, convertis en PNG par Quick Look de macOS.

<details><summary>Les 48 objets techniques <code>DragonBloodline.DBLF_&lt;anim&gt;_&lt;NN&gt;</code> : une image du dragon 3D chacun</summary>

Ils ne servent qu'à `Render3DItem` (`DBL_Frames.txt` : `ItemType = base:normal`, `Weight = 0`,
`Icon = DBL_Dragon`, `WorldStaticModel = DragonBloodline.DBLF_<anim>_<NN>` → modèle
`models_X/DragonBloodline/DBLF_<anim>_<NN>.glb`, texture `DBL_Dragon` ; pour les autres robes, le mod donne à
l'exemplaire le modèle `DBLF_<anim>_<NN>_N`, `_G` ou `_P`, même maillage, texture `DBL_Dragon_N`, `_G` ou `_P`).
Aucune table de butin ni recette ne les cite : un joueur ne les trouve jamais dans le monde ; depuis la 0.6 ils
sont cachés (`Hidden = true`) : ils n'apparaissent plus dans la liste des objets du mode debug.

| Animation | Objets | Images | Vitesse | Usage |
|---|---|---|---|---|
| vol (`fly`) | `DBLF_fly_00` à `DBLF_fly_19` | 20 | 12 par s, en boucle | passage, appel, montée, vol monté |
| plané (`glide`) | `DBLF_glide_00`, `DBLF_glide_01` | 2 | 1 par s, en boucle | piqué, descente |
| décollage (`takeoff`) | `DBLF_takeoff_00` à `DBLF_takeoff_09` | 10 | 10,8 par s | décollage, à l'envers pour se poser |
| repos (`idle`) | `DBLF_idle_00` à `DBLF_idle_07` | 8 | 1,6 par s, en boucle | posé |
| attaque (`attack`) | `DBLF_attack_00` à `DBLF_attack_07` | 8 | 7,6 par s, une fois | coup de griffes ou de feu |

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
DragonBloodline.DBLF_idle_07, DragonBloodline.DBLF_attack_00, DragonBloodline.DBLF_attack_01,
DragonBloodline.DBLF_attack_02, DragonBloodline.DBLF_attack_03, DragonBloodline.DBLF_attack_04,
DragonBloodline.DBLF_attack_05, DragonBloodline.DBLF_attack_06, DragonBloodline.DBLF_attack_07.
</details>

## Sources et outils

Tout ce sur quoi le mod s'appuie. Quand les sources se contredisent, c'est le code du jeu qui a raison.

### Ressources de tiers incluses

Une seule : le modèle 3D du dragon.

> « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), sous licence
> Creative Commons Attribution (CC BY ; l'auteur ne donne pas de version ; version actuelle CC BY 4.0 :
> https://creativecommons.org/licenses/by/4.0/deed.fr). Modifications : nouvelle texture peinte par les
> scripts du projet sur un nouveau dépliage UV (écailles rouille, ventre ocre, ailes veinées, cornes et griffes
> couleur os, poussière et ombres cuites ; trois autres robes peintes de la même façon en 0.4.2 : noir à ventre ocre,
> gris ardoise, pie tachetée ; en 0.4.3, trois formes tirées du même modèle : massif, élancé, vieux bélier, avec os
> mis à l'échelle, cornes recourbées, crête et selle refaite), normales lissées, re-posé (ailes basses au repos, mouvements de queue et de
> cou ajoutés), selle ajoutée, chaque image des animations figée en modèle 3D immobile (.glb) et rendue en
> images 2D, icône, affiche et aperçu.

Phrase de la page de l'auteur (relue le 2026-11-28) : « You can use this file however you want as long as
you give credit :D License: Creative Commons Attribution ». Fichier d'origine, empreinte et date dans
`sources/bocdagla_low_poly_dragon/`. Le crédit est aussi dans `CREDITS.txt` et la description Workshop
(avec le lien vers la licence, depuis la 0.2.1).

Fait par le dépôt, sans ressource de tiers : la selle (`make_dragon3d.py`), les textures du feu
(`make_fire.py`, bruit procédural), les sons (synthétisés par `make_assets.py`), l'icône du trait
(dessinée pixel par pixel), les icônes du métier et des 7 objets de l'histoire (dessinées pixel par pixel par
`docs/outils/icones/`, sans image du jeu ; recherche [12](docs/recherche/12_icones.md)), les textes de l'histoire.
Utilisés depuis le jeu sans être copiés : les flammes `Fire_02_*` / `Fire_03_*`, les sons `CampfireLight`,
`FlameTrapExplode`, `MolotovCocktailExplode`, l'animation `Bob_IdleDriving`, les modèles 3D des papiers et livres
(`LetterHandwritten1`, `SheetOfPaper`, `Diary1_Open`, `Diary2`, `Paperwork1`, `BookFancy_Hand`, `BookFancyClosed`),
les fonds de papier et les polices des imprimés (`paper_wrinkles_1.png`, `paper_stains_1.png`, `paperwrinkle.png`,
`SdfCaveat`, `SdfOldRegular`, `SdfOldBold`).

### Code du jeu (42.22.2)

| Comportement | Vérifié dans |
|---|---|
| Trait = identifiant déclaré + bloc de script, icône par `Texture =` | `media/registries.lua` du mod (`CharacterTrait.register`) ; `CharacterTraitDefinitionScript.loadCharacterTraitDefinition` |
| Métier : bloc, coût, trait donné, bonus de départ, icône | `media/scripts/generated/characters/character_professions.txt` (Vétéran : `Cost = -8`, `XPBoosts = Aiming=2;Reloading=2`) ; `CharacterProfessionDefinitionScript` ; `CharacterProfession.register` ; `media/lua/client/OptionScreens/CharacterCreationProfession.lua` (points) ; `media/lua/shared/NPCs/MainCreationMethods.lua` (description) ; `media/textures/profession_tailor.png` (icône en fichier libre) |
| Trait réservé au métier | `CharacterTraitDefinition.isFree` ; `CharacterCreationProfession.lua` (`populateTraitList`, `populateBadTraitList`, `removeTrait`) (recherche 09 § B.5) |
| Compétence de mod | `CustomPerks.init` / `parse` / `initLua` ; `GameWindow.initShared`, `Core.ResetLua`, `GameServer.doMinimumInit` ; `PerkFactory.AddPerk` (× 1,5) ; `PerkFactory$Perks.FromString` ; `media/lua/client/XpSystem/ISUI/ISCharacterInfo.lua` ; `ISSkillProgressBar.lua` ; `IsoGameCharacter$XP.savePerk` / `loadPerk` (recherche 09 § A) |
| XP donnée par le serveur, multiplicateurs | `LuaManager$GlobalObject.addXp` / `addXpNoMultiplier` ; `GameServer.addXp` ; `NetworkPlayerManager.update`, `NetworkPlayerAI.syncXp`, `PlayerXpPacket` ; `IsoGameCharacter$XP.AddXP` ; `SandboxOptions$MultiplierConfig` ; `media/lua/shared/Translate/FR/Sandbox.json` (« Utiliser le multiplicateur global ») |
| Livres de compétence | `media/lua/server/XpSystem/XPSystem_SkillBook.lua` ; `media/lua/shared/TimedActions/ISReadABook.lua` (`update`, `doHaloText`, `checkMultiplier`, `new`) ; `Literature.getMaxLevelTrained` ; `media/scripts/generated/items/literature.txt` (`BookHusbandry1`) |
| Objets à lire (imprimés) | `ISReadABook:perform` / `displayPrintMedia` ; `media/lua/client/PZAPI/ui/organisms/PrintMedia.lua` ; `ISInventoryPaneContextMenu.doPrintMediaMenu` (« Inspecter ») ; `RecipeCodeHelper.setPrintMediaInfo` ; `InventoryItem.initialiseItem` (recherche 11 § 3) |
| Objet de départ | `media/lua/shared/Items/SpawnItems.lua` (`OnNewGame`, `if isClient()`) ; `sendAddItemToContainer` (`media/lua/server/ClientCommands.lua`) |
| Butin : choix des listes, chance | `media/lua/server/Items/ProceduralDistributions.lua`, `Distributions.lua` (`min`, `max`, `forceForTiles`, `forceForZones`) ; `ItemPickerJava` (`doRollItemInternal`, `getActualSpawnChance`, `Parse`) ; `media/lua/shared/Sandbox/Apocalypse.lua` (`MementoLootNew`, `LiteratureLootNew`, `SkillBookLoot` = 0,6) |
| Conseils de l'écran de chargement | `GameLoadingState.loadQuickTipList` (recherche 11 § 3) |
| Renommer comme un animal | `media/lua/client/ISUI/Animal/ISAnimalUI.lua` (`renameAnimal`, `ISTextBox`) |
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
| Robes : même maillage, texture du script de modèle, modèle choisi par exemplaire (0.4.2) | `ItemModelRenderer.renderMain` (modèle = `ScriptManager.getModelScript(item.getWorldStaticItem())`, texture = `ModelScript.getTextureName`) ; `InventoryItem.getWorldStaticItem` (lit d'abord `modData.worldStaticModel`), `setWorldStaticModel`, `setWorldScale` ; `media/lua/client/ServerCommands.lua` (`setWorldStaticModel` appelé par le jeu) ; `ModelManager`, `Model`, `AssetManager.load` (un maillage chargé une fois pour toutes les textures) ; `LuaManager$GlobalObject.Render3DItem` (rien pendant le chargement, l'icône si le modèle n'existe pas) (recherche 13) |
| Formes : un sous-dossier de maillages par forme, modèle choisi par exemplaire (0.4.3) | chemins `mesh = DragonBloodline/<forme>/<image>` comme ceux du jeu (`WorldItems/Clothing/…` dans `media/scripts/generated/models_items.txt`) ; `InventoryItem.setWorldStaticModel` ; `ModelManager` (un maillage par chemin : les formes ne partagent pas leurs maillages, d'où leur préchargement) |
| Besoins et soins du dragon (0.5) : comme les animaux du jeu | `media/lua/client/ISUI/Animal/ISAnimalContextMenu.lua` (sous-menu au nom de l'animal, `ISContextMenu:getNew`, `addSubMenu`, viandes filtrées par `getHungerChange() < 0` et `isRotten`, `ISTimedActionQueue.add`) ; `media/lua/shared/TimedActions/Animals/ISFeedAnimalFromHand.lua` (150), `ISPetAnimal.lua` ; `ISAnimalUI.lua` (lignes « nom : valeur », détail selon le niveau) ; `IsoAnimal.petAnimal`, `feedFromHand`, `updateStatsAway` (recherche 08) ; actions sans `complete` : `media/lua/client/Farming/TimedActions/ISPlantInfoAction.lua` (40 actions du jeu) ; `ISBaseTimedAction.lua` |
| Viandes et retrait d'objet par le serveur (0.5) | `media/scripts/generated/items` (`FoodType` Meat, Beef, Poultry, Game, Venison, Sausage, Bacon ; poids, `HungerChange`, étiquette `base:hasmetal` des boîtes ouvertes, lue par `ItemTag.HAS_METAL`) ; `Food.getFoodType`, `getHungerChange`, `isRotten` ; `ItemContainer.getItemWithIDRecursiv`, `getAllEvalRecurse`, `Remove` ; `media/lua/server/ClientCommands.lua` (`getItemWithID`, `Remove`, `sendRemoveItemFromContainer`) |
| Feu sous le dragon, zombie griffé (0.5) | `IsoGridSquare.has(IsoFlagType.burning)` (`media/lua/server/FireFighting/FireFighting.lua`) ; `IsoGameCharacter.Kill` (Umbrella 42.22) |
| Numéros d'objets, étiquette des boîtes (relecture 0.5) | `InventoryItemFactory.CreateItem` (numéros tirés entre 1 233 423 et 2 147 483 645) ; `InventoryItem.hasTag(ItemTag)` et `hasTag(ItemTag[])`, pas de chaîne ; `ItemTag.HAS_METAL` (`base:hasmetal`) |
| Fiche du dragon (0.5) : fiche des animaux, barres des clapiers | `media/lua/client/ISUI/Animal/ISAnimalUI.lua` (avatar 220 × 140, nom souligné, libellés alignés à droite, valeurs à 50 %) ; `ISHutchUI.lua` (`PROGRESS_WIDTH` 200, vert, orange, rouge à 0,7) ; `ISUIElement:drawProgressBar` ; `ISCollapsableWindowJoypad` (manette, `insertNewLineOfButtons`) ; `getPlayerScreenLeft` / `Top` |
| Moodles du dragon (0.5) | `MoodlesUI` (dessinés en Java, trois couches : fond teinté, cadre, motif ; aucune fonction Lua pour en ajouter) ; `UIManager.getMoodleUI` ; `media/ui/Moodles/<taille>/` (tailles 32 à 128, mesurées seulement) ; option « Taille des moodles » (`Core.getOptionMoodleSize`) ; `ISUIElement` (`setConsumeMouseEvents`) |
| Lua du jeu (Kahlua) | `se/krka/kahlua/j2se/MathLib` (`atan2` oui, `random` non) ; `BaseLib` (pas de `next`) ; `stdlib.lua` (`math.min`, `math.max`, `table.sort`) |
| Tags Workshop | `media/WorkshopTags.txt` |
| Vol sans no-clip (0.6) : ce que le no-clip change, ordre d'une image, collisions coupées en selle | `PlayerCheats.set` / `isSet`, `isCheatAllowed` ; `IsoGridSquare.testCollideAdjacent`, `IsoThumpable.TestCollide` ; `IsoWorld.updateWorld` (update, `ResolveContacts`, `postupdate`) puis `IngameState` (`OnTick`) ; `IsoMovingObject.postupdate` (lit `collidable`, ramène à la dernière position) ; `IsoPlayer.checkHitWall` / `checkVaultOver` ; `IsoGameCharacter.updateInternal2` (remet `collidable` à vrai) |
| « % » de Kahlua garde le signe (0.6) | `KahluaThread.primitiveMath` |
| Objets cachés de la liste debug (0.6) | `Item.DoParam` (« Hidden ») ; `Item.isHidden`, `InventoryItem.isHidden` ; `media/lua/client/ISUI/AdminPanel/ISItemsListViewer.lua` ; rien ne le lit dans `InventoryItemFactory.CreateItem`, `Render3DItem` / `WorldItemModelDrawer`, `setWorldStaticModel` |
| Chargement des `.glb` (0.6) | `FileTask_LoadMesh.loadGLTF` → Assimp natif (`Jassimp.importFile`) ; `ImportedStaticMesh.processAiScene` (32 octets par sommet en mémoire) ; pas de Draco, de meshopt ni de `KHR_mesh_quantization` dans la bibliothèque |
| Feu du souffle et serveurs (0.6) | `IsoFireManager.StartFire` → `IsoFire.CanAddFire` : refusé si l'option serveur `NoFire`, ou dans un refuge si `SafehouseAllowFire` est faux |
| Papiers traduits (0.6) | `AtomUIText.updateInternalValues` (`lineHeight + textLeading` par ligne) ; `Translator.getTextMediaEN` (`RM_` seulement) ; `media/lua/shared/Translate/CN/SurvivorNames.json` (noms gardés en anglais) |

### Documentation et outils de la communauté

| Source | Rôle pour ce mod |
|---|---|
| Umbrella — https://github.com/PZ-Umbrella/Umbrella (définitions de l'API Lua, version 42.22.2) | vérifier que chaque fonction du jeu appelée par le mod existe (en 0.4 : `CharacterProfession.register`, `IsoGameCharacter.XP`, événements `AddXP` et `LevelPerk`) |
| pz-scripts-data — https://github.com/PZ-Wiki-Modding/pz-scripts-data, dans PZ-API-Docs — https://github.com/PZ-Wiki-Modding/PZ-API-Docs | vérifier les clés des scripts (trait, métier, objets, modèles, sons) |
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
| « Fletcher: Archery Overhaul » (3813857786), et 3816856700 | 0.4 : compétences ajoutées par un mod (`media/perks.txt`) ; Fletcher : option `MultiplierConfig.<compétence>` contre le plantage du multiplicateur par compétence, livres d'une compétence de mod (`SkillBook`) ; données lues, rien copié (recherche 09 § A.11) |

### Outils

| Outil | Rôle |
|---|---|
| `make_dragon3d.py`, `make_fire.py`, `make_assets.py` | modèles, données, images 2D, textures du feu, sons, icônes, affiche |
| `docs/outils/icones/` : `style_a.py`, `style_b.py`, `style_c.py`, `apercu.py`, `pixlib.py`, `commun.py`, `packread.py`, `measure.py`… | icônes de la 0.4 (trois styles proposés au joueur ; choisis : objets C, métier A), planches de comparaison, mesures des icônes du jeu (recherche 12) |
| `tests/sim_dbl.lua` (+ `tests/fixtures/`) | banc d'essai hors jeu, solo (Lua 5.5) |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu, multijoueur : `lua tests/sim_mp.lua mod/Contents/mods/DragonBloodline/42/media/lua` (options `--seed`, `--latency`, `--jitter`, `--real`, `--only`) ; `--selftest` vérifie le faux réseau lui-même (mod minimal, mod de référence, 20 mutations) ; scénarios j à p pour la 0.4, q pour les robes (0.4.2), r pour les formes (0.4.3 ; `--real`), s pour les besoins (0.5) |
| `tests/sim_lore.lua` | banc d'essai de l'histoire (0.4) : scripts, traductions, icônes et listes du jeu, lettre en solo et en multijoueur, livres avec et sans la compétence |
| `tests/mutations_04.py` | mutations des 0.4 à 0.6 : 263 règles cassées une à une dans une copie (Lua et scripts), 263 attrapées le 2026-12-04 (0.6 : vol sans debug, relecture, journal de test), aucune par une erreur Lua (avant : 243 le 2026-11-29, avec les robes, les formes, les besoins, la relecture de la 0.5 et l'interface du dragon) ; l'outil prend lui-même le chemin absolu du dépôt) |
| `docs/outils/ui/` : `base.swift`, `ui.swift`, `fiche.swift`, `jauges.swift`, `icones.swift`, `main.swift`, `icones_main/main.swift`, `readme_main/main.swift`, `crop.swift`, `fond.swift`, `orient.swift`, `testfont.swift`, `mesure_ui.py`, `planche_sprites.py` | interface de la 0.5 : éléments du jeu redessinés d'après les valeurs lues dans son code (aucune texture copiée), maquettes des fiches et des jauges, icônes des moodles en couches séparées (3 styles ; choisi : « Écailles »), images du README ; police Noto Sans (licence OFL, Google Fonts), pas incluse |
| `docs/outils/formes_dragon.py` | formes des robes (0.4.3) : `generer`, `verifier` (la forme actuelle redonne les 59 `.glb` complets de `make_dragon3d.py` octet pour octet), `controle`, `rendus` (recherche 13 § 9) |
| `docs/outils/leger/` : `versions_legeres.py`, `leger_commun.py`, `blender_decimer.py`, `comparer.py`, `mesurer.py` ; `blender/` | dragon allégé de la 0.6 : `versions_legeres.py` fabrique, applique et vérifie une version (A à D ; livrée : D), `blender_decimer.py` simplifie un maillage dans Blender 5.3 sans fenêtre (`blender -b --factory-startup`), `comparer.py` fait les images côte à côte de la page de choix, `mesurer.py` les tailles et les bancs sur une copie ; `blender/` : les maillages allégés (`.blend`, `_sortie.json`) |
| `robes_def.py` ; `docs/outils/robes/` : `robes.py`, `robes_versions.py`, `rendu.py`, `robes_planches.py`, `forme.py`, `stats_tex.py`, `img.py`, `planche.swift`, `image_readme.py`, `chemins.py` | les quatre robes du jeu (palettes) ; étude des robes : 12 versions peintes, rendus avec la caméra et la lumière du jeu sur fond neutre, mesures des textures, démonstration de forme, image des robes du README (recherche 13) ; `ajuste_photo.py` et la capture d'écran du joueur, qui servaient aux incrustations, ne sont pas dans le dépôt |
| `docs/recherche/outils/` : `disasm.py`, `jd.py`, `xref.py`, `find_ref.py`, `lvt.py` | lire le code du jeu (`projectzomboid.jar`) ; seuls des noms de classes et de méthodes sont cités ici, aucun code du jeu n'est recopié |
| `docs/recherche/outils/` : `api.py`, `inspect_gltf.py`, `render_glb.py`, `xpose.py`, `xscan.py`, `gen_fire.py`, `sim_preview.py`, `pngio.py` | signatures Umbrella, modèles `.glb`, poses des animations du personnage, maquette du feu |
| `docs/outils/dragon_imgs.py` | images du dragon de ce README |
| `docs/outils/` : `png_tools.py`, `gif_writer.py` (copiés du skill `pz-mod-docs` de l'auteur), `ou_ca_se_passe_*.svg` | icônes agrandies, planches, animations APNG, sources des deux schémas |
| Skill `pz-mod-docs` de l'auteur (hors dépôt) : `pz_where.py`, `loot_chance.py`, `pz_map.py`, `anim_check.swift`, `check_readme.py` | où sont tirées les listes de butin (pièces, villes, adresses), chance exacte par meuble, carte de l'histoire, contrôle des animations APNG et de ce README |
| Skill `pz-mod-docs` de l'auteur (hors dépôt) : `check_translations.py`, `kahlua_limits.py`, `references/glossaire-dragon.md` (0.6) | contrôle des 8 dossiers de langue (clés, paramètres, balises, polices du jeu) ; 200 locales au plus par fonction ; termes du mod dans les 6 langues |
| `dev/jdis.py` du dépôt Knox Visitor du même auteur (hors dépôt) | désassembleur des classes du jeu, pour les preuves de la 0.6 (vol sans no-clip, `%`, objets cachés, chargement des `.glb`) |

### Recherches

[docs/recherche/](docs/recherche/README.md) : dragon 3D comme animal du jeu, formats et façons d'afficher un
modèle 3D, modèles de dragons et textures sous licence libre, feu ; multijoueur (05 réseau, 06 vol et
anti-triche, 07 effets) ; pour la 0.4 (2026-11-29) : [08](docs/recherche/08_animaux_du_jeu.md) les animaux du jeu
(caractéristiques, fiche, Élevage, ce qu'un dragon peut en reprendre), [09](docs/recherche/09_competence_et_cout_du_trait.md)
une compétence de mod, l'XP en multijoueur, les livres, le coût des traits et métiers,
[10](docs/recherche/10_dragon_actuel_equilibrage.md) ce que donnait le dragon de la 0.3.2 et les leviers
d'équilibrage, [11](docs/recherche/11_univers_histoire.md) l'univers et les moyens de raconter une histoire en jeu,
[12](docs/recherche/12_icones.md) les icônes (trois styles), [13](docs/recherche/13_robes.md) les robes (12 versions,
rendus comparables, faisabilité, démonstration de forme) et les trois formes de la 0.4.3. [docs/plan_0.4.md](docs/plan_0.4.md) : les choix du
joueur pour la 0.4 et la 0.5 ; [docs/plan_0.5.md](docs/plan_0.5.md) : le plan de la 0.5 (besoins, soins, fiche). [docs/multijoueur.md](docs/multijoueur.md) : le plan de la 0.3, ses écarts et les
ajouts de la 0.4 (§ 11). [docs/modele3d.md](docs/modele3d.md) : conventions du modèle 3D (axes, échelle, rotation).

### Tests en jeu

Version 0.1.0 testée le 2026-11-27 (jeu 42.22.2, solo, `-debug`, triches Invisible et God Mode cochées,
Retro Ray Gun et Plasma Saber aussi chargés) : `~/Zomboid/console.txt` et deux vidéos de l'utilisateur.
Versions 0.2.1 et 0.2.2 testées le 2026-11-28 (jeu 42.22.2, solo, `-debug`, de jour, sans brouillard, les
mêmes mods chargés) : `~/Zomboid/console.txt` et quatre vidéos de l'utilisateur. Version 0.3.1 testée en solo
le 2026-11-28 (même configuration) : `~/Zomboid/console.txt` et l'avis du joueur (aspect du dragon, vol, toits,
incendies). Version 0.3.2 testée en solo le 2026-11-29 (même configuration) : `~/Zomboid/console.txt` et l'avis du
joueur (cavalier visible en vol haut, souffle, incendies). Le multijoueur (0.3.0) n'est pas encore essayé en jeu.
La 0.4, le 2026-11-29, passe le banc solo (`real`), le banc multijoueur
(`--real`, scénarios a à p), le banc de l'histoire et les mutations ; la 0.4.2 (robes) passe les cinq bancs
(solo avec et sans les vraies données, multijoueur `--real` avec le scénario q, `--selftest`, histoire) et 81
mutations sur 81 ; la 0.4.3 (formes) les passe aussi (scénario multijoueur r ; formes vérifiées avec les données du
mod), avec 95 mutations sur 95 ; la 0.5 (besoins, relecture, interface du dragon) aussi (scénarios solo 11 et 12,
scénario multijoueur s), avec 243 mutations sur 243 ; la 0.6 (stabilisation, allègement, langues) aussi, avec 263
mutations sur 263. Des essais en jeu en solo ont suivi pour les 0.4.0, 0.5.0 à 0.5.3 (`console.txt`, captures et avis du
joueur) ; la 0.6 n'est pas encore testée en jeu ⏳. Détail dans [CHANGELOG.md](CHANGELOG.md).

### Droits

© 2026 fb1cc8d3. Tous droits réservés (dépôt privé), sauf le modèle de bocdagla, qui garde sa licence
CC BY. Project Zomboid est un jeu de The Indie Stone ; ce mod n'est pas officiel.
