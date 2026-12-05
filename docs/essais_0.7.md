# Essais en jeu de la 0.7 « le dragon plus beau »

La 0.7 ne change que **l'aspect du dragon** : le maillage retravaillé dans Blender (version D de la page de
comparaison), ses textures et ses images 2D. Aucune règle du jeu ne change. Les points encore ouverts de la 0.6 sont
dans [essais_0.6.md](essais_0.6.md).

Coche au fur et à mesure. À la fin, dis-moi « lis le journal » : je lis `~/Zomboid/console.txt`, puis j'écris les
résultats dans le CHANGELOG (✅ ❌ ⏳).

Durée : environ 30 min, en solo. Le mode debug est permis : il aide à voir les quatre robes.

---

## A. Chargement

Le mod pèse 97 Mo au lieu de 53 Mo en 0.6.2 : les images 3D ont 7 780 triangles au lieu de 3 292 (8 020 pour les
formes), et les textures sont deux fois plus fines (2048 × 1024).

- [ ] Options > Mods > Lignée du dragon : coche **« Journal de test (console.txt) »**.
- [ ] Le chargement de la partie n'est pas nettement plus long qu'en 0.6.2.
- [ ] Dans le journal : `3D: preloading 236 dragon model frames (all robes)`, puis `3D: model frames preloaded (N draws
      in X s)`. Note la durée X (le préchargement dure au moins 4 s).
- [ ] Aucune ligne `3D model item missing` ni `texture missing`.
- [ ] Au premier appel du dragon (touche ←), il apparaît tout de suite en 3D : ni icône à sa place, ni dragon
      invisible un moment.
- [ ] Le jeu reste fluide quand le dragon est à l'écran, posé et en vol (images par seconde comme en 0.6.2).

## B. Les quatre robes

Pour les voir toutes : nouvelles parties, ou les dragons sauvages qui passent (option « Robes des dragons » cochée).
Zoom au maximum, de jour puis de nuit.

- [ ] **Rouille des collines** (forme habituelle) : cornes plus longues, crête de piques sur le cou et la queue, bord
      des ailes festonné, fer de lance au bout de la queue ; corps lisse, sans facettes ; écailles nettes, avec du
      relief.
- [ ] **Noir de gouffre** (massif) : ses grosses cornes ouvertes, la crête et le reste comme la Rouille.
- [ ] **Gris de rivière** (élancé) : ses petites cornes, la crête.
- [ ] **Pie calcaire** (vieux bélier) : ses cornes enroulées ne traversent ni le cou ni les premières piques de la
      crête, au repos comme en vol ; pendant l'attaque, la patte avant passe devant la corne, pas au travers.
- [ ] Sur les quatre : pas de couleurs mélangées par bandes (sens des UV), pas de zone noire sur le corps ou les
      ailes, la selle a ses couleurs (cuir, tapis bleu).

## C. Selle et cavalier

- [ ] En selle sur ton dragon posé, puis en vol : le cavalier est assis dans la selle, ni enfoncé dans le dos ni en
      l'air.
- [ ] (si possible) Pareil sur une autre forme : massif, élancé ou bélier.
- [ ] La fiche du dragon (clic droit > Info) montre la nouvelle image du dragon à gauche (crête, fer de lance).

## D. Le souffle

- [ ] Souffle (→) en vol et posé : les flammes sortent de la gueule, pas de devant le museau ni du cou.

## E. Images 2D de secours

- [ ] Options du jeu > Affichage : décoche « Affichage des objets 3D ». Le dragon est dessiné en 2D, avec la crête et
      le fer de lance ; recoche l'option ensuite.

---

## Ce que je regarde dans le journal

- la durée du préchargement (`3D: model frames preloaded`) ;
- `3D model item missing`, `texture missing` ou toute erreur `DragonBloodline` ;
- les lignes `fire breath` (portée du souffle) et `mounted dragon` (hauteur de la selle, `z=`).
