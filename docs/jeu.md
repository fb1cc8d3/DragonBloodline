# Dragon Bloodline en jeu : tout le détail

Ce document reprend, en détail, tout ce que le [README](../README.fr.md) résume : le métier, votre dragon, ses
robes, l'endurance et le souffle, les soins, la compétence, les menus, les touches et toutes les options. Les
valeurs sont celles des réglages par défaut, lues dans le code du mod (relu pour la version 0.10.26). Ce qui n'a pas encore été vu
en jeu est marqué ⏳ ; la liste complète des essais est dans [essais.md](essais.md).

Les phrases entre « » sont les textes affichés par le jeu, recopiés tels quels (le mod tutoie le joueur en jeu).

## Sommaire

- [Aperçu](#aperçu)
- [Devenir Dragonnier](#devenir-dragonnier)
- [Votre dragon](#votre-dragon)
- [Prendre soin de votre dragon (0.5)](#prendre-soin-de-votre-dragon-05)
- [Le souffle qui cuit (0.9)](#le-souffle-qui-cuit-09)
- [La radio du Creux (0.10)](#la-radio-du-creux-010)
- [La compétence « Dressage de dragon »](#la-compétence--dressage-de-dragon-)
- [Dans le jeu, pas à pas](#dans-le-jeu-pas-à-pas)
- [Questions fréquentes](#questions-fréquentes)

Où passent les dragons sauvages et où trouver les objets de l'histoire : [ou-trouver.md](ou-trouver.md).
L'histoire : [histoire.md](histoire.md). Le fonctionnement technique : [technique.md](technique.md).

## Aperçu

| | Quoi | Ce que c'est |
|---|---|---|
| <img src="images/icone_metier_dragonnier.png" width="64" alt="Icône du métier : tête de dragon grise de profil, gueule ouverte"> | **Dragonnier** (un métier, nouveau en 0.4) | métier à choisir à la création du personnage (coûte 8 points, comme Vétéran) : seul moyen d'avoir un dragon |
| <img src="images/icone_trait_dragonnier.png" width="72" alt="Icône du trait : tête de dragon rouge en pixel art"> | **Présenté au Creux** (un trait) | donné par le métier Dragonnier : les dragons ne vous attaquent pas, et votre dragon vous reconnaît (s'appelait « Lignée de dragonniers » avant la 0.4) |
| <img src="images/icone_mod.png" width="64" alt="Icône du mod : petit dragon rouge en vol"> | **Le dragon** (une créature, pas un objet) | dragon rouge de 8 cases d'envergure, avec une selle ; sauvage, ou **le vôtre**, avec un nom |
| | **Dressage de dragon** (une compétence, nouveau en 0.4) | de 0 à 10, dans la fenêtre des compétences : chaque niveau débloque l'altitude, la vitesse, le souffle… |
| <img src="images/icone_lettre_meme.png" width="64" alt="Icône : lettre pliée fermée par un cachet de cire à la flamme"> | **Lettre de Mémé** et 19 autres objets | papiers à lire, livres, cassette, sifflet, écailles, onguents… à trouver ou à fabriquer dans le comté : voir [histoire.md](histoire.md) |

<img src="images/vol_dragon.png" width="400" alt="Animation : le dragon rouille sellé, à la peau écaillée, bat des ailes en vol">

*Le cycle de vol (20 images, 12 par seconde comme dans le jeu). Rendu des modèles du mod avec l'angle de caméra du
jeu, sans son éclairage : ce n'est pas une capture en jeu. Dragon de bocdagla (CC BY), nouvelle texture peinte
(0.3.1), selle ajoutée, queue et cou animés.*

<img src="images/rendu_dragon.png" width="480" alt="Dragon couleur rouille posé, peau écaillée, ailes veinées basses, selle de cuir patinée sur le dos">

*Le dragon posé, avec sa selle (tapis, siège en cuir, sangles, étriers, sacoches). Même crédit.*

<details><summary>Plus d'images</summary>

<img src="images/attaque_dragon.png" width="400" alt="Animation : le dragon se cabre ailes levées et frappe des griffes">

*L'attaque (jouée une fois en jeu, ici en boucle).*

<img src="images/sprites_2d.png" width="720" alt="Planche de huit images du dragon en vol vu dans huit directions">

*Images 2D de secours, utilisées quand l'option du jeu « Affichage des objets 3D » est décochée : 8 directions (est,
sud-est, sud, sud-ouest / ouest, nord-ouest, nord, nord-est).*

<img src="images/vol_2d.png" width="360" alt="Animation : le dragon en 2D vient vers le spectateur en battant des ailes">

*Le vol en images 2D de secours, direction sud-est, au rythme du jeu.*

<img src="../apercu_dragon3d.png" width="720" alt="Planche de toutes les animations du dragon 3D et gros plans de la selle">

*Les animations (vol et repos : une image sur deux ; plané, décollage, attaque) et la selle de près, avec le maillage
complet de `make_dragon3d.py`, celui que le mod livre (la 0.6.0 livrait un maillage allégé, retiré en 0.6.1 : voir
« Le dragon allégé » dans [technique.md](technique.md#le-dragon-allégé-livré-en-060-retiré-en-061)).*

<img src="../apercu_feu.png" width="480" alt="Textures du souffle de feu sur fond de nuit et de jour">

*Les textures du souffle de feu (planche de développement, pas l'effet en jeu), de nuit en haut et de jour en bas.
Toutes faites par le mod, sans ressource de tiers.*

*Images du dragon : « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), licence
CC BY ; modifié pour ce mod. Icônes du métier et des objets de l'histoire : dessinées pixel par pixel par les scripts
du dépôt (`docs/outils/icones/`), choisies par le joueur sur une page de variantes (0.4).*

</details>

## Devenir Dragonnier

À la création du personnage, choisissez le métier **Dragonnier** (icône : tête de dragon grise). Il coûte
**8 points**, comme Vétéran. Description en jeu : « Ta famille garde des dragons dans les gouffres du comté depuis
plus de deux siècles. Tu as été présenté au Creux à sept ans : tu connais le sifflet, la selle et le feu. Tu
commences avec une lettre de ta grand-mère. »

Ce que le métier donne :

| Quoi | Détail |
|---|---|
| Trait **Présenté au Creux** | « Tu as été présenté aux dragons du Creux quand tu avais sept ans. Tu connais le sifflet de ta famille : un dragon viendra, et il te portera. Les dragons ne t'attaquent pas. Les autres n'ont pas cette chance. » Il vient avec le métier : on ne peut ni l'enlever ni le prendre seul |
| **Dressage de dragon** +2 | vous commencez au niveau 2 (voir [la compétence](#la-compétence--dressage-de-dragon-)) |
| **Élevage** +1 | la compétence du jeu |
| **Lettre de Mémé** | dans votre inventaire dès le départ ; elle cite le nom de votre dragon |
| **Votre dragon** | créé à son nid, avec un nom tiré au hasard (voir [Votre dragon](#votre-dragon)) |

**Changement de la 0.4** : jusqu'à la 0.3, le trait (« Lignée de dragonniers ») se prenait seul pour 4 points.
C'était trop bon marché pour ce qu'il donne : il est maintenant réservé au métier. Les **personnages créés avant**
gardent leur trait (même identifiant) et, à leur première partie en 0.4, reçoivent une fois le niveau 2 de Dressage
de dragon, la Lettre de Mémé (dans la minute de jeu qui suit) et leur propre dragon (celui de la famille qu'ils
montaient, s'il y en avait un).

Quatre secondes après la création d'un Dragonnier, un rappel s'affiche une fois : « Dragonnier : flèche gauche ou
clic droit pour siffler ton dragon » (ou la touche choisie dans les Options, 0.10.28). Le métier ne s'obtient pas en cours de partie ; le trait peut être ajouté en
mode debug (*Stats du joueur* > *Ajouter un trait* ⏳ non essayé avec ce trait).

Sans le trait, impossible d'appeler ou de monter un dragon : « Seuls les Dragonniers, présentés au Creux, peuvent
monter un dragon ». En multijoueur, n'importe qui peut monter **derrière** un Dragonnier (à partir de son niveau 4,
et d'un lien de 60 avec son dragon depuis la 0.5).

## Votre dragon

Chaque Dragonnier a **un dragon à lui**, qui ne disparaît jamais (nouveau en 0.4).

- **Son nom** est tiré au hasard parmi 30 (Vieille-Rouille, Suie, Braise, Gnôle, Mabel, Boone…), dans la langue de
  chaque joueur (en chinois : en anglais, pour que la Lettre de Mémé, restée en anglais, puisse l'écrire).
  **Renommer** : clic droit près de votre dragon posé > « Renommer ton dragon », de 1 à 30 caractères (sans « < » ni
  « > »). Réponse : « Ton dragon a un nouveau nom ».
- **Son nid** : quand il repart, il rentre à son nid, à 100 cases de l'endroit où vous avez reçu votre dragon (un
  point invisible : rien n'est dessiné sur la carte), et il y reste jusqu'au prochain appel. Il s'y repose.
- **L'appel** : il vient de son nid, ou d'où il vole s'il est plus près, en partant de 100 cases au plus (une
  dizaine de secondes). Il se pose à votre étage, 2 à 5 cases devant vous (dehors, au sol, si vous êtes entré dans un
  bâtiment entre-temps ; 0.10.24), et attend 7 min 30 (2 heures de jeu ;
  jamais moins d'une minute réelle, même avec des jours très courts : 0.10.28) qu'on le monte, puis rentre au nid. En multijoueur, si vous quittez la partie avant son arrivée, il rentre au nid
  (0.10.15 : il allait attendre près d'un autre joueur, qui n'en pouvait rien faire) ; revenu après une coupure, vous
  restez celui qui l'a appelé.
- **Vous seul** le montez : un autre Dragonnier voit « Ce n'est pas ton dragon ». Les **dragons sauvages ne se
  montent plus** : « Une bête du Creux te laisse passer. Elle ne porte que celui qu'elle a choisi. »
- En multijoueur, il appartient à votre **compte** : si votre personnage meurt et que vous recréez un Dragonnier
  avec le même compte, vous retrouvez le même dragon. En solo, il y a un dragon par partie.
- En selle, un petit texte au-dessus de votre personnage donne son nom, sa robe, son endurance et ses souffles :
  « Vieille-Rouille (Rouille des collines)  -  endurance 73 %  -  feu 2/3 » (en rouge orangé sous 25 % ou épuisé,
  avec « épuisé »). Depuis la 0.5, il dit aussi ce qui ne va pas : « a faim » ou « affamé », « blessé », « nerveux »
  (en rouge orangé seulement ce qui est grave), et une colonne de **moodles du dragon** s'ajoute à côté des vôtres
  (voir [Prendre soin de votre dragon](#prendre-soin-de-votre-dragon-05)).

<img src="images/ou_ca_se_passe_appel.png" width="560" alt="Schéma vu de dessus, à l'échelle : votre dragon vient de son nid, à 100 cases au plus, et se pose devant vous ; loupe sur la distance de 4,5 cases pour monter">

### Sa robe et sa forme (0.4.2, 0.4.3)

Chaque dragon, **le vôtre comme les sauvages**, reçoit à sa création une **robe** tirée au hasard : ses couleurs,
sa **forme** (depuis la 0.4.3) et un petit avantage, parfois avec un défaut.

<img src="images/formes_vol.png" width="860" alt="Les quatre dragons sellés en vol, à la même échelle, sur fond gris : de gauche à droite la Rouille des collines (forme habituelle), le Noir de gouffre massif aux cornes de buffle, le Gris de rivière élancé au long cou et aux longues ailes, la Pie calcaire vieux bélier aux cornes enroulées">

<img src="images/formes_sol.png" width="860" alt="Les quatre dragons sellés posés, à la même échelle, sur fond gris : Rouille, Noir massif plus haut et plus épais, Gris élancé à la longue queue, Pie au bélier à collerette">

*De gauche à droite : Rouille des collines, Noir de gouffre (massif), Gris de rivière (élancé), Pie calcaire (vieux
bélier), à la même échelle, en vol plané et posés ; caméra et lumière des objets 3D du jeu, fond neutre.*

<img src="images/robes.png" width="720" alt="Les quatre robes du dragon côte à côte, rendues sur fond neutre">

*Les quatre robes (étude de la 0.4.2, [recherche 13](recherche/13_robes.md)).*

| Robe | Chance | Forme | Ce qu'elle change (réglages par défaut) |
|---|---|---|---|
| **Rouille des collines** | 40 % | la forme habituelle | l'endurance baisse **20 % moins vite** (consommation × 0,8 : 5 min de vol au niveau 0 deviennent 6 min 15) |
| **Noir de gouffre** | 30 % | **Massif des gouffres** : corps épais, cou court, cornes de buffle, 12 % plus grand (envergure 8,8 cases) | souffle : **portée + 15 %** (8 → 9,2 cases au sol, + 0,92 par étage) et **un zombie de plus** (7 au lieu de 6) ; endurance **10 % plus courte** (5 min → 4 min 30) |
| **Gris de rivière** | 25 % | **Élancé** : cou et queue de héron, ailes longues (envergure 9 cases) | **vitesse de vol + 15 %** (7 → 8,05 cases/s ; au niveau 8 en course : 12,6 → 14,5) ; endurance **10 % plus courte** |
| **Pie calcaire** | 5 % (rare) | **Vieux bélier** : cornes enroulées, collerette | **4 souffles d'avance** au lieu de 3 (une charge de plus que l'option « Souffles d'avance ») |

Chaque robe a aussi un **caractère**, qui joue sur les besoins (voir [plus bas](#ce-qui-monte-ce-qui-baisse)).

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
  et la forme habituelle, **sans aucun effet de robe**, comme en 0.4.1. Leurs écailles de mue (caresse, reposoirs,
  cueillette) sont alors aussi de la Rouille (0.10.19 : elles suivaient avant la robe tirée au sort).
- Partie d'avant la 0.4.2 : votre dragon et les dragons sauvages déjà là deviennent des Rouilles (votre dragon ne
  change pas de couleur).
- Sans l'option du jeu « Affichage des objets 3D » (images 2D de secours), chaque dragon a les images 2D de sa robe
  et de sa forme (0.4.3 ; en 0.4.2, tous étaient dessinés en Rouille).

### L'endurance

Votre dragon se fatigue en vol (nouveau en 0.4). Durées réelles, réglages par défaut :

| Ce qui se passe | Valeur |
|---|---|
| Vol de croisière | plein → vide en 5 min au niveau 0 de Dressage ; la consommation baisse de 4 % par niveau (niveau 2 : ≈ 5 min 25 ; niveau 10 : ≈ 9 min 15, avec le bonus du niveau 9) |
| Montée, ou vol avec la touche de course | consommation × 2 |
| Chaque souffle de feu | − 5 % |
| À 25 % | « Ton dragon fatigue : pose-toi bientôt » |
| À 0 % | « Ton dragon est épuisé : il descend se poser » : il descend tout seul jusqu'au sol, et ne remonte plus (sauf pour passer un toit) |
| Repos | posé (même avec vous en selle) ou au nid : vide → plein en 2 min |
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

## Prendre soin de votre dragon (0.5)

<img src="images/soins_fiche.png" width="600" alt="La fiche du dragon, fenêtre sombre du jeu : à gauche l'image du dragon noir massif ; à droite son nom, Suie, sa robe Noir de gouffre et sa forme Massif des gouffres, cinq barres (Lien Fidèle 62 en vert, Satiété A faim 38 % en orange, Santé En pleine forme 85 %, Calme Agité 55 %, Endurance Reposé 80 % en vert, avec de petits crans), trois cases de souffle dont deux pleines, le niveau de Dressage du cavalier et le caractère Ombrageux, et les boutons Renommer et Nourrir">

*La fiche de votre dragon (Info), lue par un cavalier de niveau 5. Image dessinée par les scripts du dépôt avec les
textes et les couleurs du mod, sur un fond neutre (`docs/outils/ui/`).*

Votre dragon a des **besoins**, comme les animaux du jeu : un **lien** avec vous, la **faim**, la **santé** et
l'**humeur**. C'est le serveur qui les tient (en solo, votre jeu) ; les dragons sauvages n'en ont pas. Vous les voyez
sur sa **fiche**, et en vol dans une colonne de **moodles** du dragon, à côté des vôtres.

### Ce qui monte, ce qui baisse

Valeurs par défaut (options de partie « Faim », « Blessures », « Lien », « Humeur ») :

| Besoin | Monte | Baisse | Ce que ça change |
|---|---|---|---|
| **Lien** (0-100 ; départ 30 ; dragon d'une partie d'avant la 0.5 : 60) | le nourrir : jusqu'à +3, au prorata de la faim retirée (+3 pour 0,1 de faim ou plus, un poulet entier ; +1,2 pour un steak ; presque rien pour un lardon) ; le caresser +2 (une fois par heure de jeu) ; +1 toutes les 2 minutes de vol ensemble ; +1 par souffle qui brûle des zombies | affamé −1 par heure de jeu (pas au nid) ; jamais vu depuis 3 jours de jeu −1 par jour ; blessé par **ses propres** flammes −2 (un feu de camp ou le Molotov d'un autre : il est blessé, mais ne vous en veut pas) | **< 20** : il ne vient qu'une fois sur deux au sifflet (« Ton dragon ne répond pas au sifflet ») ; **≥ 40** : endurance qui baisse 10 % moins vite ; **≥ 60** : il accepte un passager (avec le niveau 4) ; **≥ 80** : il arrive deux fois plus vite à l'appel et **vous défend** : il griffe un zombie collé à vous toutes les 3 s, quand vous êtes en selle au sol, ou à pied à 2 cases au plus de lui posé |
| **Faim** (0 repu - 1) | +0,33 par jour de jeu ; +0,02 par minute de vol ; +0,01 par souffle ; **au nid, il chasse un peu seul** : sa faim n'y dépasse jamais 0,5 (revenu affamé, il redescend à 0,5) | le nourrir de viande | **> 0,5** : endurance au plus 75 % ; **> 0,8** (affamé) : il ne crache plus de feu, ne décolle plus, perd du lien et de la santé (pas au nid) |
| **Santé** (0-1) | repos (posé sans zombie autour, ou au nid) +0,1 par heure de jeu, × 1,5 s'il est repu | posé, **en temps réel** : −1/600 par seconde et par zombie collé à lui (5 zombies : de pleine santé à 0 en 2 minutes réelles) ; −0,02 par seconde sur un feu ; affamé −0,05 par heure de jeu | **< 0,5** (blessé) : vitesse et endurance −20 % ; **à 0** : il s'enfuit à son nid (s'il porte quelqu'un en l'air, il se pose d'abord) et ne vient plus pendant 12 heures de jeu, puis revient avec 0,3 de santé et calmé par le repos (option « Le dragon peut mourir », décochée par défaut ; cochée, il meurt à 0, et votre prochain appel en fait venir un nouveau) |
| **Humeur** (stress 0-100) | posé, **en temps réel** : +0,04 par seconde et par zombie à moins de 6 cases (10 zombies : nerveux, au-dessus de 60, en 2 min 30 réelles) ; chaque blessure (+2 pour 0,05 de santé perdue) ; faim > 0,5 +1 par heure de jeu ; vous absent depuis plus d'un jour +1 par heure | repos −5 par heure de jeu ; caresse −10 ; nourriture jusqu'à −5 (au prorata, comme le lien) | **> 60** : il vient deux fois moins vite ; **> 80** : « Ton dragon est trop nerveux pour être monté », tant qu'elle dépasse 80, puis encore 10 minutes de jeu. Après une longue absence, elle peut mettre des heures à redescendre seule : une caresse par heure et un repas l'accélèrent |

**Deux horloges.** Ce qui dure (faim, lien, absence, repos, les 10 minutes qui suivent la nervosité) suit le **temps de jeu**,
une fois par minute de jeu : le temps passé au nid est rattrapé à votre retour, par heures, au calme (les zombies
présents à ce moment-là ne comptent pas pour les heures d'avant). Ce qui se passe sous vos yeux quand il est posé
(zombies collés, zombies autour, feux sous lui) suit le **temps réel**, deux fois par seconde : un combat dure le
même temps quelle que soit la durée des journées de votre partie.

**Quand vous n'êtes pas là (multijoueur).** Déconnecté, votre dragon est **figé** : pas de faim, pas de blessure,
pas d'absence ; s'il s'était enfui au nid, ses 12 heures attendent votre retour. Le temps d'un serveur resté vide ne
compte pas non plus. En solo, le temps ne passe que quand vous jouez.

**Le caractère de sa robe** : Rouille des collines *calme* (son stress monte 30 % moins vite), Noir de gouffre
*ombrageux* (× 1,5, mais × 0,8 la nuit, de 21 h à 6 h), Gris de rivière *docile* (lien gagné × 1,5), Pie calcaire
*robuste* (santé regagnée × 2). Option « Robes » décochée : aucun caractère.

### Le menu

Clic droit près de votre dragon (à 12 cases au plus, posé ou en train d'arriver) > un sous-menu à son nom :

| Entrée | Ce qu'elle fait | Grisée si (raison dans l'info-bulle) |
|---|---|---|
| Info | ouvre la **fiche du dragon** | à pied, à plus de 5 cases de votre dragon (0.6) |
| Caresser | une action d'environ 3 s : lien +2, humeur −10, +2 XP de Dressage ; une fois par heure de jeu ; parfois une écaille de mue (0.9) | il vole (« Le dragon doit être posé »), vous êtes à plus de 3 cases, déjà caressé (« reviens dans une heure ») |
| Nourrir > *les viandes de votre inventaire* (une ligne par sorte et par état : cru, cuit, congelé ; les favoris en dernier) | une action d'environ 3 s, avec le bruit du jeu quand on nourrit un animal : le serveur retire la viande ; faim − sa valeur ; lien, humeur et XP au prorata (gain plein pour 0,1 de faim : lien +3, humeur −5, +2 XP) ; sur un serveur, un repas toutes les 2,5 s en moyenne (« Laisse-le avaler ! ») | il vole, trop loin, pas de viande (crue ou cuite, pas pourrie), il n'a pas faim (moins de 5 %) |
| Soigner > *les onguents du Creux de votre inventaire* (0.9) | une action d'environ 3 s : cataplasme +0,25 de santé, onguent au saindoux +0,15 (un usage sur trois), fumée de camomille humeur −20 ; lien +1, +1 XP | il vole, trop loin, aucun onguent (« Aucun onguent du Creux sur toi »), pas blessé (« Ton dragon n'est pas blessé »), déjà calme (« Ton dragon est déjà calme »), trop tôt (« Trop tôt : laisse agir le dernier soin ») |
| Faire cuire du coke (8 charbons pour 4) (0.9) | une action d'environ 3 s : 8 charbons de bois de votre inventaire deviennent 4 cokes ; une charge de souffle | il vole, trop loin, moins de 8 charbons (« Il te faut 8 charbons de bois »), avant le niveau 2, affamé ; absente si l'option *Souffle de cokerie* est décochée |
| Renommer ton dragon (*robe*) | comme en 0.4 (voir [Votre dragon](#votre-dragon)) | il vole ; vous êtes à plus de 8 cases (« Approche-toi du dragon » : au-delà, le serveur refuserait le nom) |

**Le dragon d'un autre** (option « Nourrir le dragon d'un autre », multijoueur, décochée par défaut) : clic droit
près du dragon posé d'un autre dragonnier > *Dragon d'un autre (sa robe)* > **Info** (seulement sa robe et sa
forme : ses besoins ne vont qu'à son dragonnier), **Nourrir** et **Soigner** (0.9). Vous gagnez votre propre lien avec lui (en partant
de 0), sans XP de Dressage ; seul son dragonnier peut le caresser, le monter et le renommer.

**Quelles viandes** : tout objet du jeu de type viande (`FoodType` Meat, Beef, Poultry, Game, Venison, Sausage,
Bacon : steak, bœuf, porc, poulet, dinde, lapin, gibier, saucisses, bacon…), cru ou cuit, **pas pourri**, pas en
boîte. Sa valeur est celle du jeu (ce qu'elle nourrit un survivant, qui suit ce qu'il reste d'un morceau entamé),
divisée par 10 : un steak −0,04, un morceau de bœuf (0,5 kg) −0,08, un poulet entier −0,16, une dinde entière −0,22.
Il lui faut donc environ 0,33 par jour (≈ 1,5 à 2,5 kg de viande), plus s'il vole beaucoup : l'option « Faim de ton
dragon » règle ce rythme (0 = jamais faim). Les grosses pièces rapportent donc plus de lien que les petites.

### La fiche du dragon

Clic droit > *son nom* > **Info** (aussi en selle). Comme la fiche des animaux du jeu, avec des barres (celles de la
fenêtre des clapiers) :

- **à gauche**, son image ; **à droite**, son nom souligné, sa robe et sa forme, puis cinq barres : **Lien**,
  **Satiété**, **Santé**, **Calme** (pas avec l'option « Humeur » décochée) et **Endurance**. Vert quand tout va
  bien, orange quand ça commence à poser problème (lien sous 40, faim, blessé, agité, endurance sous 50 %), rouge
  quand c'est grave (lien sous 20, affamé, santé sous 0,2, plus de 80 de stress ou trop nerveux, à bout de souffle) ;
- **Souffle** : une case orange par charge (grisées quand il ne peut pas cracher de feu) ; **Cavalier** : votre
  niveau de Dressage ; **État** en rouge s'il s'est enfui ou s'il est trop nerveux ;
- **ce que vous en savez dépend de votre niveau**, comme pour les animaux : sous le niveau 3, un mot (« Familier »,
  « A faim », « Blessé », « Agité ») et des barres par quarts ; à partir du niveau 3, les chiffres ; à partir du
  niveau 5, de petits crans aux paliers (lien 20, 40, 60, 80 ; faim 0,5 et 0,8…) et le **caractère** de sa robe ;
  les cases du souffle à partir du niveau 2 ;
- boutons **Renommer** et **Nourrir** (un petit menu de vos viandes), grisés avec la même raison que le menu ; la
  fenêtre se ferme quand vous vous éloignez à plus de 5 cases (35 en selle) ; à la manette, B la ferme (0.6 : la
  manette reprend la main sur le jeu), et le menu et la fenêtre de ces deux boutons se commandent aussi (0.10.26). À pied, « Info » est grisé à plus de 5 cases de votre dragon (0.6).

### En vol : ses moodles et la ligne au-dessus de vous

<img src="images/soins_moodles.png" width="760" alt="Les huit icônes des moodles du dragon en forme d'écaille : tête (souffle), aile essoufflée orange, viande sur fond rouge sombre (affamé), cœur brisé orange (blessé), œil jaune (nerveux), selle barrée rouge (trop nerveux), cœur vert (fidèle), nid rouge sombre (au nid). Dessous, la colonne en vol à taille réelle avec le nom Suie, la tête avec l'onglet 0/3 grisé, l'aile, la viande avec une flèche rouge et sa bulle d'aide, et le cœur vert ; à droite, la ligne au-dessus du cavalier : Suie (Noir de gouffre), puis endurance 18 %, pas de feu, affamé en rouge orangé">

*Les moodles du dragon (style « Écailles ») et la ligne au-dessus du cavalier. Mêmes scripts, fond neutre.*

- **Une colonne de moodles du dragon**, à gauche de ceux de votre personnage, son nom au-dessus. Toujours en premier,
  **sa tête** (couleur de sa robe), avec un onglet « 2/3 » pour ses souffles (gris quand il ne peut pas cracher de
  feu). Puis, **seulement ce qui pose problème**, toujours dans le même ordre : endurance (essoufflé, très essoufflé,
  à bout de souffle), faim (a faim, affamé), blessure (trois degrés), nervosité (agité, trop nerveux), et son lien
  (fidèle ou inséparable en vert, méfiant en jaune). Les fonds suivent les couleurs des moodles du jeu, du jaune au
  rouge sombre, ou celles que vous avez choisies dans ses options (couleurs « bon » et « mauvais »). S'il s'est enfui
  au nid, un seul moodle : **Au nid**, avec les heures avant son retour.
- Un moodle qui **apparaît ou empire** tremble une seconde, a une flèche rouge 3 s (de la couleur « mauvais » choisie)
  et montre sa **bulle d'aide** 4 s (pratique à la manette) ; à la souris, la bulle s'ouvre au survol. Exemple de
  bulle : « Affamé : Il ne crache plus de feu et refuse de décoller. Nourris-le de viande, au sol. » La colonne
  n'occupe que la place de ses icônes (0.5.1) : ailleurs, les clics vont au monde comme d'habitude. En 0.5.0, son
  cadre invisible couvrait tout l'écran et prenait les clics gauches (le jeu donne d'abord un clic à l'élément
  d'interface sous la souris : `UIManager.updateMouseButtons` → `onConsumeMouseButtonDown`).
- **Quand** : toujours en selle ; à pied, seulement si quelque chose est grave (rouge) ou s'il s'est enfui ; jamais
  pour un passager. Elle suit l'option du jeu « Taille des moodles » (32 à 128 px ; « selon la police » : 48 px en
  1x, 64 px en 2x).
- **La ligne au-dessus du cavalier** : « Suie (Noir de gouffre)  -  endurance 80 %  -  feu 2/3 », puis ce qui ne va
  pas (« a faim », « blessé », « nerveux »…) ; en **rouge orangé** seulement ce qui est grave : endurance basse ou
  épuisé, « pas de feu », affamé, blessé, très nerveux. Chaque morceau a sa couleur et une ombre, lisible sur la
  neige comme la nuit.

### Options des soins

« Faim de ton dragon », « Blessures de ton dragon », « Lien avec ton dragon » (0 à 10, défaut 1), « Le dragon peut
mourir » (non), « Humeur de ton dragon » (oui), « Nourrir le dragon d'un autre » (non) ; depuis la 0.9, « Souffle de
cokerie », « Écailles de mue », « Reposoirs des sauvages », « Le sifflet attire les sauvages » et « Saut en
parachute (Knox Parachute) » : détail dans
[Options de partie](#options-de-partie-page--lignée-du-dragon-). La fiche et les moodles n'ont pas d'option : ils
suivent la « Taille des moodles » et la police du jeu.

Le fonctionnement technique de la fiche, des moodles et des soins est dans
[technique.md](technique.md#fiche-moodles-soins-05) ; leurs limites dans
[technique.md](technique.md#limites-connues) ; le code du jeu lu pour eux dans
[sources.md](sources.md#code-du-jeu-lu-pour-les-soins-05).

## Le souffle qui cuit (0.9)

Le feu de votre dragon sert aussi d'outil, comme pour les familles du Creux. Rien de tout cela ne vient en ville :
ce sont des gestes de ferme et de bois.

### Le coke

À pied, près de votre dragon posé, clic droit > *son nom* > **Faire cuire du coke (8 charbons pour 4)**. Huit
charbons de bois de votre inventaire (sacs compris, sauf ceux en favori) deviennent quatre cokes,
le rendement du four à dôme du jeu. Il faut le niveau 2 du Dressage (le souffle) et un dragon pas affamé. Une cuisson
coûte une charge de souffle, 5 % d'endurance et la faim d'un souffle, et donne +2 XP de Dressage. Le jet est court et
bas, devant la gueule : il n'allume rien. « Ton dragon cuit le charbon : 4 cokes ».

### Les écailles de mue

Une écaille par robe : *Écaille de mue (Rouille des collines)*, *(Noir de gouffre)*, *(Gris de rivière)*, *(Pie
calcaire)*, « Grande comme une main, dure comme de la corne, chaude au soleil ». Un souvenir, et une matière pour les
autres mods.

| Où | Quand |
|---|---|
| votre dragon | quand vous le caressez, s'il a un lien d'au moins 40 et au moins la moitié de sa santé : 1 fois sur 5, une par jour de jeu au plus (deux avec un lien de 80). « Ton dragon gronde doucement. Une écaille de mue tombe » |
| la cueillette | très rarement, dans les bois et les champs (catégorie des objets anciens, comme la pièce d'or du jeu), jamais en ville ni sur les routes (tenu depuis la 0.10.1) ; pas la Pie calcaire ; seulement s'il y a des dragons sauvages |
| les reposoirs des sauvages | voir plus bas |

### Les onguents du Creux

Trois recettes, que tout le monde peut faire sans les apprendre (menu d'artisanat du jeu, catégorie Médical). Elles
ne servent qu'aux dragons.

| Recette | Ingrédients | Effet |
|---|---|---|
| Préparer un cataplasme d'argile du Creux (Premiers soins 3) | mortier et pilon (gardés), 1 argile, 3 consoudes fraîches ou séchées | +0,25 de santé |
| Préparer un onguent au saindoux | mortier et pilon (gardés), 1 saindoux, 2 consoudes ou plantains, 1 jarre d'argile cuite | +0,15 de santé, trois fois ; la jarre revient vide |
| Préparer une fumée de camomille | 3 camomilles séchées, 1 charbon de bois, un bol (gardé) | humeur −20, nervosité deux fois plus courte |

Donnez-les par clic droit > *son nom* > **Soigner** : 2 heures de jeu entre deux soins qui guérissent, 1 heure entre
deux fumées. Chaque soin donne +1 de lien et +1 XP de Dressage (sur votre propre dragon), et un soin qui guérit le
calme un peu. « Tu panses ses plaies. Il se laisse faire » ; « La fumée de camomille le calme ».

### Le sifflet du Creux

Un petit sifflet d'os à deux trous, une encoche par génération. Le Dragonnier reçoit celui de sa famille avec la
Lettre de Mémé ; un Dragonnier d'avant la 0.9 le reçoit dans la minute qui suit sa connexion. D'autres dorment dans
les vieilles maisons ([ou-trouver.md](ou-trouver.md)).

Clic droit sur le sifflet > **Siffler** :

- **Dragonnier** : appelle votre dragon, comme la touche d'appel (dehors seulement).
- **Survivant jamais présenté** : le sifflet s'entend autour de vous. Si l'option *Le sifflet attire les sauvages* le
  permet (par défaut : en solo seulement), que vous êtes dehors et que la chance d'attaque n'est pas 0, un dragon
  sauvage vient piquer sur vous, une fois par jour de jeu au plus. Sinon : « Rien ne répond ».

### Le saut en parachute (avec Knox Parachute)

Avec le mod Knox Parachute du même auteur et un parachute plié sur le dos, la touche d'appel en vol (ou clic droit >
**Sauter (parachute)**, à la place de *Descendre du dragon*) vous fait sauter, à 3 étages au moins au-dessus du sol
(« Trop bas pour sauter : monte encore »). Au-dessus d'une tour, les 3 étages se comptent depuis son toit, et depuis
le faîte d'un toit en pente (0.10.18 : depuis l'étage 7 au plus ; au-dessus d'un toit plus haut, Knox Parachute, qui
ne s'ouvre seul qu'à 2 étages de vide, pouvait ne pas s'ouvrir). « Tu sautes ! » : la voile s'ouvre comme pour toute chute avec Knox
Parachute, et votre dragon rentre à son nid (s'il porte un passager, il se pose d'abord doucement). Sans parachute,
ou sans le mod, rien ne change : « Pose-toi d'abord (descends jusqu'au sol) ». Posé sur l'eau (Knox Parachute ne
cherche la terre qu'à 8 cases sous la voile), vous êtes mené à la rive la plus proche par bonds de 10 cases, comme
après une descente de selle sur l'eau ; de même si la partie s'est coupée pendant la descente (0.10.17 : vous restiez
sur l'eau, sans pouvoir bouger).

### Les reposoirs des sauvages

Un dragon sauvage qui s'est posé et repart calmement laisse, une fois sur trois, un ou deux os (crâne de cerf, gros
os, crâne de vache) là où il s'est posé, et une fois sur quatre de plus, une écaille de sa robe. Jamais en ville ni
dans un parc de mobile homes, jamais deux à moins de 40 cases en 3 jours de jeu.

### Le tertre

Avec l'option *Le dragon peut mourir* : quand votre dragon meurt, « Six pierres en tertre, là où il est tombé : le
Creux s'en souviendra ». Dressez le cairn de pierres du jeu à moins de 3 cases de là où il est tombé, dans les 30 jours
de jeu : « Le tertre est dressé. Le prochain dragon du Creux le saura ». Le dragon suivant commence au lien 40 au lieu
de 30.

## La radio du Creux (0.10)

Option de partie *La radio du Creux* (cochée). Tout vient du serveur (ou de votre jeu en solo) : en multijoueur, tous
les joueurs entendent la même chose, dans la langue du serveur (en anglais s'il n'a pas la traduction).

- **La fréquence des familles, 27,2 MHz.** Les radios qui y descendent : talkie-walkie Premium Technologies,
  tactique ou de l'Armée américaine, poste radio nomade de l'Armée américaine, radioamateurs (Premium Technologies,
  de l'Armée américaine, artisanal). Pas les postes FM ni les talkie-walkies Toys-R-Mine, ValuTech et artisanal.
  Allumez la radio, réglez 27,2 MHz : un vieil homme des familles du Creux y parle pendant les dix premiers jours de
  la partie. Les trois premiers jours, il donne des nouvelles toutes les deux heures, de 6 h à 22 h ; les quatre
  suivants, il lit le nom des familles (le premier de ces jours, il commence par « Je vais lire les noms », les
  autres par « Comme hier » ; 0.10.19 : il disait « Comme hier » dès le premier jour) ; ensuite on n'entend plus que son sifflet, toutes les trois heures (7 h, 10 h,
  13 h, 16 h, 19 h, 22 h) ; à partir du jour 10, plus rien. Une émission dure une demi-minute environ ; s'il parle
  déjà, l'heure suivante attend la fin. La fréquence est créée au chargement de la partie : décocher l'option en
  cours de partie la retire au chargement suivant.
- **Le bulletin d'urgence.** La radio d'urgence du jeu (AEBS, sur une fréquence FM tirée au début de la partie)
  donne un bulletin chaque heure. Quand un dragon sauvage est vraiment passé près de vous dans les deux dernières
  heures de jeu, le bulletin suivant a une ligne de plus, juste après son début (0.10.19 : à la fin avant, où le
  bulletin de l'heure suivante pouvait la couper), avec le côté de la carte où il est passé (« secteur
  du nord-est », « du centre »… ; 0.10.20 : avec le jeu 42.23, c'était toujours « du centre ») : « Contact aérien de grande taille… », « Pertes de bétail signalées… » ou
  « Activité aérienne à basse altitude… ». Une seule fois par passage (0.10.1) : un sauvage qui se pose puis redécolle
  n'est pas redit ; il le sera à son prochain passage, après être reparti au loin. Sans dragon sauvage (option à 0), jamais.
- **La cassette** *VHS faite maison : Films de famille 1958-1966* : du butin rare (vieilles maisons de Coalfield,
  parcs de mobile homes, prêteurs sur gages, souvenirs de famille : [ou-trouver.md](ou-trouver.md)). Mettez-la dans un
  magnétoscope branché sur une télé, comme les cassettes du jeu : dix images d'un film muet de famille. Comme toutes
  les cassettes, la regarder fait passer l'ennui. Une fois vue, elle est rangée sous l'onglet « VHS du Creux » de la
  fenêtre Littérature (0.10.19 : l'onglet montrait le nom de sa clé).

Ce qu'Earl dit, jour par jour, et la cassette image par image : [histoire.md](histoire.md#la-radio-du-creux-010).

## La compétence « Dressage de dragon »

Une vraie compétence du jeu (nouveau en 0.4), de 0 à 10, rangée dans la fenêtre des compétences sous
« 6. Activités agricoles », à côté de l'Élevage. Son info-bulle dit ce que débloque chaque niveau. Le Dragonnier
commence au **niveau 2**.

| Niveau | Débloque | Vitesse de vol (option « Vitesse de vol » à 1) |
|---|---|---|
| 0 | appeler et monter votre dragon ; voler jusqu'à 2 étages au-dessus du sol ; pas de course en vol | 4,9 cases/s (× 0,7) |
| 1 | 3 étages | 4,9 |
| 2 (départ) | le souffle de feu, un toutes les 6 s : il enflamme les zombies, sans allumer d'incendie | 4,9 |
| 3 | la course en vol | 5,95 (× 0,85) ; 10,7 en courant |
| 4 | 5 étages ; emmener un passager derrière vous (0.5 : si votre lien est d'au moins 60) | 5,95 ; 10,7 |
| 5 | le souffle allume de vrais incendies ; un souffle toutes les 4 s | 5,95 ; 10,7 |
| 6 | pleine vitesse | 7 (× 1) ; 12,6 |
| 7 | 7 étages | 7 ; 12,6 |
| 8 | un souffle toutes les 3 s | 7 ; 12,6 |
| 9 | votre dragon se fatigue 10 % moins vite | 7 ; 12,6 |
| 10 | vitesse × 1,1 | 7,7 ; 13,9 |

Les étages se comptent **au-dessus du sol** sous le dragon. Devant un bâtiment plus haut, le dragon monte quand même
tout seul au-dessus du toit. En multijoueur, la vitesse reste plafonnée à 15 cases/s (anti-triche du jeu). Avec
l'option de partie « Progression du dragonnier » décochée, tout est débloqué dès le départ, comme au niveau 10
(7 étages au-dessus du sol, vitesse × 1,1 avec la course, souffle toutes les 3 s, incendies, passager, endurance qui
baisse comme au niveau 10) ; l'endurance et les souffles d'avance s'appliquent toujours.

**Gagner de l'XP** (seulement le Dragonnier, jamais le passager) :

| Action | XP de base |
|---|---|
| 10 secondes de vol en selle (en l'air) | 1 |
| Un zombie enflammé par votre souffle | 1 (4 au plus par souffle) |
| Vous poser en douceur (descendre vous-même au sol après au moins 15 s en l'air, sans être épuisé) | 3 |
| Appeler votre dragon (appel réussi) | 2 (une fois par heure de jeu au plus) |
| Caresser votre dragon (0.5) | 2 (une caresse par heure de jeu) |
| Nourrir **votre** dragon (0.5 ; rien pour le dragon d'un autre, 0.6) | jusqu'à 2 |
| Cuire du coke avec le souffle (0.9) | 2 |
| Soigner votre dragon : onguent, cataplasme, fumée (0.9) | 1 |

Le jeu multiplie ensuite comme pour ses compétences : × 1,33 pour le Dragonnier (bonus de départ de son métier),
Surdoué × 1,3, Lent d'esprit × 0,7, le Manuel du dragonnier en cours de lecture, le multiplicateur d'XP de la
partie, et l'option « XP du Dressage de dragon ». Un personnage d'avant la 0.4 (trait sans le métier) n'a pas de
bonus de départ : le jeu ne lui donnerait que 25 % de l'XP, le mod compense (× 4). En multijoueur, l'XP gagnée en
plein vol est gardée par le serveur et versée dès que vous êtes de nouveau « dans le monde » (au sol, ou près d'un
bâtiment) : vous la voyez arriver en vous posant.

XP pour atteindre chaque niveau (total) : 60, 150, 285, 480, 750, 1 110, 1 575, 2 160, 2 880, 3 750. Avec le vol
seul et les réglages par défaut, un Dragonnier passe du niveau 2 au niveau 10 en **environ 7 h 30 de vol** (calcul
d'après le code ⏳ à confirmer en jeu) ; enflammer des zombies et lire les Manuels va plus vite.

## Dans le jeu, pas à pas

1. **Créer un Dragonnier** : métier *Dragonnier* à la création du personnage. Votre Lettre de Mémé est dans votre
   inventaire.
2. **Appeler** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Le personnage siffle (« Tu siffles :
   un dragon arrive ») ; votre dragon arrive de son nid et se pose devant vous.
3. **Monter** (votre dragon, à 4,5 cases au plus, au même étage) : flèche gauche, ou clic droit > *Monter sur le
   dragon*. Le personnage s'assoit sur la selle, les mains en avant comme sur des rênes.
4. **Voler** : les touches de déplacement dirigent le dragon (avancer = vers le haut de l'écran ; au sol, avancer
   fait décoller), flèche haut / flèche bas changent l'altitude, jusqu'à ce que permet votre niveau (2 à 7 étages
   au-dessus du sol), la touche de course va plus vite à partir du niveau 3. Le dragon passe toujours **au-dessus
   des toits** : devant un bâtiment, il monte tout seul (et ralentit s'il est déjà dessus) ; on ne peut pas
   descendre dans un toit ni se poser dessus (sauf un toit plat). Au-dessus du toit plat d'une tour (le parking de
   Louisville, toit à l'étage 9), l'altitude se compte depuis le toit, et le dragon peut s'y poser : on y descend de
   selle (0.10.20 : le sol s'arrêtait à l'étage 7 ; le dragon ne s'y posait jamais, et au niveau 1 il ne montait
   plus au-dessus du toit). Surveillez l'endurance dans le texte au-dessus de vous.
5. **Souffle de feu** (à partir du niveau 2) : flèche droite, ou clic droit > *Souffle de feu*. Les zombies devant
   le dragon prennent feu (6 au plus) ; le sol s'éclaire en orange ; de petites flammes restent quelques secondes au
   sol (en solo : un zombie qui y entre prend feu, dans la même limite de 6 par souffle). À partir du niveau 5, les
   **bâtiments, arbres, murs et herbes** touchés prennent vraiment feu (4 feux au plus par souffle) : ce sont des
   incendies du jeu, qui se propagent et détruisent (option de partie *Le souffle brûle bâtiments et arbres*, cochée
   par défaut). Chaque souffle use une charge (« feu 2/3 »).
6. **Se poser** : flèche bas jusqu'au sol. **Descendre** : flèche gauche, ou clic droit > *Descendre du dragon*
   (refusé en l'air : « Pose-toi d'abord (descends jusqu'au sol) »). Votre dragon attend encore 7 min 30, puis
   rentre à son nid. Posé sur l'eau (un fleuve, un lac), vous descendez sur la rive la plus proche (à 100 cases au
   plus) : posé à côté du dragon, puis mené à terre par bonds de 10 cases toutes les 1,5 s (0.10.16 : un personnage
   posé sur l'eau ne peut plus faire un pas ; l'anti-triche d'un serveur compte plus de 20 cases en une seconde). De
   même si vous revenez dans la partie au-dessus de l'eau (coupure en vol), ou si la partie a été sauvegardée en
   chemin. Si vous bougez ou êtes déplacé en chemin, la marche s'arrête ; de même si vous montez sur un dragon, en
   selle ou en passager (0.10.18). Votre dragon, resté sur l'eau, répond à l'appel depuis la rive.
7. **Renommer** : à pied, près de votre dragon posé, clic droit > *son nom* > *Renommer ton dragon*.
8. **S'occuper de lui** (0.5) : à pied, à 3 cases au plus de votre dragon posé, clic droit > *son nom* > *Caresser*,
   *Nourrir* > une viande de votre inventaire, *Soigner* > un onguent du Creux ou *Faire cuire du coke* (0.9) ; *Info* ouvre sa fiche ; en vol, ses moodles s'affichent à côté
   des vôtres quand quelque chose ne va pas (voir [Prendre soin de votre dragon](#prendre-soin-de-votre-dragon-05)).

Un personnage **sans le métier** voit passer les dragons sauvages, et doit courir se mettre à l'abri quand l'un
d'eux pique sur lui. En multijoueur, il peut aussi **monter derrière un Dragonnier** :

9. **Passager** (multijoueur) : quand un Dragonnier de niveau 4 ou plus, dont le lien avec son dragon est d'au moins
   60, est en selle et que son dragon est posé, n'importe quel autre joueur, à 4,5 cases au plus, monte derrière lui
   avec la flèche gauche ou clic droit > *Monter derrière le dragonnier*. Il s'assoit derrière la selle et suit le
   vol ; il ne pilote pas, ne crache pas de feu et ne gagne pas d'XP. Il descend quand le dragon est posé (flèche
   gauche, ou clic droit > *Descendre du dragon*) ; si le Dragonnier descend, le passager descend aussi. Si le
   Dragonnier quitte la partie, meurt ou saute en vol, le dragon se pose doucement et le passager descend ; au-dessus
   d'un toit plat ou d'un étage, il se pose au sol à côté, à 16 cases au plus (0.10.15 : le passager restait sur le
   toit, souvent sans escalier). Au-dessus de l'eau, il va se poser sur la rive la plus proche, à 100 cases au plus, à
   12 cases/s au plus (0.10.16 : il se posait sur l'eau, et le passager ne pouvait plus bouger). Au-dessus du toit
   d'une tour plus haute que l'étage 7, sans place dégagée au sol, il se pose sur le toit (0.10.18 : un étage
   au-dessus, ou le passager reposé dans la tour).

| Menu clic droit (dans le monde) | Quand il apparaît | Grisé si |
|---|---|---|
| Appeler un dragon | Dragonnier, votre dragon n'est pas posé à moins de 6 cases | pas dehors ou en véhicule (« Sors dehors pour appeler un dragon ») |
| Monter sur le dragon | un dragon posé à moins de 6 cases (le vôtre d'abord) | pas Dragonnier, pas votre dragon, dragon sauvage, en véhicule, à cheval (Horse Mod, 0.10.26), en traînant un cadavre, à plus de 4,5 cases, à un autre étage ou dragon trop nerveux (raison dans l'info-bulle) |
| *Nom de votre dragon* > Info, Caresser, Nourrir, Soigner, Faire cuire du coke (8 charbons pour 4), Renommer ton dragon (Rouille des collines), avec sa robe (0.5, 0.9) | votre dragon à moins de 12 cases, pas au nid | voir [Le menu](#le-menu) |
| Descendre du dragon | monté | en l'air |
| Sauter (parachute) (0.9, à la place de Descendre du dragon) | monté, en l'air, Knox Parachute actif et un parachute plié sur le dos | à moins de 3 étages du sol |
| Siffler (0.9, clic droit sur le Sifflet du Creux) | le sifflet dans l'inventaire | Dragonnier pas dehors |
| Info (0.5) | monté | — |
| Souffle de feu | monté | — (avant le niveau 2, sans charge ou trop tôt : refusé avec un message) |
| Monter derrière le dragonnier | multijoueur, un dragon posé avec un Dragonnier en selle, à moins de 6 cases | en l'air, siège pris, en véhicule, à cheval (Horse Mod, 0.10.26), en traînant un cadavre, à plus de 4,5 cases ou à un autre étage, Dragonnier sous le niveau 4 (« Ce dragonnier ne sait pas encore emmener un passager (Dressage de dragon 4) »), lien du dragon sous 60 (« Ce dragon n'accepte pas encore de passager (lien 60 avec son dragonnier) ») |
| Descendre du dragon (passager) | passager | en l'air |

### Touches (Options > Mods > Lignée du dragon)

| Action | Touche par défaut |
|---|---|
| Dragon : appeler / monter / descendre | flèche gauche |
| Dragon : prendre de l'altitude (au sol : décoller) | flèche haut |
| Dragon : perdre de l'altitude (jusqu'à se poser) | flèche bas |
| Dragon : souffle de feu | flèche droite |
| Diriger le dragon | les touches de déplacement du jeu |
| Voler plus vite (× 1,8, à partir du niveau 3) | la touche de course ou de sprint du jeu, tenue ou en bascule selon vos options |

### Options de partie (page « Lignée du dragon »)

Le mod relit chaque option au moment où il s'en sert : une nouvelle valeur compte tout de suite. Quatre
exceptions : « Objets de l'histoire dans le butin », les écailles de la cueillette (options des écailles de mue, des robes,
et dragons sauvages à 0 ou non) et la fréquence de « La radio du Creux » se règlent au chargement de la partie ;
« Heures entre deux passages » compte au départ suivant du dragon. Dans une partie existante en solo, ces options ne se changent que par
le mode debug ; une partie d'avant la 0.4 prend la valeur par défaut des nouvelles options.

| Option | Défaut | Plage | Effet |
|---|---|---|---|
| Nombre de dragons sauvages | 1 | 0 à 5 | dragons qui viennent survoler votre région ; 0 = aucun (les Dragonniers gardent leur dragon) |
| Heures entre deux passages | 4 | 0,25 à 72 | temps moyen, en heures de jeu, entre deux passages d'un même dragon sauvage |
| Chance d'attaque (%) | 35 | 0 à 100 | chance qu'un dragon qui vous voit dehors pique sur vous ; 0 empêche aussi l'attaque d'un dragon posé |
| Blessures des dragons | 1 | 0 à 5 | multiplie les dégâts des griffes et du feu ; à 0, les griffes vous font encore tomber |
| Les dragonniers sont épargnés | oui | — | les dragons n'attaquent jamais un Dragonnier |
| Vitesse de vol | 1 | 0,5 à 3 | multiplie la vitesse du dragon monté (1 = 7 cases/s à pleine vitesse, environ 12,6 avec la touche de course ; moins aux niveaux 0 à 5, voir la compétence) ; en multijoueur, 15 cases/s au plus (anti-triche du jeu) |
| Le souffle brûle bâtiments et arbres | oui | — | le souffle du dragon monté allume de vrais feux du jeu (toits et étages des bâtiments, arbres, murs, herbe ; 4 au plus par souffle), à partir du niveau 5 de Dressage ; ils se propagent selon l'option du jeu « Propagation du feu » ; les dragons sauvages n'en allument pas. Remplace « Le souffle met le feu au sol » (0.2.2 et avant) |
| Petites flammes au sol | oui | — | 1 à 3 petites flammes de 4 à 8 s qui ne s'étendent jamais (solo) ; un zombie qui y prend feu compte dans la limite « Zombies enflammés par souffle » (limite atteinte : elles s'éteignent) |
| **Progression du dragonnier** (0.4) | oui | — | la compétence débloque peu à peu altitude, vitesse, course, souffle, incendies et passager ; décochée : tout est débloqué dès le départ, comme au niveau 10 (l'endurance et les charges s'appliquent toujours) |
| **XP du Dressage de dragon** (0.4) | 1 | 0 à 10 | multiplie l'XP que donne le mod (vol, zombies, atterrissages, appels, caresses, repas et soins de votre dragon, coke cuit au souffle) |
| **Multiplicateur d'XP : Dressage de dragon** (0.4) | 1 | 0 à 1000 | utilisé seulement si l'option du jeu « Utiliser le multiplicateur global » est décochée, comme les multiplicateurs par compétence du jeu |
| **Souffles d'avance** (0.4) | 3 | 1 à 10 | charges de souffle de votre dragon |
| **Minutes pour regagner un souffle** (0.4) | 20 | 1 à 600 | minutes de jeu pour une charge (20 ≈ 1 min 15 réelle avec la journée par défaut) |
| **Zombies enflammés par souffle** (0.4) | 6 | 0 à 50 | les plus proches devant le dragon, petites flammes au sol comprises ; 0 = le souffle n'enflamme aucun zombie |
| **Objets de l'histoire dans le butin** (0.4) | 1 | 0 à 10 | multiplie la chance de trouver les objets de l'histoire (0 = jamais) ; meubles pas encore remplis seulement ⏳ |
| **Robes des dragons** (0.4.2) | oui | — | chaque dragon (le vôtre comme les sauvages) reçoit à sa création une robe tirée au hasard, qui change ses couleurs, sa forme (0.4.3) et ses caractéristiques (voir [Sa robe et sa forme](#sa-robe-et-sa-forme-042-043)) ; décochée : tous Rouille, forme habituelle, sans aucun effet de robe (comme en 0.4.1) |
| **Faim de ton dragon** (0.5) | 1 | 0 à 10 | multiplie la vitesse à laquelle votre dragon a faim (le temps, le vol, le souffle) ; 0 = jamais faim. Au nid, il chasse un peu seul (sa faim n'y dépasse pas 0,5) ; en multijoueur, ses besoins ne bougent pas quand son dragonnier n'est pas connecté |
| **Blessures de ton dragon** (0.5) | 1 | 0 à 10 | multiplie ce qui le blesse (zombies collés à lui posé, en temps réel ; feux sous lui ; famine) ; 0 = invulnérable |
| **Lien avec ton dragon** (0.5) | 1 | 0 à 10 | multiplie la vitesse à laquelle le lien monte et baisse ; 0 = le lien ne bouge plus |
| **Le dragon peut mourir** (0.5) | non | — | cochée : à 0 de santé il meurt (votre prochain appel en fait venir un nouveau, lien 30 ; 40 avec un tertre, 0.9) ; décochée : il s'enfuit à son nid pour 12 heures de jeu |
| **Humeur de ton dragon** (0.5) | oui | — | décochée : il reste toujours calme (jamais plus lent à l'appel, jamais trop nerveux pour être monté) |
| **Nourrir le dragon d'un autre** (0.5) | non | — | multijoueur ; cochée : clic droit sur le dragon posé d'un autre > *Dragon d'un autre* > *Nourrir*, *Soigner* (0.9) (ou *Info* : sa robe et sa forme) ; on gagne son propre lien avec lui ; seul son dragonnier peut le caresser, le monter et le renommer |
| **Souffle de cokerie** (0.9) | oui | — | votre dragon posé cuit 8 charbons de bois en 4 cokes pour une charge de souffle (niveau 2) ; décochée : l'entrée du menu disparaît |
| **Écailles de mue** (0.9) | oui | — | écailles à la caresse, à la cueillette (s'il y a des dragons sauvages) et aux reposoirs ; décochée : aucune |
| **Reposoirs des sauvages** (0.9) | oui | — | un sauvage qui s'est posé laisse parfois des os et une écaille ; jamais en ville, jamais deux à moins de 40 cases en 3 jours |
| **Le sifflet attire les sauvages** (0.9) | En solo seulement | Jamais, En solo seulement, Toujours | un survivant jamais présenté qui siffle dehors fait piquer un sauvage sur lui, une fois par jour de jeu au plus, jamais si la chance d'attaque est 0 ; un Dragonnier appelle toujours son propre dragon |
| **Saut en parachute (Knox Parachute)** (0.9) | oui | — | avec le mod Knox Parachute, sauter de son dragon en vol avec un parachute plié (3 étages au moins) |
| **La radio du Creux** (0.10) | oui | — | la fréquence des familles (27,2 MHz, créée au chargement de la partie) et la ligne du bulletin d'urgence après un vrai passage de sauvage |

### Options du jeu

| Option | Défaut | Effet |
|---|---|---|
| Options > Affichage et performances > **Affichage des objets 3D** | oui | cochée : le dragon est en 3D ; décochée : images 2D (le dragon cache alors le cavalier en vol) |
| Options > Mods > Lignée du dragon > **Journal de test (console.txt)** (0.6) | non | cochée : le mod écrit ses lignes `[DragonBloodline]` dans `~/Zomboid/console.txt` même sans `-debug` (pour les essais et les rapports de bug). Décochée et sans debug : seulement ses erreurs. Un serveur n'a pas cette case : il n'écrit ses lignes qu'avec `-debug` |

## Questions fréquentes

- **Je ne peux pas appeler de dragon.** Il faut le métier *Dragonnier* (nouveau personnage), ou le trait d'un
  personnage d'avant la 0.4, et être dehors. Si votre dragon est déjà posé ou en route à moins de 60 cases : « Un
  dragon est déjà là ». Un second appel moins de 10 secondes après le premier est ignoré, sans message.
- **Je ne peux pas monter ce dragon.** Seul le vôtre se monte : « Ce n'est pas ton dragon », « Une bête du Creux
  te laisse passer. Elle ne porte que celui qu'elle a choisi. » Sifflez le vôtre (flèche gauche).
- **Mon dragon ne crache pas de feu.** Il faut le niveau 2 de Dressage de dragon, une charge (« feu 0/3 » : attendez
  environ 1 min 15 par charge) et le délai de votre niveau (6, 4 ou 3 s) ; un dragon affamé refuse aussi.
- **Mon dragon ne décolle pas.** Son endurance est sous 30 % : laissez-le posé (2 minutes pour le plein). Ou il est
  affamé : nourrissez-le.
- **Je ne trouve jamais les objets de l'histoire.** Ils sont rares exprès : voir [ou-trouver.md](ou-trouver.md) et
  l'option « Objets de l'histoire dans le butin ».
- **Je n'ai vu aucun dragon sauvage.** Le premier passe dans les 7 min 30 qui suivent le début de la partie, puis
  environ toutes les 15 minutes ; vérifiez l'option « Nombre de dragons sauvages » (0 = aucun).
- **Le dragon reste invisible, ou une icône flotte dans le ciel.** Vérifiez que l'option « Affichage des objets
  3D » est cochée, et regardez `~/Zomboid/console.txt` (lignes `[DragonBloodline]`, avec le journal de test coché ou
  en mode debug).
- **Puis-je retirer le mod ?** Pas d'une partie où un personnage a le trait (voir
  [technique.md](technique.md#compatibilité)).
- **Peut-on jouer à plusieurs ?** Oui depuis la 0.3.0 (essayé en jeu sur un seul ordinateur le 2026-12-05, ⏳ pas
  encore à deux sur deux ordinateurs) : voir [multijoueur.md](multijoueur.md). Un joueur sans le métier peut monter
  derrière un Dragonnier de niveau 4 ou plus.
