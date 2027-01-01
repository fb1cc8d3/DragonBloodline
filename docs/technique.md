# Comment marche Dragon Bloodline

Ce document reprend la partie technique de l'ancien README : comment le mod fait voler un dragon dans un jeu qui
n'en a pas, avec, pour chaque point, la preuve dans le code du jeu 42.22.2 ou l'essai en jeu qui l'a vérifié. Ce
qui n'est pas vérifié est marqué ⏳. Aucun code du jeu n'est recopié : seuls des noms de classes, de méthodes et de
fichiers sont cités. Le résumé pour les joueurs est dans la section « Comment ça marche » du
[README](../README.fr.md).

## Sommaire

- [En une phrase](#en-une-phrase)
- [Fiche, moodles, soins (0.5)](#fiche-moodles-soins-05)
- [Compatibilité](#compatibilité)
- [Limites connues](#limites-connues)
- [Langues](#langues)

Les objets techniques du dragon et l'organisation du dépôt : [developper.md](developper.md). Le multijoueur en
détail : [multijoueur.md](multijoueur.md).

## En une phrase

En une phrase : le dragon est un personnage invisible du mod, dessiné par le jeu à chaque image comme un
objet en 3D, et le joueur est maintenu assis sur sa selle pendant que ses touches dirigent le vol ; depuis la 0.4,
le serveur tient pour chaque Dragonnier son dragon, son endurance et ses charges, et la compétence du jeu
« Dressage de dragon » dit ce qu'il a le droit de faire.
Vérifications faites dans le code du jeu 42.22.2 (classes et fichiers dans [sources.md](sources.md#code-du-jeu-42222)).

### Le métier, le trait, la compétence (0.4)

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
  Le mod garde donc l'XP gagnée hors du monde en réserve, sur le serveur seulement, dans les données de la partie
  (`xpKept[compte] = { n, who = nom complet }`, 0.10.9), vidée à la mort (`OnCharacterDeath`, `Skill.forget`, et
  `isDead()` dans `Server.payXp`) et refusée à un personnage d'un autre nom. Un personnage renommé par un
  administrateur (fenêtre Statistiques du joueur) la garde, 0.10.10 : le serveur note le nom du personnage de chaque
  compte (`names`, `Skill.followName`, chaque seconde et avant la lettre) ; un autre nom sans mort entre les deux est
  un renommage, et la réserve et les listes de la lettre et du sifflet suivent le nouveau nom ; la mort efface la note
  (`Skill.forget`), un nouveau personnage la refait (`OnNewGame`, `Skill.newCharacter`). 0.10.11 : `Skill.addXp` et
  `Skill.forget` suivent le nom avant de comparer (une XP ou une mort dans la seconde qui suit un renommage), et un
  nouveau personnage vide la réserve de son compte (celle d'un personnage d'avant, même du même nom). 0.10.12 : la mort
  d'un animal (`IsoAnimal` hérite d'`IsoPlayer`, lance `OnCharacterDeath` et a « Bob » pour compte) est écartée, et
  `Skill.forget` ne suit un renommage que pour le personnage vu en dernier sur ce compte (`lastSeen`). 0.10.13 : sans
  personnage vu sur ce compte (démarrage, chargement), seulement pour un joueur en ligne (la mort d'un personnage non
  joueur d'un autre mod, un `IsoPlayer` lui aussi, n'est pas un renommage), et `lastSeen` oublie chaque seconde les
  joueurs partis (`Skill.pruneSeen`). Par compte sans nom jusqu'à la 0.10.7 : un
  dragonnier mort en plein vol la laissait au personnage suivant. Dans les données du personnage en 0.10.8
  (`DBL_xpKept`, plus lu) : le jeu du joueur renvoie toute sa copie de ces données au serveur à chaque changement de
  vêtement (`ISHotbar:savePosition` → `transmitModData`) ou recette mise en favori (`ISWidgetTitleHeader`), et une
  clé que seul le serveur écrit y est effacée. Le mod la verse chaque seconde dès que c'est possible
  (`Skill.addXp`, `Skill.payBank`, `Server.payXp`). Multiplicateurs appliqués par le jeu : `IsoGameCharacter$XP.AddXP`
  (bonus de départ : 0 → × 0,25, 1 → × 1, 2 → × 1,33, sans bonus → × 0,25 ; Surdoué, Lent d'esprit, livre,
  multiplicateur de partie). Quand l'option du jeu « Utiliser le multiplicateur global » est décochée, le jeu lit
  `MultiplierConfig.<compétence>` sans vérifier qu'elle existe : sans l'option du mod
  `MultiplierConfig.DBL_DragonHandling`, chaque gain d'XP planterait (même parade que le mod Fletcher).
- **Les paliers** (`DBL_Skill.lua`, partagé) : le jeu du joueur les applique tout de suite (altitude, vitesse,
  course, souffle, incendies), et le serveur les revérifie avec le niveau qu'il connaît : il ramène une altitude
  ou une vitesse trop haute (`Server.limitRide`), refuse un souffle trop tôt ou un passager avant le niveau 4. Il
  ne croit ni le sol annoncé par le joueur (il le calcule lui-même, sauf là où il n'a pas la carte), ni une vitesse
  annoncée plus haute que celle du palier (elle sert à regarder les toits devant le dragon) ; épuisé, il fait
  lui-même descendre le dragon d'au moins 0,9 étage/s (et le jeu du cavalier ne le fait plus redécoller tout seul
  quand « avancer » est tenu, 0.10.9) ; un souffle à plus de 60° du cap du dragon suit ce cap, et
  ses vrais feux doivent être dans le cône. Si `media/perks.txt` n'est pas chargé (`Perks.FromString` rend
  `Perks.MAX`), tout est débloqué, comme avec la progression décochée.
- **Personnages d'avant la 0.4** : au « bonjour » du joueur (aussi en solo), le serveur donne une fois le niveau 2
  (150 XP, sans multiplicateur) à un personnage qui a le trait sans bonus de départ (`Skill.grantStart`,
  marqué « donné » seulement quand le niveau est vraiment monté, sinon il réessaie chaque seconde ; la marque est
  dans les données du personnage, `DBL_startGiven`, depuis la 0.10.8 : par compte avant, un personnage recréé n'avait
  plus rien ; si le renvoi du jeu l'efface, le test du niveau suffit), et lui crée son dragon (`Server.ensureDragon`). En solo, il reprend le dragon de la famille sur lequel il
  est assis ou qu'il avait appelé ; en multijoueur, seulement celui que **son compte** montait à l'arrêt du serveur
  (`d.legacyRider`, noté au démarrage par `Server.startCleanup` ; ce dragon attend son cavalier au lieu de
  disparaître), jamais d'après le numéro en ligne, redonné à chaque connexion. Aucun dragon sauvage n'est effacé.

### Votre dragon, l'endurance, le souffle (0.4)

- **Votre dragon** est un dragon comme les autres (une table Lua dans les données de la partie), avec en plus un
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

### Les robes (0.4.2)

- **Même maillage, une autre texture** : le jeu prend la texture dans le script de modèle (`ModelScript`), pas dans
  l'objet ; le mod a donc un script `model` par image et par robe (236 blocs dans `DBL_Models3D.txt` depuis la 0.6.1 :
  `DBLF_fly_00` pour la Rouille, `DBLF_fly_00_N`, `_G`, `_P` pour les autres, même `mesh`, autre `texture`), et
  toujours un seul objet caché par image (59 depuis la 0.6.1). Chaque exemplaire reçoit le modèle de sa robe par
  `item:setWorldStaticModel(nom)` (appel du Lua du jeu, `ServerCommands.lua`) : `InventoryItem.getWorldStaticItem` lit
  d'abord `modData.worldStaticModel`. Le jeu ne charge chaque `.glb` qu'une fois pour toutes les textures
  (`AssetManager.load`) ; seules 3 textures s'ajoutent (1,6 Mo).
- **Préchargement de toutes les robes** : un modèle en cours de chargement n'est pas dessiné du tout ; sans
  préchargement, un dragon d'une robe pas encore vue serait invisible un instant. Le mod dessine donc au départ les
  modèles de toutes les robes (236 depuis la 0.6.1 : 59 images × 4 robes), même règle qu'avant (4 s au moins, chaque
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

### Les formes (0.4.3)

- **Une forme = un autre jeu de maillages** (59 par forme depuis la 0.6.1 ; 48 avec le maillage allégé de la 0.6.0 ; 75 en 0.4.3), tirés du même modèle de bocdagla : os mis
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
  modèles que le dessin demandera (236 depuis la 0.6.1 : 59 images × 4 robes, chacune dans sa forme), même règle
  qu'avant.
- **Option décochée** : toutes les robes reviennent à « R », donc à la forme actuelle. Une forme dont les fichiers
  manquent est remplacée par la forme actuelle (`Robes.shapeOfRobe`).

### Le dragon allégé (livré en 0.6.0, retiré en 0.6.1)

- La 0.6.0 livrait une version allégée « D » (choisie sur une page de comparaison) : maillage simplifié dans Blender
  (« Decimate Collapse » à 50 %, 3 292 → 1 958 triangles pour la Rouille), repos en 8 images au lieu de 16 et
  attaque en 8 au lieu de 11 ; mod de 36,4 Mo.
- Vu en jeu le 2026-12-04, de près : « vraiment moins beau, on dirait des blocs ». La 0.6.1 livre de nouveau le
  maillage complet et toutes les images : 59 images par forme, 236 modèles préchargés, 41,5 Mo de `.glb`, mod de
  53,0 Mo (64,0 Mo en 0.5.3, avec la marche jamais affichée).
- Les outils de l'allègement restent dans `docs/outils/leger/` (`versions_legeres.py` fabrique, applique et vérifie
  une version), pour une prochaine version plus belle et légère.

### Les besoins de votre dragon (0.5)

- **Où** : toutes les règles et valeurs sont dans `DBL_Needs.lua` (partagé) ; le serveur (en solo, votre jeu) les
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
  celle par défaut) ; la faim et le rattrapage restent en temps de jeu. « Trop nerveux » dure tant que l'humeur dépasse 80, puis 10 minutes de jeu (`Needs.updateFlags` repousse l'heure).
- **Propriétaire déconnecté** (multijoueur, point 5) : `frozen(d)` ; `Needs.freezeFor` avance `needsAt`, `seenAt`,
  `fledUntil` et `nervousUntil` du temps passé, donc rien ne bouge. À son retour (nouvel objet joueur sur le serveur,
  ou son `hello`), le temps où aucun tic n'a tourné (serveur resté vide sans pause) est figé lui aussi, même si la
  minute du serveur passe avant le `hello`, et avant qu'une fuite soit posée. Au nid (`ctx.atNest`), la faim est plafonnée à 0,5 et il n'y a pas de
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
  plein). Sur un serveur, un joueur ne nourrit qu'une fois toutes les 2,5 s en moyenne (`FEED_EVERY_MS`), trois repas
  d'avance au plus (`tooSoon`, `noteCare`) : ceux d'une file arrivent ensemble après un gel du réseau. Pas de limite en
  solo, où le temps accéléré raccourcit l'action. De même pour les cuissons et les soins.
- **Défense** (lien 80) : le serveur choisit le zombie collé au cavalier en selle au sol, ou à son propriétaire à pied
  à 2 cases au plus de lui posé, au même étage (`DEFEND_OWNER_DIST`) ; le jeu qui le contrôle le tue (`Kill`), comme
  pour les zombies du souffle (un zombie tué par un autre jeu reviendrait au paquet suivant de son propriétaire).
  Journal : `claw: dragon #… asks the player who controls zombie … to kill it` (serveur), puis chez les joueurs
  `claw: zombie … killed here` ou `… is controlled by another player` (point 15) : ✅ vu en jeu avec la 0.10.36.
- **Feu sous lui** : tout feu le blesse ; le lien ne baisse que si ce dragon a soufflé dans la minute (`r.breathMs`).
- **Fuite** : en l'air avec un cavalier ou un passager, il ne s'enfuit pas (il les lâcherait) : il se pose d'abord,
  puis le serveur libère le passager au sol (`canFleeNow`).
- **Partie d'avant la 0.5** : un dragon déjà connu commence au lien 60, pour qu'un cavalier de niveau 4 garde son
  passager ; un dragon neuf commence à 30.
- **Fiche, moodles et ligne au-dessus du cavalier** : une seule fonction, `Dragon.sheetData(info, niveau)`, donne
  tout ce qu'ils montrent (`bars`, `breath`, `moodles`, `label`) ; voir [Fiche, moodles, soins](#fiche-moodles-soins-05).
  En multijoueur, la description reçue porte les états décidés par le serveur (`srv` : a faim, affamé, blessé, agité,
  peut voler, peut cracher du feu) : `Needs.isHungry`, `isStarving`, `isHurt`, `isRestless`, `canBreathe` et
  `Dragon.takeOffBlock` les prennent d'abord (point 7 : une faim de 0,802 arrive arrondie à « 0,80 »).

### L'histoire (0.4)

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
  seule fois par personnage (marque sur le personnage et liste dans les données de la partie du serveur, par compte et
  nom complet ; en multijoueur, la marque est effacée au premier vêtement changé, car la barre d'accès rapide du jeu
  renvoie toute la copie du joueur : la liste décide ; un personnage renommé par un administrateur y garde sa place,
  0.10.10, `Lore.renamed`). Un
  Dragonnier d'avant la 0.4 la reçoit dans la minute de jeu qui suit sa connexion (`EveryOneMinute`) ; en
  multijoueur, le serveur l'envoie alors à son jeu (`sendAddItemToContainer`, comme `server/ClientCommands.lua`
  du jeu).
- **Le butin** : 50 entrées ajoutées à 24 listes de `ProceduralDistributions` (27 entrées dans 16 listes en 0.4) (`OnPreDistributionMerge`), refaites
  quand l'option « Objets de l'histoire dans le butin » de la sauvegarde est connue (`OnInitGlobalModData`, puis
  `ItemPickerJava.Parse`), même méthode que le Retro Ray Gun du même auteur. Seul le serveur (ou le solo) tire le
  butin. Chance par meuble : `ItemPickerJava` (`doRollItemInternal`, `getActualSpawnChance`), calculée par
  `loot_chance.py`.
- **Les Manuels** sont des livres de compétence du jeu : `SkillTrained = DBL_DragonHandling`,
  `LvlSkillTrained` 3, 5, 7 et `NumLevelsTrained = 2`, pages et poids des livres d'Élevage du jeu (`BookHusbandry2`
  à 4). La lecture cherche `SkillBook[compétence]` (`ISReadABook.lua`) : le mod y ajoute la sienne, avec les
  multiplicateurs de l'Élevage (3, 5, 8, 12, 16 ; `XPSystem_SkillBook.lua`). Le jeu refuse un livre dont le dernier
  niveau est sous votre niveau + 1 (`Literature.getMaxLevelTrained` = premier niveau + nombre de niveaux − 1). Si la
  compétence manque, les livres prennent l'Élevage pour ne jamais planter le menu du jeu.
- **Les conseils de chargement** : le jeu prend toutes les clés `UI_quick_tip…` de `UI.json`, aussi celles des
  mods (`GameLoadingState.loadQuickTipList`, recherche 11) ⏳ vu en jeu.
- **Le texte au-dessus du cavalier** est écrit chez lui seul, à chaque image de l'interface (`OnPreUIDraw`, au rythme choisi
  dans les options du jeu, 60 par seconde d'origine ; rien quand l'interface est masquée,
  `getTextManager():DrawStringCentre`).

### Le souffle qui cuit (0.9)

Valeurs et petites vérifications communes : `DBL_Crafts.lua` (partagé). Le serveur (ou le solo) décide de tout et
crée ou retire lui-même chaque objet : il le retire de l'inventaire du joueur puis prévient son jeu
(`sendRemoveItemFromContainer`), ou le crée et l'envoie (`sendAddItemToContainer`, comme la Lettre de Mémé). Le joueur
n'envoie qu'un numéro de dragon ou d'objet ; le serveur choisit les charbons, vérifie l'objet et la distance.

- **Souffle de cokerie** : 8 charbons de bois (`Base.Charcoal` ou `Base.CharcoalCrafted`, sacs compris, sans les favoris) donnent
  4 `Base.Coke`, le rendement du four à dôme du jeu (`MakeCoke`, `entity_dome_kiln_craftRecipe.txt`). C'est un
  souffle « outil » (`toolBreath`, aussi utilisé par `API.useBreath`) : votre dragon posé, vous à pied à côté, palier 2
  de la compétence, pas affamé, une charge. Il coûte la charge, 5 % d'endurance et la faim d'un souffle, et donne
  +2 XP. Le jet est court et bas devant la gueule, sans feu au sol (`breathFx` avec `ck`), relayé aux joueurs proches.
  Sur un serveur, une cuisson toutes les 2,5 s par joueur en moyenne.
- **Écaille de mue** : à chaque caresse acceptée par le serveur (`H.pet`), `Crafts.moltDue` : lien 40, santé 0,5,
  1 chance sur 5 (`ZombRand` du serveur), une par 24 heures de jeu (12 avec un lien de 80). Une écaille par robe
  (`DBL_MoltScaleR/N/G/P`) ; la Pie calcaire n'est jamais à la cueillette.
- **Cueillette** (`DBL_Forage.lua`) : le jeu prépare ses tables de cueillette au chargement de la carte et prévient
  les mods juste avant d'y mettre les objets (événement `preAddItemDefs`, `forageSystem.lua`). Le mod y ajoute trois
  définitions (`forageSystem.addForageDef`) dans la catégorie « Artifacts », chance 1 comme la pièce d'or du jeu
  (`Foraging/Categories/Artifacts.lua`), dans les zones de bois et de champs seulement. Rien si l'option *Écailles de
  mue* est décochée ou s'il n'y a aucun dragon sauvage. Le jeu ajoute ensuite des zones à chaque objet : dans
  `forageSystem.addItemDef`, toute zone « mélangée » (`containsBiomes`) reçoit au moins 1, même si l'objet n'est dans
  aucun de ses biomes (ainsi `Nav`, la route) ; et en jeu, nos écailles se retrouvaient aussi en `TownZone`,
  `TrailerPark` et `ForagingNav`, comme la pièce d'or du jeu (relevé du 2026-12-06 : `forageSystem.itemDefs`, et
  l'écaille dans la table de ville). Depuis la 0.10.1, au signal suivant du jeu (`onAddForageDefs`, juste avant
  `generateLootTable`), le mod retire ces quatre zones de ses trois écailles, et d'elles seules (`Forage.NOT_IN`) ;
  le journal l'écrit (« 12 removed: TownZone,TrailerPark,Nav,ForagingNav »). Revu en jeu en solo, sur serveur dédié et
  en partie hébergée : plus d'écaille dans la table de ville, la pièce d'or inchangée. En multijoueur, le serveur donne
  l'objet ramassé (`forageServer.onPickup`) ⏳ vu en jeu.
- **Onguents du Creux** (`DBL_Crafts.txt`) : trois recettes `craftRecipe` faites comme les cataplasmes du jeu
  (`recipes_medical.txt` : action `MixingMortarPestle`, mortier gardé), avec des objets du jeu seulement. Elles ne
  s'apprennent pas. Chaque ingrédient consommé porte `flags[ItemCount]` : sans lui, le jeu compte la nourriture
  (saindoux, camomille séchée) en portions et non en objets entiers, et une seule camomille entamée suffisait ; la jarre
  est `mode:destroy flags[IsEmpty;ItemCount]` : vide, et retirée (avant la 0.10.1, elle restait dans l'inventaire et
  revenait encore quand l'onguent était vide). Vu en jeu le 2026-12-06 par la vraie fenêtre de fabrication
  (`ISEntityUI.OpenHandcraftWindow`, bouton *Fabriquer*), en solo, sur serveur dédié et en partie hébergée, le serveur
  et le joueur comptant la même chose ; `tests/sim_lore.lua` vérifie ces drapeaux sur les 10 ingrédients. *Soigner* (`H.heal`) : un soin qui guérit toutes les 2 heures de jeu, une fumée par heure ; lien
  +1, XP +1 sur son propre dragon. L'onguent au saindoux a 3 usages (`base:drainable`, `UseDelta = 0.33333334`) : le serveur
  en retire un avec `UseAndSync`, qui prévient le jeu du joueur (comme `ISBuildUtil.lua`), et le jeu remplace l'objet
  vide par sa jarre (`ReplaceOnDeplete = Base.ClayJar`). Pourquoi 0.33333334 : `UseAndSync` envoie aussi un paquet
  ItemStats, qui porte `usages × UseDelta` en flottant 32 bits ; le jeu du joueur refait
  `usages = (int)(getMaxUses() × valeur)`, avec `getMaxUses() = floor(1 / UseDelta)` (`ItemStatsPacket.applyItemStats`,
  `DrainableComboItem`, lus avec `jdis.py`). Avec 0.33 : 3 × 0,66 = 1,98 → 1, le joueur voyait un usage de moins
  que le serveur (vu sur serveur dédié le 2026-12-06). Avec le flottant le plus proche de 1/3, le calcul tombe juste
  (vérifié en jeu : 3 → 2 → 1 → jarre, des deux côtés). `tests/sim_lore.lua` refait ce calcul pour chaque objet à
  usages du mod.
- **Sifflet du Creux** : le modèle du sifflet d'os du jeu (`Whistle_Bone`). Le Dragonnier reçoit celui de sa famille
  avec la Lettre de Mémé (`DBL_LoreServer.lua`) ; un Dragonnier d'avant la 0.9 le reçoit dans la minute de jeu qui
  suit sa connexion, une seule fois, comme la lettre. À la création, seules les données du personnage comptent (0.10.6 :
  la liste de la partie, par compte et nom complet, refusait le sifflet à un personnage recréé sous le nom d'un mort). Les autres sifflets sont du butin (4 listes). *Siffler* (`H.whistle`) : un
  Dragonnier appelle son dragon (la même commande que la touche d'appel). Un survivant jamais présenté fait entendre
  le sifflet autour de lui ; si l'option *Le sifflet attire les sauvages* le permet (par défaut : en solo seulement),
  qu'il est dehors et que la chance d'attaque n'est pas 0, un sauvage libre vient piquer sur lui (`Sim.lure`), une
  fois par jour de jeu et par compte.
- **Saut en parachute** (`H.jump`) : Knox Parachute actif (`getActivatedMods`, même fonction que pour Knox Visitor)
  et un parachute plié porté (`KnoxParachute.Parachute`, `getWornItems`). Le serveur recalcule la hauteur sous la selle
  (3 étages au moins), libère la selle (`riderLost` : le dragon repart, ou se pose doucement s'il porte un passager) ;
  le jeu du cavalier le laisse tomber et Knox Parachute ouvre la voile comme pour toute chute (vu en jeu en solo, sur
  serveur dédié et en partie hébergée).
- **Reposoirs** (`Server.leaveTrace`) : un sauvage qui s'est posé et repart calmement laisse, 1 fois sur 3, 1 ou 2 os
  (crâne de cerf, os de grosse bête, crâne de vache) et, 1 fois sur 4, une écaille de sa robe, posés au sol par le
  serveur (`IsoGridSquare.AddWorldInventoryItem`, qui les envoie lui-même aux joueurs). Jamais au-dessus du sol, jamais
  en ville (zones `TownZone` et `TrailerPark` de la carte, `getWorld():getMetaGrid():getZonesAt`), jamais deux traces
  à moins de 40 cases en 3 jours (12 traces gardées en mémoire).
- **Tertre** (`Server.noteGrave`, `Server.checkGraves`) : à la mort d'un dragon (option *Le dragon peut mourir*), le
  serveur note son tombeau dans les données de la partie : là où il est posé, au nid s'il y était, ou sur le sol sous
  lui s'il meurt en vol (0.10.6 : `DBL.floorZ`, et non l'étage du dernier toit quitté). Toutes les 5 s, là où la carte
  est chargée, il cherche à moins de 3 cases le sprite du cairn de pierres du jeu
  (`location_community_cemetary_01_30`, `entity_stone_cairn.txt`). Trouvé dans les 30 jours : le dragon suivant
  commence au lien 40 au lieu de 30.
- **API pour les autres mods** (`DBL_API.lua`) : signal « après un souffle », filtre des vrais feux, copie du dragon,
  souffle « outil », don d'objets. Détail et exemple : [developper.md](developper.md#lapi-pour-les-autres-mods-09).

Vérifié par les bancs hors jeu (scénario 14 du banc solo, scénario « v » du banc multijoueur) et par 41 mutations ;
vu en jeu le 2026-12-06 en solo, sur serveur dédié et en partie hébergée ([essais.md](essais.md)), les onguents par
la vraie fenêtre de fabrication avec la 0.10.1. Pas encore vus ⏳ : une écaille ramassée par un joueur, l'API utilisée
par un autre mod.

### La radio du Creux (0.10)

Programme, textes et petites fonctions communes : `DBL_Radio.lua` (partagé) ; diffusion : `DBL_RadioServer.lua`
(serveur et solo ; chez un joueur de multijoueur, le fichier s'arrête à sa première ligne, `isClient()`). La radio du
jeu ne diffuse que depuis le serveur : chaque ligne part à tous les joueurs (`ZomboidRadio.SendTransmission` →
`GameServer.sendIsoWaveSignal`), et chaque jeu la donne à ses propres appareils réglés sur la fréquence (comme la
balise de Knox Visitor, lu avec `jdis.py`, jeu 42.22.2).

- **La fréquence des familles** : à l'événement `OnLoadRadioScripts` (lancé par `ZomboidRadio.Init` à chaque
  chargement d'un monde, sur le serveur et en solo), une chaîne `DynamicRadioChannel` (nom traduit, 27200 kHz,
  catégorie `Amateur`, identifiant fixe `DBL-FAM-272`) est ajoutée par `RadioScriptManager.AddChannel(chaîne, false)`,
  qui ne fait rien si la fréquence est déjà prise : le mod relit la chaîne par son identifiant et ne diffuse que si
  c'est la sienne. 27,2 MHz : bande CB, libre dans le jeu (`RadioData.xml` : 89,4 à 107,6 MHz ; AEBS entre 88 et
  108 MHz ; Knox Visitor 243 MHz) ; les radios qui la reçoivent sont celles dont `MinChannel` ≤ 27200 ≤ `MaxChannel`
  (`generated/items/radio.txt`).
- **Earl** : à chaque heure de jeu (`EveryHours`), si c'est une heure où il parle et que la chaîne n'a pas d'émission
  en cours, une émission (`RadioBroadCast`) de ses lignes (`RadioLine`, une couleur pour sa voix, une autre pour le
  sifflet). Le jour est `GameTime.getNightsSurvived()` (0 le premier jour : l'âge du monde, lui, compte à partir de
  7 h) et l'heure `getHour()`. Une ligne dure de 1,5 à 5 s réelles selon sa longueur (`RadioChannel.update`) ; après la
  dernière, la chaîne n'a plus d'émission. Nouvelles (jours 0 à 2, trois émissions qui tournent), noms (jours 3 à 6,
  deux), sifflet (7 et 8), dernier jour (9), puis plus rien : 81 émissions en tout.
- **Le bulletin d'urgence** : le bulletin horaire de l'AEBS est rempli par `WeatherChannel.FillBroadcast`
  (`media/lua/server/radio/ISWeatherChannel.lua`, appelée chaque heure par `DynamicRadio.OnEveryHour` →
  `WeatherChannel.CreateBroadcast`). Le mod l'enveloppe une fois, à `OnLoadRadioScripts` (tout le Lua est chargé) : le
  bulletin du jeu d'abord, puis, s'il y a un passage récent pas encore dit, la ligne du mod, juste après l'intro du
  bulletin (0.10.19 ; à la fin, après un grésillement `WeatherChannel.AddFuzz`, seulement si la liste des lignes manque). Un passage, c'est un dragon sauvage qui entre dans un état de vol (`pass`, `dive`, `climb`,
  `landing`, `takeoff`) : `Sim.setState` → `Sim.listener.changed` (`DBL_Server.lua`) → `RS.onChanged`, gardé dans les
  données de la partie (`radioSeen` : position, heure, « déjà dit »). Il est dit au premier bulletin qui suit, s'il
  date de moins de 2 heures de jeu, une seule fois par passage (depuis la 0.10.6, « déjà dit » est aussi gardé pour
  chaque sauvage, dans `radioTold`, vidé à son départ au loin : avec deux sauvages en vol, le changement d'état de l'un
  ne fait plus redire l'autre, et le passage pas encore dit de l'un n'est pas remplacé par celui de l'autre, déjà
  dit ; depuis la 0.10.7, un passage dit par un bulletin tombé après le départ au loin, le cas courant, n'y est pas
  noté, sinon le passage suivant de ce sauvage ne serait jamais dit, et une partie de la 0.10.5 y reprend son dernier
  passage dit au premier changement d'état) : depuis la 0.10.1, le même sauvage (même numéro) garde
  « déjà dit » quand il se pose, redécolle ou change d'état en vol, jusqu'à ce qu'il reparte au loin (`away` note la fin
  du passage, `ended`) ; son passage suivant sera dit. Avant, chaque changement d'état en vol remettait « déjà dit » à
  faux (relecture du 2026-12-06). Vu en jeu le 2026-12-06 sur serveur dédié et en partie hébergée : vraie
  `RS.aebsLine` sur un bulletin d'essai (passage dit, repos et redécollage pas redits, nouveau piqué après un départ
  redit), puis de vrais bulletins horaires. Le côté de la carte : la grille 3 × 3 des bornes de la carte
  chargée (les cellules qui ont des données, `IsoMetaGrid.getCellData`, depuis la 0.10.20 ; le nord vers les y petits), traduite par les noms de zone du
  bulletin du jeu (`AEBS_zone_name_*`, déjà dans toutes les langues du jeu). Une erreur dans la ligne du mod n'empêche
  jamais le bulletin du jeu.
- **Langue** : la radio parle dans la langue de la machine qui diffuse (le serveur, ou le jeu en solo ;
  `Translator.getLanguage()`). `Radio.text` prend, dans l'ordre : le texte traduit par le jeu (`getTextOrNull`, qui
  n'écrit rien au journal s'il manque) ; sinon nos fichiers `Translate/<langue>/IG_UI.json`, lus une fois par le mod
  (`getModFileReader("DragonBloodline", "media/lua/shared/Translate/FR/IG_UI.json", false)`, chemin depuis le dossier
  `42` du mod, et `Radio.parseJson`, un lecteur des objets JSON plats) ; sinon l'anglais de `Radio.EN`. Il le faut : un
  serveur dédié ou hébergé ne charge pas les traductions des mods (essai du 2026-12-06 : « Missing translation » pour
  toutes nos clés, et aussi pour une clé de Knox Visitor), alors qu'il a celles du jeu, dont les noms de zone de
  l'AEBS : sans cela, la ligne sortait à moitié anglaise (« Low-altitude air activity, du centre sector. »). Une langue
  que le mod n'a pas (`Radio.LANGS`) donne tout en anglais, côté de la carte compris (`Radio.ZONE_EN`, les noms de
  `Translate/EN/DynamicRadio.json` du jeu). Le jeu range « %1 » sous la forme « %1$s » (texte rendu par
  `getTextOrNull` en solo : « secteur du nord-est$s » avant la correction) ; nos fichiers lus par le mod gardent
  « %1 » : `Radio.text` remplace les deux. `tests/sim_lore.lua` vérifie que `Radio.EN` est mot pour mot
  `Translate/EN/IG_UI.json`, que `Radio.parseJson` relit nos 9 fichiers comme le banc, que `Radio.LANGS` est la liste
  de nos dossiers et `Radio.ZONE_EN` celle du jeu.
- **La cassette** (`DBL_Films.lua`, partagé) : une entrée `RecMedia` (catégorie `DBL-VHS`, dix lignes, clés
  `RM_DBL_Films_*` de `Recorded_Media.json`), enregistrée par chaque machine à `OnInitRecordedMedia`
  (`ISRecordedMedia.init`) : chacun la lit dans sa langue. L'objet `DragonBloodline.DBL_FamilyFilms` reprend la VHS
  maison du jeu (`VHS_Home` : icône `Cassette3`, modèle `VHSBox3`) **sans** `MediaCategory` : le butin du jeu donne à
  tout objet qui en a une une cassette au hasard de cette catégorie, ou le retire (`ItemPickerJava.doRollItemInternal`).
  Son `OnCreate` lui pose la cassette du mod (`InventoryItem.setRecordedMediaData`) ; toute catégorie autre que
  « CDs » en fait une VHS (`RecordedMedia.getMediaTypeForCategory`), qui prend le nom traduit de la cassette. La
  catégorie `DBL-VHS` n'est jamais tirée au hasard (`getRandomFromCategory` ne connaît que les CD, les VHS du commerce
  et les VHS maison) : la cassette n'existe que là où le mod la pose (3 listes de butin, `DBL_LoreLoot.lua`). Les
  numéros des cassettes sont gardés dans la sauvegarde et envoyés par le serveur aux joueurs
  (`RecordedMedia.sendRequestData`).

Vérifié par les bancs hors jeu (scénario 15 du banc solo, scénario « w » du banc multijoueur, contrôles de la radio
et de la cassette dans le banc de l'histoire) et par 23 mutations ; vu en jeu le 2026-12-06 en solo, sur serveur dédié
et en partie hébergée ([essais.md](essais.md#état-de-la-version-0100)). Le journal d'un serveur écrit une fois
« Missing translation » pour les 11 textes de la cassette (le serveur ne les affiche pas ; chaque joueur la lit dans
sa langue).

### Le dragon, le vol, le feu (0.1 à 0.3)

- **Le dragon n'est pas un objet du jeu** : les animaux du jeu ne quittent jamais le sol. Chaque dragon est
  une table Lua (position, état, minuteurs) gardée dans les données de la partie
  (`ModData.getOrCreate("DragonBloodline")`, sauvegardées avec elle). Il vole en temps réel (`OnTick`,
  arrêté en pause) ; les attentes (retour, repos, attente d'un dragon appelé) comptent en heures de jeu,
  donc accélérer le temps les raccourcit.
- **La copie de secours (0.10.25, `server/DragonBloodline/DBL_Backup.lua`)** : le jeu n'écrit pas ces données souvent.
  Mesuré le 2026-12-27 en tuant un vrai jeu (42.23.0) : sur un serveur dédié ou dans une partie hébergée,
  `global_mod_data.bin` n'est écrit qu'à l'arrêt normal ; en solo, au début de la partie puis à la sauvegarde. Le
  personnage, lui, l'est toutes les 3 minutes sur un serveur, toutes les 10 secondes en solo (`players.db`). Le mod
  recopie donc ce qui fait un dragon (nom, robe, nid, lien, besoins, endurance, souffles, minuteurs) dans les données
  du personnage (`DBL_backup`), toutes les 10 secondes, avec un numéro qui monte, gardé aussi dans les données de la
  partie. Au premier « bonjour » d'un compte depuis le démarrage, une copie au numéro plus grand veut dire que la
  partie a perdu du temps : le dragon reprend la copie et attend à son nid. Les heures sont décalées de l'écart entre la
  copie et maintenant (l'heure du monde recule elle aussi). Après un arrêt normal, les numéros sont les mêmes : la partie
  garde le dernier mot. Un dragon mort laisse une copie qui le dit, avec un
  numéro de plus (0.10.26 : effacée, elle laissait la partie d'avant rendre le dragon mort). Restent perdus après un plantage : les dragons sauvages (il en
  revient d'autres) et l'emplacement d'un tertre à dresser.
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
  brouillard : le dragon reçoit la lumière du sol sous lui (il s'assombrit la nuit ⏳), le brouillard (✅ pâli comme le reste), et les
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
  le fait aussi juste avant la mise à jour (`OnPlayerUpdate`), pour le joueur de cette machine seulement
  (`getSpecificPlayer(0)`, 0.10.13 : un personnage non joueur d'un autre mod, un `IsoPlayer` créé en Lua, reçoit
  aussi `OnPlayerUpdate` avec le numéro 0, et la 0.10.12 l'emportait sur la selle). Les déplacements du joueur sont ignorés
  et bloqués (`setIgnoreMovement`, `setBlockMovement`) : ce sont ses touches que lit le mod (`isKeyDown`),
  la première et la deuxième de chaque action (`getKey`, `getAltKey`, 0.10.37).
- **Collisions (0.6)** : le mod demande le passage à travers les murs (`setNoClip(true, true)` jusqu'en 42.22 ;
  `setNoClip(true)` depuis la 42.23, qui n'a plus la forme forcée, 0.10.5), mais le jeu n'en
  tient compte qu'en mode debug ou en multijoueur (`PlayerCheats.isCheatAllowed` = `Core.debug || client ||
  server`). Le vol marche quand même sans : le jeu met à jour les personnages (`OnPlayerUpdate`), règle les
  collisions (`IsoMovingObject.postupdate` ramène le personnage à sa dernière position, que le mod a déjà posée sur
  la selle), puis lance `OnTick`, où le mod replace encore le cavalier. Seuls des effets de bord restaient, en solo
  sans debug : un saut de clôture (`checkVaultOver`) ou un choc contre un mur (`checkHitWall`) si le personnage était
  monté en courant. Depuis la 0.6, le mod coupe les collisions du cavalier à chaque remise en selle
  (`setCollidable(false)`, lu seulement par `postupdate` ; le jeu le remet à vrai quand les déplacements ne sont plus
  ignorés) et les rend à la descente. ⏳ à voir en jeu sans `-debug` ([essais_0.6.md](essais_0.6.md)).
- **Les petits gestes du cavalier** (0.10.30) : sans bouger, le jeu joue de temps en temps un geste (variable `Ext`, sous-état
  `sitext`). Trois d'entre eux (`5`, `ShiftWeight`, `Shiver`) prennent les cuisses d'un personnage assis par terre : en
  selle, les jambes se repliaient en tailleur, et le frisson ne finissait pas. Trois nœuds
  (`media/AnimSets/player/sitext/DBL_RideExt*.xml`, `DBL_Riding` + `Ext`, priorité 10) jouent les mêmes gestes avec les os
  du haut du corps seulement, puis l'évènement `ExtFinishing`.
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
  est décalé de 15 cm sur le côté du dragon (`Events.OnZombieUpdate`). « Contrôlé par ce jeu » ne se demande qu'en
  multijoueur (`isClient() and z:isRemoteZombie()`, 0.10.3) : en solo, personne n'a la main sur les zombies et
  `isRemoteZombie()` vaut `true` pour tous ; de la 0.5.3 à la 0.10.2, aucun zombie n'était donc décalé en solo.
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
  0.6.1 : sous chaque case d'air, il crée aussi les cases manquantes jusqu'à l'étage 1. Le jeu prend une case d'étage
  pour un plancher qui cache le sol vu derrière elle si la case juste en dessous n'existe pas (vérifié :
  `FBORenderCutaways$ChunkLevelData.calculateOccludingSquares`, `FBORenderOcclusion.isOccluded`) : à partir de
  l'étage 2, au-dessus d'une rue, le sol caché restait noir, en traînée derrière le dragon (vidéo du joueur,
  2026-12-04).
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
  déchargée. Les zombies enflammés ne propagent pas le feu (`setFireSpreadProbability(0)`) ; la valeur du jeu leur est
  rendue une fois éteints, 30 s après au plus tôt (0.10.26, `Dragon.hush`). Un animal qui prend feu dans ces petites
  flammes est traité pareil (`guardSpread`, 0.10.26). Un zombie qui marche
  dedans prend feu (`IsoGameCharacter.FireCheck` : la case est marquée « burning », marque que `IsoFire.update`
  remet à chaque tic, on ne peut pas l'éviter) : en 0.4 il compte dans la limite du souffle (`Fire.capGroundFires` :
  ce qui reste après les zombies choisis par le serveur ; la limite atteinte, les flammes de ce souffle s'éteignent
  et un zombie de trop est éteint, `StopBurning`).
- **Reprise** : une partie sauvegardée en plein vol reprend en selle au chargement (`OnCreatePlayer`) ⏳.
- **Lua du jeu (Kahlua)** : il n'a ni `next` ni `math.random` ; le mod utilise `ZombRand` /
  `ZombRandFloat`. (`table.sort` existe bien, dans `stdlib.lua` du jeu.)

## Fiche, moodles, soins (0.5)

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
- **Les états viennent du serveur** (multijoueur) : il envoie à votre jeu, avec les valeurs, ce qu'il a décidé (a faim,
  affamé, blessé, agité, peut voler, peut cracher du feu) ; votre jeu s'en sert pour la fiche, les moodles, la ligne, le
  décollage et le souffle (les valeurs arrondies au centième ne décident plus de rien).
- **Nourrir** : le serveur retrouve la viande par son numéro (un entier du jeu jusqu'à 2 147 483 647, vérifié comme
  tel), refuse une boîte de conserve par l'étiquette du jeu `ItemTag.HAS_METAL`, et applique les gains au prorata de la
  faim retirée.
- Le reste (temps, rattrapage, défense, fuite) est décrit plus haut, dans [Les besoins de votre dragon](#les-besoins-de-votre-dragon-05).

## Compatibilité

- **Multijoueur** (depuis la 0.3.0 ; essayé en jeu le 2026-12-05 avec un serveur dédié local et deux jeux sur le
  même ordinateur, ⏳ pas encore à deux sur deux ordinateurs) : serveur dédié ou partie hébergée (« Héberger »).
  Voir [multijoueur.md](multijoueur.md). Le mod doit être installé chez tous les joueurs et sur le serveur.
- **Écran partagé** : seul le premier joueur de chaque ordinateur est géré.
- **Partie existante** : le mod peut être ajouté en cours de partie (les dragons sauvages arrivent dans les
  minutes qui suivent) ; pour devenir Dragonnier, il faut un nouveau personnage. **Passer de la 0.3 à la 0.4** :
  les personnages qui ont le trait le gardent et reçoivent niveau 2, lettre et dragon (en multijoueur, le dragon de
  la famille qu'ils montaient à l'arrêt du serveur, sinon un dragon neuf ; voir
  [jeu.md](jeu.md#devenir-dragonnier)) ⏳ à vérifier en jeu sur une sauvegarde 0.3.
- **Retirer le mod** : ⚠️ ne pas le retirer d'une partie où un personnage a le trait. Au chargement, le jeu ne retrouve
  pas le trait et abandonne la lecture du personnage (`PlayerDB.loadPlayer` : `NullPointerException` dans
  `CharacterTraits.get`, vu en jeu en solo le 2026-12-27, 42.23.0 ; même question pour le métier ⏳). L'XP de Dressage
  de dragon, elle, serait simplement ignorée (`IsoGameCharacter$XP.load` saute une compétence inconnue). Faire une copie
  de la sauvegarde avant.
- **Ce que le mod change dans le jeu de base** : aucun fichier du jeu remplacé. Il ajoute 13 nœuds d'animation
  (actifs seulement en selle), 6 sons, 81 objets (59 techniques, cachés, + 22 : papiers, Manuels, sifflet, écailles,
  onguents), 3 recettes, 413 scripts de modèle (59 images × 4 robes, plus 59 par forme), un métier, un trait,
  une compétence, une entrée de la table `SkillBook`, des objets dans 24 listes de butin, 3 définitions de cueillette
  et 6 conseils de chargement. Deux fonctions du jeu sont enveloppées : `ISReadABook.displayPrintMedia`, pour les
  imprimés du mod seulement (les autres passent par la fonction d'origine), et `WeatherChannel.FillBroadcast` (le bulletin
  du jeu d'abord, puis la ligne du mod).
- **Mods en conflit connus** : aucun connu. Testé (v0.1.0) avec Retro Ray Gun et Plasma Saber chargés. Le
  journal du jeu écrit « mod "DragonBloodline" overrides media/registries.lua » quand un autre mod (comme
  Retro Ray Gun) a aussi ce fichier : ce n'est pas un conflit, le jeu exécute le `registries.lua` de chaque
  mod séparément (`ModRegistries.init`, 42.22.2). Un autre mod qui remplacerait lui aussi
  `ISReadABook.displayPrintMedia` ⏳ non essayé.
- **Knox Parachute** (même auteur, 0.9) : sauter de son dragon en vol avec un parachute plié. Rien n'est changé dans
  Knox Parachute : Dragon Bloodline lit seulement s'il est actif et si le joueur porte son parachute.
- **Les autres mods** peuvent se servir du feu d'un dragon par `DragonBloodline.API` (0.9,
  [developper.md](developper.md#lapi-pour-les-autres-mods-09)).

## Limites connues

Les problèmes qu'un joueur peut rencontrer sont résumés dans la section « Limites connues » du
[README](../README.fr.md). Voici la liste complète.

- ⚠️ **Retirer le mod** d'une partie où un personnage a le trait : le jeu ne sait plus relire ce personnage (voir [Compatibilité](#compatibilité)). Faites d'abord une copie de la sauvegarde.
- **Pas encore vu en jeu** ⏳ (liste à cocher : [essais_0.6.md](essais_0.6.md) ; ce qui a été vu : [essais.md](essais.md)) :
  une partie entière sans mode debug (la 0.6.0 a été essayée sans debug : souffle, endurance, dragon nerveux près des
  zombies) ; le vol haut depuis la correction des cases noires (0.6.1) ; la fiche à la manette ; les Manuels II et
  III ; une ancienne sauvegarde ; le multijoueur sur deux ordinateurs (la griffe a été vue à l'essai multijoueur
  local du 2026-12-05). Vus en jeu le 2026-12-06 : la fiche, la faim, un dragon trop nerveux, sa fuite et son retour,
  le Manuel I, la nuit, la robe Pie, les images 2D, les quatre nouvelles langues, tout le programme d'Earl, l'API. Le
  brouillard et l'attaque d'un dragon sauvage ont été vus avec la 0.5.3 (voir le CHANGELOG). Le rythme de la faim
  (≈ 1,5 à 2,5 kg de viande par jour de jeu) est à ajuster avec l'option « Faim » si c'est trop.
- Défi *Un véritable cataclysme : CDDA* : il vide l'inventaire au départ (`client/Challenge/AReallyCDDAy.lua`), la lettre de Mémé et le
  sifflet du métier avec. Une trouvaille ou le serveur ne les rendent pas.
- En russe, la police manuscrite des papiers (celle du jeu, `handwritten_cyrillic.fnt`) laisse un petit blanc après
  la lettre « з » : la lettre y avance de 14 points pour 11 de large. Les papiers russes du jeu ont le même défaut.
- Pas d'option pour couper l'endurance ou les charges : la « Progression du dragonnier » décochée ne les retire
  pas (mettre « Minutes pour regagner un souffle » à 1 rend les charges presque illimitées).
- Le texte « +1 Dressage de dragon » quand on gagne un niveau : depuis la 42.23, `HaloTextHelper` l'envoie au joueur en
  multijoueur ; pas encore lu à l'écran ⏳.
- Le nid n'est qu'un point : rien n'est dessiné.
- Multijoueur essayé en jeu sur un seul ordinateur (serveur dédié local et deux jeux, 2026-12-05 : voir
  [multijoueur.md](multijoueur.md#état-des-tests)), pas encore à deux sur deux ordinateurs ; vérifié aussi par le banc
  d'essai hors jeu (`tests/sim_mp.lua`). La limite
  de vitesse du serveur laisse encore de la marge (un tricheur pourrait voler à environ 20 cases/s) : elle sera
  resserrée après un essai à deux (compteur `fast` des lignes `ride relay`).
- Un seul passager ; il ne pilote pas, ne crache pas de feu et ne gagne pas d'XP.
- Multijoueur en écran partagé : seul le premier joueur de chaque ordinateur est géré (renversement, textes).
- Pour qu'un joueur monté reste dessiné en plein ciel, chaque ordinateur crée des cases vides en l'air sur son
  passage : autour de son propre personnage (sinon le jeu ne le dessine plus, 0.3.2) et, en multijoueur, autour
  des autres (le jeu efface un joueur distant qui est sur une case inexistante, `PlayerPacket.processClient`) :
  environ 600 cases par minute de vol (test de la 0.3.2), un peu plus en vol haut depuis la 0.6.1 (toute la colonne
  sous chaque case, jusqu'à l'étage 1). Elles ne sont pas sauvegardées et sont libérées quand le
  morceau de carte se décharge (le jeu garde seulement l'étage le plus haut du morceau). 0.6 : en vol bas, la
  vitesse verticale est bornée, pour ne plus en créer jusqu'à 15 étages trop haut.
- Aucune animation du jeu n'est à califourchon : le cavalier a la pose du conducteur de voiture.
- Sans l'option « Affichage des objets 3D », le dragon est en images 2D et cache le cavalier en vol.
- Robes et formes (0.4.2, 0.4.3) : pas encore vues en jeu ⏳ (couleurs réelles, surtout des Noirs la nuit ; durée
  du préchargement des 236 modèles, dont 177 maillages des formes : ligne « 3D: model frames preloaded » du journal ;
  mémoire). Les motifs sont symétriques (même tache des deux côtés : la texture sert aux deux flancs).
- Le cavalier garde la même pose sur toutes les formes : sur le massif, ses mollets entrent d'environ 0,1 case de plus
  dans les flancs ; sur l'élancé et le bélier, un peu moins qu'aujourd'hui.
- Le mod pèse environ 97 Mo depuis la 0.7.0 (dragon lissé, textures 2048 × 1024 ; 53 Mo en 0.6.1 et 0.6.2, 36 Mo en
  0.6.0 avec le maillage allégé, 64 Mo en 0.5.3, 18 Mo en 0.4.2) : les trois formes ajoutent 3 × 59 maillages
  (60 Mo) et 3 × 72 images 2D (6 Mo).
- Seuls les zombies collés à votre dragon posé, les feux sous lui et la famine le blessent (pas les armes des joueurs) ;
  il ne meurt que si l'option « Le dragon peut mourir » est cochée. Soins : le repos, et depuis la 0.9 les trois
  onguents du Creux (pas les bandages du jeu).
- Le dragon ne marche jamais au sol : l'animation de marche n'est plus livrée depuis la 0.6 (elle n'était jamais jouée).
- **0.9 en jeu** : essayée le 2026-12-06 en solo, sur serveur dédié et en partie hébergée (voir
  [essais.md](essais.md)) ; les onguents fabriqués par la vraie fenêtre de fabrication et les tirages de cueillette
  vus avec la 0.10.1. Pas encore vus ⏳ : une écaille ramassée par un joueur, l'API utilisée par un autre mod. Les icônes des nouveaux
  objets sont celles de la version B « gros plan », choisie par l'auteur le 01/01/2027 (0.10.40 ; avant, des icônes du
  jeu : sifflet d'os, herbes écrasées, jarre d'argile cuite, camomille séchée, éclat de silex pour les écailles).
- La Pie calcaire ne laisse jamais d'écaille à la cueillette (seulement à son propre dragon ou au reposoir d'un sauvage
  de cette robe).
- **0.10 en jeu** : essayée le 2026-12-06 en solo, sur serveur dédié et en partie hébergée (voir
  [essais.md](essais.md#état-de-la-version-0101)), avec les jours 4 à 11 du programme d'Earl (solo) et un serveur
  dédié en espagnol (0.10.1). Pas encore vu ⏳ : une cassette ramassée dans une vraie maison (le tirage du butin du jeu
  la donne : 52 fois sur 5 000 remplissages d'étagère de salon de Coalfield).
- La radio parle la langue du serveur pour tout le monde : sur un serveur anglais, un joueur français entend Earl en
  anglais (la cassette, elle, se lit dans la langue de chaque joueur). Une langue que le mod n'a pas : anglais. La
  langue d'un serveur dédié ne vient pas de son `options.ini` (`language=ES` y est resté sans effet) mais de la langue
  de Java, c'est-à-dire du système : « translator: language is ES » avec `-Duser.language=es -Duser.country=ES` sur la
  ligne de commande (essai du 2026-12-06 ; vu : Earl et la ligne de l'AEBS en espagnol, nom du secteur compris).
- Si l'horloge saute pendant un bulletin de l'AEBS (commande d'administrateur), le jeu remplace le bulletin en cours
  par le suivant : la ligne du dragon qui devait finir le premier est perdue (le passage est noté comme dit).

Limites des soins (0.5) :

- **Pas encore testé en jeu** ⏳ : position de la colonne de moodles en écran partagé et avec beaucoup de moodles du
  jeu, taille avec « selon la police », couleurs réelles des fonds (approchées d'après le jeu), netteté des icônes,
  fiche à la manette, griffe en multijoueur (le journal le dira : lignes `claw:`).
- Un seul cavalier par ordinateur : en écran partagé, la colonne et la ligne ne sont là que pour le premier joueur
  en selle.
- La fiche d'un dragon qui n'est pas le vôtre ne montre que sa robe et sa forme.
- Le rythme de la faim (≈ 1,5 à 2,5 kg de viande par jour de jeu) est à juger en jeu : l'option « Faim » le règle.

## Langues

| Langue | Code | Fichiers |
|---|---|---|
| Anglais | EN | `media/lua/shared/Translate/EN/` : `UI.json`, `IG_UI.json`, `ContextMenu.json`, `Sandbox.json`, `ItemName.json`, `Tooltip.json`, `Print_Media.json`, `Print_Text.json` (métier « Hollow Rider », trait « Shown at the Hollow ») |
| Français | FR | `media/lua/shared/Translate/FR/` : mêmes fichiers, mêmes clés ; plus `Mod.json` |
| Espagnol (0.6) | ES, ES_MX, ES_CL, AR | `media/lua/shared/Translate/ES/`, copié tel quel dans `ES_MX/`, `ES_CL/` et `AR/` ; plus `Mod.json` |
| Portugais du Brésil (0.6) | PTBR | `media/lua/shared/Translate/PTBR/` ; plus `Mod.json` |
| Russe (0.6) | RU | `media/lua/shared/Translate/RU/` ; plus `Mod.json` |
| Chinois simplifié (0.6) | CN | `media/lua/shared/Translate/CN/` : tout **sauf les papiers** (`Print_Media.json`, `Print_Text.json`) ; plus `Mod.json` |

Les traductions espagnole, portugaise, russe et chinoise sont **faites par IA, corrections bienvenues** (en
commentaire sur la page Workshop). Le jeu affiche le mod dans sa langue ; une phrase qui manque reste en anglais. Le
nom du mod reste « Dragon Bloodline » partout (la page d'options française s'appelle « Lignée du dragon »). Les mots
du jeu sont repris dans chaque langue (« Inspeccionar », « Кормить », moodles de la faim, options de partie…), les
villes aussi (« Малдро », « Коулфилд »). Les termes du mod (le Creux, Dragonnier, robes, formes, les 30 noms) sont
fixés dans un glossaire tenu avec les outils de documentation de l'auteur (hors dépôt).

**En chinois, les papiers restent en anglais** (le reste est traduit) : la fenêtre d'un papier n'écrit
qu'avec les polices SDF du jeu, qui n'ont aucun caractère chinois (vérifié dans le jeu 42.22.2, comme pour Knox
Visitor). Pour que la Lettre de Mémé, en anglais, puisse écrire le nom du dragon, **les 30 noms du dragon restent en
anglais en chinois**, comme les noms des survivants dans le chinois du jeu.

Vérifié aussi :
- `ES_MX`, `ES_CL` et `AR` ne reprennent pas `ES` tout seuls : sans la copie, ces joueurs verraient l'anglais ;
- `Mod.json` traduit la description de la liste des mods (aussi en français) ;
- la police chinoise du jeu n'a pas tous les caractères simplifiés : les mots ont été choisis parmi ceux qu'elle
  écrit ; il en manque encore quelques-uns (« 游戏 », « 小时 »…), comme dans les textes du jeu (⏳ à voir en jeu) ;
- la taille des papiers : le banc refait le retour à la ligne du jeu avec ses polices, pour chaque langue ; la
  feuille la plus remplie est la Lettre de Mémé (84 %) ; aucun tampon n'a dû bouger ;
- un conseil de chargement tient sur une ligne (1 280 pixels au plus ; le plus large, en russe, 1 093) ;
- contrôle : `check_translations.py . --game "<dossier Java du jeu>"` (outil de documentation de l'auteur, hors dépôt)
  (0 erreur ; 25 avertissements voulus : papiers et noms en chinois, « Inseparable » identique en espagnol, police
  chinoise).
