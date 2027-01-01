# Sources, outils et droits

Tout ce sur quoi le mod s'appuie. Quand les sources se contredisent, c'est le code du jeu qui a raison. Ce document
reprend la section « Sources et outils » de l'ancien README ; le résumé des crédits est dans le
[README](../README.fr.md). Les essais en jeu sont dans [essais.md](essais.md).

## Ressources de tiers incluses

Une seule : le modèle 3D du dragon.

> « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), sous licence
> Creative Commons Attribution (CC BY ; l'auteur ne donne pas de version ; version actuelle CC BY 4.0 :
> https://creativecommons.org/licenses/by/4.0/deed.fr). Modifications : nouvelle texture peinte par les
> scripts du projet sur un nouveau dépliage UV (écailles rouille, ventre ocre, ailes veinées, cornes et griffes
> couleur os, poussière et ombres cuites ; trois autres robes peintes de la même façon en 0.4.2 : noir à ventre ocre,
> gris ardoise, pie tachetée ; en 0.4.3, trois formes tirées du même modèle : massif, élancé, vieux bélier, avec os
> mis à l'échelle, cornes recourbées, crête et selle refaite ; en 0.7, maillage retravaillé dans Blender : cornes plus
> longues, crête de piques sur le cou et la queue, bords des ailes festonnés, queue en fer de lance, surface lissée par
> subdivision puis allégée de moitié, ombres et relief cuits dans Blender), normales lissées, re-posé (ailes basses
> au repos, mouvements de queue et de cou ajoutés), selle ajoutée, chaque image des animations figée en modèle 3D immobile (.glb) et rendue en
> images 2D, icône, affiche et aperçu.

Phrase de la page de l'auteur (relue le 2026-11-28) : « You can use this file however you want as long as
you give credit :D License: Creative Commons Attribution ». Fichier d'origine, empreinte et date dans
`sources/bocdagla_low_poly_dragon/`. Le modèle retravaillé de la 0.7 (maillage et cartes cuites, même licence CC BY
4.0) est dans `sources/dragon_retravaille/`, fait depuis ce fichier par `docs/outils/beau/fabriquer.py`. Le crédit est
aussi dans `CREDITS.txt` et la description Workshop (avec le lien vers la licence, depuis la 0.2.1).

Fait par le dépôt, sans ressource de tiers : la selle (`make_dragon3d.py`), les textures du feu
(`make_fire.py`, bruit procédural), les sons (synthétisés par `make_assets.py`), l'icône du trait
(dessinée pixel par pixel), les icônes du métier et des 7 objets de l'histoire (dessinées pixel par pixel par
`docs/outils/icones/`, sans image du jeu ; recherche [12](recherche/12_icones.md)), les textes de l'histoire.
Utilisés depuis le jeu sans être copiés : les flammes `Fire_02_*` / `Fire_03_*`, les sons `CampfireLight`,
`FlameTrapExplode`, `MolotovCocktailExplode`, l'animation `Bob_IdleDriving`, les modèles 3D des papiers et livres
(`LetterHandwritten1`, `SheetOfPaper`, `Diary1_Open`, `Diary2`, `Paperwork1`, `BookFancy_Hand`, `BookFancyClosed`),
les fonds de papier et les polices des imprimés (`paper_wrinkles_1.png`, `paper_stains_1.png`, `paperwrinkle.png`,
`SdfCaveat`, `SdfOldRegular`, `SdfOldBold`).

## Code du jeu (42.22.2)

| Comportement | Vérifié dans |
|---|---|
| Trait = identifiant déclaré + bloc de script, icône par `Texture =` | `media/registries.lua` du mod (`CharacterTrait.register`) ; `CharacterTraitDefinitionScript.loadCharacterTraitDefinition` |
| Métier : bloc, coût, trait donné, bonus de départ, icône | `media/scripts/generated/characters/character_professions.txt` (Vétéran : `Cost = -8`, `XPBoosts = Aiming=2;Reloading=2`) ; `CharacterProfessionDefinitionScript` ; `CharacterProfession.register` ; `media/lua/client/OptionScreens/CharacterCreationProfession.lua` (points) ; `media/lua/shared/NPCs/MainCreationMethods.lua` (description) ; `media/textures/profession_tailor.png` (icône en fichier libre) |
| Trait réservé au métier | `CharacterTraitDefinition.isFree` ; `CharacterCreationProfession.lua` (`populateTraitList`, `populateBadTraitList`, `removeTrait`) (recherche 09 § B.5) |
| Compétence de mod | `CustomPerks.init` / `parse` / `initLua` ; `GameWindow.initShared`, `Core.ResetLua`, `GameServer.doMinimumInit` ; `PerkFactory.AddPerk` (× 1,5) ; `PerkFactory$Perks.FromString` ; `media/lua/client/XpSystem/ISUI/ISCharacterInfo.lua` ; `ISSkillProgressBar.lua` ; `IsoGameCharacter$XP.savePerk` / `loadPerk` (recherche 09 § A) |
| XP donnée par le serveur, multiplicateurs | `LuaManager$GlobalObject.addXp` / `addXpNoMultiplier` ; `GameServer.addXp` ; `NetworkPlayerManager.update`, `NetworkPlayerAI.syncXp`, `PlayerXpPacket` ; `IsoGameCharacter$XP.AddXP` ; `SandboxOptions$MultiplierConfig` ; `media/lua/shared/Translate/FR/Sandbox.json` (« Utiliser le multiplicateur global ») |
| Livres de compétence | `media/lua/server/XpSystem/XPSystem_SkillBook.lua` ; `media/lua/shared/TimedActions/ISReadABook.lua` (`update`, `doHaloText`, `checkMultiplier`, `new`) ; `Literature.getMaxLevelTrained` ; `media/scripts/generated/items/literature.txt` (`BookHusbandry1`) |
| Objets à lire (imprimés) | `ISReadABook:perform` / `displayPrintMedia` ; `media/lua/client/PZAPI/ui/organisms/PrintMedia.lua` ; `ISInventoryPaneContextMenu.doPrintMediaMenu` (« Inspecter ») ; `RecipeCodeHelper.setPrintMediaInfo` ; `InventoryItem.initialiseItem` (recherche 11 § 3) |
| Objet de départ | `media/lua/shared/Items/SpawnItems.lua` (`OnNewGame`, `if isClient()`) ; `sendAddItemToContainer` (`media/lua/server/ClientCommands.lua`) |
| Butin : choix des listes, chance | `media/lua/server/Items/ProceduralDistributions.lua`, `Distributions.lua` (`min`, `max`, `forceForTiles`, `forceForZones`) ; `ItemPickerJava` (`doRollItemInternal`, `getActualSpawnChance`, `Parse`) ; `media/lua/shared/Sandbox/Apocalypse.lua` (`MementoLootNew`, `LiteratureLootNew`, `SkillBookLoot` = 0,6) |
| Conseils de l'écran de chargement | `GameLoadingState.loadQuickTipList` (recherche 11 § 3) |
| Renommer comme un animal | `media/lua/client/ISUI/Animal/ISAnimalUI.lua` (`renameAnimal`, `ISTextBox`) |
| Dragon dessiné en 3D pendant le dessin du monde | `LuaManager$GlobalObject.Render3DItem` ; `media/lua/shared/Fishing/Bobber.lua` ; `FBORenderCell.performRenderTiles` (`RenderOpaqueObjectsInWorld` avant les personnages et le brouillard) |
| Dessin d'un objet 3D, hauteur d'étage, échelle | `WorldItemModelDrawer.renderMain`, `ItemModelRenderer.renderMain` / `init`, `Core.DoPushIsoStuff`, `ModelScript.Load` (`undoCoreScale`) |
| Modèles `.glb` lus | `FileTask_LoadMesh.loadGLTF` ; exemple du jeu `media/models_X/IsoObject/stairs4.glb` |
| Chargement en arrière-plan (d'où le préchargement) | `ModelManager.loadAdditionalModel` |
| Option « Affichage des objets 3D » | `Core.isOption3DGroundItem` ; libellé `UI_optionscreen_perf_3Ditems` (`media/lua/shared/Translate/FR/UI.json`) |
| Rester en l'air | `media/lua/client/DebugUIs/ISFastTeleportMove.lua` (setZ et setLastZ dans OnTick) |
| Ordre mise à jour → OnTick → dessin | `IngameState.updateInternal` / `onTick` ; `IsoPlayer.updateInternal2` (OnPlayerUpdate avant la chute) |
| Chute et blessure à l'atterrissage | `IsoGameCharacter.updateFalling`, `shouldBeFalling`, `DoLand` |
| No-clip forcé, et seulement en debug ou multijoueur | `IsoPlayer.setNoClip(noClip, isForced)` ; `PlayerCheats.isSet` / `isCheatAllowed` |
| Multijoueur : quel code tourne où | `GameServer.doMinimumInit`, `GameLoadingState.enter` (dossiers `server/` lus partout), `CoopMaster.launchServer` (« Héberger » = autre processus), `IngameState.updateInternal` sur le serveur (`OnTick` à 10 Hz) |
| Multijoueur : messages | `sendClientCommand`, `sendServerCommand`, `OnClientCommand`, `OnServerCommand` (`LuaManager$GlobalObject`, `GameClient`, `GameServer`), `TableNetworkUtils` (ce qui passe dans un message), `ServerOptions.MaxPacketsPerSecond`, `ClientCommandFilter` |
| Personnage dessiné seulement si sa case est à l'écran (calculé à l'étage de la case) ; sa case : celle de son étage, sinon la première qui existe en dessous | `FBORenderCell.renderPlayer`, `IsoObject.isOnScreen`, `IsoGridSquare.IsOnScreen`, `IsoMovingObject.setCurrentSquareFromPosition`, `IsoCell.createNewGridSquare` |
| Multijoueur : position des joueurs | `PlayerPacket.processClient` (joueur distant retiré du monde si sa case n'existe pas, vérifié), `NetworkPlayerAI.set` / `setStatic` (z envoyé arrondi à l'étage), `IsoCell.createNewGridSquare` (`server/BuildingObjects/ISBuildingObject.lua`) |
| Multijoueur : anti-triche | `AntiCheatSpeed.validate` (20 cases/s à l'horizontale), `AntiCheatNoClip` (désactivé par défaut), `AntiCheatPower`, `ExtraInfoPacket` (jamais `sendPlayerExtraInfo`) |
| Multijoueur : blessures, feu, sons | `NetworkPlayerManager.update` / `NetworkPlayerAI.syncDamage` (le serveur renvoie les blessures toutes les 2 s), `sendDamage` ; `IsoFireManager.StartFire` (rien sur un client) ; `IsoZombie.isRemoteZombie` ; `FMODSoundEmitter.playSound` (relayé aux voisins) / `playSoundImpl` (local) ; `VariableSyncPacket` (variables d'animation non synchronisées sauf `addVariableToSyncList`) |
| Cavalier assis, pose de conducteur | `media/lua/shared/TimedActions/ISSitOnGround.lua` (`EventSitOnGround`, `forceGetUp`) ; `media/AnimSets/player/sitonground*` ; `media/AnimSets/player-vehicle/idle/default.xml` ; `media/anims_X/Bob/Bob_IdleDriving.x` ; `AnimNode` (`m_ConditionPriority`) ; `PlayerSitOnGroundState` (`execute` : `pressedMovement` → `forceGetUp` ; `exit` remet `setIgnoreMovement(false)`) ; `media/actiongroups/player/sitonground-sitting/to_getup.xml` ; `IsoPlayer.pressedMovement` / `setBlockMovement` ; `IsoGameCharacter.setTargetAndCurrentDirection` |
| Blessures sans infection | `BodyPart.setCut(boolean, boolean)`, `setScratched(boolean, boolean)` |
| Chute du personnage frappé | `media/lua/client/DebugUIs/DebugContextMenu.lua` (`setBumpType("stagger")`, `BumpFall`) |
| Feu en mélange additif | `SpriteRenderer.setDoAdditive` (`AdditiveStyle`), `Core.EndFrameUI`, `TextureDraw.Create`, `media/shaders/default.frag` |
| Lumières temporaires | `IsoLightSource`, `IsoCell.getLamppostPositions`, `LightingJNI.checkLights`, `EffectsManager.startMuzzleFlash` |
| Petites flammes qui ne s'étendent pas | `IsoFire` (feux permanents, `setLifeStage`, `update`, `save`) ; `media/lua/server/Camping/SCampfireGlobalObject.lua` |
| Zombies en feu sans propagation | `IsoGameCharacter.SetOnFire`, `SpreadFire`, `setFireSpreadProbability` |
| Vrais incendies (bâtiments, arbres) | `IsoFireManager.StartFire` (vérifie `IsoFire.CanAddFire`) ; `IsoFire.CanAddFire` (eau, déjà en feu, déjà brûlé, `Fire_IsSquareFlamable`) ; `IsoGridSquare.BurnWalls` (murs, toits `roofs_`, sols `floors_burnt_`, clôtures, arbres calcinés) ; `media/lua/server/ClientCommands.lua` (feu du mode debug) ; option du jeu `FireSpread` |
| Toits : cavalier vu dans le bâtiment | `IsoGridSquare.getObjects`, `getRoom`, `TreatAsSolidFloor` ; vu en jeu (0.2.2) |
| Ancienne option de partie ignorée | `SandboxOptions.load` (nom inconnu : ligne de journal, valeur ignorée) |
| Feux éteints avant la sauvegarde | `GameWindow.save` (`OnSave` avant l'écriture du monde) |
| Retirer le mod avec le trait | `PlayerDB.loadPlayer` → `CharacterTraits.load` → `get` : `NullPointerException`, personnage pas relu (vu en jeu le 2026-12-27) |
| Options de touches | `media/lua/client/PZAPI/ModOptions.lua` |
| Durée de journée par défaut (1 h 30) | `media/lua/shared/Sandbox/Apocalypse.lua` (`DayLength = 4`) ; `Translate/FR/Sandbox.json` (option 4) |
| Robes : même maillage, texture du script de modèle, modèle choisi par exemplaire (0.4.2) | `ItemModelRenderer.renderMain` (modèle = `ScriptManager.getModelScript(item.getWorldStaticItem())`, texture = `ModelScript.getTextureName`) ; `InventoryItem.getWorldStaticItem` (lit d'abord `modData.worldStaticModel`), `setWorldStaticModel`, `setWorldScale` ; `media/lua/client/ServerCommands.lua` (`setWorldStaticModel` appelé par le jeu) ; `ModelManager`, `Model`, `AssetManager.load` (un maillage chargé une fois pour toutes les textures) ; `LuaManager$GlobalObject.Render3DItem` (rien pendant le chargement, l'icône si le modèle n'existe pas) (recherche 13) |
| Formes : un sous-dossier de maillages par forme, modèle choisi par exemplaire (0.4.3) | chemins `mesh = DragonBloodline/<forme>/<image>` comme ceux du jeu (`WorldItems/Clothing/…` dans `media/scripts/generated/models_items.txt`) ; `InventoryItem.setWorldStaticModel` ; `ModelManager` (un maillage par chemin : les formes ne partagent pas leurs maillages, d'où leur préchargement) |
| Besoins et soins du dragon (0.5) : comme les animaux du jeu | `media/lua/client/ISUI/Animal/ISAnimalContextMenu.lua` (sous-menu au nom de l'animal, `ISContextMenu:getNew`, `addSubMenu`, viandes filtrées par `getHungerChange() < 0` et `isRotten`, `ISTimedActionQueue.add`) ; `media/lua/shared/TimedActions/Animals/ISFeedAnimalFromHand.lua` (150), `ISPetAnimal.lua` ; `ISAnimalUI.lua` (lignes « nom : valeur », détail selon le niveau) ; `IsoAnimal.petAnimal`, `feedFromHand`, `updateStatsAway` (recherche 08) ; actions sans `complete` : `media/lua/client/Farming/TimedActions/ISPlantInfoAction.lua` (40 actions du jeu) ; `ISBaseTimedAction.lua` |
| Viandes et retrait d'objet par le serveur (0.5) | `media/scripts/generated/items` (`FoodType` Meat, Beef, Poultry, Game, Venison, Sausage, Bacon ; poids, `HungerChange`, étiquette `base:hasmetal` des boîtes ouvertes, lue par `ItemTag.HAS_METAL`) ; `Food.getFoodType`, `getHungerChange`, `isRotten` ; `ItemContainer.getItemWithIDRecursiv`, `getAllEvalRecurse`, `Remove` ; `media/lua/server/ClientCommands.lua` (`getItemWithID`, `Remove`, `sendRemoveItemFromContainer`) |
| Feu sous le dragon, zombie griffé (0.5) | `IsoGridSquare.has(IsoFlagType.burning)` (`media/lua/server/FireFighting/FireFighting.lua`) ; `IsoGameCharacter.Kill` (Umbrella 42.22) |
| Numéros d'objets, étiquette des boîtes (relecture 0.5) | `InventoryItemFactory.CreateItem` (numéros tirés entre 1 233 423 et 2 147 483 645) ; `InventoryItem.hasTag(ItemTag)` et `hasTag(ItemTag[])`, pas de chaîne ; `ItemTag.HAS_METAL` (`base:hasmetal`) |
| Fiche du dragon (0.5) : fiche des animaux, barres des clapiers | `media/lua/client/ISUI/Animal/ISAnimalUI.lua` (avatar 220 × 140, nom souligné, libellés alignés à droite, valeurs à 50 %) ; `ISHutchUI.lua` (`PROGRESS_WIDTH` 200, vert, orange, rouge à 0,7) ; `ISUIElement:drawProgressBar` ; `ISCollapsableWindowJoypad` (manette, `insertNewLineOfButtons`) ; `getPlayerScreenLeft` / `Top` |
| Moodles du dragon (0.5) | `MoodlesUI` (dessinés en Java, trois couches : fond teinté, cadre, motif ; aucune fonction Lua pour en ajouter) ; `UIManager.getMoodleUI` ; `media/ui/Moodles/<taille>/` (tailles 32 à 128, mesurées seulement) ; option « Taille des moodles » (`Core.getOptionMoodleSize`) ; `ISUIElement` (`setConsumeMouseEvents`) |
| Lua du jeu (Kahlua) | `se/krka/kahlua/j2se/MathLib` (`atan2` oui, `random` non) ; `BaseLib` (pas de `next`) ; `stdlib.lua` (`math.min`, `math.max`, `table.sort`) |
| Tags Workshop | `media/WorkshopTags.txt` |
| Vol sans no-clip (0.6) : ce que le no-clip change, ordre d'une image, collisions coupées en selle | `PlayerCheats.set` / `isSet`, `isCheatAllowed` ; `IsoGridSquare.testCollideAdjacent`, `IsoThumpable.TestCollide` ; `IsoWorld.updateWorld` (update, `ResolveContacts`, `postupdate`) puis `IngameState` (`OnTick`) ; `IsoMovingObject.postupdate` (lit `collidable`, ramène à la dernière position) ; `IsoPlayer.checkHitWall` / `checkVaultOver` ; `IsoGameCharacter.updateInternal2` (remet `collidable` à vrai) |
| « % » de Kahlua garde le signe (0.6) | `KahluaThread.primitiveMath` |
| Objets cachés de la liste debug (0.6) | `Item.DoParam` (« Hidden ») ; `Item.isHidden`, `InventoryItem.isHidden` ; `media/lua/client/ISUI/AdminPanel/ISItemsListViewer.lua` ; rien ne le lit dans `InventoryItemFactory.CreateItem`, `Render3DItem` / `WorldItemModelDrawer`, `setWorldStaticModel` |
| Chargement des `.glb` (0.6) | `FileTask_LoadMesh.loadGLTF` → Assimp natif (`Jassimp.importFile`) ; `ImportedStaticMesh.processAiScene` (32 octets par sommet en mémoire) ; pas de Draco, de meshopt ni de `KHR_mesh_quantization` dans la bibliothèque |
| Feu du souffle et serveurs (0.6) | `IsoFireManager.StartFire` → `IsoFire.CanAddFire` : refusé si l'option serveur `NoFire`, ou dans un refuge si `SafehouseAllowFire` est faux |
| Papiers traduits (0.6) | `AtomUIText.updateInternalValues` (`lineHeight + textLeading` par ligne) ; `Translator.getTextMediaEN` (`RM_` seulement) ; `media/lua/shared/Translate/CN/SurvivorNames.json` (noms gardés en anglais) |

## Documentation et outils de la communauté

| Source | Rôle pour ce mod |
|---|---|
| Umbrella — https://github.com/PZ-Umbrella/Umbrella (définitions de l'API Lua, version 42.22.2) | vérifier que chaque fonction du jeu appelée par le mod existe (en 0.4 : `CharacterProfession.register`, `IsoGameCharacter.XP`, événements `AddXP` et `LevelPerk`) |
| pz-scripts-data — https://github.com/PZ-Wiki-Modding/pz-scripts-data, dans PZ-API-Docs — https://github.com/PZ-Wiki-Modding/PZ-API-Docs | vérifier les clés des scripts (trait, métier, objets, modèles, sons) |
| PZwiki — https://pzwiki.net | extraits de recherche seulement : le site refuse la lecture automatique |
| PZwiki, OnClientCommand — https://pzwiki.net/wiki/Lua_Events/OnClientCommand ; forum TIS, « multiplayer coding questions » — https://theindiestone.com/forums/index.php/topic/15256-multiplayer-coding-questions/ | contexte pour les messages client ↔ serveur (tout le reste est vérifié dans le code du jeu) |
| Annonce du multijoueur B42 — https://projectzomboid.com/blog/news/2025/12/unstable-42-mp-released/ ; anti-triche, défauts — https://wiki.supercraft.host/wiki/project-zomboid/security_and_anti_cheat/ | contexte ; défauts des options d'anti-triche (confirmés dans `ServerOptions`) |

## Mods d'autres auteurs étudiés

| Mod (numéro Workshop) | Ce qui a servi |
|---|---|
| « Horse Mod [B42.20+/MP] » (3661336777), https://steamcommunity.com/sharedfiles/filedetails/?id=3661336777 | preuve qu'un animal monté est possible en B42 ; rien copié |
| « True Action Dancing B42 » (3650071729), https://steamcommunity.com/sharedfiles/filedetails/?id=3650071729 | exemple d'animations de personnage ajoutées par un mod (AnimSets et `anims_X`) ; en 0.3, exemple d'effet appliqué en local puis envoyé au serveur ; rien copié |
| « Project Arcade » (3645980077), https://steamcommunity.com/sharedfiles/filedetails/?id=3645980077 | multijoueur : fichiers `server/` protégés, relais d'un son à tous les joueurs, son joué en local (`playClip`) ; rien copié |
| « Spiffomon 3D B42 MP » (3522453285), https://steamcommunity.com/sharedfiles/filedetails/?id=3522453285 | multijoueur : le serveur décide (inventaire) ; rien copié |
| « Barricades Rebuilt » (3795855624), https://steamcommunity.com/sharedfiles/filedetails/?id=3795855624 | multijoueur : demande au serveur au lieu d'agir sur le client ; rien copié |
| « Viewpoint True Ballistics » (3812864848) et « Project Viewpoint: True Weathers & Lighting » (3813908957), https://steamcommunity.com/sharedfiles/filedetails/?id=3812864848 | multijoueur : relais d'effets limité par joueur (80 ms) et aux joueurs proches, « hello » du client, synchro périodique ; rien copié |
| « [B42]PROJECT RV Interior » (3543229299) et 3816856700 | joueur déplacé par `setX` + `setLastX`, hauteur tenue à chaque image ; rien copié |
| « US Military Grenades [B42] » (3745718141) | feu allumé par le serveur sur demande d'un joueur ; rien copié |
| « Fletcher: Archery Overhaul » (3813857786), et 3816856700 | 0.4 : compétences ajoutées par un mod (`media/perks.txt`) ; Fletcher : option `MultiplierConfig.<compétence>` contre le plantage du multiplicateur par compétence, livres d'une compétence de mod (`SkillBook`) ; données lues, rien copié (recherche 09 § A.11) |

## Outils

| Outil | Rôle |
|---|---|
| `make_dragon3d.py`, `make_fire.py`, `make_assets.py` | modèles, données, images 2D, textures du feu, sons, icônes, affiche |
| `docs/outils/icones/` : `style_a.py`, `style_b.py`, `style_c.py`, `apercu.py`, `pixlib.py`, `commun.py`, `packread.py`, `measure.py`… | icônes de la 0.4 (trois styles proposés au joueur ; choisis : objets C, métier A), planches de comparaison, mesures des icônes du jeu (recherche 12) ; `style_090.py` : les huit icônes de la 0.9 (écailles, sifflet, onguents) en trois versions, B choisie le 01/01/2027 (0.10.40) |
| `tests/sim_dbl.lua` (+ `tests/fixtures/`) | banc d'essai hors jeu, solo (Lua 5.5) |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu, multijoueur : `lua tests/sim_mp.lua mod/Contents/mods/DragonBloodline/42/media/lua` (options `--seed`, `--latency`, `--jitter`, `--real`, `--only`) ; `--selftest` vérifie le faux réseau lui-même (mod minimal, mod de référence, 20 mutations) ; scénarios j à p pour la 0.4, q pour les robes (0.4.2), r pour les formes (0.4.3 ; `--real`), s pour les besoins (0.5) ; 0.7.2 : commande perdue pendant `OnCreatePlayer`, écran « Cliquez pour commencer », `hello` et `snap` à chaque arrivée (essai multijoueur local du 2026-12-05) |
| `tests/sim_secours.lua` | banc d'essai de la copie de secours (0.10.25) : 10 situations, 19 règles cassées une à une, 19 attrapées |
| `tests/sim_lore.lua` | banc d'essai de l'histoire (0.4) : scripts, traductions, icônes et listes du jeu, lettre en solo et en multijoueur, livres avec et sans la compétence |
| `tests/mutations_04.py` | mutations des 0.4 à 0.8.0 : 277 règles cassées une à une dans une copie (Lua et scripts), 277 attrapées le 2026-12-05 en 0.8.0 (dont 10 pour la 0.8 : C8, variantes du Registre, carnet de Knox, note BRAISE, règles de l'histoire) ; 267 sur 267 en 0.7.2 (dont 2 pour le « hello ») ; 265 sur 265 en 0.6.1 (dont 2 pour la colonne de cases sous les cases d'air), 0.6.2 et 0.7.0 ; 263 sur 263 le 2026-12-04 en 0.6.0 (0.6 : vol sans debug, relecture, journal de test), aucune par une erreur Lua (avant : 243 le 2026-11-29, avec les robes, les formes, les besoins, la relecture de la 0.5 et l'interface du dragon) ; l'outil prend lui-même le chemin absolu du dépôt) |
| `docs/outils/ui/` : `base.swift`, `ui.swift`, `fiche.swift`, `jauges.swift`, `icones.swift`, `main.swift`, `icones_main/main.swift`, `readme_main/main.swift`, `crop.swift`, `fond.swift`, `orient.swift`, `testfont.swift`, `mesure_ui.py`, `planche_sprites.py` | interface de la 0.5 : éléments du jeu redessinés d'après les valeurs lues dans son code (aucune texture copiée), maquettes des fiches et des jauges, icônes des moodles en couches séparées (3 styles ; choisi : « Écailles »), images du README ; police Noto Sans (licence OFL, Google Fonts), pas incluse |
| `docs/outils/formes_dragon.py` | formes des robes (0.4.3) : `generer`, `verifier` (la forme actuelle redonne les 59 `.glb` complets de `make_dragon3d.py` octet pour octet), `controle`, `rendus` (recherche 13 § 9) |
| `docs/outils/beau/` : `fabriquer.py`, `beau.py`, `beau_commun.py`, `blender_silhouette.py`, `blender_lisse.py`, `blender_cuisson.py`, `blender_rendu.py` | le dragon retravaillé (0.7) : étapes Blender 5.3 sans fenêtre (`blender -b --factory-startup`) qui écrivent `sources/dragon_retravaille/` ; page de comparaison des versions A à D ; rendus de contrôle du mod |
| `docs/outils/leger/` : `versions_legeres.py`, `leger_commun.py`, `blender_decimer.py`, `comparer.py`, `mesurer.py` ; `blender/` | dragon allégé (livré en 0.6.0, retiré en 0.6.1) : `versions_legeres.py` fabrique, applique et vérifie une version (A à D), `blender_decimer.py` simplifie un maillage dans Blender 5.3 sans fenêtre (`blender -b --factory-startup`), `comparer.py` fait les images côte à côte de la page de choix, `mesurer.py` les tailles et les bancs sur une copie ; `blender/` : les maillages allégés (`.blend`, `_sortie.json`) |
| `docs/outils/blend_propre.py` | enregistre un `.blend` sans le dossier personnel de la machine (0.10.38), pour les scripts Blender de `docs/outils/beau/` et `docs/outils/leger/` |
| `robes_def.py` ; `docs/outils/robes/` : `robes.py`, `robes_versions.py`, `rendu.py`, `robes_planches.py`, `forme.py`, `stats_tex.py`, `img.py`, `planche.swift`, `image_readme.py`, `chemins.py` | les quatre robes du jeu (palettes) ; étude des robes : 12 versions peintes, rendus avec la caméra et la lumière du jeu sur fond neutre, mesures des textures, démonstration de forme, image des robes du README (recherche 13) ; `ajuste_photo.py` et la capture d'écran du joueur, qui servaient aux incrustations, ne sont pas dans le dépôt |
| `docs/recherche/outils/` : `disasm.py`, `jd.py`, `xref.py`, `find_ref.py`, `lvt.py` | lire le code du jeu (`projectzomboid.jar`) ; seuls des noms de classes et de méthodes sont cités ici, aucun code du jeu n'est recopié |
| `docs/recherche/outils/` : `api.py`, `inspect_gltf.py`, `render_glb.py`, `xpose.py`, `xscan.py`, `gen_fire.py`, `sim_preview.py`, `pngio.py` | signatures Umbrella, modèles `.glb`, poses des animations du personnage, maquette du feu |
| `docs/outils/dragon_imgs.py` | images du dragon du README et des docs |
| `docs/outils/` : `png_tools.py`, `gif_writer.py` (copiés du skill `pz-mod-docs` de l'auteur), `ou_ca_se_passe_*.svg` (et `ou_ca_se_passe_*.en.svg`, version anglaise, 0.6.1) | icônes agrandies, planches, animations APNG, sources des deux schémas |
| Skill `pz-mod-docs` de l'auteur (hors dépôt) : `pz_where.py`, `loot_chance.py`, `pz_map.py`, `anim_check.swift`, `check_readme.py` | où sont tirées les listes de butin (pièces, villes, adresses), chance exacte par meuble, carte de l'histoire (en français, et en anglais avec `--lang en`), contrôle des animations APNG et des README |
| Skill `pz-mod-docs` de l'auteur (hors dépôt) : `check_translations.py`, `kahlua_limits.py`, `references/glossaire-dragon.md` (0.6) | contrôle des 9 dossiers de langue (clés, paramètres, balises, polices du jeu) ; 200 locales au plus par fonction ; termes du mod dans les 6 langues |
| `dev/jdis.py` du dépôt Knox Visitor du même auteur (hors dépôt) | désassembleur des classes du jeu, pour les preuves de la 0.6 (vol sans no-clip, `%`, objets cachés, chargement des `.glb`) |

## Recherches

[recherche/](recherche/README.md) : dragon 3D comme animal du jeu, formats et façons d'afficher un
modèle 3D, modèles de dragons et textures sous licence libre, feu ; multijoueur (05 réseau, 06 vol et
anti-triche, 07 effets) ; pour la 0.4 (2026-11-29) : [08](recherche/08_animaux_du_jeu.md) les animaux du jeu
(caractéristiques, fiche, Élevage, ce qu'un dragon peut en reprendre), [09](recherche/09_competence_et_cout_du_trait.md)
une compétence de mod, l'XP en multijoueur, les livres, le coût des traits et métiers,
[10](recherche/10_dragon_actuel_equilibrage.md) ce que donnait le dragon de la 0.3.2 et les leviers
d'équilibrage, [11](recherche/11_univers_histoire.md) l'univers et les moyens de raconter une histoire en jeu,
[12](recherche/12_icones.md) les icônes (trois styles), [13](recherche/13_robes.md) les robes (12 versions,
rendus comparables, faisabilité, démonstration de forme) et les trois formes de la 0.4.3. [plan_0.4.md](plan_0.4.md) : les choix du
joueur pour la 0.4 et la 0.5 ; [plan_0.5.md](plan_0.5.md) : le plan de la 0.5 (besoins, soins, fiche). [multijoueur.md](multijoueur.md) : le plan de la 0.3, ses écarts et les
ajouts de la 0.4 (§ 11). [modele3d.md](modele3d.md) : conventions du modèle 3D (axes, échelle, rotation).

## Images du README et des docs

Images du dragon : « Low Poly Dragon Model 3D » par bocdagla (https://bocdagla.itch.io/low-poly-dragon), licence
CC BY ; modifié pour ce mod. Icônes du métier et des objets de l'histoire : dessinées pixel par pixel par les scripts
du dépôt (`docs/outils/icones/`), choisies par le joueur sur une page de variantes (0.4). Cartes : dessinées par
`pz_map.py` à partir des fichiers de carte du jeu (`worldmap.xml`, `streets.xml`, `forest.pyramid.zip`), aucune
capture de site tiers. Fiche et moodles : dessinés par `docs/outils/ui/`, aucune texture du jeu copiée.

## Code du jeu lu pour les soins (0.5)

Code du jeu 42.22 lu pour cette partie : `ISAnimalUI` et `ISHutchUI` (fiche et barres), `ISCollapsableWindowJoypad`,
`ISAnimalContextMenu` (menu), `MoodlesUI` et `UIManager.getMoodleUI` (colonne des moodles), `ISUIElement.drawProgressBar`,
`InventoryItem.hasTag(ItemTag)` et `ItemTag.HAS_METAL`, `InventoryItemFactory.CreateItem` (numéros d'objets),
`IsoAnimal.updateStatsAway` (rattrapage). Icônes, fiche et images : dessinées par les scripts du dépôt
(`docs/outils/ui/`), aucune texture du jeu copiée ; police Noto Sans (licence OFL) pour les images du README
seulement, pas incluse.

## Droits

© 2026 fb1cc8d3. Tous droits réservés (dépôt privé), sauf le modèle de bocdagla, qui garde sa licence
CC BY. Project Zomboid est un jeu de The Indie Stone ; ce mod n'est pas officiel. Le README public le dit ainsi : « © 2026 fb1cc8d3.
Tous droits réservés : merci de ne pas réenvoyer ce mod ni l'inclure dans un modpack sans accord. »
