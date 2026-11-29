# Plan de la version 0.5 : ton dragon comme un animal

Suite du [plan 0.4](plan_0.4.md) (choix du joueur 1C, 2C, 3B, 4B ; les robes et leurs formes sont venues en 0.4.2 et
0.4.3). La 0.5 apporte la partie « dragon » de la progression (2C) et ses besoins d'animal (3B) : **lien, faim, santé,
humeur**, la **fiche du dragon** et le **menu** pour s'en occuper, et le **caractère de chaque robe**. Recherches :
[08](recherche/08_animaux_du_jeu.md) § 2-5 (comment le jeu fait pour ses animaux : `AnimalData`, `ISAnimalUI`,
confiance, faim, stress, Élevage) et [10](recherche/10_dragon_actuel_equilibrage.md) § 4 (leviers L8, L11, L13, où
les brancher, § 5 architecture). Le joueur a demandé de commencer la 0.5 ; il la testera plus tard.

Règles de toujours : le serveur décide (lien, faim, santé, humeur, objets retirés), envoie au propriétaire seul
(`dst`) ; solo = même code ; Kahlua (pas de `next`, `ZombRand`) ; chaînes du code en ASCII (`tests/sim_lore.lua` § 6) ;
chaque règle vérifiée par les bancs et une version cassée qui échoue ; toute image (fiche, jauges, icônes) passe par
une page de variantes montrée au joueur avant d'être intégrée.

Toutes les valeurs ci-dessous sont des valeurs de départ, réglables par options de partie ; l'agent qui implémente
peut les ajuster s'il le justifie dans son rapport.

> **Après la relecture de la 0.5** (2026-11-29) : ce qui arrive à un dragon posé passe en **temps réel** (zombies
> collés −1/600 de santé par seconde chacun, zombies autour +0,04 de stress par seconde chacun), les récompenses du
> repas vont au prorata de la faim retirée (0,1 = gain plein) avec un repas toutes les 2,5 s au plus, le dragon d'un
> joueur déconnecté est figé, au nid sa faim ne dépasse pas 0,5, un dragon d'une partie d'avant la 0.5 commence au
> lien 60, et la griffe défend aussi le propriétaire à pied à 2 cases. Interface choisie par le joueur : fiche B,
> moodles C et ligne A, icônes « Écailles ». Les valeurs à jour sont dans le [README](../README.md#soccuper-de-ton-dragon-05)
> et `DBL_Needs.lua` ; ce plan garde les valeurs de départ.

## Les quatre besoins

Données de chaque dragon à soi (ModData du serveur, mises à jour une fois par minute de jeu dans `step`, avec
rattrapage du temps passé au nid ou hors ligne par `d.needsAt` ; les dragons sauvages n'en ont pas) :

| Besoin | Valeur | Monte / gagne | Baisse / perd | Effets |
|---|---|---|---|---|
| **Lien** `d.bond[compte]` | 0-100 ; départ 30 (le dragon « t'a senti le soir de ta Présentation ») ; dragons d'avant la 0.5 : 40 | nourrir à la main +3 ; caresser +2 (une fois par heure de jeu, comme `petTimer`) ; 1 par 2 minutes de vol ensemble ; brûler des zombies ensemble +1 par souffle | affamé (faim > 0,8) −1 par heure de jeu ; jamais vu depuis 3 jours de jeu −1 par jour ; blessé par son propre feu −2 | < 20 : il peut refuser le sifflet (vient 1 fois sur 2) ; ≥ 40 : endurance qui baisse 10 % moins vite ; ≥ 60 : il accepte un passager (en plus du niveau 4 de compétence) ; ≥ 80 : il vient de 2 fois plus loin et défend son cavalier posé (griffe un zombie collé au cavalier toutes les 3 s) |
| **Faim** `d.hunger` | 0 (repu) à 1 | +0,33 par jour de jeu ; +0,02 par minute de vol ; +0,01 par souffle | nourrir : viande crue ou cuite de l'inventaire, selon son poids (environ 1 kg = −0,1) | > 0,5 : endurance maximale 75 % ; > 0,8 : ne souffle plus, refuse de décoller, perd du lien et de la santé |
| **Santé** `d.health` | 0-1 | repos (posé ou au nid) +0,1 par heure de jeu, +50 % repu | posé : chaque zombie collé (1,2 case) −0,01 par seconde ; ses incendies sous lui ; famine −0,05 par heure | < 0,5 : vitesse et endurance −20 % ; à 0 : il s'enfuit au nid et ne vient plus pendant 12 heures de jeu, puis revient à 0,3 (pas de mort, option « Le dragon peut mourir » décochée par défaut) |
| **Humeur** `d.stress` | 0-100 | zombies près de lui posé +2 par zombie par minute ; faim > 0,5 +1 par heure ; blessé +5 ; longue absence | repos +5 par heure ; caresse −10 ; nourriture −5 | > 60 : vient 50 % plus lentement ; > 80 : refuse d'être monté pendant 10 minutes de jeu (texte « trop nerveux ») |

**Caractère des robes** (rapport 11 § 4 B, page des robes) : Rouille *calme* (stress × 0,7) ; Noir de gouffre
*ombrageux* (stress × 1,5, mais à l'aise la nuit : stress × 0,8 la nuit) ; Gris de rivière *docile* (lien gagné × 1,5) ;
Pie calcaire *robuste* (santé regagnée × 2). Option « Robes » décochée : aucun caractère.

## S'occuper de son dragon (menu clic droit sur ton dragon posé, à côté de toi)

Comme `AnimalContextMenu` du jeu (rapport 08 § 5.4) : un sous-menu au nom du dragon :
- **Info** : ouvre la fiche du dragon ;
- **Caresser** : action chronométrée (3 s, animation du jeu adaptée), lien +2 et humeur −10, une fois par heure de jeu,
  XP de Dressage +2 ; grisé avec une bulle si trop tôt ;
- **Nourrir** > liste des viandes de l'inventaire (crues ou cuites, pas pourries) : action chronométrée, le **serveur
  retire l'objet** et applique faim, lien, humeur ; XP de Dressage +2 ;
- **Renommer** (existe depuis la 0.4).
Le jeu dit pourquoi une entrée est grisée (trop loin, il vole, pas de viande, déjà caressé).

## La fiche du dragon

Une fenêtre comme la fiche des animaux du jeu (`ISAnimalUI` : image à gauche, lignes « nom : valeur » à droite) :
nom, robe, forme, lien, faim, santé, humeur, endurance, charges du souffle, compétence du cavalier. Comme pour les
animaux, le détail dépend du niveau de Dressage (niveau < 3 : mots « affamé », « nerveux » ; ≥ 3 : chiffres ; ≥ 5 :
caractère de la robe). **Son aspect et celui des jauges du dragon monté (aujourd'hui un texte) passent d'abord par une
page de variantes** : la mécanique peut avancer sans eux, avec la fiche la plus simple possible en attendant.

## Options de partie nouvelles
Faim (vitesse, × 1 ; 0 = jamais faim), santé (dégâts des zombies, × 1 ; 0 = invulnérable), lien (vitesse, × 1),
« Le dragon peut mourir » (décochée), humeur (cochée). Une partie d'avant garde le comportement par défaut.

## Tests
Bancs : chaque besoin monte et baisse comme le tableau, avec rattrapage du temps ; chaque effet chez le joueur et
vérifié par le serveur ; nourrir et caresser (objet retiré par le serveur, une seule fois, refus si trop loin ou en
vol, message forgé refusé) ; paliers du lien ; caractères des robes ; options ; migration d'une partie 0.4 ;
multijoueur (le propriétaire seul reçoit les besoins ; un autre joueur ne peut ni nourrir ni caresser un dragon qui
n'est pas le sien ; option : nourrir celui d'un autre ?). En jeu : tout, plus tard (le joueur testera).
