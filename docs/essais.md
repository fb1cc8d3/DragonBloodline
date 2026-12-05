# Essais : ce qui a été vu en jeu, ce qui reste à voir

Le détail de chaque version (ce qui a changé, ce qui a été vu, ✅ / ❌ / ⏳) est dans le
[CHANGELOG](../CHANGELOG.md). La liste à cocher des prochains essais en jeu est dans
[essais_0.7.md](essais_0.7.md) (le nouveau dragon) et [essais_0.6.md](essais_0.6.md). Ce document résume l'état des essais et reprend la partie « Tests en jeu » de
l'ancien README.

## État de la version 0.8.0

- **0.8.0 en jeu** (2026-12-05, 42.22.2, `-debug`, français, avec Knox Visitor) : en solo, 60 feuillets créés
  donnent les quatre familles (Pruitt 14, Sexton 16, Spurlock 17, Akers 13) et 30 carnets donnent 18 variantes de
  Knox ; les 11 imprimés nouveaux ou changés s'ouvrent dans la fenêtre du jeu, texte entier sur la feuille ; la
  courtepointe n'a pas d'imprimé ; C8 : « Ton dragon est mort », puis au rappel « Un autre dragon du Creux a répondu
  à ton sifflet », une seule fois ✅. Sur serveur dédié local et en partie hébergée : les variantes tirées par le
  serveur arrivent chez le joueur (20 sur 20) et C8 marche ✅ ([multijoueur.md](multijoueur.md#état-des-tests)).
- **Hors jeu** : bancs solo, histoire et multijoueur OK ; mutations : 277 sur 277 attrapées (`tests/mutations_04.py`, dont 10 pour la 0.8) ; contrôle des traductions sans erreur.

## État de la version 0.7.2

- **Solo** : testé en jeu jusqu'à la 0.5.3 (42.22.2, avec le mode debug). La 0.6.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-04 (souffle, endurance, dragon nerveux près des zombies : ✅ ; taches noires au sol en vol
  haut et dragon allégé trop anguleux : ❌, corrigés en 0.6.1). La 0.7.0 a été essayée en jeu **sans
  `-debug`** le 2026-12-05 : le nouveau dragon est jugé bon, aucune erreur du mod dans `console.txt` ✅ ; le détail
  point par point reste à faire ⏳ ([essais_0.7.md](essais_0.7.md)). La 0.7.1 ne change que les images de
  présentation (icône, affiche, aperçu, images du README), la 0.7.2 que le « hello » du multijoueur.
- **Hors jeu** : la 0.7.2 passe les bancs d'essai (solo, histoire, multijoueur `--real` et son autotest) ;
  elle attrape les 267 mutations sur 267 (`tests/mutations_04.py`) ; le contrôle des traductions (8 dossiers de
  langue) ne trouve aucune erreur.
- **Multijoueur** : écrit pour les serveurs dédiés et les parties hébergées, vérifié par le banc hors jeu qui sépare
  le serveur des joueurs. **Essayé en jeu le 2026-12-05** avec la 0.7.1 (serveur dédié local et deux jeux sur un
  Mac) : connexion, reconnexion, appel, passager, vol, souffle, déconnexion en vol et griffe de défense ✅ ; premier
  « hello » perdu 5 fois sur 5 ❌, corrigé en 0.7.2 et vérifié en jeu le jour même ✅. **Pas encore à deux sur deux
  ordinateurs** ⏳.
  Détail : [multijoueur.md](multijoueur.md#état-des-tests).

## Pas encore vu en jeu ⏳

Une partie entière sans mode debug ; le vol haut depuis la correction des cases noires (0.6.1) ; la fiche du dragon
(aussi à la manette) ; une journée de faim ; un dragon trop nerveux pour être monté ; son retour 12 heures après une
fuite ; les Manuels ; la nuit ; la robe Pie calcaire ; les images 2D ; une ancienne sauvegarde (0.3, 0.4) ; les
quatre nouvelles langues ; le multijoueur sur deux ordinateurs (la griffe qui défend, lien 80, a été vue à l'essai
multijoueur local). La liste complète, point par point, avec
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
vol haut, souffle, incendies). Le multijoueur (0.3.0) a été essayé en jeu pour la première fois le 2026-12-05 (voir
plus bas).

La 0.4, le 2026-11-29, passe le banc solo (`real`), le banc multijoueur (`--real`, scénarios a à p), le banc de
l'histoire et les mutations ; la 0.4.2 (robes) passe les cinq bancs (solo avec et sans les vraies données,
multijoueur `--real` avec le scénario q, `--selftest`, histoire) et 81 mutations sur 81 ; la 0.4.3 (formes) les passe
aussi (scénario multijoueur r ; formes vérifiées avec les données du mod), avec 95 mutations sur 95 ; la 0.5
(besoins, relecture, interface du dragon) aussi (scénarios solo 11 et 12, scénario multijoueur s), avec 243
mutations sur 243 ; la 0.6 (stabilisation, allègement, langues) aussi, avec 263 mutations sur 263 (265 sur 265 en
0.6.1). Des essais en jeu en solo ont suivi pour les 0.4.0, 0.5.0 à 0.5.3 (`console.txt`, captures et avis du
joueur), puis pour la 0.6.0 sans `-debug` (voir plus haut). Détail dans le [CHANGELOG](../CHANGELOG.md).

Le 2026-12-05, essai multijoueur réel en local avec la 0.7.1 : un serveur dédié et deux jeux sur le même Mac (J1, et
J2 en Dragonnier), `console.txt` des deux jeux et journaux du serveur. Le premier « hello » y était perdu à chaque
connexion : la 0.7.2 le corrige (vérifié en jeu l'après-midi même : `snap` reçu 0,2 s et 0,7 s après le premier
« hello », sans renvoi, aucune erreur Lua), et le banc multijoueur modélise désormais ce que l'essai a montré (commande perdue
pendant `OnCreatePlayer`, écran « Cliquez pour commencer » où les messages du serveur arrivent avant le premier
tick). Détail dans le [CHANGELOG](../CHANGELOG.md) (0.7.2).

## Fichiers lus après un essai

`~/Zomboid/console.txt` (lignes `[DragonBloodline]`, écrites avec `-debug` ou avec l'option du joueur *Journal de
test (console.txt)*), les vidéos et captures du joueur (gardées privées, jamais dans le dépôt) et son avis. En
multijoueur, les lignes du serveur et des joueurs sont décrites dans [multijoueur.md](multijoueur.md).
