# Journal des versions

Légende des tests en jeu : ✅ vérifié · ❌ problème · ⏳ pas encore testé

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
- ⏳ test en jeu : trait à la création, dragon affiché à la bonne taille et au bon endroit, ombre,
  battements d'ailes, sons, attaque, appel, montée, vol (le jeu a-t-il une case sous le personnage en
  l'air ? ligne « no square under rider » du journal), cavalier visible à travers l'image trouée,
  atterrissage sans blessure, souffle, options de partie
