# Essais en jeu de la 0.6 « stable »

Cette liste rassemble ce qui n'a **jamais été vu en jeu** jusqu'à la 0.5.3, plus les changements de la 0.6. Les
points déjà vérifiés (voir `CHANGELOG.md`) ne sont pas répétés : vol, souffle, vrais incendies, montée au-dessus
des toits, nourrir, caresser, renommer, fuite au nid, partie reprise en selle.

Coche au fur et à mesure. À la fin de chaque partie, dis-moi « lis le journal » : je lis `~/Zomboid/console.txt`
(et `~/Zomboid/coop-console.txt` pour la partie à deux), puis j'écris les résultats dans le CHANGELOG (✅ ❌ ⏳).

Durée : partie A environ 30 min, partie B environ 20 min, partie C environ 20 min, partie D environ 40 min à deux.

---

## A. Solo SANS mode debug (le plus important)

Pourquoi : tous les essais ont été faits avec `-debug`. Sans debug, le jeu refuse au cavalier le « passage à travers
les murs » (vérifié dans le code du jeu). Les joueurs de Steam jouent sans debug.

Avant :
- [ ] Lance le jeu **normalement depuis Steam**, sans `-debug`.
- [ ] Options > Mods > Lignée du dragon : coche **« Journal de test (console.txt) »**, pour que le mod écrive ce
      qu'il fait (sans cette case et sans debug, il n'écrit que ses erreurs).
- [ ] Nouvelle partie, nouveau personnage.
- [ ] Options de la partie > page **Lignée du dragon** : l'info-bulle de « Les dragonniers sont épargnés » parle du
      trait **Présenté au Creux** et du métier **Dragonnier** (0.6.2).

À la création du personnage :
- [ ] Le métier **Dragonnier** est dans la liste, avec son icône (tête de dragon grise) et sa description.
- [ ] Il coûte 8 points ; il donne le trait « Présenté au Creux ».

En jeu :
- [ ] La **Lettre de Mémé** est dans l'inventaire ; clic droit > Inspecter : elle se lit, avec le nom de ton dragon.
- [ ] Fenêtre des compétences : **Dressage de dragon** est là (niveau 2 au départ).
- [ ] Siffle ton dragon (touche ←) : il vient de son nid et se pose.
- [ ] **Cours** jusqu'à ton dragon et monte tout de suite (←), décolle (↑), vole **au ras des arbres**, puis **le
      long d'un mur de bâtiment**, puis **au-dessus d'un toit**. Le cavalier reste-t-il assis ? Le dragon se
      bloque-t-il ? Aucun saut de clôture ni choc contre un mur en selle.
- [ ] Pose-toi **près d'un mur**, **près d'arbres** et **près d'une clôture basse** ; redécolle vers la clôture.
- [ ] Descends (←) près d'un mur : à pied, ton personnage **ne traverse plus les murs**.
- [ ] Ton dragon posé, toi en selle : clic droit > Info. Nourrir et Renommer sont grisés avec « Mets pied à terre ».
- [ ] À pied : « Info » est grisé à 8 cases de ton dragon posé, et s'ouvre à 3 cases.
- [x] (vu le 2026-12-04 avec la 0.6.0, sans debug) Souffle (→) sur des zombies.
- [x] (vu le 2026-12-04 avec la 0.6.0, sans debug : la jauge baisse, le dragon se fatigue) Vole jusqu'à **épuiser
      l'endurance** : un avertissement, puis le dragon se pose seul.
- [ ] Pose-toi au milieu de quelques zombies quelques secondes : pas d'erreur rouge à l'écran.
- [ ] Quitte la partie en selle, recharge : tu es toujours en selle.
- [ ] **Le dragon complet** (revenu en 0.6.1) : zoom au maximum sur ton dragon posé, puis en vol. Les cornes, la
      queue et la selle sont-elles lisses ? Dans le journal : `3D: preloading 236 dragon model frames`, et aucune
      ligne `3D model item missing`.
- [ ] **Vol haut** (0.6.1) : monte au plus haut et vole au-dessus de la forêt et de la ville. Plus aucune tache
      noire carrée sur le sol.

---

## B. Prendre soin du dragon (solo, debug permis)

Le mode debug est permis ici : il rend le temps plus rapide à régler.

- [ ] Clic droit sur ton dragon posé > **Info** : la fiche s'ouvre (barres de lien, faim, santé, humeur) ; ferme-la.
- [ ] Laisse passer **une journée de jeu** (dors, ou accélère le temps) sans le nourrir : la faim monte, l'icône
      de faim apparaît dans la colonne à côté de tes moodles, la ligne au-dessus du cavalier dit « a faim ».
- [ ] Nourris-le (viande crue) : la faim baisse.
- [x] (vu le 2026-12-04 avec la 0.6.0 : nerveux près des zombies ; le refus de monter reste à voir) Pose-le près de
      **plusieurs zombies** : il devient nerveux (moodle), puis refuse qu'on le monte s'il est très
      nerveux.
- [ ] Après une **fuite au nid** (santé à 0), attends **12 heures de jeu** : il revient au sifflet, avec un peu de
      santé.
- [ ] Lis un **Manuel du dragonnier** (si tu en trouves un, ou avec le menu debug des objets) : l'XP de Dressage
      monte plus vite ensuite.

---

## C. Ce qui ne se voit pas souvent (solo, debug permis)

- [ ] **De nuit** : le dragon est assombri comme le reste du monde, les flammes éclairent.
- [ ] **Dans le brouillard** (menu debug > météo) : le dragon s'efface comme le reste.
- [x] (vu le 2026-12-04 avec la 0.5.3, dans le brouillard : griffe à l'avant-bras) **Un dragon sauvage attaque** un personnage qui n'est **pas** Dragonnier : nouvelle partie, personnage sans
      le métier ; pour aller vite, règle à la création de la partie « Chance d'attaque (%) » à 100 et « Heures entre
      deux passages » à 0,25. Reste dehors : il pique, te fait tomber ou te griffe.
- [ ] **La robe Pie** (forme « Vieux bélier »), la seule jamais vue : nouveaux Dragonniers jusqu'à en tomber sur une
      (5 % des dragons), ou regarde les dragons sauvages.
- [ ] Options > Affichage et performances > décoche **« Affichage des objets 3D »** : le dragon est en images 2D.
      Vole dans les 8 directions, **surtout vers le haut de l'écran** : il reste visible (en 0.5.3 il pouvait
      disparaître vers le nord). Recoche ensuite.
- [ ] **À la manette** (si tu en as une) : ouvre « Info » puis ferme la fiche avec B ; les boutons remarchent.
- [ ] **Une vieille partie** (0.5.3 ou avant) chargée en 0.6 : ton dragon est toujours là, avec son nom et son
      lien.

---

## D. À deux (multijoueur)

Déjà vu à l'essai local du 2026-12-05 (0.7.1, un serveur dédié et deux jeux sur le même Mac) : appel, passager,
vol, souffle, déconnexion en vol, griffe, reconnexion ✅ ; le premier « hello » perdu ❌, corrigé en 0.7.2 et vérifié
en jeu le jour même (détail : [CHANGELOG](../CHANGELOG.md)). Reste à le voir à deux, sur deux ordinateurs.

Il faut un ami avec le jeu, ou un 2e ordinateur. Le plan des mods Knox (`KnoxVisitor/docs/multijoueur/
test_multijoueur.md`) explique comment héberger : on peut faire les deux le même jour.

Avant :
- [ ] Ton ami doit avoir **exactement la même version** du mod (environ 97 Mo depuis la 0.7.0 : je te prépare un zip).
- [ ] Héberger > Modifier les réglages : ajoute Dragon Bloodline **avant** DÉMARRER.
- [ ] Lance avec `-debug` et mets-toi administrateur, pour avoir les lignes du serveur dans `coop-console.txt`.
- [ ] Options de partie, page « Lignée du dragon », pour aller vite : décoche **« Progression du dragonnier »**
      (tout débloqué, comme au niveau 10) et mets **« Lien avec ton dragon »** à 10. Un passager demande un lien
      d'au moins 60 : avec ce réglage, nourris ton dragon une fois et caresse-le une fois (30 → 80 environ).

Essais :
- [ ] Toi en Dragonnier : ton ami te **voit voler**, assis, à la bonne hauteur, et voit les flammes.
- [ ] Ton dragon posé, toi en selle : ton ami monte **en passager** derrière toi (flèche gauche) ; vous volez
      ensemble ; posez-vous, il descend sans dégâts.
- [ ] Ton ami (non Dragonnier) se fait **attaquer par un dragon sauvage** : la blessure reste.
- [ ] Le souffle allume un **vrai incendie** (niveau 5 de Dressage, ou option « Progression » décochée) : ton ami
      le voit brûler.
- [ ] Ton ami **nourrit ton dragon** (option « Nourrir le dragon d'un autre » cochée) : la viande quitte son
      inventaire.
- [ ] Déconnecte-toi **en plein vol** avec ton ami en passager : le dragon se pose, ton ami descend sans dégâts.
- [ ] Ton ami crée un Dragonnier : chacun a son dragon, avec sa robe.
- [ ] Avec l'option « Le dragon peut mourir » cochée : quand un dragon meurt, ses moodles disparaissent chez son
      Dragonnier.

---

## Ce que je regarde dans le journal

- Aucune ligne `ERROR` ni `STACK TRACE` qui cite `DragonBloodline`.
- `rider pinned`, `ride resumed`, `rider was standing` (ne doit plus apparaître), `breath #…`, `dragon #… fed by …`,
  `needs of dragon …`, `claw:`.
- En multijoueur : `hello sent to the server` puis `snap received` chez chaque joueur, `hello from …` sur le serveur
  (0.7.2 : dès la connexion), `ride relay …` (son compteur `fast` dira si la limite de vitesse du serveur peut
  être resserrée contre la triche), `remote rider … pinned …`.
- Sans debug, option « Journal de test » décochée : aucune ligne `[DragonBloodline]`, sauf les `ERROR`.
