# Dragon Bloodline — Project Zomboid mod (Build 42)

<img src="docs/images/banniere.png" width="100%" alt="Dragon Bloodline: a saddled dragon breathes fire on a barn over the rooftops of Knox County at dusk. For two centuries, hill families have kept dragons in the Hollow. In July 1993 the families died or turned, and their dragons went out hunting.">

**English** · [Français](README.fr.md)

*For over two centuries, a few hill families of Knox County have kept dragons in the limestone sinkholes they call
the Hollow. In July 1993 the families died or turned, and their dragons went out hunting.*

Dragons now fly over the county, and one that spots you in the open may dive at you. Pick the **Hollow Rider**
profession and they spare you: you get **your own dragon**, which you whistle for, ride over the rooftops and use to
breathe fire on the dead. Feed it, pet it and fly together: your bond and your **Dragon Handling** skill unlock what
it can do.

Version **0.10.25** · Build 42.22+ · single player · multiplayer in testing · 6 languages · Mod ID `DragonBloodline` · Workshop: coming soon

More from the author: [the Knox series](https://steamcommunity.com/sharedfiles/filedetails/?id=3851413692), five mods about the night of 4 July 1993 in Knox County; with
[Knox Parachute](https://steamcommunity.com/sharedfiles/filedetails/?id=3851407334), jump off your dragon in flight.

## In 30 seconds

- **Become a Hollow Rider** (new profession, 8 points): dragons spare you, and your own dragon waits at its nest.
- **Whistle, ride, fly**: left arrow to call and mount, movement keys to steer, up and down arrows for altitude; your
  dragon climbs over roofs on its own.
- **Breathe fire** (right arrow) on the zombies below; from skill level 5, real fires.
- **Look after it**: bond, hunger (it eats meat), health and mood, with its own sheet and moodles; tend it with
  the Hollow salves.
- **Its fire is a tool too**: it bakes coke, it molts (molted scales), and the family whistle calls your dragon.
  With the Knox Parachute mod, jump off its back in flight.
- **Train Dragon Handling** (new skill, 0 to 10): each level unlocks altitude, speed, the breath, a passenger…
- **Everyone else, take cover**: wild dragons dive at anyone caught in the open. Old papers, three books and a
  videotape tell the story of the Hollow families.
- **Listen to the radio**: on 27.2 MHz, an old man of the families talks during the first days, and the game's
  emergency broadcast reports the wild dragons that really flew by.

## Install

1. Subscribe on the Workshop (coming soon), or copy the `mod/` folder of [this repository](https://github.com/fb1cc8d3/DragonBloodline) to
   `~/Zomboid/Workshop/DragonBloodline` (Windows: `C:\Users\<name>\Zomboid\Workshop\DragonBloodline`).
2. Main menu > Mods: tick **Dragon Bloodline**. Existing save: Load > the save > "Choose Mods...".
3. Works on its own, with no load order. Wild dragons show up within minutes.

<details><summary>Install a version downloaded from GitHub</summary>

To try a given version (a tag) without the Workshop:

1. On GitHub, open **Tags**, pick the version (for example `v0.8.0`) and download **Source code (zip)**.
2. Unzip it: you get a folder `DragonBloodline-0.8.0/`. The game only needs its `mod/` folder (`Contents/`, `preview.png`,
   `workshop.txt`); the rest is documentation.
3. Copy `mod/` into your `Zomboid/Workshop/` folder and rename it `DragonBloodline`:
   - Windows: `C:\Users\<name>\Zomboid\Workshop\DragonBloodline`
   - macOS and Linux: `~/Zomboid/Workshop/DragonBloodline` (on macOS: Finder > Go > Go to Folder…)

   Check the path: `Zomboid/Workshop/DragonBloodline/Contents/mods/DragonBloodline/42/mod.info`.
4. Main menu > Mods: tick **Dragon Bloodline**, as above.

One copy at a time: if you are subscribed on the Workshop, or an older copy is already in `Zomboid/Workshop/`,
unsubscribe or remove it first, or the game sees the mod twice. Going back to an older version can break a save
played with a newer one: back up your save first. In multiplayer, the server and every player need exactly this
version: a copy taken from GitHub is not downloaded automatically.

</details>

## How to get it

At character creation, pick the **Hollow Rider** profession (grey dragon head icon). It costs **8 points**, like the
Veteran, and gives:

| | What | Detail |
|---|---|---|
| <img src="docs/images/icone_trait_dragonnier.png" width="32" alt="Trait icon: red dragon head in pixel art"> | trait **Shown at the Hollow** | dragons don't attack you, and you can call and ride your own dragon; it comes with the profession, never on its own |
| | **Dragon Handling** +2 | you start at level 2 |
| | **Animal Care** +1 | the game's own skill |
| <img src="docs/images/icone_lettre_meme.png" width="32" alt="Folded letter sealed with a flame wax seal"> | **Mamaw's Letter** | in your inventory from the start; it gives your dragon's name |
| <img src="docs/images/icone_mod.png" width="32" alt="Small red dragon in flight"> | **your dragon** | waiting at its nest, with a random name |

A hint shows once, just after creation. Without the trait, you cannot call or ride a dragon.

### Your dragon

- **It is yours alone** and never disappears. Its name is one of 30 (Old Rust, Soot, Ember, Moonshine, Mabel,
  Boone…). Another Hollow Rider cannot ride it, and wild dragons cannot be ridden at all.
- **Its nest** is an invisible point 100 tiles from where you got your dragon. Called, it flies in from there (or
  from closer), lands 2 to 5 tiles in front of you, and waits 7 min 30 (2 game hours) for you before going home.
- **In multiplayer**, it belongs to your account: a new Hollow Rider on the same account finds the same dragon. In
  single player, there is one dragon per save.

<img src="docs/images/ou_ca_se_passe_appel.en.png" width="480" alt="Top-view diagram to scale: your dragon flies in from its nest, at most 100 tiles away, and lands in front of you; zoomed inset with the 4.5-tile mounting range">

### Its coat

Every dragon, yours or wild, gets a random **coat** when it is created: its colours, its build, a small strength and
a temper. It never changes.

| Coat | Chance | Build | Strength (default settings) | Temper |
|---|---|---|---|---|
| **Hill Rust** | 40 % | usual | stamina drops 20 % slower | *Calm*: stress rises 30 % slower |
| **Sinkhole Black** | 30 % | *Sinkhole Brute*: thick body, short neck, buffalo horns, 12 % bigger | breath reaches 15 % farther and sets one more zombie on fire; stamina 10 % shorter | *Moody*: stress × 1.5 (× 0.8 at night) |
| **River Grey** | 25 % | *Slender*: heron neck and tail, long wings | flies 15 % faster; stamina 10 % shorter | *Docile*: bond gained × 1.5 |
| **Limestone Pied** | 5 % | *Old Ram*: curled horns, frill | 4 breaths in reserve instead of 3 | *Hardy*: health regained × 2 |

The temper only affects your own dragon: wild dragons have no needs. With the sandbox option *Dragon coats* unchecked,
every dragon is a Hill Rust of the usual build, with no coat effect, and so are its molt scales (0.10.19).

<details><summary>The four builds, in flight and landed (renders)</summary>

<img src="docs/images/formes_vol.png" width="860" alt="The four saddled dragons gliding, same scale, grey background: from left to right Hill Rust (usual build), Sinkhole Black brute with buffalo horns, slender River Grey with a long neck and long wings, Limestone Pied old ram with curled horns">

<img src="docs/images/formes_sol.png" width="860" alt="The four saddled dragons landed, same scale: Hill Rust, taller and thicker Sinkhole Black, slender River Grey with a long tail, Limestone Pied ram with a frill">

*Left to right: Hill Rust, Sinkhole Black, River Grey, Limestone Pied. The mod's 3D models rendered outside the game,
with the game's camera and object lighting, on a neutral background.*

<img src="docs/images/vol_dragon.png" width="400" alt="Animation: the saddled rust dragon with scaled skin flaps its wings in flight">
<img src="docs/images/rendu_dragon.png" width="480" alt="Rust dragon landed, scaled skin, low veined wings, worn leather saddle on its back">

*The flight cycle (20 frames, 12 per second as in game) and the landed dragon with its saddle. Renders, not in-game
captures.*

</details>

## In game

1. **Create a Hollow Rider** and read Mamaw's Letter: right-click > *Inspect*.
2. **Call** (outdoors): left arrow, or right-click > *Call a dragon*. It lands outside, on the ground, even if you walk
   into a house meanwhile (0.10.24; before, it could land in the bedroom). Left on a roof, it can be called down.
3. **Mount** (within 4.5 tiles, same floor): left arrow, or right-click > *Ride the dragon*.
4. **Fly**: movement keys steer (on the ground, forward takes off); up and down arrows change altitude, 2 to 7
   floors above the ground (or above the roof of a tower, where the dragon can also land: 0.10.20; over the tallest,
   never above floor 31, the highest of a map: 0.10.21) depending on your level; the run key goes faster from level 3. Above your head: "Old Rust (Hill Rust)  -  stamina 73%  -  fire
   2/3".
5. **Fire breath** (from level 2): right arrow, or right-click > *Fire breath*. Up to 6 zombies in front of the
   dragon catch fire, never under a roof. From level 5, buildings and trees catch real game fire too (4 fires per
   breath at most), which spreads.
6. **Land**: down arrow to the ground. **Get off**: left arrow, or right-click > *Get off the dragon*. Your dragon
   waits 7 min 30, then flies home.
7. **Look after it**: near your landed dragon, right-click > *its name* > *Info*, *Pet*, *Feed*, *Tend*, *Bake
   coke* or *Rename your dragon (Hill Rust)*, the coat in brackets.

In multiplayer, any other player can **ride behind** a Hollow Rider of level 4 or more whose bond with their dragon
is 60 or more: right-click > *Climb on behind the rider*. The passenger doesn't steer, breathe fire or earn XP.

Your dragon **tires** in flight (5 min at level 0, up to about 9 min at level 10, twice as fast when climbing or
running) and gets its breath back in 2 min on the ground; it won't take off under 30 %, even landed next to a building
(before 0.10.23, holding the keys toward its wall made it climb up to the roof). It keeps **3 breaths** in reserve and
makes a new one every 20 game minutes.

<details><summary>Right-click menu, stamina and breath in numbers</summary>

| Menu entry | When it shows | Greyed out if |
|---|---|---|
| *Call a dragon* | Hollow Rider, your dragon not landed within 6 tiles | indoors or in a vehicle ("Go outside to call a dragon") |
| *Ride the dragon* | a landed dragon within 6 tiles (yours first) | not a Hollow Rider, not your dragon, wild dragon, in a vehicle, more than 4.5 tiles away, on another floor or dragon too nervous (reason in the tooltip) |
| *your dragon's name* > *Info*, *Pet*, *Feed*, *Tend*, *Bake coke (8 charcoal into 4)*, *Rename your dragon (Hill Rust)* | your dragon within 12 tiles, not at its nest | see [docs/jeu.md](docs/jeu.md) |
| *Get off the dragon* | mounted | in the air ("Land first (fly down to the ground)") |
| *Jump (parachute)* (instead of *Get off the dragon*) | mounted, in the air, Knox Parachute active and a packed parachute on your back | less than 3 floors above the ground ("Too low to jump: climb higher") |
| *Whistle* (right-click the Hollow Whistle) | the item in your inventory | Hollow Rider indoors |
| *Info* | mounted | — |
| *Fire breath* | mounted | — (before level 2, without a charge or too soon: refused with a message) |
| *Climb on behind the rider* | multiplayer, a landed dragon with a Hollow Rider in the saddle, within 6 tiles | in the air, seat taken, in a vehicle, more than 4.5 tiles away or on another floor, rider under level 4, bond under 60 |
| *Get off the dragon* (passenger) | passenger | in the air |

| What happens | Default |
|---|---|
| Cruise flight | full → empty in 5 min at level 0; 4 % less drain per level (≈ 5 min 25 at level 2, ≈ 9 min 15 at level 10) |
| Climbing, or flying with the run key | drain × 2 |
| Each breath | −5 % stamina |
| At 25 %, then 0 % | "Your dragon is tiring: land soon", then it comes down to land on its own |
| Rest | landed (even with you in the saddle) or at its nest: empty → full in 2 min |
| Take-off | not below 30 % ("Your dragon is too tired to take off") |
| Breaths in reserve | 3; one more every 20 game minutes (≈ 1 min 15 real time) |
| Delay between breaths | 6 s (levels 2 to 4), 4 s (5 to 7), 3 s (8 to 10) |

</details>

### The breath that cooks (0.9)

Your dragon's fire is a tool too, as it was for the Hollow families.

- **Coke**: near your landed dragon, right-click > *its name* > *Bake coke (8 charcoal into 4)*. Eight pieces of
  charcoal from your inventory become four coke, for one breath charge (Dragon Handling level 2).
- **Molted scales**: a well-kept dragon (bond 40, at least half its health) sometimes sheds a scale of its colour when
  you pet it, one per game day at most (two with a bond of 80). You can also find them, very rarely, when foraging in
  the woods and fields, and where
  a wild dragon rested, among bones.
- **Hollow salves**: three recipes made from game items, that anyone can prepare. Give them to your dragon with
  right-click > *its name* > *Tend*.
- **Hollow Whistle**: a new Hollow Rider gets their family's whistle with Mamaw's Letter. Right-click > *Whistle*
  calls your dragon. A survivor who was never Shown draws a wild dragon instead, which dives at them (single player
  only, by default).
- **Parachute jump**: with the Knox Parachute mod and a packed parachute on your back, the call key (or right-click >
  *Jump (parachute)*) makes you jump off your dragon in flight, at least 3 floors above the ground, or above the roof
  of a tower (0.10.18). The canopy opens as in any fall, and your dragon flies home. Landed on a river or a lake, even
  in the middle of the Ohio, you are led ashore (0.10.17).
- **Cairn** (option *The dragon can die*): six stones in a cairn (the game's stone cairn), raised within 3 tiles of
  where your dragon died, within 30 days, make the next one start at bond 40.

<details><summary>Recipes and remedies in numbers</summary>

| Recipe | Ingredients | Effect |
|---|---|---|
| *Make Hollow Clay Poultice* (First Aid 3) | mortar and pestle (kept), 1 clay, 3 comfrey, fresh or dried | +0.25 health |
| *Make Lard Salve* | mortar and pestle (kept), 1 lard, 2 comfrey or plantain, 1 fired clay jar | +0.15 health, three times; the jar comes back empty |
| *Make Chamomile Smudge* | 3 dried chamomile, 1 charcoal, a bowl (kept) | mood −20, nervousness half as long |

Two game hours must pass between two healing remedies, and one hour between two smudges. Each remedy gives +1 bond,
and +1 Dragon Handling XP on your own dragon. With the option *Feed another rider's dragon*, you can also tend
another player's dragon. Baking coke costs one charge, 5 % stamina and the hunger of one breath, and gives +2 Dragon
Handling XP.

</details>

### Looking after your dragon

<img src="docs/images/soins_fiche.en.png" width="600" alt="The dragon sheet, a dark game window: on the left the black brute dragon; on the right its name, Soot, its coat and build, five bars (bond, fullness, health, calm, stamina), three breath boxes with two full, the rider's Dragon Handling level and its temper, and the Rename and Feed buttons">

*Your dragon's sheet (Info), drawn outside the game with the mod's texts and colours.*

Your dragon has a **bond** with you, **hunger**, **health** and **mood**, kept by the server (in single player, by your
game). Feed it meat (raw or cooked, not rotten, not canned), pet it and fly together: at bond 60 it takes a
passenger, at 80 it comes twice as fast and claws zombies off you. Hungry, its stamina is capped; starving, it won't
breathe fire or take off. Badly hurt by zombies or fire while landed, it flees to its nest for 12 game hours (or dies,
if *The dragon can die* is checked). Too nervous, it refuses to be ridden for a while. In flight, a column of **dragon
moodles** next to yours shows what is wrong. In multiplayer, its needs freeze while you are offline.

<details><summary>Needs in numbers, the dragon moodles</summary>

| Need | Goes up with / down with | What it changes |
|---|---|---|
| **Bond** (0 to 100, starts at 30) | feeding, petting (once per game hour), flying together, burning zombies / starving, not seeing you for 3 game days, burns from its own fires | under 20: may ignore your whistle; 40+: stamina drops 10 % slower; 60+: takes a passenger; 80+: comes twice as fast and claws a zombie on you every 3 s, on the ground |
| **Hunger** | about a third of its hunger bar per game day, plus flying and breathing / meat | hungry: stamina capped at 75 %; starving: no fire, no take-off, loses bond and health |
| **Health** | rest / zombies against it while landed, fire under it, starvation | hurt: speed and stamina −20 %; at 0: flees to its nest for 12 game hours (or dies) |
| **Mood** | rest, petting, food / zombies near it while landed, wounds, hunger, your long absence | nervous: comes half as fast; very nervous: refuses to be ridden for 10 game minutes |

Count on 1.5 to 2.5 kg of meat a game day; at its nest it hunts a little on its own (its hunger stays under half).

<img src="docs/images/soins_moodles.en.png" width="760" alt="The eight scale-shaped dragon moodle icons (head, winded wing, starving meat, hurt broken heart, nervous eye, too nervous crossed-out saddle, loyal green heart, nest), the in-flight column with the name Soot and a help bubble, and the line above the rider: Soot (Sinkhole Black), stamina 18 %, no fire, starving">

*The dragon moodles and the line above the rider, drawn outside the game with the mod's icons and texts.*

</details>

Every number, the menu, the sheet and the moodles: [docs/jeu.md](docs/jeu.md).

### The Dragon Handling skill

A real game skill, from 0 to 10, in the skills window under *Farming*. Its tooltip lists each level:

| Level | Unlocks | Level | Unlocks |
|---|---|---|---|
| 0 | call and ride; 2 floors up; speed × 0.7; no running | 6 | full speed: 7 tiles/s, 12.6 with the run key |
| 1 | 3 floors | 7 | 7 floors |
| 2 (start) | fire breath, every 6 s, zombies only | 8 | a breath every 3 s |
| 3 | running in flight; speed × 0.85 | 9 | your dragon tires 10 % slower |
| 4 | 5 floors; a passenger (bond 60) | 10 | speed × 1.1 |
| 5 | real fires; a breath every 4 s | | |

**XP**, for the Hollow Rider only: flying (1 per 10 s), zombies set on fire, soft landings, calls, petting and feeding
your dragon. About 7 h 30 of flight takes you from level 2 to 10; the three **Hollow Rider's Manuals** speed it up.
With *Hollow Rider progression* unchecked, everything is unlocked from the start.

### Keys (Options > Mods > Dragon Bloodline)

| Action | Default key |
|---|---|
| *Dragon: call / mount / dismount* | left arrow |
| *Dragon: gain altitude* (on the ground: take off) | up arrow |
| *Dragon: lose altitude* (down to landing) | down arrow |
| *Dragon: fire breath* | right arrow |
| Steer / fly faster (× 1.8, from level 3) | the game's movement keys / run key |

### Sandbox options (page "Dragon Bloodline")

28 options, among them *Wild dragons* (1), *Attack chance (%)* (35), *Hollow Riders are spared* (on), *Fire breath
burns buildings and trees* (on), *Story items in loot* (1), *Dragon coats* (on) and *The dragon can die* (off).

<details><summary>All 28 sandbox options</summary>

| Option | Default | Range | Effect |
|---|---|---|---|
| *Wild dragons* | 1 | 0 to 5 | dragons that fly over your area; 0 = none (Hollow Riders keep their dragon) |
| *Hours between flyovers* | 4 | 0.25 to 72 | average game hours between two flyovers of the same wild dragon |
| *Attack chance (%)* | 35 | 0 to 100 | chance that a dragon that sees you outdoors dives at you; 0 also stops a landed dragon from attacking |
| *Dragon damage* | 1 | 0 to 5 | multiplies claw and fire wounds; at 0, claws still knock you down |
| *Hollow Riders are spared* | on | — | dragons never attack a Hollow Rider |
| *Flight speed* | 1 | 0.5 to 3 | multiplies the ridden dragon's speed; in multiplayer, 15 tiles/s at most |
| *Fire breath burns buildings and trees* | on | — | real game fires from level 5 (4 per breath at most); they spread with the game option *Fire Spread*; wild dragons never start them |
| *Short flames on the ground* | on | — | 1 to 3 small flames for 4 to 8 s that never spread (single player); they count in the zombie limit below |
| *Hollow Rider progression* | on | — | off: everything unlocked from the start, as at level 10 (stamina and charges still apply) |
| *Dragon Handling XP* | 1 | 0 to 10 | multiplies the XP the mod gives |
| *XP multiplier: Dragon Handling* | 1 | 0 to 1000 | only used when the game option *Use Global Multiplier* is unchecked |
| *Breaths in reserve* | 3 | 1 to 10 | your dragon's breath charges |
| *Minutes to regain a breath* | 20 | 1 to 600 | game minutes per charge |
| *Zombies set on fire per breath* | 6 | 0 to 50 | the nearest in front of the dragon, small ground flames included |
| *Story items in loot* | 1 | 0 to 10 | multiplies the chance to find the story items (0 = never); only containers the game hasn't filled yet |
| *Dragon coats* | on | — | off: every dragon a Hill Rust, usual build, no coat effect |
| *Your dragon's hunger* | 1 | 0 to 10 | how fast your dragon gets hungry; 0 = never |
| *Damage to your dragon* | 1 | 0 to 10 | multiplies what hurts it; 0 = invulnerable |
| *Bond with your dragon* | 1 | 0 to 10 | how fast the bond rises and falls; 0 = it no longer moves |
| *The dragon can die* | off | — | on: it dies at 0 health (your next call brings a new one, bond 30: "Another Hollow dragon answered your whistle"); off: it flees to its nest for 12 game hours |
| *Your dragon's mood* | on | — | off: it always stays calm |
| *Feed another rider's dragon* | off | — | multiplayer; on: right-click another rider's landed dragon > *Someone else's dragon* > *Feed*, *Tend* (or *Info*); you build your own bond with it |
| *Coke breath* | on | — | your landed dragon bakes 8 pieces of charcoal into 4 coke for one breath charge |
| *Molted scales* | on | — | scales when petting, when foraging (if there are wild dragons) and at resting places |
| *Wild dragon resting places* | on | — | a wild dragon that landed sometimes leaves bones and a scale behind; never in town |
| *The whistle draws wild dragons* | Single player only | Never, Single player only, Always | a survivor who was never Shown and whistles outdoors makes a wild dragon dive at them, once per game day at most |
| *Parachute jump (Knox Parachute)* | on | — | with the Knox Parachute mod, jump off your dragon in flight (3 floors at least) |
| *Hollow radio* | on | — | the families' frequency (27.2 MHz) and the emergency broadcast line after a real wild dragon pass; the frequency is set up when the game loads |

The mod reads each option when it uses it: a new value counts right away (except *Story items in loot*,
applied when the game loads, *Hours between flyovers*, which counts at the dragon's next departure, and the *Hollow radio* frequency, created
when the game loads: unticking it silences it at the next load). In an existing single-player save, these
options can only be changed through debug mode.

</details>

### Player options

- Options > Mods > Dragon Bloodline > *Test log (console.txt)* (off): the mod writes its `[DragonBloodline]` lines to
  `~/Zomboid/console.txt` even without `-debug`, for bug reports.
- The game's option *Display 3D Items* (Options > Display & Performance, on): off, the dragon is drawn with 2D images
  and hides its rider in flight.

## Wild dragons

They come **wherever you are**, day and night, in any weather. Times for the game's default day length (1 hour of
game = 3 min 45 real time):

| What happens | Default |
|---|---|
| Wild dragons | 1 (sandbox option, 0 to 5) |
| First flyover of a new game | between 45 s and 7 min 30 |
| Then | every 9 to 21 real minutes (15 on average) |
| Flyover | a straight line that passes within 18 tiles of you, 11 to 15 m up, in about 30 s |
| Dive | if it sees you **outdoors** (not in a building or a vehicle) within 30 tiles: 35 % chance; "A dragon is diving at you!"; it gives up if you take shelter, or after 15 s |
| Hit | claws (55 %: 1 or 2 wounds, no zombie infection, and you fall) or fire (45 %: 1 to 3 burns) |
| Rest | one flyover in four, it lands for 2 to 6 min, 10 to 30 tiles from you, and attacks anyone except a Hollow Rider who comes within 6 tiles |

A Hollow Rider is never attacked (default: option *Hollow Riders are spared*): the dragon greets them with a growl. Your own dragon attacks no one.

<img src="docs/images/ou_ca_se_passe_sauvage.en.png" width="480" alt="Top-view diagram to scale of a wild dragon flyover: the path, which starts and ends 90 tiles from you, the 40-tile ring where it may look for a place to land, the 30-tile ring where it can spot you">

## The story

At seven, every child of the Hollow families is "Shown at the Hollow": the dragon learns their scent. Only one per
generation gets the family whistle. In 1958 the Army opened a file, EMBER, then closed it. In July 1993 the families
died or turned, and their dragons went out hunting.

The papers open with right-click > *Inspect*, like the game's flyers; the three Manuals are skill books
(right-click > *Read*). Each Hollow Register leaf tells of one of four families, picked at random when it turns up.
With the author's Knox Visitor mod, one Nest Book in two has an extra line.

<details><summary>All the story items (19), and how to get them</summary>

| | Item | How to get it | What it is |
|---|---|---|---|
| <img src="docs/images/icone_lettre_meme.png" width="32" alt="Folded letter, rust wax seal with a flame"> | **Mamaw's Letter** | given to a new Hollow Rider | your grandmother's letter: how to whistle for your dragon, and its name |
| <img src="docs/images/icone_page_bible.png" width="32" alt="Torn, scorched page, flame in the margin"> | **Hollow Register Leaf** ("Family Bible Page" before 0.8) | loot | a family's heirs of the whistle (Pruitt, Sexton, Spurlock or Akers), its dragons and its whistle |
| <img src="docs/images/icone_carnet_nid.png" width="32" alt="Black leather notebook branded with a flame"> | **Nest Book** | loot | the notebook of whoever fed the Sextons' dragon, until 8 July 1993 |
| <img src="docs/images/icone_note_braise.png" width="32" alt="Army memo with a scorched corner and a red flame stamp"> | **EMBER File Memo** | loot, bunker only | an Army memo of 14 November 1958, stamped CLOSED: the original |
| | **EMBER File Withdrawal Slip** | loot | the card left in the post records in place of the file |
| | **Copy of a 1789 Deed** | loot | a land sale, and a note in the margin |
| | **Letter from a Louisville Publisher** | loot | 1961: a publisher turns down a manuscript by Ada Pruitt |
| | **Smithy Ledger Page** | loot | the Coalfield farrier, in 1882 |
| | **Lime Sack Label** | loot | "Hollow Lime", Pruitt & Sons |
| | **Showing Quilt** | loot | a child's quilt with a scorched edge (a keepsake: nothing to read) |
| <img src="docs/images/icone_manuel_1.png" width="32" alt="Rust book, flame on the cover"> | **Hollow Rider's Manual I: "The Whistle and the Saddle"** | loot | Dragon Handling skill book, levels 3-4 (XP × 5 at most) |
| <img src="docs/images/icone_manuel_2.png" width="32" alt="Black book, flame on the cover"> | **Hollow Rider's Manual II: "Winds, Roofs and Landings"** | loot, rarer | levels 5-6 (XP × 8 at most) |
| <img src="docs/images/icone_manuel_3.png" width="32" alt="Grey-blue book, flame on the cover"> | **Hollow Rider's Manual III: "Fire That Cooks"** | loot, rarest | levels 7-8 (XP × 12 at most) |
| | **Hollow Whistle** | given to a new Hollow Rider; loot | a family's bone whistle: *Whistle* calls your dragon |
| | **Home VHS: Family films 1958-1966** | loot | family films copied onto tape: watch it in a VCR hooked up to a TV |
| | **Molted Scale (Hill Rust)**, **Molted Scale (Sinkhole Black)**, **Molted Scale (River Grey)**, **Molted Scale (Limestone Pied)**: one per coat | your dragon, when petted; foraging; wild dragon resting places | as big as a hand, hard as horn |

</details>

<details><summary>Spoiler: Mamaw's Letter</summary>

> Honey,
>
> If you're reading this, the phone's dead and I didn't make it back from Muldraugh.
>
> Go outside, away from the roofs, and whistle like I taught you: two notes, the second one lower. *(your dragon's
> name)* will come. That beast has known your smell since the night of your Showing, and they never forget.
>
> Don't let it go hungry. A hungry dragon don't know nobody.
>
> The other Hollow beasts are out. They won't hurt you, you're family. Folks who were never Shown, they will. Keep
> them under a roof.
>
> And don't tell the soldiers a thing. They came around once already, back in '58.
>
> Love you.
> Mamaw

The other papers are left for you to find. The story, the loading-screen tips and the Manuals in detail (in
French): [docs/histoire.md](docs/histoire.md).

</details>

### The Hollow radio (0.10)

- **The families' frequency, 27.2 MHz**: tune a Premium Tech., Tactical or US Army walkie-talkie, the army manpack
  radio or a ham radio to it (FM sets don't go that low). During the first ten days of the game, an old man of the
  Hollow families talks there every two hours, from 6 AM to 10 PM, then every three hours; what he says changes with
  the days. After that, the frequency goes silent.
- **The emergency broadcast** (the game's AEBS, on its usual FM frequency): when a wild dragon really flew by in the
  last two game hours, the next hourly bulletin has one more line, right after its opening (0.10.19), with the side of
  the map (0.10.20: the real one; it always said "Central" with game 42.23): "Large airborne contact, North-East
  sector. Non-mechanical. No transponder." Once per flyby.
- **The tape** *Family films 1958-1966*: in a VCR hooked up to a TV, like the game's tapes. Once seen, it is listed
  under the *Hollow VHS* tab of the Literature window (0.10.19).
- Sandbox option *Hollow radio* (on). In multiplayer, the radio speaks the server's language to everyone (English if
  the mod lacks that language); the tape plays in each player's own language.

<details><summary>Spoiler: who talks on the families' frequency</summary>

Earl Pruitt, born in 1938 (the Pruitt leaf). News for the first three days, then he reads out the family names (days
4 to 7), then you mostly hear his whistle (days 8 to 10, with one last sentence), then silence. His lines (in French):
[docs/histoire.md](docs/histoire.md#la-radio-du-creux-010).

</details>

### Where to find the story items

<img src="docs/images/ou_trouver_histoire.en.png" width="640" alt="County map: Coalfield south-east of Brandenburg, the March Ridge bunker, seven Army storage sites and three control rooms">

*The rare places. Bookstores, libraries, churches, farms and houses are in almost every town.*

These items are **rare**. Chance that **one** container holds the item, with the *Apocalypse* preset:

<details><summary>Every place and its chance</summary>

| Item | Where to look | Towns | Chance |
|---|---|---|---|
| Hollow Register Leaf | shelves and side tables in the living rooms of the old wooden houses of **Coalfield** | Coalfield (south-east of Brandenburg; 16 houses) | ≈ 4.7 % |
| | pawn shop antique display case | Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 2 % (first case) |
| | church metal shelves | 36 churches, in almost every town | ≈ 1.2 % |
| | living-room shelves in trailer parks | trailer parks | ≈ 1.2 % |
| Nest Book | tool cabinets in farm storage | countryside (110 farms) | ≈ 2.4 % |
| | barns: metal shelves, crates, other furniture | countryside (185 barns) | ≈ 0.2 to 0.65 % |
| EMBER File Memo | the Cold War bunker of March Ridge (basement): storage, lockers | March Ridge | ≈ 1.3 % / ≈ 0.7 % |
| EMBER File Withdrawal Slip | counters in Army storage and control rooms | Army camps between Louisville and Valley Station (Knox Boundary Camp), near Brandenburg, Echo Creek, Riverside and Rosewood (see map) | ≈ 2.4 % |
| | army surplus shelves | Louisville, Irvington, Muldraugh + 3 out of town | ≈ 0.13 % |
| Copy of a 1789 Deed | the mayor's desk in **West Point** | West Point (a single room) | ≈ 4.7 % |
| | the sheriff's desk, living-room shelves and side tables of the old houses of Coalfield | Coalfield | ≈ 2.4 % / ≈ 1.2 % |
| Letter from a Louisville Publisher | book boxes, family keepsakes, bedroom desks | everywhere | 0.16 % or less |
| Smithy Ledger Page | counters of the old Coalfield smithy | Coalfield | ≈ 7 % |
| | shelves of today's smithy (only one on the map) | out of town, south-east of Riverside | ≈ 2.4 % |
| Lime Sack Label | tool cabinets in farm storage; barns | countryside (110 farms, 185 barns) | ≈ 1.2 %; ≈ 0.2 to 0.65 % |
| Showing Quilt | dressers, side tables and wardrobes in the bedrooms of the old houses of Coalfield | Coalfield (22 houses) | ≈ 2.4 % |
| Hollow Whistle | shelves and side tables in the living rooms of the old wooden houses of **Coalfield** | Coalfield (16 houses) | ≈ 1.2 % |
| | pawn shop antique display case | Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 0.6 % (first case) |
| | barns: metal shelves, other furniture | countryside (185 barns) | ≈ 0.1 % |
| Family films 1958-1966 (VHS) | shelves and side tables in the living rooms of the old wooden houses of **Coalfield** | Coalfield (16 houses) | ≈ 1 % |
| | living-room shelves in trailer parks; pawn shop antique display case | trailer parks; Louisville, Rosewood, Brandenburg, Muldraugh | ≈ 0.3 % |
| Manuals I / II / III | the farming shelf of each bookstore (one per bookstore) | 20 bookstores, 11 of them in Louisville | ≈ 2.4 / 1.9 / 1.4 % |
| | the outdoors shelf of each library (one per library) | 29 libraries, 12 of them in Louisville | ≈ 2.4 / 1.9 / 1.4 % |
| | bedroom shelves of the old houses of Coalfield | Coalfield (22 houses) | ≈ 1.2 / 0.7 / 0.5 % |
| | living-room shelves in trailer parks | trailer parks | ≈ 0.5 / 0.24 / 0.12 % |

The Register leaf, the Nest Book, the Manuals, the whistle, the tape and several 0.8 papers are also found, more rarely (about 0.1 % or
less), in closets, attics, garages, sheds, book and linen boxes, and in pawn shop antique cases (≈ 0.2 to 0.6 %). The sandbox option *Story items in loot* multiplies these chances (0 = never, 10 = common). Mamaw's Letter is not loot. The mod's only
recipes are the three Hollow salves (above).

</details>

Every place, the odds of each container and coordinates (in French): [docs/ou-trouver.md](docs/ou-trouver.md).

## Multiplayer

> **Multiplayer: in testing.** Tried on one computer (a local server and two games), not yet by players on separate
> computers. Back up your world first, and please [report any bug](#report-a-bug).

- **Nothing changes for players**, except the passenger. Everyone sees the same dragons in the same place, wounds
  from dragons stay, breath fires burn for everyone. Every Hollow Rider has their own dragon, tied to their account.
- **The server decides**: wild dragons, your dragon (owner, name, nest, stamina, charges, needs), XP, real fires,
  zombies set on fire, loot, Mamaw's Letter and the whistle, coke, scales and salves (items taken and given by the
  server), the Hollow radio (the game only broadcasts from the server). The rider's computer steers without waiting; the server checks speed
  and altitude against the rider's level.
- **Server**: `Mods=DragonBloodline` in `Zomboid/Server/<server>.ini` (and `WorkshopItems=` once the mod is
  published). Keep `AntiCheatNoClip` disabled (the default).
- **A rider who disconnects in flight**: with a passenger, the dragon lands straight down (above a flat roof, on the
  ground beside it; above water, on the nearest bank) and the passenger gets off unharmed; without one, it flies home.
  A dragon whose rider called it and left before it arrived flies back to its nest.
- **Never left on water**: a character can't take a step on water, so one set down there (dismounting a dragon landed
  on a river, coming back in the game above water, even after a disconnection on the way) is led to the nearest bank,
  10 tiles every 1.5 s. In the middle of a wide river (the Ohio is about 300 tiles wide), where no bank is in sight, the
  walk heads for the last dry ground you flew over, and turns to a bank as soon as one comes in sight (0.10.17).
  Mounting a dragon ends the walk (0.10.18). A dragon left landed on the water answers its rider's call from the bank.
- **A server that freezes or slows down, or a rider's connection that drops for a moment** (a save, loading the map,
  an overloaded machine, Wi-Fi): riders keep their seat, and the server's copy of their dragon catches up with them
  within a second (0.10.21). Before, every rider lost their seat in mid-flight after 8 s of freeze; and at full speed,
  one slow server frame or a 1.5 s network cut could leave the server's copy stuck behind until the rider lost their
  seat. Since 0.10.23 it also follows a rider who comes down right after (worn out, or higher than their level
  allows): it could stay up to 13 levels below them.
- **Other riders seen seated**: after a server freeze, a very slow frame in your game, or a player the game takes out of
  the world and puts back, another mounted player (rider or passenger) was seen standing on their dragon, and
  "walking" in the air during the flight, with footstep sounds, until they dismounted. They now keep the rider's pose
  in your game, and sit down again as soon as their dragon stops (0.10.22).
- **Status (0.10.25)**: tried on a dedicated server since 0.7.1, and in a hosted game too since 0.8.0 (details below).
  0.10.5 to 0.10.25 were tried with game 42.23.0 in all three modes.

<details><summary>Test results, version by version</summary>

Checked by an off-game test bench, then tried on 2026-12-05 with a local dedicated server and two games on one computer: calling, passenger, flight, breath, claw defence, disconnecting in flight and reconnecting work. The first message to the server, lost on joining, is fixed in 0.7.2 (checked in game the same day). 0.8.0 was tried the same day on a dedicated server and in a hosted game: papers drawn by the server reach the player with the same family, and the replaced-dragon message shows. Not yet tried by two players on two computers. 0.9.0 was tried in game on 2026-12-06, in single player, on a dedicated server and in a hosted game: coke, molt, salves, whistle, the Knox Parachute jump, resting places and the cairn work, and what the server creates or removes reaches the player. The lard salve showed one use less on the player's side: fixed in 0.9.0 before release. 0.10.0 was tried the same way on 2026-12-06: the families' frequency, the emergency broadcast line and the tape reach the players; a server's radio spoke English or mixed two languages: fixed before release. 0.10.1 was tried on 2026-12-06 in single player, on a dedicated server set to Spanish and in a hosted game: the salves take the right ingredients on both sides, the broadcast line is said once per flyby, and Earl speaks Spanish to a player whose game is in French. By default, a survivor's whistle doesn't draw wild dragons in multiplayer (option *The whistle draws wild dragons*). 0.10.5 was tried on 2026-12-18 with game 42.23.0, on a dedicated server, in a hosted game and in single player: the rider sits in the saddle again (42.23 changed the call that lets a character pass through walls); mounting and dismounting no longer take away what the server had noted on the character (letter, whistle, other mods); a dragon landed under a power line stays landed and takes a passenger; a rider who left in mid-flight comes back on the ground unharmed.

</details>

<details><summary>For the server admin</summary>

- Sandbox options are on the same page, "Dragon Bloodline".
- `AntiCheatNoClip` on pulls a rider back near walls and roofs: leave it off (the default).
- Recommended: add `-DragonBloodline.ride` to `ClientCommandFilter`, or the server's `cmd` log records every flight
  message (10 per second per rider).
- Flight speed is capped at 15 tiles/s, under the game's speed anti-cheat (20); the breath follows the server's fire
  rules (`NoFire`, `SafehouseAllowFire`).
- With `SafehouseAllowTrepass` off, a rider who lands in another player's safehouse is put on foot after 3 s, and the
  game sends them out as it does on foot (0.10.24). Flying over it is allowed.
- If *Use Global Multiplier* is unchecked, also set *XP multiplier: Dragon Handling*.

</details>

Who runs what, log lines, how to test with several players (in French): [docs/multijoueur.md](docs/multijoueur.md).

## Compatibility

- **Game**: Build 42.22 or later (checked on 42.22.2 and 42.23.0).
- **Existing save**: add it anytime; to become a Hollow Rider, create a new character.
- **After a crash** of the game or the server: your dragon comes back with your character (name, coat, bond, needs), at
  its nest; call it (0.10.25; before, a brand-new dragon could take its place).
- **Removing the mod**: ⚠️ don't remove it from a save where a character has the trait: the game can no longer read
  that character (seen in game, single player, 42.23.0). Make a copy of the save first.
- **Game files**: none replaced. The mod adds a profession, a trait, a skill, 22 items (papers, Manuals, whistle,
  scales, salves, tape), 3 recipes, 59 hidden technical items (the frames of the 3D dragon), 6 sounds and loading
  tips. It wraps two game functions: showing a paper you read (for its own papers only) and the AEBS hourly bulletin.
- **Knox Parachute** (same author): jump off your dragon in flight with a packed parachute (option *Parachute
  jump*).
- **Other mods**: no known conflict. Mods that want to use a dragon's fire have a small API (`DragonBloodline.API`,
  [docs/developper.md](docs/developper.md), in French).

## How it works

The dragon is not one of the game's animals (those never leave the ground): it is a record saved with the game,
flown by the server and drawn as a 3D model swapped 12 times a second. The breath uses the game's own fires and
burning, so everyone sees the same thing.

Full details, with the game code each point was checked against (in French): [docs/technique.md](docs/technique.md).

## Known issues

| Issue | What happens |
|---|---|
| Multiplayer in testing | tried on one computer only, not yet by two players on two computers; feedback welcome |
| No straddling animation in the game | the rider uses the car driver pose |
| *Display 3D Items* off | the 2D dragon hides its rider in flight |
| Split screen | only the first player of each computer is handled |
| ⚠️ Removing the mod from a save with the trait | see [Compatibility](#compatibility) |
| Speed check of the server | still leaves a margin (a cheater could fly at about 20 tiles/s); to be tightened after a two-player test |
| Mod size | about 97 MB: four builds of 59 detailed 3D frames each |

<details><summary>Not yet seen in game</summary>

A whole game without debug mode, high flight since the black-tile fix, Manuals II and III, an old save, multiplayer on
two computers, the final icons; a scale and a tape picked up by a player (the game does draw them: seen on 2026-12-06)
⏳. Seen on 2026-12-06: the four new languages, Manual I, hunger, Earl's whole programme, the API used by another mod.

</details>

All limits:
[docs/technique.md](docs/technique.md#limites-connues); tests: [docs/essais.md](docs/essais.md).

## Languages

English, French, Spanish (also for Mexico, Chile and Argentina), Brazilian Portuguese, Russian, Simplified Chinese.
The last four are AI translations: corrections welcome. A missing line stays in English. In Chinese, the papers and
the 30 dragon names stay in English: the game's print window has no Chinese characters.

## FAQ

<details><summary>Six common questions: no dragon, no fire, no take-off, no story items, invisible dragon, a log line</summary>

**I can't call a dragon.** You need the *Hollow Rider* profession (a new character) and to be outdoors. If your
dragon is already landed or on its way: "A dragon is already here".

**My dragon won't breathe fire.** You need Dragon Handling 2, a charge ("fire 0/3": about 1 min 15 per charge) and
the delay of your level; a starving dragon refuses too.

**My dragon won't take off.** Its stamina is under 30 % (let it rest 2 minutes), or it is starving: feed it.

**I never find the story items.** They are rare on purpose: see [Where to find the story items](#where-to-find-the-story-items)
and the option *Story items in loot*.

**The dragon is invisible, or an icon floats in the sky.** Check that *Display 3D Items* is on, then look at
`~/Zomboid/console.txt` (tick *Test log (console.txt)* first).

**The log says "mod "DragonBloodline" overrides media/registries.lua".** It is not a conflict: the game runs each
mod's file separately.

</details>

## Report a bug

Open an [Issue on GitHub](https://github.com/fb1cc8d3/DragonBloodline/issues) or post in the Workshop discussion, with your game version, the mod version, your mod list and
the lines of `~/Zomboid/console.txt` around the error (tick *Test log (console.txt)* first, or start the game with
`-debug`). If you can, try with this mod alone.

## Sources, credits and rights

The dragon is a third-party model, modified for this mod:

> "Low Poly Dragon Model 3D" by bocdagla (https://bocdagla.itch.io/low-poly-dragon), licensed under Creative Commons
> Attribution (CC BY; current version CC BY 4.0: https://creativecommons.org/licenses/by/4.0/). Changes: reworked in
> Blender (longer horns, spiked crest, scalloped wings, spade-tipped tail, smoothed surface), new texture painted on a
> new UV map, four coats and three builds, smoothed normals, re-posed (low wings at rest, tail and neck
> motion), saddle added, each animation frame baked into a still 3D model and into 2D images, icon, poster and preview.

Everything else (code, textures, fire, sounds, story texts, most icons) was made for this mod; a few items keep an
icon or a model from the game. Game code checked,
community docs, mods studied and tools (in French): [docs/sources.md](docs/sources.md). For developers:
[docs/developper.md](docs/developper.md).

© 2026 fb1cc8d3. All rights reserved: please do not re-upload this mod or include it in a modpack without
permission. The bocdagla model keeps its CC BY licence. Project Zomboid is a game by The Indie Stone; this is an
unofficial fan mod.
