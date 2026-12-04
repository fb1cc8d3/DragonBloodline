# Recherches (2026-11-27, Project Zomboid 42.22.2)

Rapports des quatre agents de recherche lancés pour la version 0.2 (rendu 3D, feu), tels qu'ils ont été
rendus. « V » = vérifié dans les fichiers ou le code du jeu, « I » = déduit, à vérifier en jeu.
Les dossiers de travail cités dans les rapports étaient temporaires (leurs chemins ont été retirés) ; les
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
| [08_animaux_du_jeu.md](08_animaux_du_jeu.md) | 2026-11-29 : les animaux du jeu (caractéristiques, gènes, fiche `ISAnimalUI`, Élevage et XP, multijoueur) et ce qu'un dragon peut en reprendre (0.4–0.5) |
| [09_competence_et_cout_du_trait.md](09_competence_et_cout_du_trait.md) | 2026-11-29 : une compétence de mod (`media/perks.txt`), l'XP en multijoueur, les livres ; le coût de tous les traits et métiers du jeu ; options de prix et de progression (0.4) |
| [10_dragon_actuel_equilibrage.md](10_dragon_actuel_equilibrage.md) | 2026-11-29 : tout ce que le dragon de la 0.3.2 donne, avec les chiffres, pourquoi c'est trop fort, 13 leviers d'équilibrage (0.4–0.5) |
| [11_univers_histoire.md](11_univers_histoire.md) | 2026-11-29 : l'univers du jeu (événement de Knox), les moyens de raconter une histoire en jeu pour un mod, trois directions pour les dragons, noms (0.4) |
| [12_icones.md](12_icones.md) | 2026-11-29 : icônes du jeu mesurées (32 × 32 pour les objets, 64 × 64 et 4 gris pour les métiers), trois styles proposés au joueur ; scripts dans `../outils/icones/` (0.4) |
| [13_robes.md](13_robes.md) | 2026-11-29 : robes du dragon : 12 versions peintes (3 par robe), rendus comparables, faisabilité (même maillage, une texture et un script de modèle par robe), démonstration de forme ; R1, N3, G1, P3 retenues ; outils dans `../outils/robes/` (0.4.2) ; § 9 : les trois formes de la 0.4.3 (massif, élancé, vieux bélier : méthode, preuve, contrôle, mesures, intégration ; `../outils/formes_dragon.py`) |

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
