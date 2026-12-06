# C — Ce que le dragon donne aujourd'hui (Dragon Bloodline 0.3.2) et comment le rééquilibrer

Analyse en lecture seule du dépôt `~/Documents/Dev/Repo/Projet/DragonBloodline` (commit 56c7e60, v0.3.2, jeu 42.22.2).
Rien n'a été modifié. Les deux bancs passent tels quels : `tests/sim_dbl.lua … real` → OK, `tests/sim_mp.lua … --real` → OK.

Abréviations des fichiers (dossier `mod/Contents/mods/DragonBloodline/42/media/lua/`) :

| Abréviation | Fichier |
|---|---|
| Core | `shared/DragonBloodline/DBL_Core.lua` |
| Sim | `shared/DragonBloodline/DBL_Sim.lua` (vie des dragons non montés) |
| Net | `shared/DragonBloodline/DBL_Net.lua` |
| Ride | `client/DragonBloodline/DBL_Ride.lua` (vol monté, souffle) |
| Client | `client/DragonBloodline/DBL_Client.lua` (touches, menu) |
| Fire | `client/DragonBloodline/DBL_Fire.lua` (effets du souffle, petites flammes au sol) |
| NetClient | `client/DragonBloodline/DBL_NetClient.lua` (copies des dragons chez chaque joueur) |
| World | `client/DragonBloodline/DBL_World.lua` (animation ; lance la simulation en solo) |
| Server | `server/DragonBloodline/DBL_Server.lua` |
| sandbox | `media/sandbox-options.txt` ; Traits = `media/scripts/DragonBloodline/DBL_Traits.txt` |

Durées réelles calculées avec la journée par défaut (1 h 30 réelle par jour : 1 heure de jeu = 3 min 45).
⏳ = pas vérifié (ni dans le code du jeu, ni en jeu).

---

## 1. Inventaire : ce que le dragon donne au joueur

### 1.1 Le trait
- « Lignée de dragonniers », **4 points** (Traits:19), aucune exclusion, aucune profession ne le donne.
  À comparer aux traits du jeu (`media/scripts/generated/characters/character_traits.txt`) : Courageux, Organisé,
  Gracieux, Discret coûtent aussi 4 ; Athlétique et Fort coûtent 10. Le dragon coûte le prix d'un petit trait.
- Description affichée : « Les dragons ne t'attaquent pas » (Translate/FR/UI.json).

### 1.2 L'appel
- Conditions : avoir le trait, être **dehors** à pied (pas dans un bâtiment ni un véhicule, vivant)
  (Client:31-38, Core:183-187 ; revérifié par le serveur Server:413-423).
- Recharge : **10 s réelles** chez le joueur (Client:18, 40), 5 s sur le serveur (Server:39, 426). Aucune recharge en
  heures de jeu, aucun coût.
- Refus seulement si un dragon est déjà posé, appelé ou en train de se poser à moins de **60 cases** (Sim:265-270).
- Portée : **toute la carte**. Le dragon choisi : le plus proche qui vole à moins de 150 cases (Sim:272-275) ; sinon
  n'importe quel dragon sauvage parti au loin, **téléporté à 70 cases** du joueur (Sim:277-291) ; sinon un « dragon de
  la famille » **créé sur place** (Sim:282-284) — donc toujours un dragon, même avec 0 dragon sauvage.
- Arrivée : 9 cases/s (Sim:41), environ 10 s depuis 70 cases (README) ; il se pose à l'étage du joueur, 2 à 5 cases
  devant lui (Sim:405-412, rayons Sim:157).
- Il attend **2 heures de jeu = 7 min 30** qu'on le monte (Sim:47, 416). Après une descente, il attend encore 2 h
  (Server:494). Puis il repart ; un dragon de la famille qui repart est **effacé** (Sim:115-118) : il n'y a pas de
  « mon dragon », chaque appel peut donner un dragon neuf.

### 1.3 Monter
- Dragon posé, à **4,5 cases** au plus, même étage, trait, pas en véhicule (Sim:185-192 ; 1 case de marge en
  multijoueur, Server:93-96). Monter est instantané (pas d'action chronométrée).
- **N'importe quel dragon posé** : un dragon sauvage, ou le dragon appelé par un autre dragonnier (aucun propriétaire).

### 1.4 Vol
- Vitesse : **7 cases/s**, **12,6** avec la touche de course (Ride:45-46, 720-721). Option « Vitesse de vol » 0,5 à 3
  → en solo jusqu'à 21 et **37,8 cases/s** ; en multijoueur plafond 15 (Ride:47, 722). En 1 minute réelle à 12,6 :
  756 cases ; 1 km en 80 s, en ligne droite, sans route ni carburant.
- Altitude : jusqu'à **z = 7,8** (7 étages + selle 0,8 ; Ride:705, Core:28, selle `DBL_ModelData.lua:99`) ; plus haut
  au-dessus d'un grand bâtiment (jusqu'à l'étage 15 examiné, Core:167). Remarque : le plafond est compté depuis
  l'étage 0, pas « au-dessus du sol » comme le dit le commentaire de Core:28.
- Montée 1,8 étage/s (Ride:50) ; au décollage +0,9 étage à 2,16 étages/s (Ride:51, 697-699) : **hors d'atteinte
  (z ≥ 1,7) en moins d'une demi-seconde**, au plafond en 4 s environ.
- **Montée automatique** au-dessus des toits : 5 étages/s (Ride:56, 706-716), freinage si on est déjà au niveau du
  toit (Ride:725). On ne peut ni descendre dans un toit ni descendre du dragon en l'air (Ride:298-301, Server:486).
- Passe-muraille forcé (Ride:243, 756) — actif seulement en mode debug ou en multijoueur (README, ⏳ en solo normal).
- **Durée de vol illimitée** : un dragon monté n'est jamais simulé ni rappelé (Server:693) ; il peut rester en l'air
  des jours.

### 1.5 Souffle de feu
- Recharge **3 s** (Ride:52, 491-492 ; serveur 2,5 s, Server:35, 606). **Aucun coût, aucune limite.** 20 souffles par
  minute réelle.
- Portée : 8 cases + 0,8 par étage de hauteur (Ride:53, 494) : **8,6 cases posé, 14,2 cases au plafond**
  (plafond serveur 16, Server:36, 613).
- Zombies : **tous** les zombies du cône (±32°, Ride:54) à portée et pas plus haut que le dragon + 0,5 étage
  prennent feu (Ride:466-485). **Pas de nombre maximal**, **pas de ligne de vue** : seule la distance à plat compte,
  donc les zombies **dans les maisons sous le dragon** brûlent aussi, à travers le toit. Surface du cône : environ
  42 cases² posé, 113 cases² au plafond. Un zombie en feu meurt en brûlant (règle du jeu ; durée ⏳).
  Leur feu ne se propage pas (`setFireSpreadProbability(0)`, Ride:479 ; garde serveur 6 s, Server:345-367, 627-633).
  Tests en jeu : 2 à 5 zombies par souffle (CHANGELOG 0.2.x, 0.3.2).
- Vrais incendies (option « Le souffle brûle », oui par défaut) : **4 feux du jeu** au plus par souffle (Ride:57,
  583 ; Server:37, 637) sur toits + étage sous le toit, arbres, murs, herbe (Ride:535-585), cône ±28° (Ride:553) ;
  ils se propagent comme tout incendie. Jamais à moins de 2,5 cases du cavalier (Ride:541-546).
- Petites flammes au sol (option, oui par défaut, **solo seulement**) : 1 à 3 par souffle (Fire:720), 6 au plus en
  même temps (Fire:75), 4 à 8 s (Fire:266) ; ce qui marche dedans prend feu.
- Bruit pour les zombies : **aucun**. Le mod ne crée jamais de bruit de jeu (aucun `addSound` / `addWorldSound`
  dans le code) ; ses sons sont joués par un émetteur, de l'audio seulement (Core:194-204 ; « n'attire pas » ⏳).

### 1.6 Passager (multijoueur)
- N'importe quel joueur, **sans le trait**, monte derrière quand le dragon est monté et posé, siège libre, 4,5 cases
  (Sim:195-204, Server:556-568). Il ne pilote pas, ne souffle pas (Server:598-602).
- Aucun effet sur le dragon : ni vitesse, ni durée de vol, ni montée.

### 1.7 Protection du cavalier
- **Dragons sauvages** : un joueur assis sur un dragon (cavalier ou passager) n'est jamais repéré ni attaqué
  (Sim:332, 343, 377, 443). Un dragonnier à pied non plus, avec l'option « épargnés » (oui par défaut, Sim:331).
- **Chute** : jamais de dégâts ; le temps de chute est remis à zéro à chaque image (Ride:101-108, 1002-1017) et sur
  le serveur à chaque tic (Server:229-244). Reconnexion en l'air : reposé au sol sans dégâts (Ride:977-999).
- **Zombies** : le mod ne fait rien pour eux. En vol (z ≥ 1,7, étage 1 ou plus), un zombie au sol ne peut très
  probablement pas l'atteindre ⏳. Posé, la selle est à z = 0,8, donc **même étage que les zombies** : le cavalier
  assis est sans doute attaquable ⏳. Attention : tous les tests en jeu ont été faits avec les triches **God Mode et
  Invisible** (README « Tests en jeu », CHANGELOG 0.1.0) : rien n'est prouvé sur les morsures.
- Mort du cavalier : le dragon repart (ou se pose avec le passager) (Ride:1045-1049, Server:170-185).
- Probable mais ⏳ : assis, le personnage récupère son endurance comme assis par terre ; il peut peut-être manger ou
  lire en vol (rien ne bloque les actions chronométrées après la montée, Ride:233).

### 1.8 Le dragon lui-même
- **Aucune santé** : on ne peut ni le blesser ni le tuer (README « Limites connues »). Ce n'est pas un objet du
  jeu : les zombies l'ignorent, les balles le traversent.
- **Aucun besoin** : ni faim, ni soif, ni fatigue, ni âge, ni stress, ni lien. Le champ `d.t` n'est qu'un chronomètre
  d'état.

### 1.9 Dragons sauvages
- Nombre 1 (0 à 5) ; un passage tous les 4 h de jeu × 0,6 à 1,4 = **9 à 21 min réelles** (Sim:120-121) ; premier
  passage 45 s à 7 min 30 (Sim:540).
- Trajet de 180 cases en ligne droite, passe à 18 cases au plus du joueur, à 11-15 m de haut (Sim:126-142, 65-67),
  6,5 cases/s (Sim:39).
- Repérage à 30 cases (Sim:43), **un seul tirage par passage**, 35 % (Sim:343-356) ; personne qui n'est pas dehors,
  dragonnier « épargné » ou joueur monté : pas de tirage.
- Piqué à 11 cases/s (Sim:40) ; renonce si la cible s'abrite (bâtiment, véhicule), monte sur un dragon, ou après
  15 s (Sim:377-392). Frappe à 1,8 case (Sim:44, 387).
- Coup (Sim:222-250) : griffes 55 % : 1 ou 2 parties (`ZombRand(1, 3)`), 14 dégâts chacune, coupure 45 % /
  égratignure 55 %, **sans infection**, renversement ; feu 45 % : 1 à 3 brûlures, 9 dégâts. × « Blessures des
  dragons ».
- Repos : 25 % par passage (Sim:45, 139), posé 0,5 à 1,5 h de jeu à plus de 10 cases (Sim:359-368) ; il attaque un
  non-dragonnier qui approche à 6 cases (Sim:46, 443-448).
- Comment les éviter : être dragonnier (immunité totale), être sur un dragon, ou entrer dans n'importe quel bâtiment
  ou véhicule. Ils n'allument jamais de vrais feux.

### 1.10 Options de partie (sandbox:6-51, page « Lignée du dragon »)

| Option | Défaut | Bornes | Effet |
|---|---|---|---|
| WildDragons | 1 | 0-5 | dragons sauvages (0 n'empêche pas l'appel) |
| PassHours | 4,0 | 0,25-72 | heures de jeu moyennes entre deux passages |
| AttackChance | 35 | 0-100 | % de piqué par passage |
| AttackDamage | 1,0 | 0-5 | multiplie les blessures des sauvages |
| RidersAreSafe | **oui** | — | les dragons n'attaquent jamais un dragonnier |
| FlightSpeed | 1,0 | 0,5-3 | multiplie la vitesse du dragon monté |
| BreathBurns | **oui** | — | 4 vrais feux par souffle |
| GroundFires | **oui** | — | petites flammes au sol (solo) |

Aucune option ne règle l'appel, la durée de vol, l'altitude, le souffle (recharge, portée, nombre de zombies) ni le
passager.

### 1.11 Ce qui est sauvegardé
- ModData global `"DragonBloodline"` (Core:86-91) : `dragons["d"..id]`, `nextId`, `groundFires` (Fire:199-203).
  Seule la copie du serveur est sauvegardée en multijoueur.
- Champs d'un dragon : `id, wild, state, x, y, z, ground, hx, hy, t, returnAt` (création, Core:104-105) ; trajet et
  attaque `ex, ey, cruise, rolled, rest, tgt, target, lastAttack` ; pose et appel `lx, ly, restUntil, called,
  caller, soft` ; sièges `r, rn, p, pn` (effacés au démarrage du serveur, Server:248-262) ; vol monté `motion, flap`.
- ModData du personnage : `DBL_hinted`, `DBL_mounted`, `DBL_passenger`.
- Pas sauvegardé : `RT` par dragon (vitesses, numéros, `breathMs`, Server:44-53), `PL` par joueur (Server:56-65), la
  file des feux, les copies `DBL.view` chez les joueurs.

### 1.12 Qui décide en multijoueur
- **Serveur** : vie des dragons non montés, choix et blessures des attaques (+ `sendDamage`), appel (trait, dehors,
  5 s), sièges (monter, descendre, passager), validation du vol (`ride` : bon cavalier, numéro, débit 80 ms, saut
  ≤ max(8, 15 cases/s), z entre -0,5 et 18, Server:505-553), validation du souffle (2,5 s, portée ≤ 16, ≤ 4 cibles,
  Server:598-658), vrais feux.
- **Jeu du cavalier** : la position, la vitesse et l'altitude du dragon monté (le serveur ne vérifie pas le plafond
  de 7 étages) et les zombies enflammés (chaque joueur pour ses zombies, aucun contrôle du serveur).

---

## 2. Tableau de synthèse

| Capacité | Valeur aujourd'hui | Fichier:ligne | Pourquoi trop fort | Levier (§ 4) |
|---|---|---|---|---|
| Prix | trait 4 points | Traits:19 | prix de « Courageux » pour un pouvoir qui change tout | L11 lien, L10 croissance |
| Appel | partout dehors, 10 s de recharge, ≈ 10 s d'arrivée | Client:18 ; Sim:261-299 | sortie de secours gratuite et inépuisable | L2 appel réel |
| Dragon de secours | créé si aucun n'existe | Sim:282-284 | jamais privé de dragon | L12 dragon unique |
| Monter n'importe lequel | tout dragon posé | Sim:185-192 | dragons sauvages et d'autrui = libres | L12 propriétaire |
| Vitesse | 7 / 12,6 cases/s (solo jusqu'à 37,8) | Ride:45-47, 720-722 | voyage sans route, carburant ni bruit | L1 endurance, L8 faim |
| Altitude | z ≤ 7,8, hors d'atteinte en 0,4 s | Ride:51, 697-705 | refuge instantané | L1, L3 décollage |
| Durée de vol | illimitée | Server:693 | refuge permanent, attente sans risque | L1 endurance |
| Montée auto | 5 étages/s au-dessus des toits | Ride:56, 706-716 | aucun obstacle, aucun pilotage risqué | L1 (coût en endurance) |
| Chute | jamais de dégâts | Ride:101-108 ; Server:229-244 | pas de risque en vol | L13 santé (blessé = atterrissage dur) |
| Souffle : recharge | 3 s, sans coût | Ride:52 ; Server:35 | 20 souffles/min | L4 charges, L8 faim |
| Souffle : zombies | tous ceux du cône, sans limite | Ride:466-485 | une horde entière par minute | L5 plafond |
| Souffle : à travers les toits | aucune ligne de vue | Ride:474-477 | vide les maisons d'en haut | L5 ligne de vue |
| Souffle : portée | 8,6 à 14,2 cases | Ride:53, 494 | tire de plus loin qu'un zombie ne voit le danger | L6 âge / lien |
| Vrais incendies | 4 par souffle | Ride:57 ; Server:37 | brûler une ville en quelques minutes | L6 (adulte), L4 |
| Bruit | aucun | (aucun `addSound`) | ni la horde ni le vol n'attirent | L7 bruit |
| Passager | gratuit, illimité | Sim:195-204 | immunité et taxi pour l'équipe | L9 charge |
| Sauvages vs dragonnier | jamais d'attaque | Sim:331, 343, 377 ; sandbox:27-30 | aucun danger pour celui qui a le pouvoir | L14 sauvages |
| Santé du dragon | aucune, immortel | README « Limites » | aucun risque de le perdre | L13 santé |
| Besoins | aucun | Core:104-105 | aucun travail, aucune routine | L8 faim, L1 |
| Progression | aucune, tout dès la 1re minute | — | pas d'objectif, pas d'attachement | L10, L11 |
| Autorité MP | vol et zombies décidés par le client | Server:531 ; Ride:469-474 | triche possible (altitude 18, zombies illimités) | § 5 |

---

## 3. Les abus, du plus grave au moins grave (esprit survie de Project Zomboid)

1. **Plus aucun risque de mort.** Le cœur du jeu est que la mort est définitive et vient des zombies. Ici, partout
   dehors, on siffle (10 s), le dragon arrive (≈ 10 s), on monte, et en moins d'une demi-seconde on est hors
   d'atteinte, sans limite de temps, sans chute possible, sans dragon sauvage qui attaque. Si le dragon est déjà
   posé à côté (il attend 7 min 30), la fuite est instantanée. On peut aussi attendre la fin de la nuit, d'une
   horde ou d'une faim de zombie en vol stationnaire.
2. **Le souffle est une arme de masse gratuite.** Toutes les 3 s, tous les zombies d'un cône de 8 à 14 cases
   brûlent, sans limite de nombre, même à l'intérieur des maisons, depuis un endroit où rien ne peut riposter.
   Combiné à l'abus 1 : **nettoyer une ville sans aucun risque**, en quelques minutes. Les 4 vrais feux par souffle
   permettent en plus de raser un quartier.
3. **Voyager et piller partout sans contrainte.** 12,6 cases/s en ligne droite au-dessus de tout, sans route
   bloquée, sans carburant, sans réparation, sans bruit, sans accident. On se pose sur le toit plat ou la cour d'un
   entrepôt, on pille, on rappelle le dragon, on repart. La voiture, le carburant et la planification des trajets
   n'ont plus de sens.
4. **Aucune contrepartie, aucune progression.** Tout est donné dès la première minute pour 4 points ; le dragon n'a
   ni faim, ni santé, ni âge ; il est remplaçable à l'infini (créé à la demande) ; on peut même prendre un dragon
   sauvage. Rien à gagner en jouant, rien à perdre.
5. **Les dragons sauvages ne menacent pas le dragonnier.** Le danger du mod (les sauvages) ne touche que ceux qui
   n'ont pas le pouvoir ; pour eux aussi il est léger : un tirage par passage, environ toutes les 15 min, annulé
   en entrant dans n'importe quel bâtiment, blessures sans infection.
6. **Silence total.** Ni le vol, ni le souffle, ni le sifflet n'attirent les zombies (aucun bruit de jeu). Un
   dragon de 8 m d'envergure qui crache du feu passe inaperçu de la horde.
7. **Le passager partage l'immunité** (multijoueur) : un seul dragonnier rend toute l'équipe intouchable et
   mobile, sans coût pour le dragon.
8. **Repos en vol** ⏳ : assis, le personnage récupère probablement son endurance, et peut peut-être manger ou lire
   en vol stationnaire.
9. **Autorité du client en multijoueur** : le serveur accepte une altitude jusqu'à 18 et ne compte pas les zombies
   enflammés ; un jeu modifié pourrait dépasser les règles. Peu grave pour l'équilibre entre amis, mais toute
   nouvelle caractéristique doit être décidée par le serveur.

---

## 4. Leviers d'équilibrage

Chaque levier s'appuie sur une future caractéristique du dragon. Le vocabulaire peut suivre les animaux du jeu B42 :
`IsoAnimal` a faim, soif, santé, âge et stade (bébé / adulte / vieux), stress et « acceptation » d'un joueur
(`getHunger`, `getThirst`, `getHealth`, `getAge`, `isBaby`, `getStress`, `getPlayerAcceptance`, `addAcceptance` ;
stubs Umbrella 42.22.0). Le dragon n'est pas un `IsoAnimal` : tout est à coder en Lua, mais les mêmes noms parlent
aux joueurs.

Règle commune : la valeur **vraie** vit dans le dragon du serveur (ModData), le serveur la change et la vérifie ; le
jeu du joueur n'en a qu'une copie pour l'affichage et pour un ressenti immédiat.

### L1 — Endurance de vol (contre abus 1, 3, 8) — difficulté moyenne
- Effet : le vol vide une jauge (plus vite en montée, en course, avec passager, au-dessus de 4 étages) ; à zéro, le
  dragon **descend tout seul** et doit se reposer au sol (par exemple 1 h de jeu pour remonter de 0 à 100 %). Exemple
  de départ : 2 à 3 min réelles de vol pour un adulte, moins pour un jeune.
- Où : `Ride.update` (Ride:649) pour le ressenti (limiter `up`, forcer `down` quand c'est vide) ; vérité sur le
  serveur dans `H.ride` (Server:505), qui sait depuis combien de temps le dragon est en l'air (z au-dessus de
  `ground + selle`) ; repos dans `step` (Server:679) pour les dragons posés.
- ModData : `d.stamina` (0-1), `d.airSince` (heure de jeu).
- Serveur : calcule l'endurance ; quand elle est vide, envoie un ordre « fatigue » au cavalier ; si le jeu du
  cavalier continue de monter (messages `ride` avec z qui ne baisse pas), il refuse les `ride` qui montent puis
  retire le siège (comme `riderLost`, Server:170) au bout d'un délai.

### L2 — Appel réel : le dragon vient de quelque part (contre abus 1, 4) — difficulté moyenne
- Effet : le dragon vit dans un **nid** (point de la carte) ; l'appel n'est entendu qu'à une distance qui dépend du
  lien (par exemple 300 cases au début, toute la carte au lien maximal) ; il vole vraiment depuis le nid (temps de
  trajet réel) ; recharge en heures de jeu (par exemple 1 h) ; refus s'il dort, s'il a trop faim ou s'il est blessé.
  Fin de la téléportation à 70 cases et du dragon créé à la demande.
- Où : `Sim.call` (Sim:261-299) et `H.call` (Server:413-436) ; `goAway` (Sim:115-123) : le dragon rentre au nid au
  lieu d'être effacé.
- ModData : `d.owner`, `d.homeX`, `d.homeY`, `d.lastCallAt`.
- Serveur : tout (distance, recharge, état du dragon).

### L3 — Décollage et atterrissage qui coûtent (contre abus 1) — difficulté faible à moyenne
- Effet : décoller prend 2 à 3 s au sol (élan) et coûte de l'endurance ; plus long avec un passager ou un dragon
  blessé ; se poser au milieu de zombies devient dangereux (voir L13).
- Où : `Ride.update`, bloc `liftingOff` (Ride:696-699, constantes `TAKEOFF_ALT`, `CLIMB_RATE`).
- ModData : rien (ou `d.stamina`).
- Serveur : vérifie que la montée initiale n'est pas plus rapide que permis (z des `ride` successifs).

### L4 — Souffle à charges (contre abus 2) — difficulté faible
- Effet : par exemple 3 charges, une charge revient toutes les 10 min de jeu (plus vite avec le lien) ; chaque
  souffle coûte aussi un peu de faim. Plus de 20 souffles par minute.
- Où : `Ride.breathe` (Ride:487) pour l'affichage et le refus immédiat ; vérité dans `H.breath` (Server:598) qui
  refuse si 0 charge et renvoie le nombre restant.
- ModData : `d.breath` (charges), `d.breathAt` (heure de la dernière recharge).
- Serveur : décide ; idéalement le jeu du cavalier n'enflamme ses zombies qu'après l'accord du serveur (aujourd'hui
  il le fait avant d'envoyer, Ride:500, 509).

### L5 — Souffle qui ne touche pas tout (contre abus 2) — difficulté faible
- Effet : un nombre maximal de zombies enflammés par souffle (par exemple 3 + niveau de lien) ; pas à travers un
  toit (le zombie doit être dehors, ou sous aucune case occupée entre lui et le dragon) ; une chance par zombie
  plutôt que 100 %.
- Où : `Ride.igniteCone` (Ride:466-485), avec `DBL.occupiedTop` (Core:168) pour la ligne de vue.
- ModData : rien (règle) ; le maximal peut dépendre de `d.bond`.
- Serveur : il ne voit pas les zombies des joueurs ; il envoie le maximal permis dans `breathFx`
  (Server:623-624) pour que chaque joueur respecte le même budget.

### L6 — Puissance selon l'âge et le lien (contre abus 2, 3) — difficulté faible
- Effet : portée 4 cases pour un jeune, 8 adulte, bonus d'altitude seulement à lien élevé ; vrais incendies
  (`BreathBurns`) seulement pour un adulte ; altitude maximale 3 → 5 → 7 étages ; vitesse 5 → 7 cases/s.
- Où : Ride:494 (portée), Ride:57 et Server:37 (`BURN_MAX`), Ride:705 (`MAX_ALT`), Ride:720 (vitesse) ; côté
  serveur `BREATH_REACH_MAX` (Server:36), saut permis (Server:525) et **plafond d'altitude** à ajouter dans
  `H.ride` (Server:531).
- ModData : `d.stage` ou `d.bornAt`, `d.bond`.
- Serveur : envoie les plafonds au cavalier, refuse ce qui dépasse.

### L7 — Le bruit attire les zombies (contre abus 1, 2, 6) — difficulté moyenne ⏳
- Effet : battements d'ailes près du sol, rugissement, souffle et sifflet créent un bruit de jeu (rayon 20 à 60
  cases) : la horde converge vers l'endroit où le dragon se pose, et le souffle attire autant qu'il tue.
- Où : à l'impact du souffle (`H.breath`, Server:598, ou `Ride.breathe`), à l'appel (`H.call`), au décollage et à
  l'atterrissage (`Sim.setState` vers `landed` / `takeoff`, et `Ride.update` quand `motion` change).
- ModData : rien (option de partie pour le rayon).
- Serveur : ⏳ à rechercher : qui doit créer le bruit en multijoueur (zombies gérés par les joueurs, bruit du
  serveur relayé ?) ; une recherche comme `docs/recherche/07_mp_effets.md` est nécessaire.

### L8 — Faim : le nourrir de viande (contre abus 3, 4) — difficulté moyenne
- Effet : la faim monte avec le temps de jeu, le vol et le souffle ; on nourrit le dragon posé avec de la viande
  crue (menu « Nourrir le dragon ») ; affamé, il vole moins longtemps, ne souffle plus, puis refuse l'appel, et à la
  fin s'en va chasser (ou perd du lien). Un vrai travail de survie en plus : chasser, garder de la viande.
- Où : nouvelle fonction de besoins appelée une fois par minute de jeu dans `step` (Server:688, à côté de
  `Sim.census`) ; nouvelle commande `feed` dans `H` (Server:393) ; menu dans `onFillWorldMenu` (Client:104).
- ModData : `d.hunger` (0-1), `d.needsAt` (dernière mise à jour, pour rattraper le temps passé hors ligne ou en
  sommeil).
- Serveur : décide la faim, vérifie que l'objet est dans l'inventaire du joueur et le retire ⏳ (règles
  d'inventaire en multijoueur à vérifier).

### L9 — Le passager pèse (contre abus 7) — difficulté faible
- Effet : avec un passager, vitesse × 0,75, endurance × 1,5 plus vite, altitude maximale plus basse ; passager
  permis seulement à un certain lien.
- Où : `Ride.update` (Ride:720, lit `d.p`) ; `Sim.canBoard` (Sim:195) pour le lien.
- ModData : rien (`d.p` existe déjà).
- Serveur : `canBoard` et les règles d'endurance.

### L10 — Croissance : un jeune dragon ne porte pas (contre abus 4) — difficulté moyenne (forte pour l'image)
- Effet : le dragon de la lignée naît ou éclot (œuf trouvé, ou don du trait) ; jeune, il suit le joueur et
  souffle peu ; il porte au bout de N jours de jeu (par exemple 7) ; adulte au bout de 30 ; comme le stade des
  animaux du jeu.
- Où : `Sim.canMount` (Sim:185) refuse un jeune ; taille du modèle dans le dessin (`DBL_Render.lua`,
  `Render.geometry`) — le modèle 3D a une seule taille aujourd'hui, une échelle par stade est à ajouter.
- ModData : `d.bornAt` (heures de jeu), `d.stage`.
- Serveur : calcule le stade.

### L11 — Lien (confiance) : la progression (contre abus 4, 1) — difficulté moyenne
- Effet : des points de lien gagnés en nourrissant, en volant, en soignant, en brûlant des zombies ; perdus si on le
  laisse affamé ou blessé. Paliers : appel de plus loin, altitude, charges de souffle, vrais incendies, passager,
  vitesse. C'est la « progression à gagner en jouant ».
- Où : un point unique `DBL.Stats.gain(d, quoi)` appelé par le serveur aux bons endroits (`H.ride`, `H.breath`,
  `H.feed`, `step`) ; les paliers lus dans `Sim.call`, `Sim.canMount`, `Ride.update`, `Ride.breathe`.
- ModData : `d.bond` (nombre), `d.owner`.
- Serveur : seul à donner des points (sinon un joueur se les donnerait).

### L12 — Un seul dragon, à soi, qui persiste (fondation de L2, L8, L10, L11, L13) — difficulté moyenne
- Effet : chaque dragonnier a **son** dragon (nom, couleur peut-être), qui reste dans la sauvegarde ; on ne peut pas
  appeler ni monter un dragon sauvage ou celui d'un autre (sauf au passager) ; le perdre coûte cher.
- Où : `DBL.newDragon` (Core:100) avec propriétaire ; `goAway` (Sim:115-118) ne l'efface plus ; `Sim.call` ne
  prend que le sien ; `Sim.canMount` vérifie le propriétaire ; `Sim.census` (Sim:531) ignore les dragons de joueurs.
- ModData : `d.owner` (nom de compte en multijoueur, `DBL.userName`, Net:36 ; « sp » en solo), `d.name`. Garder dans
  le ModData global du serveur, pas dans celui du personnage (que le jeu du joueur pourrait modifier). Décider ce qui
  se passe à la mort du personnage (le dragon redevient sauvage ? l'héritier le garde ?).
- Serveur : tout.

### L13 — Santé : le dragon peut être blessé (contre abus 1, 2, 4) — difficulté moyenne (forte pour les armes)
- Effet : posé ou à moins d'un étage du sol, les zombies collés à lui le blessent ; ses propres incendies aussi ;
  blessé, il vole moins vite et moins longtemps ; soin par le repos et la nourriture, ou par un objet (bandage,
  désinfectant) ; à 0, il s'enfuit au nid ou meurt (option).
- Où : dans `step` (Server:679), compter les zombies à moins de 1,5 case d'un dragon posé (`getCell():getZombieList()`
  existe déjà côté serveur, Server:355) ; cases en feu sous lui ; dégâts par armes : à rechercher (le dragon n'est
  pas un objet, il faudrait un test de tir maison).
- ModData : `d.health` (0-100), `d.wounds` (facultatif).
- Serveur : tout ; envoie la santé au propriétaire.

### L14 — Dragons sauvages qui défient le dragonnier (contre abus 5) — difficulté faible à moyenne
- Effet : « épargnés » non par défaut, ou seulement avec un lien élevé ; un dragon sauvage peut attaquer un dragon
  monté en vol (blessure du dragon, L13) ; territoires autour de nids sauvages.
- Où : `Sim.update`, variables `safe` et `mounted` (Sim:331-332, tests Sim:343, 377, 443) ; option `RidersAreSafe`
  (sandbox:27).
- ModData : rien (ou `d.homeX/homeY` pour les sauvages).
- Serveur : déjà lui qui simule les sauvages.

### Options de partie à prévoir
Un réglage « préréglage » : **Légende** (comportement actuel), **Équilibré**, **Survie** ; puis des options fines :
durée de vol, vitesse de la faim, charges et recharge du souffle, zombies par souffle, vitesse du lien, durée de la
croissance, bruit, mort définitive du dragon. Une partie déjà commencée garde la valeur par défaut des options
nouvelles (le jeu ignore les options inconnues, sandbox:39-40) : les dragons existants doivent recevoir des valeurs
par défaut au chargement (`nil` → défaut).

---

## 5. Architecture : où ajouter des caractéristiques sans casser le multijoueur

1. **Stockage** : `DBL.store()` (Core:86) = ModData global `"DragonBloodline"` : `dragons["d"..id]`, `nextId`,
   `groundFires`. Création `DBL.newDragon` (Core:100), retrait `DBL.removeDragon` / `Sim.removeDragon` (Sim:109).
   En multijoueur, seule la copie du **serveur** est sauvegardée (multijoueur.md § 1).
2. **Vie des dragons non montés** : `Server.onTick` → `step` (Server:679-735). Une fois par minute de jeu
   `Sim.census` (Server:688) ; pour chaque dragon non monté, `Sim.focus` choisit le joueur regardé, puis
   `Sim.update` (Sim:326) fait avancer la machine à états (away, pass, dive, climb, called, landing, landed, takeoff).
   En solo, c'est `World.onTick` (World:197) qui appelle `Server.onTick` au début de chaque image.
3. **Dragon monté** : jamais simulé par le serveur (Server:693). Il est piloté par `Ride.update` (Ride:649) sur la
   machine du cavalier, envoyé par `Ride.sendRide` (Ride:619, 10 fois/s en vol) ; le serveur le reçoit dans `H.ride`
   (Server:505), vérifie, range dans le dragon et relaie `rs` aux autres.
4. **Synchronisation** : `Server.encode` (Server:109) liste les champs envoyés (`i, s, x, y, z, a, b, u, w, v, m, f,
   g, wd, r, p, n`) dans `st` (4 fois/s, joueurs à moins de 200 cases, et tout de suite quand `rt(d).dirty`) et
   `snap` (après `hello`). Chez le joueur, `applyState` (NetClient:78) remplit la copie `DBL.view["d"..id]` avec les
   **mêmes noms** ; `DBL.viewDragons()` (Net:144) donne les vrais dragons en solo, les copies en multijoueur.
5. **Demandes** : `DBL.toServer(cmd, args)` (Net:97) → `Server.handle` (Server:661) → `H[cmd]` (`hello, call, mount,
   dismount, ride, board, leave, abort, breath`). Réponses : `res`, `seat`, `ev`, `struck`, `breathFx`
   (NetClient:213-345). En solo, ce sont des appels directs sur la même machine (Net:102-107, 120-121).
6. **État non sauvegardé du serveur** : `RT[d]` (Server:44) et `PL[joueur]` (Server:56) : bon endroit pour des
   chronomètres de courte durée.

Pour ajouter des caractéristiques et une progression :
- **Données** : nouveaux champs dans `DBL.newDragon` (Core:104) avec une fonction « valeurs par défaut » appelée au
  chargement pour les vieux dragons (`nil` → défaut). Un module partagé `DBL_Stats.lua` (dans `shared/`, comme
  `DBL_Sim.lua`) pour les règles : besoins, paliers du lien, plafonds.
- **Calcul** : une fois par minute de jeu dans `step` (à côté de `census`), là où vivent les vrais dragons
  (serveur, ou solo) ; usure du vol dans `H.ride` ; souffle dans `H.breath` ; nouvelles commandes `feed`, `heal`,
  `name` dans `H`.
- **Envoi** : soit des clés courtes dans `Server.encode` (attention, envoyé 4 fois/s à tous les joueurs proches),
  soit mieux un message `stats` envoyé au **propriétaire seulement** à chaque changement, avec un numéro croissant.
  **Piège** : `applyState` n'écrit rien dans la copie du dragon que ce joueur monte (`if not isMine(rp)`,
  NetClient:94) : les caractéristiques doivent être écrites en dehors de ce bloc.
- **Vérifications** : toujours dans les fonctions partagées utilisées des deux côtés (`Sim.canMount`, `Sim.canBoard`,
  `Sim.call`), et toujours refaites dans `H.*` sur le serveur ; jamais seulement dans `Ride` ou `Client`.
- **Règles de `docs/multijoueur.md` à respecter** : tout fichier de `server/` commence par
  `if isClient() then return end` ; le serveur ne joue ni son ni texte (il envoie des événements) ; une table vide
  arrive `nil`, seuls nombres, chaînes, booléens et tables passent (pas d'`IsoPlayer`, on envoie `getOnlineID`) ; les
  messages arrivent dans le désordre (numéros `q`, `n`) ; tout ce qui vient d'un joueur passe par `Net.num` / `Net.id`
  ; un zombie n'est enflammé que par le joueur qui le gère (`isRemoteZombie`) ; les vrais feux et les blessures des
  joueurs seulement sur le serveur (+ `sendDamage`) ; jamais `sendPlayerExtraInfo`, `setGodMod`, `teleportTo` ; le
  solo reste identique (appels directs) ; les deux bancs (`tests/sim_dbl.lua`, `tests/sim_mp.lua`) restent verts, avec
  de nouveaux scénarios (faim qui monte hors ligne, endurance vide en vol, souffle refusé sans charge, message
  `feed` forgé).
