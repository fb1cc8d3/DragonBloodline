# Journal des versions

Légende des tests en jeu : ✅ vérifié · ❌ problème · ⏳ pas encore testé

## 0.1.1 — 2026-11-27

Suite au test de la 0.1.0 : dragon posé, le cavalier était dessiné environ 1 m trop bas (le trou en forme
de cavalier montrait le décor, le personnage apparaissait en dessous) ; le dragon restait net et vif dans
un brouillard épais.

Cause trouvée dans le code du jeu : le jeu met à jour les personnages (dont la chute) APRÈS l'événement
OnPlayerUpdate, puis déclenche OnTick, puis dessine (IngameState : IsoWorld.update → onTick → dessin).
La 0.1.0 remettait le cavalier sur la selle dans OnPlayerUpdate : la chute du jeu passait ensuite. En vol, le
cavalier paraissait bien placé : sans doute parce que le jeu ne le fait pas tomber sans sol juste dessous
(à confirmer par la ligne de test « rider pinned »).
L'outil de vol du mode debug du jeu remet la hauteur dans OnTick, comme le fait maintenant le mod.

- Le cavalier est remis sur la selle dans OnTick (après la chute calculée par le jeu, juste avant
  l'affichage), et aussi avant sa mise à jour ; la vitesse de chute est remise à zéro à chaque image.
- La nuit, le dragon et son ombre s'assombrissent (lumière du jour du jeu) ; dans le brouillard, ils
  deviennent un peu transparents (jusqu'à 45 % visibles dans le brouillard le plus épais).
- Lignes de test : « rider pinned: game fall drop max … » (de combien le jeu fait descendre le cavalier,
  toutes les 5 s) et « weather: daylight … fog … » (une fois par heure de jeu).

Tests :
- ✅ simulation Lua hors jeu : le jeu simulé fait tomber le cavalier de 0,3 étage à chaque mise à jour ;
  au moment du dessin, il est bien sur la selle (vérifié à chaque image), en vol comme posé
- ⏳ test en jeu

## 0.1.0 — 2026-11-27

Première version.

- Trait **Lignée de dragonniers** (4 points) : seuls ces personnages peuvent appeler et monter un dragon ;
  les dragons ne les attaquent pas (option).
- **Dragons sauvages** : passent au-dessus de la région du joueur (1 dragon, un passage toutes les
  4 heures de jeu en moyenne) ; s'ils repèrent un personnage à découvert à moins de 30 cases, ils peuvent
  piquer sur lui (35 %) : griffes (1 ou 2 blessures, sans infection, chute) ou feu (1 à 3 brûlures).
  À l'abri (bâtiment, véhicule), le dragon renonce. Un passage sur 4, le dragon se pose un moment ; il
  attaque qui s'approche à moins de 6 cases (sauf la lignée).
- **Appel** (flèche gauche ou clic droit, dehors) : un dragon arrive et se pose à côté du dragonnier.
- **Vol** : touches de déplacement du jeu pour diriger (course = plus vite), flèches haut / bas pour
  l'altitude (jusqu'à 7 étages), flèche droite pour le souffle de feu (enflamme les zombies devant),
  descendre jusqu'au sol pour se poser, flèche gauche pour descendre du dragon. Le vol reprend après le
  chargement d'une partie sauvegardée en l'air.
- Dragon rouge rendu depuis un modèle 3D original : 8 directions, 3 positions d'ailes en vol, posé
  au sol, version « montée » trouée pour laisser voir le cavalier ; ombre au sol, flammes et fumée.
- Sons synthétisés : rugissement, grondement, 3 battements d'ailes, feu, griffes, sifflet d'appel.
- Options de partie : nombre de dragons, heures entre deux passages, chance d'attaque, blessures,
  dragonniers épargnés, vitesse de vol, le souffle met le feu au sol.
- Anglais et français.

Tests :
- ✅ simulation Lua hors jeu (API du jeu simulée, sans `next`, `math.random` ni `table.sort` comme Kahlua) :
  appel → atterrissage → en selle → vol à 6 étages → souffle (5 zombies enflammés dans le cône) →
  atterrissage → refus de descendre en l'air → descente (au sol, temps de chute 0) ; reprise du vol après
  un rechargement ; mort en vol ; personnage ordinaire : appel refusé, attaque aux griffes, aucune
  blessure à l'abri pendant 2000 s ; 10 arguments à chaque appel de dessin

Test en jeu du 2026-11-27 (42.22.2, solo, -debug, triches Invisible et God Mode cochées, brouillard épais),
d'après console.txt et deux vidéos :
- ✅ aucune erreur du mod dans le journal
- ✅ trait trouvé, personnage de la lignée reconnu
- ✅ appel : le dragon arrive de 70 cases et se pose à côté du personnage ; second appel : « already landed »
- ✅ en selle, vol au-dessus de la ville, battements d'ailes, ombre au sol, taille cohérente avec le décor
- ✅ souffle de feu : flammes jusqu'au sol, 2 zombies enflammés à chaque souffle (portée 9,7 et 9,9 :
  vol à environ 2 étages au-dessus du sol)
- ✅ le jeu a une case sous le personnage en vol (aucune ligne « no square under rider »)
- ✅ en vol, le cavalier se voit à travers l'image trouée
- ✅ atterrissage : image « posé » avec le cavalier
- ❌ posé, le cavalier est dessiné environ 1 m trop bas (corrigé en 0.1.1)
- ❌ le dragon n'est pas pris dans le brouillard (net et vif) ; il le serait de même la nuit (corrigé en 0.1.1)
- ⏳ descendre du dragon, attaque d'un dragon sauvage, dragon au repos, sons, options de partie,
  reprise du vol après chargement
