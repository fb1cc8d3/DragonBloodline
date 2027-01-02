# Pour développer Dragon Bloodline

Organisation du dépôt, installation, commandes qui régénèrent le mod et les images, tests hors jeu, et la liste des
objets techniques. Ce document reprend la section « Pour développer » de l'ancien README. Le fonctionnement du mod
est expliqué dans [technique.md](technique.md).

## Identifiants

Mod ID `DragonBloodline` · métier `dragonbloodline:dragonrider_job` · trait `dragonbloodline:dragonrider` ·
compétence `DBL_DragonHandling` · Workshop ID
[`3868167774`](https://steamcommunity.com/sharedfiles/filedetails/?id=3868167774). Objets de l'histoire : voir
[histoire.md](histoire.md#les-objets).

## Organisation du dépôt

| Dossier / fichier | Rôle |
|---|---|
| `mod/` | le mod tel que le jeu le lit (`~/Zomboid/Workshop/DragonBloodline` est un lien vers ce dossier) |
| `mod/.../42/CREDITS.txt` | crédit du modèle 3D du dragon (licence CC BY) |
| `.../media/registries.lua` | déclare le trait et le métier |
| `.../media/perks.txt` | la compétence « Dressage de dragon » (0.4) |
| `.../media/sandbox-options.txt` | les options de partie |
| `.../media/scripts/DragonBloodline/` | le trait (`DBL_Traits.txt`), le métier (`DBL_Professions.txt`), les objets de l'histoire (`DBL_Lore.txt`), les écailles, le sifflet, les onguents et leurs 3 recettes (`DBL_Crafts.txt`, 0.9), les sons, les modèles 3D (`DBL_Models3D.txt` : un par image et par robe, 236 ; `DBL_Models3D_<forme>.txt` : les 59 de chaque forme, 0.4.3) et un objet technique par image du dragon (`DBL_Frames.txt`) |
| `.../media/textures/` | icônes du métier (`profession_dbl_dragonnier.png`) et des objets de l'histoire (`Item_DBL_*.png`) ; textures du dragon (`DragonBloodline/DBL_Dragon.png` pour la Rouille, `DBL_Dragon_N.png`, `_G`, `_P` pour les autres robes ; `DragonBloodline/<forme>/` : images 2D de secours de chaque forme) et du feu |
| `.../media/models_X/DragonBloodline/` | les 59 images du dragon en 3D (`.glb` immobiles, maillage complet) ; `massif/`, `elance/`, `belier/` : les 59 de chaque forme (0.4.3) |
| `.../media/AnimSets/player/sitonground*/DBL_Ride*.xml` | la pose du cavalier |
| `.../media/AnimSets/player/sitext/DBL_RideExt*.xml` | (0.10.30) les petits gestes d'attente du jeu, rejoués sans les jambes |
| `.../media/lua/shared/DragonBloodline/DBL_Core.lua` | réglages, trait, mémoire des dragons, outils |
| `.../media/lua/shared/DragonBloodline/DBL_Skill.lua` | la compétence : paliers, XP (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_Dragon.lua` | le dragon du joueur : propriétaire, nom, nid, endurance, charges, zombies du souffle (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_Needs.lua` | les besoins du dragon du joueur (0.5) : lien, faim, santé, humeur, leurs valeurs, effets, viandes |
| `.../media/lua/shared/DragonBloodline/DBL_Robes.lua` | les robes (0.4.2) : chances, caractéristiques, tirage, option, et la forme de chaque robe (images 3D, points, échelle) |
| `.../media/lua/shared/DragonBloodline/DBL_Lore.lua` | l'histoire : objets à lire, nom du dragon dans la lettre, compétence des livres (0.4) |
| `.../media/lua/shared/DragonBloodline/DBL_Crafts.lua` | le souffle qui cuit (0.9) : valeurs et petites vérifications communes de la cokerie, de la mue, des onguents, du sifflet, du saut, des reposoirs et du tertre |
| `.../media/lua/shared/DragonBloodline/DBL_API.lua` | l'API pour les autres mods (0.9, plus bas) ; ses fonctions du serveur sont remplies par `DBL_Server.lua` |
| `.../media/lua/shared/DragonBloodline/DBL_Forage.lua` | l'écaille de mue à la cueillette (0.9 ; événement du jeu `preAddItemDefs`) |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData.lua` | animations du dragon 3D, selle et gueule de chaque image, suffixes des modèles de chaque robe (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_SpriteData.lua` | taille et ancrage des images 2D de secours (généré) |
| `.../media/lua/shared/DragonBloodline/DBL_ModelData_<forme>.lua`, `DBL_SpriteData_<forme>.lua` | les formes (0.4.3) : animations, selle, gueule et passager de chaque image, suffixes des modèles ; images 2D (générés par `docs/outils/formes_dragon.py`) |
| `.../media/lua/shared/DragonBloodline/DBL_Net.lua` | messages entre joueurs et serveur (et appel direct en solo), comptes |
| `.../media/lua/shared/DragonBloodline/DBL_Sim.lua` | vie des dragons : passages, attaques, appel, atterrissage, nid (sur le serveur, ou en solo) |
| `.../media/lua/server/DragonBloodline/DBL_Server.lua` | le serveur : simulation, vérification des demandes, sièges, blessures, vrais incendies ; 0.4 : dragon du joueur, XP, paliers, endurance, charges, nom |
| `.../media/lua/server/DragonBloodline/DBL_LoreServer.lua` | la Lettre de Mémé (0.4) et le sifflet de la famille donné avec elle (0.9) |
| `.../media/lua/server/DragonBloodline/DBL_LoreLoot.lua` | butin de l'histoire et table `SkillBook` des Manuels (0.4 ; tourne aussi chez les joueurs) |
| `.../media/lua/client/DragonBloodline/DBL_NetClient.lua` | ce que reçoit un joueur : copies des dragons et lissage, description de son dragon |
| `.../media/lua/client/DragonBloodline/DBL_World.lua` | animations des dragons |
| `.../media/lua/client/DragonBloodline/DBL_Ride.lua` | monter, voler, souffle de feu, descendre, passager, joueurs montés des autres, texte du dragon monté |
| `.../media/lua/client/DragonBloodline/DBL_Render.lua` | dessin du dragon en 3D (ou en 2D), ombre au sol |
| `.../media/lua/client/DragonBloodline/DBL_Fire.lua` | le souffle : flammes, braises, fumée, lumières, petites flammes au sol |
| `.../media/lua/client/DragonBloodline/DBL_Client.lua` | touches, menu clic droit (dont « Renommer »), messages |
| `.../media/lua/client/DragonBloodline/DBL_Care.lua` | s'occuper de son dragon (0.5) : sous-menu (et celui du dragon d'un autre), actions Caresser, Nourrir, Soigner et Faire cuire du coke (0.9), fiche du dragon (B, avec des barres) |
| `.../media/lua/client/DragonBloodline/DBL_Moodles.lua` | les moodles du dragon (0.5) : colonne d'icônes à côté de celles du joueur, bulle d'aide |
| `.../media/ui/DragonBloodline/Moodles/<32\|48\|64\|96\|128>/` | les icônes des moodles du dragon (style « Écailles ») : fond, cadre et 11 motifs, dont la tête de chaque robe |
| `.../media/lua/client/DragonBloodline/DBL_LoreClient.lua` | affichage des papiers de l'histoire (0.4) |
| `make_dragon3d.py` (+ `dragon_peinture.py`, `robes_def.py`) | prend le dragon de bocdagla (`sources/`) retravaillé dans Blender (0.7 : maillage et cartes cuites de `sources/dragon_retravaille/` ; `--origine` : le modèle tel quel, comme en 0.6.2), lui donne un dépliage UV et une texture peinte 2048 × 1024 (écailles, ventre, ailes veinées, poussière, ombres et relief cuits) pour chaque robe (palettes et motifs de `robes_def.py`), lisse les normales, ajoute la selle et les mouvements de queue, fige chaque image des animations en `.glb`, écrit les scripts de modèle (un par image et par robe), les données Lua et les images 2D de secours (Rouille) |
| `make_fire.py` | textures du feu |
| `make_assets.py` | sons, icône du trait, icône du mod, affiche sans titre du README (`docs/images/affiche.png`), ombre |
| `docs/outils/formes_dragon.py` | les formes des robes (0.4.3) : massif, élancé, vieux bélier (maillages, selle refaite, données, images 2D), preuve que la forme actuelle reste identique, contrôle, rendus du README |
| `docs/outils/beau/` | le dragon retravaillé (0.7, voir [modele3d.md](modele3d.md)) : `fabriquer.py` lance les étapes Blender (`blender_silhouette.py`, `blender_lisse.py`, `blender_cuisson.py`) et écrit `sources/dragon_retravaille/` ; `beau.py` : la page de comparaison des versions A à D et les rendus de contrôle du mod (`mod`) |
| `docs/outils/blend_propre.py` | `save_blend` (0.10.38) : les scripts Blender de `docs/outils/` enregistrent leur `.blend` sans le dossier personnel de la machine, que Blender écrit dans le navigateur de fichiers de l'atelier « Shading » ; le `.blend` est compressé, `grep` ne le voit pas : `zstd -dc fichier.blend \| strings \| grep /Users/` doit ne rien rendre |
| `docs/outils/robes/` | étude des robes (0.4.2, [recherche 13](recherche/13_robes.md)) : les 12 versions (`robes_versions.py`), peinture et contrôle (`robes.py`), rendus sur fond neutre (`rendu.py`, `robes_planches.py`), démonstration de forme (`forme.py`), image du README (`image_readme.py`, `planche.swift`) ; fichiers écrits dans `$DBL_ROBES_WORK` (sinon un dossier temporaire) |
| `docs/outils/icones/` | icônes de la 0.4 : `style_c.py` (objets, style « Marque du Creux »), `style_a.py` (métier, tête grise) et les deux autres styles proposés ; `style_090.py` : les huit icônes de la 0.9 (écailles de mue, sifflet, onguents), versions A, B, C (B dans le mod) |
| `docs/outils/ui/` | interface de la 0.5 (Swift) : maquettes de la fiche et des jauges (`main.swift`), icônes des moodles dans les trois styles proposés (`icones_main/`), images du README sur fond neutre (`readme_main/`) |
| `sources/bocdagla_low_poly_dragon/` | le modèle d'origine et sa licence |
| `sources/dragon_retravaille/` | le dragon retravaillé (0.7, CC BY 4.0 comme l'original) : `maillage.json` (sommets, faces, poids, rôle des faces) et les cartes cuites de sa texture (`cuisson_ombre.png`, `cuisson_relief.png`, `cuisson.json`), faits par `docs/outils/beau/fabriquer.py` |
| `tests/sim_dbl.lua` | banc d'essai hors jeu (solo) : simule le jeu et déroule les scénarios |
| `tests/sim_mp.lua` (+ `tests/mp/`) | banc d'essai hors jeu multijoueur : un serveur et plusieurs joueurs, chacun dans son propre Lua, reliés par un faux réseau qui suit les règles du jeu (voir `tests/mp/LISEZMOI.md`) |
| `tests/sim_secours.lua` | banc d'essai de la copie de secours (0.10.25) : deux parties de suite sur le faux serveur du banc multijoueur, la seconde avec les données de la partie perdues, plus vieilles ou à jour ; `--mutations` casse ses règles une à une |
| `tests/sim_reglages.lua` | (0.10.27) les touches retrouvées dans un `ModOptions.ini` que le jeu a collé sur une seule ligne |
| `tests/test_anims.py` | (0.10.30) les gestes d'attente du cavalier ne touchent jamais ses jambes |
| `tests/test_volume.lua` | (0.10.31) les sons du mod suivent le réglage *Volume des sons* du jeu |
| `tests/sim_lore.lua` | banc d'essai de l'histoire (0.4) : scripts des objets, traductions des 9 dossiers de langue (0.6 : mêmes clés, `Mod.json`, pas de papiers en chinois, hauteur des papiers mesurée avec les polices du jeu), « % » de Kahlua sur des nombres positifs, listes de butin vraiment tirées, lettre donnée une fois par le serveur, livres |
| `tests/mutations_04.py` | casse une à une les règles des 0.4 à 0.10.27 (dont les corrections des relectures, les robes, les formes, les besoins, l'interface du dragon, le « hello » du multijoueur, l'histoire de la 0.8, le souffle qui cuit de la 0.9 et la radio du Creux de la 0.10) dans une copie du Lua et des scripts, et vérifie que le banc échoue sur une vérification (les formes avec les données du mod : bancs `solo-real` et `mp-real`) |
| `docs/` | cette documentation (sommaire : [README.md](README.md)) : plans ([plan_0.4.md](plan_0.4.md), [plan_0.5.md](plan_0.5.md)), recherches ([recherche/](recherche/README.md)), conventions du modèle 3D ([modele3d.md](modele3d.md)), images du README et des docs (`docs/images/`) et leurs outils (`docs/outils/`) |

## Installation et tests

Installation pour le développement : `ln -s "$PWD/mod" ~/Zomboid/Workshop/DragonBloodline`.

Régénérer les fichiers du mod, puis tester hors jeu :

```sh
python3 -I -B docs/outils/beau/fabriquer.py . tout   # seulement si le dragon retravaillé change (Blender 5.3 dans le PATH ou BLENDER=…)
python3 -I make_dragon3d.py mod/Contents/mods/DragonBloodline/42 .   # 4 robes (≈ 1 min 50) ; puis les formes (plus bas)
python3 -I make_fire.py mod/Contents/mods/DragonBloodline/42
python3 -I make_assets.py mod/Contents/mods/DragonBloodline mod
python3 -I -B docs/outils/icones/style_c.py <dossier>   # puis copier les Item_DBL_*.png dans media/textures/
python3 -I -B docs/outils/icones/style_a.py <dossier>   # puis copier profession_dbl_dragonnier.png
python3 -I -B docs/outils/icones/style_090.py <dossier> [--planches]   # puis copier <dossier>/B/Item_DBL_*.png
L=mod/Contents/mods/DragonBloodline/42/media/lua
lua tests/sim_dbl.lua $L real
lua tests/sim_dbl.lua $L real 42.22         # (0.10.5) le jeu d'avant la 42.23 : forme forcée de setNoClip
lua tests/sim_mp.lua $L --real
lua tests/sim_mp.lua $L --real --game 42.22 # (0.10.5) idem en multijoueur ; sans l'option : 42.23
lua tests/sim_lore.lua $L
lua tests/sim_secours.lua $L                # (0.10.25) serveur tué : ce que devient le dragon ; et --mutations
lua tests/sim_reglages.lua                  # (0.10.27) touches retrouvées dans un ModOptions.ini abîmé
python3 -I tests/test_anims.py              # (0.10.30) gestes d'attente du cavalier : jamais les jambes
sh tests/tout.sh                            # (0.10.30) tous ces bancs d'un coup, avec leur code de sortie
lua tests/sim_mp.lua --selftest             # (0.10.21) le banc lui-même : mod de référence et ses mutations
python3 -I tests/mutations_04.py "$PWD" <dossier de sortie hors du dépôt>   # chemin absolu du dépôt
```

L'interface du dragon (0.5) : icônes des moodles et images du README, avec les scripts Swift de `docs/outils/ui/`
(macOS ; police Noto Sans, licence OFL, à mettre dans `$DBL_UI_DIR/fonts/`, pas dans le dépôt) :

```sh
cd docs/outils/ui
export DBL_UI_DIR=<dossier de travail hors du dépôt>
swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift icones_main/main.swift -o /tmp/dbl_icones && /tmp/dbl_icones
#   puis copier $DBL_UI_DIR/icones/ecaille/<taille>/ dans media/ui/DragonBloodline/Moodles/<taille>/
swiftc -O base.swift ui.swift fiche.swift jauges.swift icones.swift readme_main/main.swift -o /tmp/dbl_readme && /tmp/dbl_readme
#   docs/images/soins_fiche.png et soins_moodles.png (textes et icônes lus dans le mod)
DBL_README_LANG=EN /tmp/dbl_readme   # version anglaise (0.6.1) : soins_fiche.en.png et soins_moodles.en.png, textes de Translate/EN
```

Les maquettes (`main.swift`) se dessinent sur un fond neutre, ou sur `DBL_UI_FOND` (une image 1920 × 1080 à soi) : une
capture d'écran de joueur reste privée, jamais dans le dépôt ni dans le README ; `mesure_ui.py` mesure des copies
locales de textures du jeu, qui ne vont jamais dans le dépôt non plus.

Les robes (0.4.2) : une robe = une palette (et un motif) dans `robes_def.py`, une ligne de `ROBES_JEU` (lettre, palette,
nom de texture) et une ligne de `Robes.LIST` dans `DBL_Robes.lua` (chance et caractéristiques) ; `make_dragon3d.py`
peint la texture, écrit les scripts de modèle de la robe (un par image) et son suffixe (`robeModels` de `DBL_ModelData.lua`). Une
robe ajoutée ne change pas les fichiers des autres robes (`cmp` avec la version précédente). La 0.7 a repeint les
quatre robes sur le dragon retravaillé ; `make_dragon3d.py <sortie> . --origine` redonne encore les fichiers de la
0.6.2 octet pour octet.

Les formes (0.4.3) sont faites par `docs/outils/formes_dragon.py` (Python standard ; il n'utilise que
`make_dragon3d.py`, `dragon_peinture.py` et les modèles de `sources/`) ; les textures des robes doivent être faites
avant (`make_dragon3d.py`). Depuis la 0.7, chaque forme part du dragon retravaillé et garde ses cornes de la 0.6
(longueurs ramenées corne par corne) et la crête de piques :

```sh
python3 -I -B docs/outils/formes_dragon.py . <sortie> generer      # massif elance belier (≈ 2 min 10 sur 8 cœurs)
python3 -I -B docs/outils/formes_dragon.py . <sortie> verifier     # preuve, avant l'allègement : la forme actuelle redonne les 59 .glb du mod
python3 -I -B docs/outils/formes_dragon.py . <sortie> controle     # trous, triangles retournés, croisements
python3 -I -B docs/outils/formes_dragon.py . <sortie> rendus       # images du README (formes_4_vol.png, formes_4_sol.png)
M=mod/Contents/mods/DragonBloodline/42/media
for d in models_X scripts lua textures; do cp -R <sortie>/$d/ $M/$d/; done   # puis les 5 bancs
```

L'allègement de la 0.6.0 (version D) n'est plus appliqué depuis la 0.6.1 : le mod livre les 59 images complètes de
`make_dragon3d.py` et `formes_dragon.py`. Pour fabriquer ou comparer une version allégée :

```sh
python3 -I -B docs/outils/leger/versions_legeres.py . appliquer D            # maillages allégés relus dans docs/outils/leger/blender/
python3 -I -B docs/outils/leger/versions_legeres.py . verifier <sortie>      # preuve : D refait = le mod, octet pour octet ; puis les 5 bancs
```

Une forme = une entrée de `Robes.SHAPES` (table d'images 3D, images 2D, échelle, hauteur du cavalier, recul du
passager) et le champ `shape` de sa robe dans `Robes.LIST` (`DBL_Robes.lua`) ; son `robeModels` donne le suffixe de
ses modèles. L'échelle d'une forme est dans ses fichiers : `scale = 1.0`, pas de `setWorldScale` en plus.

### Images du README et des docs

Régénérer les images (`O` = `docs/outils`, `M` = `mod/Contents/mods/DragonBloodline/42`) :

```sh
O=docs/outils; M=mod/Contents/mods/DragonBloodline/42
python3 -I -B $O/png_tools.py upscale $M/media/ui/Traits/trait_dbl_dragonrider.png docs/images/icone_trait_dragonnier.png 4
python3 -I -B $O/png_tools.py upscale $M/icon.png docs/images/icone_mod.png 2
python3 -I -B $O/png_tools.py upscale $M/media/textures/profession_dbl_dragonnier.png docs/images/icone_metier_dragonnier.png 2
for p in LettreMeme:lettre_meme PageBible:page_bible CarnetNid:carnet_nid NoteBraise:note_braise Manuel1:manuel_1 Manuel2:manuel_2 Manuel3:manuel_3; do
  python3 -I -B $O/png_tools.py upscale $M/media/textures/Item_DBL_${p%%:*}.png docs/images/icone_${p##*:}.png 4
done
python3 -I -B $O/dragon_imgs.py . docs/images still idle 0 340 96 rendu_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim fly 340 64 vol_dragon.png 3
python3 -I -B $O/dragon_imgs.py . docs/images anim attack 340 64 attaque_dragon.png 3
python3 -I -B $O/png_tools.py sheet docs/images/sprites_2d.png $M/media/textures/DragonBloodline/DBL_fly_1_{0..7}.png --scale 1 --cols 4 --gap 12 --bg 64784e
python3 -I -B $O/dragon_imgs.py . docs/images sprite2d fly 1 vol_2d.png 278
qlmanage -t -s 1000 -o docs/images $O/ou_ca_se_passe_sauvage.svg $O/ou_ca_se_passe_appel.svg $O/ou_ca_se_passe_sauvage.en.svg $O/ou_ca_se_passe_appel.en.svg   # puis retirer « .svg » du nom des PNG
python3 -I -B $O/robes/robes.py . mod   # les 4 textures du mod (0.7 ; prep + paint repeignaient l'ancien dragon)
python3 -I -B $O/robes/robes_planches.py panels R1 N3 G1 P3 && python3 -I -B $O/robes/image_readme.py docs/images/robes.png
python3 -I -B $O/formes_dragon.py . <sortie> rendus && cp <sortie>/rendus/formes_4_vol.png docs/images/formes_vol.png && cp <sortie>/rendus/formes_4_sol.png docs/images/formes_sol.png
```

Avant ces images : `make_assets.py` (icône du mod et `affiche.png`) et `make_dragon3d.py … .` (planche
`apercu_dragon3d.png` à la racine) ; la fiche du dragon (`soins_fiche.png`, `soins_fiche.en.png`) se refait avec
l'outil Swift de `docs/outils/ui/` (plus haut). La bannière B (`banniere.png`, `banniere.fr.png`) est faite par
`make_banniere_dragon.swift` du skill `pz-mod-docs` de l'auteur (hors dépôt), à partir de `vol_dragon.png` : à
refaire après les rendus, avec `SEULEMENT=B`, puis `SEULEMENT=B LANGUE=fr`. L'image du Workshop (`mod/preview.png`) et
celle du menu Mods du jeu (`poster.png`) sont une seule image carrée avec le titre en police pixel (0.10.42), faite par le
même outil à partir de `rendu_dragon.png` : `CARRES=1 SEULEMENT=3 <outil> <sortie>`, puis copier `<sortie>/carre_3.png`
sur les deux.

La carte `docs/images/ou_trouver_histoire.png` est dessinée par `pz_map.py` (outil de documentation de l'auteur,
hors dépôt) à partir des fichiers de carte du jeu :
`pz_map.py --overview --by-label --width 900 --point 3454,8208,0,"Coalfield : Bible et Manuels" --point
9958,12626,-4,"Bunker de March Ridge : note BRAISE"` + une option `--point x,y,z,"Reserve de l'armee : note BRAISE"`
par réserve (12536,4240 ; 13436,4076 ; 14542,4013 ; 15588,3911 ; 1504,5524 ; 2618,10928 ; 5546,12468,−16) et
`--point x,y,0,"Salle de controle : note BRAISE"` par salle (4835,6279 ; 7170,12568 ; 12705,4392)
`--out ou_trouver_histoire.png`. La version anglaise `ou_trouver_histoire.en.png` (README anglais, 0.6.1) est faite
de la même façon, avec les mêmes points, des légendes en anglais (« Coalfield: Bible page and Manuals », « March
Ridge bunker: EMBER memo », « Army storage: EMBER memo », « Control room: EMBER memo ») et l'option `--lang en`.
`pz_map.py` coupe le libellé aux virgules et retire les espaces : écrivez « et » / « and » plutôt qu'une virgule ; sa
police pixel n'a pas d'accents (légendes sans accents). Les coordonnées et les
chances (et les tableaux d'adresses de [ou-trouver.md](ou-trouver.md)) viennent de `pz_where.py --loot
$M/media/lua/server/DragonBloodline/DBL_LoreLoot.lua` et de `loot_chance.py --mod-loot … --item
DragonBloodline.<objet> --scripts $M/media/scripts`.

`dragon_imgs.py` importe `make_dragon3d.py` sans le modifier, et `gif_writer.py` (animations APNG) ;
`png_tools.py` et `gif_writer.py` viennent du skill `pz-mod-docs` de l'auteur, copiés dans `docs/outils/`.
Les deux schémas « Où ça se passe » sont des SVG (`docs/outils/`) dessinés d'après le code du mod : le passage d'un
dragon sauvage d'après `DBL_Sim.lua`, l'appel de votre dragon (mis à jour en 0.4) d'après `DBL_Sim.lua` et
`DBL_Dragon.lua` ; ils sont convertis en PNG par Quick Look de macOS. Depuis la 0.6.1, chaque schéma a une version
anglaise (`.en.svg` → `.en.png`) pour le README anglais, et le texte français vouvoie.

## L'API pour les autres mods (0.9)

Les commandes du serveur du mod sont privées et changent d'une version à l'autre. Un autre mod qui veut se servir du
feu d'un dragon (une verrerie, une forge, un mod de la même série) passe par `DragonBloodline.API`, et seulement par
elle (`media/lua/shared/DragonBloodline/DBL_API.lua`). Sans Dragon Bloodline, la table n'existe pas : vérifiez
`DragonBloodline and DragonBloodline.API`.

**Où ça tourne** : là où vivent les vrais dragons, c'est-à-dire sur le serveur en multijoueur (dédié ou partie
hébergée) et sur la machine du joueur en solo. Chez un joueur en multijoueur, `dragonOf` répond `nil`, `useBreath`
répond `false, "IGUI_DBL_ServerOnly"` et `giveItem` une liste vide : envoyez votre propre commande à votre code du
serveur (`sendClientCommand`) et appelez l'API là-bas.

| Fonction | Ce qu'elle fait |
|---|---|
| `API.VERSION` | numéro de l'API : 1 en 0.9.0. Il ne monte que si une fonction change |
| `API.onBreath(fn)` | `fn(info)` après chaque souffle d'un dragon de joueur : en vol, à la cokerie ou par `useBreath` |
| `Events.OnDragonBreath.Add(fn)` | la même chose, à la façon des événements du jeu |
| `API.addBurnFilter(fn)` | `fn(x, y, z)` renvoie `true` : pas de vrai feu du souffle sur cette case (les zombies brûlent quand même) |
| `API.dragonOf(player)` | le dragon de ce joueur, en copie (`id`, `name`, `robe`, `state`, `x`, `y`, `z`, `ground`, `bond`, `hunger`, `health`, `stress`, `charges`, `chargesMax`, `stamina`, `fled`), ou `nil` |
| `API.useBreath(player, why)` | le dragon posé à côté de son propriétaire souffle pour votre mod : palier 2 de la compétence, une charge, 5 % d'endurance, la faim d'un souffle ; un jet court et bas, sans feu au sol, vu par les joueurs proches ; renvoie `ok, clé du refus` |
| `API.giveItem(player, type, n)` | donne `n` objets (50 au plus) ; le serveur les crée et prévient le jeu du joueur ; renvoie la liste des objets |
| `API.scaleType(robe)` | le type de l'écaille de mue d'une robe (`"R"`, `"N"`, `"G"`, `"P"`) |

`info` (après un souffle) : `kind` (`"breath"` pour un souffle en vol, sinon le `why` de `useBreath`, `"coke"` pour la
cokerie du mod), `dragon` (numéro), `owner` (compte), `robe`, `player` (le cavalier), `x`, `y`, `z` (point visé),
`ox`, `oy` (départ du jet), `hx`, `hy` (direction), `reach` (portée en cases), `zombies` (zombies touchés), `burns`
(cases où un vrai feu va prendre, `{ {x, y, z}, ... }`, souvent vide). Les fonctions écoutées tournent dans un
`pcall` : une erreur de votre mod ne casse pas le souffle, elle est écrite dans le journal du jeu.

Les clés de refus de `useBreath` sont des clés de traduction du mod (`getText(cle)`) : `IGUI_DBL_NotYourDragon`,
`IGUI_DBL_NotLanded`, `IGUI_DBL_OnFoot`, `IGUI_DBL_TooFar`, `IGUI_DBL_BreathLocked`, `IGUI_DBL_NoCharge`, celles de la
faim, et `IGUI_DBL_ServerOnly` chez un joueur en multijoueur.

Exemple : une verrerie qui fait fondre du sable au souffle du dragon.

```lua
-- media/lua/server/MaVerrerie/MaVerrerie_Dragon.lua : un fichier du serveur (il tourne aussi en solo)
local function api()
    return DragonBloodline and DragonBloodline.API and DragonBloodline.API.VERSION >= 1 and DragonBloodline.API or nil
end

-- Le joueur a demandé « Faire fondre au souffle » (commande envoyée par le client de votre mod).
local function onClientCommand(module, command, player, args)
    if module ~= "MaVerrerie" or command ~= "melt" then return end
    local API = api()
    if not API then return end
    local ok, why = API.useBreath(player, "verre")
    if not ok then
        sendServerCommand(player, "MaVerrerie", "refused", { key = why })   -- le client affiche getText(key)
        return
    end
    -- retirez vous-même le sable du joueur (sendRemoveItemFromContainer), puis :
    API.giveItem(player, "MaVerrerie.Verre", 1)   -- un objet de votre mod
end
Events.OnClientCommand.Add(onClientCommand)

-- Pas de vrai feu dans votre atelier.
if api() then
    DragonBloodline.API.addBurnFilter(function(x, y, z) return MaVerrerie.inWorkshop(x, y, z) end)
end
```

En solo, faites comme Dragon Bloodline (`DBL.toServer`, `DBL_Net.lua`) : quand `not isClient() and not isServer()`,
le client appelle directement la fonction du serveur, et affiche lui-même le refus (en solo, `sendServerCommand` ne
fait rien).

## Les 59 objets techniques `DragonBloodline.DBLF_<anim>_<NN>`

Une image du dragon 3D chacun. Ils ne servent qu'à `Render3DItem` (`DBL_Frames.txt` : `ItemType = base:normal`,
`Weight = 0`, `Icon = DBL_Dragon`, `WorldStaticModel = DragonBloodline.DBLF_<anim>_<NN>` → modèle
`models_X/DragonBloodline/DBLF_<anim>_<NN>.glb`, texture `DBL_Dragon` ; pour les autres robes, le mod donne à
l'exemplaire le modèle `DBLF_<anim>_<NN>_N`, `_G` ou `_P`, même maillage, texture `DBL_Dragon_N`, `_G` ou `_P` ; pour
les formes, le maillage du sous-dossier de la forme). Aucune table de butin ni recette ne les cite : un joueur ne les
trouve jamais dans le monde ; depuis la 0.6 ils sont cachés (`Hidden = true`) : ils n'apparaissent plus dans la liste
des objets du mode debug.

Depuis la 0.6.1 (maillage complet revenu ; la 0.6.0 en avait 48 : repos en 8 images, attaque en 8), d'après
`DBL_Frames.txt` et `DBL_ModelData.lua` :

| Animation | Objets | Images | Vitesse | Usage |
|---|---|---|---|---|
| vol (`fly`) | `DBLF_fly_00` à `DBLF_fly_19` | 20 | 12 par s, en boucle | passage, appel, montée, vol monté |
| plané (`glide`) | `DBLF_glide_00`, `DBLF_glide_01` | 2 | 1 par s, en boucle | piqué, descente |
| décollage (`takeoff`) | `DBLF_takeoff_00` à `DBLF_takeoff_09` | 10 | 10,8 par s | décollage, à l'envers pour se poser |
| repos (`idle`) | `DBLF_idle_00` à `DBLF_idle_15` | 16 | 3,2 par s, en boucle | posé |
| attaque (`attack`) | `DBLF_attack_00` à `DBLF_attack_10` | 11 | 10,91 par s, une fois | coup de griffes ou de feu |

<details><summary>Liste complète des 59 objets</summary>

DragonBloodline.DBLF_fly_00, DragonBloodline.DBLF_fly_01, DragonBloodline.DBLF_fly_02, DragonBloodline.DBLF_fly_03,
DragonBloodline.DBLF_fly_04, DragonBloodline.DBLF_fly_05, DragonBloodline.DBLF_fly_06, DragonBloodline.DBLF_fly_07,
DragonBloodline.DBLF_fly_08, DragonBloodline.DBLF_fly_09, DragonBloodline.DBLF_fly_10, DragonBloodline.DBLF_fly_11,
DragonBloodline.DBLF_fly_12, DragonBloodline.DBLF_fly_13, DragonBloodline.DBLF_fly_14, DragonBloodline.DBLF_fly_15,
DragonBloodline.DBLF_fly_16, DragonBloodline.DBLF_fly_17, DragonBloodline.DBLF_fly_18, DragonBloodline.DBLF_fly_19,
DragonBloodline.DBLF_glide_00, DragonBloodline.DBLF_glide_01, DragonBloodline.DBLF_takeoff_00,
DragonBloodline.DBLF_takeoff_01, DragonBloodline.DBLF_takeoff_02, DragonBloodline.DBLF_takeoff_03,
DragonBloodline.DBLF_takeoff_04, DragonBloodline.DBLF_takeoff_05, DragonBloodline.DBLF_takeoff_06,
DragonBloodline.DBLF_takeoff_07, DragonBloodline.DBLF_takeoff_08, DragonBloodline.DBLF_takeoff_09,
DragonBloodline.DBLF_idle_00, DragonBloodline.DBLF_idle_01, DragonBloodline.DBLF_idle_02,
DragonBloodline.DBLF_idle_03, DragonBloodline.DBLF_idle_04, DragonBloodline.DBLF_idle_05,
DragonBloodline.DBLF_idle_06, DragonBloodline.DBLF_idle_07, DragonBloodline.DBLF_idle_08,
DragonBloodline.DBLF_idle_09, DragonBloodline.DBLF_idle_10, DragonBloodline.DBLF_idle_11,
DragonBloodline.DBLF_idle_12, DragonBloodline.DBLF_idle_13, DragonBloodline.DBLF_idle_14,
DragonBloodline.DBLF_idle_15, DragonBloodline.DBLF_attack_00, DragonBloodline.DBLF_attack_01,
DragonBloodline.DBLF_attack_02, DragonBloodline.DBLF_attack_03, DragonBloodline.DBLF_attack_04,
DragonBloodline.DBLF_attack_05, DragonBloodline.DBLF_attack_06, DragonBloodline.DBLF_attack_07,
DragonBloodline.DBLF_attack_08, DragonBloodline.DBLF_attack_09, DragonBloodline.DBLF_attack_10.

</details>
