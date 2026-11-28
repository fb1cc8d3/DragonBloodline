# Recherches (2026-11-27, Project Zomboid 42.22.2)

Rapports des quatre agents de recherche lancés pour la version 0.2 (rendu 3D, feu), tels qu'ils ont été
rendus. « V » = vérifié dans les fichiers ou le code du jeu, « I » = déduit, à vérifier en jeu.
Les chemins `/private/tmp/...` cités dans les rapports étaient des dossiers de travail temporaires ; les
outils utiles ont été copiés dans `outils/`, les images dans `images/`.

| Rapport | Sujet |
|---|---|
| [01_dragon_3D_animal.md](01_dragon_3D_animal.md) | un dragon 3D animé construit comme un animal du jeu (squelette, animations, vol, cavalier) |
| [02_formats_et_supports_3D.md](02_formats_et_supports_3D.md) | formats 3D lus par le jeu (.fbx, .glb, .x) et façons d'afficher un modèle 3D qui bouge (`Render3DItem`, véhicule…) |
| [03_modeles_de_dragons_et_textures.md](03_modeles_de_dragons_et_textures.md) | modèles de dragons et textures de feu sous licence libre (liens, licences, mesures) |
| [04_feu.md](04_feu.md) | feu : lumières dynamiques, flammes du jeu, mélange additif, feux au sol, sons, effet proposé |
| [05_mp_reseau.md](05_mp_reseau.md) | multijoueur : quel code tourne où, messages client ↔ serveur, ModData, joueurs en ligne, modèle d'autorité (0.3) |
| [06_mp_vol_anticheat.md](06_mp_vol_anticheat.md) | multijoueur : position des joueurs envoyée, joueur en l'air chez les autres, anti-triche, noclip, animation, comment tester (0.3) |
| [07_mp_effets.md](07_mp_effets.md) | multijoueur : vrais feux, zombies en feu, blessures d'un autre joueur, sons, objets créés par un client (0.3) |

Outils (`outils/`, Python standard, lancés avec `python3 -I`) :
- `disasm.py`, `jd.py`, `xref.py`, `find_ref.py`, `lvt.py` : lire le code compilé du jeu (`projectzomboid.jar`) ;
- `api.py` : signatures des fonctions Lua du jeu d'après Umbrella ;
- `inspect_gltf.py`, `render_glb.py` : examiner et dessiner un modèle .glb (avec squelette et animations) ;
- `gen_fire.py`, `sim_preview.py`, `pngio.py` : textures de feu et maquette de l'effet (`images/fire_preview.png`).

Crédits des images de `images/` :
- `bocdagla_fly_t0.png`, `bocdagla_idle.png` : rendus du modèle « Low Poly Dragon Model 3D » par bocdagla
  (https://bocdagla.itch.io/low-poly-dragon), licence Creative Commons Attribution (CC BY ; version actuelle
  CC BY 4.0 : https://creativecommons.org/licenses/by/4.0/) ; non modifié, rendu par `outils/render_glb.py`.
- `mattbas_fly_t0.png` : rendu du modèle « Simple 3D Dragon Model » par MattBas
  (https://opengameart.org/content/simple-3d-dragon-model), licence CC BY-SA 4.0
  (https://creativecommons.org/licenses/by-sa/4.0/) ; non modifié, rendu par `outils/render_glb.py`. Ce
  modèle n'est pas utilisé par le mod (candidat écarté, voir le rapport 03) ; ce rendu reste sous CC BY-SA 4.0.
- `fire_preview.png`, `textures_sheet.png` : maquette et textures de feu générées par `outils/gen_fire.py`
  et `outils/sim_preview.py` (aucune ressource de tiers).
