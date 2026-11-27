# Dragon Bloodline — mod Project Zomboid (Build 42)

Des dragons survolent le Kentucky. S'ils te croisent quand tu es à découvert, ils peuvent piquer
sur toi : griffes ou feu. Les personnages nés dans une **famille de dragonniers** sont épargnés, et
eux seuls peuvent appeler un dragon, monter sur son dos et voler.

![Les images du dragon](apercu_sprites.png)

## Dans le jeu

1. **Créer un personnage de la lignée** : à la création du personnage, prendre le trait
   *Lignée de dragonniers* (4 points). Sans ce trait, impossible de monter un dragon.
2. **Appeler un dragon** (dehors) : flèche gauche, ou clic droit > *Appeler un dragon*. Le personnage
   siffle ; un dragon arrive et se pose à côté de lui. Il attend 2 heures de jeu.
3. **Monter** : flèche gauche à côté du dragon posé, ou clic droit > *Monter sur le dragon*.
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
le souffle met le feu au sol (non).

## Organisation

| Dossier / fichier | Rôle |
|---|---|
| `mod/` | le mod tel que le jeu le lit (`~/Zomboid/Workshop/DragonBloodline` est un lien vers ce dossier) |
| `.../media/registries.lua` | déclare le trait (obligatoire depuis la 42.13) |
| `.../media/scripts/DragonBloodline/` | le trait, les sons |
| `.../media/lua/shared/DragonBloodline/DBL_Core.lua` | réglages, trait, mémoire des dragons, outils |
| `.../media/lua/shared/DragonBloodline/DBL_SpriteData.lua` | taille et ancrage des images (généré) |
| `.../media/lua/client/DragonBloodline/DBL_World.lua` | vie des dragons : passages, attaques, appel, atterrissage |
| `.../media/lua/client/DragonBloodline/DBL_Ride.lua` | monter, voler, souffle de feu, descendre |
| `.../media/lua/client/DragonBloodline/DBL_Render.lua` | dessin des dragons, ombres et flammes |
| `.../media/lua/client/DragonBloodline/DBL_Client.lua` | touches, menu clic droit, messages |
| `make_dragon.py` | construit le dragon en 3D et le rend en images (8 directions, ailes, monté ou non) |
| `make_assets.py` | sons, icône du trait, icône et affiche du mod |
| `tests/sim_dbl.lua` | banc d'essai hors jeu : simule le jeu et déroule les scénarios (`lua tests/sim_dbl.lua mod/Contents/mods/DragonBloodline/42/media/lua`) |

Régénérer les fichiers après une modification (make_dragon.py prend environ 3 minutes) :

```sh
python3 -I make_dragon.py mod/Contents/mods/DragonBloodline/42 .
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod
```

## Comment ça marche (points vérifiés dans les fichiers du jeu 42.21 / 42.22)

- **Le trait** : depuis la 42.13, un trait est un identifiant déclaré dans `media/registries.lua`
  (`CharacterTrait.register`) plus un bloc `character_trait_definition` ; son icône se donne avec
  `Texture =` (le jeu la charge avec `Texture.getSharedTexture`).
- **Le dragon n'est pas un objet du jeu** : les animaux du jeu (B42) ne quittent jamais le sol. Le
  dragon est une table Lua (position, état) sauvegardée dans les données de la partie, et il est dessiné
  par-dessus la carte (`Events.OnPreUIDraw`, `getRenderer():render`, position `isoToScreenX/Y`), avec
  des images pré-rendues depuis un modèle 3D par `make_dragon.py`, caméra du jeu (30° au-dessus de
  l'horizon). Conséquence : le dragon passe toujours devant le décor.
- **Voler** : le jeu sait garder un personnage en l'air ; son outil de déplacement du mode debug
  (`ISFastTeleportMove`) remet `setZ` et `setLastZ` à chaque image. Le mod fait pareil, remet le temps
  de chute à 0 (sinon `updateFalling` → `DoLand` blesserait le personnage à l'atterrissage), force le
  no-clip (`setNoClip(true, true)` : la version sans le « true » est réservée aux admins) et ignore les
  déplacements du joueur (`setIgnoreMovement`) : ce sont ses touches qui dirigent le dragon.
- **Le cavalier** : le personnage est assis (`reportEvent("EventSitOnGround")`, l'animation « s'asseoir
  par terre ») sur la selle. Les images « montées » (`_M`) sont trouées là où le dragon passe derrière
  le cavalier, pour que le personnage reste visible.
- Kahlua (le Lua du jeu) a `math.atan2` mais pas `math.random`, `table.sort` ni `next` : le mod utilise
  `ZombRand` / `ZombRandFloat` et un tri maison.

## Limites connues (v0.1)

- Solo seulement : en multijoueur, chaque joueur verrait ses propres dragons (pas synchronisés).
- Le dragon est dessiné devant les bâtiments et les arbres, même quand il est derrière.
- On ne peut pas blesser ni tuer un dragon.

## Sources

Tout ce sur quoi le mod s'appuie. À tenir à jour à chaque changement.

**Fichiers et code du jeu** (Project Zomboid 42.22.2 : `media/` et `projectzomboid.jar`, lus avec les outils
de `docs/recherche/outils/`) :
- trait : `CharacterTraitDefinitionScript.loadCharacterTraitDefinition` (clé `Texture`), `CharacterTrait.register`
  dans `media/registries.lua` ;
- vol : `media/lua/client/DebugUIs/ISFastTeleportMove.lua` (setZ / setLastZ dans OnTick),
  `IsoGameCharacter.updateFalling` et `shouldBeFalling`, ordre `IngameState.updateInternal`
  (IsoWorld.update → OnTick → dessin), `IsoPlayer.setNoClip(boolean, boolean)` ;
- cavalier assis : `media/lua/shared/TimedActions/ISSitOnGround.lua` (`EventSitOnGround`, `forceGetUp`) ;
- dessin : `SpriteRenderer.render` (surcharges), `isoToScreenX/Y`, `Events.OnPreUIDraw` ; ordre de dessin du monde
  `FBORenderCell.performRenderTiles` (le brouillard passe après les objets du monde) ; `Render3DItem` dans
  `Events.RenderOpaqueObjectsInWorld` (`media/lua/shared/Fishing/Bobber.lua`) ;
- chute du personnage frappé : `media/lua/client/DebugUIs/DebugContextMenu.lua` (`setBumpType("stagger")`, `BumpFall`) ;
- Lua du jeu (Kahlua) : `se/krka/kahlua/j2se/MathLib` (atan2), `stdlib.lua` (math.min / max), pas de `next`,
  `math.random`, `table.sort`.

**Documentation de la communauté** :
- Umbrella (définitions EmmyLua de l'API Lua, version 42.22) : https://github.com/PZ-Umbrella/Umbrella ;
- pz-scripts-data (clés des scripts) : https://github.com/PZ-Wiki-Modding/pz-scripts-data, dans PZ-API-Docs : https://github.com/PZ-Wiki-Modding/PZ-API-Docs ;
- PZwiki : https://pzwiki.net (extraits de recherche seulement, le site bloque la lecture automatique).

**Mods étudiés** : « Horse Mod [B42.20+/MP] » (Workshop 3661336777), preuve qu'un animal monté est possible en B42.

**Recherches** : [docs/recherche/](docs/recherche/README.md) (rendu 3D, formats, modèles de dragons sous licence
libre, feu).

**Ressources de tiers incluses dans le mod** : aucune pour l'instant (dragon, sons et textures faits par les scripts
du projet). Toute ressource importée sera listée ici avec son auteur, son lien et sa licence.

