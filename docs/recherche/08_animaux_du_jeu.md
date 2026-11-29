# A. Les animaux de Project Zomboid 42.22.2 : ce qu'un dragon peut en reprendre

Recherche en lecture seule pour le mod **Dragon Bloodline** (dépôt non modifié). Date : 2026-11-29.

**Comment lire les preuves**
- `lua/…:N` = fichier du jeu `…/Contents/Java/media/lua/…`, ligne N.
- `Classe.méthode` = code Java du jeu (jar extrait, lu avec `jd.py`), par exemple `IsoAnimal.petAnimal`.
- `mod:…` = code du mod (`DragonBloodline/mod/Contents/mods/DragonBloodline/42/media/lua/…`).
- « Rand.Next(a, b) » du jeu donne un entier de a à b−1 (`RandAbstract.Next(IILjava/util/Random;)` : `a + nextInt(b−a)`).
- « par tic » = à chaque mise à jour, multiplié par `GameTime.getMultiplier()` (dépend de la vitesse du jeu).

---

## 1. Le modèle de données d'un animal

### 1.1 Où c'est rangé

- Un animal est un **objet Java** `IsoAnimal` (qui hérite de `IsoPlayer`, liste des méthodes de `IsoAnimal.class`).
  Ses chiffres vivent dans deux endroits :
  - `IsoAnimal` : stress (`stressLevel`), confiance par joueur (`playerAcceptanceList`, une table
    numéro-de-joueur → nombre), gènes (`fullGenome`), troubles génétiques (`geneticDisorder`), nom (`customName`),
    santé, faim et soif (stats du personnage : `getStats():get(CharacterStat.HUNGER / THIRST)`).
  - `AnimalData` (`getData()`) : âge, stade, taille, poids, lait, laine, grossesse, œufs, attache.
- Sauvegarde : **pas de ModData**, tout est écrit en binaire avec le monde (`IsoAnimal.save` écrit la table de
  confiance clé `short` + valeur `float`, puis le poids, etc.).
- Les **définitions** sont des tables Lua lues par le jeu au démarrage :
  `lua/shared/Definitions/animal/CowDefinitions.lua` (et Chicken, Sheep, Pig, Rabbit, Turkey, Deer, Mouse, Rat,
  Raccoon). Une définition a 4 parties : `AnimalDefinitions.stages` (stades), `.breeds` (races), `.genome`
  (gènes utilisés), `.animals[type]` (tous les réglages d'un type). Les gènes possibles sont dans
  `lua/shared/Definitions/animal/AnimalGenomeDefinitions.lua`. La classe Java `AnimalDefinitions` a plus de 100 champs
  (liste des champs de `AnimalDefinitions.class`), par exemple `canBePet`, `canBePicked`, `canBeAttached`,
  `hungerMultiplier`, `healthLossMultiplier`, `stressAboveGround`, `stressUnderRain`, `canBeDomesticated`.

### 1.2 Tableau des caractéristiques

| Caractéristique | Bornes / valeurs | Comment elle évolue | Preuve |
|---|---|---|---|
| **Type et stade** | ex. `cowcalf` → `cow` (femelle) ou `bull` (mâle) | quand l'âge atteint `ageToGrow` du stade, `AnimalData.checkStages` appelle `grow(nextStage ou nextStageMale)` | `CowDefinitions.lua:5-17` ; `AnimalData.checkStages` |
| **Âge** | en jours (`AnimalData.age`, `getDaysSurvived`) | +1 h de vie à chaque heure de jeu (`AnimalData.update`) ; âge corrigé par le gène `ageToGrow` | `AnimalData.update` |
| Durée d'un stade | veau 6 mois (180 j), agneau 6 mois, poussin 18 semaines, porcelet 20 semaines, lapereau 4 mois | durée réelle = `ageToGrow × (1,25 − gène/4)` (gène 1 → ×1, gène 0 → ×1,25) | `CowDefinitions.lua:8`, `SheepDefinitions.lua:8`, `ChickenDefinitions.lua:8`, `PigDefinitions.lua:8`, `RabbitDefinitions.lua:8` ; `AnimalGrowStage.getAgeToGrow` |
| Âge adulte / vieillesse | vache : `minAge` 180 j, `minAgeForBaby` 360 j, `maxAgeGeriatric` 12 ans ; porc 5 ans ; cerf 19 mois | `maxAgeGeriatric` modifié par le gène `lifeExpectancy` et les troubles `poorLife`, `dwarf` ; vieux → santé −`healthLossMultiplier × (1,5 − gène)/30` par heure, et à 95 % de l'âge maximum −0,1 de santé par heure (mort en une dizaine d'heures) | `CowDefinitions.lua:194-199`, `PigDefinitions.lua:174`, `DeerDefinitions.lua:116` ; `AnimalData.getMaxAgeGeriatric`, `AnimalData.updateHealth`, `AnimalData.checkOld` |
| Texte de l'âge | Bébé / Juvénile / Juvénile (sevré) / Adolescent(e) / Adulte / Âgé(e) | bébé avant la moitié de `ageToGrow` ; sevré avant `minAgeForBaby` ; adolescent avant 2 × `minAge` ; en dessous du niveau 4 d'Élevage on ne voit que « Juvénile » ou « Adulte » | `IsoAnimal.getAgeText` ; textes `lua/shared/Translate/FR/IG_UI.json:4691-4696` |
| **Taille** (modèle 3D) | vache `minSize` 0,9 → `maxSize` 1,1 (× gène `maxSize` 0,85-0,95) | chaque jour : + (max − min) / `ageToGrow` × santé ; ÷ 8 si l'enclos est trop petit (`minEnclosureSize`) | `CowDefinitions.lua:192-193, 208` ; `AnimalData.growUp` ; `AnimalGenomeDefinitions.lua:9-12` |
| **Poids** | vache 360-950 kg, taureau jusqu'à 1300, veau 60-350 | même croissance que la taille ; −poids/800 par heure si faim > 0,8 ; affiché seulement au niveau 5+ d'Élevage | `CowDefinitions.lua:151-152, 221-222, 287` ; `AnimalData.growUp`, `AnimalData.updateWeight` ; `lua/client/ISUI/Animal/ISAnimalUI.lua:102` |
| **Santé** | 0 à 1 | baisse si faim ou soif > 0,8 : `healthLossMultiplier × (1,5 − gène résistance) / 3` par heure ; remonte de la même quantité si tout va bien (et poulailler pas sale) | `AnimalData.updateHealth`, `AnimalData.getHealthLoss` ; `CowDefinitions.lua:216` (0,01) |
| Texte de santé | > 0,8 En bonne santé ; > 0,55 Pas très en forme ; > 0,3 En mauvaise santé ; sinon Mourant | sous le niveau 5 d'Élevage : seulement « En bonne santé » ou « En mauvaise santé » (< 0,7) | `IsoAnimal.getHealthText` ; `IG_UI.json:1930-1933` |
| **Faim / soif** | 0 (rassasié) à 1 | par heure : + `hungerMultiplier × (2 − gène hungerResistance)` (×10 si `gluttonous`), ×0,5 assis ou au poulailler ; vache 0,0035/h (faim) et 0,0065/h (soif) ; il cherche à manger à `thirstHungerTrigger` (0,3 vache) | `AnimalData.updateHungerAndThirst`, `AnimalData.getHungerReduction` ; `CowDefinitions.lua:209-210, 234` |
| Texte « Apparence » | faim < 0,3 Bien nourri, < 0,6 Sous-alimenté, sinon Affamé ; soif < 0,3 N'a pas soif, < 0,6 A soif, sinon Meurt de soif | — | `IsoAnimal.getAppearanceText` ; `IG_UI.json:1936-1941` |
| **Stress** (« Attitude ») | 0 à 100 ; départ `rand(0,01-0,15) × (2 − gène stress) × 100`, max 70 | baisse de `multiplicateur/5500` par tic quand rien ne le gêne ; monte en véhicule > 5 km/h, faim/soif > 0,8, à l'étage, sous la pluie, joueur qui court près de lui ; une hausse est ×(1 + gène), une baisse ×gène | `IsoAnimal.initStress`, `IsoAnimal.updateStress`, `IsoAnimal.changeStress`, `BaseAnimalBehavior.spotted` |
| Texte du stress | > 40 Troublé, > 60 Stressé, > 80 Agité, sinon Calme | sous le niveau 4 d'Élevage : « Calme » ou « Stressé » (> 40) | `IsoAnimal.getStressTxt` ; `IG_UI.json:4697-4701` |
| **Confiance** (« acceptation ») | 0 à 100, **une valeur par joueur** ; la 1re fois : tirage 0-20 | voir § 3.2 | `IsoAnimal.getAcceptanceLevel`, `addAcceptance` |
| **Gènes** | 14 gènes pour la vache (`maxSize`, `meatRatio`, `maxWeight`, `lifeExpectancy`, `maxMilk`, `milkInc`, `resistance`, `strength`, `hungerResistance`, `thirstResistance`, `aggressiveness`, `ageToGrow`, `fertility`, `stress`) ; valeur 0-1 | voir § 1.3 | `CowDefinitions.lua:100-116` ; `AnimalGenomeDefinitions.lua:8-53` |
| **Races** | vache : angus (viande), simmental (mixte), holstein (lait) | une race = textures + **gènes forcés** (fourchette imposée, ex. holstein `maxMilk` 0,60-0,75) | `CowDefinitions.lua:20-97` |
| **Lait** | vache 10 → 50 L (`minMilk`, `maxMilk`) | seulement après un petit (`canHaveMilk`) ; traire souvent fait monter le maximum réel (quand le compteur `milkRemoved` atteint 50 : + 0,1 % du maximum, au plus ×1,3 ; le commentaire du jeu parle de « +1 L tous les 5 L ») ; trop plein → perte de santé | `CowDefinitions.lua:219-220` ; `IsoAnimal.milkAnimal` ; `AnimalData.reduceHealthDueToMilk` |
| **Laine** | `maxWool` (mouton) | + `woolInc` par heure jusqu'au maximum | `AnimalData.hourGrow` |
| **Gestation** | vache 280 jours, 70 jours avant la suivante | `pregnantTime` +1 par jour ; gène `fertility` ; saison des amours pour certains | `CowDefinitions.lua:213, 233` ; `AnimalData.growUp`, `checkPregnancy` |
| **Maladies** | **aucune** maladie vraie ; seulement des « troubles génétiques » (26 : 24 mauvais, 2 bons) | — | aucun « disease » dans les classes `characters/animals` ; `AnimalGenomeDefinitions.lua:58-88` |
| Sauvage | cerf, raton laveur… (`isWild`) | pas de stress, pas de faim, pas de fiche d'info, s'enfuit sur 30 cases (10 pour un domestique) | `IsoAnimal.updateStress` (sortie si `isWild`), `AnimalData.updateHungerAndThirst` ; `ISAnimalContextMenu.lua:166-171` ; `BaseAnimalBehavior.fleeFromChr` |

**Rythme des mises à jour** : `AnimalData.update` appelle `hourGrow` à chaque **heure de jeu** (faim, soif,
santé, lait, laine, vieillesse, poids) et `growUp` à chaque **jour** (taille, poids, grossesse). Un animal
qu'on n'a pas vu pendant N heures est rattrapé heure par heure (`IsoAnimal.updateStatsAway` → `hourGrow(true)` en
boucle, message « Animal %s wasn't seen for %d hours, updating stats »).

### 1.3 Les gènes : création, héritage, mutation

- Chaque gène a **deux allèles** (`AnimalGene.allele1/allele2`) ; un allèle = valeur 0-1 (`currentValue`),
  dominant ou non, et peut porter un trouble génétique (`AnimalAllele.geneticDisorder`).
- Création (`AnimalGene.initAllele`) : valeur tirée dans la fourchette du gène (par défaut 0,2-0,6 d'après le
  commentaire `AnimalGenomeDefinitions.lua:10`) ; 15 % de chances d'un tirage 0-1 complet sauf si
  `forcedValues = true`. Plus la valeur est proche de 0,5, plus elle a de chances d'être dominante (chance
  d'être récessive de 30 % à 90 % selon l'écart à 0,5).
- L'allèle **utilisé** : le dominant ; si les deux sont dominants ou aucun, tirage au sort (`AnimalGene.initUsedGene`).
- Héritage (`AnimalGene.initGenesFromParents`) : un allèle au hasard de chaque parent (`Rand.NextBool(2)`).
- Mutation (`AnimalGene.doMutation`, sur chaque allèle du petit) : 10 % ±0,05 ; 5 % +0,2 ; 5 % la dominance
  s'inverse ; 2 % gagne un trouble au hasard ; 2 % perd son trouble ; jamais sous 0,05.
- Un trouble n'agit que si **les deux allèles** du gène portent le même (`AnimalGenomeDefinitions.lua:58`,
  `AnimalGene.checkGeneticDisorder`).
- Liens entre gènes (« ratio ») : beaucoup de lait ou de laine fait baisser la viande
  (`AnimalGenomeDefinitions.lua:15-16, 31-32`).
- Effet type d'un gène : multiplicateur `(2 − gène)` pour la faim, `(1,5 − gène)` pour la perte de santé,
  `(1 + gène)` pour la hausse de stress, `gène` pour sa baisse (méthodes citées au § 1.2).

---

## 2. La fenêtre d'informations (ISAnimalUI)

Fichier : `lua/client/ISUI/Animal/ISAnimalUI.lua` (630 lignes). Ouverte par le menu « Info de l'animal »
(`ISAnimalContextMenu.lua:156, 982-991`) : `ISAnimalUI:new(x+100, y+100, 680, 500, animal, joueur)`.

**Structure**
- Classe : `ISCollapsableWindowJoypad:derive("ISAnimalUI")` (`ISAnimalUI.lua:8`), donc fenêtre déplaçable,
  repliable, utilisable à la manette (`onJoypadDown`, `insertNewLineOfButtons`, l. 432-440, 604-615).
- Fermeture automatique si l'animal disparaît, meurt ou s'éloigne de plus de 5 cases (`maxDist = 5`, l. 9, 15-28).
- À gauche : un **avatar 3D animé** (`ISCharacterScreenAvatar`, l. 369-376) sur un fond
  `media/ui/avatarBackgroundWhite.png` (l. 378) avec un cadre gris (l. 37-39). Le zoom suit la taille
  de l'animal (l. 31-33, réglages dans `AnimalAvatarDefinition.lua`).
- À droite : le **nom** en police moyenne, souligné (l. 56-61), puis des lignes **« étiquette : valeur »** :
  étiquette alignée à droite (`drawTextRight`, blanc) et valeur à gauche en blanc à 50 % (`drawText(…, 1,1,1,0.5)`),
  espacées de `FONT_HGT_SMALL + 4` (l. 64-186). Les alertes sont en **rouge** (`1, 0.2, 0.2`, l. 190, 222, 301).
- **Pas de barres** : tout est en **mots** (Calme, Bien nourri…) et le niveau d'Élevage décide du détail.
- Boutons `ISButton` à droite des lignes : Renommer, Nourrir, Traire, et en triche Âge/Sexe (l. 389-422).
  Renommer ouvre un `ISTextBox` (30 caractères au plus, l. 459-469) ; en multijoueur la demande part au serveur
  (`sendClientCommandV(…, "animal", "rename", …)`, l. 475-479).
- Bouton « i » de la barre de titre : `self:setInfo(texte riche)` (l. 424-430, `ISCollapsableWindow.lua:95`).
- La hauteur et la largeur s'ajustent au contenu à chaque image (l. 338-341).

**Lignes affichées, dans l'ordre** (l. 64-330) : Type ; Race ; Sexe ; Âge ; Santé ; Apparence (faim + soif) ;
Poids (niveau ≥ 5) ; Taille de couvée et période de ponte (niveau ≥ 4) ; Gestante / fécondée (niveau ≥ 3) ;
Saison des amours (niveau ≥ 5) ; Attitude (stress) ; « attaque les autres mâles » (rouge) ; Zone d'élevage ;
Petits ; « ne trouve pas sa mère » ; Pis (lait) ; Laine ; « stressé en hauteur » ; troubles génétiques et
**Acceptation des joueurs** (seulement en mode triche, l. 305-330).

**Autres modèles d'interface utiles**
- `ISAnimalGenomeUI.lua` : fenêtre de triche des gènes (`ISCollapsableWindow` + `ISPanel` défilant).
- Barres toutes faites : `lua/client/ISUI/ISProgressBar.lua` (`ISProgressBar:new(x, y, w, h, texte, police)`,
  `setProgress(p)`), `ISGradientBar.lua` (utilisé pour la température, `ISClothingInsPanel.lua:79`).

**Pour une fenêtre « Fiche du dragon »**
- Copier la structure d'`ISAnimalUI` : `ISCollapsableWindowJoypad:derive("DBLDragonUI")`, `prerender` qui ferme
  si le dragon n'est plus dans `DBL.view` ou trop loin, `render` qui écrit les lignes étiquette/valeur, boutons
  `ISButton`, `ISTextBox` pour le nom, `setInfo` pour l'aide.
- **L'avatar ne peut pas être repris** : `ISCharacterScreenAvatar` / `ISUI3DModel:setCharacter` demandent un
  personnage du jeu (`ISUI3DModel.lua:92-93`), or le dragon n'en est pas un. Deux solutions :
  (a) dessiner une image 2D (le mod a déjà des images de secours, `mod:shared/DragonBloodline/DBL_SpriteData.lua`)
  avec `drawTextureScaled` — simple et sûr ; (b) une scène `ISUI3DScene` avec `fromLua2("createModel", nom, script)`
  comme les éditeurs de débogage du jeu (`lua/client/DebugUIs/AttachmentEditorUI.lua:88`) — non essayé.
- Textes du jeu réutilisables tels quels (clés globales, déjà traduites en français) :
  `IGUI_char_Age` (Âge), `IGUI_XP_Health` (Santé), `IGUI_Animal_Appearance` (Apparence),
  `IGUI_Animal_Stress` (Attitude), `IGUI_Animal_Calm/Unnerved/Stressed/Agitated`,
  `IGUI_Animal_Healthy/OffColor/Sickly/Dying` (attention : le français du jeu écrit « Mourrant(e) »),
  `IGUI_Animal_WellFed/Underfed/Starving`, `IGUI_Animal_Baby/Juvenile/Adolescent/Adult/Geriatric`,
  `IGUI_invpanel_weight` (Poids), `UI_characreation_gender` (Sexe), `IGUI_Animal_Female/Male`,
  `IGUI_Animal_PlayerAcceptance` (« Acceptation des joueurs : »), `ContextMenu_RenameBag` (Renommer),
  `ContextMenu_PetAnimal` (Caresser), `ContextMenu_Feed` (Nourrir), `ContextMenu_AnimalInfo` (« Info de
  l'animal »). Icônes : `media/ui/AnimalActions_Pet.png`, `media/ui/AnimalActions_Grab.png` (dans `UI2.pack`),
  `media/ui/inventoryPanes/Button_Info.png` (`ISAnimalContextMenu.lua:158, 267, 288`).

---

## 3. Les interactions joueur ↔ animal et l'XP

### 3.1 La compétence : `Perks.Husbandry` = « Élevage » (anglais « Animal Care »)

- Nom : `IGUI_perks_Husbandry` = « Élevage » (`Translate/FR/IG_UI.json:216`), « Animal Care » en anglais
  (`Translate/EN/IG_UI.json:222`) ; description « Permet d'avoir plus d'informations sur les animaux et les
  ressources que vous pouvez collecter sur eux » (`FR/IG_UI.json:5596`).
- Rangée dans la catégorie `FarmingCategory`, XP par niveau 50, 100, 200, 500, 1000, 2000, 3000, 4000, 5000, 6000
  (`PerkFactory.init`, appel `AddPerk(Perks.Husbandry, "Husbandry", FarmingCategory, 50…6000)`).
- Livres « BookHusbandry1-5 » (multiplicateurs 3/5/8/12/16, `lua/server/XpSystem/XPSystem_SkillBook.lua:99-105`),
  multiplicateur de partie `MultiplierConfig.Husbandry` (`lua/client/OptionScreens/SandboxOptions.lua:53`).

### 3.2 Chaque interaction (quantités exactes)

| Action | Condition | XP Élevage | Confiance | Stress | Preuve |
|---|---|---|---|---|---|
| **Caresser** (`ISPetAnimal`, 400 tics d'animation) | `canBePet` ; et **minuteur à 0** | 5 à 9 | +2 à +6 (max 100) | −8 à −11 − niveau | `ISAnimalContextMenu.lua:286-298, 750-757` ; `ISPetAnimal.lua:69-79` ; `IsoAnimal.petAnimal` |
| Minuteur de caresse | après une caresse : 15 000-25 000 − 200 × niveau (baisse de `multiplicateur` par tic) | — | — | — | `IsoAnimal.petAnimal`, `IsoAnimal.updateInternal` |
| **Nourrir à la main** (`ISFeedAnimalFromHand`, 150 tics) | faim ≥ 0,1 ; aliment accepté | 4 à 9 | +1 à +3 | −2 à −4 − niveau/5 | `ISAnimalContextMenu.lua:303-305` ; `ISFeedAnimalFromHand.lua:45-58` ; `IsoAnimal.feedFromHand` |
| **Donner à boire** | soif ≥ 0,1 | +2 par portion (−0,05 de soif) | — | — | `ISGiveWaterToAnimal.lua:33-36` |
| **Appâter** (« Appâter avec ») | l'animal voit le joueur ; réussite si `Rand(100) > (100 − (confiance + 20)) × (1 + niveau/10)` ; échoue souvent si stress > 40, toujours si > 80 | 5 à 9 si réussi | +5 quand il mange l'appât | — | `IsoAnimal.tryLure`, `IsoAnimal.eatFromLured` |
| **Prendre dans les bras** | `canBePicked` et poids < 40 + 7 × niveau de Force | — | monte en continu tant qu'il est tenu | baisse (`multiplicateur/3000` par tic) | `IsoAnimal.canBePicked`, `IsoAnimal.updateStress`, `BaseAnimalBehavior.updateAcceptance` |
| **Rester près de lui** | animal domestique, joueur à moins de ~10 cases | — | + 0,0005-0,0006 × (100 − stress)/100 par tic | +`multiplicateur/1000` si le joueur **court** | `BaseAnimalBehavior.spotted` |
| **Traire / tondre** | — | 2 à 4 | — | hausse possible si niveau ≤ 5 | `IsoAnimal.milkAnimal`, `IsoAnimal.shearAnimal` |
| Prendre un œuf | — | 1 | — | — | `ISHutchGrabEgg.lua:22, 56` |
| **Nommer** | bouton Renommer, 30 caractères | — | — | — | `ISAnimalUI.lua:459-486` ; `ClientCommands.lua:1102-1115` |
| **Attacher** (corde) | `canBeAttached`, une corde par animal | — | — | — | `ISAnimalContextMenu.lua:173-200` |
| **Abattre** | arme avec le tag `KILL_ANIMAL`, ou petit animal à mains nues | XP Boucherie (dépeçage) | — | — | `ISAnimalContextMenu.lua:307-324` ; `ButcheringUtil.lua:339, 407` |

**La formule de confiance** (`IsoAnimal.addAcceptance`) : `nouvelle = (ancienne + gain) × (1 + niveau/10)`, au plus
100. Attention : le bonus d'Élevage multiplie **tout** le total, pas seulement le gain (cela ressemble à une erreur
du jeu ; caresser et nourrir, eux, ajoutent sans bonus : `setDebugAcceptance(min(100, confiance + rand))`).

**À quoi sert la confiance**
- Fuite : chance de fuir par tic = (stress/2,2 − confiance/2 + 5 × distance si confiance < 70), ×4 si le joueur
  court, sur 10 000 ; **aucune fuite** si confiance ≥ 40 et stress < 70 ; au-dessus de 50, l'animal fuit en
  marchant au lieu de courir (`BaseAnimalBehavior.fleeFromChr`).
- Appât plus facile (`tryLure`) ; moins de ruades pendant la traite (`ISMilkAnimal.lua:21-22`, mais la ligne 23
  remet la chance à 120 : la confiance n'y change rien en 42.22.2).

**À quoi sert le niveau d'Élevage** : plus de détails dans la fenêtre (seuils au § 2), caresse plus calmante et
plus fréquente, moins de stress en trayant/tondant (`ISMilkAnimal.lua:17-19`, `ISShearAnimal.lua:16-18`), traite
plus rapide (`ISShearAnimal.lua:159`).

---

## 4. Le multijoueur des animaux

- **Le serveur décide.** Les actions sont des « timed actions » dont `complete()` tourne sur le serveur
  (ex. `ISPetAnimal:complete` → `animal:petAnimal`, `ISPetAnimal.lua:69-72` ; côté serveur l'animation est simulée
  par `emulateAnimEventOnce(…, 3000, "pettingFinished")`, l. 81-84). Dans `IsoAnimal.petAnimal`, un client
  (`GameClient.client`) ne change rien : pas de stress, pas de confiance, pas d'XP.
- **L'XP se donne sur le serveur** : `GameServer.addXp(joueur, perk, n)` sur le serveur, `getXp():AddXP` en solo,
  **rien sur un client** (`IsoAnimal.feedFromHand`, `petAnimal`, `tryLure`). La fonction Lua `addXp` fait pareil
  (`LuaManager$GlobalObject.addXp` : serveur → `GameServer.addXp`, client → ne fait rien).
- **Envoi des chiffres** : le serveur construit, **pour chaque joueur**, un paquet `AnimalPacket`
  (`NetworkPlayerAI.set(AnimalPacket, UdpConnection)`) avec : âge, poids, stress (octet), santé ×100, faim ×100,
  soif ×100, nom, mère, lait, laine, et **la confiance de CE joueur** (`getPlayerAcceptance(joueur)`). Les
  détails de grossesse ne partent que si le joueur a Élevage > 2 (dernière saillie : > 3) ou le droit
  `AnimalCheats`, et seulement s'il est à ≤ 20 cases (distance de Manhattan). Envoi par
  `AnimalSynchronizationManager.sendUpdateToClient` (paquets `AnimalUpdateReliable/Unreliable`, animaux dans la
  zone du joueur, constantes 800/1000 ms : environ une fois par seconde). Le client recopie dans son animal
  (`AnimalUpdatePacket.parse` → `NetworkPlayerAI.parse`).
- **Commandes** : actions de jeu par `AnimalCommandPacket` (types `AttachAnimalToPlayer`, `PickupAnimal`,
  `FeedAnimalFromHand`, `UpdateGenome`… ; `AnimalCommandPacket$Type.<clinit>`) ; nom et réglages de triche par
  `sendClientCommand("animal", …)` vérifiés par le serveur (`ClientCommands.lua:802-1115` ; ex. `acceptance`
  refusé sans le droit `AnimalCheats`, l. 1014-1021 ; `rename` refuse > 30 caractères, l. 1107-1111).
- **Piège à ne pas copier** : la confiance est rangée par **numéro en ligne** du joueur (`getOnlineID()`, un
  `short`, sauvegardé tel quel dans `IsoAnimal.save`). Ce numéro est donné à la connexion ; un joueur qui revient
  n'a pas forcément le même. Le mod a déjà la bonne clé : `DBL.userName(player)` (`mod:shared/DragonBloodline/DBL_Net.lua:34-40`).

---

## 5. Recommandations pour le dragon

### 5.1 Ce qui manque aujourd'hui dans le mod

Un dragon est une table `{id, wild, state, x, y, z, …}` (`mod:shared/DragonBloodline/DBL_Core.lua:100-109`) et
**un dragon de la famille est effacé quand il repart** (`mod:shared/DragonBloodline/DBL_Sim.lua:115-118`) ; un
appel prend n'importe quel dragon proche ou en crée un neuf (l. 261-302). Pour avoir des caractéristiques et une
progression, il faut d'abord un **dragon lié** qui dure :

- `md.bonds[nomDuCompte] = idDuDragon` (en solo : clé `"sp"`), et un dragon lié qui « rentre » passe à un état
  `home` (gardé dans le ModData, non affiché) au lieu d'être supprimé. L'appel du dragonnier fait revenir **son**
  dragon. Les sauvages restent comme aujourd'hui (comme les animaux sauvages du jeu : pas de fiche, pas de faim).
- Toutes les valeurs ci-dessous vivent dans `d.stats` (ModData `DragonBloodline`), **calculées seulement là où
  vivent les vrais dragons** : serveur en multijoueur, machine du joueur en solo (même règle que
  `docs/multijoueur.md` § 2). Mise à jour par heure de jeu avec `Events.EveryHours` (il se déclenche partout,
  clients compris : `GameTime.update` → `triggerEvent("EveryHours")` sans test réseau, donc garder
  `if DBL.mode() == "client" then return end`), et rattrapage des heures passées en état `home`/`away` avec
  `getWorldAgeHours()` comme `IsoAnimal.updateStatsAway`.
- Envoi : ajouter aux états `st`/`snap` du dragon lié quelques nombres arrondis (comme `AnimalPacket` : octets
  0-100), ou un message `stats` envoyé **au dragonnier seulement**, à chaque changement et au plus 1 fois par
  seconde. Le serveur peut, comme le jeu, n'envoyer certains détails qu'au-dessus d'un niveau de compétence.

### 5.2 Les caractéristiques candidates

| # | Caractéristique | Comme le jeu (preuve) | Comment dans le mod | Effet en jeu | Difficulté |
|---|---|---|---|---|---|
| 1 | **Nom** | `customName`, `ISTextBox` 30 caractères, vérifié par le serveur (`ISAnimalUI.lua:459-486`, `ClientCommands.lua:1102-1115`) | `d.name` ; C→S `rename {i, n}` ; le serveur vérifie : cavalier lié, chaîne ≤ 30 ; renvoyé dans l'état | nom dans la fiche, dans les messages (« Braise arrive ») | facile |
| 2 | **Âge et stade** : dragonnet → jeune → adulte → ancien | stades et `ageToGrow` (`CowDefinitions.lua:5-17`), textes d'âge (`IsoAnimal.getAgeText`) | `d.born` (heure du monde) ; table `DBL.STAGES = {hatchling = {days = …, next = "young"}, …}` ; durée réglable en option de partie | dragonnet : ne se monte pas, suit le dragonnier ; jeune : vol court, pas de passager ; adulte : tout | moyenne |
| 3 | **Taille** | grandit chaque jour selon la santé (`AnimalData.growUp`) | `d.size` 0,6 → 1,0 ; multiplie l'échelle de `Render3DItem` | dragon qui grandit à l'écran | élevée si la selle et le cavalier doivent suivre l'échelle (points de selle de `DBL_ModelData.lua`) ; moyenne si la taille sert seulement d'étape (« trop petit pour être monté ») |
| 4 | **Santé** 0-1 | perte si faim/soif > 0,8, regain sinon, gène résistance (`AnimalData.updateHealth`) | `d.health` ; perte : faim extrême, coups de zombies quand il est posé, vieillesse ; regain au repos (`home`, posé) | santé basse : vole moins vite, refuse le combat, se pose ; à 0 : il « rentre » pour longtemps (pas de mort définitive ?) | moyenne |
| 5 | **Faim** 0-1 | + `hungerMultiplier × (2 − gène)` par heure (`AnimalData.updateHungerAndThirst`) ; nourrir à la main (`IsoAnimal.feedFromHand`) | `d.hunger` ; + par heure, + par minute de vol et par souffle ; menu « Nourrir » avec de la viande ; en MP le client demande, le **serveur retire l'objet** et applique | dragon affamé : moins d'endurance et de souffle, plus de stress ; très affamé : ne vient plus à l'appel | moyenne (retrait d'objet côté serveur à vérifier) |
| 6 | **Endurance en vol** 0-1 | aucun équivalent chez les animaux du jeu (pas d'endurance dans `AnimalData`) ; les joueurs ont `CharacterStat.ENDURANCE` | `d.stamina` ; baisse en vol (plus en montée, en course `RUN_BOOST`, à chaque souffle), remonte posé ; calculée par le client du cavalier pour la fluidité, **refaite par le serveur** à partir des `ride` reçus (il a déjà le mouvement et le souffle) | à 0 : descente forcée ; c'est ce qui rend la progression visible (vols plus longs) | moyenne |
| 7 | **Humeur / stress** 0-100 | seuils 40/60/80, sources et calme (`IsoAnimal.updateStress`, `getStressTxt`) | `d.stress` ; monte : zombies près de lui posé, faim, coups, longue absence ; baisse : repos, caresse, nourriture | > 60 : vient plus lentement, souffle plus court ; > 80 : refuse d'être monté un moment | facile à moyenne |
| 8 | **Lien avec le dragonnier** 0-100 | confiance par joueur (`IsoAnimal.addAcceptance`, `petAnimal`, `feedFromHand`, `BaseAnimalBehavior.fleeFromChr`) | `d.bond[nomDuCompte]` (jamais le numéro en ligne) ; gains : caresse (avec minuteur comme `petTimer`), nourriture, temps de vol ensemble, zombies brûlés ensemble ; perte lente si on le néglige | paliers : 20 il vient à l'appel, 40 il se laisse monter, 60 souffle de feu, 80 passager, 100 il protège le dragonnier posé | moyenne |
| 9 | **Traits innés** (« gènes ») 0-1 | 2 allèles, dominance, mutations, troubles (`AnimalGene.*`, `AnimalGenomeDefinitions.lua`) | tirés à la naissance : `breath` (souffle puissant : portée), `wings` (ailes robustes : endurance), `temper` (tempérament : stress ×(1+v) en hausse, ×v en baisse comme `changeStress`), `appetite` (faim ×(2−v)), `hardy` (résistance) ; 1 allèle suffit tant qu'il n'y a pas de reproduction ; un trouble rare (2 %) style « aile fragile » | chaque dragon est un peu différent ; montré en mots (« Souffle : puissant ») | facile pour les données ; moyenne pour brancher les effets |
| 10 | **Race / couleur** | race = textures + gènes forcés (`CowDefinitions.lua:20-97`) | `d.breed` : rouge (souffle), vert (endurance)… avec fourchettes forcées des traits | variété visible | dépend des textures du modèle 3D (élevée sinon) |
| 11 | **Compétence du joueur** | Élevage : XP serveur, seuils 50-6000, détails selon le niveau (§ 3) | une vraie compétence du mod (voir 5.3) | vols plus longs, souffle plus fréquent, lien qui monte plus vite, fiche plus détaillée | moyenne |

Ordre conseillé : 0 (dragon lié qui dure) → 1, 8, 6, 5 (le cœur : nom, lien, endurance, faim) → 11 (compétence)
→ 7, 9 → 2, 4 → 3, 10.

### 5.3 La compétence à acquérir

- Le jeu 42.22.2 sait lire des **compétences de mod** : `CustomPerks.init` lit `media/perks.txt` de chaque mod
  (dossier de version `42/` et `common/`), au démarrage du jeu **et du serveur** (`GameWindow.initShared`,
  `GameServer.doMinimumInit`). Format (`CustomPerks.parse/parsePerk`) : `VERSION = 1,` puis des blocs
  `perk Nom { parent = …, translation = …, passive = false, xp1 = … xp10 = … }` ; le nom affiché vient de
  `IGUI_perks_<translation>` (`PerkFactory.initTranslations`). Un mod du Workshop installé fait exactement ça
  (compétence « Archery », parent `Firearm`).
- Proposition : `perk DragonRiding { parent = FarmingCategory, translation = DragonRiding, … }` (à côté
  d'Élevage), ou `parent = Agility`. Texte `IGUI_perks_DragonRiding = "Dragonnier"` (ou « Monte du dragon »).
  Seuils : copier ceux d'Élevage (50…6000) ou plus doux (50…3000 comme Archery).
- XP **sur le serveur seulement** (ou en solo) : `addXp(joueur, Perks.FromString("DragonRiding"), n)`
  (`Perks.FromString` est utilisé par le jeu, `lua/server/Vehicles/Vehicles.lua:1074`). Sources possibles, avec
  des quantités du même ordre que le jeu : caresser 5-9 (avec minuteur), nourrir 4-9, une minute de vol 2-4,
  atterrissage propre 1, zombie brûlé 1-2.
- Effets par niveau (idée) : endurance −4 %/niveau en vol, délai du souffle −0,1 s/niveau, gain de lien
  ×(1 + niveau/10) **sur le gain seulement** (pas comme `addAcceptance`), et plus de lignes dans la fiche comme
  `ISAnimalUI` (niveau ≥ 3 : chiffres d'endurance ; ≥ 5 : traits innés).
- Le trait « Lignée de dragonniers » pourrait donner un départ : `XPBoosts = DragonRiding=1,` dans
  `DBL_Traits.txt` (syntaxe des traits du jeu, `scripts/generated/characters/character_traits.txt:44`).
- Plus tard : des livres via la table `SkillBook` (`XPSystem_SkillBook.lua:99-105`).
- Solution de repli sans compétence nouvelle : donner de l'XP **Élevage** pour les soins du dragon (rien à
  déclarer), et garder la progression côté dragon (lien + âge).

### 5.4 Fenêtre et menus : ce qui se réutilise tel quel

- Menu clic droit sur le dragon lié, comme `AnimalContextMenu.doMenu` : sous-menu au nom du dragon, entrées
  « Info » (`ContextMenu_AnimalInfo`, icône `Button_Info.png`), « Caresser » (`ContextMenu_PetAnimal`, icône
  `AnimalActions_Pet.png`), « Nourrir » (`ContextMenu_Feed`), « Renommer » (`ContextMenu_RenameBag`), grisées
  avec une bulle d'aide quand c'est impossible (`option.notAvailable = true` + `ISWorldObjectContextMenu.addToolTip()`,
  `ISAnimalContextMenu.lua:159-171`).
- Fiche : voir § 2 (même présentation, mêmes textes du jeu pour Âge, Santé, Attitude, Apparence) ; barres
  `ISProgressBar` pour Endurance, Faim et Lien si on veut des chiffres visibles (le jeu, lui, n'en met pas).
- Caresse : `ISPetAnimal` ne peut pas servir (il appelle `animal:petAnimal`), mais il sert de modèle pour une
  action `ISBaseTimedAction` du mod ; l'animation « petanimal » du joueur demande une variable `animal` connue de
  l'animset (`ISPetAnimal.lua:37-41`) : à ne pas reprendre pour un dragon.

---

## 6. Incertitudes

- Durée réelle du minuteur de caresse (15 000-25 000 unités de `getMultiplier`) : non mesurée en minutes.
- Fréquence exacte des paquets d'animaux (constantes 800 et 1000 ms vues dans
  `AnimalSynchronizationManager.sendUpdateToClient`, sens exact non suivi jusqu'au bout).
- Distance exacte du gain de confiance « près de lui » (constante 10 vue dans `BaseAnimalBehavior.spotted`,
  sans vérifier qu'elle compare une distance en cases).
- Compétence de mod : chargement prouvé dans le jar ; non vérifié en jeu que `XPBoosts` d'un trait accepte un nom
  de compétence de mod, ni l'affichage dans la fenêtre des compétences, ni le multiplicateur d'XP de partie
  (la liste des multiplicateurs est fixe, `SandboxOptions.lua:53`).
- Retrait d'un objet de l'inventaire par le serveur pour « Nourrir le dragon » en multijoueur : à vérifier.
- `ISUI3DScene` + `createModel` pour montrer le dragon dans la fiche : utilisé par des outils de débogage du jeu,
  pas essayé avec le modèle du mod.
