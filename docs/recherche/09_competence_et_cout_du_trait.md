# B — Une compétence « dragon » à gagner, et le vrai prix du trait Dragonnier (PZ 42.22.2)

Recherche en lecture seule pour Dragon Bloodline 0.3.2. Rien n'a été modifié dans le dépôt.
Abréviations : `<jeu>` = `~/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java` ;
`<jarx>` = classes déjà extraites du jar du jeu (dossier de travail temporaire, non conservé) ; `<ws>` = `~/Library/Application Support/Steam/steamapps/workshop/content/108600`.
Les preuves « Classe.méthode NNN » renvoient au décalage dans le bytecode (désassemblé avec `jd.py`).

## 0. En bref

- **Oui, un mod peut ajouter une vraie compétence en 42.22.2**, avec un simple fichier `media/perks.txt`
  (pas de Java, pas de Lua). Le jeu le lit au démarrage, côté joueur **et** côté serveur dédié. La compétence
  apparaît d'elle-même dans le panneau des compétences, monte de 0 à 10, porte un nom traduit
  (`IGUI_perks_<nom>`), et chaque niveau peut avoir sa propre description. Deux mods installés font déjà ça.
- Ajouter de l'XP proprement : **la fonction globale `addXp(joueur, perk, montant)`, appelée côté serveur**.
  En solo, le même appel marche (le jeu fait le travail sur place). Le serveur renvoie l'XP au joueur une fois par seconde.
- Deux pièges vérifiés dans le code du jeu : (1) sans bonus de départ dans la compétence, le jeu ne donne que
  **25 %** de l'XP ; (2) si l'admin désactive « Utiliser le multiplicateur global », le jeu **plante (NullPointerException)**
  à chaque gain d'XP dans une compétence de mod, sauf si le mod déclare l'option `MultiplierConfig.<nom>`.
- Prix du trait : aujourd'hui 4 points. Les traits positifs les plus chers du jeu coûtent **10** (Sportif, Fort), puis 8
  (Habile, Chasseur, Peau épaisse, Connaissance de la nature). Le « Sans emploi » donne +8 points, le Vétéran −8.
  Le jeu permet nativement : les exclusions entre traits, un trait réservé à un métier, et un trait qui en impose un autre
  qu'on ne peut pas retirer (comme « Métabolisme lent » qui impose « Surpoids »).

---

## A. Une nouvelle compétence (perk) ajoutée par un mod

### A.1 Le jeu lit `media/perks.txt` dans chaque mod

- `CustomPerks.init` (`<jarx>/characters/skills/CustomPerks.class`, 0–139) : pour chaque mod actif, il lit
  `<dossier de version>/media/perks.txt` (`getVersionDir()`, donc pour nous `mod/Contents/mods/DragonBloodline/42/media/perks.txt`),
  sinon `<common>/media/perks.txt`. Puis il crée un `PerkFactory.Perk` pour chaque compétence (`new Perk(id)` + `setCustom()`, 198–213),
  et l'enregistre avec `PerkFactory.AddPerk(perk, translation, parent, xp1…xp10, passive)` (292–354).
- Qui l'appelle (`xref.py`) :
  - côté joueur, `GameWindow.initShared` (97–109 : `PerkFactory.init` puis `CustomPerks.init` et `initLua`) ;
  - au changement de mods ou en rejoignant une partie, `Core.ResetLua` (105 `CustomPerks.Reset`, 108 `PerkFactory.Reset`,
    82 `Translator.loadFiles`, 218 `CustomPerks.init`, 224 `initLua`, puis 242 `ModRegistries.init` et 248 `ScriptManager.Load`) ;
  - sur le **serveur dédié** (et donc « Héberger », qui lance un serveur), `GameServer.doMinimumInit`
    (33 `loadMods`, 36 `LuaManager.init`, 39 `PerkFactory.init`, 45 `CustomPerks.init`, 51 `initLua`).
- Les compétences du mod sont donc créées **avant** les scripts (`ScriptManager.Load`). Un trait peut donc écrire
  `XPBoosts = DragonRiding=1`, et une recette `SkillRequired = DragonRiding:3`.
- `CustomPerks.initLua` (0–68) range chaque compétence dans la table Lua `Perks` : `Perks.DragonRiding` existe en Lua.
  Une compétence inconnue donne `Perks.FromString("X") == Perks.MAX` (`PerkFactory$Perks.FromString` : `getOrDefault(id, MAX)`).

### A.2 Le format exact (lu dans `CustomPerks.parse` et `parsePerk`)

```
VERSION = 1,                 /* obligatoire : sinon "invalid or missing VERSION" (parse 12–54) */
perk DragonRiding            /* seuls des blocs "perk" (sinon erreur "unknown block type", parse 86–116) */
{
    parent = Survivalist,    /* catégorie ; inconnue ou absente → None (init 257–290) */
    translation = DragonRiding, /* clé de nom ; absente → l'identifiant (parsePerk 66–113) */
    passive = false,         /* true = comme Force/Forme */
    xp1 = 40,  xp2 = 60,  xp3 = 90,  xp4 = 130, xp5 = 180,
    xp6 = 240, xp7 = 310, xp8 = 390, xp9 = 480, xp10 = 580,
}
```

- `xpN` = XP **pour passer** du niveau N−1 au niveau N ; une valeur absente ou ≤ 0 reste à 0 (parsePerk 142–209).
- Le jeu **multiplie chaque palier par 1,5** : `PerkFactory.AddPerk(…Z)` 35–139 (`xpN = (int)(xpN × 1.5)`).
  Le total d'un niveau = somme des paliers (`Perk.getTotalXpForLevel` 0–39).
- Les compétences du jeu : 50, 100, 200, 500, 1000, 2000, 3000, 4000, 5000, 6000 (`PerkFactory.init`, par ex. Axe 55–91),
  soit après ×1,5 un total de **32 775 XP** pour le niveau 10 ; Forme et Force : 1000 à 100 000, `passive` (`PerkFactory.init` 1243–1317).
- L'identifiant (`DragonRiding`) est sans préfixe : la table `Perks` est commune à tous les mods, il faut un nom peu courant
  (ex. `DBL_DragonRiding`).

### A.3 La catégorie (parent)

Catégories du jeu (perks au parent `None`, `PerkFactory.init`) et leur nom FR (`<jeu>/media/lua/shared/Translate/FR/IG_UI.json`) :
`PhysicalCategory` « 1. Physique » (l. 223), `Firearm` « 2. Combat - Armes à feu » (l. 225), `Crafting` « 3. Artisanat » (l. 192),
`Combat` (mêlée), `Survivalist` « 5. Survie » (l. 203), `FarmingCategory` « 6. Activités agricoles » (l. 224). `Agility` existe mais sans enfant.

- Le panneau range chaque compétence sous son parent : `ISCharacterInfo.loadPerk`
  (`<jeu>/media/lua/client/XpSystem/ISUI/ISCharacterInfo.lua:268–282`, `if perk:getParent() ~= Perks.None`) et crée une
  section par parent (`createChildren`, l. 27–31). **Rien à coder pour l'affichage.**
- Choix logiques : `Survivalist` (Survie) ou `PhysicalCategory` (Physique, choisi par le mod PoolPit pour la natation).
- **Une catégorie à soi est possible** : `CustomPerks.init` crée d'abord tous les perks du fichier (1re boucle), puis résout les
  parents (2e boucle) ; un perk du mod peut donc être le parent d'un autre (`perk DBL_Dragons { parent = None … }` puis
  `parent = DBL_Dragons`). Le panneau ferait une section « 7. Dragons ». Aucun mod installé ne le fait : **à tester en jeu**.

### A.4 Nom, descriptions par niveau, icône

- Nom : `Translator.getText("IGUI_perks_" + translation)` (`AddPerk` 7–19 ; refait par `PerkFactory.initTranslations`, appelé par
  `Translator.loadFiles`). Le mod met dans `Translate/FR/IG_UI.json` : `"IGUI_perks_DBL_DragonRiding": "Dressage de dragon"`.
- Infobulle : `ISSkillProgressBar.lua:77–78` affiche `IGUI_perks_<id>_Description` puis, si elle existe,
  `IGUI_perks_<id>_Description<N>` pour le niveau survolé. Idéal pour écrire « Niveau 4 : souffle de feu ».
- Icône : **aucune**. Le panneau dessine des cases génériques (`ISSkillProgressBar.lua:245–246`, `SkillUnit_Fill.png`).
  Seuls le trait (`Texture = …`, déjà fait) et un métier (`IconPathName`, lu par `Texture.trygetTexture`) ont une icône.

### A.5 Sauvegarde, retrait du mod

- L'XP est enregistrée **par nom** : `IsoGameCharacter$XP.savePerk` écrit `perk.getId()`, `loadPerk` relit le nom → `FromString`.
- Si le mod est retiré, `loadPerk` rend `null` et `XP.load` (59–93) saute la ligne : la sauvegarde reste lisible.

### A.6 Ajouter de l'XP, lire le niveau (signatures vérifiées dans `IsoGameCharacter$XP`)

| Appel Lua | Ce que fait le jeu (preuve) |
|---|---|
| `player:getXp():AddXP(perk, n)` | seulement si `player:isLocalPlayer()` ; sinon **rien** (AddXP(Perk,F) 0–36). Sur un serveur, le joueur n'est pas local → ne marche pas. |
| `player:getXp():AddXP(perk, n, sansMult)` | idem ; `sansMult=true` saute tous les multiplicateurs (AddXP(…FZ) 29–44). |
| `player:getXp():AddXP(perk, n, sansMult, halo)` | idem + texte « +n XP » au-dessus du joueur. |
| `player:getXp():AddXPNoMultiplier(perk, n)` | retire seulement le multiplicateur de livre le temps de l'appel. |
| `player:getXp():AddXP(perk, n, callLua, doXPBoost, remote)` | sans test « joueur local » ; `callLua` et `remote` ne servent plus (seul `halo` est lu, 1271). |
| **`addXp(player, perk, n)`** (global) | serveur : `GameServer.addXp` ; client MP : **rien** ; solo : `getXp():AddXP` (`LuaManager$GlobalObject.addXp` 0–38). |
| `addXpNoMultiplier(player, perk, n)` | pareil, sans multiplicateurs (`doXPBoost=false`). |
| `addXpMultiplier(player, perk, mult, min, max)` | multiplicateur de livre ; serveur → paquet `AddXPMultiplier` au joueur. |

- `GameServer.addXp(p, perk, n, sansMult, halo)` (0–62) : vérifie la connexion du joueur et `canModifyPlayerStats`
  (vrai pour son propre joueur), puis `AddXP(perk, n, false, !sansMult, true, halo)`, puis `updateXpChecker()` (l'anti-triche note le nouveau total).
- Lire : `player:getPerkLevel(perk)` (0–10), `player:getXp():getXP(perk)` (total), `perk:getTotalXpForLevel(n)`.
- Le gain est ignoré si le personnage dort (`AddXP` 1–10) et plafonné au total du niveau 10 (200–221).

### A.7 Les multiplicateurs appliqués (`AddXP(…ZZZZ)`, branche `doXPBoost`, 225–823)

1. **Bonus de départ** du personnage dans cette compétence (`XPBoosts` du métier/des traits) : 0 → ×0,25 ; 1 → ×1 ;
   2 → ×1,33 ; 3 et plus → ×1,66 ; **pas de bonus du tout → ×0,25** (490–509 ; exceptions : Sprint, Forme, Force).
   → Un dragonnier sans `XPBoosts = DBL_DragonRiding=…` apprendrait 4 fois moins vite.
2. Surdoué ×1,3, Lent d'esprit ×0,7, Pacifiste ×0,75 (armes), Futé ×1,3 (si parent = Crafting) (511–731).
3. Multiplicateur de livre s'il dépasse 1 (738–756).
4. Option de partie : si « Utiliser le multiplicateur global » (défaut **vrai**, `SandboxOptions$MultiplierConfig.<init>` 37–40) →
   × `MultiplierConfig.Global` (défaut 1,0). **Sinon** le jeu lit l'option `MultiplierConfig.<id du perk>` (791–822)
   **sans test de nullité** : pour une compétence de mod, l'option n'existe pas → `NullPointerException`.
   La liste des options du jeu est figée (champs `xpMultiplierAxe`… de `SandboxOptions$MultiplierConfig`).
   **Correctif** (utilisé par Fletcher, voir A.10) : déclarer dans `sandbox-options.txt`
   `option MultiplierConfig.DBL_DragonRiding { type = double, min = 0.0, max = 1000.0, default = 1.0, page = DragonBloodline, translation = … }`.

### A.8 Les événements

- `Events.AddXP(personnage, perk, montant final)` : déclenché **seulement si `GameClient.client` est faux** (solo ou serveur),
  `AddXP` 1346–1364. Umbrella (`library/events.lua:94`) le marque « (Client) » : le code dit l'inverse.
- `Events.LevelPerk(personnage, perk, niveau, monte)` : `IsoGameCharacter.LevelPerk` 160–177. Le son de niveau part du serveur
  (`sendObjectChange(PLAY_GAIN_EXPERIENCE_LEVEL_SOUND)`, `AddXP` 1056–1069). Le texte « +1 Dressage » (`HaloTextHelper.addTextWithArrow`)
  utilise l'index local du joueur : sur un serveur, il ne s'affiche probablement pas chez le joueur → le mod l'enverra lui-même.

### A.9 Multijoueur : qui décide de l'XP

- **Le serveur.** Il renvoie toute l'XP (et les traits) au joueur **une fois par seconde** :
  `NetworkPlayerManager.update` (statsUpdateLimit = 1000 ms, `<clinit>` 17–23) → `NetworkPlayerAI.syncXp` → paquet `PlayerXp`
  dont `write` contient `XP.save` (qui écrit aussi `CharacterTraits.save`) ; le joueur le relit avec `XP.load` (`PlayerXpPacket.parse` 33–43),
  qui vide puis remplit sa table d'XP. Une XP ajoutée seulement chez le joueur serait donc écrasée en moins d'une seconde.
- L'inverse existe (`SyncXp(joueur)`, paquet `PlayerXp` du joueur vers le serveur, `LuaManager$GlobalObject.SyncXp`) mais il donne
  la main au joueur sur son XP : à éviter. Une anti-triche `AntiCheatXPUpdate` contrôle la hausse : au plus
  1000 × multiplicateur × bonus par intervalle (`isPerkXpGrowthRateTooHigh` 38–56).
- **Façon propre pour le mod** : compter l'XP dans le code serveur qui existe déjà (`DBL_Server.lua`) et appeler `addXp`.
  - Le temps de vol : dans `step(dt)` (`DBL_Server.lua:679–727`), qui tourne sur le serveur **et en solo** (appelé par
    `World.onTick` en solo, l. 740–747) ; un dragon monté a `d.state == "mounted"`, `d.r` (cavalier), `d.motion`, `d.z`/`d.ground`.
  - Le souffle : `H.breath` (`DBL_Server.lua:598`), déjà contrôlé (cavalier, 2,5 s entre deux souffles).
  - Solo : `DBL.toServer` appelle directement `Server.handle` (`DBL_Net.lua:97–108`) et `addXp` passe par `getXp():AddXP` (joueur local) : même code.
  - Le joueur lit `getPerkLevel` pour son interface et ses limites (altitude), **le serveur revérifie** (comme il le fait déjà pour le trait).
- Ce que je n'ai pas pu prouver : le délai exact de la première synchro à la connexion, et l'affichage du texte de niveau chez le joueur.

### A.10 Livres, magazines, recettes

- **Livres de compétence : réutilisables.** La lecture cherche `SkillBook[item:getSkillTrained()]`
  (`<jeu>/media/lua/shared/TimedActions/ISReadABook.lua:38, 105, 337`) ; le multiplicateur vient de `maxMultiplier1…5`
  (l. 491–503) et s'applique par `addXpMultiplier` (l. 115 et 339). La table est créée par `SkillBook = {}`
  (`<jeu>/media/lua/server/XpSystem/XPSystem_SkillBook.lua:1`). Il suffit donc :
  - d'un fichier `lua/server/…` qui fait `require "XpSystem/XPSystem_SkillBook"` puis
    `SkillBook["DBL_DragonRiding"] = { perk = Perks.DBL_DragonRiding, maxMultiplier1 = 3, … maxMultiplier5 = 16 }` ;
  - d'objets comme `BookCarpentry1` (`<jeu>/media/scripts/generated/items/literature.txt:6310–6322` : `SkillTrained`, `LvlSkillTrained = 1`,
    `NumLevelsTrained = 2`, `NumberOfPages`).
  - Condition : donner l'XP **avec** multiplicateurs (`addXp`, pas `addXpNoMultiplier`), sinon le livre n'a aucun effet — d'où l'option `MultiplierConfig` (A.7).
- **Magazine qui apprend une recette** : indépendant de la compétence. Exemple de l'auteur : `RayGunMagazine` avec
  `LearnedRecipes = RRG_AssembleRayGun` (`RetroRayGun/…/RRG_Items.txt:138–152`) et la recette `NeedToBeLearn = true`
  (`RRG_Recipes.txt:17–26`, avec `SkillRequired = Electricity:4`, `xpAward = Electricity:30`). Une recette du mod pourra
  demander `SkillRequired = DBL_DragonRiding:3` ou donner `xpAward = DBL_DragonRiding:5` (Fletcher l'annonce ; à tester).

### A.11 Mods du Workshop installés qui ajoutent une compétence (données lues, rien exécuté)

| Mod | ID Workshop | Ce qu'il fait |
|---|---|---|
| Fletcher: Archery Overhaul 0.13.0 | 3813857786 | `mods/Fletcher/42/media/perks.txt` : `perk Archery { parent = Firearm, xp1 = 50 … xp10 = 3000 }`. `sandbox-options.txt:16–22` : `option MultiplierConfig.Archery`, avec le commentaire « sans elle, chaque gain d'XP en Tir à l'arc levait une NullPointerException » (confirme A.7). `lua/server/Fletcher/SkillBook.lua` : `require "XpSystem/XPSystem_SkillBook"` + `SkillBook["Archery"]`. `lua/shared/Fletcher/Skill.lua:47–63` : `addXp` dans un `pcall`, et en cas d'erreur `AddXPNoMultiplier` × son propre multiplicateur. Trait `fletcher:archer` (coût 6) avec `XPBoosts = Archery=2;Carving=1`. Livres `BookArchery1…5` (`SkillTrained = Archery`). |
| Yeah it's water bitch (PoolPit) 2.2.6 | 3816856700 | `mods/yeahbitch/42/media/perks.txt` : `Swimming` et `BreathHolding`, `parent = PhysicalCategory`, paliers du jeu (50…6000). |

### A.12 L'alternative si on ne veut pas de vraie compétence

Un « niveau de lien » rangé par le mod dans sa ModData globale du serveur (`DBL.store()`, `DBL_Core.lua:86–91`), indexé par nom de compte
(`DBL.userName`), envoyé au joueur avec les messages existants (`hello`/`snap`), affiché dans une petite fenêtre du mod.
Avantages : aucun piège du système d'XP du jeu (×0,25, NPE, anti-triche), le serveur décide déjà de tout. Limites : pas dans le panneau des
compétences, pas de livres du jeu, une fenêtre à écrire, et il faut remettre le lien à zéro quand le personnage meurt
(la ModData globale suit le monde, pas le personnage ; événement serveur de mort à vérifier).

---

## B. Le coût du trait

### B.1 Les fichiers et la règle des points

- Traits : `<jeu>/media/scripts/generated/characters/character_traits.txt` (97 définitions). Métiers :
  `<jeu>/media/scripts/generated/characters/character_professions.txt` (25).
- Clés acceptées pour un trait (`CharacterTraitDefinitionScript.loadCharacterTraitDefinition`, extrait dans `dragon_univers/jar/`) :
  `CharacterTrait, UIName, Cost, UIDescription, IsProfessionTrait, DisabledInMultiplayer, GrantedRecipes, GrantedTraits, XPBoosts,
  MutuallyExclusiveTraits, Texture` ; toute autre clé → erreur. Métier (`CharacterProfessionDefinitionScript`) :
  `CharacterProfession, UIName, Cost, UIDescription, GrantedRecipes, GrantedTraits, XPBoosts, IconPathName`.
- Points à dépenser = points des traits + **coût du métier** + `CharacterFreePoints` − pénalité des traits négatifs
  (`<jeu>/media/lua/client/OptionScreens/CharacterCreationProfession.lua:855–861`). `CharacterFreePoints = 0` par défaut
  (`<jeu>/media/lua/shared/Sandbox/Apocalypse.lua:84`). Pour un métier, un coût **positif donne** des points (Sans emploi +8).
- Un trait positif coûte `Cost` points (`addTrait`, l. 640), un négatif en rend.

### B.2 Traits positifs (49), du plus cher au moins cher (ligne dans character_traits.txt)

| Coût | Trait | Effet (résumé) | L. |
|---|---|---|---|
| 10 | Sportif | court plus vite et plus longtemps ; Forme +4 | 58 |
| 10 | Fort | recul en mêlée, porte plus ; Force +4 | 922 |
| 8 | Habile | constructions plus rapides et solides ; 4 compétences +1, recettes | 401 |
| 8 | Chasseur | Visée, Pistage, Discrétion, Lame courte, Boucherie +1 ; pièges | 494 |
| 8 | Peau épaisse | moins de griffures et morsures | 956 |
| 8 | Connaissance de la nature | herbes médicinales, outils de pierre ; 4 compétences +1 | 1073 |
| 6 | Connaissances de forgeron, Bagarreur, Régénération rapide, Surdoué (XP +30 %), En forme (Forme +2), Ouïe fine, Ancien scout, Robuste (Force +2) | | 91, 126, 292, 303, 358, 600, 832, 910 |
| 5 | Gymnaste, Randonneur, Tireur amateur | +1 dans 1–2 compétences | 391, 472, 515 |
| 4 | Mordu d'adrénaline, Joueur de baseball, Brave, Oeil de lynx, Pêcheur, Gracieux, Herboriste, Bricoleur, Passe inaperçu, Coureur, Organisé, Résistant, Couturier amateur — **et le Dragonnier actuel** | | 3, 80, 115, 270, 347, 380, 446, 505, 536, 590, 755, 821, 945 |
| 3 | Cuisinier passionné, Futé, Mécanicien amateur, Éveillé, Nyctalope | | 180, 215, 655, 679, 711 |
| 2 | Artisan, Adroit, Lecteur rapide, Brevet de secourisme, Jardinier, Inventif, Estomac d'acier, Appétit d'oiseau, Petite soif, Maçon amateur, Nutritionniste, Homme de plein air, Tailleur | | 36, 248, 314, 337, 369, 547, 569, 611, 622, 643, 721, 766, 1061 |
| 1 | Fou du volant | conduit très vite | 899 |

### B.3 Traits négatifs (32)

| Points rendus | Traits (ligne) |
|---|---|
| 12 | Sourd (226) |
| 10 | Illettré (525), En très mauvaise forme (990, Forme −4), Faible (1014, Force −5) |
| 8 | Peau fine (967) |
| 6 | Désorganisé (259), Faiblard (325), Sommeil léger (580), En mauvaise forme (776), Lent d'esprit (877) |
| 5 | Asthmatique (48), Hématophobe (435), Pacifiste (800) |
| 4 | Agoraphobe (14, panique dehors), Claustrophobe (147), Visible (169, repéré plus facilement), Dur d'oreille (413), Appétit d'ogre (424), Paresseux (690), Enclin à la maladie (810) |
| 3 | Régénération lente (855), Fumeur (888) |
| 2 | Maladroit (25), Pataud (158), Lâche (204), Grande soif (483), Myope (844), Lecteur lent (866), Estomac fragile (1026), Métabolisme lent (1037), Métabolisme rapide (1049) |
| 1 | Conducteur du dimanche (934) |

Traits « de métier » (16, `IsProfessionTrait = true`, absents des listes) : Bûcheron (70), Forgeron (104), Cambrioleur (137),
Cuisinier (193), Insensible (237), Herboriste (459), Inventif (558), Tireur d'élite (633), Mécanicien (668), Noctambule (701),
Nutritionniste (732), Obèse (743), Surpoids (788), Maigre (978), Très maigre (1002), Émacié (281, coût −10).

### B.4 Métiers (points donnés au départ)

+8 Sans emploi ; +2 Cuistot de fast-food, Couturier ; 0 Docteur (Médecine +6), Agriculteur, Pompier, Bûcheron, Infirmier, Éleveur ;
−2 Menuisier, Chef, Maçon, Électricien, Pêcheur pro, Réparateur, Agent de sécurité ; −4 Ingénieur, Mécanicien, Ferronnier,
Garde forestier, Policier ; −6 Cambrioleur, Professeur de fitness, Forgeron ; **−8 Vétéran** (Visée +2, Rechargement +2, trait Insensible).
(`character_professions.txt`, lignes 3–250.)

### B.5 Ce que le jeu permet pour encadrer un trait

- **Exclusions** : `MutuallyExclusiveTraits = base:agoraphobic;base:cowardly`. Les déclarer d'un seul côté suffit à l'écran :
  choisir le trait retire ceux de sa liste (`doTestForMutuallyExclusiveTraits`, l. 660–681) ; et un trait est grisé si **sa** liste
  contient un trait déjà pris (`isTraitExcluded` l. 683–690 → `CharacterTraitDefinition.isMutuallyExclusive` 1–15, qui regarde aussi les traits imposés).
- **Réservé à un métier** : `IsProfessionTrait = true` ⇒ `isFree()` vrai (`CharacterTraitDefinition.isFree` = `isProfessionTrait`) ⇒ absent
  des deux listes (`populateTraitList` l. 891–899, `populateBadTraitList` l. 902–911), donné par le `GrantedTraits` d'un métier.
  Il faut alors `CharacterProfession.register("dragonbloodline:…")` dans `registries.lua` (fonction listée par Umbrella,
  `library/java/zombie/scripting/objects/CharacterProfession.lua:95`).
- **Trait imposé** (contrepartie) : `GrantedTraits = …` sur un trait. Il est ajouté gratuitement, **sans rendre de points**
  (`addTrait` l. 649–654 : il va dans `freeTraits`, seul le coût du trait choisi compte). Exemple du jeu : Métabolisme lent
  (−2) impose Surpoids (l. 1037/1046), Métabolisme rapide impose Maigre (l. 1049/1058). Pour qu'on ne puisse pas l'enlever, le trait
  imposé doit être `IsProfessionTrait = true` (`removeTrait` l. 692–695 : `if trait:isFree() then return end`). Un trait normal imposé,
  comme Visible, pourrait être retiré et ferait perdre 4 points : à éviter.
- **Un trait « gratuit » (Cost = 0) non lié à un métier n'apparaît dans aucune liste** (l. 896 et 907 exigent un coût > 0 ou < 0).
- **Même trait, deux versions** (choisi ou donné par un métier) : le jeu le fait pour Cuisinier (`cook` coût 3 / `cook2` métier, exclus
  l'un l'autre, l. 180/193), Mécanicien, Herboriste, Forgeron, Nutritionniste, Inventif.
- `DisabledInMultiplayer` : aucun fichier Lua du jeu ne le lit (grep vide) ; pz-scripts-data le dit sans effet
  (`data/blocks/character_trait_definition.yaml`).
- `XPBoosts = DBL_DragonRiding=1` sur le trait ou le métier donne le niveau de départ **et** évite le ×0,25 (A.7).

### B.6 Comment le mod le déclare aujourd'hui

- `registries.lua:6` : `CharacterTrait.register("dragonbloodline:dragonrider")`.
- `scripts/DragonBloodline/DBL_Traits.txt:14–23` : `Cost = 4`, `IsProfessionTrait = false`, ni exclusion, ni trait imposé, ni `XPBoosts`.
- Test en jeu : `DBL.isRider(player)` = `player:hasTrait(CharacterTrait.get(ResourceLocation.of(DBL.TRAIT_ID)))` (`DBL_Core.lua:70–83`),
  vérifié côté serveur pour l'appel (`H.call`, `DBL_Server.lua:413–418`). Le passager n'a pas besoin du trait (`DBL_Server.lua:555`).
- Ce que donnent ces 4 points dès la première minute : vol jusqu'à 7 étages (`DBL.MAX_ALT`, `DBL_Core.lua:28`), 7 cases/s ×1,8 en
  courant (`DBL_Ride.lua:45–46`), souffle toutes les 3 s qui enflamme zombies et bâtiments (4 vrais feux au plus,
  `DBL_Server.lua:35–38`), dragons sauvages inoffensifs (option `RidersAreSafe`), un passager. C'est plus que Sportif + Fort réunis.

---

## C. Propositions

### C.1 Le coût d'entrée (3 options)

**E1 — Coût 10 et exclusions.** `Cost = 10`, `MutuallyExclusiveTraits = base:agoraphobic;base:cowardly` (peur du dehors, panique : un
dragonnier ne peut pas l'être ; cela retire aussi deux traits négatifs « faciles » pour payer).
- Pour : deux lignes ; aussi cher que les meilleurs traits du jeu (Sportif, Fort) ; parties en cours inchangées.
- Contre : avec Sans emploi (+8) et un petit trait négatif, on l'a quand même dès le départ ; la puissance reste entière dès la première minute.

**E2 — Coût 6 et une contrepartie imposée.** `Cost = 6` + `GrantedTraits = dragonbloodline:dragonmark`, un trait du mod
`IsProfessionTrait = true`, `Cost = 0` (impossible à retirer, comme Surpoids pour Métabolisme lent). Exemple : « Marque du dragon » —
l'odeur du dragon attire les zombies (le mod ajoute un bruit quand le dragon se pose ou rugit), ou « Sang chaud » (soif et faim plus rapides,
à coder). Variante sans code : imposer `base:underweight` (Maigre, trait de métier du jeu, Forme −1).
- Pour : le prix se paie aussi en jouant ; mécanisme natif prouvé (l. 1037/1046) ; la contrepartie peut être réglable par une option.
- Contre : il faut coder l'effet d'un trait maison ; un trait imposé du jeu (Maigre) est moins « dragon ».

**E3 — Un métier « Dragonnier ».** Métier `dragonbloodline:dragonrider_job`, `Cost = -8` (comme Vétéran), `GrantedTraits =
dragonbloodline:dragonrider` (passé en `IsProfessionTrait = true`, `Cost = 0`), `XPBoosts = DBL_DragonRiding=2` si compétence, icône `IconPathName`.
Option : garder aussi un trait choisi plus cher (`dragonrider` coût 10) et une version métier (`dragonrider_prof`), exclus l'un l'autre,
comme `cook`/`cook2` ; `DBL.isRider` testerait les deux.
- Pour : le vrai prix est de renoncer à un métier (Médecine +6, Mécanique, Électricité…) ; identité claire ; tout est natif.
- Contre : ne se combine avec aucun métier ; un nouvel objet à traduire et une icône à dessiner ; il faut garder l'ancien identifiant pour les personnages existants.

### C.2 La progression (3 options)

Repères pour le calcul (dans mes propositions, les paliers sont ceux de A.2 : 40…580, ×1,5 par le jeu) :
cumul 60 / 150 / 285 / 480 / 750 / 1110 / 1575 / 2160 / 2880 / 3750 XP. À 6 XP par minute de vol, cela fait environ 0,2 / 0,4 / 0,8 / 1,3 / 2,1 / 3,1 /
4,4 / 6 / 8 / 10,4 h de vol. Avec les paliers du jeu, le niveau 10 demanderait 91 h de vol (calcul fait avec `python3 -I`).

**P1 — Une vraie compétence « Dressage de dragon » (recommandée).**
- Gagner de l'XP (serveur, `addXp`) : 1 XP par 10 s de vol (accumulé dans `step`) ; +1 par zombie enflammé par le souffle (plafond par souffle) ;
  +3 pour un atterrissage en douceur ; +2 pour un appel réussi (au plus une fois par heure de jeu) ; plus tard, nourrir ou soigner le dragon si ces actions existent.
  Livres « Manuel du dragonnier » 1 à 5 (multiplicateurs ×3…×16) et un magazine qui apprend une recette (sifflet, selle).
- Paliers (exemple) : 0 appeler, monter, voler à 2 étages, vitesse ×0,7, pas de course · 1 3 étages · 2 souffle (6 s, sans incendie) ·
  3 course en vol · 4 5 étages + passager · 5 souffle toutes les 4 s + vrais incendies · 6 le dragon vient de plus loin et attend plus longtemps ·
  7 altitude 7 · 8 souffle toutes les 3 s, 4 feux · 9–10 vitesse ×1,1, piqué plus rapide. Les paliers vont dans `IGUI_perks_<id>_Description<N>`.
- Code : `perks.txt` (≈20 lignes), option `MultiplierConfig` (5), traductions (≈14 clés × 2 langues), XP dans `DBL_Server.lua` (≈60),
  limites côté joueur (`DBL_Ride.lua`, `DBL_Fire.lua`) et contrôle serveur (`H.ride`, `H.breath`, `H.board`, `Sim.call`) (≈100), `XPBoosts` sur le trait ;
  livres en option (≈80 + icônes + butin). Environ 300 lignes.
- Multijoueur : le serveur décide (`GameServer.addXp`), le jeu renvoie l'XP chaque seconde, la sauvegarde suit le personnage, l'anti-triche
  est tenu à jour (`updateXpChecker`). Solo : même code. À prévoir : le message « niveau gagné » envoyé par le serveur (`Events.LevelPerk` côté serveur → `sendServerCommand`).

**P2 — Un niveau de lien gardé par le mod.**
- Gagner : mêmes actions, stockées dans `DBL.store()` (serveur) par nom de compte ; 5 rangs plutôt que 10.
- Paliers : les mêmes, en 5 rangs. Fenêtre « Lien du dragon » (ISPanel) ou ligne dans l'infobulle.
- Code : stockage (≈40), synchro dans `hello`/messages (≈40), fenêtre (≈150), limites (≈100), traductions. Environ 350 lignes, sans livres du jeu.
- Multijoueur : simple et sûr (le serveur garde déjà les dragons) ; il faut gérer la mort du personnage et un nouveau personnage sur le même compte.

**P3 — Les deux : compétence du cavalier + confiance d'un dragon à soi.**
- La compétence (P1) règle le pilotage (altitude, vitesse, souffle). Un dragon personnel (propriétaire et nom dans la fiche du dragon ;
  aujourd'hui `Sim.call` prend n'importe quel dragon proche ou en crée un, `DBL_Sim.lua:261–299`) gagne une confiance en étant nourri
  et soigné : il vient plus vite, attend plus longtemps, accepte un passager, défend son cavalier.
- Code : P1 + ≈250 lignes (identité du dragon, choix dans `Sim.call`, interface, sauvegarde). Le plus riche, le plus long.
- Multijoueur : comme P1 pour la compétence, comme P2 pour la confiance (fiche du dragon déjà sur le serveur).

### C.3 Mon conseil

E3 (métier Dragonnier à −8) **ou** E1 (coût 10), avec **P1**. La puissance arrive alors par paliers : au début, le prix est
surtout le métier ou les points ; ensuite il faut voler des heures (ou trouver les livres) pour avoir le souffle et l'altitude.
Garder l'identifiant `dragonbloodline:dragonrider` pour ne pas casser les personnages existants.

---

## D. Ce qui reste incertain (à tester en jeu)

1. Catégorie à soi (`parent` = un perk du mod) : prouvé par l'ordre du code (`CustomPerks.init`), mais aucun mod installé ne le fait.
2. `SkillRequired = <perk du mod>:N` et `xpAward` dans un `craftRecipe` : annoncé par Fletcher, non vérifié dans le code du jeu.
3. Le texte « +1 Dressage » chez le joueur en multijoueur (probablement absent : `HaloTextHelper` est local).
4. Le chemin de l'icône d'un métier (`Texture.trygetTexture(IconPathName)`), et l'ordre de chargement de `lua/server` pour la table `SkillBook`
   (Fletcher passe par `require`, à reprendre).
5. Le comportement d'un trait donné en cours de partie (par un admin) : les `XPBoosts` ne sont appliqués qu'à la création → ×0,25.
6. L'événement serveur à utiliser pour remettre un lien à zéro à la mort (P2).

## E. Sources

- Jeu (lecture seule) : `<jeu>/media/scripts/generated/characters/character_traits.txt`, `character_professions.txt` ;
  `<jeu>/media/lua/client/OptionScreens/CharacterCreationProfession.lua` ; `<jeu>/media/lua/client/XpSystem/ISUI/ISCharacterInfo.lua`,
  `ISSkillProgressBar.lua` ; `<jeu>/media/lua/server/XpSystem/XPSystem_SkillBook.lua` ; `<jeu>/media/lua/shared/TimedActions/ISReadABook.lua` ;
  `<jeu>/media/lua/shared/Sandbox/Apocalypse.lua` ; `<jeu>/media/lua/shared/Translate/{EN,FR}/IG_UI.json` ; `<jeu>/media/scripts/generated/items/literature.txt`.
- Bytecode (`<jarx>`) : `characters/skills/CustomPerks`, `CustomPerk`, `PerkFactory`, `PerkFactory$Perk`, `PerkFactory$Perks` ;
  `characters/IsoGameCharacter$XP`, `IsoGameCharacter.LevelPerk`, `characters/NetworkPlayerAI`, `characters/HaloTextHelper` ;
  `network/GameServer` (`addXp`, `canModifyPlayerStats`, `doMinimumInit`), `network/NetworkPlayerManager`, `network/packets/PlayerXpPacket`,
  `network/anticheats/AntiCheatXPUpdate` ; `Lua/LuaManager$GlobalObject` (`addXp`, `addXpNoMultiplier`, `addXpMultiplier`, `SyncXp`) ;
  `SandboxOptions`, `SandboxOptions$MultiplierConfig` ; `GameWindow.initShared`, `core/Core.ResetLua` ; `characters/traits/CharacterTraitDefinition`,
  `CharacterTraits`. Extraits du jar pour cette recherche (dossier de travail temporaire, non conservé) : `scripting/objects/CharacterTraitDefinitionScript`,
  `CharacterProfessionDefinitionScript`.
- Umbrella : `library/java/zombie/characters/IsoGameCharacter.XP.lua` (noms des paramètres), `library/events.lua:91–96, 187–192`.
- pz-scripts-data : `data/blocks/character_trait_definition.yaml`.
- Workshop (données non fiables, seulement lues) : `<ws>/3813857786` (Fletcher), `<ws>/3816856700` (PoolPit).
- Dragon Bloodline : `registries.lua`, `scripts/DragonBloodline/DBL_Traits.txt`, `lua/shared/DragonBloodline/DBL_Core.lua`, `DBL_Net.lua`, `DBL_Sim.lua`,
  `lua/server/DragonBloodline/DBL_Server.lua`, `lua/client/DragonBloodline/DBL_Ride.lua`. Retro Ray Gun : `RRG_Items.txt`, `RRG_Recipes.txt`.
- Outils : `jd.py` et `xref.py` (copiés dans `recherche/outils/`) ; tableaux des traits et métiers produits par un petit script Python `-I` (non conservé).
