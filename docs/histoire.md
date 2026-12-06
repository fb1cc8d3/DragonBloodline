# L'histoire : les Familles du Creux

Nouveau en 0.4, complété en 0.8.0 (« Le Registre du Creux »). Ce document complète la section « L'histoire » du [README](../README.fr.md). Où trouver chaque
objet : [ou-trouver.md](ou-trouver.md). Comment les papiers et les livres marchent dans le code :
[technique.md](technique.md#lhistoire-04).

## L'univers

Depuis plus de deux siècles, quelques familles des collines du comté gardent des dragons dans les gouffres
calcaires du Creux, un vallon des collines. Chaque famille a **son trou**, et sa bête y dort. À sept ans, chaque
enfant est « présenté au Creux » : le dragon apprend son odeur. Un seul par génération reçoit le sifflet de la
famille : c'est l'**héritier du sifflet**, le Dragonnier (Hollow Rider en anglais). En 1958, l'armée a ouvert un
dossier, « BRAISE », puis l'a classé. En juillet 1993, les familles sont mortes ou ont tourné, et leurs dragons sont
sortis chasser.

### Ce que la 0.8.0 a fixé

La 0.8.0 a corrigé dix contradictions entre les textes et le jeu, sans rien expliquer de plus que nécessaire :

| Le jeu | Ce que disent les textes depuis la 0.8.0 |
|---|---|
| le nid du dragon est un point au hasard près du joueur | blessé, il s'enfuit « à son trou » : chaque famille a le sien ; le Creux est le vallon |
| les dragons sauvages portent une selle | « Les dragons sauvages portent encore la selle de leur dernier cavalier. » (conseil de chargement) |
| la note BRAISE dit « copie unique » mais sortait de quatre listes de butin | l'original n'est plus qu'au bunker de March Ridge ; les bureaux de l'armée ont la **fiche de renvoi** |
| la Bible disait « elle » de Vieille-Rouille, le carnet « il » | le carnet parle du trou des **Sexton** et de leur dragon ; Vieille-Rouille reste aux Pruitt |
| le carnet donnait une vache, le dragon mange 2 kg par jour | « la vache de la semaine » ; le reste, il le chasse |
| « il cuit avant de manger », mais rien ne cuit | « Ton dragon roussit la viande, puis l'avale » |
| « chaque enfant est présenté », mais la page n'en nomme qu'un par génération | tous les enfants sont présentés ; le sifflet ne passe qu'à un seul |
| un dragon mort est remplacé sans un mot | « Un autre dragon du Creux a répondu à ton sifflet » |
| un passager monte sans avoir été présenté | « Au Creux, on ne refuse jamais une place à table, ni sur la selle. » (conseil de chargement) |
| on ne peut pas monter un sauvage | « Une bête du Creux te laisse passer. Elle ne porte que celui qu'elle a choisi. » |

Ce qui reste volontairement sans réponse : d'où viennent les bêtes, avec qui l'accord de 1789 a été passé, ce que
l'armée a fait du dossier, et ce qui est tombé le soir du 4 juillet. Les textes respectent les règles de l'histoire
(vérifiées par `tests/sim_lore.lua` en français et en anglais) : pas de magie, pas d'explication du virus, pas de mot
d'ovni, pas de légende amérindienne.

## Les objets

L'histoire se lit dans des objets. Les papiers s'ouvrent avec clic droit > **« Inspecter »**, dans la fenêtre
des imprimés du jeu (la feuille, ou le texte seul avec le bouton carnet), comme les prospectus et les journaux. Les
trois Manuels se lisent comme les livres de compétence du jeu (clic droit > « Lire »).

| | Objet | Comment l'avoir | Ce que c'est |
|---|---|---|---|
| <img src="images/icone_lettre_meme.png" width="64" alt="Lettre pliée, cachet de cire rouille à la flamme"> | **Lettre de Mémé** (`DragonBloodline.DBL_MamawLetter`) | donnée au Dragonnier à sa création | la lettre de votre grand-mère, « pliée en quatre », qui dit comment siffler votre dragon ; elle le nomme |
| <img src="images/icone_page_bible.png" width="64" alt="Page déchirée et roussie, flamme dans la marge"> | **Feuillet du Registre du Creux** (`DragonBloodline.DBL_BiblePage` ; « Page de Bible de famille » avant la 0.8) | butin : vieilles maisons, églises, mobile homes | une page du registre que chaque famille tenait au dos de sa Bible : ses héritiers du sifflet, ses dragons, son sifflet. Quatre familles, tirées au hasard |
| <img src="images/icone_carnet_nid.png" width="64" alt="Carnet de cuir noir marqué au fer d'une flamme"> | **Carnet du nid** (`DragonBloodline.DBL_NestNotebook`) | butin : remises de ferme, granges | le carnet de celui qui nourrissait le dragon des Sexton, jusqu'au 8 juillet 1993 (une variante de plus avec Knox Visitor) |
| <img src="images/icone_note_braise.png" width="64" alt="Note de l'armée au coin roussi, tampon rouge à la flamme"> | **Note du dossier BRAISE** (`DragonBloodline.DBL_EmberNote`) | butin : bunker de March Ridge seulement (0.8) | une note de l'armée du 14 novembre 1958, tamponnée « CLASSÉ » : l'original, « copie unique » |
| | **Fiche de renvoi du dossier BRAISE** (`DragonBloodline.DBL_EmberCopy`, 0.8) | butin : réserves de l'armée, salles de contrôle, surplus de l'armée | la fiche laissée dans les archives du camp à la place du dossier, tamponnée « RETIRÉ » |
| | **Copie d'un acte de 1789** (`DragonBloodline.DBL_LandDeed`, 0.8) | butin : bureau du maire de West Point, vieux Coalfield, souvenirs de famille | une vente de terres « avec les trous et les gouffres », et une clause dans la marge |
| | **Lettre d'un éditeur de Louisville** (`DragonBloodline.DBL_PublisherLetter`, 0.8) | butin : cartons de livres, souvenirs de famille, bureaux | 1961 : une maison d'édition refuse le manuscrit d'Ada Pruitt, « Le sifflet et la selle » |
| | **Page du livre de comptes de la forge** (`DragonBloodline.DBL_FarrierLedger`, 0.8) | butin : forges de Coalfield et d'aujourd'hui | le maréchal-ferrant de Coalfield en 1882 : des selles « grand modèle », payées en chaux |
| | **Étiquette de sac de chaux** (`DragonBloodline.DBL_LimeLabel`, 0.8) | butin : granges, remises de ferme | « Chaux du Creux », Pruitt & fils |
| | **Courtepointe de Présentation** (`DragonBloodline.DBL_ShowingQuilt`, 0.8) | butin : chambres du vieux Coalfield, linge, souvenirs | un souvenir sans texte : une courtepointe d'enfant, un prénom et une année brodés, le bord roussi |
| | **Sifflet du Creux** (`DragonBloodline.DBL_HollowWhistle`, 0.9) | donné au Dragonnier avec la Lettre de Mémé ; butin : vieilles maisons de Coalfield, souvenirs de famille, granges | « Un petit sifflet d'os à deux trous, une encoche par génération. Les bêtes du Creux le connaissent. » Celui de la famille passe à l'héritier ; les autres sont restés dans les maisons des familles éteintes. Clic droit > « Siffler » ([jeu.md](jeu.md#le-sifflet-du-creux)) |
| <img src="images/icone_manuel_1.png" width="64" alt="Livre rouille, flamme sur le plat"> | **Manuel du dragonnier I - "Le sifflet et la selle"** (`DragonBloodline.DBL_RiderManual1`) | butin : librairies, bibliothèques, Coalfield | livre de Dressage de dragon, niveaux 3-4 (XP × 5 au plus) |
| <img src="images/icone_manuel_2.png" width="64" alt="Livre noir, flamme sur le plat"> | **Manuel du dragonnier II - "Vents, toits et atterrissages"** (`DragonBloodline.DBL_RiderManual2`) | idem, plus rare | niveaux 5-6 (XP × 8 au plus) |
| <img src="images/icone_manuel_3.png" width="64" alt="Livre gris-bleu, flamme sur le plat"> | **Manuel du dragonnier III - "Le feu qui cuit"** (`DragonBloodline.DBL_RiderManual3`) | idem, encore plus rare | niveaux 7-8 (XP × 12 au plus) |

## Les Manuels

Les Manuels marchent comme les livres du jeu : le bonus d'XP monte de 10 % de son maximum par dixième du livre lu,
et ne sert que pour les niveaux du volume. Un livre trop avancé : « Je ne comprends pas ... » (ou une phrase
voisine) ; un livre déjà dépassé : « Mmh, ce livre m'est inutile. » ou « Je sais déjà ceci ... ». Tous les textes
sont traduits dans les 6 langues du mod ; en chinois, les papiers restent en anglais (voir
[technique.md](technique.md#langues)). ⏳ Les Manuels n'ont pas encore été lus en jeu.

## Les conseils de l'écran de chargement

L'écran de chargement montre aussi six conseils du mod : « Un dragon sauvage ne te suit jamais sous un toit ni
dans une voiture. », « Chaque famille du Creux a son sifflet : deux notes, trois, ou une seule, longue. » (0.8 ;
avant : « Les dragonniers sifflent deux notes… »), « Le Manuel du dragonnier se trouve parfois dans les librairies,
les bibliothèques et les vieilles maisons de campagne. », « Les dragons sauvages portent encore la selle de leur
dernier cavalier. Personne n'est venu la leur ôter. » (0.8), « Au Creux, on ne refuse jamais une place à table, ni
sur la selle. » (0.8) et « En 1882, la distillerie de Coalfield a « explosé ». Officiellement. »

## La Lettre de Mémé

<details><summary>Le texte de la lettre (dévoile un peu l'histoire)</summary>

> Mon petit,
>
> Si tu lis ça, c'est que le téléphone ne marche plus et que je ne suis pas rentrée de Muldraugh.
>
> Sors, loin des toits, et siffle comme je t'ai appris : deux notes, la deuxième plus basse. *(nom de votre dragon)*
> viendra. Ta bête connaît ton odeur depuis le soir de ta Présentation, et ces bêtes-là n'oublient jamais.
>
> Ne la laisse pas jeûner. Un dragon qui a faim ne connaît plus personne.
>
> Les autres bêtes du Creux sont sorties. Elles ne te feront rien, tu es de la famille. Ceux qui n'ont jamais été
> présentés, si : qu'ils restent sous un toit.
>
> Et ne dis rien aux soldats. Ils sont déjà venus une fois, en 58.
>
> Je t'embrasse fort.
> Mémé

Le nom est celui de votre dragon au moment où la lettre vous a été donnée (« Vieille-Rouille » si le jeu ne le
connaît pas). Les autres papiers sont à découvrir en jeu.

</details>

## Les quatre familles du Registre (0.8)

<details><summary>Qui est qui (dévoile les feuillets)</summary>

| Famille | Robe de ses bêtes | Dragon(s) nommé(s) | Sifflet |
|---|---|---|---|
| Pruitt | Rouille des collines | Vieille-Rouille (sortie de sa pierre en 1840), Suie (morte en 1931) | deux notes, la deuxième plus basse (celui de la Lettre de Mémé) |
| Sexton | Noir de gouffre | Charbon (1781, le plus vieux du Creux ; une balle en 1958) | trois notes courtes |
| Spurlock | Gris de rivière | Cendre (1812) ; ils pêchent dans la Salt River | une seule note, longue |
| Akers | Pie calcaire | Patience (1840) ; « les pierres dorment au fond du trou, dans un nid de sable chaud » | deux notes, la deuxième plus haute |

Les noms des dragons des feuillets sont des noms que votre propre dragon peut porter : un joueur peut tomber sur le
sien. Les dates d'ensemble : l'acte de vente de 1789 (deux vaches par hiver portées au trou du haut, chez les
Pruitt) ; la forge de Coalfield en 1882 ; le manuscrit d'Ada Pruitt refusé en 1961, qu'elle a fait imprimer elle-même
(les Manuels) ; le dossier BRAISE de 1958, retiré des archives, consulté en vain en 1961, 1974 et 1988.

</details>

Les recherches sur l'univers et les façons de raconter une histoire en jeu sont dans
[recherche/11_univers_histoire.md](recherche/11_univers_histoire.md). Les idées de la 0.8 viennent de la page
« Le feu qui cuit » (quatre agents, 05/12/2026) et des choix de l'auteur.
