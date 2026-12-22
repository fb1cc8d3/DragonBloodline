# Banc d'essai multijoueur (`tests/sim_mp.lua`)

Ce banc fait tourner le mod hors du jeu, dans **quatre environnements Lua séparés** : un serveur et trois clients
(A dragonnier, B sans le trait, C témoin). Un **faux réseau** les relie et suit les règles que le jeu 42.22 applique
(recherches `docs/recherche/05_mp_reseau.md` = R1, `06_mp_vol_anticheat.md` = R2, `07_mp_effets.md` = R3). Il déroule
les scénarios du plan (`docs/multijoueur.md`, § 8). Le banc solo `tests/sim_dbl.lua` reste à part.

Le banc a été écrit **d'après le plan et les recherches, pas d'après le code multijoueur du mod**. Il ne lit le mod
qu'à travers ce que le jeu verrait : appels à l'API, messages réseau, ModData du serveur.

## Lancer

```sh
lua tests/sim_mp.lua mod/Contents/mods/DragonBloodline/42/media/lua      # les scénarios sur le mod
lua tests/sim_mp.lua --selftest                                          # autotest du banc (≈ 10 s)
```

Options : `--keep-going` (continuer après un échec ; les scénarios qui en dépendent sont sautés), `--only e,f`
(ces scénarios et ceux dont ils dépendent), `--seed N` (défaut 1), `--latency MS` (défaut 40), `--jitter MS`
(défaut 40, ajouté au hasard), `--no-shuffle`, `--real` (données 3D/2D générées du mod au lieu de `tests/fixtures/`),
`--verbose` (journal de chaque processus). Lua 5.5 (`/opt/homebrew/bin/lua`).

Chaque scénario affiche son titre, quelques lignes `|`, puis `-> (x) OK …` ; `OK` à la fin si tout passe. En cas
d'échec : `ÉCHEC (x) : …` avec le contexte (joueurs vus par chaque processus, dragons dessinés, dragons du serveur,
dernières commandes, fin des journaux). Code de retour 0 ou 1.

Avec le code **solo** d'avant la 0.3, le banc échouait dès le début, comme prévu : « le client A n'a jamais envoyé
« hello » au serveur … il n'y a aucun fichier dans server/ ». Avec `--keep-going` : (a) chaque client avait ses propres
dragons, (b) les blessures posées par le client B étaient effacées par le serveur, (c) B ne voyait pas le dragon posé
près de A.

## Fichiers

| Fichier | Rôle |
|---|---|
| `tests/sim_mp.lua` | point d'entrée, options, autotest en 3 parties |
| `mp/strict.lua` | classes simulées « strictes » : une méthode absente plante avec son nom |
| `mp/util.lua` | hasard reproductible, copie réseau des tables, liste des fichiers, contrôle de syntaxe Kahlua |
| `mp/net.lua` | faux réseau : boîtes de réception, latence, mélange, commandes Lua, limite de 300/s, journal |
| `mp/world.lua` | carte commune et copie par processus : IsoCell, cases, objets, feux, zombies |
| `mp/pz_stubs.lua` | API du jeu pour un processus : globales, IsoPlayer, BodyDamage, sons, dessin |
| `mp/process.lua` | un processus : environnement Lua, chargement des fichiers, événements, tic, réplication |
| `mp/harness.lua` | horloge, connexion et déconnexion, touches, marche, pilote, sondes, contexte d'échec |
| `mp/scenarios.lua` | les scénarios du plan et leurs tolérances (table `TOL` en tête) |
| `mp/selftest.lua` + `mp/selftest_mod/` | autotest du faux réseau avec un petit mod (shared/server/client) |
| `mp/reference_mod/` | **mod de référence** : un Dragon Bloodline multijoueur minimal, écrit d'après le plan, qui passe tous les scénarios |
| `mp/mutations.lua` | 23 mutations du mod de référence : chacune doit faire échouer son scénario |

## Ce que le faux réseau modélise

**Processus et chargement** (R1 §1)
- Une table de globales par processus (`load(chunk, nom, "t", env)`), son ModData, sa carte, ses joueurs, son horloge
  (`getTimestampMs` décalée de quelques secondes selon la machine : R1 §5.4), son hasard (`ZombRand`).
- Serveur : `shared/` puis `server/` (`client/` seulement listé), puis `OnGameBoot`, `OnInitGlobalModData(true)`,
  `OnServerStarted`, `OnGameTimeLoaded`. Client : `shared/`, `client/`, `OnGameBoot`, `server/` (les fichiers doivent
  sortir tout de suite), `OnInitGlobalModData(false)`, `OnGameStart`, `OnCreatePlayer(0, joueur)` (R1 §1.1, §1.4).
  Une commande envoyée pendant `OnCreatePlayer` est perdue, comme dans le vrai jeu (essai multijoueur local du
  2026-12-05 : le « hello » de la 0.7.1, perdu 5 fois sur 5). Elle est notée dans le journal du réseau
  (`Net.LOST_AT_CREATE`). Vient ensuite l'écran « Cliquez pour commencer » : 0,5 s (`clickWait`, `H.new`) pendant
  lesquelles les messages du serveur arrivent mais `OnTick` ne tourne pas chez ce client.
  Dans chaque dossier, fichiers pris dans l'ordre alphabétique ; un nouveau fichier du mod est pris tout seul.
  `require` d'un module de `client/` sur le serveur : avertissement (et échec du scénario 0).
- `isClient`, `isServer`, `isCoopHost` (A est l'hôte « Héberger », le serveur reste un autre processus : R1 §1.2-1.3).
- Serveur à 10 Hz, clients à ~30 Hz ; serveur sans joueur en pause (pas d'`OnTick`, R1 §1.4). Sur le serveur,
  `getSpecificPlayer(0)` = nil ; touches, rendu, `HaloTextHelper` plantent avec un message (R1 §8.12).
- Environnement comme Kahlua : ni `next` ni `math.random` (comme `sim_dbl.lua`), `math.atan2`, `tostring(5.0) = "5"`.
  Chaque fichier du mod passe un contrôle de syntaxe Lua 5.1 (`//`, `&`, `|`, `~`, `<<`, `goto`… refusés).

**Commandes** (R1 §2)
- `sendClientCommand(joueur, module, cmd, args)` → `OnClientCommand(module, cmd, joueur du serveur, args)` au
  **tic serveur suivant** l'arrivée ; joueur non local → rien ; forme à 3 arguments sur le serveur → erreur ; forme
  à 4 arguments sur le serveur → `OnClientCommand` tout de suite. `sendServerCommand(joueur, …)` ou `(module, cmd,
  args)` à tous, l'expéditeur compris ; sans effet sur un client.
- `args` copiés à chaque destinataire : table vide → nil, clés chaînes ou nombres, valeurs chaînes, nombres,
  booléens, tables ; fonctions et objets du jeu retirés ; table cyclique → erreur. Aucune table partagée.
- Latence + gigue au hasard (graine fixe), paquets d'un même tic **mélangés** (fiable non ordonné, R1 §2.3) ;
  au plus 300 commandes par seconde et par client, le reste jeté sans erreur.
- `ModData` par processus ; `transmit` / `request` déclenchent `OnReceiveGlobalModData` sans rien ranger (R1 §3).

**Joueurs** (R1 §4, R2 §1-7)
- Chaque processus a sa copie de chaque joueur (`getOnlinePlayers`, `getPlayerByOnlineID`, `getUsername`).
- Le client envoie la position de son joueur toutes les 200 ms, **z arrondi à l'étage**, jamais en véhicule
  (R2 §1). Le serveur repose sa copie sur ce paquet à chaque tic (z entier) et la relaie aux joueurs à moins de 64
  cases. Contrôle de vitesse de l'anti-triche (20 cases/s sur au moins 1 s, R2 §4.2).
- Chez les autres clients (R2 §2) : téléportation (arrondie) si l'écart dépasse 7 cases ou en montée, **sauf joueur
  assis** (qui ne suit plus sa cible) ; **retrait du monde** si la case (x, y, étage) n'existe pas chez ce client,
  retour au premier paquet sur une case existante (l'état assis revient au paquet d'état suivant) ; chute chez
  l'observateur s'il est sur une case sans sol, sans dégâts.
- Cases en hauteur : seulement dans les morceaux de 8 × 8 cases qui ont un bâtiment à ce niveau (cases d'air sans sol
  à côté du bâtiment) ou créées par le processus (`createNewGridSquare`, nil hors des morceaux chargés : 64 cases
  autour du joueur local, autour des joueurs en ligne pour le serveur). Deux bâtiments de 2 étages : le premier
  (120..125 × 100..105) a un toit en pente (un objet, pas un sol) ; le second (0.10.15, 400..409 × 400..409, loin des
  autres scénarios) a un toit plat : une case dehors, avec un sol, sans pièce (scénario pt).
- Zombies (0.10.15) : tué par le jeu qui le contrôle, un zombie meurt partout tout de suite, sauf si `H.deathLagMs` est
  donné : le serveur l'apprend alors ce temps-là plus tard (vu en jeu 42.23 : 3 à 7 s ; scénario s).
- Lac (0.10.16, `w.lakes`, 600..659 × 600..659, `W:isLake`) : cases du sol marquées `water`, jamais libres
  (`isFree` faux), comme dans le jeu 42.23 (scénario eau : dragon posé sur la rive avec son passager, personnage posé
  sur l'eau mené à la rive par bonds, joueurs revenus en l'air ou à l'étage 0 au-dessus du lac, témoin qui ne vient pas
  d'un dragon et n'est pas déplacé). Le banc ne bloque pas un joueur sur l'eau : le scénario regarde où il finit.
- Joueur local : chute vers le premier sol, sans dégâts sur le client (R2 §2). Copie du serveur : si elle est sur une
  case sans sol, la vitesse de chute **s'accumule** tant que le mod ne la remet pas à zéro, puis dégâts de chute
  sur le serveur (R2 §3).
- État assis synchronisé à l'entrée et à la sortie seulement (0.10.22 : plus chaque seconde, sauf avec
  `H.sitSyncAtRest` ; le jeu 42.23 ne le renvoie pas, une copie remise à zéro reste debout, au mod de la rasseoir).
  Une copie « bouge » (isMoving, état `movement`) quand sa position du réseau avance de plus de 0,05 case d'un paquet
  au suivant, sans compter la hauteur ; un `setMoving(false)` de Lua n'y change rien. `EventSitOnGround` sur une
  copie est lu à sa mise à jour suivante, après isMoving : en vol, elle ne se rassoit pas (mesuré en jeu le
  2026-12-22) ; il est perdu si la copie est retirée du monde. Une copie tenue loin de sa position du réseau (plus de
  0,5 case : sur la selle, son joueur descendu à côté) bouge aussi (vu en jeu : 1,5 s en `movement` à 1,3 case).
  `forceGetUp` relève une copie assise, et le jeu le remet à faux en entrant dans `getup`. Variables d'animation **pas** synchronisées, sauf les clés de `addVariableToSyncList` (renvoyées aussi en chaînes avec les positions),
  `clearVariable` jamais (R2 §6). Assis + touche de déplacement → relevé, sauf `setBlockMovement(true)`.
- `setNoClip(v, true)` local ; non forcé → refusé ; le banc peut faire couper le noclip par le serveur (R2 §5).
  `setGodMod(true)`, `teleportTo`, `sendPlayerExtraInfo` sont notés comme appels interdits (échec au bilan).

**Effets** (R3)
- `IsoFireManager.StartFire` à 4 ou 5 arguments : rien sur un client (avertissement à 5) ; sur le serveur, vrai feu
  si `IsoFire.CanAddFire`, envoyé aux clients qui ont la case (life ≤ 3000) (R3 §1.1, §1.4, option `NoFire`).
- `AddTileObject` sur un client : l'objet n'existe que chez lui (compté ; un `IsoFire` posé ainsi en MP fait
  échouer le scénario f) ; `transmitCompleteItemToClients` et `transmitRemoveItemFromSquare` sur le serveur sont
  relayés (R3 §5.1).
- Zombies : chacun a un client propriétaire, qui envoie son état (en feu ou non) toutes les 200 ms ; chez les
  autres, `isRemoteZombie()` est vrai et un `SetOnFire` est **annulé** au paquet suivant du propriétaire (R3 §2).
- Blessures : le serveur renvoie la santé toutes les 500 ms et **tout le BodyDamage toutes les 2 s** au client du
  joueur, ce qui efface ce que le client a posé lui-même ; `sendDamage`, `syncBodyPart` (serveur) l'envoient tout de
  suite (R3 §3.1-3.2). Le renversement (`setBumpType`) ne compte que sur le joueur **local** de la victime (R3 §3.3).
- Sons : `emitter:playSound` sur un client est joué chez lui **et relayé** aux clients à moins de 70 cases ; sur le
  serveur il ne fait rien ; `playSoundImpl(nom, false, nil)` et `playClip` sont locaux (R3 §4). Chaque client garde
  le journal de ses sons, pour repérer les doubles.

**Compétence du mod et XP** (0.4, recherche 09 § A)
- `Perks.FromString("DBL_DragonHandling")` (sinon `Perks.MAX`), paliers de `media/perks.txt` × 1,5 ; `getPerkLevel`,
  `getXp():getXP / getPerkBoost / AddXP` (joueur local seulement) ; bonus de départ (`spec.boost`, 2 pour un
  dragonnier, 0 sinon) : × 0,25 / 1 / 1,33 / 1,66 ; `spec.level` = niveau de départ.
- `addXp` / `addXpNoMultiplier` : serveur → XP posée sur sa copie (journal `H.xpLog`) ; client → rien (compté).
  Le serveur renvoie l'XP au joueur une fois par seconde (PlayerXpPacket), par une file à latence fixe qui ne tire
  pas sur le hasard du réseau (l'ordre des autres paquets reste celui d'avant la 0.4).
- `getTextManager():DrawStringCentre` et `UIFont` chez les clients (texte du dragon monté).

**Dessin** (clients) : renderer à 10 ou 21 arguments et mode additif (repris de `sim_dbl.lua`), `Render3DItem`,
`instanceItem`, `getTexture`, `isoToScreenX/Y` (zoom arrière fixe : 24 pixels par case, environ 50 cases visibles).

## Comment le banc observe (sans lire le code du mod)

- **Dragons** : d'après les appels à `Render3DItem` de chaque client à chaque image (origine, angle, nom de l'image)
  et les points de `DragonBloodline.MODEL` (même calcul que `sim_dbl.lua`) : position de la selle et de la gueule de
  l'image dessinée, animation (`idle` = posé). Le dessin en 3D (option du jeu cochée) est donc requis.
- **Joueurs, blessures, feux, zombies, sons, textes** : d'après les objets simulés.
- **Messages** : par leur nom dans le tableau du plan (§ 4) : `hello`, `snap`, `call`, `seat` (champs `i`, `r`, `p`),
  `board`, `ride`, `breath`, `dismount`, `mount`. Seuls les messages forgés du scénario i en dépendent vraiment.
- **Serveur** : ses dragons sont lus dans son ModData `DragonBloodline.dragons` (`id`, `state`, `x`, `y`, `z`) ; si
  ce n'est pas lisible, les comparaisons avec le serveur sont sautées (avec un message).

## Scénarios (plan § 8)

| | Vérifie |
|---|---|
| 0 | syntaxe Kahlua, pas de module client demandé par le serveur, aucune commande envoyée pendant `OnCreatePlayer` (0.7.2), `hello` envoyé par chaque client, `snap` en réponse |
| a | un dragon sauvage en vol est dessiné par A, B et C à 1,5 case près (images à moins de 40 ms, dragon à moins de 25 cases), et à 2,5 cases près de sa position sur le serveur |
| b | A et C en voiture (le dragon vise le joueur en ligne le plus proche hors véhicule, plan § 5) : B attaqué ; blessures présentes sur le serveur et encore chez B 2,5 s après ; griffes → renversement par le client de B ; feu → flammes chez B ; aucun son en double chez B et C |
| c | A appelle (touche d'action) : dragon posé près de A, dessiné au même endroit par B et C ; A monte : assis, `DBL_Riding`, noclip, bloqué, sur la selle de son image ; `seat` (r = A) reçu par tous ; C pose `DBL_Riding` sur sa copie de A |
| d | B monte derrière A (touche d'action) : 0,3 à 1 case derrière la selle, même hauteur ; `seat` (p = B) reçu par tous ; refus pour C trop loin, puis pour C près mais siège pris |
| e | vol (montée, plein champ, vol stationnaire bas à côté du bâtiment, retour) : A sur sa selle, B sur son siège chez eux ; **chez C**, A et B visibles ≥ 97 % des images (disparition ≤ 0,35 s), à moins de 0,3 étage de la selle dessinée, avec `DBL_Riding` ; copies de A et B remises à zéro chez C en plein vol : pose de cavalier (`DBL_RideCopy`) en 0,5 s au plus, et sur ≥ 97 % des images (0.10.22) ; noclip coupé par le serveur remis en 0,2 s ; C ne peut pas monter sur un dragon en vol ; **pas de chute ni de dégâts de chute sur le serveur** ; pas d'anti-triche de vitesse |
| f | souffle de A au-dessus de zombies (3 de C, 2 de A, 1 de B, 1 derrière) et de deux arbres : 1 à 4 vrais feux, **seulement sur le serveur** ; aucun feu au sol créé sur un client ; flammes dessinées chez B et C ; chaque zombie du cône en feu chez son propriétaire, chez le serveur et chez tous, encore 3 s après ; pas celui de derrière ; pas de son en double |
| i (en vol) | B envoie `ride` pour le dragon de A (position plausible) et `dismount` : ignorés ; A envoie un `breath` à 20 cibles (au plus 4 feux), un à 100 cases du dragon (aucun feu), B un `breath` (aucun) ; messages mal formés sans erreur du serveur |
| g | A se pose (dragon en `idle`) et descend 0,5 s après : A et B au sol, sans chute (> 0,5 étage) ni blessure, sans noclip ; `DBL_Riding` retiré partout (aussi sur les copies de C) ; avant la descente, copies remises à zéro chez C rassises en 2 s au plus ; après, ni assises ni en pose de cavalier (0.10.22) |
| i (au sol) | `mount` de C sans le trait, touche d'action de C, `board` de B sur un dragon sans cavalier : refusés |
| h | A remonte, B derrière, décollage à z ≈ 5 ; A se déconnecte : B descend avec le dragon (pas plus de 0,5 étage par image) et est libéré au sol en moins de 30 s, sans chute ni blessure ; C ne voit plus A |

Scénarios de la 0.4 (`docs/plan_0.4.md`, option « Progression » activée ; sautés pour le mod de référence) : un
nouveau dragonnier D (et E pour le propriétaire) se connecte après (h).

| | Vérifie |
|---|---|
| j | dragon créé au nid au bonjour, `dst` à D seulement ; niveau 0 : plafond de 2 étages chez D et sur le serveur (`ride` forgé à z 6,5 ramené), saut forgé limité à la vitesse du palier, souffle refusé (jeu et serveur), passager refusé ; niveau 4 : passager ; niveau 5 : vrai incendie |
| k | XP donnée par le serveur seulement (vol, atterrissage doux une fois, appel au plus une fois par heure de jeu), arrivée chez D par la synchro |
| l | endurance : avertissement à 25 %, épuisé → posé tout seul même en tenant « monter », montée et décollage refusés (jeu et serveur), reposé à 30 % |
| m | 6 zombies sur 8 (les plus proches, enflammés chez leur propriétaire), 3 charges puis refus (jeu et serveur), recharge en 20 minutes de jeu, délai du palier |
| n | E (autre dragonnier) ne monte pas le dragon de D, dragon sauvage refusé, « Renommer » par D seulement, 30 caractères |
| o | le dragon repart, reste au nid (position gardée), revient à l'appel avec son nom ; celui de A (déconnecté) aussi au nid |
| rc | (0.10.22) chez l'observateur O, copie de R remise à zéro puis rassise ; R descend, les commandes du serveur vers O retenues 1,5 s, la position de R à la selle : la copie, rassise avant « seat », est relevée par O (ni assise ni en pose, sur R, `forceGetUp` faux) ; à la montée suivante, assise par l'état du jeu sans que O la rassoie |

Bilan : appels interdits, anti-triche de vitesse, commandes jetées ; chaque arrivée d'un joueur (reconnexions
comprises, au moins 1,5 s connecté après « Cliquez pour commencer ») doit avoir un `hello` reçu par le serveur et un
`snap` en retour (0.7.2) ; résumé des commandes (nombre et taille moyenne).
Les tolérances sont dans la table `TOL` en tête de `mp/scenarios.lua`. Elles valent pour une latence normale : le mod
de référence passe sur 30 graines et jusqu'à 200 ms + 150 ms de gigue ; à 300 + 300 ms, (a) dépasse l'écart de 2,5
cases avec le serveur.

## Autotest (`--selftest`)

1. **Faux réseau** (96 vérifications) avec `mp/selftest_mod/` : chargement des dossiers, commande perdue pendant
   `OnCreatePlayer`, pas d'`OnTick` avant le clic (0,5 s), livraison au tic suivant,
   copie des tables, diffusion, ordre non garanti, limite de 300/s, feux, objets locaux, blessures effacées puis
   envoyées par le serveur, zombies, sons relayés ou locaux, joueur en l'air retiré ou visible (cases créées), état
   assis, variables synchronisées, noclip, stubs manquants, anti-triche de vitesse, chute sur le serveur, ModData,
   déconnexion, contrôle de syntaxe.
2. **Mod de référence** (`mp/reference_mod/`, ~900 lignes) : tous les scénarios doivent passer. Il prouve qu'ils sont
   réalisables et sert d'exemple ; ce n'est pas le vrai mod (ni animation, ni vrai souffle). Il envoie « hello » au
   premier tick (0.7.2). Les scénarios marqués `v04` (ceux de la 0.4 et après, propres au vrai mod) sont sautés, comme
   les vérifications qui lisent ses données (`opts.skip04`) : sinon l'autotest s'arrête (il l'était de la 0.10.5 à la
   0.10.21).
3. **Mutations** (`mp/mutations.lua`) : 23 versions cassées du mod de référence (ride accepté de n'importe qui,
   pas de plafond de cibles, zombies enflammés par le seul cavalier, pas de cases créées, 3 × 3 cases seulement,
   chute pas remise à zéro, noclip pas remis, copie remise à zéro jamais rassise, `DBL_RideCopy` pas posée ou pas
   retirée, sons avec `playSound`, blessures pas posées sur le serveur, déconnexion pas vue…) : chacune doit faire
   échouer **son** scénario.

## Ce que le mod de référence a appris (utile pour l'implémentation)

- **Les 3 × 3 cases au niveau `floor(z)` du plan (§ 6) ne suffisent pas** : les paquets de position du cavalier
  (200 ms au plus, relayés par le serveur) tombent 1 à 3 cases **derrière** le siège que C dessine, et un étage plus
  bas ou plus haut en montée et en descente. Avec la règle du plan, A disparaît chez C 0,2 à 0,33 s plusieurs fois par
  vol (5 graines sur 16 sous le seuil de 97 %). Le mod de référence crée une traînée de 3 × 3 cases le long de la
  vitesse sur 0,6 s, sur les étages z-1 à z+1 : 100 % sur toutes les graines.
- **Paquets non ordonnés** : un `dismount` envoyé juste après le dernier `ride` peut être traité avant lui ; le serveur
  doit se fier aux `x, y, z` du `dismount` (s'ils sont plausibles). Le client envoie un `ride` tout de suite quand le
  dragon touche le sol.
- Les sièges viennent de `seat` **et** de `st` : il leur faut un numéro de séquence, et le passage « je deviens
  cavalier / passager » doit se faire quel que soit le message qui l'apporte. Un nouveau cavalier recommence ses
  numéros de `ride` : les copies doivent oublier l'ancien.

## Ce qui n'est PAS modélisé

- Chargement réel des morceaux de carte (rayon fixe de 64 cases), sauvegarde, rechargement. Une reconnexion est une
  nouvelle connexion (`H:connect`).
- Déplacement des joueurs (marche en ligne droite commandée par le scénario), collisions, chemin des copies distantes
  (ligne droite à 10 cases/s), prédiction `PlayerPacket` de type 1, drapeaux du paquet autres que l'état assis.
- Anti-triche NoClip et Power (seuls Speed et les appels interdits sont vérifiés), rôles d'administrateur.
- Propagation du feu, `BurnWalls`, `FireCheck` (zombie sur une case en feu), `SpreadFireMP`, durée de vie des feux.
- Déplacement des zombies, changement de propriétaire (`updateAuth`) ; la copie du serveur d'un zombie n'est jamais
  « distante » (⏳ non vérifié).
- Santé et mort ; dégâts de chute simplifiés (atterrissage au-delà de 3 étages/s) ; atténuation des sons.
- Chargement des modèles 3D (dessinés tout de suite), vraie projection à l'écran, lumière.
- `getPlayerNum()` vaut 0 pour toutes les copies (valeur Java par défaut, ⏳).
- En Lua 5.5, `"d" .. 5.0` donne « d5.0 » (Kahlua « d5 ») : seul `tostring` est corrigé.

## Ajouter un stub

Une méthode absente plante avec son nom : `stub manquant : IsoPlayer:getHoursSurvived() (processus A) ; à ajouter
dans tests/mp/pz_stubs.lua` (aussi quand le mod l'appelle dans un `pcall` : le banc s'arrête quand même).

- **Méthode d'un objet** : à côté des autres méthodes de sa classe, dans `mp/pz_stubs.lua` (IsoPlayer, BodyDamage,
  émetteur de sons, dessin) ou `mp/world.lua` (IsoCell, IsoGridSquare, IsoObject, IsoFire, IsoZombie) :
  ```lua
  function Player.m:getHoursSurvived() return 1.0 end
  ```
  Les champs internes d'un objet simulé commencent par `_` (`self._x`). Le mod ne peut pas écrire de champ sur un
  objet du jeu (erreur, comme en Kahlua).
- **Fonction globale** : dans `Stubs.install` (`g.nomDeLaFonction = function(...) … end`), en tenant compte de
  `isServer` / `isClientP` si elle n'a pas le même effet des deux côtés.
- **Table statique** (`HaloTextHelper`, `IsoFireManager`, `ModData`…) : ajouter la clé dans la table passée à
  `Strict.static`.
- **Événement** : l'ajouter à la liste `EVENTS` de `mp/pz_stubs.lua` (un nom inconnu plante) ; s'il doit se
  déclencher, appeler `proc:fire("NomEvenement", …)` au bon moment dans `mp/process.lua` ou `mp/harness.lua`.
- **Règle réseau** : un nouveau type de paquet se pose avec `H.net:post(de, vers, "type", contenu)` et se traite dans
  `Process:receive` ; l'ajouter à l'autotest (`mp/selftest.lua`).
