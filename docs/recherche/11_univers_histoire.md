# D — Univers (« lore ») de Dragon Bloodline : recherche et proposition

Agent D, 2026-11-29. Jeu 42.22.2. Rien n'a été modifié dans le dépôt.
Abréviations : `media/` = `~/Library/Application Support/Steam/steamapps/common/ProjectZomboid/Project Zomboid.app/Contents/Java/media/` ;
`zombie/…` = classes extraites du jar (lues avec `jd.py` / `xref.py`) ; ⏳ = pas encore vérifié en jeu.

## 0. En bref

- Aujourd'hui le mod ne raconte presque rien : une phrase de trait (« Ta famille monte les dragons depuis des
  générations »), des messages d'action, la page d'options. Aucune origine, aucun nom, aucun objet à lire.
- Le jeu offre beaucoup de moyens de raconter **sans Java** : objets lisibles (« print media »), prospectus mêlés à
  ceux du jeu, VHS et CD, radio générée en Lua (et même l'AEBS), cartes annotées avec cachette, conseils de
  l'écran de chargement, objet de départ, compétence de mod (`media/perks.txt`). Les « histoires de lieux »
  du jeu (RZS…) sont du Java fermé : il faut les imiter en Lua.
- Trois directions : **A** programme militaire secret ; **B** vieilles familles des collines et leurs dragons des
  gouffres ; **C** ranch-spectacle au bord de la route dont les clôtures ont lâché.
- **Recommandation : B**, avec une pincée de A (l'armée savait et a étouffé l'affaire).

## 1. Ce que le mod raconte déjà

| Où | Texte (FR / EN) |
|---|---|
| Trait (`UI.json`) | « Lignée de dragonniers » : « Ta famille monte les dragons depuis des générations. Tu peux appeler un dragon et voler sur son dos. Les dragons ne t'attaquent pas. » / "Dragon Rider Bloodline: Your family has ridden dragons for generations…" |
| Messages (`IG_UI.json`) | « Tu siffles : un dragon arrive », « Un dragon fond sur toi ! », « Griffé par un dragon ! », « Seule une famille de dragonniers peut monter un dragon » |
| `mod.info`, `workshop.txt` | « Des dragons survolent le comté de Knox… Tout le monde devrait se mettre à l'abri. » |
| README | dragon rouille de 8 cases d'envergure, sellé ; griffes **sans infection zombie** ; il renonce si tu t'abrites ; il se pose 2 à 6 min ; le « dragon de la famille » vient même avec 0 dragon sauvage ; en MP n'importe qui monte derrière un dragonnier |

Les règles du jeu que l'univers doit expliquer : (1) seuls les dragonniers appellent et montent, même un dragon
sauvage posé ; (2) les sauvages piquent sur qui est **à découvert** et abandonnent **sous un toit ou en voiture** ;
(3) griffes sans infection ; (4) le souffle du dragon monté brûle les zombies et les bâtiments, les sauvages
n'allument pas d'incendie ; (5) ils se posent dans les champs ; (6) un passager sans trait est accepté.

## 2. L'univers canon de Project Zomboid (vérifié dans les fichiers du jeu)

- **Date** : la partie commence le **9 juillet 1993** (`media/lua/shared/Sandbox/Apocalypse.lua` : `StartMonth = 7`,
  `StartDay = 9`). Les journaux du jeu donnent la chronologie (`Translate/EN/Print_Text.json`) :
  - 6 juillet (*Knox Knews*) : « maladie mystérieuse » à Muldraugh, fièvres, morsures, on parle de rage ;
    l'hôpital militaire de Fort Knox ouvre au public.
  - 13 juillet (*Kentucky Herald*) : « L'ÉVÉNEMENT DE KNOX EST CONTENU », photo fuitée, le « virus de Knox ».
  - 15 juillet (*National Dispatch*) : des centaines d'infectés percent la frontière de la zone au sud de Louisville.
  - 16 juillet : « LE VIRUS DE KNOX SE TRANSMET PAR L'AIR » ; « une poignée de gens sont immunisés contre la
    souche aérienne » (le joueur) ; dernier numéro du journal.
- **Zone d'exclusion** au sud de Louisville, sous la courbe de l'Ohio, avec Muldraugh et West Point ; barrages,
  « pas de vol » ; le **général John McGrew** commande ; « There is NO evidence of fatalities » (`RadioData.json`).
- **Radio / télé** (`media/radio/RadioData.xml`, textes `Translate/<langue>/RadioData.json`, 13 166 lignes) :
  LBMW - Kentucky Radio (93.2), NNR (98.0), KnoxTalk (101.2), Hitz FM, USR ; télé Triple-N, WBLN News, Life and
  Living TV, TURBO, PawsTV, KPATV… ; **Civilian Radio** (91.2, un radioamateur en colère : « On est en 1993, pas
  au Moyen Âge ») ; **Unknown Frequency** ; **Classified M1A1** (95.0, une station de chiffres : « Trois. Sept. … »).
- **AEBS** (« Automated Emergency Broadcast System », `server/radio/ISDynamicRadio.lua` + `ISWeatherChannel.lua`,
  textes `DynamicRadio.json`) : fréquence au hasard entre 88 et 108 MHz ; météo, « Air Activity detected »,
  coupures du réseau électrique (« Knox Power Grid: Blackout »), et des bribes militaires au hasard :
  « class 5 / class 4 / class 3 activity in sector 12 », « … escaped… moving to… », « … Operation Artemis … ».
- **Ton** : réaliste, sombre, ironique, années 90 ; publicités absurdes (Spiffo, Pizza Whirled) au milieu de la fin
  du monde ; mensonges officiels ; vidéos de famille banales et tristes (« Grampa Message », « Final Regards ») ;
  slogan de l'intro : « THESE ARE THE END-TIMES… THIS IS HOW YOU DIED » (`UI.json`, `UI_Intro1..3`).
- **Accroches utiles déjà dans le jeu** (prospectus `Print_Text.json`, lieux dans `PrintMediaDefinitions.lua`) :
  - **Coalfield** (x 3352–3607, y 8120–8415) : en 1882 la distillerie « a pris feu et explosé » ; on n'a jamais
    retrouvé le shérif ni le hors-la-loi. (Clin d'œil parfait : c'était un dragon.)
  - **Bunker de la guerre froide de March Ridge** (x 9872–9967, y 12592–12703) : 4 étages sous terre, fermé en 1991.
  - **Dark Wallow Lake** : « Ce qui s'est passé ici appartient au passé. »
  - VHS « conspiracy crap??? » : un « laboratoire secret » dans la forêt à l'ouest de Rosewood, « morts de bétail en
    masse ». WBLN : « Only livestock were affected » (l'épidémie de Raleigh).
- **Animaux B42** (`shared/Definitions/animal/`) : stades (agneau → brebis/bélier, `ageToGrow`), races (`breeds`),
  gènes (`AnimalGenomeDefinitions.lua` : `aggressiveness`, `stress`, `strength`, `resistance`, `hungerResistance`,
  `thirstResistance`, `maxSize`, `lifeExpectancy`, `fertility`…), animaux `wild = true` qui fuient l'homme.
  Mots du jeu en FR : « Bébé, Juvénile, Adolescent(e), Adulte », « Sauvage », compétence « Élevage » (EN « Animal Care »).

**Ce qu'il ne faut pas faire** : expliquer l'origine du virus de Knox (le jeu la garde mystérieuse ; un mod qui la
« révèle » vieillit mal) ; faire parler McGrew ou les vrais présentateurs du jeu (on peut les citer de loin).

## 3. Comment un mod peut raconter une histoire en jeu (42.22.2)

Effort : très faible = des lignes de JSON ; faible = un peu de Lua ; moyen = un objet + Lua + textes ; élevé =
beaucoup de données ou de cas multijoueur.

| # | Moyen | Comment le jeu le fait (preuve) | Comment le mod l'ajoute | Effort | Multijoueur / risques |
|---|---|---|---|---|---|
| 1 | Texte du trait, info-bulles, menus, page d'options | déjà dans le mod (`Translate/FR,EN/*.json`) | réécrire les textes | très faible | aucun |
| 2 | **Conseils de l'écran de chargement** | `zombie/gameStates/GameLoadingState.loadQuickTipList` prend toutes les clés de `UI` qui commencent par `UI_quick_tip` (65 dans le jeu) | `UI_quick_tip_DBL_1…` dans `UI.json` du mod | très faible | client seul, aucun |
| 3 | Description d'un objet | clé de script `Tooltip = Tooltip_…` (412 objets du jeu) | `Tooltip.json` | très faible | aucun |
| 4 | **Objet lisible à long texte** (lettre, page de Bible, carnet, coupure de journal) | `shared/TimedActions/ISReadABook.lua` : `displayPrintMedia` lit `item:getModData().printMedia = {id, title, info, text}` et ouvre `PZAPI.UI.PrintMedia` (vue « image » avec textures et polices + vue « texte » qui revient à la ligne seule) ; le menu « Inspecter » apparaît pour tout objet qui a ce ModData (`ISInventoryPaneContextMenu.doPrintMediaMenu`, l. 1007) ; le jeu remplit ce ModData dans `zombie/scripting/logic/RecipeCodeHelper.setPrintMediaInfo` | objet du mod (`ItemType = base:literature`) avec `OnCreate = DragonBloodline.onCreateLettre` : c'est une **fonction Lua** (`InventoryItem.initialiseItem` → `LuaManager.getFunctionObject`) qui pose le ModData ; textes dans `Print_Media.json` (mise en page) et `Print_Text.json` (texte, `\n` = retour à la ligne) | moyen | le ModData suit l'objet ; créé sur le serveur s'il vient du butin ; texte traduit chez chaque joueur |
| 5 | **Prospectus mêlé à ceux du jeu** | `ItemCodeOnCreate.onCreateFlier` tire au hasard dans `Registries.FLIER` (111 prospectus) ; `Flier.register(id)` existe (Umbrella `Flier.lua`, `zombie/scripting/objects/Flier.register`) ; clés `Print_Media_<id>_title`, `Print_Media_<id>_info`, `Print_Text_<id>_info` (`Flier.<init>`) ; l'espace de noms `base` est interdit aux mods (`RegistryReset.createLocation`) | `Flier.register("dragonbloodline:ranch")` dans `media/registries.lua` (comme le trait) + 3 clés | faible | ≈ 1 prospectus sur 112 ; ⏳ écriture exacte de la clé avec « : » à vérifier |
| 6 | **Cassette VHS / CD** | table globale `RecMedia` lue par `shared/RecordedMedia/ISRecordedMedia.lua` (`Events.OnInitRecordedMedia`) ; 3 catégories : `CDs` (69), `Retail-VHS` (155), `Home-VHS` (128) ; textes `RM_…` dans `Recorded_Media.json` (le traducteur lit aussi celui des mods : `Translator.loadFiles`) ; tirage `RecordedMedia.getRandomFromCategory` : CD et VHS du commerce 10 % / 30 % / 60 % selon `spawning` 2 / 1 / 0 ; **VHS maison : chaque cassette n'apparaît qu'une fois par monde** (`homeVhsSpawned`) ; codes de ligne `BOR-1` (moins d'ennui), compétences du jeu, `RCP=` apprend une recette (`shared/RadioCom/ISRadioInteractions.lua`, table `Interactions` **locale** : pas de code pour une compétence de mod) ; `Events.OnDeviceText` donne au mod le GUID et les codes de chaque ligne affichée ; une télé lit les VHS (`TvBlack`, `AcceptMediaType = 1`) | `RecMedia["<uuid>"] = {category, itemDisplayName, title, lines = {...}}` dans un fichier Lua `shared` + `Recorded_Media.json` | moyen | même liste triée par id sur serveur et clients ; sauvé par id (`recorded_media.bin`) ; apparaît dans l'onglet Littérature du joueur |
| 7 | Émission programmée (radio/télé) en XML | `zombie/radio/RadioData.fetchRadioData` lit aussi `media/radio/*.xml` de **chaque mod** (dossiers `common` et `42`) ; texte = `RD_<id de ligne>` (`RadioData.loadBroadcast` → `Translator.getText`) | un fichier XML (chaîne, jours, heures, lignes) + `RadioData.json` | élevé (un GUID par ligne, horaires) | serveur ; choisir une fréquence libre |
| 8 | **Émission générée en Lua** (radioamateur, ou lignes ajoutées à l'AEBS) | `server/radio/ISDynamicRadio.lua` : `DynamicRadio.channels`, `DynamicRadio.scripts`, `Events.OnLoadRadioScripts`, `Events.EveryHours` ; modèle `ISWeatherChannel.lua` : `RadioBroadCast.new`, `RadioLine.new(texte, r, g, b)`, `channel:setAiringBroadcast` | (a) une chaîne « amateur » des familles ; (b) envelopper `WeatherChannel.FillBroadcast` (globale) pour ajouter « Gros contact aérien, non mécanique, secteur 12 » quand un dragon est **vraiment** passé (le serveur connaît les dragons : `DBL_Sim`) | moyen | tourne sur le serveur ; ⏳ le texte est fait avec `getText` sur le serveur : en MP, langue du serveur |
| 9 | **Carte annotée + cachette** | `shared/StashDescriptions/StashUtil.lua` (`newStash`, `addStamp`, `addContainer`) ; `zombie/core/stash/StashSystem.checkStashItem` (sort si `GameClient.client` : serveur seul) ; la cachette = une table de `server/Items/Distributions.lua` (ex. `SurvivorCache1`) remplie dans le bâtiment visé (`doSpecificBuildingProperties`) | un fichier `DBL_StashDesc.lua` + `Stash.json` + une distribution `DBL_RiderCache` | moyen (choisir un vrai bâtiment et ses coordonnées) | comme le jeu, côté serveur |
| 10 | Scène dans le monde (nid brûlé, campement de dragonnier) | les histoires `RZS*` (41 classes), `RB*` (35), `RDS*` sont des **classes Java créées en dur** dans `zombie/iso/IsoWorld.init` : un mod Lua ne peut pas en ajouter | les imiter : `Events.LoadGridsquare` (lancé par `IsoChunk.doLoadGridsquare`, sur le client **et** le serveur) + aides `getWorld():getRandomizedWorldBase()` : `addTentNorthSouth`, `addCampfire`, `addItemOnGround`, `createRandomDeadBody`, `addZombiesOnSquare`, `addBloodSplat` ; une fois par lieu (ModData global), seulement si `not isClient()` ; objets au sol `square:AddWorldInventoryItem(item, x, y, z, true)` (transmis) | élevé | ⏳ synchro des cadavres et objets en MP |
| 11 | **Objet de départ du dragonnier** | `shared/Items/SpawnItems.lua` : `OnNewGame` donne le kit de départ (`if isClient() then return end`) | même modèle : si le joueur a le trait → lettre de Mémé + sifflet | faible | serveur, comme le jeu |
| 12 | Compétence de progression | `zombie/characters/skills/CustomPerks.init` lit `media/perks.txt` de chaque mod (`VERSION = 1`, `perk X { parent, translation, passive, xp1 … xp10 }`) | `perks.txt` + `IGUI_perks_…` | moyen | ⏳ affichage et gain d'XP en MP à tester |
| 13 | Paroles du personnage | `HaloTextHelper.addGoodText`, `player:Say` | au sifflet : « Deux notes, la deuxième plus basse… » | faible | local |

**À retenir pour un mod** (rapport effet / effort) : 2 (conseils), 4 (lettres et pages), 11 (lettre de départ),
6 (une VHS maison unique au monde), 8b (l'AEBS signale les vrais passages de dragons), 5 (un prospectus), puis 9.
Le 10 (scènes) est le plus beau mais le plus risqué en multijoueur : à garder pour plus tard.

## 4. Trois directions d'univers

### A — « Projet CONTRE-FEU » (EN *Project BACKBURN*) : le secret de l'armée

*En une phrase : depuis 1958, l'armée élève des dragons sous Fort Knox comme « arme de déni de zone » ; le
14 juillet 1993, McGrew les a lâchés sur la clôture pour brûler les infectés.*

- **Origine** : en 1956, des sapeurs trouvent dans un gouffre sous le camp une ponte d'œufs « pierres » encore
  vivants. Le programme les fait éclore et les dresse. Officiellement fermé en 1972 (traité sur les armes
  biologiques) ; en vrai, les enclos passent au 4ᵉ niveau du bunker de March Ridge, « fermé pour travaux ».
- **La lignée** : les maîtres-dresseurs étaient des militaires du camp et leurs familles. Les petits dragons
  s'attachent à l'odeur d'une famille, donc l'armée a recruté trois générations des mêmes foyers (1958, 1975,
  1990). Le joueur est un enfant ou petit-enfant de dresseur.
- **Zombies** : fiche de labo : sang à 46 °C, « le virus ne survit pas au-dessus de 42 » ; griffes sans virus.
- **Sauvages** : dressés à frapper « toute cible mobile en terrain découvert » et **jamais un bâtiment** (pour
  épargner la garnison) : c'est exactement leur comportement. Lâchés, personne ne les a rappelés.
- **Stades = classes** (clin d'œil à l'AEBS, qui dit déjà « class 3, 4, 5 activity ») : œuf → classe 1
  (nouveau-né) → 2 (juvénile) → 3 (sub-adulte) → 4 (adulte) → 5 (matriarche). **Types** : R (Rouille, le modèle
  actuel), N (Nocturne), L (Lourd), V (Voilier).
- **Caractéristiques** : ration (18 kg de viande par jour), « indice de docilité » 1 à 5, « qualification du
  dresseur » niveaux I à V (la progression), fatigue après une sortie.
- **Points faibles** : très proche du mystère militaire du jeu (risque de « réécrire » le canon) ; ton plus
  science-fiction ; la « lignée » est moins une lignée qu'un recrutement.

Objets :
1. **Note de service** (objet lisible, bureaux militaires)
   - FR : « NOTE DE SERVICE — DIFFUSION RESTREINTE — 14 juillet 1993 / Objet : activation CONTRE-FEU, secteurs 2, 5,
     8 et 9. / Les sujets de classe 4 seront lâchés à l'aube sur la clôture sud. / Rappel : ils frappent à découvert.
     Personnel : restez SOUS ABRI. / Les familles des dresseurs ne sont pas concernées par l'évacuation. »
   - EN : "MEMORANDUM — RESTRICTED — July 14, 1993 / Subject: BACKBURN activation, sectors 2, 5, 8 and 9. / Class 4
     subjects will be released at dawn along the south fence. / Reminder: they strike in the open. All personnel:
     stay UNDER COVER. / Handler families are exempt from the evacuation order."
2. **Fiche de suivi** (objet lisible)
   - FR : « FICHE DE SUIVI — Sujet R-17 « Ketchup » (nom donné par les enfants de la base). / Docilité : 3 sur 5.
     Mange 18 kg par jour. Refuse le poisson. / N'accepte que le sergent Doyle et ses deux fils. Personne d'autre. »
   - EN : "HANDLING CARD — Subject R-17 'Ketchup' (named by the base kids). / Docility: 3 out of 5. Eats 40 lb a day.
     Won't touch fish. / Accepts Sgt. Doyle and his two boys. Nobody else."
3. **Film d'instruction** (VHS maison, « Film n° 6 — usage interne »)
   - FR : « Leçon six : le sifflet. Un dresseur ne crie jamais. Il siffle. / Deux notes, la seconde plus basse. /
     Le sujet baisse la tête : approchez. Il ouvre les ailes : reculez. / Et retenez ceci : un sujet ne frappe
     jamais sous un toit. Jamais. »
   - EN : "Lesson six: the whistle. A handler never shouts. A handler whistles. / Two notes, the second one lower. /
     Head down: step in. Wings open: step back. / And remember: a subject never strikes under a roof. Never."
4. **Ligne AEBS** (ajoutée quand un dragon passe vraiment)
   - FR : « <bzzt> Contact aérien de grande taille. Non mécanique. Classe 4. Secteur 12. <fzzt> Restez à l'abri. »
   - EN : "<bzzt> Large airborne contact. Non-mechanical. Class 4. Sector 12. <fzzt> Remain under cover."

### B — « Les Familles du Creux » (EN *The Hollow Families*) : la vieille lignée — RECOMMANDÉE

*En une phrase : depuis plus de deux siècles, quelques familles des collines du comté gardent en secret des
dragons dans les gouffres calcaires ; l'Événement de Knox a tué presque toutes ces familles, et leurs dragons,
orphelins et affamés, sont sortis chasser.*

- **Origine** : un animal, pas de la magie. Une espèce très rare des grottes du Kentucky (pays de grottes et de
  géodes), qui dort des années dans la chaleur des gouffres et ne sort que la nuit. « Mémé disait qu'ils étaient
  là avant nous. » Personne ne sait d'où ils viennent, et c'est très bien comme ça.
- **La lignée** : une alliance de quelques familles (Pruitt, Varney, Tolliver, Hensley…). Les familles nourrissent
  les dragons l'hiver (« le prix de la vache ») ; les dragons gardent les vallées. À 7 ans, chaque enfant est
  **« présenté »** (EN *the Showing*) : il dort une nuit dans la grotte du nid, le dragon apprend son odeur, et
  il apprend le sifflet de la famille. Les dragons apprennent à leurs petits qui est « de la famille » : la lignée
  est **double**, celle des hommes et celle des bêtes. Le trait = « tu as été présenté ».
- **Pourquoi personne ne savait** : les familles se taisent ; le bétail disparu, « c'est les coyotes » ; 1882 à
  Coalfield, « la distillerie a explosé » ; les soucoupes volantes des journaux des années 50 ; en 1958 l'armée a
  ouvert un dossier (« Dossier BRAISE »), les familles ont refusé de vendre, dossier classé (la pincée de A).
- **Zombies** : un dragon ne mange que ce qu'il a passé au feu (« ils cuisent avant de manger ») et il a le sang
  brûlant : le virus ne prend pas. L'odeur des morts lui fait horreur : monté, il les brûle (le souffle du mod).
  Ses griffes ne transmettent rien.
- **Dragons sauvages** : en juillet 1993, les familles de Muldraugh, West Point et des collines sont mortes ou
  ont tourné. Plus de vache l'hiver, plus de sifflet. Les « sans-famille » sortent des gouffres et chassent à
  découvert, comme des buses. Ils **n'entrent jamais dans un abri** : pour un dragon, un trou couvert est la
  tanière d'un autre, on n'y va pas. Ils se posent dans les champs pour digérer ou guetter. Un présenté reste
  « de la famille » pour **tous** les dragons du Creux : il peut monter un sauvage posé. Les sauvages ne crachent
  que pour cuire une proie, pas pour incendier.
- **Le dragon de la famille** répond au sifflet même s'il n'y a plus de sauvages (règle du mod).
- **Passager (MP)** : « Chez nous on ne refuse jamais une place à table, ni sur la selle. »
- **Stades** (mots des familles, avec l'équivalent du jeu) : **Pierre** (œuf, ressemble à une géode, 14 mois au
  chaud) → **Tison** (bébé, gros comme un chien, ne vole pas) → **Flammèche** (juvénile, vole bas, crache des
  étincelles) → **Foyer** (adulte, porte un cavalier) → **Vieux-Feu** (ancien, plus de 150 ans). EN : Stone →
  Kindling → Flicker → Hearth → Old Fire.
- **Races (« robes »)** : **Rouille des collines** / *Hill Rust* (le modèle actuel : endurant, calme) ; **Noir de
  gouffre** / *Sinkhole Black* (gros, ombrageux, sort la nuit) ; **Gris de rivière** / *River Grey* (pêche dans
  l'Ohio et la Salt River, rapide, docile) ; **Pie calcaire** / *Limestone Pied* (taches blanches, rare, vit vieux).
- **Caractéristiques expliquées** : *faim* (un adulte mange une vache par semaine ; affamé, « il ne connaît plus
  personne » → le lien baisse, il peut refuser l'appel) ; *lien* (se gagne en nourrissant, sifflant, volant
  ensemble, soignant ; se perd si on le laisse jeûner ou si on le blesse) ; *tempérament* (dépend de la robe et du
  dragon, comme les gènes `stress` et `aggressiveness` des animaux du jeu) ; *fatigue* après un long vol ; *âge*.
- **Progression** (rangs des familles, voir §6) : Présenté → Siffleur → Nourricier → Cavalier → Gardien du Creux
  → Ancien.
- **Points faibles** : plus « conte » que A ; il faut rester sobre (pas de magie, pas de prophétie, pas de
  caricature des gens des Appalaches).

Objets (6) :
1. **Lettre de Mémé** (objet de départ, donné au seul dragonnier ; sert de tutoriel)
   - FR : « Mon petit, si tu lis ça, c'est que le téléphone ne marche plus et que je ne suis pas rentrée. / Va
     dehors, loin des toits, et siffle comme je t'ai appris : deux notes, la deuxième plus basse. / Vieille-Rouille
     viendra. Elle t'a senti le soir de ta Présentation, elle n'oublie jamais. / Ne la laisse pas jeûner. Un dragon
     qui a faim ne connaît plus personne. / Et ne dis rien aux soldats. — Mémé »
   - EN : "Honey, if you're reading this, the phone's dead and I didn't make it home. / Go outside, away from the
     roofs, and whistle like I taught you: two notes, the second one lower. / Old Rust will come. She smelled you
     the night of your Showing, and she never forgets. / Don't let her go hungry. A hungry dragon don't know
     nobody. / And don't tell the soldiers a thing. — Mamaw"
2. **Page de Bible de famille** (objet lisible, rare dans les maisons de campagne)
   - FR : « Famille Pruitt — Présentés au Creux : / Josiah, 1871. Ada, 1903. Earl, 1938. Darlene, 1966. /
     Dragons de la famille : Vieille-Rouille (pierre trouvée en 1840), Suie (morte en 1931, l'année de la
     sécheresse). / Que le Seigneur garde nos bêtes, et nos bêtes nous garderont. »
   - EN : "Pruitt Family — Shown at the Hollow: / Josiah, 1871. Ada, 1903. Earl, 1938. Darlene, 1966. / Family
     dragons: Old Rust (stone found 1840), Soot (died 1931, the drought year). / The Lord keep our beasts, and our
     beasts will keep us."
3. **Coupure de journal, 1959** (objet lisible)
   - FR : « LA GAZETTE DU COMTÉ — 12 octobre 1959 / BÉTAIL DISPARU : LES COYOTES MONTRÉS DU DOIGT / Onze vaches
     ont disparu cette semaine près de Muldraugh. On n'a retrouvé que des os noircis. / « Des coyotes », assure le
     shérif. Les éleveurs du Creux n'ont pas souhaité commenter. »
   - EN : "THE COUNTY GAZETTE — October 12, 1959 / MISSING CATTLE: COYOTES BLAMED / Eleven cows vanished this week
     near Muldraugh. Only blackened bones were found. / 'Coyotes,' says the sheriff. Hollow farmers declined to
     comment."
4. **VHS maison « Thanksgiving 88 — NE PAS EFFACER »** (unique au monde)
   - FR : « Ça enregistre ? Tonton Earl, dis bonjour ! / — Pointe pas ça sur moi. Filme plutôt la petite. /
     Regarde, ma chérie, elle baisse la tête. Ça veut dire qu'elle t'aime bien. / <bzzt> / … et si tu racontes
     ça à l'école, on dira que t'as rêvé. »
   - EN : "Is it recording? Uncle Earl, say hi! / — Don't point that at me. Film the little one. / Look, sweetie,
     she's lowering her head. That means she likes you. / <bzzt> / … and if you tell them at school, we'll say you
     dreamed it."
5. **Radio : la fréquence des familles** (chaîne amateur générée en Lua, quelques jours puis silence)
   - FR : « Ici Earl Pruitt, sur la fréquence des familles. Si t'es du Creux et que t'entends ça… / Les bêtes sont
     sorties. Personne ne les a nourries depuis le Quatre Juillet. / Si t'as pas été présenté, reste sous un toit.
     Elles ne font plus la différence. / Si t'as été présenté : siffle. Elles ont besoin de quelqu'un. Terminé. »
   - EN : "This is Earl Pruitt, on the family frequency. If you're Hollow folk and you hear this… / The beasts are
     out. Nobody's fed 'em since the Fourth. / If you were never Shown, stay under a roof. They can't tell the
     difference no more. / If you were Shown: whistle. They need somebody. Over."
   - En plus, ligne AEBS quand un dragon passe : FR « <bzzt> Gros contact aérien, non mécanique, secteur 12. » /
     EN "<bzzt> Large airborne contact, non-mechanical, sector 12."
6. **Carte annotée « Le Trou à Pruitt »** (cachette : selle de rechange, viande séchée, sifflet)
   - FR : « Le Trou — on descend à la corde » / « Les vaches ici l'hiver » / « PAS DE FUSIL PRÈS DU NID » /
     « Si Mémé est pas là, laisse la viande et repars. »
   - EN : "The Hole — rope down" / "Cows here come winter" / "NO GUNS NEAR THE NEST" / "If Mamaw ain't here, leave
     the meat and go."

### C — « Le Ranch des Dragons Volants de Tull » : l'attraction de la Dixie Highway

*En une phrase : depuis 1931, une ferme-spectacle au bord de la Dixie Highway vend des « VRAIS DRAGONS ! » que
tout le monde croit truqués ; quand le courant a sauté, les clôtures électriques sont tombées.*

- **Origine** : en 1931, le fermier Hiram Tull achète trois œufs à un cirque de passage. Il ouvre un spectacle :
  tours de dragon, « Piqué de la Mort » à 11 h et 15 h. La presse en rit (« le canular le plus rentable du
  Kentucky ») : personne ne croit que c'est vrai, ce qui protège le secret.
- **La lignée** : les « familles de la piste » (les Tull et les familles des cavaliers), qui montent dès 6 ans
  dans le numéro des « Petites Ailes ». Le trait = « tu as grandi au ranch ».
- **Zombies** : carnet du vétérinaire : « le virus ne prend pas chez eux, pas plus que chez les poules » ;
  nourris de viande cuite du ranch.
- **Sauvages** : l'AEBS annonce « Knox Power Grid: Blackout » (canon) ; les clôtures tombent ; 32 dragons
  s'échappent (le jeu a déjà des histoires d'animaux échappés : `RZSEscapedAnimal`, `RZSEscapedHerd`). Le numéro
  vedette était de **piquer sur le public à découvert** et de remonter au dernier moment ; sans cavalier, ils ne
  remontent plus. La grange et la tribune couverte étaient « interdites » : ils n'y entrent pas.
- **Stades** (mots du ranch, comme pour les chevaux) : œuf → poussin → poulain → jeune de piste → vedette →
  retraité. **Types** = numéros : Rouge de parade, Cascadeur, Trait (lourd), Bleu de nuit.
- **Caractéristiques** : repas à heure fixe (ils reviennent « réclamer le repas de 18 h » : belle mécanique
  possible), lien = « licence de piste » niveaux 1 à 5, tempérament = « trac ».
- **Points faibles** : très ironique, moins de « lignée » ; plus petit (un seul lieu) ; un ranch construit sur la
  carte demande une scène (moyen 10, le plus difficile).

Objets :
1. **Prospectus du ranch** (enregistré dans les prospectus du jeu)
   - FR : « RANCH DES DRAGONS VOLANTS DE TULL — Dixie Highway / VRAIS DRAGONS ! VRAIS CAVALIERS ! Spectacle aérien
     à 11 h et 15 h. / Ne manquez pas le PIQUÉ DE LA MORT ! / Gratuit pour les moins de 6 ans. Le ranch décline
     toute responsabilité en cas de brûlure légère. »
   - EN : "TULL'S FLYING DRAGON RANCH — Dixie Highway / REAL DRAGONS! REAL RIDERS! Air show at 11 and 3. / Don't
     miss the DEATH DIVE! / Kids under 6 ride free. The ranch is not liable for minor burns."
2. **Carnet du vétérinaire** (objet lisible)
   - FR : « 12 juillet. Plus de courant depuis hier soir. Les clôtures ne tiennent plus. / Trente-deux bêtes dans
     les prés. Elles réclament le repas de 18 h. / Le petit Tull les calme au sifflet. C'est le seul qui reste. /
     Si quelqu'un lit ça : elles piquent sur tout ce qui bouge à découvert. C'est le numéro. Elles ne savent faire
     que ça. »
   - EN : "July 12. Power's been out since last night. The fences won't hold. / Thirty-two animals out in the
     fields. They're calling for the 6 o'clock feed. / The Tull boy calms them with the whistle. He's the only one
     left. / If anyone reads this: they dive at anything moving in the open. That's the act. It's all they know."
3. **VHS du commerce « Le grand spectacle du 4 juillet 1992 »**
   - FR : « Mesdames et messieurs, les enfants, accrochez vos chapeaux ! / Voici Duchesse et la petite Amy Tull,
     neuf ans ! / … LE PIQUÉ DE LA MORT ! / (cris, applaudissements) / Et on applaudit bien fort, c'est 100 %
     vrai, les amis ! »
   - EN : "Ladies and gentlemen, kids, hold on to your hats! / Here come Duchess and little Amy Tull, nine years
     old! / … THE DEATH DIVE! / (screams, applause) / Give 'em a big hand, folks, it's 100% real!"
4. **Article du Kentucky Herald, 1987** (objet lisible)
   - FR : « LE CANULAR LE PLUS RENTABLE DU KENTUCKY / Cerfs-volants, maquettes et iguanes : notre enquête au ranch
     Tull. / « Venez voir vous-mêmes », répond le propriétaire. Notre photographe a refusé d'y retourner. »
   - EN : "KENTUCKY'S MOST PROFITABLE HOAX / Kites, puppets and iguanas: inside the Tull ranch. / 'Come see for
     yourself,' says the owner. Our photographer declined to go back."

## 5. Recommandation : B, « Les Familles du Creux »

Pourquoi :
1. **Colle au mod tel qu'il est** : le nom (« Lignée »), le trait (« depuis des générations »), le sifflet, le
   « dragon de la famille », le dragonnier épargné et capable de monter un sauvage, le passager accepté. Il n'y a
   rien à renommer.
2. **Explique toutes les règles** (§1) sans magie : à découvert / sous un toit, griffes sans virus, repos dans les
   champs, souffle sur les morts, sauvages qui n'incendient pas.
3. **Donne naturellement des caractéristiques et une progression** comme les animaux du jeu : faim, lien qui se
   gagne et se perd, robe et tempérament (gènes), âge et stades (de Pierre à Vieux-Feu).
4. **Ton du jeu** : intime et triste comme les VHS de famille du jeu (« Grampa Message »), ironique avec la
   presse et les coyotes, sombre (les dragons sont sortis parce que leurs familles sont mortes).
5. **Ne touche pas au mystère du virus** ; garde l'armée en fond (le « Dossier BRAISE » de 1958) : on prend le
   meilleur de A sans réécrire le canon.
6. **Objets faciles à faire** et sûrs en multijoueur : lettre de départ (OnNewGame serveur), pages lisibles,
   une VHS maison unique au monde, la fréquence des familles et les lignes AEBS (serveur).

Ordre de mise en œuvre conseillé : (1) textes du trait + 4 à 6 conseils d'écran de chargement ; (2) lettre de
Mémé donnée au départ ; (3) 2 ou 3 pages lisibles dans le butin des maisons de campagne ; (4) lignes AEBS sur
les vrais passages ; (5) la VHS « Thanksgiving 88 » ; (6) la fréquence des familles ; (7) la carte « Le Trou à
Pruitt » ; plus tard, la compétence et les stades si un autre lot ajoute œufs et jeunes dragons.

Texte du trait proposé (même clé `UI_trait_DBL_DragonRiderDesc`) :
- FR : « Tu as été présenté aux dragons du Creux quand tu avais sept ans.<br>Tu connais le sifflet de ta famille :
  un dragon viendra, et il te portera.<br>Les dragons ne t'attaquent pas. Les autres n'ont pas cette chance. »
- EN : "You were Shown to the Hollow dragons when you were seven.<br>You know your family's whistle: a dragon will
  come, and it will carry you.<br>Dragons will not attack you. Others are not so lucky."

Conseils d'écran de chargement proposés (`UI_quick_tip_DBL_1…`, et `UI_quick_tip_joke_DBL_1` pour le dernier) :
- FR : « Un dragon sauvage ne te suit jamais sous un toit ni dans une voiture. » / EN : "A wild dragon never
  follows you under a roof or into a car."
- FR : « Les dragonniers sifflent deux notes, la deuxième plus basse. » / EN : "Dragon riders whistle two notes,
  the second one lower."
- FR : « Un dragon qui a faim ne connaît plus personne. » / EN : "A hungry dragon doesn't know anybody."
- FR (blague) : « En 1882, la distillerie de Coalfield a « explosé ». Officiellement. » / EN (joke): "In 1882, the
  Coalfield distillery 'exploded'. Officially."

## 6. Idées de noms

**Noms de dragons** (au choix du joueur ou tirés au hasard ; FR / EN) : Vieille-Rouille / Old Rust ; Suie / Soot ;
Braise / Ember ; Cendre / Ash ; Charbon / Coal ; Tisonnier / Poker ; Mèche / Fuse ; Pétard / Firecracker ;
Chaudière / Boiler ; Gnôle / Moonshine ; Bourbon ; Biscuit ; Caramel ; Rhubarbe / Rhubarb ; Ketchup ; Mabel ;
Hazel ; Clementine ; Dolly ; Rosie ; Duchesse / Duchess ; Mémère / Granny ; Patience ; Tempérance / Temperance ;
Calamité / Calamity ; Tornade / Twister ; Paratonnerre / Lightning Rod ; Sergent / Sarge ; Goliath ; Boone.
Générateur simple : préfixe (Vieille-, Grand-, Petit-, Mère-) + nom, ou nom + « la Noire / du Gouffre / de
la Rivière » (EN : "Old …", "Big …", "… of the Sinkhole").

**Compétence de progression** : recommandé **« Dressage de dragon » / "Dragon Handling"** (même logique que
« Élevage » / "Animal Care" du jeu). Autres : « Lien du dragon » / "Dragon Bond" ; « Art du dragonnier » /
"Dragoncraft" ; « Monte » / "Riding". Rangs (niveaux 0 à 10) : 0 Présenté(e) / Shown ; 1–2 Siffleur / Whistler ;
3–4 Nourricier / Feeder ; 5–6 Cavalier / Rider ; 7–8 Gardien du Creux / Hollow Keeper ; 9–10 Ancien(ne) / Elder.

**Stades** : B : Pierre, Tison, Flammèche, Foyer, Vieux-Feu (Stone, Kindling, Flicker, Hearth, Old Fire) ;
neutre comme le jeu : Œuf, Bébé, Juvénile, Adolescent, Adulte, Ancien (Egg, Baby, Juvenile, Adolescent, Adult,
Elder) ; A : classes 1 à 5 ; C : poussin, poulain, jeune de piste, vedette, retraité.

**Traits innés du dragon** (comme les gènes des animaux ; FR / EN, effet possible) :
- tempérament : Placide / Placid (stress bas) ; Ombrageux / Skittish (stress haut) ; Hargneux / Mean
  (agressivité) ; Joueur / Playful ; Têtu / Stubborn (obéit moins vite) ;
- appétit : Glouton / Greedy (faim plus rapide) ; Frugal / Frugal (résiste à la faim) ;
- vol : Grand voilier / Long Glider (endurance) ; Vif / Quick (vitesse) ; Lourd / Heavy (force, plus lent) ;
- feu : Gros souffle / Big Breath (cône plus large) ; Souffle court / Short Breath ; Gorge de forge / Forge
  Throat (plus de feux) ;
- corps et lien : Cuir épais / Thick Hide (résistance) ; Vieux sang / Old Blood (vit vieux) ; Fidèle / Loyal (le
  lien baisse moins vite) ; Volage / Fickle (il baisse plus vite).

**Traits du personnage** (si on en ajoute) : « Présenté tard » / "Shown Late" (moins cher, lien plus lent) ;
« Mains de nourricier » / "Feeder's Hands" (le lien monte plus vite) ; « Peur des dragons » / "Dragon-Shy"
(trait négatif pour un non-dragonnier : panique quand un dragon passe).

## 7. À éviter (univers existants et pièges)

- Noms et idées d'autres œuvres : Pern (« Weyr », « Impression », « Fil » / Thread, castes de couleurs or-bronze-
  vert) ; Game of Thrones / House of the Dragon (Targaryen, Dragonstone, dragonpit, « graine de dragon ») ; How to
  Train Your Dragon (« Krokmou » / Toothless, « Furie nocturne », classes de dragons) ; Skyrim (« Dragonborn »,
  Thu'um) ; Eragon (Saphira) ; Fourth Wing (« quadrant », « signet », « Threshing ») ; Temeraire (« Aerial
  Corps ») ; Reign of Fire (dragons réveillés par un chantier, qui mangent la cendre : ne pas faire « réveillés par
  une mine ») ; noms Smaug, Drogon, Alduin, Spyro, Falkor, Mushu, Norbert, Elliott.
- Le mot « classe » est sûr (il vient de l'AEBS du jeu). « Opération Artemis » est un mystère du jeu : ne pas
  l'expliquer.
- Multijoueur : tout objet créé par le mod doit naître sur le serveur (butin, `OnNewGame` avec `isClient()`, cachette,
  scènes) ; les textes radio en Lua sont dans la langue du serveur (⏳).

## 8. Sources consultées

- Mod : `README.md`, `mod/workshop.txt`, `mod/Contents/mods/DragonBloodline/42/mod.info`,
  `media/lua/shared/Translate/{FR,EN}/{UI,IG_UI,ContextMenu,Sandbox}.json`, `media/registries.lua`,
  `media/sandbox-options.txt`, `media/scripts/DragonBloodline/DBL_Traits.txt`.
- Jeu, données : `media/radio/RadioData.xml` ; `media/lua/shared/Translate/EN/{RadioData,DynamicRadio,Print_Media,
  Print_Text,Recorded_Media,UI,MapLabel,IG_UI}.json` et FR ; `media/lua/server/radio/{ISDynamicRadio,
  ISWeatherChannel}.lua` ; `media/lua/shared/RecordedMedia/{ISRecordedMedia,recorded_media}.lua` ;
  `media/lua/shared/RadioCom/ISRadioInteractions.lua` ; `media/lua/shared/PrintMedia/PrintMediaDefinitions.lua` ;
  `media/lua/shared/TimedActions/ISReadABook.lua` ; `media/lua/client/ISUI/ISInventoryPaneContextMenu.lua` ;
  `media/lua/client/PZAPI/ui/organisms/PrintMedia.lua` ; `media/lua/client/ISUI/ISLiteratureUI.lua` ;
  `media/lua/shared/StashDescriptions/{StashUtil,WorldStashDesc}.lua` ; `media/lua/server/Items/Distributions.lua` ;
  `media/lua/shared/Items/SpawnItems.lua` ; `media/lua/shared/Sandbox/Apocalypse.lua` ;
  `media/lua/shared/Definitions/animal/{AnimalGenomeDefinitions,SheepDefinitions}.lua` ;
  `media/scripts/generated/items/{normal,literature,radio}.txt`.
- Jeu, classes : `zombie/radio/RadioData` (`fetchRadioData`, `loadBroadcast`, `checkForTranslation`),
  `zombie/radio/media/RecordedMedia` (`getRandomFromCategory`, `save`), `zombie/core/Translator` (`loadFiles`,
  `tryFillMapFromMods`), `zombie/gameStates/GameLoadingState.loadQuickTipList`,
  `zombie/scripting/logic/{RecipeCodeHelper.setPrintMediaInfo, ItemCodeOnCreate.onCreateFlier}`,
  `zombie/scripting/objects/{Flier, Brochure, RegistryReset}`, `zombie/inventory/InventoryItem.initialiseItem`,
  `zombie/core/stash/StashSystem`, `zombie/iso/IsoWorld` (listes d'histoires), `zombie/iso/IsoChunk.doLoadGridsquare`,
  `zombie/characters/skills/CustomPerks` (`init`, `parsePerk`).
- Umbrella (`RetroRayGun/tools/Umbrella/library/`) : `events.lua` (`OnDeviceText`, `OnInitRecordedMedia`,
  `OnLoadRadioScripts`, `LoadGridsquare`), `java/zombie/radio/**`, `RandomizedWorldBase.lua`, `IsoGridSquare.lua`
  (`AddWorldInventoryItem(…, transmit)`), `InventoryItem.lua` (`setRecordedMediaData`), `Flier.lua`, `PerkFactory.lua`.
- Web : non utilisé (les fichiers du jeu suffisaient pour le canon ; aucune requête envoyée).
