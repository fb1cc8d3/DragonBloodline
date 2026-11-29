# Plan des versions 0.4 et 0.5 : l'univers du dragon

Demande du joueur (2026-11-29) : « améliorer le lore du dragon ; il pourrait avoir des caractéristiques un peu comme
les autres animaux, avec une genre de compétence à acquérir ; le dragon est tellement cheaté que 4 points ce n'est pas
cher ; mets plusieurs agents ». Quatre recherches : [08](recherche/08_animaux_du_jeu.md) (animaux du jeu),
[09](recherche/09_competence_et_cout_du_trait.md) (compétence de mod, coût des traits),
[10](recherche/10_dragon_actuel_equilibrage.md) (dragon actuel, abus, leviers),
[11](recherche/11_univers_histoire.md) (univers, moyens de raconter). Page de choix privée, quatre choix à trois
versions ; **choix du joueur : 1C, 2C, 3B, 4B** (les recommandations).

| Choix | Version retenue |
|---|---|
| 1. Prix | **1C** — un métier « Dragonnier » à −8 points (comme Vétéran) ; le trait n'est plus choisi seul |
| 2. Progression | **2C** — une vraie compétence « Dressage de dragon » (le cavalier) **et** un lien avec son dragon (le dragon) |
| 3. Dragon | **3B** — un dragon à soi, avec nom, endurance, souffle à charges, faim, santé, humeur et une fiche comme les animaux du jeu |
| 4. Histoire | **4B** — « Les Familles du Creux » (rapport 11 § 4 B), avec la pincée du dossier de l'armée de 1958 |

Livraison en deux versions : **0.4** (métier, compétence, dragon à soi, endurance, souffle à charges, histoire) puis
**0.5** (lien, faim, santé, humeur, fiche et menu du dragon), chacune testée en jeu avant la suivante.

Règles de toujours : solo et multijoueur (`docs/multijoueur.md` : le serveur décide, messages `DBL.toServer` /
réponses du serveur, appel direct en solo) ; Kahlua (pas de `next`, pas de `math.random` : `ZombRand`) ; chaque
nouvelle règle vérifiée par les bancs `tests/sim_dbl.lua` et `tests/sim_mp.lua` ; tout choix d'image passe par une page
de variantes montrée au joueur avant d'être intégré (icônes provisoires du jeu en attendant).

## 0.4

### Métier « Dragonnier » (1C) — rapport 09 § B, C.1 E3
- Métier `dragonbloodline:dragonrider_job` (script `character_profession_definition`, déclaré dans
  `media/registries.lua` comme le jeu déclare ses métiers), `Cost = -8`, `GrantedTraits = dragonbloodline:dragonrider`,
  `XPBoosts = DBL_DragonHandling=2;Husbandry=1` (syntaxe exacte à prendre dans `character_professions.txt` du jeu),
  icône provisoire d'un métier du jeu.
- Trait `dragonbloodline:dragonrider` : `IsProfessionTrait = true`, `Cost = 0` (plus choisissable seul). Un personnage
  qui l'a déjà le garde ; `DBL.isRider` inchangé.
- Textes du métier et du trait : histoire 4B (« présenté au Creux »).

### Compétence « Dressage de dragon » (2C, partie cavalier) — rapport 09 § A, C.2 P1
- `media/perks.txt` : `VERSION = 1,` puis `perk DBL_DragonHandling { parent = FarmingCategory, translation =
  DBL_DragonHandling, passive = false, xp1 = 40, xp2 = 60, xp3 = 90, xp4 = 130, xp5 = 180, xp6 = 240, xp7 = 310,
  xp8 = 390, xp9 = 480, xp10 = 580 }` (le jeu multiplie par 1,5 : niveau 10 ≈ 3 750 XP, ≈ 10 h de vol).
- Option de partie `MultiplierConfig.DBL_DragonHandling` (obligatoire : sinon le jeu plante si l'administrateur coupe
  le multiplicateur global, rapport 09 § A.7) et option du mod `DragonBloodline.SkillXP` (× sur l'XP, défaut 1).
- Noms : `IGUI_perks_DBL_DragonHandling` = « Dressage de dragon » / "Dragon Handling" ; une description par niveau
  (`IGUI_perks_DBL_DragonHandling_Description<N>`) qui dit ce que le niveau débloque.
- XP donnée **par le serveur** (`addXp(joueur, Perks.FromString("DBL_DragonHandling"), n)`, solo : même appel) :
  1 XP par 10 s de vol monté (cavalier seulement) ; +1 par zombie enflammé (4 au plus par souffle) ; +3 pour un
  atterrissage doux ; +2 pour un appel réussi (au plus une fois par heure de jeu).
- Paliers (option `DragonBloodline.Progression`, activée par défaut ; désactivée = tout permis, comme en 0.3) :

| Niveau | Débloque |
|---|---|
| 0 | appeler, monter ; voler jusqu'à 2 étages au-dessus du sol ; vitesse × 0,7 ; pas de course en vol |
| 1 | 3 étages |
| 2 | le souffle (délai 6 s, enflamme les zombies, **sans** vrai incendie) |
| 3 | la course en vol ; vitesse × 0,85 |
| 4 | 5 étages ; un passager |
| 5 | le souffle allume de vrais incendies ; délai 4 s |
| 6 | vitesse × 1,0 |
| 7 | 7 étages |
| 8 | délai du souffle 3 s |
| 9 | endurance qui baisse 10 % moins vite |
| 10 | vitesse × 1,1 |

  Le serveur vérifie les mêmes limites (altitude, passager, souffle) avec le niveau qu'il connaît.

### Ton dragon (3B, partie 1) — rapport 10 § L12, rapport 08 § 5
- Un dragon par compte (`d.owner` = nom du compte, jamais le numéro en ligne), `d.name` tiré au hasard dans la liste du
  rapport 11 § 6, créé à la première demande du compte (ou à la création d'un personnage Dragonnier). Il ne disparaît plus :
  « au loin » il est **au nid** (position gardée), l'appel le fait venir de là (temps de trajet selon la distance, plafonné).
- Seul le propriétaire le monte ; un passager (n'importe qui) monte derrière lui comme en 0.3. Les dragons sauvages ne
  se montent plus.
- Renommer : clic droit sur ton dragon posé > « Renommer » (30 caractères au plus, vérifié par le serveur).
- Fonction partagée `DBL.familyDragonName(player)` (nom du dragon du compte, ou nil) pour les textes de l'histoire.
- Parties d'avant la 0.4 : le premier appel d'un dragonnier sans dragon lui en donne un (le dragon de famille qu'il
  montait s'il y en a un, sinon un nouveau) ; aucun dragon sauvage n'est effacé.

### Endurance en vol — rapport 10 § L1
- `d.stamina` de 0 à 1, gardée et décidée par le serveur, envoyée au propriétaire. Vol de croisière : plein → vide en
  5 minutes réelles au niveau 0 (−4 % de consommation par niveau de compétence, palier 9 en plus) ; montée et course × 2 ;
  chaque souffle −0,05. Remonte posé ou au nid : 0 → 1 en 2 minutes réelles.
- À 25 % : texte d'avertissement ; à 0 : le dragon descend et se pose tout seul ; il ne redécolle qu'à 30 %.
- Affichage en 0.4 : textes au-dessus du personnage et pourcentage dans le texte du dragon monté ; la jauge dessinée
  viendra avec la fiche (0.5, page de variantes).

### Souffle à charges — rapport 10 § L4, L5
- 3 charges (option `DragonBloodline.BreathCharges`), +1 toutes les 20 minutes de jeu (option
  `DragonBloodline.BreathRechargeMinutes`), décidées par le serveur ; délai entre deux souffles selon le niveau (tableau).
- 6 zombies enflammés au plus par souffle (option `DragonBloodline.BreathMaxZombies`) ; jamais un zombie sous un toit
  ou dans un bâtiment ; vrais incendies seulement à partir du niveau 5 (et si l'option « Le souffle brûle » est cochée).

### Histoire (4B) — rapport 11 § 3, § 4 B, § 6
- **Lettre de Mémé** : objet lisible donné au personnage Dragonnier à sa création (côté serveur), texte du rapport 11
  avec le nom de son dragon (`DBL.familyDragonName`, « Vieille-Rouille » par défaut).
- Objets lisibles à trouver (butin, rares) : **Page de Bible de famille** (maisons de campagne), **Carnet du nid**
  (granges, cabanes de chasse), **Note du dossier BRAISE** (bureaux militaires, la pincée de 1958).
- **Manuel du dragonnier**, volumes 1 à 3 : livres de compétence pour `DBL_DragonHandling` (table `SkillBook` du jeu,
  multiplicateurs comme les livres du jeu ; rapport 09 § A.10), rares (librairies, maisons de campagne).
- 4 conseils d'écran de chargement (`UI_quick_tip…`), textes du métier, du trait, des options.
- Icônes : provisoires (icônes du jeu), puis page de variantes (métier, lettre, page de Bible, carnet, note, manuel).

### Tests de la 0.4
- Bancs : paliers (altitude, souffle, passager, vitesse) chez le joueur et sur le serveur ; XP donnée une fois, par le
  serveur ; endurance (atterrissage forcé à 0, pas de décollage sous 30 %) ; charges ; propriétaire seul ; dragon gardé
  au nid et rappelé ; migration d'une sauvegarde 0.3 ; objets et textes (scripts, traductions FR/EN).
- En jeu : création d'un personnage Dragonnier (métier, lettre), compétence dans la fenêtre des compétences, paliers,
  endurance, charges, nom du dragon ; multijoueur si possible.

## 0.5 (après le test de la 0.4)
- **Lien** (2C, partie dragon) : `d.bond[compte]` de 0 à 100 ; monte en nourrissant, caressant, volant ensemble ; baisse
  s'il a faim ou s'il est négligé ; paliers : 20 vient au sifflet, 40 se laisse monter longtemps, 60 accepte un passager,
  80 vient de loin et défend son cavalier (rapport 08 § 5.2).
- **Faim** (viande, menu « Nourrir », le serveur retire l'objet), **santé** (blessé par les zombies quand il est posé,
  guérit au repos), **humeur** (stress : vient moins vite, refuse d'être monté).
- **Fiche du dragon** dans le style de `ISAnimalUI` et menu clic droit Info / Caresser / Nourrir / Renommer ; jauges
  dessinées (page de variantes).
