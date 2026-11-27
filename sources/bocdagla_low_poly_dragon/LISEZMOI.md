# Modèle source du dragon

- **Titre** : « Low Poly Dragon Model 3D »
- **Auteur** : bocdagla
- **Page** : https://bocdagla.itch.io/low-poly-dragon (téléchargement gratuit : « Download Now », puis « No thanks »)
- **Licence** : Creative Commons Attribution (CC BY). Texte de la page : « You can use this file however you want
  as long as you give credit :D License: Creative Commons Attribution » (pas de numéro de version indiqué).
- **Téléchargé le** : 2026-11-27 (archive `dragon.zip`, 1 067 149 octets, SHA-256
  `3b2127da32a196e2acfc88fbd7efd93510fefbf802a66fcfd62b7d8e51416445`).

Fichiers gardés ici, tels qu'ils sont dans l'archive (dossier `upload/`) :

| Fichier | Contenu |
|---|---|
| `Dragon2.glb` | le dragon : 2 004 triangles, squelette de 76 os, 6 animations (Flying_loop, GroundToFly, Idle_loop, Walk_menacing_loop, Attack, AttackPose) |
| `palette.png` | palette d'origine (4 x 4 pixels : corps vert, ailes orange) |
| `palette_alt_1.png`, `palette_alt_2.png`, `palette_alt_3.png` | les trois autres palettes de l'auteur |

Le fichier `Dragon2.fbx` de l'archive (le même dragon, 5 Mo) n'est pas gardé : `make_dragon3d.py` lit le `.glb`.

Ce que le mod en fait (`make_dragon3d.py`, voir `docs/modele3d.md`) : le dragon est repeint, re-posé (ailes
basses au repos, queue et cou animés en plus), une selle est ajoutée, puis chaque image des animations est
figée en un modèle immobile. Ces fichiers modifiés sont distribués sous la même attribution (voir
`mod/Contents/mods/DragonBloodline/42/CREDITS.txt`).
