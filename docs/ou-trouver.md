# Où passent les dragons, où trouver les objets de l'histoire

Ce document complète les sections « Les dragons sauvages » et « Où trouver les objets de l'histoire » du
[README](../README.fr.md) : toutes les valeurs, la chance de chaque meuble et les adresses (coordonnées). Les chances
viennent de `loot_chance.py` et les pièces de la carte de `pz_where.py` (outils de documentation de l'auteur, hors
dépôt), lus sur le jeu 42.22.2 et le mod 0.6.1 (0.8.0 pour les papiers de la 0.8, 0.9.0 pour le sifflet).

## Les dragons sauvages : partout, là où vous êtes

**Partout, là où vous êtes**, de jour comme de nuit, par tous les temps : les dragons sauvages viennent à vous.
Durées pour la journée par défaut du jeu (1 h 30 réelle : 1 heure de jeu = 3 min 45).

<img src="images/ou_ca_se_passe_sauvage.png" width="560" alt="Schéma vu de dessus, à l'échelle, d'un passage de dragon sauvage : le trajet, qui commence et finit à 90 cases de vous, le cercle de 40 cases où il peut chercher où se poser, celui de 30 cases où il peut vous repérer">

| Ce qui se passe | Valeur par défaut |
|---|---|
| Nombre de dragons sauvages | 1 (option, de 0 à 5) |
| Premier passage d'une nouvelle partie | entre 45 s et 7 min 30 |
| Entre deux passages d'un même dragon | 9 à 21 min réelles (2,4 à 5,6 heures de jeu ; moyenne 4 heures de jeu, soit 15 min) |
| Trajet | ligne droite de 180 cases (elle commence et finit à 90 cases de vous), qui passe à 18 cases de vous au plus |
| Hauteur, durée | 11 à 15 m de haut ; il traverse en une trentaine de secondes |
| Repos | à chaque passage, 25 % de chances qu'en arrivant à 40 cases de vous, il cherche où se poser au lieu de chasser : il se pose 2 à 6 min à 10-30 cases de vous (s'il ne trouve pas de place, il continue normalement). Posé, il attaque qui s'approche à moins de 6 cases (sauf un Dragonnier) |
| Repérage | sinon, s'il vous voit **dehors** (pas dans un bâtiment ni un véhicule) à moins de 30 cases : 35 % de chances qu'il pique sur vous (un seul tirage par passage) |
| Piqué | rugissement et « Un dragon fond sur toi ! » ; il renonce si vous vous abritez, ou après 15 s |
| Coup | griffes (55 % : 1 ou 2 blessures, sans infection zombie, et vous tombez) ou feu (45 % : 1 à 3 brûlures) |

Un **Dragonnier** n'est jamais attaqué (option « Les dragonniers sont épargnés ») : le dragon le salue d'un
grognement. Depuis la 0.4, il ne peut plus monter un dragon sauvage : seulement le sien.

**Votre dragon**, appelé, vient de son nid (voir le schéma de [jeu.md](jeu.md#votre-dragon)). Il n'attaque
personne.

Rien n'est attaché à un lieu de la carte pour les dragons : pas de coordonnées à consulter. Les objets de
l'histoire, eux, ont leurs lieux.

## Où trouver les objets de l'histoire

<img src="images/ou_trouver_histoire.png" width="640" alt="Carte du comté : Coalfield au sud-est de Brandenburg, le bunker de March Ridge, sept réserves de l'armée et trois salles de contrôle">

*Les lieux rares (les librairies, bibliothèques, églises, fermes et maisons sont dans presque toutes les villes).
Version aux légendes anglaises pour le README anglais : `images/ou_trouver_histoire.en.png`.*

Ces objets sont **rares**. La chance est celle d'un meuble, avec les réglages de partie par défaut (préréglage
Apocalypse : rareté × 0,6 pour les catégories « Mémentos », « Littérature diverse » et « Livres de compétences », × 0,8
pour la cassette, catégorie « Autre ») ;
chaque objet est tiré à part, 4 fois par meuble. Une librairie et une bibliothèque n'ont qu'une étagère de leur
liste (« agriculture » ou « nature » : `min = 1, max = 1` dans `Distributions.lua`), d'où une chance « par
librairie ». Dans un prêteur sur gages, la première vitrine reçoit presque toujours la liste des antiquités, les
suivantes rarement.

| Objet | Où chercher | Villes | Chance |
|---|---|---|---|
| Feuillet du Registre du Creux (Page de Bible de famille avant la 0.8) | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (lieu-dit sur la carte du jeu, au sud-est de Brandenburg ; 16 maisons) | ≈ 4,7 % par meuble |
| | vitrine d'antiquités des prêteurs sur gages | Louisville, Rosewood, Brandenburg, Muldraugh (8 boutiques) | ≈ 2 % (première vitrine), ≈ 0,4 % (deuxième), moins pour les suivantes |
| | étagères métalliques des églises (un modèle d'étagère) | 36 églises, dans presque toutes les villes | ≈ 1,2 % par étagère |
| | étagères des salons des parcs de mobile homes (zone « TrailerPark » du jeu) | parcs de mobile homes | ≈ 1,2 % par étagère |
| | placards, armoires, couloirs, greniers (souvenirs de famille) | partout | ≈ 0,01 à 0,1 % par meuble |
| Carnet du nid | armoires à outils des remises de ferme | campagne (110 fermes) | ≈ 2,4 % par armoire |
| | granges : étagères métalliques, caisses, autres meubles | campagne (185 granges) | ≈ 0,2 à 0,65 % par meuble |
| | cabanes de jardin, garages, placards (matériel de camping, affaires de chasse) | partout | 0,1 % ou moins |
| Note du dossier BRAISE (l'original ; 0.8 : seulement au bunker) | bunker de la guerre froide de March Ridge (sous-sol) : rangements, casiers | March Ridge | ≈ 1,3 % (rangements), ≈ 0,7 % (casiers) par meuble |
| Fiche de renvoi du dossier BRAISE (0.8) | comptoirs des réserves de l'armée et des salles de contrôle | camps militaires du nord (entre Louisville et Valley Station), près de Brandenburg, d'Echo Creek, de Riverside et de Rosewood (voir la carte) | ≈ 2,4 % par comptoir |
| | étagères des surplus de l'armée | Louisville, Irvington, Muldraugh, et 3 hors ville | ≈ 0,13 % par étagère |
| Copie d'un acte de 1789 (0.8) | bureau du maire de **West Point** (pièce `mayorwestpointoffice`, ≈ 11951, 6884, 1) | West Point | ≈ 4,7 % |
| | bureau du shérif du vieux Coalfield | Coalfield | ≈ 2,4 % |
| | étagères et tables de chevet des salons des vieilles maisons de Coalfield | Coalfield (16 maisons) | ≈ 1,2 % par meuble |
| | vitrine d'antiquités des prêteurs sur gages ; souvenirs de famille | Louisville, Rosewood, Brandenburg, Muldraugh ; partout | ≈ 0,6 % (première vitrine) ; ≈ 0,01 à 0,03 % |
| Lettre d'un éditeur de Louisville (0.8) | cartons de livres (chambres, greniers, salles de bain…), bureaux des chambres, souvenirs de famille | partout | ≈ 0,02 à 0,16 % par meuble |
| Page du livre de comptes de la forge (0.8) | comptoirs de la forge du vieux Coalfield (pièce `ww_blacksmith`, ≈ 3532, 8182, 0) | Coalfield | ≈ 7 % par comptoir |
| | comptoirs du magasin d'outils du vieux Coalfield | Coalfield | ≈ 1,1 % |
| | étagères de la forge d'aujourd'hui (pièce `blacksmith`, ≈ 7343, 5953, 0) | hors ville, au sud-est de Riverside | ≈ 2,4 % par étagère |
| Étiquette de sac de chaux (0.8) | armoires à outils des remises de ferme | campagne (110 fermes) | ≈ 1,2 % par armoire |
| | granges : étagères métalliques, caisses, autres meubles | campagne (185 granges) | ≈ 0,2 à 0,65 % par meuble |
| | étagères des remises de ferme, cabanes, caisses de ferme | campagne, partout | ≈ 0,4 % ou moins |
| Courtepointe de Présentation (0.8) | commodes, tables de chevet, armoires des chambres et casiers des salons des vieilles maisons de Coalfield | Coalfield (22 maisons) | ≈ 2,4 % par meuble |
| | vitrine d'antiquités des prêteurs sur gages ; cartons de linge, souvenirs de famille | Louisville, Rosewood, Brandenburg, Muldraugh ; partout | ≈ 0,4 % (première vitrine) ; ≈ 0,01 à 0,04 % |
| Sifflet du Creux (0.9) | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (16 maisons) | ≈ 1,2 % par meuble |
| | vitrine d'antiquités des prêteurs sur gages ; souvenirs de famille | Louisville, Rosewood, Brandenburg, Muldraugh ; partout | ≈ 0,6 % (première vitrine) ; ≈ 0,01 à 0,03 % |
| | granges : étagères métalliques, autres meubles, caisses | campagne (185 granges) | ≈ 0,04 à 0,13 % par meuble |
| | affaires de chasse (greniers, placards, garages, salons) | partout | 0,01 % ou moins |
| VHS faite maison : Films de famille 1958-1966 (0.10) | étagères et tables de chevet des salons des vieilles maisons en bois de **Coalfield** | Coalfield (16 maisons) | ≈ 0,96 % par meuble |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 0,32 % par étagère |
| | vitrine d'antiquités des prêteurs sur gages ; souvenirs de famille (greniers, placards, couloirs, salons) | Louisville, Rosewood, Brandenburg, Muldraugh ; partout | ≈ 0,27 % (première vitrine), ≈ 0,05 % (deuxième) ; ≈ 0,01 % |
| Manuels I / II / III | étagère « agriculture » des librairies (une par librairie) | 20 librairies : Louisville (11), Rosewood (2), Brandenburg, Fallas Lake, Muldraugh, Riverside, Valley Station, West Point, et une hors ville près de Valley Station | ≈ 2,4 / 1,9 / 1,4 % par librairie |
| | étagère « nature » des bibliothèques (une par bibliothèque) | 29 bibliothèques : Louisville (12), Rosewood (4), Riverside (3), Ekron (2), Brandenburg, Irvington, March Ridge, Muldraugh, West Point, et 3 hors ville | ≈ 2,4 / 1,9 / 1,4 % par bibliothèque |
| | étagères des chambres des vieilles maisons de Coalfield (et du couloir et du bureau du shérif) | Coalfield (22 maisons) | ≈ 1,2 / 0,7 / 0,5 % par étagère |
| | étagères des salons des parcs de mobile homes | parcs de mobile homes | ≈ 0,5 / 0,24 / 0,12 % par étagère |
| | cartons de livres (chambres, greniers, réserves, salles de bain…) | partout | 0,1 % ou moins |

L'option de partie « Objets de l'histoire dans le butin » multiplie toutes ces chances (0 = jamais, 1 = normal,
10 = fréquent) ; elle ne change que les meubles que le jeu n'a pas encore remplis ⏳. La Lettre de Mémé n'est pas du
butin. Chaque liste de butin utilisée est vraiment tirée par des pièces de la carte du jeu 42.22.2 (`pz_where.py`).
Sur la carte du jeu (touche M), Coalfield, March Ridge et les villes sont écrits ; activez « Noms de rues » pour
lire les rues. Les coordonnées ci-dessous servent en mode debug (Téléporter) ou à un admin (`/teleportto x,y,z`) :
Coalfield ≈ `3454,8208,0` ; bunker de March Ridge ≈ `9958,12626,-4`.

Le Dragonnier reçoit le sifflet de sa famille avec la Lettre de Mémé : il n'a pas besoin d'en chercher un.

## Les écailles de mue (0.9)

Pas de butin : votre dragon en perd une quand vous le caressez (lien 40, au moins la moitié de sa santé), on en
trouve très rarement à la cueillette dans les bois et les champs, jamais en ville ni sur les routes (pas la Pie calcaire ; seulement s'il y a des
dragons sauvages), et là où un dragon sauvage s'est posé hors des villes, parmi des os. Détail :
[jeu.md](jeu.md#les-écailles-de-mue).

## Les ingrédients des onguents du Creux (0.9)

Les seules recettes du mod sont les trois onguents ([jeu.md](jeu.md#les-onguents-du-creux)). Leurs ingrédients sont
tous des objets du jeu :

| Ingrédient | Où le trouver (fichiers du jeu 42.22.2) |
|---|---|
| Consoude, plantain | cueillette, catégorie des plantes médicinales (`Foraging/Categories/MedicinalPlants.lua`) ; ils se cultivent aussi (graines du jeu) |
| Camomille séchée | camomille de cueillette (catégorie des herbes, `Herbs.lua`), séchée sur le séchoir à herbes du jeu (`entity_Herb_Drying_Rack_craftRecipe.txt`) |
| Argile | cueillette, catégorie des pierres (`Stones.lua`, plus souvent après la pluie) ; un sac d'argile plein en donne 8 (`recipes_sacks.txt`) |
| Saindoux | cuisines (par exemple la liste des boulangeries `BakeryKitchenBaking`) ; parfois dans les détritus à la cueillette (`JunkFood.lua`) |
| Jarre d'argile cuite | poterie : jarre crue au tour de potier, cuite au four (`craftrecipe_potterywheel.txt`, `craftrecipe_kiln.txt`) |
| Mortier et pilon | objet du jeu, en pierre ou en céramique (`MortarPestle`, `CeramicMortarandPestle`) ; gardé par la recette |
| Charbon de bois | objet du jeu (`Base.Charcoal`, aussi à la cueillette dans les détritus, `Junk.lua`) ou fait au four (`Base.CharcoalCrafted`) |
| Bol | un bol du jeu ou un bol d'argile ; gardé par la recette |

<details><summary>Chance de chaque meuble, liste par liste (sortie de <code>loot_chance.py</code>)</summary>

« Meuble 1..3 » : le premier, le deuxième et le troisième meuble de ce type dans la pièce (la chance qu'un meuble
reçoive la liste baisse parfois avec le nombre). Les listes « SafehouseLoot » ne sont tirées par aucune pièce de la
carte (0 pièce) : elles ne comptent pas.

| Objet | Liste | Pièce / meuble | Chance que le meuble reçoive la liste | Chance par meuble |
|---|---|---|---|---|
| Feuillet du Registre | WildWestLivingRoom | ww_livingroom / shelves, sidetable | 100 % | 4,71 % |
| Feuillet du Registre | Antiques | pawnshop / displaycase | 83,3 / 15,2 / 1,5 % | 1,98 / 0,36 / 0,04 % |
| Feuillet du Registre | Antiques | closet / locker, livingroom / locker | 4,4 à 4,9 % | 0,11 à 0,12 % |
| Feuillet du Registre | Antiques | attic, hall, livingroom / other ; livingroom / wardrobe ; garagestorage, closet / other ; storageunit | 0,2 à 2,8 % | 0,07 % au plus |
| Feuillet du Registre | ChurchStorageMisc | church / metal_shelves (liste imposée à ce modèle d'étagère) | imposée | 1,19 % |
| Feuillet du Registre | LivingRoomShelfRedneck | livingroom / shelves, zone TrailerPark (liste imposée) | imposée | 1,19 % |
| Carnet du nid | ToolCabinetFarming | farmstorage / toolcabinet | 100 % | 2,38 % |
| Carnet du nid | BarnTools | barn / metal_shelves | 27,3 / 20,0 / 14,6 % | 0,65 / 0,48 / 0,35 % |
| Carnet du nid | BarnTools | barn / other | 27,3 à 27,6 % | 0,65 à 0,66 % |
| Carnet du nid | BarnTools | barn / crate | 9,9 / 8,9 / 8,0 % | 0,24 / 0,21 / 0,19 % |
| Carnet du nid | CrateCamping | shed / other ; garagestorage / crate ; closet / other | 3,7 à 7,7 % | 0,04 à 0,09 % |
| Carnet du nid | Hunter | attic, closet, garagestorage, hall, livingroom | 0,4 à 1,8 % | 0,02 % ou moins |
| Note BRAISE | ArmyBunkerStorage | oldarmy / other (March Ridge) | 27,9 % | 1,31 % |
| Note BRAISE | ArmyBunkerLockers | oldarmy / locker (March Ridge) | 27,9 % | 0,66 % |
| Fiche de renvoi BRAISE (0.8) | ControlRoomCounter | armystorage / counter, controlroom / counter | 100 % | 2,38 % |
| Fiche de renvoi BRAISE (0.8) | ArmySurplusLiterature | armysurplus / shelves | 11,1 à 11,5 % | 0,13 à 0,14 % |
| Acte de 1789 (0.8) | MayorWestPointDesk | mayorwestpointoffice / desk (un seul bureau) | 100 % (le premier) | 4,71 % |
| Acte de 1789 (0.8) | WildWestSheriffDesk | ww_sherrif / desk | 100 % | 2,38 % |
| Acte de 1789 (0.8) | WildWestLivingRoom | ww_livingroom / shelves, sidetable | 100 % | 1,19 % |
| Acte de 1789 (0.8) | Antiques | pawnshop / displaycase ; lockers, autres meubles | 83,3 / 15,2 / 1,5 % ; 0,2 à 4,9 % | 0,60 / 0,11 / 0,01 % ; 0,03 % au plus |
| Lettre de l'éditeur (0.8) | CrateBooks | cartons et caisses des chambres, greniers, salles de bain, couloirs, réserves… | 3,3 à 22 % | 0,16 % au plus |
| Lettre de l'éditeur (0.8) | OfficeDeskHome | bedroom / desk | 100 % | 0,12 % |
| Lettre de l'éditeur (0.8) | Antiques | pawnshop / displaycase ; autres | 83,3 % (la première) ; 0,2 à 4,9 % | 0,40 % ; 0,02 % au plus |
| Livre de comptes de la forge (0.8) | WildWestBlacksmith | ww_blacksmith / counter ; ww_toolstore / counter | 100 % ; 15,8 % | 7,01 % ; 1,11 % |
| Livre de comptes de la forge (0.8) | BlacksmithLiterature | blacksmith / shelves (la forge d'aujourd'hui) | 100 % | 2,38 % |
| Livre de comptes de la forge (0.8) | Antiques | pawnshop / displaycase ; autres | 83,3 % (la première) ; 0,2 à 4,9 % | 0,20 % ; 0,01 % au plus |
| Étiquette de chaux (0.8) | ToolCabinetFarming | farmstorage / toolcabinet | 100 % | 1,19 % |
| Étiquette de chaux (0.8) | BarnTools | barn / metal_shelves, other, crate | 8,0 à 27,6 % | 0,19 à 0,66 % |
| Étiquette de chaux (0.8) | CrateFarming | farmstorage / metal_shelves ; shed, barn, closet, garage, warehouse… | 86 à 88 % ; 1,9 à 57 % | 0,41 à 0,42 % ; 0,27 % au plus |
| Courtepointe (0.8) | WildWestBedroom | ww_bedroom / dresser, sidetable, wardrobe ; ww_livingroom / locker | 100 % | 2,38 % |
| Courtepointe (0.8) | Antiques | pawnshop / displaycase ; autres | 83,3 % (la première) ; 0,2 à 4,9 % | 0,40 % ; 0,02 % au plus |
| Courtepointe (0.8) | CrateLinens | bathroom / other, bedroom / cardboardbox, crate… | 4,6 à 18 % | 0,04 % au plus |
| Sifflet (0.9) | WildWestLivingRoom | ww_livingroom / shelves, sidetable | 100 % | 1,19 % |
| Sifflet (0.9) | Antiques | pawnshop / displaycase ; lockers, autres meubles | 83,3 / 15,2 / 1,5 % ; 0,2 à 4,9 % | 0,60 / 0,11 / 0,01 % ; 0,03 % au plus |
| Sifflet (0.9) | BarnTools | barn / other, metal_shelves, crate | 8,0 à 27,6 % | 0,04 à 0,13 % |
| Sifflet (0.9) | Hunter | attic, closet, garagestorage, hall, livingroom, storageunit | 0,2 à 1,8 % | 0,01 % ou moins |
| Manuel I / II / III | BookstoreFarming | bookstore / shelves (une étagère par librairie) | une par librairie | 2,38 / 1,91 / 1,43 % |
| Manuel I / II / III | LibraryOutdoors | library / shelves (une étagère par bibliothèque) | une par bibliothèque | 2,38 / 1,91 / 1,43 % |
| Manuel I / II / III | WildWestShelves | ww_bedroom, ww_hall, ww_sherrif / shelves | 100 % | 1,19 / 0,72 / 0,48 % |
| Manuel I / II / III | LivingRoomShelfRedneck | livingroom / shelves, zone TrailerPark | imposée | 0,48 / 0,24 / 0,12 % |
| Manuel I / II / III | CrateBooks | cartons et caisses des chambres, greniers, salles de bain, couloirs, réserves… | 3,3 à 22 % | 0,11 % au plus (Manuel I) |

</details>

### Adresses

Les tableaux ci-dessous viennent de `pz_where.py` : une ligne par bâtiment (le point est celui de la pièce ; une
plage d'étages « 0…2 » veut dire que la pièce s'étend sur plusieurs étages). « Hors ville, côté X » : la ville la
plus proche. Fermes (110) et granges (185) sont trop nombreuses pour être listées : elles sont partout dans la
campagne.

<details><summary>Vieilles maisons de Coalfield : salons (Page de Bible, ≈ 4,7 % par meuble) : 16 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | hors ville, côté Brandenburg | à 2499 cases au sud-est de Brandenburg ; près de Coalfield (75 cases) | 3415, 8168, 0 |
| 2 | hors ville, côté Brandenburg | à 2543 cases au sud-est de Brandenburg ; près de Coalfield (55 cases) | 3432, 8209, 0 |
| 3 | hors ville, côté Brandenburg | à 2505 cases au sud-est de Brandenburg ; près de Coalfield (54 cases) | 3454, 8150, 0 |
| 4 | hors ville, côté Brandenburg | à 2555 cases au sud-est de Brandenburg ; près de Coalfield (35 cases) | 3454, 8208, 0 |
| 5 | hors ville, côté Brandenburg | à 2569 cases au sud-est de Brandenburg ; près de Coalfield (45 cases) | 3454, 8226, 0 |
| 6 | hors ville, côté Brandenburg | à 2583 cases au sud-est de Brandenburg ; près de Coalfield (59 cases) | 3454, 8243, 0 |
| 7 | hors ville, côté Brandenburg | à 2517 cases au sud-est de Brandenburg ; près de Coalfield (42 cases) | 3455, 8164, 0 |
| 8 | hors ville, côté Brandenburg | à 2581 cases au sud-est de Brandenburg ; près de Coalfield (32 cases) | 3478, 8224, 0 |
| 9 | hors ville, côté Brandenburg | à 2545 cases au sud-est de Brandenburg ; près de Coalfield (14 cases) | 3483, 8178, 0 |
| 10 | hors ville, côté Brandenburg | à 2532 cases au sud-est de Brandenburg ; près de Coalfield (35 cases) | 3490, 8158, 0 |
| 11 | hors ville, côté Brandenburg | à 2592 cases au sud-est de Brandenburg ; près de Coalfield (34 cases) | 3496, 8226, 0 |
| 12 | hors ville, côté Brandenburg | à 2611 cases au sud-est de Brandenburg ; près de Coalfield (51 cases) | 3512, 8238, 0 |
| 13 | hors ville, côté Brandenburg | à 2601 cases au sud-est de Brandenburg ; près de Coalfield (42 cases) | 3514, 8225, 0 |
| 14 | hors ville, côté Brandenburg | à 2585 cases au sud-est de Brandenburg ; près de Coalfield (31 cases) | 3516, 8204, 0 |
| 15 | hors ville, côté Brandenburg | à 2595 cases au sud-est de Brandenburg ; près de Coalfield (47 cases) | 3532, 8204, 0 |
| 16 | hors ville, côté Brandenburg | à 2586 cases au sud-est de Brandenburg ; près de Coalfield (63 cases) | 3549, 8182, 0 |

</details>

<details><summary>Vieilles maisons de Coalfield : chambres (Manuels) : 22 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | hors ville, côté Brandenburg | à 2501 cases au sud-est de Brandenburg ; près de Coalfield (73 cases) | 3416, 8170, 0 |
| 2 | hors ville, côté Brandenburg | à 2516 cases au sud-est de Brandenburg ; près de Coalfield (55 cases) | 3433, 8176, 0 |
| 3 | hors ville, côté Brandenburg | à 2545 cases au sud-est de Brandenburg ; près de Coalfield (52 cases) | 3436, 8209, 0 |
| 4 | hors ville, côté Brandenburg | à 2550 cases au sud-est de Brandenburg ; près de Coalfield (44 cases) | 3444, 8210, 0 |
| 5 | hors ville, côté Brandenburg | à 2521 cases au sud-est de Brandenburg ; près de Coalfield (44 cases) | 3446, 8174, 1 |
| 6 | hors ville, côté Brandenburg | à 2582 cases au sud-est de Brandenburg ; près de Coalfield (61 cases) | 3451, 8243, 0 |
| 7 | hors ville, côté Brandenburg | à 2514 cases au sud-est de Brandenburg ; près de Coalfield (46 cases) | 3453, 8160, 0 |
| 8 | hors ville, côté Brandenburg | à 2507 cases au sud-est de Brandenburg ; près de Coalfield (51 cases) | 3454, 8152, 0 |
| 9 | hors ville, côté Brandenburg | à 2557 cases au sud-est de Brandenburg ; près de Coalfield (36 cases) | 3454, 8212, 0 |
| 10 | hors ville, côté Brandenburg | à 2571 cases au sud-est de Brandenburg ; près de Coalfield (47 cases) | 3454, 8228, 0 |
| 11 | hors ville, côté Brandenburg | à 2535 cases au sud-est de Brandenburg ; près de Coalfield (31 cases) | 3456, 8184, 1 |
| 12 | hors ville, côté Brandenburg | à 2582 cases au sud-est de Brandenburg ; près de Coalfield (31 cases) | 3480, 8224, 0 |
| 13 | hors ville, côté Brandenburg | à 2545 cases au sud-est de Brandenburg ; près de Coalfield (14 cases) | 3482, 8179, 0…1 |
| 14 | hors ville, côté Brandenburg | à 2571 cases au sud-est de Brandenburg ; près de Coalfield (16 cases) | 3484, 8209, 0…1 |
| 15 | hors ville, côté Brandenburg | à 2535 cases au sud-est de Brandenburg ; près de Coalfield (34 cases) | 3493, 8159, 0 |
| 16 | hors ville, côté Brandenburg | à 2589 cases au sud-est de Brandenburg ; près de Coalfield (31 cases) | 3496, 8223, 0 |
| 17 | hors ville, côté Brandenburg | à 2604 cases au sud-est de Brandenburg ; près de Coalfield (44 cases) | 3514, 8228, 0 |
| 18 | hors ville, côté Brandenburg | à 2614 cases au sud-est de Brandenburg ; près de Coalfield (54 cases) | 3514, 8240, 0 |
| 19 | hors ville, côté Brandenburg | à 2587 cases au sud-est de Brandenburg ; près de Coalfield (32 cases) | 3515, 8207, 0 |
| 20 | hors ville, côté Brandenburg | à 2571 cases au sud-est de Brandenburg ; près de Coalfield (41 cases) | 3526, 8180, 1 |
| 21 | hors ville, côté Brandenburg | à 2598 cases au sud-est de Brandenburg ; près de Coalfield (51 cases) | 3536, 8206, 0 |
| 22 | hors ville, côté Brandenburg | à 2587 cases au sud-est de Brandenburg ; près de Coalfield (66 cases) | 3552, 8182, 0 |

</details>

<details><summary>Coalfield : couloir (Manuels) : 1 bâtiment</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | hors ville, côté Brandenburg | à 2534 cases au sud-est de Brandenburg ; près de Coalfield (35 cases) | 3493, 8158, 0 |

</details>

<details><summary>Coalfield : bureau du shérif (Manuels) : 1 bâtiment</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | hors ville, côté Brandenburg | à 2551 cases au sud-est de Brandenburg ; près de Coalfield (11 cases) | 3488, 8182, 0 |

</details>

<details><summary>Prêteurs sur gages (Page de Bible) : 8 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Brandenburg | près de Pondview Shopping Center (86 cases) | 1996, 6379, 0 |
| 2 | Louisville | près de Havisham Hotel (330 cases) | 12323, 1330, 0 |
| 3 | Louisville | près de Havisham Hotel (318 cases) | 12373, 1469, 0 |
| 4 | Louisville | près de Havisham Hotel (177 cases) | 12489, 1384, 0 |
| 5 | Louisville | près de Iroquois Park (341 cases) | 13122, 2975, 0 |
| 6 | Muldraugh | — | 10762, 10336, 0 |
| 7 | Rosewood | — | 8059, 11598, 0 |
| 8 | Rosewood | — | 8248, 11866, 0 |

</details>

<details><summary>Églises (Page de Bible) : 36 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Brandenburg | près de Brandenburg Detention Center (216 cases) | 1558, 5746, 0 |
| 2 | Echo Creek | — | 3543, 11205, 0 |
| 3 | Ekron | — | 445, 9922, 0…4 |
| 4 | Fallas Lake | — | 7224, 8532, 0…3 |
| 5 | Irvington | — | 2433, 14228, 0…1 |
| 6 | Irvington | — | 2722, 13834, 0 |
| 7 | Louisville | près de Louisville State University (329 cases) | 12409, 1928, 0 |
| 8 | Louisville | près de Havisham Hotel (287 cases) | 12411, 1472, 0…2 |
| 9 | Louisville | près de Chapelmount Downs (330 cases) | 12428, 3025, 0 |
| 10 | Louisville | près de St. Peregrin Hospital (360 cases) | 12608, 3371, 0 |
| 11 | Louisville | près de St. Michael's Cathedral (26 cases) | 12727, 1391, 0 |
| 12 | Louisville | près de St. Michael's Cathedral (16 cases) | 12764, 1393, 0…6 |
| 13 | Louisville | près de Fossoil Field (265 cases) | 12777, 1677, 0…5 |
| 14 | Louisville | près de Louisville Train Station (389 cases) | 12866, 2857, 0…1 |
| 15 | Louisville | près de Fossoil Field (132 cases) | 13147, 1530, 0 |
| 16 | Louisville | — | 13176, 3165, 0 |
| 17 | Louisville | — | 13667, 2548, 0…1 |
| 18 | March Ridge | — | 10329, 12788, 0 |
| 19 | Muldraugh | — | 10731, 9720, 0 |
| 20 | Muldraugh | — | 10763, 10166, 0…3 |
| 21 | Riverside | — | 6563, 5368, 0…1 |
| 22 | Rosewood | — | 8132, 11516, 0…6 |
| 23 | Rosewood | — | 8286, 11532, 0 |
| 24 | Rosewood | — | 8368, 11388, 0…1 |
| 25 | West Point | — | 11084, 6693, 0 |
| 26 | West Point | — | 11936, 6982, 0 |
| 27 | West Point | — | 11977, 7000, 0…2 |
| 28 | hors ville, côté Brandenburg | à 2512 cases au sud-est de Brandenburg ; près de Coalfield (70 cases) | 3416, 8183, 0 |
| 29 | hors ville, côté Fallas Lake | à 1799 cases au sud-ouest de Fallas Lake | 5866, 9426, 0 |
| 30 | hors ville, côté Fallas Lake | à 1777 cases au sud-ouest de Fallas Lake | 5893, 9422, 0 |
| 31 | hors ville, côté March Ridge | à 2910 cases au sud-ouest de March Ridge ; près de Camp Arthur (369 cases) | 8118, 14904, 0 |
| 32 | hors ville, côté Muldraugh | à 1945 cases au nord-est de Muldraugh | 12451, 8974, 0…1 |
| 33 | hors ville, côté Riverside | à 714 cases à l'ouest de Riverside | 5738, 5382, 0 |
| 34 | hors ville, côté Rosewood | à 641 cases à l'ouest de Rosewood ; près de Kentucky State Prison (173 cases) | 7531, 11792, 0…2 |
| 35 | hors ville, côté Valley Station | à 678 cases au nord-ouest de Valley Station | 12849, 4958, 0 |
| 36 | hors ville, côté Valley Station | à 1143 cases à l'est de Valley Station | 14550, 4976, 0 |

</details>

<details><summary>Réserves de l'armée (Note BRAISE) : 18 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Louisville | près de Knox Boundary Camp (352 cases) | 12720, 3969, 0 |
| 2 | hors ville, côté Brandenburg | à 776 cases au nord-ouest de Brandenburg ; près de Brandenburg Detention Center (372 cases) | 1504, 5524, 0 |
| 3 | hors ville, côté Brandenburg | à 763 cases au nord-ouest de Brandenburg ; près de Brandenburg Detention Center (369 cases) | 1515, 5532, 0 |
| 4 | hors ville, côté Brandenburg | à 702 cases au nord-ouest de Brandenburg ; près de Brandenburg Detention Center (286 cases) | 1516, 5622, 2 |
| 5 | hors ville, côté Echo Creek | à 971 cases à l'ouest d'Echo Creek | 2618, 10928, 0 |
| 6 | hors ville, côté Echo Creek | à 2475 cases au sud-est d'Echo Creek | 5546, 12468, -16…-13 |
| 7 | hors ville, côté Valley Station | à 1350 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (64 cases) | 12496, 4318, 0 |
| 8 | hors ville, côté Valley Station | à 1412 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (53 cases) | 12528, 4206, 2 |
| 9 | hors ville, côté Valley Station | à 1387 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (22 cases) | 12528, 4238, 0 |
| 10 | hors ville, côté Valley Station | à 1307 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (90 cases) | 12528, 4348, 2 |
| 11 | hors ville, côté Valley Station | à 1380 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (25 cases) | 12536, 4240, 0 |
| 12 | hors ville, côté Valley Station | à 1347 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (69 cases) | 12586, 4242, 0 |
| 13 | hors ville, côté Valley Station | à 1202 cases au nord de Valley Station | 13436, 4076, 0 |
| 14 | hors ville, côté Valley Station | à 1191 cases au nord de Valley Station | 13618, 4098, 2 |
| 15 | hors ville, côté Valley Station | à 1673 cases au nord-est de Valley Station | 14542, 4013, 0 |
| 16 | hors ville, côté Valley Station | à 2539 cases au nord-est de Valley Station | 15588, 3911, 0 |
| 17 | hors ville, côté Valley Station | à 2569 cases au nord-est de Valley Station | 15628, 3920, 0 |
| 18 | hors ville, côté Valley Station | à 2575 cases au nord-est de Valley Station | 15650, 3944, 2 |

</details>

<details><summary>Salles de contrôle (Note BRAISE) : 3 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | hors ville, côté Riverside | à 1824 cases au sud-ouest de Riverside | 4835, 6279, 0 |
| 2 | hors ville, côté Rosewood | à 1342 cases au sud-ouest de Rosewood | 7170, 12568, 0 |
| 3 | hors ville, côté Valley Station | à 1155 cases au nord-ouest de Valley Station ; près de Knox Boundary Camp (230 cases) | 12705, 4392, 0 |

</details>

<details><summary>Bunker de March Ridge (Note BRAISE) : 1 bâtiment</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | March Ridge | — | 9958, 12626, -4 |

</details>

<details><summary>Surplus de l'armée (Note BRAISE, rare) : 7 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Irvington | — | 2236, 14228, -1 |
| 2 | Louisville | — | 12224, 1325, 0 |
| 3 | Louisville | près de Grand Ohio Mall (63 cases) | 13560, 1270, 0 |
| 4 | Muldraugh | — | 10757, 10350, 0 |
| 5 | hors ville, côté Echo Creek | à 994 cases à l'ouest d'Echo Creek | 2596, 10896, 0 |
| 6 | hors ville, côté Fallas Lake | à 2172 cases au sud-ouest de Fallas Lake | 5466, 9513, 0 |
| 7 | hors ville, côté Irvington | à 887 cases au sud-ouest d'Irvington | 1775, 14787, 0 |

</details>

<details><summary>Librairies (Manuels) : 20 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Brandenburg | près de PS Delilah (121 cases) | 2123, 5782, 0 |
| 2 | Fallas Lake | — | 7256, 8436, 0 |
| 3 | Louisville | près de Havisham Hotel (339 cases) | 12374, 1511, 0 |
| 4 | Louisville | près de Havisham Hotel (131 cases) | 12536, 1258, 0 |
| 5 | Louisville | près de Louisville State University (357 cases) | 12562, 1932, 0…1 |
| 6 | Louisville | près de St. Michael's Cathedral (129 cases) | 12738, 1532, 7 |
| 7 | Louisville | près de Cardinal Plaza (37 cases) | 12814, 1312, 0 |
| 8 | Louisville | près de Louisville Bruiser Factory (119 cases) | 13184, 1253, 0 |
| 9 | Louisville | près de Iroquois Park (329 cases) | 13221, 2976, 0 |
| 10 | Louisville | près de Fossoil Field (232 cases) | 13241, 1659, 0 |
| 11 | Louisville | près de Louisville Bruiser Factory (73 cases) | 13349, 1289, 0 |
| 12 | Louisville | — | 13382, 3050, 0 |
| 13 | Louisville | près de Grand Ohio Mall (83 cases) | 13526, 1398, 0 |
| 14 | Muldraugh | — | 10609, 10370, 0 |
| 15 | Riverside | — | 6430, 5264, 0…1 |
| 16 | Rosewood | — | 8083, 11512, 0 |
| 17 | Rosewood | — | 8127, 11592, 0…1 |
| 18 | Valley Station | près de Crossroads Mall (367 cases) | 13606, 5671, 0 |
| 19 | West Point | — | 11897, 6881, 0 |
| 20 | hors ville, côté Valley Station | à 762 cases au sud-est de Valley Station ; près de Crossroads Mall (40 cases) | 13926, 5872, 0 |

</details>

<details><summary>Bibliothèques (Manuels) : 29 bâtiments</summary>

| # | Ville ou lieu | Repère | x, y, étage |
|---|---|---|---|
| 1 | Brandenburg | près de Pondview Shopping Center (223 cases) | 2059, 6204, 0 |
| 2 | Ekron | — | 452, 9795, 0 |
| 3 | Ekron | — | 791, 9822, 1 |
| 4 | Irvington | — | 2238, 14359, 0 |
| 5 | Louisville | — | 12327, 3245, 0 |
| 6 | Louisville | — | 12436, 1842, 1 |
| 7 | Louisville | près de Havisham Hotel (178 cases) | 12561, 1470, 0…1 |
| 8 | Louisville | près de St. Michael's Cathedral (377 cases) | 12622, 1757, 1 |
| 9 | Louisville | près de St. Michael's Cathedral (127 cases) | 12715, 1525, 22…23 |
| 10 | Louisville | près de Louisville General Hospital (131 cases) | 12937, 1912, 0 |
| 11 | Louisville | — | 12968, 3189, 0 |
| 12 | Louisville | — | 13442, 1893, 0 |
| 13 | Louisville | près de Iroquois Park (383 cases) | 13515, 2891, 2 |
| 14 | Louisville | — | 13575, 2975, 2 |
| 15 | Louisville | près de Iroquois Park (390 cases) | 13579, 2798, 0 |
| 16 | Louisville | près de Grand Ohio Mall (236 cases) | 13695, 1537, 0 |
| 17 | March Ridge | — | 10055, 12745, 0…1 |
| 18 | Muldraugh | — | 10692, 10312, 0 |
| 19 | Riverside | — | 6224, 5212, 1…2 |
| 20 | Riverside | — | 6487, 5418, 2 |
| 21 | Riverside | — | 6544, 5208, 1 |
| 22 | Rosewood | près de Kentucky State Prison (113 cases) | 7600, 11800, 1 |
| 23 | Rosewood | — | 8143, 11522, 0 |
| 24 | Rosewood | — | 8244, 11549, 0 |
| 25 | Rosewood | — | 8330, 11614, 0 |
| 26 | West Point | — | 11363, 6772, 0 |
| 27 | hors ville, côté Brandenburg | à 1543 cases au sud-ouest de Brandenburg | 1221, 7368, 0…1 |
| 28 | hors ville, côté Rosewood | à 721 cases à l'ouest de Rosewood ; près de Kentucky State Prison (265 cases) | 7444, 11762, 0 |
| 29 | hors ville, côté West Point | à 1575 cases à l'ouest de West Point | 10091, 6668, 0…1 |

</details>

Sur la carte du jeu (touche M), activez « Noms de rues » et cherchez la ville ou le repère indiqué. Les
coordonnées servent en mode debug (Téléporter) ou à un admin (`/teleportto x,y,z`).

Comment la carte et ces tableaux sont refaits : [developper.md](developper.md#images-du-readme-et-des-docs).
