# Dragon Bloodline en multijoueur (version 0.3) : plan technique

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
  chaque tick de vol (R2 §5).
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
| C→S | `hello` | `{v = "0.3.0"}` | création du joueur (index 0) ; réponse `snap` |
| C→S | `call` | `{}` | touche d'action ; le serveur vérifie le trait et `isExposed` sur **son** joueur |
| C→S | `mount` | `{i}` | dragon posé, à 4,5 cases au plus, trait, siège libre ; réponse `seat` à tous ou `res` refus |
| C→S | `dismount` | `{i, x, y, z}` | dragon posé (pas au-dessus d'un toit) ; le passager descend aussi |
| C→S | `ride` | `{i, q, x, y, z, a=hx, b=hy, u=vx, w=vy, m=motion, f=flapRate}` | 10 Hz en vol, 2 Hz posé ; ignoré si l'expéditeur n'est pas le cavalier, si `q` est périmé, si le saut dépasse 8 cases depuis le dernier état, ou si l'altitude est absurde |
| C→S | `board` / `leave` | `{i}` | **n'importe quel joueur** ; monter derrière : dragon monté et posé, siège arrière libre, 4,5 cases au plus ; descendre : dragon posé |
| C→S | `breath` | `{i, x, y, z, a, b, r=portée, t={ {x,y,z,k}, … }}` | souffle du cavalier ; le serveur vérifie (cavalier de ce dragon, 3 s entre deux souffles, cibles ≤ 4 et à portée + 2 du dragon, option `BreathBurns`), relaie `breathFx` aux autres, allume les vrais feux |
| S→C | `snap` | `{d = {états…}}` | après `hello` ; à tous après une remise à zéro |
| S→C | `st` | `{d = {états proches…}, q}` | 4 Hz par joueur (dragons à moins de 200 cases, jamais `away`) + immédiat à chaque changement d'état |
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

- La simulation (`DBL_Sim`) avance chaque dragon non monté. Pour un dragon, le « joueur » est celui en ligne le plus
  proche (vivant, pas en véhicule) ; la détection, la plongée et l'attaque utilisent ce joueur. `census` place les
  dragons sauvages autour d'un joueur en ligne au hasard. Les cases ne sont chargées qu'autour des joueurs :
  `floorZ`, `findLandingSpot`, `isExposed` acceptent une case nil.
- Attaque : le serveur applique les blessures sur **son** `IsoPlayer` (`AddDamage`, `setCut/setScratched(true,
  true)`, `setBurned`) puis `sendDamage(victime)` ; il envoie `struck` à la victime et `ev attack` aux autres. En solo :
  blessures et `struck` sur la même machine (comportement actuel).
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
  (`DBL.playLocal` : `playSoundImpl(nom, false, nil)` en MP, `playSound` en solo).
- **Cavalier** : comme aujourd'hui (touches, épinglage `OnTick` + `OnPlayerUpdate`), plus l'envoi de `ride` et
  `setNoClip(true, true)` remis à chaque tick. Il ne voit pas son propre dragon via `rs` (le serveur ne le lui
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
- **Retour en jeu** : un joueur qui revient connecté en l'air (sa copie a été sauvegardée en vol) et qui n'est plus
  sur un dragon est reposé au sol à la verticale (`floorZ`), sans dégâts.

## 7. Sécurité et triche

Le serveur vérifie tout : module en premier, `args` non nil, types des champs, joueur qui envoie = cavalier (ou
passager) du dragon, distances, délais, nombre de cibles, options (`BreathBurns`, `NoFire` du jeu). Il ne fait
jamais confiance à un nom de dragon ou de joueur venu du client sans le retrouver lui-même.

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
- En jeu : voir le README (« Multijoueur »).

## 9. Limites connues de la 0.3

- Un seul passager. Le passager ne pilote pas et ne crache pas de feu.
- Les petites flammes au sol (cosmétiques) n'existent qu'en solo.
- Sur un serveur dont l'administrateur active l'anti-triche NoClip (désactivé par défaut), le cavalier peut être
  ramené en arrière près des murs et des toits.
