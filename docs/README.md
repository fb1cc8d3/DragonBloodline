# Documentation de Dragon Bloodline

Le [README](../README.fr.md) (en anglais : [README.md](../README.md)) présente le mod aux joueurs. Ce dossier garde
tout le détail, en français : chaque information de l'ancien README long s'y trouve, avec les recherches, les plans
et les outils des versions précédentes. Le journal des versions est dans [CHANGELOG.md](../CHANGELOG.md).

## Pour les joueurs

| Document | Contenu |
|---|---|
| [jeu.md](jeu.md) | tout le détail du mod en jeu : métier, votre dragon, robes et formes, endurance, souffle, soins (besoins, menu, fiche, moodles), le souffle qui cuit (0.9 : coke, écailles, onguents, sifflet, saut, reposoirs, tertre), compétence et XP, menus, touches, les 28 options de partie, options du jeu, questions fréquentes |
| [ou-trouver.md](ou-trouver.md) | où passent les dragons sauvages ; où trouver les objets de l'histoire et le sifflet : chance de chaque meuble et adresses (coordonnées) ; les écailles de mue ; les ingrédients des onguents |
| [histoire.md](histoire.md) | l'histoire des Familles du Creux, ses objets (papiers, sifflet), les Manuels, les conseils de chargement, la Lettre de Mémé |
| [multijoueur.md](multijoueur.md) | le multijoueur pour les joueurs et l'administrateur (§ 0), puis le plan technique de la 0.3 et ses ajouts 0.4, 0.5 et 0.9 |
| [essais.md](essais.md) | ce qui a été vu en jeu, version par version, et ce qui reste à voir |
| [essais_0.6.md](essais_0.6.md) | la liste à cocher des essais en jeu de la 0.6 (solo sans debug, partie à deux) |
| [essais_0.7.md](essais_0.7.md) | la liste à cocher des essais en jeu de la 0.7 (le dragon plus beau : chargement, quatre robes, selle, souffle) |

## Pour comprendre et développer

| Document | Contenu |
|---|---|
| [technique.md](technique.md) | comment marche le mod, point par point, avec le code du jeu vérifié ; compatibilité ; limites connues ; langues |
| [developper.md](developper.md) | identifiants, organisation du dépôt, installation, commandes de régénération (mod, formes, interface, images), bancs d'essai, l'API pour les autres mods (0.9), les 59 objets techniques |
| [sources.md](sources.md) | ressource de tiers (crédit du modèle de bocdagla), code du jeu vérifié, documentation de la communauté, mods étudiés, outils, recherches, droits |
| [modele3d.md](modele3d.md) | le dragon 3D : fabrication (0.7 : retravaillé dans Blender) et repères (axes, échelle, rotation) |
| [plan_0.4.md](plan_0.4.md) | plan des versions 0.4 et 0.5 : l'univers du dragon, les choix du joueur |
| [plan_0.5.md](plan_0.5.md) | plan de la version 0.5 : le dragon comme un animal (besoins, soins, fiche) |

## Recherches (`recherche/`)

Sommaire : [recherche/README.md](recherche/README.md). Rapports tels qu'ils ont été rendus (certains en anglais).

| Rapport | Sujet |
|---|---|
| [01](recherche/01_dragon_3D_animal.md) | un dragon 3D sur le système d'animaux de la B42 |
| [02](recherche/02_formats_et_supports_3D.md) | formats de modèles 3D et façons de les afficher |
| [03](recherche/03_modeles_de_dragons_et_textures.md) | modèles de dragons et textures sous licence libre |
| [04](recherche/04_feu.md) | le souffle de feu |
| [05](recherche/05_mp_reseau.md) | multijoueur : réseau et autorité |
| [06](recherche/06_mp_vol_anticheat.md) | multijoueur : voler, position des joueurs, anti-triche |
| [07](recherche/07_mp_effets.md) | multijoueur : feu, zombies, dégâts, sons, objets |
| [08](recherche/08_animaux_du_jeu.md) | les animaux du jeu : ce qu'un dragon peut en reprendre |
| [09](recherche/09_competence_et_cout_du_trait.md) | une compétence de mod, l'XP en multijoueur, les livres, le coût des traits et métiers |
| [10](recherche/10_dragon_actuel_equilibrage.md) | le dragon de la 0.3.2 et son équilibrage |
| [11](recherche/11_univers_histoire.md) | l'univers et les façons de raconter une histoire en jeu |
| [12](recherche/12_icones.md) | les icônes de la 0.4 (trois styles) |
| [13](recherche/13_robes.md) | les robes (12 versions) et les trois formes de la 0.4.3 |

Images des recherches : `recherche/images/` ; outils de lecture du code du jeu et des modèles :
`recherche/outils/` (détail dans [sources.md](sources.md#outils)).

## Images et outils

- `images/` : toutes les images du README et des docs (affiche, icônes agrandies, rendus, animations APNG,
  schémas, cartes, fiche et moodles). Les schémas et la carte existent en deux versions : `x.png` (légendes en
  français, README français et docs) et `x.en.png` (légendes en anglais, README anglais).
- `outils/` : les scripts qui fabriquent ces images et les études (icônes, robes, formes, interface, dragon allégé),
  et les sources SVG des deux schémas (`ou_ca_se_passe_*.svg`, `ou_ca_se_passe_*.en.svg`). Commandes :
  [developper.md](developper.md#images-du-readme-et-des-docs).
