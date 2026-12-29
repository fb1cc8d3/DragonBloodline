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
| « il cuit avant de manger », mais rien ne cuit | « Le dragon roussit la viande, puis l'avale » |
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
| | **VHS faite maison : Films de famille 1958-1966** (`DragonBloodline.DBL_FamilyFilms`, 0.10) | butin : salons des vieilles maisons de Coalfield, mobile homes, souvenirs de famille | des films 8 mm d'une famille du Creux recopiés sur cassette, à regarder dans un magnétoscope (dix images décrites, comme les cassettes du jeu) |
| <img src="images/icone_manuel_1.png" width="64" alt="Livre rouille, flamme sur le plat"> | **Manuel du dragonnier I - "Le sifflet et la selle"** (`DragonBloodline.DBL_RiderManual1`) | butin : librairies, bibliothèques, Coalfield | livre de Dressage de dragon, niveaux 3-4 (XP × 5 au plus) |
| <img src="images/icone_manuel_2.png" width="64" alt="Livre noir, flamme sur le plat"> | **Manuel du dragonnier II - "Vents, toits et atterrissages"** (`DragonBloodline.DBL_RiderManual2`) | idem, plus rare | niveaux 5-6 (XP × 8 au plus) |
| <img src="images/icone_manuel_3.png" width="64" alt="Livre gris-bleu, flamme sur le plat"> | **Manuel du dragonnier III - "Le feu qui cuit"** (`DragonBloodline.DBL_RiderManual3`) | idem, encore plus rare | niveaux 7-8 (XP × 12 au plus) |

## Les Manuels

Les Manuels marchent comme les livres du jeu : le bonus d'XP monte de 10 % de son maximum par dixième du livre lu,
et ne sert que pour les niveaux du volume. Un livre trop avancé : « Je ne comprends pas ... » (ou une phrase
voisine) ; un livre déjà dépassé : « Mmh, ce livre m'est inutile. » ou « Je sais déjà ceci ... ». Tous les textes
sont traduits dans les 6 langues du mod ; en chinois, les papiers restent en anglais (voir
[technique.md](technique.md#langues)). ✅ Le Manuel I a été lu en jeu ; les autres passent par la même action.

## Les conseils de l'écran de chargement

L'écran de chargement montre aussi six conseils du mod : « Un dragon sauvage ne te suit jamais sous un toit ni
dans une voiture. », « Chaque famille du Creux a son sifflet : deux notes, trois, ou une seule, longue. » (0.8 ;
avant : « Les dragonniers sifflent deux notes… »), « Le Manuel du dragonnier se trouve parfois dans les librairies,
les bibliothèques et les vieilles maisons de campagne. », « Les dragons sauvages portent encore la selle de leur
dernier cavalier. Personne n'est venu la leur ôter. » (0.8), « Au Creux, on ne refuse jamais une place à table, ni
sur la selle. » (0.8) et « En 1882, la distillerie de Coalfield a « explosé ». Officiellement. »

## La Lettre de Mémé

<details><summary>Le texte de la lettre (dévoile un peu l'histoire)</summary>

> Mon trésor,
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

## La radio du Creux (0.10)

Trois choses s'entendent ou se regardent, toutes décidées par le serveur (ou votre jeu en solo) ; option de partie
*La radio du Creux* (cochée). Comment ça marche : [technique.md](technique.md#la-radio-du-creux-010).

- **La fréquence des familles, 27,2 MHz** (bande des radios CB) : talkie-walkies Premium Technologies, tactique et
  de l'Armée américaine, poste radio nomade de l'armée, radioamateurs. Les postes FM (88 à 108 MHz) ne la reçoivent
  pas.
- **Le bulletin d'urgence** (l'AEBS du jeu) : une ligne de plus au bulletin de l'heure, seulement quand un dragon
  sauvage est vraiment passé dans les deux dernières heures de jeu, avec le côté de la carte (les noms de zone du
  bulletin du jeu : « du nord-est », « du centre »…). Une ligne tirée parmi trois :
  « Contact aérien de grande taille, secteur %1. Non mécanique. Aucun transpondeur. » ;
  « Pertes de bétail signalées, secteur %1. Évitez les terrains découverts. » ;
  « Activité aérienne à basse altitude, secteur %1. Pas un aéronef. »
- **La cassette** *Films de famille 1958-1966*.

<details><summary>Earl, sur la fréquence des familles (dévoile tout)</summary>

C'est Earl Pruitt, né en 1938 (le feuillet des Pruitt : « Josiah, 1871. Ada, 1903. Earl, 1938. Darlene, 1966 »),
celui dont le carnet du nid dit : « Earl dit qu'à Muldraugh, des gens mordent ». Sa bête est Vieille-Rouille ; son
sifflet, celui des Pruitt : deux notes, la deuxième plus basse. Il parle toutes les deux heures de 6 h à 22 h, puis
toutes les trois heures (7 h, 10 h, 13 h, 16 h, 19 h, 22 h) quand il ne fait plus que siffler. Les jours comptent
depuis le début de la partie (le premier jour est le jour 0).

| Jours | Ce qu'on entend |
|---|---|
| 0 à 2 : les nouvelles | trois émissions qui tournent. « Ici Earl, sur la fréquence des familles. Si tu m'entends, ne réponds pas tout de suite. Écoute. » La route de Muldraugh fermée par les soldats ; « Les bêtes sont sorties de leurs trous cette nuit » ; « Elles ne touchent pas aux morts. Elles les brûlent, et elles s'en vont » ; « Ceux qui n'ont pas été présentés : restez sous un toit. Une bête n'entre jamais sous un toit. » Puis : pas de nouvelles des Sexton, leur cheminée ne fume plus ; « siffle loin des maisons » ; « Une bête qui a faim ne connaît plus personne » ; « ne parle pas aux soldats. Pas cette fois. » Puis : les téléphones coupés depuis le 5 ; Vieille-Rouille passée au-dessus de la maison sans se poser ; « Si quelqu'un est au Creux, qu'il allume le four à chaux. Je verrai la fumée. » Chaque émission finit par « Earl, terminé. » |
| 3 à 6 : l'appel des familles | « Je vais lire les noms. Si c'est le tien, siffle dans le poste. » Les Sexton : personne. Les Spurlock : « Ruby, si tu m'entends, la barque est toujours au gué. » Les Akers : « Hollis, Tammy. ... Personne. » Les Pruitt en dernier : « La maison de la crête. ... C'est moi. Darlene, je suis encore là. » Le lendemain : « Comme hier. Les noms. » ; « Je laisse le poste allumé. » |
| 7 et 8 : le sifflet | *deux notes sifflées, la deuxième plus basse*, un grésillement, le sifflet encore |
| 9 | le sifflet, un grésillement, puis : « Elle est venue. Je vais la nourrir. » |
| 10 et après | plus rien |

Les règles de l'histoire tiennent : une bête n'entre jamais sous un toit et ne touche pas aux morts (elle les brûle) ;
pas de magie, pas d'explication du virus.

</details>

<details><summary>La cassette, image par image (dévoile tout)</summary>

Dix lignes, comme les cassettes maison du jeu (texte entre astérisques : un film muet) :

1. *Écran bleu. Une étiquette écrite à la main : FILMS DE FAMILLE 1958-1966*
2. *1958. Un vallon sous la neige. Un trou dans la roche fume dans le froid.*
3. *Un homme tire un quartier de bœuf sur un traîneau, jusqu'au bord du trou.*
4. *Une ombre grande comme une grange passe sur la neige. L'image tremble.*
5. *1961. Une femme tape à la machine sous une lampe. Elle cache la page avec sa main.*
6. *1963. Des enfants courent dans un champ. L'un d'eux siffle, deux doigts dans la bouche.*
7. *1966. Une petite fille, une couverture sur les épaules, au bord du trou. La bête baisse la tête.*
8. *La bête renifle la couverture. La petite fille rit.*
9. *Les grands se tiennent loin derrière. Personne ne bouge.*
10. *La pellicule roussit au milieu de l'image, puis plus rien.*

Ce que le joueur peut relier : 1958, l'année du dossier BRAISE ; 1961, l'année où Ada Pruitt envoie son manuscrit ;
1966, une Présentation (les grands restent loin derrière). Rien n'est dit en clair.

</details>

Les recherches sur l'univers et les façons de raconter une histoire en jeu sont dans
[recherche/11_univers_histoire.md](recherche/11_univers_histoire.md). Les idées de la 0.8 viennent de la page
« Le feu qui cuit » (quatre agents, 05/12/2026) et des choix de l'auteur.
