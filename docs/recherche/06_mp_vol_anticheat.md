# R2 : voler en multijoueur, position des joueurs et anti-triche (B42.22.2)

Le sujet : faire voler un cavalier, et un passager, sur la selle d'un dragon en multijoueur, sans expulsion
(kick) ni retour en arrière (rubber-banding).

**Méthode.** J'ai lu le bytecode de `projectzomboid.jar` (42.22.2) avec un désassembleur à moi
(`dossier de travail (non versionné)/mp_move_tools/jdis.py`, qui affiche tous les opcodes, et `xref.py`, qui cherche qui appelle quoi).
J'ai aussi lu le Lua vanilla de `media/lua/…`, les stubs Umbrella 42.22.0, deux mods Workshop et quelques pages web.
Aucun code Java n'a été exécuté. La notation `Classe.méthode@n` renvoie à l'offset n du bytecode.
⏳ = déduit ou pas vérifié, à confirmer en jeu.

---

## 1. Comment la position du joueur local part vers le serveur

- **Paquet.** C'est `PlayerPacket`, sous deux types : `PlayerUpdateUnreliable` et `PlayerUpdateReliable`
  (`zombie/network/packets/character/PlayerPacket{,Reliable,Unreliable}`). Il contient :
  - `ConnectionPlayer` ;
  - `Prediction` : type, x, y, z, direction, moveDirection, speed, distance (`Prediction.write`) ;
  - un `short` de 16 drapeaux booléens ;
  - `PlayerVariables` ;
  - `disconnected` ;
  - `hitVehicleId` (`PlayerPacket.write`).
- **Fréquence.** Le paquet est construit dans `NetworkPlayerAI.set(PlayerPacket)`, qu'appelle
  `GameClient.sendPlayer2(player)` à la fin de `IsoPlayer.updateInternal1`. Il part :
  - au plus toutes les **200 ms** (`timerMin = UpdateLimit(200)`), ou quand la case change
    (`NetworkPlayerAI.<init>`, `set@98-116`) ;
  - en version **fiable** au moins toutes les **1000 ms** (`timerMax`, remis à 600 ms après un envoi fiable,
    `set@381-452`), ainsi qu'à chaque changement des drapeaux, de la rotation ou de la direction ;
  - **jamais** quand le joueur est assis dans un véhicule (`set@130-136`).
- **Le z envoyé est un entier.** Pour un joueur immobile, `NetworkPlayerAI.setStatic` fait
  `z = (byte)fastfloor(getZ())`. `setMoving@237-248` fait de même. Seul un joueur qui escalade (`setClimbing`)
  envoie son z exact. **Conséquence : un cavalier à z = 7,8 est annoncé à z = 7 au serveur et aux autres.**
  Le paquet est construit pendant `IsoWorld.update`, donc **avant** `OnTick` : le z envoyé est celui d'après
  `updateFalling` et d'après l'épinglage fait dans `OnPlayerUpdate`.
- **Où le paquet est envoyé.** Côté serveur, `PlayerPacket.processServer` met à jour la copie serveur du joueur
  (`NetworkPlayerAI.parse`) et `connection.releventPos`. Il renvoie ensuite le paquet à chaque autre connexion
  où `checkCanSeeClient` et `isRelevantTo(pred.x, pred.y)` sont vrais (x et y seulement).
  Il renvoie aussi les variables synchronisées avec `GameServer.setCustomVariables` (voir §5).
  - Un saut de plus de 8 cases (`chunkWidthInTiles`) ne fait qu'incrémenter une statistique
    (`GameStatistic.playersTeleports`, `processServer@35-57`).

## 2. Comment les autres clients bougent un joueur distant, et ce que devient z en l'air

**À l'arrivée d'un paquet** (`PlayerPacket.processClient`) :

1. `NetworkPlayerAI.parse` règle `targetX/Y` et `targetZ = (byte)pred.z`. Il règle aussi
   `realz = (int)pred.z`, sauf pour l'escalade (`parse@431-444`).
2. **Téléportation.** Le client téléporte le joueur sur `(pred.x, pred.y, pred.z)` (`processClient@120-297`) si :
   - l'écart horizontal dépasse **7 cases** ;
   - ou l'écart 3D dépasse 1 et z monte (`pred.z > getZi()`) ou passe sous le sol trouvé par `getFloorZ`.
   Il ne le fait pas si l'état courant est « synchronisé sur la case » (`State.isSyncOnSquare`), ce qui
   **est le cas de `PlayerSitOnGroundState`** (`processClient@259-272`). Donc **un cavalier assis n'est pas
   téléporté chez les autres** : il traîne derrière.
   - `teleportTo(FFF)` **arrondit x, y et z à l'entier** (`IsoGameCharacter.teleportTo(III)@20-35`) :
     le joueur saute au coin de la case.
3. **Disparition.** Ensuite, si `IsoCell.getGridSquare(pred.x, pred.y, pred.z)` renvoie **nil**, le joueur
   distant est **retiré du monde** (`removeFromWorld()` + `removeFromSquare()`, `processClient@330-565`).
   Il n'est alors ni mis à jour ni dessiné. Il revient au premier paquet tombant sur une case existante, avec
   `PlayerDataRequest` et `resetState` (`@466-536`).
   - En B42, une case n'existe en hauteur que si le chunk a déjà des cases à ce niveau.
     `IsoChunk.getGridSquare` renvoie nil si `z > maxLevel`, et `maxLevel` ne grandit que par
     `setSquare` / `LoadFromDisk…` (`IsoChunk.setMinMaxLevel`).
   - **Conclusion : au-dessus d'un champ, un cavalier à z ≥ 1 est invisible pour les autres joueurs.**
     ⏳ Logique tirée du bytecode, pas observée en jeu.
   - En solo, le joueur local ne disparaît pas parce que `IsoMovingObject.setCurrentSquareFromPosition`
     **descend** jusqu'à la première case existante (`@17-58`). C'est le « le jeu garde une case sous le
     cavalier » vu au test 0.1.0. Le code réseau du joueur distant ne fait pas cette recherche.

**À chaque image** (`IsoPlayer.updateRemotePlayer`, branche client à partir de `@323`) :

- Si `predictionType == 1`, le client extrapole : `Prediction.update` avance la cible de
  `speed × moveDirection` pendant `predictionTimeRemaining`.
  - Un cavalier épinglé avec `setX` envoie très probablement le type 0 (« static ») ⏳. Le client poursuit
    alors sa dernière position, vieille d'au moins 200 ms : **retard visible de 1,4 à 2,5 cases** à
    7–12,6 cases/s.
- Le déplacement suit la marche, ou le pathfinding quand il est forcé. Un `teleportTo(realx, realy, realz)`
  a lieu si le chemin échoue (`@1450-1470`). En `PlayerSitOnGroundState`, `isPlayerMoving = false` (`@1149-1190`).
- Puis `IsoLivingCharacter.update` → `IsoGameCharacter.updateInternal` (`IsoPlayer.updateInternal1@51-71`).
  - Elle ne fait **rien si `current == null`** (`updateInternal@1-7`).
  - Sinon elle appelle `updateFalling` (`@531`) : **le joueur distant tombe chez l'observateur** dès qu'il a
    une case sans sol.
  - Pas de dégâts chez l'observateur : `IsoPlayer.handleLandingImpact@22-28` fait `if GameClient.client return`.
    En revanche `bFalling` peut lancer l'animation de chute.

## 3. La copie du joueur sur le serveur : chute et dégâts de chute

- À chaque mise à jour, le serveur repose sa copie sur la position du dernier paquet
  (`updateRemotePlayer@159-202`) : `removeFromSquare()` (qui met `current` à nil), `setForceX(realx)`,
  `setForceY(realy)`, `setZ(realz)`, `setLastZ(realz)`, puis `ensureOnTile()`.
  - `ensureOnTile()` ne cherche une case qu'aux niveaux `zi` et `zi+1` (`IsoMovingObject.ensureOnTile@109-178`).
  - **En plein air, `current` reste nil** : `updateInternal` sort tout de suite. Pas de chute, pas de dégâts
    (pas de stats non plus pendant ce temps).
- **Risque ⏳ (déduit, pas testé) : un vol bas près des bâtiments.**
  - Si une case existe au niveau entier du cavalier mais n'a pas de sol (niveau 1–2 à côté d'une maison ou
    au-dessus d'un toit), le serveur exécute `updateFalling` sur sa copie.
  - z est remis à `realz` à chaque tick, mais `lastFallSpeed` n'est remis à zéro qu'à l'atterrissage
    (`updateFalling@22-48`, `@196-224`). La vitesse grandit donc, jusqu'à ce que la chute d'un tick dépasse
    la hauteur au-dessus du sol.
  - Alors `DoLand` → `IsoGameCharacter.handleLandingImpact` s'exécute **sur le serveur**
    (`IsoPlayer.handleLandingImpact` ne sort tôt que sur le client). Résultat : dégâts de chute,
    peut-être mortels.
  - **Parade :** un script Lua serveur remet à zéro l'état de chute des cavaliers et passagers à chaque
    `OnTick` (voir les recommandations).
- **`OnTick` tourne bien sur le serveur, après le monde.** `GameServer.main@4133` appelle
  `IngameState.update`, et `IngameState.updateInternal` exécute `IsoWorld.update` (`@1067`) puis `onTick()`
  (`@1331`), qui déclenche `"OnTick"`.
  - `OnPlayerUpdate`, lui, **ne se déclenche que pour un joueur local** : il est appelé à
    `IsoPlayer.updateInternal2@1141`, après le `return` de la branche distante (`@860-942`).
    Il ne sert donc à rien côté serveur.

## 4. L'anti-triche du serveur en 42.22

### 4.1 Comment il marche

- Chaque type de paquet déclare ses contrôles dans `@PacketSetting(anticheats=…)`. **`PlayerPacket`** déclare
  `Power`, `Speed` et `NoClip` (constantes d'annotation de `PlayerPacketReliable` et `PlayerPacketUnreliable`).
- `PacketTypes$PacketType.onServerPacket@161-249` : si un contrôle actif échoue, le **paquet est ignoré**
  (pas de `processServer`) et `sync()` est appelé. Pour `PlayerPacket`, `sync()` est la méthode par défaut de
  `INetworkPacket`, qui **ne fait rien**.
- `AntiCheat.isEnabled` :
  - en **Host** (`GameServer.coop`), les contrôles ne tournent **que si `Core.antiCheats` est vrai** ;
  - ailleurs, ils tournent si l'option ne vaut pas 4.
  - `Core.antiCheats` n'est mis à vrai que par l'argument `-anti-cheats` (`GameServer.main@166-175`,
    `MainScreenState.main`). `CoopMaster.launchServer@250-260` ne transmet `-anti-cheats` que si le jeu
    lui-même a été lancé avec. **Par défaut, en Host, tout l'anti-triche est donc éteint.**
- `AntiCheat.act` :
  - ne fait **rien** si le rôle a `CantBeKickedByAnticheat`, ce qui vaut pour observer, gm, moderator et admin
    (`Roles.addStatic`) ;
  - si le serveur tourne avec `Core.debug`, il **journalise seulement**. Le Host reçoit `-Ddebug` quand le jeu
    est en `-debug` (`CoopMaster.launchServer@220-230`, `GameServer.main@461-475`) ;
  - sinon, il ajoute 1 au compteur et applique la sanction de l'option quand le compteur atteint le seuil
    (1 = ban, 2 = kick).
- Le compteur baisse de 1 toutes les **150 s** (`SuspiciousActivity.<init>`, `UpdateLimit(150000)`, `update`).
- Ligne de journal (console du serveur) :
  `Anti-cheat="%s" is triggered for connection="%s" server-option="%s" reason="%s" counter=%d/%d action="%s"`.
- Valeurs des options : **1 ban, 2 kick, 3 log, 4 disabled** (`EN/UI.json:1822-1825`, `AntiCheat$Policy.name`).
- Rôle par défaut d'un nouveau joueur, « user » : seulement `LoginOnServer` (`Roles.addStatic`).

### 4.2 Les contrôles qui peuvent toucher un cavalier

Défauts tirés de `ServerOptions.<init>@2216-2377` (`EnumServerOption(nom, 4, défaut)`), seuils tirés de
`AntiCheat.<clinit>`.

| Contrôle → option (défaut, seuil) | Ce qui est vérifié | Effet |
|---|---|---|
| **Speed** → `AntiCheatSpeed` (2 kick, 4) | Vitesse **horizontale (x, y)** moyenne sur des fenêtres d'au moins 1 s (`SpeedChecker.set` : `DistanceTo(x,y)·1000/ms`, plus 15 s de grâce après un reset). Limite piéton **20 cases/s** ; en véhicule, `SpeedLimit` (défaut 70). Le z **n'est pas compté**. Les rôles `TeleportToPlayer`, `TeleportToCoordinates`, `TeleportPlayerToAnotherPlayer` et `UseFastMoveCheat` sont exemptés (`AntiCheatSpeed.validate@105-231`). | Paquet ignoré ; kick à la 4ᵉ fois (moins 1 toutes les 150 s) |
| **NoClip** → `AntiCheatNoClip` (**4 disabled**, 4) | Ne vérifie que si **les cases serveur** de la position précédente et de la nouvelle existent toutes les deux et diffèrent (`validate@278-296`). Cas « Long » (> 2,5 cases), « Diagonal », « Basement », « Reachable / Unreachable » (murs). Ignoré si mort, à terre, en véhicule, < 500 ms après une téléportation serveur, ou si le rôle a `ToggleNoclipHimself` **et** que la copie serveur est en noclip. | `react` = **`GameServer.sendTeleport` vers la position précédente**, **même en mode log** (`isValid` appelle `react` avant la politique) |
| **Power** → `AntiCheatPermission` (2 kick, **1**) | Les drapeaux du paquet `isCheatMode` (= `isGodMod()`) et `isDebugMode` (= `Core.debug` du client), comparés à `getAnticheatMask` : le drapeau est interdit si le rôle n'a pas `ToggleGodModHimself` ou `ConnectWithDebug` (`AntiCheatPower.validate`, `NetworkPlayerVariables.getBooleanVariables@137-154`). | « invalid mode » → **kick immédiat** |
| **Capability** → `AntiCheatPermission` (2, **1**) | Paquet sans la capacité requise (`PacketAuthorization.onUnauthorized`). Exemples : `ExtraInfo` avec noclip, god mode ou invisibilité sans le droit (`ExtraInfoPacket.processServer@650-687`) ; `TeleportPacket`, qui exige `TeleportToCoordinates`. | Kick immédiat |
| **PlayerUpdate** → `AntiCheatPlayer` (2, 4) | Aucun `PlayerPacket` pendant **30 s** (`PacketValidator`, `UpdateLimit(30000)`), sauf en véhicule ou mort. | Kick |

Hors sujet ici : Safety (PvP), Hit*, XP, SafeHouse*, Checksum, Target, VehicleEnter, Packet*.
Une page tierce confirme les mêmes défauts : 8 options à 2, NoClip et PacketException à 4
([wiki.supercraft.host](https://wiki.supercraft.host/wiki/project-zomboid/security_and_anti_cheat/)).
Les notes de 42.21 parlent d'un anti-triche « étendu » (godlike.host,
[résumé 42.21](https://godlike.host/project-zomboid-build-42-21-update-blog/)), ⏳ non lues en entier.

### 4.3 Ce que cela donne pour le dragon

- **Speed.** 7 cases/s, et 12,6 avec la touche de course, restent sous 20, et la montée n'est pas comptée.
  Il faut garder une marge : pas plus de 15 cases/s en horizontal, et aucun « saut » de plus de 20 cases dans
  la même seconde (pas de téléportation du cavalier vers un dragon lointain).
- **NoClip.** Éteint par défaut. En plein air, il est inopérant : les cases serveur n'existent pas, donc
  `source` ou `target` vaut nil. S'il est activé, il agit près du sol et des toits.
  - À l'arrêt d'un paquet sur l'autre, 12,6 cases/s × 0,2 s = 2,52 cases, juste au-dessus du seuil « Long »
    de 2,5. Cela dit, quand NoClip est actif, le client envoie aussi un paquet à chaque changement de case
    (`NetworkPlayerAI.set@55-73`), ce qui réduit l'écart ⏳.
  - Sa réaction est un **rubber-band**, pas un kick, tant que l'option n'est pas 1 ou 2.
- **Aucun moyen Lua de contourner un contrôle.**
  - Ni `GameServer.sendTeleport` ni `resetSpeedLimiter` ne sont exposés : absents d'Umbrella, et le
    `teleportPlayers` global envoie `TeleportUserAction`, réservé aux admins.
  - Un noclip forcé côté serveur ne suffit pas : NoClip exige **aussi** la capacité du rôle.
  - Les seuls « laissez-passer » sont les rôles. L'admin du serveur peut créer un rôle avec
    `ToggleNoclipHimself` et `UseFastMoveCheat`, mais c'est à déconseiller pour un mod public.
  - La bonne voie : **rester dans les limites**, ce qui est déjà le cas.

## 5. Noclip, fantôme, invisibilité et god mode en multijoueur

- **`setNoClip(true, true)` marche pour un joueur normal en MP, mais seulement sur son client.**
  - La version forcée appelle `PlayerCheats.set(NO_CLIP, true)` sans contrôle de rôle
    (`IsoPlayer.setNoClip(ZZ)`), et `isCheatAllowed` = `Core.debug || GameClient.client || GameServer.server`
    est **vrai sur tout client MP**. C'est mieux qu'en solo sans `-debug`.
  - La version non forcée remet le noclip à faux si le rôle n'a pas `ToggleNoclipHimself`.
  - Le noclip **n'est pas envoyé** au serveur. Il ne part que dans `ExtraInfoPacket`, envoyé par la fonction
    Lua `sendPlayerExtraInfo` (`ISAdminPowerUI.lua:403`, `ISVehicleMechanics.lua:624`,
    `ISWidgetBuildControl.lua:197`) ou par `IsoPlayer.updateGodModeKey`.
  - Si un non-admin envoie `ExtraInfo` avec `noClip = true`, c'est **un kick immédiat** (Capability).
    **Le mod ne doit jamais appeler `sendPlayerExtraInfo`.**
- **Le serveur peut couper le noclip du client.** Il envoie `ExtraInfo` à la connexion
  (`receivePlayerConnect`), au changement de rôle (`changeRole`) et sur les commandes `/noclip`, `/godmode`…
  `ExtraInfoPacket.processClient` applique alors `setNoClip(valeur, true)` et remet le noclip local à faux.
  → **Ré-appliquer le noclip à chaque tick** pendant le vol.
- **God mode forcé** (`setGodMod(true, true)`) : `isGodMod()` part dans **chaque** `PlayerPacket` sous
  `isCheatMode`, et la vérification Power donne un **kick immédiat**. À ne jamais utiliser pour protéger le
  cavalier. Même effet pour un client « user » lancé en `-debug` sur un serveur dédié dont l'anti-triche est
  actif (drapeau `isDebugMode`).
- **Fantôme et invisibilité.** En B42, `setGhostMode` revient à `setInvisible`. La version forcée reste
  locale : elle n'est pas dans les drapeaux du paquet et le serveur n'en sait rien (`checkCanSeeClient` lit
  la copie serveur). Inutile pour le dragon.
- **Ce que fait vanilla.**
  - `ISAdminPowerUI.lua:47-61` coche NoClip et FastMove selon les capacités, puis appelle
    `sendPlayerExtraInfo`.
  - `ISFastTeleportMove.lua:6-13` fait un `teleportTo` d'une case par touche ; `:15-27` et `:61-69`
    tiennent z avec `setZ` + `setLastZ` dans `OnTick`, sur un z entier.
  - Les téléportations admin en MP sont un `getPlayer():teleportTo(…)` **côté client**, autorisé par la
    capacité `TeleportToCoordinates` (`ISSafehousesList.lua:74,97` ; `ISPVPLogToolUI.lua:117,134`), et
    c'est cette capacité qui les exempte de Speed.
  - Les commandes serveur passent par `GameServer.sendTeleport` → `TeleportPacket.processClient`, qui fait
    `setX/Y/Z` + `setLast*` + `sendPlayer`. Ce chemin remet à zéro le limiteur de vitesse et ouvre une
    fenêtre de 500 ms pour NoClip.

## 6. Variables d'animation et état assis : ce qui arrive aux autres clients

- **Ce que `PlayerPacket` transporte.**
  - Seulement 3 flottants (`IdleSpeed`, `WalkInjury`, `WalkSpeed` ; `PlayerVariables.set` et `apply`).
  - Et 16 drapeaux : sneaking, onFire, asleep, running, sprinting, charging, shove, grapple, deferred
    movement, onFloor, cheat, debug, autodrink, action (`NetworkPlayerVariables$Flags`).
  - **`DBL_Riding` n'y est pas.**
- **Variables personnalisées.** `IsoGameCharacter.setVariable(String, bool|float|String)` envoie un
  **`VariableSyncPacket` seulement** s'il s'agit d'un joueur local sur un client **et** que la clé est dans
  `VariableSyncPacket.syncedVariables` (`setVariable@15-70`).
  - La fonction Lua **`addVariableToSyncList(key)`** remplit cet ensemble (`LuaManager$GlobalObject` ; seul
    usage vanilla : `ISAnimDebugMonitor.lua:260` ; Umbrella `__global.lua:202`).
  - Le serveur applique la valeur, mémorise la clé et la transmet aux clients concernés
    (`VariableSyncPacket.processServer`).
  - Il **renvoie aussi toutes les clés mémorisées, en chaînes, à chaque `PlayerPacket` retransmis**
    (`GameServer.setCustomVariables`).
  - `clearVariable` **n'est pas synchronisé**. Pour couper, il faut `setVariable(clé, false)`.
- **L'état assis est synchronisé.** `PlayerSitOnGroundState` est construit avec `State(true,true,true,true)` :
  synchro à l'entrée, à la sortie, sur la case et au repos. `StatePacket` passe par `NetworkState`, avec le
  paramètre `SitGroundAnim` et `setSitOnGround(true)` (`processOnEnter`, `setParams`).
  ⚠️ Démenti en jeu le 2026-12-22 (42.23.0, partie hébergée) : l'état assis n'arrive aux autres qu'au moment où le
  joueur s'assoit ou se relève, pas « au repos ». Une copie remise à zéro (gel du serveur de 9,5 s) est restée debout
  plus de 15 minutes, son joueur assis. D'où `keepSeated` et `DBL_RideCopy` (0.10.22, `DBL_Ride.lua`).
  → Les autres voient le cavalier **assis par terre, en pose vanilla**. Pour qu'ils voient la pose du mod
  (nœuds `sitonground*/DBL_Ride*.xml`), il faut que `DBL_Riding` soit vrai **sur la copie distante**.
  ⏳ Je n'ai pas vérifié que la valeur chaîne `"true"` renvoyée par `setCustomVariables` déclenche une
  condition booléenne d'AnimSet. Il est plus sûr que chaque client la pose lui-même (§ recommandations).

## 7. Analogie avec les passagers de véhicule

- Un passager de véhicule **n'envoie pas de `PlayerPacket`** : `NetworkPlayerAI.set@130-136`,
  et `PlayerPacket.isConsistent` est faux si `getVehicle()` n'est pas nil.
- Le serveur et les autres clients le placent eux-mêmes sur le véhicule :
  `updateRemotePlayerInVehicle` → `setForceX/Y(vehicle.x/y)` + `setZ`.
- `shouldBeFalling` est faux en véhicule, et `AntiCheatPlayerUpdate` remet son délai à zéro en véhicule.
- **Il n'existe pas d'équivalent Lua pour un « siège » sans véhicule** : le siège exige un `BaseVehicle`.
  Prendre un véhicule invisible comme dragon n'est pas réaliste : physique Bullet au sol, gravité ⏳.
- **L'équivalent pratique :** faire comme le jeu pour les véhicules, c'est-à-dire que **chaque machine
  (client du cavalier, client du passager, observateurs, serveur) place elle-même les joueurs montés à
  partir de l'état du dragon**.
- Précédents Workshop (lus, non exécutés) :
  - 3816856700 (`PoolSwim.lua`) : `setZ` + `setLastZ` + `setLastFallSpeed(0)` à chaque tick ;
  - 3543229299 (RV Interior, `RVClientMP_V3.lua:43-48`, `:96-100`) : téléportation client par `setX` + `setLastX`
    après une commande du serveur ; `RVServerMP_V3.lua:177` : `getOrCreateGridSquare` côté serveur.

---

## Recommandations pour Dragon Bloodline 0.3

1. **Garder l'épinglage actuel sur le client de chaque monté** (cavalier et passager).
   - Garder `setX/Y/Z` + `setLast*` + `setFallTime(0)` + `setLastFallSpeed(0)` + `setbFalling(false)` dans
     `OnTick` **et** `OnPlayerUpdate` (DBL_Ride.lua:63-67). Le paquet part pendant `IsoWorld.update` :
     `OnPlayerUpdate` fixe donc la position envoyée, et `OnTick` la position affichée.
   - Garder `setNoClip(true, true)` (DBL_Ride.lua:152, 533), mais **le ré-appliquer à chaque tick** de vol.
   - **Ne jamais** utiliser `sendPlayerExtraInfo`, `setGodMod(…, true)`, `teleportTo` (il arrondit à la
     case) ni `TeleportPacket`.
2. **Vitesse.** Garder au plus 15 cases/s à l'horizontale (aujourd'hui 7 et 12,6 : OK).
   - À la montée en selle, le joueur doit déjà être près du dragon (posé) : pas de saut de plus de 20 cases
     en une seconde.
   - En descente rapide, rien à craindre : z n'est pas contrôlé.
3. **Rendre le cavalier visible chez les autres (le point critique, ⏳ à tester en priorité).** Sur
   **chaque client**, pour chaque joueur distant monté sur un dragon connu (état du dragon reçu, voir R1) :
   - a) Dans `OnTick`, **créer les cases manquantes** au niveau `floor(z_selle)` sur 3×3 autour de la selle,
     et pour le siège passager.
     - Utiliser `getCell():createNewGridSquare(x, y, z, true)` seulement quand `getGridSquare` renvoie nil.
       C'est le même appel que vanilla `server/BuildingObjects/ISBuildingObject.lua:111`.
     - Le chunk doit être chargé, sinon l'appel renvoie nil (`IsoCell.createNewGridSquare@94-97`).
     - Sinon `PlayerPacket.processClient` retire le joueur du monde.
     - Effets de bord à surveiller ⏳ : coût de rendu et d'éclairage des niveaux en plus, cases à couper
       (cutaway), chute de la copie distante.
   - b) **Épingler aussi la copie distante** dans `OnTick` : `setX/Y/Z` + `setLast*` exactes,
     `setFallTime(0)`, `setLastFallSpeed(0)`, `setbFalling(false)`, direction du dragon. Cela corrige le z
     entier, le retard de 200 ms et l'absence de téléportation en état assis.
   - c) Poser `setVariable("DBL_Riding", true)` sur la copie distante. Sur un joueur non local, l'appel ne
     part pas sur le réseau : c'est voulu.
     - En complément optionnel : `addVariableToSyncList("DBL_Riding")` au chargement, et
       `setVariable("DBL_Riding", false)` au lieu de `clearVariable` (DBL_Ride.lua:76, 571).
4. **Lua serveur** (`media/lua/server`, protégé par `isServer()`).
   - Tenir la liste des montés grâce aux commandes client (`sendClientCommand`, voir R1).
   - Dans `Events.OnTick`, remettre `setFallTime(0)`, `setLastFallSpeed(0)` et `setbFalling(false)` sur
     leurs copies serveur. Cela évite les dégâts de chute calculés par le serveur au ras des bâtiments (§3).
   - À la descente de selle **en l'air**, la chute redevient normale : le mod doit poser le dragon avant de
     libérer qui que ce soit, ce qu'il fait déjà au-dessus des toits en pente.
5. **Passager.** Son client applique les points 1 et 3 avec le siège 2. Le serveur et les observateurs le
   traitent comme le cavalier.
6. **Options serveur.**
   - **Rien à changer** pour jouer : les défauts conviennent (Speed kick à 20 cases/s, NoClip désactivé).
   - **Recommander dans le README** de laisser `AntiCheatNoClip=4`. Activé, même en « log », il renvoie en
     arrière le monté près du sol et des toits.
   - Pendant le développement sur un serveur dédié, mettre `AntiCheatSpeed=3` (log) pour voir les
     déclenchements sans être expulsé.

## Comment tester en multijoueur

- **Seul, sur un seul Mac, avec « Héberger » (Host) depuis le menu.** Oui, c'est possible :
  `CoopMaster.launchServer` lance un **serveur séparé** (une autre JVM avec `-coop`), auquel ton client se
  connecte. Le Lua serveur et `isClient()` sont vrais comme en vrai MP.
  - Limites :
    - tu es **admin** (`-adminusername`), donc exempté de Speed, NoClip et des kicks ;
    - l'anti-triche est **éteint** sauf si le jeu est lancé avec `-anti-cheats` ;
    - en `-debug`, le serveur reçoit `-Ddebug` et ne fait que journaliser.
  - Cela teste le vol, le noclip forcé, le Lua serveur et l'absence de dégâts de chute. **Cela ne teste pas
    ce que voient les autres.**
- **Écran partagé dans la partie hébergée.** L'option `AllowCoop` est vraie par défaut
  (`ServerOptions.<init>@1179`). Un 2ᵉ joueur à la manette sur le même client permet de tester le passager et
  le siège 2. Mais les deux joueurs sont **locaux** au même client : le rendu d'un joueur distant n'est pas
  testé.
- **Pour voir un joueur distant (indispensable pour le point 3), il faut deux clients.**
  - Le plus simple : un 2ᵉ ordinateur sur le réseau local qui rejoint ta partie hébergée.
  - Sinon, sur le même Mac ⏳ (non vérifié : Steam n'accepte qu'une instance, et il faut 2 fois la mémoire) :
    lancer un serveur dédié non-Steam avec `StartServer.command` (dans le dossier du jeu,
    `-Dzomboid.steam=0` ; il faut un `java` dans le PATH ou le JRE du jeu), puis deux instances du jeu en
    `-nosteam` (par exemple `open -n "Project Zomboid.app" --args -nosteam`).
- **Pour exercer l'anti-triche.** Utiliser un serveur dédié, ou un Host avec le jeu lancé en
  `-anti-cheats`. Le 2ᵉ joueur garde le rôle « user », et le serveur ne doit pas être en debug.
  - Chercher `Anti-cheat="` dans `~/Zomboid/server-console.txt` (dédié). Pour le Host, le nom du fichier est
    ⏳ à confirmer ; `GameServer` écrit `server-console.txt`.
- **À vérifier en jeu, par ordre d'importance :**
  1. L'observateur voit le cavalier au-dessus d'un champ à z ≥ 1, ou il disparaît (§2).
  2. Le cavalier est à la bonne hauteur et pas 0,8 niveau trop bas (z entier).
  3. La pose est celle du mod (`DBL_Riding`) et non l'assis vanilla.
  4. Pas de dégâts de chute après 2 minutes de vol à z 1–2 le long des maisons (copie serveur).
  5. Pas de kick après 5 minutes avec la touche de course, joueur « user », anti-triche actif.
  6. Le passager reste sur le siège 2 et ne glisse pas.
  7. Un `/noclip` d'admin ou un changement de rôle en plein vol ne fait pas tomber le cavalier
     (ré-application du noclip).
