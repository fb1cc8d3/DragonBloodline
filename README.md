# Dragon Bloodline — mod Project Zomboid (Build 42)

Des dragons survolent le Kentucky. S'ils te croisent quand tu es à découvert, ils peuvent piquer
sur toi : griffes ou feu. Les personnages nés dans une **famille de dragonniers** sont épargnés, et
eux seuls peuvent appeler un dragon, monter sur sa selle et voler.

![Le dragon en 3D : vol, décollage, repos, marche, attaque, et la selle](apercu_dragon3d.png)

## Dans le jeu

1. **Créer un personnage de la lignée** : à la création du personnage, prendre le trait
   *Lignée de dragonniers* (4 points). Sans ce trait, impossible de monter un dragon.
2. **Appeler un dragon** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Le personnage
   siffle ; un dragon arrive et se pose à côté de lui. Il attend 2 heures de jeu.
3. **Monter** : flèche gauche à côté du dragon posé, ou clic droit > *Monter sur le dragon*. Le
   personnage s'assoit sur la selle, les mains en avant comme sur des rênes.
4. **Voler** :
   - diriger : les touches de déplacement habituelles (avancer = vers le haut de l'écran) ;
     touche de course = plus vite ;
   - prendre de l'altitude : flèche haut (au sol, avancer fait aussi décoller) ;
   - descendre : flèche bas, jusqu'à se poser ;
   - souffle de feu : flèche droite (les zombies devant le dragon prennent feu).
5. **Descendre du dragon** : une fois posé, flèche gauche ou clic droit > *Descendre du dragon*.

Les touches se changent dans *Options > Mods > Lignée du dragon*.

**Les dragons sauvages** passent de temps en temps au-dessus de la région où tu te trouves. Un dragon
qui repère un personnage dehors (pas de la lignée) peut piquer sur lui en rugissant : le temps de
courir s'abriter. Dans un bâtiment ou un véhicule, il renonce. Ses griffes blessent (sans infection
zombie), son feu brûle. Certains se posent un moment pour se reposer : ne pas trop s'en approcher.

Options de partie (page *Lignée du dragon*) : nombre de dragons sauvages (1), heures entre deux
passages (4), chance d'attaque (35 %), blessures (x1), dragonniers épargnés (oui), vitesse de vol (x1),
le souffle met le feu au sol (non), petites flammes au sol (oui).

Le dragon est dessiné en 3D quand l'option du jeu *Objets au sol en 3D* est cochée (c'est le réglage
par défaut) ; sinon, des images 2D du même dragon le remplacent.

## Organisation

| Dossier / fichier | Rôle |
|---|---|
| `mod/` | le mod tel que le jeu le lit (`~/Zomboid/Workshop/DragonBloodline` est un lien vers ce dossier) |
| `mod/.../42/CREDITS.txt` | crédits du modèle 3D du dragon (licence CC BY) |
| `.../media/registries.lua` | déclare le trait (obligatoire depuis la 42.13) |
| `.../media/scripts/DragonBloodline/` | le trait, les sons, les modèles 3D (`DBL_Models3D.txt`) et un objet caché par image du dragon (`DBL_Frames.txt`) |
| `.../media/models_X/DragonBloodline/` | les 75 images du dragon en 3D (`.glb` immobiles) |
| `.../media/AnimSets/player/sitonground*/DBL_Ride*.xml` | la pose du cavalier |
| `.../media/lua/shared/DragonBloodline/DBL_Core.lua` | réglages, trait, mémoire des dragons, outils |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData.lua` | animations du dragon 3D, selle et gueule de chaque image (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_SpriteData.lua` | taille et ancrage des images 2D de secours (généré) |
| `.../media/lua/client/DragonBloodline/DBL_World.lua` | vie des dragons : passages, attaques, appel, atterrissage, animations |
| `.../media/lua/client/DragonBloodline/DBL_Ride.lua` | monter, voler, souffle de feu, descendre |
| `.../media/lua/client/DragonBloodline/DBL_Render.lua` | dessin du dragon en 3D (ou en 2D), ombre au sol |
| `.../media/lua/client/DragonBloodline/DBL_Fire.lua` | le souffle de feu : flammes, braises, fumée, lumières, petits feux au sol |
| `.../media/lua/client/DragonBloodline/DBL_Client.lua` | touches, menu clic droit, messages |
| `make_dragon3d.py` | prend le dragon de bocdagla (`sources/`), le repeint, ajoute la selle et les mouvements de queue, fige chaque image des animations en `.glb`, écrit les données Lua et les images 2D de secours |
| `make_fire.py` | textures du feu (flammes, fumée, lueur, braises, brûlure au sol) |
| `make_assets.py` | sons, icône du trait, icône et affiche du mod, ombre |
| `sources/bocdagla_low_poly_dragon/` | le modèle d'origine et sa licence |
| `tests/sim_dbl.lua` | banc d'essai hors jeu : simule le jeu et déroule les scénarios |
| `docs/` | recherches ([docs/recherche/](docs/recherche/README.md)) et fonctionnement du modèle 3D ([docs/modele3d.md](docs/modele3d.md)) |

Régénérer les fichiers après une modification :

```sh
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .
python3 -I make_fire.py mod/Contents/mods/DragonBloodline/42
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod
lua tests/sim_dbl.lua mod/Contents/mods/DragonBloodline/42/media/lua real
```

## Comment ça marche (points vérifiés dans le code du jeu 42.22.2)

- **Le trait** : depuis la 42.13, un trait est un identifiant déclaré dans `media/registries.lua`
  (`CharacterTrait.register`) plus un bloc `character_trait_definition` ; son icône se donne avec
  `Texture =` (le jeu la charge avec `Texture.getSharedTexture`).
- **Le dragon n'est pas un objet du jeu** : les animaux du jeu ne quittent jamais le sol. Le dragon est
  une table Lua (position, état) sauvegardée dans les données de la partie.
- **Le dragon en 3D** : le jeu sait dessiner le modèle 3D d'un objet n'importe où, à chaque image, avec
  `Render3DItem` appelé dans `Events.RenderOpaqueObjectsInWorld` (comme le bouchon de pêche,
  `Fishing/Bobber.lua`). Ce dessin a lieu pendant celui du monde : le dragon reçoit la lumière (il
  s'assombrit la nuit), le brouillard, et les bâtiments peuvent le cacher. Il est animé comme un dessin
  animé : chaque image des animations du modèle est un modèle immobile (`.glb`, format lu par le jeu)
  porté par un objet caché, et le mod change d'objet plusieurs fois par seconde. Les modèles sont chargés
  en arrière-plan par le jeu : le mod les dessine tous une fois, hors de l'écran, au début de la partie.
- **Voler** : le jeu sait garder un personnage en l'air ; son outil de déplacement du mode debug
  (`ISFastTeleportMove`) remet `setZ` et `setLastZ` dans `OnTick`. `OnTick` passe après la mise à jour
  des personnages et avant le dessin (`IngameState.updateInternal`) : le mod y replace le cavalier sur la
  selle de l'image affichée, remet le temps et la vitesse de chute à 0 (sinon `updateFalling` → `DoLand`
  blesserait le personnage à l'atterrissage), force le no-clip (`setNoClip(true, true)` : la version sans
  le second « true » est réservée aux admins) et ignore les déplacements du joueur (`setIgnoreMovement`) :
  ce sont ses touches qui dirigent le dragon.
- **Le cavalier** : il est assis (`reportEvent("EventSitOnGround")`) ; des nœuds d'animation du mod,
  activés par la variable `DBL_Riding`, remplacent la pose « assis par terre » par `Bob_IdleDriving`, la
  pose du conducteur de voiture (aucune animation du jeu n'est à califourchon).
- **Le feu** : les flammes sont dessinées par-dessus la carte en mélange additif
  (`getRenderer():setDoAdditive(true)`) : elles ajoutent de la lumière au lieu d'être collées dessus. Des
  lumières temporaires du jeu (`IsoLightSource` avec une durée de vie, ajoutées à
  `getCell():getLamppostPositions()`, comme l'éclair d'un coup de feu) éclairent le sol et les murs.
  Les petits feux au sol sont des feux « permanents » du jeu (comme un feu de camp) : ils ne se
  propagent pas et ne brûlent pas le sol ; le mod les éteint après quelques secondes et avant chaque
  sauvegarde. Les zombies enflammés par le souffle ne peuvent pas propager le feu
  (`setFireSpreadProbability(0)`).
- Kahlua (le Lua du jeu) a `math.atan2` mais pas `math.random`, `table.sort` ni `next` : le mod utilise
  `ZombRand` / `ZombRandFloat` et un tri maison.

## Limites connues (v0.2)

- Solo seulement : en multijoueur, chaque joueur verrait ses propres dragons (pas synchronisés).
- Aucune animation du jeu n'est à califourchon : le cavalier a la pose du conducteur de voiture.
- Sans l'option *Objets au sol en 3D*, le dragon est en images 2D et cache le cavalier en vol.
- On ne peut pas blesser ni tuer un dragon.

## Sources

Tout ce sur quoi le mod s'appuie. À tenir à jour à chaque changement.

**Ressources de tiers incluses dans le mod** :
- Modèle 3D du dragon : « Low Poly Dragon Model 3D » par **bocdagla**, https://bocdagla.itch.io/low-poly-dragon,
  licence Creative Commons Attribution (CC BY). Modifié : repeint, re-posé (queue et cou en mouvement,
  ailes basses au repos), selle ajoutée, images figées en `.glb`. Crédit aussi dans `CREDITS.txt` et sur
  la page Workshop. Fichier d'origine et licence : `sources/bocdagla_low_poly_dragon/`.
- Tout le reste (selle, textures du feu, sons, icônes, affiche, code) est fait par les scripts du dépôt.

**Fichiers et code du jeu** (Project Zomboid 42.22.2 : `media/` et `projectzomboid.jar`, lus avec les outils
de `docs/recherche/outils/`) :
- trait : `CharacterTraitDefinitionScript.loadCharacterTraitDefinition` (clé `Texture`), `CharacterTrait.register`
  dans `media/registries.lua` ;
- vol : `media/lua/client/DebugUIs/ISFastTeleportMove.lua` (setZ / setLastZ dans OnTick),
  `IsoGameCharacter.updateFalling` et `shouldBeFalling`, ordre `IngameState.updateInternal`
  (IsoWorld.update → OnTick → dessin), `IsoPlayer.setNoClip(boolean, boolean)` ;
- dragon 3D : `LuaManager$GlobalObject.Render3DItem`, `WorldItemModelDrawer.renderMain`,
  `ItemModelRenderer.renderMain` / `init`, `Core.DoPushIsoStuff`, `ModelManager.loadAdditionalModel`
  (chargement en arrière-plan), `FileTask_LoadMesh.loadGLTF` (format .glb), `ModelScript.Load`
  (`undoCoreScale`), `Core.isOption3DGroundItem`, ordre de dessin `FBORenderCell.performRenderTiles`
  (`RenderOpaqueObjectsInWorld` avant les personnages et le brouillard) ; fichiers
  `media/lua/shared/Fishing/Bobber.lua`, `media/models_X/IsoObject/stairs4.glb` ;
- cavalier : `media/lua/shared/TimedActions/ISSitOnGround.lua` (`EventSitOnGround`, `forceGetUp`),
  `media/AnimSets/player/sitonground*`, `media/AnimSets/player-vehicle/idle/default.xml`,
  `media/anims_X/Bob/Bob_IdleDriving.x`, `AnimNode` / `AnimState` (priorité des nœuds),
  `PlayerSitOnGroundState`, `IsoGameCharacter.setTargetAndCurrentDirection` ;
- feu : `SpriteRenderer.setDoAdditive` (`AdditiveStyle`), `Core.EndFrameUI`, `TextureDraw.Create`,
  `IsoLightSource`, `LightingJNI.checkLights`, `EffectsManager.startMuzzleFlash`, `IsoFire` (feux
  permanents, `setLifeStage`), `IsoGameCharacter.SetOnFire` / `SpreadFire`, `GameWindow.save` (OnSave) ;
  fichiers `media/shaders/default.frag`, `media/lua/server/Camping/SCampfireGlobalObject.lua`, images
  `Fire_02/03_n` du jeu, sons `CampfireLight`, `FlameTrapExplode`, `MolotovCocktailExplode` ;
- chute du personnage frappé : `media/lua/client/DebugUIs/DebugContextMenu.lua` (`setBumpType("stagger")`, `BumpFall`) ;
- Lua du jeu (Kahlua) : `se/krka/kahlua/j2se/MathLib` (atan2), `stdlib.lua` (math.min / max), pas de `next`,
  `math.random`, `table.sort`.

**Documentation de la communauté** :
- Umbrella (définitions EmmyLua de l'API Lua, version 42.22) : https://github.com/PZ-Umbrella/Umbrella ;
- pz-scripts-data (clés des scripts) : https://github.com/PZ-Wiki-Modding/pz-scripts-data, dans PZ-API-Docs : https://github.com/PZ-Wiki-Modding/PZ-API-Docs ;
- PZwiki : https://pzwiki.net (extraits de recherche seulement, le site bloque la lecture automatique).

**Mods étudiés** : « Horse Mod [B42.20+/MP] » (Workshop 3661336777), preuve qu'un animal monté est possible en B42.

**Recherches** : [docs/recherche/](docs/recherche/README.md) (rendu 3D, formats, modèles de dragons sous licence
libre, feu) et [docs/modele3d.md](docs/modele3d.md) (conventions du modèle 3D).
