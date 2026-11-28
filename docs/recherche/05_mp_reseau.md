# R1 — Réseau et autorité en multijoueur B42.22 (pour Dragon Bloodline 0.3)

Jeu étudié : 42.22.2 installé. Preuves tirées du bytecode de `projectzomboid.jar` (classes extraites dans
`dossier de travail (non versionné)/mp_net/`, lues avec `disasm.py` et ma variante `dossier de travail (non versionné)/mp_tools/dis2.py`, qui affiche aussi
instanceof, sauts et return). Les décalages (`@123`) sont des positions dans le bytecode de la méthode citée.
Lua du jeu = `…/Contents/Java/media/lua/`. Mods Workshop = `…/workshop/content/108600/<id>/`.
✅ = vérifié dans le code, ⏳ = pas vérifié (à tester en jeu), « déduit » = conclusion raisonnée à partir du code.

## 1. Quel code tourne où

### 1.1 Chargement des dossiers Lua
| Cas | shared/ | client/ | server/ | Preuve |
|---|---|---|---|---|
| Serveur dédié (et serveur du mode « Héberger ») | exécuté | **listé pour la somme de contrôle seulement, pas exécuté** | exécuté | `GameServer.doMinimumInit` @332-348 : `LoadDirBase("shared")`, `LoadDirBase("client", true)`, `LoadDirBase("server")`. Dans `LuaManager.LoadDirBase(String,boolean)` @491 `ifne ->500` saute `RunLua` quand le booléen vaut true ✅ |
| Client MP (y compris l'hôte) | exécuté | exécuté | **exécuté aussi** | `GameWindow.init` → `LuaManager.LoadDirBase()` = shared + client ; `GameLoadingState.enter` @115 `LoadDirBase("server")`, sans aucun test client/serveur avant ✅ |
| Solo | exécuté | exécuté | exécuté | mêmes appels ✅ |

C'est pour ça que le jeu commence `server/ClientCommands.lua:1` par `if isClient() then return end` et
`client/ServerCommands.lua:1` par `if not isClient() then return end`. Un fichier `server/` sans garde
s'exécute donc aussi sur chaque client MP.

### 1.2 Mode « Héberger » (coop) = deux processus
`CoopMaster.launchServer` lance un **autre programme Java** (`ProcessBuilder.start` @405) avec
`zombie.network.GameServer -coop -servername … -adminusername …` (chaînes ldc @236-306) ✅. Le jeu de l'hôte est
donc un client ordinaire relié à un serveur local. Ils ne partagent pas le même Lua : les tables Lua, le ModData
et les variables globales ne sont pas communs aux deux.

### 1.3 isClient / isServer / isCoopHost / isMultiplayer
Bytecode de `LuaManager$GlobalObject` ✅ : `isClient` = `GameClient.client` ; `isServer` = `GameServer.server` ;
`isCoopHost` = `GameClient.connection != null && connection.isCoopHost` ; `isMultiplayer` = client ou serveur.
Le serveur fixe `isCoopHost` à la connexion (`LoginPacket.processServer` @372) et l'envoie au client
(`ConnectionDetails.writeServerDetails` ; `ConnectToServerState.Start` @18 `putfield UdpConnection.isCoopHost`) ✅.

| Processus | isClient | isServer | isCoopHost | isMultiplayer |
|---|---|---|---|---|
| Solo | false | false | false | false |
| Serveur dédié / serveur lancé par « Héberger » | false | true | false (pas de GameClient.connection) | true |
| Jeu de l'hôte (« Héberger ») | true | false | **true** | true |
| Autre client | true | false | false | true |

### 1.4 Événements côté serveur
- **`OnTick` tourne sur le serveur dédié, à 10 Hz.** `GameServer.main` crée un `IngameState` (@2723) et appelle
  `IngameState.update` (@4133) dans sa boucle ; `IngameState.updateInternal` @1331 → `IngameState.onTick` →
  `triggerEvent("OnTick", numberTicks)`. La boucle est cadencée par `new UpdateLimit(100)` (constante longue #712
  = 100) et `PerformanceSettings.setLockFPS(10)` (@2718) ; `UpdateLimit.Check` compare à `System.currentTimeMillis`
  ✅. **Exception** : `updateInternal` @888-943 : sur le serveur, `paused = Players.isEmpty() && PauseEmpty &&
  ZombiePopulationManager.readyToPause()`, et quand c'est vrai il saute `IsoWorld.update` et `onTick` ✅
  (personne en ligne avec l'option PauseEmpty : pas d'OnTick, l'heure du monde n'avance pas).
- `EveryOneMinute`, `EveryTenMinutes`, `EveryHours` : déclenchés dans `GameTime.update` (@1229, @1190, @1027) sans
  test client/serveur ✅. Ils fonctionnent donc sur le serveur et sur les clients (sur un client MP, l'heure vient du
  serveur).
- `OnInitGlobalModData(newGame)` : `GlobalModData.init` (reset, load, puis triggerEvent) ; appelé par `IsoWorld.init`
  (@2863), et le serveur appelle `IsoWorld.init` (`GameServer.main` @2435) ✅. Il tourne aussi sur chaque client
  (copie locale, voir §3).
- `OnServerStarted` : `GameServer.startServer` @234 ✅. `OnGameBoot` : `doMinimumInit` @522, après le chargement
  de server/ ✅. `OnGameTimeLoaded` : `GameServer.main` @2544 ✅. `OnClientCommand` : voir §2.
- **Ne tournent pas sur le serveur** : `OnGameStart`/`OnLoad` de `IngameState.enter` (le serveur ne fait jamais
  `enter`) ✅ ; `OnPlayerUpdate` : `IsoPlayer.updateInternal2` fait `if updateRemotePlayer() … return` avant le
  déclencheur (@860-942), puis `assert !GameServer.server` (@949) : il ne concerne que les joueurs locaux d'un client ✅ ;
  `OnServerCommand`, `OnKeyPressed`, le rendu.
- **Aucun événement Lua de connexion ou de déconnexion d'un joueur côté serveur** : la liste des noms d'événements de
  `LuaEventManager` (219 noms) contient `OnConnected`/`OnDisconnect` (côté client, d'après Umbrella), mais pas de
  `OnPlayerConnect` ✅. Le serveur doit donc recevoir un message « hello » du client et vérifier lui-même
  régulièrement `getOnlinePlayers()` pour repérer les départs.

## 2. Messages client ↔ serveur

### 2.1 Signatures et comportement (`LuaManager$GlobalObject`, `GameClient`, `GameServer`) ✅
- `sendClientCommand(module, command, args)` : client en jeu → `GameClient.sendClientCommand(null, …)` ; solo →
  `SinglePlayerClient.sendClientCommand` ; **sur le serveur, lève `IllegalStateException("can't call this function
  on the server")`**.
- `sendClientCommand(player, module, command, args)` : sur le serveur → déclenche **directement** `OnClientCommand`
  en local (@0-16), ce qui permet de garder un seul chemin de code ; sur un client, **ne fait rien si `player` est nil
  ou n'est pas un joueur local** (@18-28) ; en solo → SinglePlayerClient.
- `sendServerCommand(module, command, args)` : seulement si `GameServer.server` → `GameServer.sendServerCommand`, qui
  boucle sur **toutes** les `udpEngine.connections`. **Celui qui a envoyé la commande client la reçoit aussi** (l'hôte
  coop aussi).
- `sendServerCommand(player, module, command, args)` : seulement sur le serveur ; ne fait rien si le joueur n'est
  pas dans `PlayerToAddressMap` ou n'a pas de connexion active.
- **En solo, `sendServerCommand` ne fait rien** (il ne regarde que `GameServer.server`), donc `OnServerCommand` ne se
  déclenche jamais. `SinglePlayerServer.sendServerCommand` existe, mais seul Java l'utilise ✅. En revanche,
  `sendClientCommand` en solo atteint bien `OnClientCommand` (`SinglePlayerServer.receiveClientCommand` @91-101),
  au prochain passage de `SinglePlayerServer.update`.
- Versions à liste de valeurs : `sendClientCommandV(player, module, cmd, k1, v1, …)`, `sendServerCommandV(module, cmd, …)`
  (les Integer, Float et Short deviennent des Double) ✅.
- Réception sur le serveur : `GameServer.receiveClientCommand` lit l'octet d'index du joueur, module, commande et la
  table, retrouve le joueur (`getPlayerFromConnection`, ou `getAnyPlayerFromConnection` si l'index vaut -1), puis
  `triggerEvent("OnClientCommand", module, command, player, args)` ✅. Signature Lua :
  `function(module, command, player, args)`.
- Réception sur le client : `GameClient.receiveClientCommand` → `triggerEvent("OnServerCommand", module, command, args)`
  ✅. Signature : `function(module, command, args)`.
- **Une table vide arrive comme `nil`** : l'envoi écrit `putBoolean(args != null && !args.isEmpty())` ✅ (Umbrella
  `events.lua:391` le dit aussi). Un événement est commun à tous les mods : il faut tester `module` en premier.

### 2.2 Ce qui passe dans le message (`TableNetworkUtils`) ✅
- Clés : seulement **String** (code 0) ou **nombre** (Double, code 1) (`getKeyByte`). Une clé booléenne ou une table
  utilisée comme clé est ignorée.
- Valeurs : String (0), **Double écrit en 8 octets (`putDouble`, précision complète)** (1), **table imbriquée,
  sérialisée récursivement** (2, `KahluaTableImpl`), Boolean (3), InventoryItem (4), IsoDirections (5),
  IsoDeadBody (6) (`getValueByte`). Tout le reste (fonctions, IsoPlayer, objets Java) est **sauté sans erreur** :
  au premier niveau avec un `DebugLog.log`, dans une table imbriquée sans rien dire. Pour désigner un joueur, il faut
  envoyer son `getOnlineID()` ou son `getUsername()`.
- Les tableaux Lua passent, avec des clés Double (True Actions Dancing envoie une liste, §6). À la réception, la
  table est neuve (`load` : `wipe` puis `rawset`).
- Coût par champ (déduit du code) : chaîne = 2 octets de longueur + UTF-8 (`GameWindow$StringUTF.save`). Un champ
  `x = 12.5` coûte 1 + (2+1) + 1 + 8 = **13 octets** ; un élément de tableau coûte 1 + 8 + 1 + 8 = **18 octets**. Des clés
  d'une lettre coûtent donc moins cher qu'un tableau. En-tête : module + commande + 1 booléen + 1 entier.
- Tampon : `UdpConnection.<init>` @16 fait `ByteBuffer.allocate(1000000)`, donc environ 1 Mo au plus par paquet ✅.
  Il faut rester à quelques centaines d'octets par message.

### 2.3 Fiabilité, ordre, débit
- Paquet `PacketType.ClientCommand` (id 198, utilisé dans **les deux sens**) : `<clinit>` @3822-3851 donne
  priorité 1, fiabilité 2, canal 0, Capability.LoginOnServer ✅. D'après les méthodes de `UdpConnection`,
  `endPacket()` = (1,3) « ordonné » et `endPacketUnordered()` = (2,**2**). Avec les valeurs de RakNet,
  **fiabilité 2 = RELIABLE non ordonné** (déduit). Chaque message arrive, mais **l'ordre n'est pas garanti** : il faut
  mettre un numéro de séquence dans les messages d'état.
- **Limite côté client** : `PacketTypes$PacketType.send` @0-22 : sur un client, si `connection.isLimitExceeded(type)`
  alors `cancelPacket()` et le paquet est **jeté sans erreur Lua**. `PacketsCache.isLimitExceeded` compte les envois
  **par type de paquet** sur une fenêtre de 1000 ms (constante #250) et compare à `ServerOptions.MaxPacketsPerSecond`
  (`IntegerServerOption` min 100, max 1000, **300 par défaut**), puis écrit « Packets limit has exceeded for %s »
  dans DebugType.Multiplayer ✅ (`UdpConnection extends PacketsCache`). Ce plafond est **partagé par tous les
  sendClientCommand du client** (jeu et tous les mods). Le serveur n'applique pas ce test à ses envois (il ne se fait
  que si `GameClient.client`).
- **Journal du serveur** : `receiveClientCommand` @94-161 écrit chaque commande (utilisateur, module.commande, x,y,z)
  dans le journal `cmd` **sauf si** l'option `ClientCommandFilter` l'exclut (par défaut
  `-vehicle.*;+vehicle.damageWindow;+vehicle.fixPart;+vehicle.installPart;+vehicle.uninstallPart`). Le format est
  `+/-module.commande`, séparés par `;` (`initClientCommandFilter`, `CCFilter.passes`) ✅. Une commande envoyée à
  10 Hz remplit `*_cmd.txt` (36 000 lignes par heure et par cavalier).
- Anti-triche sur les commandes : seul `vehicle.remove` est filtré (@164-216). Le contenu de nos commandes n'est
  contrôlé par personne : c'est au mod de valider côté serveur.

## 3. ModData global en MP (`zombie/world/moddata/GlobalModData`, `GlobalModDataPacket`) ✅
- Propriétaire : chaque processus a **sa propre** copie (`GlobalModData.init` → `load()` du dossier de la partie, sur le
  serveur et sur chaque client). La copie qui compte et qui est sauvegardée est celle du **serveur** :
  `ServerMap.QueuedSaveAll` @143 → `GlobalModData.save` → `global_mod_data.bin` (passe par `global_mod_data.tmp`).
  `QueuedQuit` l'appelle à l'arrêt ; les sauvegardes périodiques (`SaveWorldEveryMinutes`, commande save) passent par
  `queuedSaveAll` ⏳ (pas suivi en détail). Sur un client, `GameWindow.save` se termine plus tôt quand
  `GameClient.clientSave` ⏳ (sauvegarde locale éventuelle, sans valeur pour le serveur).
- `ModData.transmit(tag)` : sur un client, envoie la **table entière** au serveur ; sur le serveur, l'envoie à **toutes**
  les connexions. Paquet GlobalModData : priorité 0, fiabilité 2, handlingType 3 = traité côté serveur et côté client
  (bits : `PacketSetting$HandlingType.getType` serveur=1, client=2, chargement=4).
- **À la réception, rien n'est enregistré** : `GlobalModDataPacket.parse` crée une table, la remplit
  (`KahluaTable.load`) et lance seulement `OnReceiveGlobalModData(tag, table)` (`false` si la table est absente). Il faut
  faire soi-même `ModData.add(tag, table)` dans le gestionnaire.
- `ModData.request(tag)` : client seulement (sinon « can only request from Client »). Le serveur
  (`GlobalModData.receiveRequest`) **répond au seul demandeur** avec un paquet GlobalModData, qui déclenche
  `OnReceiveGlobalModData` chez lui.
- Sécurité : un client peut envoyer `ModData.transmit` d'un tag quelconque (capacité LoginOnServer). Un gestionnaire
  serveur qui ferait `ModData.add` sans vérifier laisserait n'importe quel client écraser l'état.
- Exemple du jeu : `server/Foraging/forageServer.lua:49` `ModData.transmit("forageData")`.
- Conclusion : ModData convient pour **conserver** les dragons sur le serveur, pas pour les **mettre à jour** à 10 Hz
  (la table entière part vers tout le monde à chaque fois).

## 4. Les joueurs vus par le serveur
- `getOnlinePlayers()` : serveur → `GameServer.getPlayers` (pour chaque connexion, ses joueurs `players[0..3]` dont
  `onlineId != -1`) ; client → les joueurs que le client connaît (`GameClient.IDToPlayerMap`, lui compris) ;
  **solo → une ArrayList vide neuve** ✅. En solo, il faut donc passer par `getSpecificPlayer(0)` ou `IsoPlayer.getPlayers()`.
- `getPlayerByOnlineID(id)` : `IDToPlayerMap` du serveur ou du client, nil en solo ✅. `IsoPlayer.getOnlineID()` renvoie
  un short ; `getUsername()` (utilisé par le jeu, `ClientCommands.lua`). `isLocalPlayer()` existe.
- Position sur le serveur : c'est le client qui la décide, par `PlayerPacket` (`Prediction.write` : x, y, **z en float**,
  direction, vitesse…) ✅. Le serveur et les autres clients ont donc la position du joueur avec la latence. Un client
  qui fait `setX/Y/Z` sur son joueur (cavalier ou passager épinglé) diffuse cette position par le mécanisme normal.
  L'affichage d'un joueur distant en l'air chez les autres n'est pas vérifié ⏳ (voir `PlayerPacket.processClient`
  @120-258 : téléportation si l'écart est grand ou en cas de collision ; `getFloorZ` compare z au sol).
- Trait côté serveur : le jeu charge les registres des mods sur le serveur (`GameServer.doMinimumInit` @231
  `ModRegistries.init`, donc notre `media/registries.lua` et `CharacterTrait.register`), et
  `CreatePlayerPacket.processServer` @1029 appelle `IsoPlayer.applyTraits` sur le joueur du serveur ✅.
  `player:hasTrait(CharacterTrait.get(ResourceLocation.of("dragonbloodline:dragonrider")))` **devrait** donc marcher
  sur le serveur ⏳ (à confirmer par une ligne de journal du serveur à la réception de « hello », y compris pour un
  personnage rechargé depuis la base du serveur).
- Santé : `PlayerHealthPacket`, `PlayerInjuriesPacket` et `PlayerDamagePacket` ont tous handlingType 2 (le serveur les
  envoie, le client les reçoit), et `NetworkPlayerAI.syncHealth` n'agit que `if GameServer.server` ✅. Le serveur décide
  donc de la santé : les blessures d'un dragon (`AddDamage`, `setCut`, `setBurned`) doivent probablement être appliquées
  **sur le serveur** ⏳ (à tester : un coup appliqué sur le client est-il effacé par la synchro suivante ?).

## 5. Modèle d'autorité

### 5.1 Ce qui ne marche pas tel quel
Aujourd'hui, `DBL_World.onTick` (client/DBL_World.lua:560-586) simule tout chez `getSpecificPlayer(0)` à partir de
`ModData.getOrCreate` (shared/DBL_Core.lua:60-65). En MP, **chaque client** aurait sa propre copie locale du ModData
et ses propres dragons (§3) : chaque joueur verrait des dragons différents.

### 5.2 Modèle recommandé : serveur maître, cavalier maître de son vol
1. **Le serveur simule tout dragon qui n'est pas monté** (sauvages, appelés, posés, à l'atterrissage, au décollage) dans
   son `OnTick` (10 Hz, dt d'environ 0,1 s). Il tire les dés (`ZombRand` côté serveur), choisit les cibles parmi
   `getOnlinePlayers()`, applique les coups. Une seule vérité, conservée dans son ModData.
2. **Le dragon monté appartient au client de son cavalier** (`d.owner = username`, `d.oid = onlineID`). Le cavalier
   n'attend pas le réseau pour piloter (les touches sont lues avec `isKeyDown`, sans délai). Il envoie son état au
   serveur, qui le **vérifie** (l'expéditeur est-il le propriétaire ? le saut est-il plausible ? altitude ≤
   `MAX_ALT + selle`), le **range** dans `d` (pour la sauvegarde et pour les autres dragons) et le **relaie** aux joueurs
   proches, sauf à l'expéditeur.
3. **Les autres clients n'affichent qu'une copie** (`DBL.Net.replicas[id]`) remplie par les messages du serveur,
   sans rien simuler eux-mêmes. Ils calculent localement l'animation (World.animate à partir de l'état et de
   `motion`/`flap` reçus), les battements d'ailes et leurs sons.
4. **Passager** : son client s'épingle lui-même (setX/Y/Z, comme le cavalier) au point « siège arrière » de **sa copie**
   du dragon, celle qu'il voit à l'écran. Le serveur n'attribue que le siège (`seat`). Les autres joueurs voient le
   passager par la synchro normale des joueurs ⏳.
5. Remise au serveur : à la descente (`dismount`), quand le propriétaire n'est plus dans `getOnlinePlayers()`
   (vérifié toutes les secondes), ou quand il meurt, le serveur reprend le dragon (`takeoff` puis `away`).

Autres modèles écartés : tout simuler sur le serveur, y compris le dragon monté (le cavalier aurait 100 à 200 ms
de retard sur ses touches, et le serveur ne tourne qu'à 10 Hz) ; tout sur les clients avec ModData.transmit (plusieurs
maîtres, la table entière à chaque mise à jour, n'importe quel client peut l'écraser).

### 5.3 Fréquences (déduit des limites ci-dessus)
- Serveur → clients, dragons non montés : un message **immédiat à chaque changement d'état** (pass, dive, climb,
  landing, landed, takeoff, called, away), plus une correction **toutes les 250 ms** (4 Hz, une fois sur 2 ou 3
  passages d'OnTick), envoyée seulement aux joueurs à moins d'environ 200 cases du dragon (boucle sur
  `getOnlinePlayers()` et `sendServerCommand(p, …)`, comme VTB §6). Un dragon `away` n'est jamais envoyé.
- Cavalier → serveur : **10 Hz en vol** (toutes les 100 ms, au rythme du serveur), **1 à 2 Hz posé ou immobile**.
  Le serveur relaie au même rythme. C'est environ 10 paquets/s sur les 300/s partagés (environ 3 %). Volume : environ
  140 octets × 10 Hz, soit 1,4 Ko/s par cavalier et par joueur qui le reçoit.
- Événements (rugissement, griffes, feu, souffle, monter, descendre, siège) : au moment où ils arrivent.
- Ajouter `-DragonBloodline.ride` dans `ClientCommandFilter` (README, conseil aux administrateurs) pour ne pas remplir
  le journal `cmd`.

### 5.4 Lissage chez les autres clients
- Garder les 3 derniers instantanés par dragon, datés avec l'heure **locale** de réception (`getTimestampMs()` =
  `System.currentTimeMillis` de chaque machine, les horloges ne sont pas communes ✅), et ignorer un message dont
  `q` (numéro de séquence) est plus petit que le dernier reçu (ordre non garanti, §2.3).
- Dragon monté (instantanés à 10 Hz) : afficher avec **150 ms de retard**, en interpolation linéaire de x, y, z entre les
  deux instantanés qui encadrent ce moment ; pour le cap, interpoler hx, hy puis normaliser. Sans instantané récent,
  extrapoler avec la vitesse (vx, vy envoyés) pendant 0,5 s au plus, puis s'arrêter. Au-delà de 8 cases d'écart, se
  recaler d'un coup.
- Dragons sauvages (4 Hz + changements d'état) : **prédiction plutôt qu'interpolation**. Le client applique le même
  mouvement que le serveur (fonctions `steer`/`forward` à déplacer dans shared/) avec la cible, la vitesse et l'état reçus,
  puis rattrape l'écart avec le serveur en environ 0,3 s (`x = x + (xs - x) * min(1, dt / 0.3)`). Un vol en ligne
  droite à vitesse fixe se prédit presque parfaitement.

## 6. Ce que font les mods MP présents sur le disque (lus, jamais lancés)
- **Project Arcade** 3645980077 : `mods/ProjectArcade/common/media/lua/server/ProjectArcade_WorldSoundsServer.lua:1`
  `if not isServer() then return end` ; :33-42 relais à tous sauf l'expéditeur (`getOnlinePlayers()` +
  `sendServerCommand(p, "ProjectArcade", cmd, data)`) ; :55-110 `OnClientCommand` qui teste le module et vérifie les
  arguments (noms de sons autorisés) ; :112-120 `OnTick` serveur pour un bruit répété toutes les 2 s.
  Côté client : `client/ProjectArcade_WorldSoundsClient.lua:1` `if not isClient() then return end`, :63-81
  `OnServerCommand` ; `client/TimedActions/ProjectArcade_PlayArcadeTimedAction.lua:199-212` `if not isClient() then
  return end` puis `sendClientCommand` à 3 arguments. Partagé : `shared/ProjectArcade_PrizeNet.lua:1-13` (constantes
  MODULE/CMD_*, valeur unique tirée de `getTimestampMs` et `ZombRand`).
- **True Actions Dancing** 3650071729 : `…/server/TADServer.lua:1-9` gestionnaire sans garde (inutile : OnClientCommand
  ne se déclenche que sur le serveur ou en solo) ; `…/shared/TADShared.lua:96-103` applique l'effet en local **puis**
  `if isClient() then sendClientCommand(playerObj, …, picked)` (une liste Lua comme arguments).
- **Spiffomon 3D** 3522453285 : `mods/Spiffomon42/42.16.0/media/lua/shared/SPF_function.lua:46-48` code de recette
  partagé ; si `isServer()`, `sendAddItemToContainer` (le serveur décide de l'inventaire).
- **Trailers!** 3330403100 : `mods/KI5trailers/42.13/media/lua/server/KI5trailers_server.lua` ne fait que configurer la
  bibliothèque DAMN (`DAMN.Parts:processConfigV2`) ; pas de code réseau propre (celui de damnlib 3171167894 n'a pas été lu).
- **Barricades Rebuilt** 3795855624 : `mods/BarricadesRebuilt/42/media/lua/client/BarricadesRebuilt_Actions.lua:30-42`
  (avec ce commentaire : « AddWorldInventoryItem only creates the item on whichever machine calls it ») demande au
  serveur ; `server/BarricadesRebuilt_Server.lua:37-47` aiguille par `module`/`command`.
- En plus, **Viewpoint True Ballistics** 3812864848 (le plus proche de notre cas) :
  `mods/ViewpointTrueBallistics/42/media/lua/server/VTB/VTB_Server.lua:15-39` relais d'effets en tableau de nombres
  à plat, taille plafonnée (64 × 13), **limite par joueur côté serveur (80 ms)**, **envoi aux seuls joueurs à moins de
  120 cases** ; `client/VTB/VTB_Client.lua:26` « hello » envoyé par le client, réponse :48. **Viewpoint True Weathers**
  3813908957 : `…/server/VTW/VTW_SyncServer.lua:20` `if not (isServer and isServer()) then return end`, :200 synchro
  périodique envoyée à chaque joueur.

Ce qui revient partout : dans server/, une garde `isServer()` (ou `if isClient() then return end` pour garder le solo) ;
dans client/, une garde `isClient()` ; le module testé en premier ; le serveur vérifie les arguments ; le relais par
boucle sur `getOnlinePlayers()` ; un « hello » envoyé par le client.

## 7. Recommandations pour Dragon Bloodline 0.3

**Fichiers**
- `shared/DragonBloodline/DBL_Net.lua` : `DBL.NET = "DragonBloodline"` ; `DBL.mode()` qui renvoie `"sp"`
  (ni client ni serveur), `"client"` ou `"server"` ; `DBL.players()` qui renvoie `getOnlinePlayers()` sur le
  serveur et `{ getSpecificPlayer(0) }` en solo ; le mouvement commun (`steer`, `forward`, `approach`) et les codes
  d'état.
- `server/DragonBloodline/DBL_Server.lua` : première ligne `if isClient() then return end`. Il tourne alors sur le
  serveur dédié, sur le serveur coop **et en solo**. Il contient la simulation (ce qu'il y a aujourd'hui dans
  `World.update` et `census`, pour plusieurs joueurs), `OnClientCommand` et le ModData du serveur.
- `client/DragonBloodline/DBL_Net_Client.lua` : `OnServerCommand` (garde `isClient()`), les copies affichées, le lissage
  et la file d'envoi.
- Une fonction d'envoi aux clients qui marche aussi en solo :
  `function DBL.toClients(cmd, args, player)` → si `isServer()`, `sendServerCommand(player, …)` ou
  `sendServerCommand(…)` ; sinon (solo), appel direct de `DBL.Client.onServer(DBL.NET, cmd, args)`. Dans l'autre
  sens : `DBL.toServer(cmd, args)` → `sendClientCommand(getSpecificPlayer(0), DBL.NET, cmd, args)` sur un client,
  appel direct du gestionnaire en solo (sans attendre l'image suivante).
- `client/DBL_World.lua` : ne garder que l'animation et le son. Plus de `census` ni d'`update` côté client.

**Messages** (module `"DragonBloodline"`, clés d'une lettre)
| Sens | Commande | Contenu | Quand |
|---|---|---|---|
| C→S | `hello` | `{v="0.3.0"}` | OnCreatePlayer (index 0) ; réponse `snap` |
| C→S | `call` | `{}`, arrive `nil` | touche « action » ; le serveur vérifie le trait et `isExposed` avec **son** IsoPlayer |
| C→S | `mount` / `dismount` | `{i=id}` / `{i,x,y,z,g=sol}` | à la demande ; le serveur valide (posé, distance ≤ 4,5, trait) |
| C→S | `ride` | `{i,q,x,y,z,a=hx,b=hy,u=vx,w=vy,m=motion,f=flap}` | 10 Hz en vol, 1 à 2 Hz posé |
| C→S | `breath` | `{i,x,y,z,a,b,r=portée}` | souffle ; le serveur allume les vrais feux et relaie l'effet |
| C→S | `board` / `leave` | `{i}` | n'importe quel joueur, sans trait ; le serveur valide (dragon monté et posé, siège libre, distance) |
| S→C | `snap` | `{d={ {i,s,x,y,z,a,b,o=ownerOnlineID,p=passagerID,…}, … }}` | à un joueur après `hello`, ou à tous après un gros changement |
| S→C | `st` | `{d={…dragons proches…}, q}` | 4 Hz par joueur + immédiat à chaque changement d'état |
| S→C | `rs` | même contenu que `ride`, + `o` | relais du cavalier aux autres, à 10 Hz |
| S→C | `ev` | `{i,e="roar"/"growl"/"claw"/"fire"/"dive",x,y,z,t=cibleOnlineID}` | sons, texte au-dessus de la victime, animation `attack`, jet de feu |
| S→C | `seat` | `{i,r=cavalierID,p=passagerID}` | monter, descendre, passager |
| S→C | `res` | `{c="mount",k=false,w="IGUI_DBL_TooFar"}` | refus ou accord, pour le texte affiché |

**Règles côté serveur** : vérifier `module` en premier, puis `args ~= nil` et le type de chaque champ. Ignorer un
`ride` qui ne vient pas du propriétaire ou dont `q` est périmé. Limiter chaque joueur à 1 message par 80 ms au plus
(comme VTB). Vérifier toutes les secondes que les propriétaires sont encore connectés.

## 8. Pièges
1. Les fichiers de server/ tournent aussi sur chaque client MP (§1.1) : garde obligatoire.
2. Les fichiers de client/ ne tournent pas sur le serveur dédié : rien d'indispensable au serveur ne doit y être.
3. En mode « Héberger », le serveur est un **autre processus** : `isServer()` vaut false dans le jeu de l'hôte, il n'y a
   ni Lua ni ModData en commun.
4. En solo, `sendServerCommand` ne fait rien et `OnServerCommand` ne se déclenche jamais, et `getOnlinePlayers()`
   est vide (§2.1, §4) : il faut un chemin direct pour le solo.
5. Le `sendClientCommand` à 3 arguments plante sur le serveur ; celui à 4 arguments ne fait rien sur un client si le
   joueur n'est pas local.
6. Une table vide arrive comme `nil` ; les fonctions et objets Java sont supprimés sans message ; les clés booléennes
   disparaissent.
7. RELIABLE **non ordonné** : un numéro de séquence est indispensable pour les états.
8. Plus de 300 ClientCommand par seconde (tous mods compris) : les paquets sont **jetés en silence** côté client.
9. Le journal `cmd` du serveur enregistre chaque commande client tant que `ClientCommandFilter` ne l'exclut pas.
10. Le ModData d'un client est une copie locale : ne jamais l'utiliser pour les dragons en MP ; `ModData.transmit`
    envoie la table entière ; rien n'est enregistré à la réception sans `ModData.add` ; un client peut envoyer
    n'importe quel tag.
11. `OnTick` du serveur tourne à 10 Hz et s'arrête quand le serveur est en pause (aucun joueur et PauseEmpty) ;
    `OnPlayerUpdate`, `OnGameStart` et `OnKeyPressed` ne tournent jamais sur le serveur ; il n'y a pas d'événement
    serveur de connexion ni de déconnexion.
12. Le code du serveur ne doit pas appeler `HaloTextHelper`, `getWorld():getFreeEmitter` (`DBL.playAt`),
    `getSpecificPlayer(0)`, `isKeyDown` ni le rendu : tout cela passe par des messages `ev`.
13. Les cases n'existent sur le serveur que dans les morceaux de carte chargés autour des joueurs ⏳ :
    `DBL.floorZ`, `findLandingSpot` et `isExposed` doivent supporter une case nil.
14. La santé est décidée par le serveur (§4) : les blessures infligées par le dragon s'appliquent sur le serveur ⏳.
    Les vrais feux (`IsoFireManager.StartFire`) aussi sur le serveur : la commande du jeu `object.addFireOnSquare`
    demande la capacité `UseBrushToolManager` (`server/ClientCommands.lua:10-17`), il faut donc notre propre commande.
    Zombies en feu touchés par le souffle : à quel client appartient le zombie ⏳.
15. Anti-triche pour un cavalier qui vole : `AntiCheatSpeed` (limite 20.0 pour un joueur à pied, unité ⏳ ; option
    `AntiCheatSpeed`, défaut 2 = « Kick ») et `AntiCheatNoClip` (défaut 4 = désactivé : `AntiCheat.isEnabled` renvoie
    false pour 4 ; noms dans `AntiCheat$Policy.name` : 1 Ban, 2 Kick, 3 Log) ✅. En coop, les anti-triches sont coupés
    sauf avec `-anti-cheats` (`isEnabled` @0-9), et `Core.debug` empêche l'expulsion (`AntiCheat.act` @43). À
    tester en jeu sur un serveur dédié sans mode debug ⏳.
16. La vitesse de rafraîchissement du cavalier, l'épinglage du passager et l'affichage chez les autres d'un joueur en
    l'air (`PlayerPacket.processClient`, téléportations) : ⏳ à tester (sujet du rapport sur la synchro des personnages).

## Sources
- Bytecode de `projectzomboid.jar` 42.22.2 : `LuaManager$GlobalObject` (sendClientCommand, sendServerCommand,
  isClient, isServer, isCoopHost, getOnlinePlayers, getPlayerByOnlineID, getTimestampMs, isMultiplayer),
  `LuaManager.LoadDirBase`, `GameClient` (sendClientCommand, receiveClientCommand, getPlayers), `GameServer`
  (doMinimumInit, main, receiveClientCommand, sendServerCommand*, getPlayers, initClientCommandFilter,
  `GameServer$CCFilter.passes`), `TableNetworkUtils`, `PacketTypes$PacketType` (<clinit>, <init>, send),
  `PacketsCache.isLimitExceeded`, `UdpConnection`, `ServerOptions.<init>`, `GlobalModData`, `GlobalModDataPacket`,
  `GlobalModDataRequestPacket`, `PacketSetting$HandlingType`, `IngameState` (updateInternal, onTick, enter), `GameTime.update`,
  `UpdateLimit`, `CoopMaster.launchServer`, `LoginPacket`, `ConnectToServerState`, `IsoPlayer.updateInternal2`,
  `PlayerPacket`, `Prediction`, `CreatePlayerPacket`, `NetworkPlayerAI.syncHealth`, `AntiCheat*`, `GameWindow.save`,
  `ServerMap.QueuedSaveAll`, `SinglePlayerServer`. Annotations `@PacketSetting` lues avec `dossier de travail (non versionné)/mp_tools/annot.py`.
- Lua du jeu : `server/ClientCommands.lua:1,10-17,1346-1357` ; `client/ServerCommands.lua:1,207-218` ;
  `shared/Util/LuaNet.lua:44-55,110-117` ; `server/Foraging/forageServer.lua:49`.
- Umbrella 42.22.0 `library/events.lua:391-396` (OnClientCommand), `1951-1956` (OnServerCommand), `1771-1776`
  (OnReceiveGlobalModData), `991-996` (OnInitGlobalModData), `1546` (OnPlayerUpdate, Client).
- Web (contexte seulement) : [PZwiki, OnClientCommand](https://pzwiki.net/wiki/Lua_Events/OnClientCommand),
  [forum TIS, Multiplayer coding questions](https://theindiestone.com/forums/index.php/topic/15256-multiplayer-coding-questions/).
