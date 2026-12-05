# Essais : ce qui a été vu en jeu, ce qui reste à voir

Le détail de chaque version (ce qui a changé, ce qui a été vu, ✅ / ❌ / ⏳) est dans le
[CHANGELOG](../CHANGELOG.md). La liste à cocher des prochains essais en jeu est dans
[essais_0.7.md](essais_0.7.md) (le nouveau dragon) et [essais_0.6.md](essais_0.6.md). Ce document résume l'état des essais et reprend la partie « Tests en jeu » de
l'ancien README.

## État de la version 0.7.1

- **Solo** : testé en jeu jusqu'à la 0.5.3 (42.22.2, avec le mode debug). La 0.6.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-04 (souffle, endurance, dragon nerveux près des zombies : ✅ ; taches noires au sol en vol
  haut et dragon allégé trop anguleux : ❌, corrigés en 0.6.1). La 0.7.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-05 : le nouveau dragon est jugé bon, aucune erreur du mod dans `console.txt` ✅ ; le détail
  point par point reste à faire ⏳ ([essais_0.7.md](essais_0.7.md)). La 0.7.1 ne change que les images de
  présentation (icône, affiche, aperçu, images du README).
- **Hors jeu** : la 0.7.1 passe les bancs d'essai (solo `real`, histoire, multijoueur `--real`) ; la 0.7.0 attrapait
  les 265 mutations sur 265 (`tests/mutations_04.py`), et la 0.7.1 ne change aucun fichier Lua ; le contrôle des traductions (8 dossiers de langue) ne trouve aucune
  erreur.
- **Multijoueur** : écrit pour les serveurs dédiés et les parties hébergées, vérifié par le banc hors jeu qui sépare
  le serveur des joueurs ; **pas encore essayé à deux en jeu** ⏳. Détail : [multijoueur.md](multijoueur.md).

## Pas encore vu en jeu ⏳

Une partie entière sans mode debug ; le vol haut depuis la correction des cases noires (0.6.1) ; la fiche du dragon
(aussi à la manette) ; une journée de faim ; un dragon trop nerveux pour être monté ; son retour 12 heures après une
fuite ; la griffe qui défend (lien 80) ; les Manuels ; la nuit ; la robe Pie calcaire ; les images 2D ; une ancienne
sauvegarde (0.3, 0.4) ; les quatre nouvelles langues ; le multijoueur. La liste complète, point par point, avec
les limites encore à vérifier : [technique.md](technique.md#limites-connues).

Déjà vus avec la 0.5.3 (2026-12-04, solo, `-debug`) : l'attaque d'un dragon sauvage (piqué, griffes, puis souffle de
feu), le dragon pâli dans un brouillard épais, les soins (caresser, nourrir, renommer) et l'XP de Dressage.

## Tests en jeu, version par version

Version 0.1.0 testée le 2026-11-27 (jeu 42.22.2, solo, `-debug`, triches Invisible et God Mode cochées, Retro Ray
Gun et Plasma Saber aussi chargés) : `~/Zomboid/console.txt` et deux vidéos de l'utilisateur. Versions 0.2.1 et
0.2.2 testées le 2026-11-28 (jeu 42.22.2, solo, `-debug`, de jour, sans brouillard, les mêmes mods chargés) :
`~/Zomboid/console.txt` et quatre vidéos de l'utilisateur. Version 0.3.1 testée en solo le 2026-11-28 (même
configuration) : `~/Zomboid/console.txt` et l'avis du joueur (aspect du dragon, vol, toits, incendies). Version 0.3.2
testée en solo le 2026-11-29 (même configuration) : `~/Zomboid/console.txt` et l'avis du joueur (cavalier visible en
vol haut, souffle, incendies). Le multijoueur (0.3.0) n'est pas encore essayé en jeu.

La 0.4, le 2026-11-29, passe le banc solo (`real`), le banc multijoueur (`--real`, scénarios a à p), le banc de
l'histoire et les mutations ; la 0.4.2 (robes) passe les cinq bancs (solo avec et sans les vraies données,
multijoueur `--real` avec le scénario q, `--selftest`, histoire) et 81 mutations sur 81 ; la 0.4.3 (formes) les passe
aussi (scénario multijoueur r ; formes vérifiées avec les données du mod), avec 95 mutations sur 95 ; la 0.5
(besoins, relecture, interface du dragon) aussi (scénarios solo 11 et 12, scénario multijoueur s), avec 243
mutations sur 243 ; la 0.6 (stabilisation, allègement, langues) aussi, avec 263 mutations sur 263 (265 sur 265 en
0.6.1). Des essais en jeu en solo ont suivi pour les 0.4.0, 0.5.0 à 0.5.3 (`console.txt`, captures et avis du
joueur), puis pour la 0.6.0 sans `-debug` (voir plus haut). Détail dans le [CHANGELOG](../CHANGELOG.md).

## Fichiers lus après un essai

`~/Zomboid/console.txt` (lignes `[DragonBloodline]`, écrites avec `-debug` ou avec l'option du joueur *Journal de
test (console.txt)*), les vidéos et captures du joueur (gardées privées, jamais dans le dépôt) et son avis. En
multijoueur, les lignes du serveur et des joueurs sont décrites dans [multijoueur.md](multijoueur.md).
