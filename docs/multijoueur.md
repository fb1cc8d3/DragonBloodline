# Dragon Bloodline en multijoueur

Ce document commence par le multijoueur vu par les joueurs et l'administrateur (repris de l'ancien README, résumé
dans la section « Multijoueur » du [README](../README.fr.md)), puis donne le plan technique de la version 0.3 et ses
ajouts des versions 0.4, 0.5 et 0.9.

## 0. Pour les joueurs et l'administrateur

Ce qui change pour les joueurs : rien, sauf le **passager** (voir [jeu.md](jeu.md#dans-le-jeu-pas-à-pas), point 9).
Tout le monde voit les mêmes dragons au même endroit, les blessures des dragons restent, les incendies du
souffle brûlent chez tout le monde. Chaque Dragonnier a son dragon, lié à son compte.

Qui fait quoi (détail plus bas, § 2, § 11 pour la 0.4, § 12 pour la 0.5, § 13 pour la 0.9) :

| Quoi | Qui |
|---|---|
| Dragons sauvages et appelés (vol, attaques, atterrissage) | le **serveur** (10 fois par seconde), qui envoie leur position aux joueurs proches 4 fois par seconde |
| Dragon monté (pilotage) | l'**ordinateur du Dragonnier**, sans attendre le serveur ; il envoie la position 10 fois par seconde, le serveur la vérifie (vitesse et altitude du palier) et la relaie |
| Le dragon d'un Dragonnier : propriétaire, nom, nid, endurance, charges (0.4) | le **serveur** ; il envoie sa description à son propriétaire seulement |
| XP de Dressage de dragon (0.4) | le **serveur** (`addXp`) ; le jeu la renvoie au joueur chaque seconde ; gagnée en plein vol (copie du serveur hors du monde), elle est gardée et versée une fois posé |
| Paliers de la compétence (0.4) | l'ordinateur du Dragonnier tout de suite, **revérifiés par le serveur** |
| Blessures des dragons | le **serveur** (le jeu efface toute blessure posée par un joueur sur lui-même en moins de 2 s) |
| Vrais incendies du souffle | le **serveur** (un joueur ne peut pas allumer de feu) |
| Zombies enflammés par le souffle | le **serveur** les choisit (0.4) ; l'ordinateur de chaque joueur enflamme ceux qu'il gère |
| Lettre de Mémé, butin de l'histoire (0.4) | le **serveur** |
| Besoins du dragon d'un Dragonnier : lien, faim, santé, humeur (0.5) | le **serveur**, une fois par minute de jeu avec le rattrapage du temps, et toutes les 0,5 s pour ce qui arrive à un dragon posé ; il les envoie à son propriétaire seulement (`dst`), avec les états qu'il a décidés (`sf`) ; figés quand son propriétaire n'est pas connecté |
| Caresser, nourrir (0.5) | l'**ordinateur du joueur** fait l'action (environ 3 s), le **serveur** vérifie, retire la viande de l'inventaire et applique |
| Défense (lien 80, 0.5) : cavalier en selle au sol, ou propriétaire à pied près de son dragon posé | le **serveur** choisit le zombie ; l'ordinateur qui le gère le tue |
| Cokerie, soins avec les onguents du Creux (0.9) | l'**ordinateur du joueur** fait l'action (environ 3 s), le **serveur** vérifie, choisit les charbons ou l'onguent, retire et donne les objets lui-même |
| Écailles de mue, reposoirs, sifflet de la famille, tertre (0.9) | le **serveur** (tirages, objets posés au sol ou donnés, données de la partie) |
| Sifflet d'un survivant jamais présenté (0.9) | le **serveur** décide si un sauvage vient (option coupée par défaut en multijoueur) ; le son est entendu par les joueurs proches |
| Saut en parachute (0.9) | l'ordinateur du cavalier demande, le **serveur** revérifie (parachute, Knox Parachute actif, hauteur) et libère la selle ; Knox Parachute fait le reste chez le cavalier |
| Fiche, moodles et ligne au-dessus du cavalier (0.5) | l'ordinateur de chaque joueur, d'après la description de son dragon et les états du serveur |
| Lecture des papiers et des Manuels (0.4) | chaque ordinateur affiche les textes dans sa langue ; le bonus d'XP du livre est posé par le serveur (`ISReadABook.checkMultiplier` ne tourne pas chez un joueur en multijoueur) ✅ Manuel I lu sur serveur (Dressage au niveau 2) |
| Dessin du dragon, flammes, lumières, sons, texte au-dessus du cavalier | chaque ordinateur, d'après les messages reçus |
| Petites flammes au sol (cosmétiques) | **solo seulement** : le jeu ne les montrerait qu'à celui qui les crée |

### Les cas difficiles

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

### Pour l'administrateur du serveur

- Ajoutez `Mods=DragonBloodline` dans `Zomboid/Server/<serveur>.ini` (et `WorkshopItems=` une fois le mod publié) ;
  le mod doit être installé chez tous les joueurs et sur le serveur.
- Après un plantage du serveur, chacun retrouve son dragon (0.10.25). Pour perdre le moins possible du reste du monde :
  `SaveWorldEveryMinutes` au-dessus de 0 (0 par défaut : rien n'est écrit avant l'arrêt).
- Rien d'autre à régler pour jouer. Les options de partie (depuis la 0.4) sont sur la même page « Lignée du dragon ». Si vous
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
- Téléporter un joueur en selle le fait descendre : il reste où vous l'avez mis, et le dragon rentre (0.10.26). Un
  administrateur invisible n'est pas attaqué par les dragons sauvages.

### Tester à plusieurs

**Héberger une partie** depuis le menu (« Héberger ») suffit pour voler avec un vrai
serveur ; pour voir le passager et ce que voient les autres, il faut un **deuxième ordinateur** (ou un ami)
qui rejoint la partie, ou deux jeux sur le même ordinateur reliés à un serveur dédié local (essai du 2026-12-05). Les lignes `[DragonBloodline]` (mode debug) disent ce qui se passe : `hello from … dragon
rider = …, own dragon #…`, `new dragon #… for …, nest at …`, `skill XP +…`, `ride relay …` (avec `limited … speed /
… altitude / … tired`), `breath #… from …` (zombies, charges, endurance) et `lore: letter given to …` côté serveur ;
`hello sent to the server` (au premier tick du jeu), `hello sent again (no answer yet), try …` (pas de `snap` 3 s
plus tard), `snap received`, `own dragon #…: stamina …`, `remote rider … pinned …` côté joueurs. 0.5 : `dragon #… fed by … rewards
x…`, `needs of dragon #… frozen for … game hour(s) (owner away)` ou `(owner back)`, `claw: …` (serveur et joueurs).

**À vérifier à l'essai à deux** (rien n'est prouvé faux, mais ce n'est pas encore vu) : la mort d'un zombie tué par
le souffle se voit-elle chez les autres joueurs et sur le serveur ? Pour la griffe de défense (lien 80), c'est vu ✅
à l'essai local du 2026-12-05 : le zombie meurt sur le serveur et chez les deux joueurs. Le serveur
choisit le zombie (`Server.defend` dans `DBL_Server.lua`, `Dragon.breathZombies` pour le souffle), puis c'est le jeu
du joueur qui contrôle ce zombie qui le tue ou l'enflamme (`H.claw` dans `DBL_NetClient.lua` ; même règle que pour les
zombies du souffle, recherche 07 § 2) : un zombie tué par un autre jeu reviendrait au paquet suivant de son
propriétaire. Lignes à lire : `claw: dragon #… asks the player who controls zombie … to kill it` (serveur), puis
`claw: zombie … killed here` ou `… is controlled by another player` (joueurs). Mesuré le 2026-12-21 (42.23.0, serveur
dédié) : le zombie tué par le jeu qui le contrôle reste vivant dans la liste du serveur encore 3 à 7 s. Jusqu'à la
0.10.14, la griffe suivante, 3 s plus tard, retombait sur lui (`… already dead here` chez le joueur) : une griffe sur
deux perdue, et il blessait encore le dragon posé. Depuis la 0.10.15, le serveur note les zombies qu'il fait griffer
(`clawed`, 10 s) et ne les compte plus, ni pour la griffe, ni pour la santé et l'humeur du dragon.

### État des tests

**Multijoueur en jeu** : essai réel en local le 2026-12-05 avec la 0.7.1 (un serveur dédié et deux jeux sur le même
Mac) : connexion et reconnexion, appel, passager (lien d'au moins 60), vol, souffle (7 vrais feux, les mêmes chez les
deux joueurs), déconnexion en vol avec un passager (descente à la verticale, sans blessure), griffe de défense ✅ ;
premier « hello » perdu 5 fois sur 5 ❌, corrigé en 0.7.2 (§ 4) et vérifié en jeu le jour même ✅ : `snap` reçu
0,2 s (J1) et 0,7 s (J2) après le premier « hello », sans renvoi, alors que J2 avait déjà reçu 2 états de dragon
pendant « Cliquez pour commencer ». **0.8.0** (même jour, serveur dédié local puis partie hébergée) : 20 papiers
créés par le serveur dans l'inventaire du joueur J2 (8 feuillets, 6 carnets, les 5 nouveaux papiers, la
courtepointe) arrivent chez lui avec la même variante, 20 sur 20 dans les deux cas (`OnCreate` ne tourne que sur le
serveur ; le `modData` suit l'objet) ; un feuillet Spurlock créé par le serveur s'ouvre chez J2 avec son texte ✅.
C8 : santé du dragon de J2 mise à 0 sur le serveur (option *Le dragon peut mourir*), `store.lost` noté, nouveau
dragon au rappel suivant, et J2 voit « Un autre dragon du Creux a répondu à ton sifflet » une seule fois ✅. Pas
encore à deux sur deux ordinateurs ⏳. **0.9.0** (2026-12-06) : vérifiée par le banc hors jeu (scénario v, § 13) et en jeu.
Serveur dédié ✅ : cokerie, onguents, mue, sifflet d'un survivant (par défaut « Rien ne répond » ; avec *Toujours*,
un sauvage pique et brûle, vu par les deux joueurs), saut avec Knox Parachute (voile vue par l'autre joueur),
reposoir vu par les deux joueurs, tombeau, cairn et dragon suivant au lien 40. Partie hébergée ✅ : cokerie, onguent
au saindoux, sifflet de l'hôte, saut. Trouvé : l'onguent au saindoux montrait un usage de moins chez le joueur
(paquet ItemStats, voir § 13) → corrigé avant la sortie et revu en jeu. **0.10.0** (2026-12-06) : banc hors jeu
(scénario w, § 14) et en jeu. Serveur dédié ✅ : Earl reçu par J2 sur un talkie-walkie, ligne de l'AEBS reçue par J1
après un vrai passage de sauvage noté par le serveur, cassette créée par le serveur chez J2 (même identifiant, 10
lignes), mise dans une télé et lue par les actions du jeu (`ISDeviceMediaAction` se termine sur le serveur, puis
`ISRadioAction` « TogglePlayMedia ») : 10 lignes chez J2. Partie hébergée ✅ : les mêmes. Trouvé : radio du serveur en
anglais et ligne de l'AEBS mélangée (§ 14) → corrigé avant la sortie et revu en jeu. **0.10.1** (2026-12-06) : en
jeu, serveur dédié réglé en espagnol et partie hébergée ✅ : les trois onguents fabriqués par la vraie fenêtre du jeu,
le serveur et le joueur comptant les mêmes objets après chaque recette (jarre retirée des deux côtés) ; écailles de
cueillette retirées des villes et des routes sur le serveur (« 12 removed » au journal) ; ligne de l'AEBS dite une
fois par passage (repos puis redécollage pas redits, nouveau passage redit, puis un vrai bulletin sans ligne) ; Earl
et la ligne de l'AEBS en espagnol chez un joueur dont le jeu est en français.

**Banc hors jeu** (`tests/sim_mp.lua`, 0.4 :
scénarios j à p pour le dragon à soi, la compétence, l'XP, l'endurance, les charges, le nom, le nid et une partie
0.3 sur un serveur ; le serveur y suit la règle du jeu « hors du monde sans case » ; 0.4.2 et 0.4.3 : q et r pour les
robes et les formes ; 0.5 : s pour les besoins et les soins, dont les numéros d'objets réalistes, le prorata et la
limite de fréquence des repas, les états du serveur, le dragon figé de son propriétaire déconnecté et le retour après
un serveur resté vide) : OK le 2026-11-29. 0.7.2 : commande perdue pendant `OnCreatePlayer`, écran « Cliquez pour
commencer », « hello » et `snap` à chaque arrivée (§ 8) : OK le 2026-12-05.

---

# Plan technique de la version 0.3


Demande du joueur (2026-11-28) : jouer sur un serveur, voir tous les mêmes dragons, et qu'un dragon puisse porter un
**passager**, n'importe quel joueur (sans le trait), derrière le dragonnier.

Ce plan s'appuie sur trois recherches faites dans le code du jeu 42.22.2 :
[05 réseau](recherche/05_mp_reseau.md), [06 vol et anti-triche](recherche/06_mp_vol_anticheat.md),
[07 effets](recherche/07_mp_effets.md). Les références « R1 §… », « R2 §… », « R3 §… » renvoient à ces trois rapports.

**Règle d'or : le solo ne change pas.** Le même code tourne en solo, sur le client et sur le serveur. Le banc d'essai
solo (`tests/sim_dbl.lua`) doit rester vert, et un nouveau banc multijoueur (`tests/sim_mp.lua`) vérifie le reste.

## 1. Ce que le jeu impose (résumé des recherches)

- `client/` ne tourne pas sur le serveur dédié ; `server/` tourne **partout**, y compris sur chaque client MP
  (R1 §1.1) : tout fichier de `server/` commence par `if isClient() then return end`. En « Héberger », le serveur est
  un **autre processus** : rien en commun avec le jeu de l'hôte (R1 §1.2).
- Sur le serveur : `OnTick` à 10 Hz ; ni `OnPlayerUpdate`, ni touches, ni `getSpecificPlayer`, ni rendu, ni
  `HaloTextHelper` ; pas d'événement de connexion (R1 §1.4, §8).
- Messages : `sendClientCommand(player, module, cmd, args)` → `OnClientCommand(module, cmd, player, args)` ;
  `sendServerCommand([player,] module, cmd, args)` → `OnServerCommand(module, cmd, args)`. Table vide → `nil`,
  clés chaînes ou nombres, valeurs nombres/chaînes/booléens/tables. Fiable mais **non ordonné** : numéro de séquence
  `q`. 300 paquets/s au plus par client, tous mods confondus (R1 §2). En solo, `sendServerCommand` ne fait rien et
  `OnServerCommand` ne se déclenche jamais (R1 §8.4) : **appel direct** en solo.
- ModData global : chaque processus a sa copie, seule celle du serveur est sauvegardée (R1 §3).
- Position des joueurs : le client envoie au plus toutes les 200 ms, **z arrondi à l'étage** ; chez les autres, un
  joueur dont la case `(x, y, étage)` n'existe pas est **retiré du monde** (invisible) ; un joueur assis n'est pas
  téléporté (il traîne) (R2 §1-2, vérifié dans `PlayerPacket.processClient`).
- Anti-triche : vitesse limitée à 20 cases/s à l'horizontale (on vole à 7, 12,6 avec la course) ; noclip désactivé
  par défaut ; ne jamais appeler `sendPlayerExtraInfo`, `setGodMod(…, true)`, `teleportTo` (R2 §4-5).
- `setNoClip(true, true)` marche pour tout joueur en MP mais reste local et le serveur peut le couper : le remettre à
  chaque tick de vol (R2 §5). **42.23** : la forme à deux arguments n'existe plus (« expected 1 argument, got 2 ») ;
  `setNoClip(true)` et `setCheat(CheatType.NO_CLIP, true)` sont refusés à un joueur sans droits (`isNoClip()` reste
  faux, mesuré sur le banc de pz-modkit). Depuis la 0.10.5, le mod prend la forme selon la version du jeu, ne
  redemande pas un no-clip refusé et vole sans (le cavalier est replacé sur la selle à chaque image).
- Animation : l'état assis est synchronisé ; la variable `DBL_Riding` ne l'est pas : **chaque client la pose
  lui-même** sur les joueurs montés qu'il voit (R2 §6).
- Effets (R3) : le serveur seul allume de vrais feux (`StartFire` ne fait rien sur un client) ; un zombie n'est
  enflammé que par le client qui le contrôle (`not z:isRemoteZombie()`) ; le serveur fait autorité sur les blessures
  (il renvoie tout le BodyDamage toutes les 2 s) : blesser sur le serveur puis `sendDamage(victime)` ; le
  renversement se fait chez la victime ; `emitter:playSound` est relayé aux voisins (sinon son en double) : en MP,
  jouer en local avec `playSoundImpl(nom, false, nil)` ; les objets IsoFire créés par un client n'existent que chez
  lui : petites flammes au sol **seulement en solo**.

## 2. Qui fait quoi

| Quoi | Solo | Multijoueur |
|---|---|---|
| Dragons non montés (sauvages, appelés, posés, décollage, atterrissage) | même machine | **serveur** (`OnTick`, 10 Hz) |
| Dragon monté (vol, touches) | même machine | **client du cavalier** ; le serveur vérifie, range, relaie |
| Choix de la cible d'une attaque, coups, blessures | même machine | **serveur** (blessures + `sendDamage`) |
| Renversement, texte, jet de flammes sur la victime | même machine | **client de la victime** (message `struck`) |
| Affichage 3D, animation, ailes, sons | même machine | **chaque client**, depuis l'état reçu |
| Souffle : flammes 2D, lumières, sons | même machine | **chaque client** (le cavalier tout de suite, les autres via `breathFx`) |
| Souffle : zombies enflammés | même machine | **chaque client** pour ses zombies du cône |
| Souffle : vrais feux | même machine | **serveur** (cibles choisies par le cavalier, vérifiées) |
| Petites flammes au sol (cosmétiques) | oui | **non** |
| Épinglage du cavalier / passager sur la selle | même machine | **son propre client** ; les autres clients épinglent aussi leur copie ; le serveur remet la chute à zéro |

## 3. Fichiers

- `shared/DragonBloodline/DBL_Core.lua` : `DBL.mode()` (`"sp"`, `"client"`, `"server"`), `DBL.NET = "DragonBloodline"`.
- `shared/DragonBloodline/DBL_Net.lua` (nouveau) : `DBL.toServer(cmd, args)` (client MP : `sendClientCommand` ;
  solo : appel direct du gestionnaire serveur avec `getSpecificPlayer(0)`), `DBL.toClients(cmd, args, player|nil)`
  (serveur : `sendServerCommand` ; solo : appel direct du gestionnaire client), `DBL.toNear(cmd, args, x, y, radius,
  except)` (boucle sur les joueurs en ligne), `DBL.onlinePlayers()` (`getOnlinePlayers()` ou `{getSpecificPlayer(0)}`).
- `shared/DragonBloodline/DBL_Sim.lua` (nouveau) : ce qui est aujourd'hui la simulation de `client/DBL_World.lua`
  (`steer`, `forward`, `update` des états, `census`, `strike`, `call`, `findLandingSpot`), écrit pour **plusieurs
  joueurs** : chaque dragon choisit son joueur (le plus proche, exposé, en ligne). Aucun appel client (pas de Halo,
  pas de son, pas de rendu) : il émet des **événements** (`DBL.emit(ev)`) que le serveur envoie et que le client
  joue.
- `server/DragonBloodline/DBL_Server.lua` (nouveau, `if isClient() then return end`) : `OnTick` qui fait tourner
  `DBL_Sim`, envoie les états, gère `OnClientCommand`, vérifie tout, tient les sièges, remet la chute à zéro des
  joueurs montés, allume les vrais feux, applique les blessures.
- `client/DragonBloodline/DBL_NetClient.lua` (nouveau) : `OnServerCommand`, copies affichées (`DBL.view`),
  lissage, « hello », file d'envoi limitée.
- `client/DragonBloodline/DBL_World.lua` : ne garde que l'animation (`animate`, `pose`, `playOnce`) et les sons joués
  depuis l'état et les événements.
- `client/DragonBloodline/DBL_Ride.lua` : envoie l'état du dragon monté ; passager ; épinglage des joueurs montés
  distants.
- `client/DragonBloodline/DBL_Render.lua`, `DBL_Fire.lua`, `DBL_Client.lua` : lisent `DBL.view` ; menus du passager.

En solo, `DBL.view` est la table du serveur (pas de copie) ; en MP, c'est la table des copies.

## 4. Messages (module `DragonBloodline`)

| Sens | Commande | Contenu | Quand / règles |
|---|---|---|---|
| C→S | `hello` | `{v = "0.7.2"}` | premier tick après la création du joueur (envoyé pendant `OnCreatePlayer`, il n'arrive pas au serveur : essai du 2026-12-05) ; renvoyé toutes les 3 s jusqu'à `snap` (10 essais au plus ; les `st` ne l'arrêtent pas) |
| C→S | `call` | `{}` | touche d'action ; le serveur vérifie le trait et `isExposed` sur **son** joueur |
| C→S | `mount` | `{i}` | dragon posé, à 4,5 cases au plus, trait, siège libre ; réponse `seat` à tous ou `res` refus |
| C→S | `dismount` | `{i, x, y, z}` | dragon posé (pas au-dessus d'un toit) ; le passager descend aussi |
| C→S | `ride` | `{i, q, x, y, z, a=hx, b=hy, u=vx, w=vy, m=motion, f=flapRate}` | 10 Hz en vol, 2 Hz posé ; ignoré si l'expéditeur n'est pas le cavalier, si `q` est périmé, si le saut dépasse 8 cases depuis le dernier état, ou si l'altitude est absurde |
| C→S | `board` / `leave` | `{i}` | **n'importe quel joueur** ; monter derrière : dragon monté et posé, siège arrière libre, 4,5 cases au plus ; descendre : dragon posé |
| C→S | `breath` | `{i, x, y, z, a, b, r=portée, t={ {x,y,z,k}, … }}` | souffle du cavalier ; le serveur vérifie (cavalier de ce dragon, 3 s entre deux souffles, cibles ≤ 4 et à portée + 2 du dragon, option `BreathBurns`), relaie `breathFx` aux autres, allume les vrais feux |
| S→C | `snap` | `{d = {états…}}` | après `hello` ; à tous après une remise à zéro |
| S→C | `st` | `{d = {états proches…}, q}` | 4 Hz par joueur (dragons à moins de 200 cases, pas ceux au nid) + immédiat à chaque changement d'état ; un dragon qui rentre au nid (`away`) est envoyé **à tous** une fois (0.4 : il y est téléporté, loin de ceux qui le voyaient) ; le joueur retire une copie sans nouvelles depuis 5 s (`FORGET_MS`, sauf le dragon où il est assis) |
| S→C | `rs` | état du dragon monté (comme `ride`) | relais à 10 Hz aux joueurs à moins de 200 cases, sauf le cavalier |
| S→C | `ev` | `{i, e, x, y, z, t=onlineID cible}` | événements : `roar`, `growl`, `call`, `wing`, `dive`, `attack`, `takeoff`, `land` (sons, animation `attack`, texte au-dessus de la cible) |
| S→C | `struck` | `{i, k="claw"/"fire", p={noms des parties}}` | **à la victime seulement** : renversement, texte, jet de flammes suivi |
| S→C | `breathFx` | comme `breath` sans `t` | aux joueurs proches sauf le cavalier : flammes, lumières, sons, zombies locaux |
| S→C | `seat` | `{i, r=onlineID cavalier|nil, p=onlineID passager|nil}` | à chaque changement de siège |
| S→C | `res` | `{c, k=false, w=clé de texte}` | refus d'une demande (texte affiché chez le demandeur) |

Un **état** de dragon envoyé : `{i, s=state, x, y, z, a=hx, b=hy, u=vx, w=vy, m=motion, f=flap, g=ground, wd=wild,
r=onlineID cavalier, p=onlineID passager}` (pas les minuteurs internes du serveur).

Débit : environ 10 `ride` par seconde par cavalier en vol (3 % du budget de 300) ; le serveur limite chaque joueur à
1 message par 80 ms pour `ride`, sans limite pour les autres (rares). Conseil aux administrateurs dans le README :
ajouter `-DragonBloodline.ride` à `ClientCommandFilter` pour ne pas remplir le journal `cmd`.

## 5. Le serveur (et le solo)

- La simulation (`DBL_Sim`) avance chaque dragon non monté, sauf un dragon de Dragonnier au nid (0.6 : il attend le prochain appel, le serveur n'y compte que le temps). Pour un dragon, le « joueur » est celui en ligne le plus
  proche (vivant, pas en véhicule) ; la détection, la plongée et l'attaque utilisent ce joueur. `census` place les
  dragons sauvages autour d'un joueur en ligne au hasard. Les cases ne sont chargées qu'autour des joueurs :
  `floorZ`, `findLandingSpot`, `isExposed` acceptent une case nil.
- Attaque : le serveur applique les blessures sur **son** `IsoPlayer` (`AddDamage`, `setCut/setScratched(true,
  true)`, `setBurned`) puis `sendDamage(victime)` ; il envoie `struck` à la victime et `ev attack` aux autres. En solo :
  blessures et `struck` sur la même machine (comportement actuel). `struck` réveille aussi la victime si elle dort (0.10.26).
- Dragon monté : à chaque `ride` valide, le serveur range l'état (pour la sauvegarde et la simulation des autres
  dragons) et relaie `rs`. Toutes les secondes, il vérifie que le cavalier et le passager sont encore en ligne et en
  vie ; sinon il **pose** le dragon à la verticale (état `landing` vers le sol, avec le passager dessus), libère le
  passager une fois posé (`seat` sans passager), puis le dragon repart (`takeoff`, `away`).
- Chute : à chaque `OnTick`, pour chaque joueur monté (cavalier ou passager), le serveur remet `setFallTime(0)`,
  `setLastFallSpeed(0)`, `setbFalling(false)` sur sa copie (R2 §3 : dégâts de chute calculés par le serveur près
  des bâtiments).
- Vrais feux : file d'attente avec le délai du jet, `IsoFireManager.StartFire(getCell(), sq, true, 100, 500)` ;
  seulement si `CanAddFire(sq, true)`. En solo, comportement actuel.

## 6. Les clients

- **Copies** (`DBL.view`) : remplies par `snap`, `st`, `rs`, `seat`. Dragons du serveur : prédiction (même
  `steer`/`forward` que le serveur, ou au moins x += u·dt) puis rattrapage en 0,3 s ; au-delà de 8 cases d'écart,
  recalage. Dragon monté par un autre : interpolation avec 150 ms de retard entre les deux derniers états ; sans état
  récent, extrapolation 0,5 s au plus. Messages dont `q` est périmé : ignorés. Un dragon absent des `st` pendant 5 s
  et loin : retiré de la vue.
- **Animation et sons** : `World.animate` à partir de l'état (`m`, `f`, `s`) et des `ev`. Sons joués en local
  (`DBL.playAt` : `playSoundImpl(nom, false, nil)` en MP, `playSound` en solo).
- **Cavalier** : comme aujourd'hui (touches, épinglage `OnTick` + `OnPlayerUpdate`), plus l'envoi de `ride` et
  le no-clip (`setNoClip(true, true)` remis à chaque tick jusqu'en 42.22 ; en 42.23, demandé une fois, voir plus haut). Il ne voit pas son propre dragon via `rs` (le serveur ne le lui
  renvoie pas).
- **Passager** : siège arrière = point de selle de l'image affichée, reculé de `MODEL.passengerBack` cases (0,6 par
  défaut) le long du dragon, même hauteur ; il s'assoit (même pose `DBL_Riding`), est épinglé à **sa copie** du
  dragon (celle qu'il voit), regarde dans le même sens, déplacements bloqués comme le cavalier. Touche d'action ou
  clic droit : « Monter derrière le dragonnier » (dragon monté et posé, à 4,5 cases) / « Descendre du dragon » (posé).
  Il ne pilote pas et ne crache pas de feu.
- **Joueurs montés vus par les autres** : à chaque `OnTick`, pour chaque dragon de la vue avec un cavalier ou un
  passager **distant** (`getPlayerByOnlineID`), le client : crée les cases manquantes au niveau `floor(z)` sur 3×3
  autour du siège (`getCell():createNewGridSquare(x, y, z, true)` si `getGridSquare` est nil et que le morceau de
  carte est chargé), épingle la copie distante au siège (`setX/Y/Z`, `setLastX/Y/Z`, chute à zéro, direction),
  et pose `setVariable("DBL_Riding", true)` dessus (à retirer quand il n'est plus monté).
- **Copies des joueurs montés gardées assises** (0.10.22) : le jeu n'envoie l'état assis d'un joueur qu'au moment où
  il s'assoit ou se relève. Une copie remise à zéro chez un autre joueur (`resetState` : gel du serveur, image très
  lente de ce jeu, copie retirée du monde puis remise) restait debout sur le dragon jusqu'à la descente, et
  « marchait » en l'air pendant le vol (état `movement`, `Bob_Walk`, bruits de pas). Deux parades :
  - la pose : `pinRemote` pose aussi `DBL_RideCopy` (vrai) sur la copie, et `Ride.pinRemotes` la remet à faux quand
    elle n'est plus sur un dragon. Les nœuds `media/AnimSets/player/<état>/DBL_RideCopy_<état>.xml` (`idle`,
    `movement`, `run`, `sprint`, `turning`, `turningIdle180`, `turningMovement180`) jouent alors `Bob_IdleDriving`,
    priorité 9 (au-dessus des nœuds du jeu, qui n'en ont pas, et sous les nœuds `KP_Canopy` de Knox Parachute, 10),
    sans pas. Le joueur de ce jeu n'a jamais cette variable ;
  - l'état : `keepSeated` rassoit une copie debout depuis `RESEAT_MS` (0,5 s) : `setMoving(false)`, `forceGetUp`
    faux, `EventSitOnGround`. En vol, le jeu tient en `movement` une copie dont la position du réseau avance (isMoving
    tiré du réseau ; `movement/to_idle.xml` demande isMoving faux et `idle/to_sitonground.xml` part de `idle`) : elle
    ne se rassoit qu'à l'arrêt du dragon, en moins d'une seconde.

  Mesuré en jeu, image par image (2026-12-22, 42.23.0) : le jeu suit la variable sans changement d'état (pose en
  0,23 s, retour à `Bob_Idle` en 0,14 s) ; une copie hors de l'écran n'est pas animée, sa pose suit à son retour à
  l'écran. Le délai de 0,5 s couvre un état « relevé » du jeu qui arriverait avant le message « seat » du mod, par un
  autre canal : le serveur envoie « seat » à tous dès qu'il accepte une descente, et le joueur ne se relève qu'après.
  Relecture de la 0.10.22 : si « seat » arrive plus de 0,5 s après cet état (paquet perdu, renvoyé), ou si le jeu du
  joueur a refusé le siège, une copie rassise par nous restait assise à l'endroit de la selle, sans plus jamais
  recevoir d'état « relevé ». Une copie rassise par nous (`Ride.reseated`) et encore assise quand son joueur n'est plus
  sur un dragon est donc relevée par nous (`forceGetUp`, comme le jeu pour son propre joueur). Mesuré en jeu : le jeu
  remet lui-même `forceGetUp` à faux en entrant dans l'état `getup` (`endGetUps` n'est qu'une sécurité, 3 s), et
  `isSitOnGround` reste vrai pendant le relevé (1,9 s). En pratique, après une descente, la copie tenue sur la selle à
  plus d'une case de sa position du réseau reste en `movement` et le jeu ne l'assoit pas (essais `chasse_166` et
  `chasse_168`) : le cas demande une position du réseau à la selle même. Avec « seat » 1,5 s en retard, la copie,
  debout à la hauteur de la selle quand elle est rendue, tombe au sol chez l'observateur (`Bob_FallLanding_Heavy`,
  1,4 s, sans dégâts) : visuel, rare, pas corrigé (la copie d'un passager qui saute doit pouvoir tomber).
- **Retour en jeu** : un joueur qui revient connecté en l'air (sa copie a été sauvegardée en vol) et qui n'est plus
  sur un dragon est reposé au sol à la verticale (`floorZ`), sans dégâts. Le jeu le sait par `DBL_mounted` ou
  `DBL_passenger` dans les données du personnage : au retour d'un joueur, c'est la copie du serveur qui revient
  (42.22.2), donc le jeu les envoie au serveur à chaque changement (`keepFlags`, 0.10.4 ; depuis la 0.10.5, par la
  commande `flags`, qui ne touche que ces clés : `transmitModData()` remplaçait toute la copie du serveur et effaçait
  les clés qu'il avait écrites seul, comme `DBL_letter`). Au retour, il les efface et envoie l'effacement au premier
  tick : un envoi fait pendant `OnGameStart` ou `OnCreatePlayer` n'arrive jamais au
  serveur (mod sonde sur le banc de pz-modkit, 3 connexions sur 3).

## 7. Sécurité et triche

Le serveur vérifie tout : module en premier, `args` non nil, types des champs, joueur qui envoie = cavalier (ou
passager) du dragon, distances, délais, nombre de cibles, options (`BreathBurns`, `NoFire` du jeu). Il ne fait
jamais confiance à un nom de dragon ou de joueur venu du client sans le retrouver lui-même.

Une exception depuis la 0.10.25 : la copie de secours du dragon est dans les données du personnage, qu'un jeu modifié
peut remplacer (`transmitModData`). Le serveur ne la lit qu'une fois par compte et par démarrage, seulement si son
numéro dépasse celui de la partie, et vérifie chaque valeur (nom nettoyé, robe connue, nombres bornés). Un tricheur
pourrait donc, au redémarrage suivant du serveur, se donner un dragon au lien 100 ; rien d'autre.

## 8. Tests

- `tests/sim_dbl.lua` (solo) reste vert.
- `tests/sim_mp.lua` (nouveau) : charge le mod dans **plusieurs environnements Lua séparés** (un serveur, client A
  dragonnier, client B passager sans trait, client C témoin), reliés par un faux réseau qui suit les règles du jeu
  (messages livrés au tic suivant, table vide → nil ; position des joueurs envoyée toutes les 200 ms avec z arrondi,
  joueur retiré chez les autres si la case n'existe pas ; blessures du client écrasées par le serveur toutes les 2 s ;
  `StartFire` sans effet sur un client ; `SetOnFire` d'un zombie distant annulé ; `playSound` relayé). Scénarios :
  tous voient le même dragon sauvage au même endroit ; attaque d'un joueur non dragonnier (blessures qui restent,
  renversement chez la victime) ; appel et montée de A ; B monte derrière ; vol : A et B épinglés chez eux, visibles et
  à la bonne hauteur chez C (cases créées) ; souffle : vrais feux sur le serveur, flammes chez C, zombies enflammés par
  leur propriétaire ; A se pose et descend, B descend aussi ; A se déconnecte en vol : le dragon se pose avec B, B est
  libéré sans dégâts ; messages forgés refusés.
- 0.7.2 : le banc modélise aussi deux comportements du vrai jeu vus à l'essai local du 2026-12-05 : une commande
  envoyée pendant `OnCreatePlayer` est perdue ; l'écran « Cliquez pour commencer » dure 0,5 s, pendant lesquelles les
  messages du serveur arrivent mais `OnTick` ne tourne pas. Au bilan, chaque arrivée d'un joueur (reconnexions
  comprises) doit avoir un `hello` reçu par le serveur et un `snap` en retour.
- En jeu : voir le README (« Multijoueur ») et l'état des tests (§ 0).

## 9. Limites connues de la 0.3

- Un seul passager. Le passager ne pilote pas et ne crache pas de feu.
- Les petites flammes au sol (cosmétiques) n'existent qu'en solo.
- Sur un serveur dont l'administrateur active l'anti-triche NoClip (désactivé par défaut), le cavalier peut être
  ramené en arrière près des murs et des toits.

## 10. Écarts pendant la réalisation

Ce qui a changé par rapport au plan ci-dessus en écrivant le code (branche `v0.3/mp`), et pourquoi. Le reste
est fait comme prévu. Un petit banc multijoueur privé (un serveur et trois joueurs dans des environnements Lua
séparés, 0 à 150 ms de latence) a servi à trouver plusieurs de ces points ; le banc officiel reste
`tests/sim_mp.lua`.

**Messages : champs et commande en plus** (tous facultatifs pour qui les reçoit)

| Message | Ajout | Pourquoi |
|---|---|---|
| C→S `abort` `{i, why}` | nouvelle commande : le cavalier ou le passager n'est plus en selle (mort, dragon disparu de sa vue, siège refusé par le jeu) | en solo, la mort du cavalier faisait repartir le dragon tout de suite (0.2) : il faut le dire au serveur, qui est sur la même machine ; en multijoueur, le serveur le voit aussi tout seul en 1 s |
| C→S `ride`, `dismount` | `g` = étage du sol sous le dragon (vu par le cavalier) | le serveur s'en sert pour « posé ? » (monter derrière, descendre) quand il n'a pas la carte à cet endroit ; s'il l'a, il calcule le sol lui-même |
| C→S `breath` | `d` dans chaque cible = distance le long du jet | le délai d'allumage (0,35 s + 0,02 s par case) reste exactement celui de la 0.2 ; sans `d`, le serveur le calcule |
| S→C `seat`, états | `n` = numéro de siège du dragon (+1 à chaque changement) | les messages arrivent dans le désordre : un vieux `seat` pourrait sinon refaire monter un joueur descendu (et le téléporter) |
| S→C états | `v` = vitesse verticale | les copies avancent avec la vitesse du serveur (voir plus bas), altitude comprise |
| S→C `st` | entrée `{i, s = "gone"}` | un dragon de la famille qui rentre chez lui disparaît du serveur : les copies sont retirées tout de suite |
| S→C `snap` | `q` | même numéro que `st` (ordre) ; pas de limite de distance |
| S→C `rs` | `q` donné par le serveur (un compteur par dragon), `g` | le numéro du cavalier recommence à chaque montée ; celui du serveur ne recule jamais |
| S→C `ev` | `k` = `"claw"` / `"fire"` pour `attack` ; `ev call` avec `i = 0` | le témoin doit savoir s'il joue les griffes ou le jet de flammes |
| S→C `res` | `k = true` (accepté, texte vert), `n = true` (texte neutre) | l'appel répond aussi « un dragon arrive » (vert) et « un dragon est déjà là » (neutre), comme en 0.2 |

Pas envoyés : `ev wing` (chaque jeu joue le son des ailes depuis l'animation, comme en 0.2) et `ev takeoff`
(aucun son au décollage). « `snap` à tous après une remise à zéro » : il n'y a pas de remise à zéro.
`DBL.emit` s'appelle `Sim.listener.event` (avec `strike`, `changed`, `removed`).

**Règles du serveur**

- `ride` : la limite « 1 message par 80 ms » est un seau de jetons (un jeton toutes les 80 ms, 2 d'avance) : le
  réseau rapproche parfois deux messages envoyés à 100 ms d'écart, et une limite stricte en jetterait.
  Le saut permis est 8 cases **ou** ce qu'on parcourt à 15 cases/s depuis le dernier état accepté + 2 : sans
  cela, après une perte de messages, tous les suivants seraient refusés et le dragon resterait bloqué sur le
  serveur.
- `breath` : 2,5 s au moins entre deux souffles (3 s chez le cavalier, 0,5 s de marge pour le réseau) ;
  point visé à portée + 2 (+ 1 case de marge) ; cibles à portée × 1,15 + 3 du dragon (le cône du souffle est
  large de 28°, et les cases sont entières) ; étage ≤ celui du dragon + 1 ; 4 au plus. Le serveur met aussi
  `setFireSpreadProbability(0)` sur SES zombies du cône (recherche 07 § 2.4) ⏳, et rend leur valeur à ceux qui ne brûlent
  pas (0.10.26, `Dragon.hush`).
- `mount`, `board` : 1 case de marge sur la distance en multijoueur (la copie du joueur sur le serveur a
  jusqu'à 200 ms de retard). En solo, 4,5 cases exactement.
- `call` : au plus un appel toutes les 5 s par joueur sur le serveur (le jeu du joueur en impose déjà 10).
- Passager à bord (0.10.24) : l'appel est refusé tant que le dragon n'a pas posé son passager (`Sim.call` rend la clé
  `IGUI_DBL_DropsPassenger`) ; avant, un cavalier coupé puis revenu l'appelait pendant cette descente, et le passager
  était emporté (1 031 cases au banc).
- Abri d'un autre joueur (0.10.24) : quand l'option serveur `SafehouseAllowTrepass` est à faux, `Server.checkSeats`
  (une fois par seconde) compte les contrôles où le dragon monté est posé sur une case interdite à son cavalier
  (`SafeHouse.isSafehouseAllowTrepass(case, joueur)`). Au troisième, le siège est libéré (`Server.riderLost`) et le jeu
  sort le joueur vers le coin nord-ouest de l'abri, comme à pied (2 à 16 s, vu en jeu). En selle, le jeu ne le sortait
  pas (posé plus de 12 s dans l'abri d'alice, 2026-12-26). En vol, rien : si le jeu envoie quand même le joueur à ce
  coin, la selle le reprend (`sentOutOfSafehouse`, 0.10.26 ; hors jeu seulement).
- `hello` : le serveur libère tout siège encore au nom de ce compte (un joueur qui arrive n'est sur aucun
  dragon ; sinon, après une reconnexion rapide, il serait encore « cavalier » d'un dragon qu'il ne pilote plus).
- Au démarrage du serveur : tous les sièges sauvegardés sont effacés (les numéros en ligne changent à chaque
  connexion) et un dragon resté « monté » repart. Depuis la 0.10.6, un sauvage qui piquait au moment de l'arrêt
  remonte (sa victime n'est plus connue : il aurait frappé le joueur le plus proche, sans tirage ni alerte ; vu en jeu
  le 2026-12-18), et un dragon appelé garde le compte de son appelant (`callern`) : il va se poser près de lui quand
  il revient, sous un nouveau numéro. Une partie d'avant la 0.10.5 n'a pas ce compte : depuis la 0.10.15, c'est celui
  du propriétaire (seul le propriétaire appelle son dragon).
- Appelant parti ou mort avant l'arrivée de son dragon (0.10.15) : le dragon rentre au nid (`Sim.focus`, journal
  `dragon #… called by …, who left: back to its nest`) ; avant, il allait se poser près du joueur le plus proche et
  l'y attendait 2 heures de jeu. Un appelant revenu après une coupure, sous un nouveau numéro, est reconnu à son
  compte.
- Cavalier parti, mort ou revenu : **sans passager**, le dragon repart tout de suite (comme en 0.2) ; **avec un
  passager**, il se pose à la verticale (à côté, sur une case dégagée, si le sol trouvé est sous un toit en
  pente), à 1,5 étage/s au plus, puis le passager est libéré et le dragon repart environ 3 minutes de jeu plus
  tard. Posé ainsi, il n'attaque pas le passager qui descend. Au-dessus d'un toit plat ou d'un étage (0.10.15,
  `Sim.passengerGround`), il cherche d'abord une case au sol dégagée à 4, 8, 12 puis 16 cases, et ne se pose sur le
  toit que si rien n'est dégagé : le passager, sans dragon à appeler, y restait coincé (vu en jeu le 2026-12-21). Le
  jeu du passager suit la même règle quand il se pose seul (dragon perdu de vue, retour après une coupure).
- Au-dessus de l'eau (0.10.16, `Sim.isWater`, `Sim.nearestDry`, `Sim.SHORE_FAR` = 100) : le dragon qui se pose avec
  un passager va sur la case sèche la plus proche (dehors, hors bâtiment, sol plein, libre), à 12 cases/s au plus
  (`PASSENGER_SPEED`), journal `dragon #… lands with its passenger off the water, at x,y (n tiles)`. Mesuré en jeu
  (42.23.0, le 2026-12-21) : un personnage posé sur l'eau à l'étage 0 ne peut plus bouger (`testCollideAdjacent` vrai
  vers chaque case d'eau voisine, la marche du jeu ne part pas) ; la 0.10.15 y laissait la passagère au milieu de
  l'Ohio, à 47 cases de la rive. À la vitesse d'un appel (18 cases/s), le serveur notait `speed=20.79 > limit=20` pour
  le passager porté : d'où le plafond de 12.
- Chaque jeu (`DBL_Ride.lua`, `setDown`) : un personnage posé par le mod sur l'eau (descente d'un dragon posé sur
  l'eau, dragon perdu de vue, selle reprise, retour en jeu) est posé à la verticale puis mené à la rive par bonds de
  10 cases toutes les 1,5 s (`SHORE_STEP`, `SHORE_MS`, `Ride.ashoreStep`) ; à 10 cases au plus, il y est posé
  tout de suite, sauf juste après un vol (premier bond 1,5 s plus tard : le vol de la dernière seconde compte déjà pour
  l'anti-triche). La marche est notée dans le personnage (`DBL_ashore`), et dans sa copie du serveur (`flags`, champ
  `a` ; c'est elle que le serveur rend au retour) : coupé ou sauvegardé en chemin, il est mené à la rive à son retour.
  Les `flags` portent la session du jeu et un numéro (`s`, `q`) : le serveur ignore un message plus ancien que le
  dernier reçu (deux `flags` de la même image arrivent dans n'importe quel ordre). L'aide vue (`h`) part par le même
  envoi (`Ride.keepFlags`) : envoyée à part, sans `a`, elle effaçait la marche de la copie du serveur. La marche s'arrête si le personnage
  a été déplacé par autre chose (plus de 2 cases depuis le dernier bond), dès qu'un bond le pose au sec, à la mort et
  au chargement d'un personnage (seule la marque la reprend). Seulement depuis l'étage 0 : un personnage sur un pont
  ou un toit au-dessus de l'eau n'est pas déplacé.
- Rive loin : un jeu charge environ 46 anneaux de cases autour du joueur (le serveur environ 110) et cherche la rive à
  45 cases (`Sim.SHORE_RADIUS`). S'il n'en trouve pas, il envoie `shore` au serveur (au plus toutes les 3 s), qui la
  cherche à 100 cases autour de sa copie du personnage (au plus toutes les 2 s par joueur) et répond `shore`
  `{x, y}` ; le jeu la suit si le joueur est toujours sur l'eau à l'étage 0, à 102 cases au plus. Journaux :
  `no bank within 45 tiles here: asking the server` (jeu), `shore for …` / `no dry ground within 100 tiles` (serveur).
- Un dragon resté posé sur l'eau (son Dragonnier descendu et mené à la rive) répond à l'appel même à moins de 60
  cases (`Sim.call` : avant, « déjà posé », appel refusé).
- Saut en parachute (0.10.17, `Ride.finishJump`, `Ride.jumpStep`) : Knox Parachute ne cherche la terre qu'à 8 cases sous
  la voile (`KP_Client.lua`, `landAway`) ; au milieu de l'Ohio, le personnage se posait sur l'eau (vu en jeu le
  2026-12-22). Au saut, le jeu du joueur pose `DBL_ashore` (envoyé au serveur avec les autres marques par `release`) et
  guette l'atterrissage 160 s au plus (`JUMP_WATCH_MS`, la plus longue descente prévue par Knox Parachute) ; posé depuis
  1 s (`JUMP_SETTLE_MS`, la voile retombe) sur l'eau à l'étage 0 : `setDown` (bonds vers la rive), nouvel essai toutes
  les 2 s s'il n'a ni rive ni endroit sec où aller ; ailleurs, la marque est retirée (sol cherché jusqu'à l'étage 31 :
  `DBL.floorZ(x, y, z, true)`, le toit d'une tour compte). Guet fini sur l'eau : la marque reste. Coupé pendant la
  descente, il revient avec la marque (copie du serveur) et `Ride.rejoinStep` le repose et le mène à la rive. Journal :
  `landed by parachute on water at …`.
- Horloge des guets (0.10.17, `Ride.now`) : le guet du saut et la fenêtre du retour en jeu (`REJOIN_MS`) comptent le
  temps des images du jeu, pas celui du système. En solo, `OnTick` ne tourne pas pendant la pause (mesuré en jeu le
  2026-12-22 : 1 `OnTick` et 8 729 `OnTickEvenPaused` en 73 s de pause) : une pause de plus d'une minute finissait le
  guet. Une image de plus de 250 ms (`TICK_GAP_MS`) compte pour 250 ms, et rien quand `isGamePaused()`.
- Loin de toute rive (0.10.17) : l'Ohio fait près de 300 cases de large au nord de West Point (eau de y 6309 à 6600 en
  x 11505) ; au milieu, la rive est à près de 150 cases, plus loin que ce que voient le jeu (`Sim.SHORE_RADIUS`, 45) et le
  serveur (`Sim.SHORE_FAR`, 100 ; journal « no dry ground within 100 tiles »). En selle (cavalier ou passager), le jeu
  note toutes les 0,5 s l'endroit sec sous lui (`Ride.noteDry` : `Sim.nearestDry` à 2 cases) ; en quittant la terre, il
  le garde dans `DBL_dryX`, `DBL_dryY` et l'envoie au serveur avec les marques (`flags` : `dx`, `dy` ; une fois par
  traversée, s'il est à plus de 30 cases du dernier envoyé). `setDown` sans rive : marche (`far`) vers cet endroit ;
  après chaque bond, `Sim.offWater` cherche une rive (la carte se charge en chemin) et la prend si elle est plus près ;
  la réponse du serveur (`Ride.onShore`) remplace aussi une marche `far` plus longue. Revenu dans la partie, l'endroit
  vient de la copie du serveur. Ni la marche ni le retour ne tirent un personnage assis dans un véhicule. Un cavalier coupé en vol au-dessus de l'eau revient à l'étage 0, déjà sur l'eau (vu en jeu :
  sa copie du serveur tombe pendant les 8 s où le serveur attend ses messages de vol) : `Ride.rejoinStep` le mène
  aussi à la rive, pas seulement un personnage revenu en l'air. Journal du jeu : `put down on water at …: led ashore
  to … (n tiles)`, `ashore at …`, `rejoined on water at … (was on dragon #…): led ashore`.
- Demandes au serveur pendant une marche lointaine (0.10.18) : chaque « shore » coûte au serveur une recherche sur
  100 cases (`Sim.nearestDry`, 71,2 ms mesurés sur le serveur dédié au milieu de l'Ohio le 2026-12-22, avec 57 % des
  cases chargées). La marche `far` note où le serveur a été demandé (`Ride.ashore.ax`, `ay`) et ne le redemande qu'à
  30 cases de là (`FAR_ASK_TILES`), si le jeu ne voit toujours pas de rive, et au plus toutes les 3 s
  (`SHORE_ASK_MS`) : en jeu, quatre demandes en 13,6 s, toutes les 4,5 s (trois bonds). `dryOutdoor` regarde d'abord
  `isFree(false)`, faux sur l'eau (deux appels au jeu par case d'eau au lieu de cinq). La position notée par le
  journal du serveur (`shore for … at …`) est celle de sa copie du joueur, en retard de quelques cases.
- Montée (0.10.18, `freshMount` dans `Ride.begin` et `Ride.boardBegin`) : la marche vers la rive est arrêtée, la marque
  `DBL_ashore` retirée (elle part au serveur avec la montée : la copie du serveur l'efface aussi, vu en jeu en dédié et
  en partie hébergée, cavalier et passager) et l'endroit sec repart du lieu de la montée (`Sim.nearestDry` à 45 cases),
  pas d'un vol d'avant.
- Sol des tours (0.10.18) : `DBL.floorZ` ne cherche que jusqu'à l'étage 7 (`DBL.MAX_ALT`), sauf avec `high` (jusqu'à
  l'étage 31). Le retour en jeu (`Ride.rejoinStep`), le dragon disparu (`Ride.abort`), la selle reprise
  (`Ride.forcedOff`), le passager (`Sim.passengerGround`, `Sim.landWithPassenger`) et le tombeau (`Server.noteGrave`)
  cherchent jusqu'en haut. Le saut se compte depuis `DBL.jumpGround` (le toit, ou le faîte d'un toit en pente), dans
  le jeu et sur le serveur (`groundAt(…, jump)`) ; un serveur sans la case croit le sol annoncé jusqu'à l'étage 31.
  0.10.19 : l'ombre et la lumière du dragon (`DBL_Render.lua`, dessinées par chaque jeu) cherchent aussi jusqu'en haut.
  0.10.20 : le sol du dragon monté aussi, dans le jeu du cavalier (`Ride.update`) et sur le serveur (`groundAt`, pour
  `Server.limitRide` et `H.dismount`) : au-dessus d'un toit plat plus haut que l'étage 7, le plafond de vol se compte
  depuis le toit, et le dragon s'y pose (vu en jeu en dédié et en partie hébergée : montée à 9 + 3 étages + la selle
  au palier 1, aucune ligne « ridealt » au journal du serveur, descente de selle acceptée, cavalière à l'étage 9). Un
  serveur sans la case croit le sol annoncé pour le vol jusqu'à l'étage 7 seulement (forgé à 31, il ferait voler à
  38). Le souffle vise aussi le toit (`Ride.breathe`, lumières du jet dans `DBL_Fire.lua`) ; l'anneau du serveur
  contre la propagation du feu prend son étage.
- Tours de plus de 15 étages (0.10.21) : la recherche des toits (`DBL.SCAN_TOP`) va jusqu'à l'étage 31, et aucune
  altitude ne passe l'étage 31 (`DBL.skyCap`), où le jeu laisse un personnage : dans le jeu du cavalier
  (`Ride.update`), sur le serveur (`Server.limitRide` : plafond ; message refusé au-dessus de 31 + 3, 15 + 3 avant)
  et pour les dragons qui volent seuls (`Sim.overRoofs`, appelé par `Sim.update` sur le serveur et en solo). Contre une
  façade, le cavalier s'arrête et monte. Arrêté, il regarde devant dans la direction des touches, et le serveur
  devant son cap (`args.a`, `args.b`) : sinon la copie du serveur restait 21,7 étages plus bas, puis sautait.
  0.10.23 : pas pour un dragon posé qui ne peut pas décoller (épuisé, sous 30 % d'endurance, affamé). Chez le cavalier
  (`Ride.update`, `held`) comme sur le serveur (`Server.limitRide`), seule compte alors la colonne sous la selle (sous
  le dragon, pour le serveur) : la case à 1,5 case dans la direction des touches comptait comme sous lui, il n'était
  plus « posé », et la montée automatique le hissait sur le toit d'un bâtiment proche (banc hors jeu : z 25,56 en
  5 s contre une tour de 29 étages à 1,4 case ; le serveur gardait une selle annoncée à z 12 avec un cap tourné vers
  elle). Il ne bouge pas au sol, sauf l'élan d'un atterrissage : une façade à 1,5 case dans le sens de cet élan
  l'arrête, comme en 0.10.22, sans compter sous lui (sinon il glissait au-dessus d'elle, puis montait sur le toit :
  z 29,81 au banc avec un élan de 6 cases/s). Le serveur le dit « posé » avec la même marge que le cavalier (selle
  + 0,02 étage) : avec 0,05, une copie entre les deux restait clouée au sol pendant que le cavalier montait en volant
  devant une façade (7 étages de retard au banc).
- Dessin du dragon dans chaque jeu (0.10.21, `lightSquare` de `DBL_Render.lua`) : la case donne au modèle sa lumière
  et son étage de dessin (les étages au-dessus d'elle passent par-dessus lui). Une case qu'un joueur n'a jamais vue a
  une lumière de 0 dans son jeu, même en plein jour ; le dragon d'un autre joueur ou un sauvage au-dessus d'elle était
  noir. Ordre : la case d'air de son étage si elle est éclairée, sinon le sol éclairé, sinon la case du joueur.
- Serveur figé ou lent (0.10.21, `Server.frameCheck`, appelé par `Server.onTick` et par chaque message de vol, car
  dans le jeu les messages passent parfois avant l'image du serveur) :
  - le silence d'un cavalier (`Server.checkSeats`) ne compte qu'après 8 s **et** 20 images du serveur sans message
    accepté (`RIDE_TIMEOUT_TICKS`) : un serveur figé n'avance pas ses images ;
  - une image plus de 400 ms après la précédente (`SLOW_MS`) appelle `Server.stalled` : pour chaque cavalier, la
    position de la copie et l'heure de son dernier message accepté sont notées (8 s). Une position est alors permise
    si elle est à portée de ce point (15 cases/s depuis lui), et `Server.limitRide` compte la vitesse depuis ce point.
    Une autre image lente dans la fenêtre garde ce point, 20 s au plus (`ANCHOR_MAX_MS`) ;
  - la fenêtre se ferme au premier message accepté plus d'1 s après la dernière image lente (`STALL_SETTLE_MS`) et
    500 ms sans message jeté par le seau de jetons (`RATE_QUIET_MS`) : un serveur dédié lit sa file en plusieurs
    images (~200 messages après un gel de 10,5 s), et un bond forgé ne doit pas profiter de la fenêtre ensuite ;
  - hors de cette portée, un bond n'est plus refusé : la position est ramenée à ce qui est permis depuis la copie
    (`RIDE_JUMP`, 8 cases, ou 15 cases/s), puis bornée par `Server.limitRide`. La copie rattrape le cavalier
    d'elle-même, à ~25 cases/s de plus que lui.
  - (0.10.23) les messages de vol reçus depuis la position notée sont comptés (`r.stallN`, remis à zéro quand elle est
    notée) : au-delà de 12 par seconde (`STALL_RATE`) + 15 (`STALL_SLACK`), ce n'est plus une file d'attente, la
    fenêtre se ferme (journal « catch-up window closed »). Un jeu envoie 10 messages par seconde en vol, ceux qui
    attendaient pendant le gel compris ; une vraie file n'est donc jamais coupée, si longue soit-elle (3,1 s pour un
    seul cavalier après un gel de 9,5 s, banc multijoueur ; plus avec plusieurs joueurs : une limite de temps l'aurait
    coupée). Avant, un jeu modifié qui inondait le serveur (100 messages/s) gardait la fenêtre ouverte jusqu'à 8 s,
    chaque message jeté par le seau de jetons repoussant sa fermeture, et des bonds de 196 cases d'un message à
    l'autre étaient pris (relecture du 2026-12-22, banc hors jeu) ;
  - (0.10.23) seule la vitesse horizontale se compte depuis la position notée (`from.el`). Le plafond et la descente
    minimale (0,9 étage/s) se comptent toujours sur le temps depuis le dernier message accepté (`vdt`) : avec
    `from.el`, toute la hauteur au-dessus du plafond était permise d'un coup, et 1 s après une image lente de 1 s, un
    cavalier qui descendait de z 25 (épuisé, ou au-dessus du plafond de son palier) avait sa copie 13 étages plus bas
    que lui ;
  - (0.10.23) un changement de cavalier (`seatChanged`) ferme la fenêtre : un nouveau cavalier monté pendant elle
    profitait de la position notée pour le précédent (bond de 36 cases pris d'un coup). Un passager qui monte ou
    descend (`H.board`, `Server.releasePassenger` : `seatChanged(d, true)`) ne la ferme pas : le cavalier reste le
    même (avant cette correction, sa copie avait 20,8 cases de retard 0,5 s après une image lente de 3 s) ;
  - limite connue : un jeu modifié qui envoie 10 messages par seconde par rafales (3 toutes les 300 ms) garde la
    fenêtre ouverte jusqu'à 8 s (chaque rafale fait jeter un message au seau de jetons, et le compte reste sous
    12 par seconde) ; bonds de 200 cases au plus, dans la portée d'un vol depuis la position notée (relecture de la
    0.10.23, banc hors jeu ; déjà là en 0.10.22).

  Ce qui ne marchait pas, vu en jeu :
  - partie hébergée : les vieux messages acceptés à la reprise remettaient l'heure du dernier message à « maintenant »,
    et la vraie position, 131 cases plus loin, était refusée à chaque message (49 refus) ;
  - un « crédit » (la durée du gel ajoutée une fois au saut permis) : quand la file était lue dans le désordre, un
    message du milieu le prenait, et la vraie position était encore refusée ;
  - serveur dédié, une image de 700 ms : la file lue dans l'ordre, le seau de jetons garde les plus anciens, et le
    saut permis rattrapait à 1 case/s (23 et 10 refus, copies figées au moins 4 s) ;
  - serveur dédié chargé, sans gel : quelques images lentes de 0,5 à 1,3 s, puis 51 et 46 bonds refusés de suite. Un
    bond refusé ne changeait rien, l'écart ne se refermait pas (le cavalier vole presque à 15 cases/s), et les deux
    cavaliers ont perdu leur siège au bout de 8 s (film `chasse_153`). Le même blocage suivait une coupure du réseau
    du cavalier de 1,5 s à pleine vitesse (banc multijoueur, scénario sg).
- Montée sur un dragon tout juste posé (0.10.20, `Ride.begin`) : la copie du dragon chez le joueur peut avoir encore
  quelques centièmes d'étage de retard sur la pose du serveur (0,03 vu en dédié, monté dès l'arrivée du dragon
  appelé) ; il n'était pas « posé » (0,02 de marge) et la descente de selle était refusée. À la montée, il est remis
  à hauteur de selle s'il est à moins de 0,25 étage au-dessus.
- Robes décochées (0.10.19) : ce que le serveur donne ou annonce suit la robe montrée (`Robes.of`), pas la robe tirée
  au sort : écaille de mue (`H.pet`), écaille d'un reposoir, `API.dragonOf` et signaux « après un souffle ». La
  cueillette (définitions faites par chaque machine) n'a alors que la Rouille. Vu en jeu en partie hébergée : le
  dragon d'alice (Noir de gouffre) montré Rouille, écaille Rouille dans la copie du serveur et dans son jeu.
- Pour un dragon, le « joueur » qu'il regarde : la victime choisie pendant un piqué, le dragonnier qui l'a
  appelé pour un dragon appelé, sinon le plus proche vivant (banc privé : sans cela, un dragon appelé allait
  se poser près d'un autre joueur plus proche que l'appelant).

**Joueurs**

- Copies des dragons du serveur : elles **avancent** avec la vitesse reçue (x, y, z ; 0,5 s au plus après
  chaque état, jamais sous le sol) et rattrapent l'écart restant en 0,3 s. Rattraper seulement laissait la
  copie vitesse × 0,3 s en arrière : 1,7 à 2,4 cases pour un dragon de passage (banc privé) ; maintenant 0,6.
- Cases créées pour un joueur monté distant : 3 × 3 autour du siège, et 3 × 3 autour du point « siège +
  vitesse × 0,25 s » **en x, y et z**, à son étage et à celui du siège ; dragon posé ou qui décolle : aussi
  l'étage au-dessus. Pourquoi : la position d'un cavalier arrive jusqu'à 150 ms en avance sur notre dragon
  (montré avec 150 ms de retard), donc plus haut s'il monte, plus bas s'il descend ; banc privé à 100 ms de
  latence, avant cette règle : le cavalier était retiré du monde chez les autres à chaque montée ou descente.
  Un passager, lui, arrive en retard : les cases déjà créées sur le chemin le couvrent. Environ 3 à 5 cases
  créées par case parcourue, chez chaque témoin ⏳ (mémoire, coût d'affichage).
- `ride` part 100 ms après le précédent **prévu** (et non après l'image où il est parti) : 10 par seconde
  quelle que soit la cadence d'images (sinon 7,6 par seconde à 30 images/s).
- Monter, descendre, monter derrière : le jeu du joueur vérifie d'abord (mêmes règles, `Sim.canMount`,
  `Sim.canBoard`), puis demande au serveur, qui répond `seat` ou `res`. En attendant la réponse d'une descente,
  le dragon ne décolle pas (touches ignorées, 3 s au plus).
- Le jeu d'un joueur refuse un siège sur un dragon à plus de 8 cases de lui (il serait téléporté, ce que
  l'anti-triche compterait comme un excès de vitesse) et le rend au serveur (`abort`).
- Quand ce joueur cesse de piloter sa copie (descente, siège retiré), la copie repart de là où elle est : elle
  glisserait sinon vers le dernier état du serveur reçu avant la montée.
- Un `rs` arrivé alors que la copie ne connaît plus de cavalier (parti juste avant la descente) est ignoré.
- Un personnage dont le serveur retire le siège sans qu'il l'ait demandé est posé au sol à la verticale.
- Une demande sans réponse depuis 3 s est oubliée (`PENDING_MS`) et gardée « en retard » (`Ride.late`) : une réponse
  `seat` qui arrive dans les 15 s suivantes (`LATE_MS`) termine encore la descente ou le saut (0.10.5). Un refus (`res`)
  efface d'abord la demande en retard qu'il vise, puis seulement la demande en attente (0.10.14 : le serveur répond dans
  l'ordre ; avant, un saut refusé après les 3 s restait en retard, et une selle reprise dans les 15 s faisait tomber le
  dragonnier au lieu de le poser au sol).
- Le passager qui meurt prévient le serveur (`abort`), qui libère le siège ; comme pour le cavalier en 0.2, on
  ne lui rend pas ses commandes (le personnage est mort).
- « Hello » est renvoyé toutes les 5 s (6 fois au plus) tant que rien n'est arrivé du serveur. (0.7.2 : premier envoi
  au premier tick, puis toutes les 3 s, 10 essais au plus, jusqu'à `snap` ; voir § 4.)

**Solo**

- En solo, la simulation est lancée par `World.onTick` (client) au début de chaque image, avant l'animation et
  le vol du dragon monté : c'est l'ordre de la 0.2. Le fichier `server/` est chargé après ceux de `client/`
  (recherche 05 § 1.1) : son propre `OnTick` passerait en dernier. Sur un serveur, `OnTick` habituel.
- Le solo ne passe jamais par `sendClientCommand` / `sendServerCommand` (le banc solo échoue s'ils sont
  appelés) ; les vrais feux gardent `StartFire(cellule, case, true, 100)` comme en 0.2 (`…, 100, 500` sur un
  serveur, comme le jeu).

## 11. Ajouts de la 0.4 (le dragon du Dragonnier, compétence, endurance, souffle à charges)

Plan : [plan_0.4.md](plan_0.4.md). Le serveur décide de tout ce qui est nouveau ; le jeu du joueur applique les
mêmes règles tout de suite (ressenti) avec les fonctions partagées `shared/DragonBloodline/DBL_Skill.lua` (paliers)
et `DBL_Dragon.lua` (propriétaire, nom, nid, endurance, charges). En solo, mêmes appels directs qu'en 0.3.

| Sens | Commande | Contenu | Règles |
|---|---|---|---|
| C→S | `hello` | (inchangé) | aussi en solo, sans `snap` ni sièges : le serveur crée au besoin le dragon du dragonnier (`Server.ensureDragon`, à son nid) et donne une fois le niveau de départ à un personnage de la lignée sans le métier (partie 0.3) |
| C→S | `breath` | + `ox, oy` = position du dragon chez le cavalier | palier 2, délai du palier − 0,5 s, une charge ; le serveur choisit les zombies (6 au plus, jamais à l'abri) ; vrais feux au palier 5 |
| C→S | `name` | `{i, n}` | propriétaire, dragon posé (ou monté et posé), 8 cases au plus, 1 à 30 caractères (contrôle et `< >` retirés) ; réponse `res` |
| S→C | `dst` | `{i, q, nk, nm, st, ti, ch, cx}` | **au propriétaire seulement** : numéro du nom, nom choisi, endurance, épuisé, charges, charges au plus ; au bonjour, à chaque changement, et au plus une fois par seconde quand l'endurance bouge |
| S→C | `bres` | `{i, zs, ch, n}` | au cavalier : souffle accepté, numéros en ligne des zombies choisis (il enflamme ceux qu'il contrôle), charges restantes |
| S→C | `breathFx` | + `zs` | numéros en ligne des zombies choisis : chaque joueur enflamme ceux qu'il contrôle (il ne cherche plus lui-même dans le cône) |
| S→C | états `st`, `snap` | + `cp` (dragon monté) | le cavalier peut emmener un passager (palier 4) |
| S→C | `res` | `c = "stamina"` | avertissement à 25 %, épuisé, reposé (textes chez le cavalier / propriétaire) |

Le serveur limite aussi chaque `ride` (`Server.limitRide`) : vitesse du palier × 1,25 (+ 1,5 case), altitude du
palier au-dessus du sol (ou des toits sous le dragon et devant lui) + 0,3 étage, pas de décollage sous 30 %
d'endurance ; épuisé, pas de montée et une descente d'au moins 0,9 étage/s. Le dragon n'appartient qu'à un compte
(`d.owner` = nom du compte) : seul ce compte le monte (`Sim.canMount`) ; chez un joueur, « mon dragon » est celui
décrit par `dst`.

Corrections après la relecture de la 0.4 (`R_revue_04`) :

| Règle | Où |
|---|---|
| `addXp` ne fait rien si le personnage n'est pas « dans le monde » ; sur le serveur, la copie d'un cavalier en plein air n'a pas de case (`IsoPlayer.updateRemotePlayer` → `removeFromSquare`, `ensureOnTile` aux étages zi et zi+1) : XP gardée sur le serveur seulement, dans les données de la partie (`xpKept[compte]` avec le nom du personnage, 0.10.9 ; vidée à la mort, refusée à un autre nom sauf renommage par un administrateur, 0.10.10 ; par compte jusqu'à la 0.10.7 : un mort en vol la laissait au personnage suivant ; dans les données du personnage en 0.10.8 : effacée par le renvoi de ces données par le jeu, à chaque vêtement changé), versée chaque seconde dès que possible ; le niveau de départ (partie 0.3) n'est marqué « donné » (`DBL_startGiven`, par personnage) que s'il l'est | `Skill.addXp`, `Skill.payBank`, `Skill.forget`, `Skill.followName`, `Skill.grantStart`, `Server.payXp` |
| Le sol du dragon monté est celui du serveur (`groundAt`, le `g` du joueur seulement là où il n'a pas la carte) : endurance, XP d'atterrissage, décollage sous 30 % | `Server.limitRide`, `H.ride` |
| La vitesse annoncée (`u, w` : regard des toits devant, prolongation chez les autres) est bornée à celle du palier | `Server.limitRide` |
| Souffle : à plus de 60° du cap du dragon, le cap du serveur est pris ; vrais feux seulement dans le cône (40° + 2 cases) ; un souffle ignoré (champs absents, point visé trop loin) renvoie `dst` | `H.breath` |
| Charge retirée à l'avance chez le joueur : rendue après 2 s sans `bres` ni `dst` | `Ride.checkPrediction` |
| Un dragon qui passe à « away » (téléporté à son nid) est annoncé à **tous** les joueurs ; chez un joueur, une copie sans nouvelles depuis 5 s est oubliée, quelle que soit sa distance (sauf celle du dragon où il est assis) | `Server.sendStates`, `NC.onTick` |
| Partie 0.3 : au démarrage, le compte qui montait un dragon de la famille est noté (`d.legacyRider`) ; ce dragon l'attend au lieu de disparaître et lui est donné à son bonjour ; jamais d'adoption par le numéro en ligne (`caller`) en multijoueur | `Server.startCleanup`, `Server.ensureDragon`, `goAway` |

Banc (`tests/sim_mp.lua`) : la copie du serveur n'est « dans le monde » que si la case de son étage (ou de l'étage
au-dessus) existe, comme dans le jeu ; scénarios j, k, l, m, o renforcés, p (partie 0.3 sur un serveur).

## 12. Ajouts de la 0.5 (besoins du dragon : lien, faim, santé, humeur ; soins)

Plan : [plan_0.5.md](plan_0.5.md). Règles et valeurs : `media/lua/shared/DragonBloodline/DBL_Needs.lua`. Le serveur
décide tout ; le propriétaire seul est informé (comme la confiance des animaux du jeu, que le serveur n'envoie qu'au
joueur concerné, recherche 08 § 4). En solo, le même code tourne sur la machine du joueur.

| Sens | Message | Champs | Règle |
|---|---|---|---|
| S→C | `dst` | + `bd, hu, he, sr, nv, fl, pa, fu, sf` | **au propriétaire seulement** : lien du propriétaire (0-100, entier), faim et santé (0-1, au centième), humeur (0-100), nerveux, enfui, heure de jeu de la dernière caresse, heure de jeu du retour d'un dragon enfui ; `sf` = les états que le serveur a décidés (`hungry`, `starving`, `hurt`, `restless`, `canFly`, `canBreathe` ; relecture 0.5, point 7) : le joueur s'en sert au lieu de recalculer sur des valeurs arrondies (une faim de 0,802 arrive « 0,80 ») ; renvoyé à chaque changement (valeurs arrondies et états) |
| C→S | `pet` | `{i}` | ton dragon (`d.owner`), posé, toi à pied à 3 cases au plus (+ 1 de marge), une fois par heure de jeu ; lien +2, humeur −10, XP +2 ; réponse `res` (`c = "pet"`) |
| C→S | `feed` | `{i, it}` | `it` = numéro de l'objet (`getID`), lu par `Net.itemId` (entier de 32 bits : le jeu les tire entre 1 233 423 et 2 147 483 645, au-delà du plafond 1e7 de `Net.num` ; relecture 0.5, point 1) ; un repas toutes les 2,5 s par joueur en moyenne, trois d'avance au plus (`IGUI_DBL_FeedTooSoon`) ; mêmes conditions (option « Nourrir le dragon d'un autre » : n'importe quel joueur), objet trouvé par le serveur dans l'inventaire du joueur (`getItemWithIDRecursiv`), viande (`FoodType` Meat, Beef, Poultry, Game, Venison, Sausage, Bacon ; pas `ItemTag.HAS_METAL` : `hasTag` ne prend pas de chaîne en 42.22 ; `getHungerChange` < 0), pas pourrie (`isRotten`), dragon qui a faim (≥ 0,05) ; le serveur **retire l'objet** (`Remove`, puis `sendRemoveItemFromContainer`, comme `ClientCommands.lua`) ; faim − `|HungerChange|` / 10 ; lien +3 (de celui qui nourrit), humeur −5, XP +2 (dragonnier) **au prorata** de la faim retirée (0,1 = gain plein ; point 3) |
| S→C | `claw` | `{i, z}` | lien ≥ 80 : le dragon griffe un zombie collé à son cavalier en selle au sol, ou à son propriétaire à pied à 2 cases au plus de lui posé (point 8), toutes les 3 s ; `z` = numéro en ligne du zombie : le jeu qui le contrôle le tue (`Kill`), comme les zombies du souffle ; son et animation par `ev` (`e = "attack"`, `k = "claw"`) ; journal (point 15) : `claw: dragon #… asks the player who controls zombie …` sur le serveur, `claw: zombie … killed here` / `… controlled by another player` / `… not loaded here` chez les joueurs |
| S→C | `res` | `c = "needs"` | à son propriétaire : « il s'enfuit au nid », « il est mort » (option), « il s'est remis » |
| S→C | états `st`, `snap` | + `cr` (dragon monté, passager refusé) | la raison : `IGUI_DBL_NoPassengerYet` (palier 4) ou `IGUI_DBL_NoPassengerBond` (lien 60) |

Le serveur :
- une fois par **minute de jeu** (`Server.needsMinute`) : rattrape le temps depuis `d.needsAt` par tranches d'une heure
  au plus, les heures rattrapées au calme (contexte neutre, sans les zombies de maintenant ; point 11), la dernière
  minute avec le contexte du moment ; applique faim, santé, lien, humeur (`Needs.pass` ; au nid, faim plafonnée à 0,5
  et pas de famine), écrit `seenAt` après la boucle, puis les états (`Needs.updateFlags` : nerveux 10 minutes
  au-dessus de 80, fuite au nid à 0 de santé, retour à 0,3 au bout de 12 heures) ; « vu » = son propriétaire en ligne
  à 30 cases ou sur lui ;
- **propriétaire déconnecté** (point 5) : rien ne change (`Needs.freezeFor` décale `needsAt`, `seenAt`, `fledUntil`,
  `nervousUntil`) ; à son retour (nouvel objet joueur sur le serveur, ou `hello`), le temps sans tic (serveur resté
  vide, sans pause) est figé aussi, même si la minute du serveur passe avant le `hello` ;
- toutes les **0,5 s** (`Server.needsTick`), **en temps réel**, pour un dragon posé (ou monté au sol) : zombies collés
  (1,2 case, −1/600 de santé par seconde chacun : 5 zombies, 2 minutes), zombies à moins de 6 cases (+0,04 de stress
  par seconde chacun : 10 zombies, nerveux en 2 min 30 ; point 6), feu sous lui (`IsoGridSquare:has(IsoFlagType.burning)`,
  −0,02 par seconde ; lien −2 par épisode seulement s'il a soufflé dans la minute, point 10), défense (lien 80) ;
  santé à 0 : fuite, sauf en l'air avec quelqu'un sur lui : il se pose d'abord (point 9) ;
- revérifie chaque effet là où il décide déjà : décollage (`Dragon.takeOffBlock` dans `Server.limitRide` : affamé),
  souffle (`H.breath` : affamé), vitesse permise (`Server.maxSpeed` : blessé × 0,8), monter (`Sim.canMount` : nerveux),
  passager (`Sim.passengerAllowed` : lien 60), appel (`H.call` : enfui, lien < 20 une fois sur deux), endurance
  (`Dragon.drain` : lien 40, blessé ; `Dragon.rest` : 75 % au plus s'il a faim).

Chez le joueur, les actions « Caresser » et « Nourrir » sont des actions chronométrées sans `complete` : le jeu ne les
rejoue pas sur le serveur (comme `ISPlantInfoAction`) ; à la fin, elles envoient `pet` / `feed`. Rien n'est appliqué
chez le joueur : il attend `dst` et `res`. La fiche, les moodles et la ligne au-dessus du cavalier lisent
`Dragon.sheetData` sur la description reçue (`srv` = `sf`) ; le dragon d'un autre (option) n'a pas de `dst` chez ce
joueur : sa fiche ne montre que sa robe et sa forme. « Renommer » est grisé au-delà de `Dragon.RENAME_DIST` (8 cases),
la distance que le serveur accepte (+ 1 de marge).

Banc (`tests/sim_mp.lua`) : scénario s (rattrapage d'un jour, faim posé, `dst` au propriétaire seul et rien dans `st`,
nourrir avec un numéro d'objet réaliste (> 1e7) et la viande retirée chez le serveur et chez le joueur, au prorata, un
repas toutes les 2,5 s, une seule fois, refus pour un autre joueur puis option (sa fiche : robe et forme), caresser,
nerveux, états du serveur (affamé à 0,802, blessé à 0,497), affamé, blessé, lien 80 et 60, fuite au nid, propriétaire
déconnecté 30 heures puis de retour après 30 heures d'un serveur sans tic : rien n'a bougé). Le harnais n'accepte
`hasTag` qu'avec un `ItemTag` et tronque un numéro d'objet à virgule comme le jeu. Le harnais garde le même objet (même numéro) dans l'inventaire du
joueur et de sa copie du serveur ; `sendRemoveItemFromContainer` n'existe que sur le serveur et le retire chez le joueur ;
un zombie n'est tué que par le jeu qui le contrôle.

## 13. Ajouts de la 0.9 (« Le souffle qui cuit »)

Règles et valeurs : `media/lua/shared/DragonBloodline/DBL_Crafts.lua`. Le serveur décide de tout et crée ou retire
lui-même chaque objet ; en solo, le même code tourne sur la machine du joueur. Le joueur n'envoie que des numéros.

| Sens | Message | Champs | Règle |
|---|---|---|---|
| C→S | `coke` | `{i}` | ton dragon, posé, toi à pied à côté (`careCheck`, comme `pet`) ; option *Souffle de cokerie* ; palier 2, pas affamé, une charge ; une cuisson toutes les 2,5 s par joueur en moyenne ; le **serveur choisit** 8 charbons de bois dans l'inventaire (sacs compris, jamais ceux en favori), les retire (`sendRemoveItemFromContainer`) et donne 4 `Base.Coke` (`sendAddItemToContainer`) ; XP +2 ; réponse `res` (`c = "coke"`) |
| S→C | `breathFx` | + `ck = true` | jet « outil » court et bas devant la gueule, sans feu au sol ni zombie, envoyé aux joueurs proches **et au propriétaire** (cokerie ou `API.useBreath`) |
| C→S | `heal` | `{i, it}` | `it` = numéro de l'onguent (`Net.itemId`), trouvé par le serveur dans l'inventaire ; mêmes conditions que `feed` (option *Nourrir le dragon d'un autre* comprise) ; `Crafts.salveReady` (blessé, déjà calme, 2 heures de jeu entre deux soins qui guérissent, 1 heure entre deux fumées) ; un soin toutes les 2,5 s en moyenne ; cataplasme et fumée retirés, onguent au saindoux : un usage (`UseAndSync`, qui prévient le jeu du joueur ; vide, le jeu le remplace par sa jarre) ; lien +1, humeur −5 (soin qui guérit), XP +1 (son propre dragon) |
| S→C | `dst` | + `ha, ca` | heure de jeu du dernier soin qui guérit et de la dernière fumée : le menu grise « Trop tôt » chez le joueur |
| C→S | `pet` (inchangé) | `{i}` | le serveur tire la mue (`Crafts.moltDue`, `ZombRand` du serveur) et donne l'écaille de la robe ; réponse « Ton dragon gronde doucement. Une écaille de mue tombe » |
| C→S | `whistle` | `{it}` | le serveur vérifie que l'objet est un Sifflet du Creux de l'inventaire ; un Dragonnier : la même chose que `call` ; un survivant : `ev` (`e = "call"`) aux joueurs proches **sauf lui** (il l'a déjà joué), puis, si l'option *Le sifflet attire les sauvages* le permet (« En solo seulement » par défaut : jamais en multijoueur), s'il est dehors, si la chance d'attaque n'est pas 0 et s'il n'a pas déjà attiré un sauvage dans la journée de jeu (par compte) : `Sim.lure` envoie un sauvage libre piquer sur lui ; sinon `res` « Rien ne répond » |
| C→S | `jump` | `{i, x, y, z, g}` | le cavalier de ce dragon, en vol ; le serveur revérifie Knox Parachute (`getActivatedMods`), le parachute plié porté (`getWornItems`) et la hauteur (`groundAt`, 3 étages au moins, 0,5 de marge) ; puis `Server.riderLost` (le dragon repart, ou se pose doucement avec un passager) et `res` ; le jeu du cavalier le lâche (`Ride.finishJump`) |
| S→C | `res` | `c = "needs"` | « Six pierres en tertre, là où il est tombé : le Creux s'en souviendra » (mort du dragon, option) ; « Le tertre est dressé. Le prochain dragon du Creux le saura » |

Le serveur, sans demande :
- **reposoirs** (`Server.leaveTrace`) : quand un sauvage posé repart calmement ; os et écaille posés au sol par
  `IsoGridSquare.AddWorldInventoryItem`, que le jeu envoie lui-même aux joueurs ; seulement là où la carte est
  chargée (case du serveur existante), jamais en ville (zones de la carte) ;
- **tertre** (`Server.checkGraves`, toutes les 5 s s'il y a un tombeau en attente) : le sprite du cairn du jeu à
  moins de 3 cases du tombeau, là où la carte est chargée ; le lien du dragon suivant du compte monte à 40 ;
- **sifflet de la famille** : donné avec la Lettre de Mémé, ou dans la minute de jeu aux Dragonniers d'avant la 0.9
  (`sendAddItemToContainer`) ;
- **cueillette** : chaque machine fait les mêmes tables (`preAddItemDefs`) ; le jeu donne l'objet ramassé depuis le
  serveur (`forageServer.onPickup`) ⏳ vu en jeu.

Banc (`tests/sim_mp.lua`) : scénario v (un troisième joueur, V, niveau 8) : cokerie (charbons retirés et cokes donnés
des deux côtés, jet vu par V et un autre joueur, aucun feu, signal de l'API ; une demande forgée par un autre joueur
refusée), mue avec le tirage du serveur forcé, cataplasme, onguent au saindoux (3 usages par `UseAndSync`, puis la
jarre des deux côtés), sifflet d'un survivant (option par défaut : rien ne pique et « Rien ne répond » ; son entendu
par V et pas par celui qui siffle ; « Toujours » : piqué), reposoir hors ville et pas en ville (zones simulées), saut
(un autre joueur avec un parachute forge un saut en vol : refusé, V toujours en selle ; V saute : selle libérée).
Le banc ne refait pas le paquet ItemStats du jeu (le stub recopie le nombre d'usages tel quel) : c'est
`tests/sim_lore.lua` qui contrôle la valeur de `UseDelta` (voir [technique.md](technique.md), onguents ; avec 0.33,
le joueur voyait un usage de moins sur serveur dédié).
Le harnais : `getMetaGrid` et ses zones, `UseAndSync` (sur le serveur seulement, recopié chez le joueur),
`getWornItems`, `getActivatedMods`, `getSprite`, et `AddWorldInventoryItem` (refusé chez un joueur).

## 14. Ajouts de la 0.10 (« La radio du Creux »)

Aucun message nouveau du mod : la radio passe par celle du jeu.

- **Le serveur seul diffuse** (`DBL_RadioServer.lua` s'arrête chez un joueur, `isClient()`). La chaîne des familles
  est créée sur le serveur à `OnLoadRadioScripts` ; les émissions d'Earl et la ligne de l'AEBS y sont fabriquées, et
  le jeu envoie chaque ligne à tous les joueurs (`ZomboidRadio.SendTransmission` → `GameServer.sendIsoWaveSignal`).
  Chaque jeu la donne à ses propres appareils réglés sur la fréquence. Un joueur n'a rien à envoyer.
- **Langue** : les lignes sont écrites une fois, sur le serveur, dans sa langue, pour tous les joueurs. Un serveur
  dédié ou hébergé ne charge pas les traductions des mods (essai du 2026-12-06 : « Missing translation » pour toutes
  nos clés), mais il a celles du jeu, dont les noms de zone de l'AEBS : le mod lit donc lui-même ses fichiers
  `Translate/<langue>/IG_UI.json` (`getModFileReader`), une fois. Une langue que le mod n'a pas : tout en anglais
  (`Radio.EN`), côté de la carte compris (`Radio.ZONE_EN`). Vu en jeu : avant la correction, Earl parlait anglais et la
  ligne de l'AEBS sortait « Low-altitude air activity, du centre sector. » ; après, tout en français sur les deux
  serveurs, et en espagnol sur un serveur dédié espagnol (0.10.1). **Régler la langue d'un serveur dédié** : son
  `options.ini` ne compte pas (`language=ES` y est resté sans effet) ; c'est la langue de Java, donc du système, ou
  `-Duser.language=es -Duser.country=ES` sur la ligne de commande (« translator: language is ES » au journal).
- **Passages de sauvages** : notés par le serveur (`Sim.listener.changed`, données de la partie), jamais chez un
  joueur. Un passage n'est dit qu'une fois (0.10.1) : le même sauvage garde « déjà dit » jusqu'à son départ au loin.
  0.10.19 : la ligne est insérée juste après l'intro du bulletin (`bc:getLines():add(1, line)`, la liste du bulletin,
  un `java.util.ArrayList`), pas à la fin : le serveur remplace le bulletin à chaque heure de jeu, et une ligne en
  dernier pouvait être coupée. Vu en jeu en dédié (bob à la radio) et en partie hébergée.
  0.10.20 : le côté de la carte. Dans le jeu 42.23.0, `getCellMinX`… et `getMinX`… de la grille donnent -250 à 250
  cellules (tout le monde possible) : chaque passage tombait au centre. Les bornes viennent des cellules qui ont des
  données (`IsoMetaGrid.getCellData`, 4 065 cellules de 0,0 à 77,62 pour « Muldraugh, KY »), cherchées une fois au
  démarrage (`RS.findBounds` : `OnServerStarted`, et `OnGameStart` en solo ; 63 ms sur un serveur dédié, 154 ms en
  solo) puis gardées (`Radio.bounds`). Pas pendant `OnLoadRadioScripts` : la grille n'y avait pas encore toutes ses
  cellules (bornes jusqu'à la cellule 55, vu sur un serveur dédié). Vu en jeu : « secteur du nord » pour un passage en
  13000,1500, entendu par bob sur 96,2 MHz ; « ouest » pour un sauvage passé en 6437,7499 en solo.
- **La cassette** : chaque machine enregistre la cassette (`OnInitRecordedMedia`) et lit ses lignes dans sa propre
  langue (0.10.19 : le nom de son onglet dans la fenêtre Littérature, `IGUI_LiteratureUI_RecordedMedia_DBL-VHS`,
  aussi) ; l'objet est créé là où naît le butin (le serveur) et son `OnCreate` y pose la cassette ; le numéro de la
  cassette suit l'objet, et le serveur envoie la liste des cassettes aux joueurs (`RecordedMedia.sendRequestData`).
- **Administrateur** : option *La radio du Creux* ; la chaîne est créée au chargement du monde : un changement de
  l'option compte pour la chaîne au prochain démarrage du serveur, tout de suite pour l'AEBS.

Banc (`tests/sim_mp.lua`) : scénario w : la radio existe sur le serveur et pas chez le joueur W (le fichier serveur
s'arrête chez lui), la partie commune est chargée des deux côtés, la cassette est enregistrée sur les deux machines
avec ses dix lignes, et un passage de sauvage est noté par le serveur seulement. Le harnais connaît les événements
`OnLoadRadioScripts` et `OnInitRecordedMedia`.
