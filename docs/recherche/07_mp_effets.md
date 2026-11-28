# R3 — Effets en multijoueur B42.22 : feu, zombies, dégâts, sons, objets

Jeu étudié : 42.22.2 (projectzomboid.jar + media/lua), Umbrella B42.22.0, deux mods Workshop lus sans être lancés.
Méthode : classes extraites dans `dossier de travail (non versionné)/mp_fx/all/`, bytecode lu avec `disasm.py` (+ petits scripts
`mp_fx_tool.py`, `mp_fx_raw.py` pour les octets bruts, `mp_fx_ann.py` pour les annotations `@PacketSetting`).
Notation : « ✔ » = vérifié dans le code. « ⏳ » = non vérifié (déduction, ou à tester en jeu).

Base commune à tout le rapport : **`PacketSetting.HandlingType`** a les constantes None=0, Server=1, Client=2,
ClientLoading=4, All=7 (ConstantValue des champs de `PacketSetting$HandlingType`). `PacketTypes$PacketType.onServerPacket`
fait `handlingType & 1` puis `ifeq → return` (offsets 52-57). **Le serveur ignore donc tout paquet dont le handlingType
est 2 (« Client » seul).** ✔

---------------------------------------------------------------------------------------------------------------------

## 1. Vrais feux en MP

### 1.1 Un client ne peut pas allumer de feu
- **`IsoFireManager.StartFire(cell, sq, bool, int)`**, à 4 arguments, est la variante appelée par le mod
  (DBL_Ride.lua:345). Octets bruts : `getstatic GameClient.client ; ifeq +4 ; return`. **Sur un client, elle sort sans
  rien faire et sans message.** Ailleurs, elle appelle la variante à 5 arguments avec life=0. ✔
- **`StartFire(cell, sq, bool, int, int)`**, à 5 arguments : si `CanAddFire` est faux → return. Si `GameClient.client`,
  elle affiche `DebugType.General.warn("The StartFire function was called on Client")` puis fait `return` (octet 65 = b1).
  Sinon, elle fait dans l'ordre :
  1. `new IsoFire` ;
  2. **si `GameServer.server`**, `INetworkPacket.sendToRelative(PacketType.StartFire, x, y, …)` envoie le feu aux
     clients proches de la case ;
  3. `IsoFireManager.Add`, `sq.getObjects().add` ;
  4. une fois sur 5, `WorldSoundManager.addSound(…, 20, 20)`, le bruit qui attire les zombies. ✔
- **`StartFirePacket`** porte `@PacketSetting(handlingType=2)` : le serveur rejette un StartFire envoyé par un client.
  `processClient` crée l'IsoFire chez le client et copie `spreadDelay` et `numFlameParticles`. Sa méthode
  `isConsistent` exige que la case existe et que **life ≤ 3000** (`sipush 3000 ; if_icmpgt`). ✔
- Le mod Workshop 3745718141, fichier `Explosives/42/media/lua/server/ExplosivesServer.lua:51-66`, dit la même chose
  dans un commentaire : « confirmed via M14TH3Grenade not igniting fires in MP ». Ce mod rallume donc le feu côté
  serveur avec `IsoFireManager.StartFire(getCell(), square, true, 100, 500)`, sur une commande que le client envoie
  par `sendClientCommand(getPlayer(), "Explosives", "TriggerExplosion", {…})` (`client/GrenadeBallistics.lua:529-536`). ✔

### 1.2 Comment le jeu de base allume un feu en MP
- **Outil de debug « feu »** :
  - côté client, `client/DebugUIs/BrushTool/FireBrushUI.lua:261` appelle
    `sendClientCommand(self.player, 'object', 'addFireOnSquare', args)` ;
  - côté serveur, `server/ClientCommands.lua:10-17` vérifie la capacité `UseBrushToolManager`, puis appelle
    `IsoFireManager.StartFire(getCell(), sq, true, 100, 500)` ;
  - l'aiguillage des commandes est en `:1346-1357` (`Events.OnClientCommand`) et le fichier commence par
    `if isClient() then return end` (`:1`). ✔
- **Feu de camp** : `server/Camping/SCampfireSystem.lua:122,127` appelle `StartFire(…, 100, 500)` côté serveur seulement. ✔
- **Molotov** :
  - `IsoMolotovCocktail.Explode` sort tout de suite sur un client (`GameClient.client → return`, offset 40).
  - Sur le serveur, elle crée un `IsoTrap`, envoie `PacketType.AddExplosiveTrap` à tous (`sendToAll`) et appelle
    `IsoTrap.triggerExplosion`.
  - `IsoTrap.drawCircleExplosion` appelle `IsoFireManager.StartFire` et `IsoGridSquare.Burn` ; la branche
    « explosion » est gardée par `GameClient.client`. ✔
- Conclusion : **un mod peut faire exactement la même chose.** Le client envoie sa propre commande avec
  `sendClientCommand(player, "DBL", "burn", {...})`. Un fichier `media/lua/server/…`, qui commence par
  `if isClient() then return end`, la reçoit dans `Events.OnClientCommand` et y appelle `IsoFireManager.StartFire`. ✔
  - En solo, `sendClientCommand` passe par `SinglePlayerClient.sendClientCommand`, puis par
    `SinglePlayerServer.receiveClientCommand` : l'évènement OnClientCommand se déclenche aussi en solo. ✔
    (`LuaManager$GlobalObject.sendClientCommand` : branche `SinglePlayerClient`, offset 75.)
  - Sur le serveur, ce même appel déclenche directement `OnClientCommand` (offsets 0-13). ✔

### 1.3 Le feu du serveur se propage et brûle pour tout le monde
- **Propagation** : `IsoFire.Spread` commence par `GameClient.client → return`, puis exige l'option de bac à sable
  `SandboxOptions.fireSpread`. La propagation n'a donc lieu que sur le serveur. Chaque nouvelle case passe par
  `StartFire` côté serveur, donc par un paquet StartFire vers les clients proches. ✔
- **Dégâts** :
  - `IsoFire.updateFromTimer` appelle `square.Burn()`. Sur le client, cet appel ne fait rien :
    `IsoGridSquare.BurnWalls(ZZ)` commence par `GameClient.client → return` (octets 0-6).
  - Sur le serveur, `BurnWalls` retire les objets brûlés avec `GameServer.RemoveItemFromMap` (une dizaine d'appels),
    remplace les sprites avec `IsoObject.sendObjectChange(IsoObjectChange.REPLACE_WITH)` et
    `transmitUpdatedSpriteToClients`, et joue le son avec `GameServer.PlayWorldSoundServer`.
  - Résultat : murs, toits, sols, clôtures et arbres brûlés sont répliqués sur tous les clients. ✔
- **Affichage et son** :
  - `IsoFire.update` appelle `IsoFireManager.updateSound` seulement `if !GameServer.server` : chaque client fait
    crépiter ses copies de feux.
  - Les clients simulent leurs copies avec les mêmes life/spreadDelay, reçus par le paquet. ✔
- **Le serveur doit avoir la case chargée.** `getCell():getGridSquare(x,y,z)` est utilisé tel quel côté serveur par
  ClientCommands.lua:15 ; si la case est nil, il faut l'ignorer. ✔ (Seules les cases proches des joueurs existent sur
  le serveur ⏳.)

### 1.4 Options qui empêchent le feu
- **Option serveur `NoFire`** :
  - `IsoFire.CanAddFire(sq, Z, Z)` renvoie false si `(server || client) && ServerOptions.noFire` ;
  - `IsoGridSquare.Burn(Z)` sort dans le même cas.
  - Info-bulle de l'option : « All forms of fire are disabled - except for campfires » (UI.json:1213). ✔
- **Option serveur `SafehouseAllowFire`** : en MP, `CanAddFire` renvoie false si la case est dans une safehouse
  (`SafeHouse.getSafeHouse`) et que l'option est fausse (UI.json:1263). ✔
- **Option de bac à sable `FireSpread`** : elle empêche la propagation (`IsoFire.Spread`, `SpreadFireMP`), pas
  l'allumage. ✔
- Seules ces deux options serveur (`NoFire`, `SafehouseAllowFire`) existent dans `ServerOptions.class`. ✔
- Comme `CanAddFire` respecte déjà ces options, le pré-filtre du client (DBL_Ride.lua:294) reste juste en MP.

---------------------------------------------------------------------------------------------------------------------

## 2. Zombies en feu en MP

### 2.1 Qui contrôle un zombie en 42.22
- **`NetworkZombieManager.updateAuth`**, exécuté sur le serveur seulement, choisit le « propriétaire » du zombie, une
  connexion client, dans cet ordre :
  1. la connexion du joueur qui l'agrippe (`getWrappedGrappleable().getGrappledBy`) ;
  2. celle de sa cible (`IsoZombie.target`, `getConnectionFromPlayer`) ;
  3. le joueur pertinent le plus proche (`getRelevantAndDistance`), avec une hystérésis de ×1,618 (`ldc 1.6180340051651`).
  - Le transfert se fait par `moveZombie` → `setOwner`/`setOwnerPlayer`.
  - L'option debug `SwitchZombiesOwnershipEachUpdate` existe aussi. ✔
- Le client propriétaire simule le zombie. Pour les autres clients, le zombie est distant : `IsoZombie.isRemoteZombie()`
  renvoie `isRemote()`. Cette méthode est exposée en Lua (Umbrella IsoZombie.lua:342), comme `getOnlineID`, `getOwner`
  et `getOwnerPlayer`. ✔

### 2.2 `SetOnFire()` sur un zombie qu'on ne contrôle pas : annulé
- `IsoGameCharacter.SetOnFire` ne contient aucun code réseau : il appelle `setOnFire(true)`, attache l'animation
  « Fire », appelle `AddBurningCharacter`, brûle une partie du corps et lance le son `BurningFlesh`. ✔
- L'état « en feu » voyage dans le drapeau `NetworkZombieVariables$Flag.IsOnFire`.
  - `getBooleanVariables` le lit dans `isOnFire()`, au moment où le propriétaire écrit son paquet
    (`NetworkZombieAI.set(ZombiePacket)`).
  - `setBooleanVariables` est appelé à chaque paquet reçu (`NetworkZombieSimulator.parseZombie` et
    `NetworkZombieAI.parse`, sur le serveur comme sur les clients). Il fait :
    `if has(IsOnFire) SetOnFire() else StopBurning()` (offsets 67-84). ✔
- Donc **un client non propriétaire qui appelle `z:SetOnFire()` voit le feu disparaître au paquet suivant** : le
  propriétaire envoie IsOnFire=false, ce qui provoque `StopBurning`. ✔
  - Entre-temps, ce client ne fait aucun dégât : `ReduceHealthWhenBurning` sort si `GameClient.client && zombie &&
    isRemoteZombie()` (offsets 20-47). ✔
- **Chez le propriétaire, ça marche et c'est diffusé** : son `SetOnFire` part dans IsOnFire, le serveur l'applique
  puis le renvoie aux autres clients, qui appellent `SetOnFire` sur leur copie (animation et son locaux). Les dégâts sont
  faits par le propriétaire. ✔ (En jeu ⏳.)

### 2.3 Comment le jeu de base brûle les zombies
Le feu est d'abord allumé sur le serveur ; le paquet StartFire met une IsoFire et le drapeau `burning` sur la case chez
chaque client. Ensuite `IsoGameCharacter.FireCheck`, sur un client, ignore les zombies distants (`isRemoteZombie`,
offsets 22-49). Un zombie local (`isLocal`) sur une case `burning` reçoit `SetOnFire`, avec un tirage aléatoire
(`Rand.Next(Rand.AdjustForFramerate(70))`). **C'est donc toujours le client propriétaire qui enflamme le zombie.** ✔

### 2.4 La propagation par les personnages se fait sur le serveur
- `IsoGameCharacter.SpreadFire`, la version solo, sort si `server || client`. ✔
- En MP, c'est `SpreadFireMP` (`onFire && GameServer.server && fireSpread`) qui est appelé par `IsoFireManager.Update`
  pour chaque `charactersOnFire` (référence de méthode). Le serveur inscrit le zombie dans cette liste
  (`setOnFire(Z)` : `if GameServer.server → addCharacterOnFire`) quand il reçoit IsOnFire. Il appelle alors
  `StartFire(…, 80)` avec la probabilité `fireSpreadProbability` sur 3000. ✔
- **`fireSpreadProbability` (6 par défaut, `IsoGameCharacter.<init>` : `bipush 6`) n'est pas synchronisé** : seule
  `IsoGameCharacter.class` contient ce nom. ✔
- Les appels `z:setFireSpreadProbability(0)` faits par le mod sur le client (DBL_Ride.lua:242, DBL_Fire.lua:327) **sont
  donc sans effet en MP.** Un zombie brûlé par le souffle peut allumer des feux de broussailles côté serveur, sauf si
  le serveur met aussi la valeur 0 sur sa copie. (Parcourir `getCell():getZombieList()` sur le serveur ⏳ : aucun exemple
  dans le Lua de base.)

### 2.5 Méthode fiable pour un mod
Le souffle est diffusé à tous les clients proches. **Chaque client enflamme les zombies du cône qu'il contrôle**
(`not z:isRemoteZombie()`), avec le même calcul que `Ride.breathe`. Le client du cavalier peut le faire tout de suite
pour les siens. Autre voie, plus lente et plus aléatoire : se contenter des vrais feux du serveur sous les zombies
(section 2.3). Un `SetOnFire` lancé par le serveur serait lui aussi écrasé par le prochain paquet du propriétaire. ✔

---------------------------------------------------------------------------------------------------------------------

## 3. Blesser un autre joueur

### 3.1 En 42.22, le serveur fait autorité sur le BodyDamage des joueurs ✔
- **Envoi périodique** : `NetworkPlayerManager.update`, sur le serveur seulement, appelle pour chaque joueur
  connecté :
  - `NetworkPlayerAI.syncDamage` toutes les 2000 ms ;
  - `syncStats` toutes les 1000 ms ;
  - `syncHealth` toutes les 500 ms.
  Ces délais sont les constantes long #106, #111 et #113, lues par `<clinit>` dans cet ordre. ✔
- **Contenu de `syncDamage`** : un paquet `PlayerInjuries` puis un paquet `PlayerDamage`, envoyés à la seule connexion
  de ce joueur (`INetworkPacket.send(IsoPlayer, PacketType, Object[])`). ✔
- **Réception de `PlayerDamagePacket`** (`handlingType=2`, du serveur vers le client) : `parse` appelle
  `BodyDamage.load(bb)`. **Le BodyDamage du client est remplacé en entier.** ✔
- **Réception de `PlayerHealthPacket`** (handlingType=2) : `parse` appelle `BodyPart.SetHealth` pour chaque partie,
  puis `calculateOverallHealth`. ✔
- **Aucune voie du client vers le serveur** :
  - `PlayerDamage`, `BodyPartSync`, `PlayerInjuries` et `PlayerHealth` ont tous `handlingType=2` ;
  - les setters de `BodyPart` (`setCut(ZZ)`, `setScratched(ZZ)`, `setBurned()`, `AddDamage`) ne contiennent aucun code
    réseau.
- ⇒ **Des blessures posées par le client (code actuel DBL_World.lua:158-178) disparaissent en moins de 2 s en MP.**
  (En jeu ⏳.)

### 3.2 Comment le jeu de base blesse un joueur en MP
- **Morsure ou griffure de zombie** : `ZombieHitPlayerPacket` (handlingType=3) appelle `Bite.process`. Sur le serveur,
  `getBodyDamage().AddRandomDamageFromZombie(…)` s'exécute, puis `if GameServer.server` appelle `syncDamage()` et
  `syncVisuals` (`BodyDamage.AddRandomDamageFromZombie` offsets 2090-2111). ✔
- **Éclats de verre** : `PlayerSteppedOnGlassPacket.processServer` applique
  `BodyPart.generateDeepShardWound` côté serveur, puis envoie `PacketType.PlayerDamage`. ✔
- **Fonctions Lua côté serveur** :
  - `sendDamage(player)` : `if GameServer.server`, elle envoie `PlayerDamage` au joueur ;
  - `syncBodyPart(part, masque)` : `if GameServer.server`, elle envoie `BodyPartSync` (`LuaManager$GlobalObject`).
  - Les deux sont exposées en Lua (Umbrella `__global.lua:2474` et `:3002`). ✔
- **Exemples dans le Lua de base** :
  - `shared/TimedActions/ISSmashWindow.lua:47-56` : `if isServer()`, appel de `setScratchedWindow()` puis
    `sendDamage(self.character)` ;
  - `server/ClientCommands.lua:491-635` (`applyHealthCheat`), sur un joueur obtenu par
    `getPlayerByOnlineID(args.id)` (`:638-643`) : `bodyPart:setCut(true)` (`:624`),
    `setScratched(true, false)` (`:616`), `setBurnTime(50)` (`:557`), puis `syncBodyPart(bodyPart, 0xFFFFFFFFFFF)`
    (`:635`). ✔

### 3.3 Renversement : sur le client de la victime, puis répliqué
- `BumpedState` est construit avec `State(true, true, false, false)`, ce qui donne `isSyncOnEnter` et `isSyncOnExit`.
- `StateManager.enterState` envoie alors un `StatePacket` (handlingType=3) pour un personnage local.
- `BumpedState.setParams` range `BUMP_TYPE`, `BUMP_FALL_TYPE` et `BUMP_FALL` à l'entrée quand le personnage est local,
  et les réapplique (`setBumpType`, `setBumpFall`…) quand il est distant. ✔
- ⇒ `setBumpType("stagger")` et les variables Bump, posés **par le client de la victime**, sont vus par les autres
  (en jeu ⏳).
- Le serveur ne fait pas tourner les animations ; il ne peut pas renverser un joueur lui-même. ⏳
- `setVariable` n'envoie un `VariableSync` que pour les variables inscrites dans `VariableSyncPacket.syncedVariables`
  (`IsoGameCharacter.setVariable(String,Z)`, offsets 15-70). Il ne faut pas compter dessus pour BumpFall : c'est l'état
  qui est synchronisé. ✔
- Le flag « en feu » du joueur est synchronisé de la même façon (`NetworkPlayerVariables$Flags.isOnFire` →
  `IsoPlayer.SetOnFire`). ✔

### 3.4 Méthode recommandée
1. Le **serveur** décide de l'attaque : dragons sauvages simulés sur le serveur, victime exposée, pas dragonnier
   (lecture du trait côté serveur ⏳).
2. Il applique les blessures sur **son** IsoPlayer : `part:AddDamage`, `setCut(true, true)`, `setScratched(true, true)`,
   `setBurned()`.
3. Il appelle `sendDamage(victime)`, ou `syncBodyPart(part, 0xFFFFFFFFFFF)` pour chaque partie touchée.
4. Il envoie `sendServerCommand(victime, "DBL", "struck", {kind, dragonId, parts})`. Le client de la victime fait alors
   le renversement, le texte HaloText et le jet de flammes suivi.
5. Il envoie un message d'effet aux autres joueurs proches (sons et flammes).

---------------------------------------------------------------------------------------------------------------------

## 4. Sons entendus par tous

### 4.1 `getFreeEmitter(x,y,z):playSound(name)` sur un client **est déjà relayé**
Octets bruts de `FMODSoundEmitter.playSound(String)` :
```
if (GameClient.client) {
  if (parent instanceof IsoMovingObject) { if !(IsoPlayer && isInvisible()) INetworkPacket.send(PlaySound, name, (byte)0, parent) }
  else GameClient.instance.PlayWorldSound(name, floor(x), floor(y), (byte)floor(z));   // émetteur libre : parent == null
}
if (GameServer.server) return 0;      // sur le serveur : ni son, ni envoi
return playSoundImpl(name, null);
```
✔ Les classes résolues sont `IsoMovingObject` (cp 0xf5), `IsoPlayer` (0xf7) et `GameClient.PlayWorldSound` (0x11b).
- `GameClient.PlayWorldSound` envoie un `PlayWorldSoundPacket` (handlingType=3) au serveur.
- `PlayWorldSoundPacket.processServer` le renvoie à toute connexion **autre que l'émetteur**, pleinement connectée, qui
  passe `RelevantTo(x, y, portée)`. La portée vaut max(70, `distanceMax` des clips du son)
  (`bipush 70`, `Math.max`, `iload_3 i2f`). ✔
- Les autres clients le jouent avec `SoundManager.PlayWorldSoundImpl(name, false, x, y, z, …, 20.0, …)`
  (`processClient`). ✔
- ⇒ L'appel actuel `DBL.playAt` (DBL_Core.lua:164-171) **s'entend déjà chez les voisins en MP**, mais :
  - c'est un son ponctuel, à une position fixe ;
  - il ne suit pas le dragon et ne peut pas être arrêté à distance ;
  - **il double** si chaque client rejoue aussi le son depuis l'état synchronisé.
- `stopSound(J)`, `stopSoundByName`, `playSoundImpl(*)` et `playClip` sont locaux. `stopSound(JZ)` et
  `stopOrTriggerSound` envoient un `StopSound`. ✔

### 4.2 Les autres moyens
- **`playServerSound(name, sq)`** (fonction Lua globale, serveur) appelle
  `GameServer.PlayWorldSoundServer(name, false, sq, 0.2, 5.0, 1.1, true)`, puis `PlayWorldSound(name, sq, 5.0, -1)`.
  L'envoi se fait à `RelevantTo(x, y, rayon×2)` (`fload_2 ; fconst_2 ; fmul`), **soit 10 cases** : trop peu pour un
  rugissement. ✔ `GameServer` n'est pas exposé en Lua (aucun fichier Umbrella) : impossible de choisir un autre rayon. ✔
- **`addSound(src, x, y, z, rayon, volume)`** ne fait pas de son. C'est le bruit qui attire les zombies, et il est
  synchronisé : `WorldSoundManager.addSound` appelle `GameClient.sendWorldSound` sur un client et
  `GameServer.sendWorldSound` sur le serveur. ✔
- **Lecture locale seulement** :
  - `emitter:playSoundImpl(name, false, nil)` : surcharge à 3 arguments, marquée « deprecated », qui appelle
    `playSoundImpl(name, parent)`. Son arité est unique, ce qui évite l'ambiguïté de Kahlua sur `nil` entre
    `(String, IsoGridSquare)` et `(String, IsoObject)` ⏳.
  - Ou `emitter:playClip(clip, nil)`, comme le fait Project Arcade.
  - Ni l'une ni l'autre n'envoie rien sur le réseau. ✔
- **Mod Project Arcade (3645980077)** :
  - `server/ProjectArcade_WorldSoundsServer.lua:34-42` renvoie le son à tous les autres joueurs par
    `sendServerCommand(p, …)`, et `:45-46` ajoute le bruit avec `addSound(nil, …)` ;
  - `client/ProjectArcade_WorldSoundsClient.lua:44-60` le joue chez chacun en local avec
    `getFreeEmitter():playClip(clip, nil)`.
  - C'est le modèle à suivre. ✔

### 4.3 Recommandation pour les sons
Les ailes, rugissements, griffes et souffles suivent l'état du dragon, déjà synchronisé. **Chaque client les joue en
local** à partir de cet état et des évènements reçus (décollage, plongée, souffle, attaque) :
- avec `playSoundImpl(name, false, nil)` sur un émetteur que le client garde ;
- en déplaçant l'émetteur avec `setPos` à chaque tick pour les ailes ;
- l'atténuation est celle de FMOD (`distanceMax` du script de son).

**Il ne faut plus utiliser `emitter:playSound` en MP** (relais, donc double son). Pour attirer les zombies avec un
rugissement, il suffit d'appeler `addSound(…)` une seule fois, sur le serveur.

---------------------------------------------------------------------------------------------------------------------

## 5. Objets IsoObject créés par le client

### 5.1 Les feux « permanents » cosmétiques (DBL_Fire.lua:255-259 et 223)
- **`sq:AddTileObject(f)`** appelle `AddTileObject(obj, -1)`, qui fait `objects.add(obj)` (ajout **en fin de liste**),
  puis `addToWorld`. Aucun code réseau. ✔
- **`transmitAddObjectToSquare`** n'envoie quelque chose que sur le serveur (`transmitCompleteItemToClients`, qui est
  `if GameServer.server` → `sendToRelative(AddItemToMap)`). ✔
- **`AddObjectToMapPacket`** demande la capacité `AddItem` : un joueur ordinaire ne peut pas ajouter d'objet pour tout
  le monde (rôles par défaut ⏳). ✔
- **`sq:transmitRemoveItemFromSquare(o)` sur un client** : la méthode n'a de branche réseau que sur le serveur
  (`GameServer.RemoveItemFromMap`). Sur un client, elle fait seulement `RemoveTileObject` en local. De plus,
  `RemoveItemFromSquarePacket` a handlingType=2 : le serveur rejetterait une suppression venue d'un client. ✔
- ⇒ En MP, ces IsoFire **n'existent que chez le cavalier** : invisibles pour les autres et inconnues du serveur, qui ne
  les sauvegarde donc pas. Les clients MP n'écrivent pas la carte ⏳.
- **Risques** :
  1. **Décalage d'index.** Le serveur désigne les objets par (x, y, z, index) : `RemoveItemFromSquarePacket.set` lit
     `getObjectIndex`, et `processClient` fait `getObjects().get(index)`. Un objet local en plus peut faire viser le
     mauvais objet par la suite (ObjectChange, RemoveItemFromSquare…). ⏳
  2. **Drapeau `burning` local.** Il fait réagir `FireCheck` : le joueur local et les zombies de ce client peuvent
     prendre feu. Cet état est ensuite synchronisé (IsOnFire), et le serveur peut alors propager le feu avec une
     probabilité de 6 par défaut (section 2.4).
- ⇒ **À ne pas créer en MP** (`if isClient()`). Les flammes 2D et les lumières suffisent pour l'image.
- Si on les veut chez tout le monde, il faut le modèle du feu de camp, **côté serveur** :
  - `server/Camping/SCampfireGlobalObject.lua:119-121` : `IsoFire.new(getCell(), square)` + `square:AddTileObject` ;
  - `:300` : `fireObj:transmitCompleteItemToClients()` ;
  - `:130-131` pour l'enlever : `square:transmitRemoveItemFromSquare(fireObj)` +
    `getProperties():unset(IsoFlagType.burning)`.
  - Le nettoyage avant sauvegarde (modData `DBL_fire`, liste des feux en attente) devrait alors tourner sur le serveur. ✔

### 5.2 Lumières `IsoLightSource`
- Elles sont locales au client : `IsoCell.getLamppostPositions()` et le moteur d'éclairage n'existent que côté rendu.
- Le jeu de base fait pareil pour ses feux. `IsoFire.update` ne crée sa `lightSource` (`IsoCell.addLamppost`) que si
  `!GameServer.server` (offsets 197-280) : chaque client allume sa propre lumière. ✔
- ⇒ C'est correct. Chaque client crée ses lumières à partir de l'évènement de souffle qu'il reçoit, et on n'en crée
  jamais sur le serveur. Les flammes 2D de `OnPreUIDraw` sont dans le même cas.

---------------------------------------------------------------------------------------------------------------------

## 6. Recommandations pour Dragon Bloodline 0.3

| Effet | Qui l'exécute | Commandes |
|---|---|---|
| Décision du souffle (touche, délai entre deux souffles) | client du cavalier, **validé par le serveur** | C→S `DBL/breath {id, x,y,z, hx,hy, reach, alt}` |
| Flammes 2D, lumières, sons du souffle | **chaque client**, en local (le cavalier tout de suite) | S→clients proches (sauf l'émetteur) `DBL/breathFx {même contenu}` |
| Zombies en feu | **chaque client** pour ses zombies du cône (`not z:isRemoteZombie()`) ; serveur : `setFireSpreadProbability(0)` sur sa copie ⏳ | contenu dans `breathFx` |
| Vrais feux (toits, pièces, arbres, murs, herbe) | **serveur** : contrôles (cavalier valide, distance au dragon ≤ portée, ≤ 4 cibles, délai, `BreathBurns`), file d'attente OnTick avec le délai du jet, `IsoFireManager.StartFire(getCell(), sq, true, 100, 500)` (life ≤ 3000) | C→S `DBL/burn {targets={x,y,z,kind,delay}}` (le client choisit, car il connaît la carte) ; puis paquets StartFire, RemoveItemFromMap et ObjectChange envoyés par le jeu |
| Feux « permanents » cosmétiques | **rien en MP** (`isClient()`) ; sinon serveur : `AddTileObject` + `transmitCompleteItemToClients`, retrait par `transmitRemoveItemFromSquare` | — |
| Attaque d'un dragon sauvage : choix de la cible | **serveur** (dragons sauvages simulés sur le serveur) | — |
| Blessures (griffes, brûlures) | **serveur** : `AddDamage`, `setCut/setScratched(true,true)`, `setBurned()` sur son IsoPlayer, puis `sendDamage(victime)` | — |
| Renversement, HaloText, jet sur la victime | **client de la victime** | S→victime `DBL/struck {kind, dragonId, parts}` |
| Son et flammes de l'attaque chez les témoins | chaque client proche, en local | S→clients proches `DBL/strikeFx {dragonId, x,y,z, kind}` |
| Ailes, rugissements, griffes, appel | **chaque client** depuis l'état synchronisé, `playSoundImpl(name,false,nil)` | aucune (état et évènements) |
| Bruit qui attire les zombies | **serveur** : `addSound(nil, x,y,z, rayon, vol)` | — |
| Solo | même code : `sendClientCommand` → OnClientCommand fonctionne ; **`sendServerCommand` ne fait rien hors serveur** → appeler directement le gestionnaire du client | — |

---------------------------------------------------------------------------------------------------------------------

## Pièges

1. **`StartFire` à 4 arguments ne dit rien sur un client** : pas de message, il ne se passe juste rien. Seule la
   version à 5 arguments affiche l'avertissement « called on Client ». Un test MP sans feu n'affiche donc aucune erreur. ✔
2. **Un paquet StartFire envoyé par un client est rejeté** (handlingType=2), comme RemoveItemFromSquare, PlayerDamage
   et BodyPartSync. ✔
3. **`setFireSpreadProbability` n'est pas transmis** : seul le serveur (`SpreadFireMP`, 6 sur 3000 par défaut) décide
   si un zombie ou un joueur en feu allume le sol. ✔
4. **`SetOnFire` sur un zombie distant est annulé** par le paquet suivant de son propriétaire (`StopBurning`). Le
   propriétaire peut changer entre l'envoi et la réception : il faut tester `isRemoteZombie()` à la réception. ✔
5. **Les blessures posées par le client sont écrasées** par `BodyDamage.load` au plus tard après 2 s. ✔
6. **`emitter:playSound` sur un émetteur libre est relayé** aux joueurs à moins de 70 cases au moins. Si chaque client
   rejoue aussi le son depuis l'état, il est doublé. Sur le serveur, cet appel renvoie 0 sans son. ✔
7. **`playServerSound` ne porte qu'à 10 cases.** ✔
8. **Des objets locaux ajoutés en fin de liste** peuvent décaler les index utilisés par les paquets du serveur. ⏳
9. **`sendServerCommand` ne fait rien hors du serveur** (`GameServer.server` → `return`, octets bruts) : en solo, le
   gestionnaire du serveur doit appeler directement le code du client. ✔
10. **Toute commande d'un client peut être forgée** : le serveur doit tout vérifier (le joueur monte bien ce dragon,
    distance, nombre de cibles, délai, `NoFire`, `SafehouseAllowFire`). ✔ (principe ; les contrôles du jeu de base
    sont les capacités, ClientCommands.lua:11)
11. **Le serveur n'a que les cases chargées** : `getGridSquare` peut renvoyer nil ; `CanAddFire` respecte les options. ✔
12. **Le serveur ne peut pas jouer l'animation d'un joueur** : le renversement se fait toujours chez la victime. ⏳

Source de contexte (pas pour les détails de l'API) : annonce de l'arrivée du MP en B42,
https://projectzomboid.com/blog/news/2025/12/unstable-42-mp-released/
