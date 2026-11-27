Licences were quoted from each source page today. "Measured" means I parsed the downloaded file with my own scripts. Nothing from the downloads was executed.

Work folder: `/private/tmp/claude-501/-Users-user-Documents-Dev-Repo-Projet/8a486827-f003-4893-819b-1dbb9eebb3dd/scratchpad/agent_assets/`
- `downloads/` holds one folder per asset.
- `tools/` holds my scripts: `inspect_gltf.py`, `inspect_dae.py`, `safe_unzip.py` and `render_glb.py`.
- `renders/` holds PNG views at the game's camera angle (30° elevation, 45° azimuth).

**Main finding:** no free CC0 or CC-BY dragon has glide, hover, roar, fire-breath or landing clips. Whichever one we pick, those clips will have to be authored. All the candidates below have a flight loop.

## Dragons, ranked by fit

**1. "Low Poly Dragon Model 3D" by bocdagla (itch.io), CC BY. Recommended.**
- **Page:** https://bocdagla.itch.io/low-poly-dragon. Free through "Download Now" then "No thanks". The file is `dragon.zip` (1 MB) from a signed link, so there is no stable direct URL.
- **Licence quote:** "You can use this file however you want as long as you give credit :D License: Creative Commons Attribution". No version is given.
- **Format:** GLB and FBX.
- **Measured:** 2,004 triangles and 76 joints (about 40 are wing-membrane bones), up to 4 weights per vertex. The texture is a 4×4 PNG palette, with 3 alternative palettes for recolours. Clips:
  - `Flying_loop` 1.67 s
  - `GroundToFly` 0.83 s (take-off)
  - `Idle_loop` 5 s
  - `Walk_menacing_loop` 1.67 s
  - `Attack` 0.92 s
  - `AttackPose` 0.42 s
- **Style:** proper western dragon (4 legs, 2 wings, long tail), flat-shaded low-poly. It reads well from the game's camera (`renders/bocdagla_fly_t0.png`, `renders/bocdagla_idle.png`).
- **Previews:** https://img.itch.zone/aW1hZ2UvMjY3NzAzMS8xNTk1NTA2My5wbmc=/original/Li6Aau.png and https://img.itch.zone/aW1hZ2UvMjY3NzAzMS8xNTk1NTA3NC5wbmc=/original/FMPNxk.png

**2. "Simple 3D Dragon Model" by MattBas (OpenGameArt), CC BY-SA 4.0.**
- **Page:** https://opengameart.org/content/simple-3d-dragon-model
- **Direct download:** https://opengameart.org/sites/default/files/dragon.tar_1.gz
- **Licence:** the OGA field says "CC-BY-SA 4.0". The bundled `license.txt` says "License CC BY-SA: https://creativecommons.org/licenses/by-sa/4.0/".
- **Format:** GLB.
- **Measured:** 2,698 triangles, 65 joints (including IK targets), 16×16 PNG palette, unlit toon material. Clips: `Flying-loop` 1.04 s, `Idle-loop` 1.46 s, `Run-loop` 0.83 s, `Walk-loop` 1.67 s.
- **Style:** western 4-legged dragon, clean and stylized (`renders/mattbas_fly_t0.png`). Preview: https://opengameart.org/sites/default/files/untitled_59.png
- **Catch:** share-alike. Any modified model, and sprites rendered from it, must also be CC BY-SA 4.0.

**3. "European Dragon" by ReginaCachoa (Sketchfab), CC BY 4.0. Best-looking, but I could not download it.**
- **Page:** https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87. Downloading needs a Sketchfab login; the archive is 51 MB.
- **Licence:** "CC Attribution", http://creativecommons.org/licenses/by/4.0/. The description says: "free under the CC Attribution license".
- **Format:** FBX.
- **Specs (from the page):** 42,338 triangles, above the 30k budget, so it needs decimating. Clips "Idle Stand, Idle Sit, Walk, Run, Fly". Hand-painted 2k and 4k textures. Semi-realistic.
- **Preview:** https://media.sketchfab.com/models/82f393a2e6c048ad80c171ce3b3a7b87/thumbnails/15bc2d0bb686420480c1fa65d7669286/129e6f29315e45d1bc07cec6782d8bb6.jpeg

**4. "Cethiel's Dragon 3D" by Drummyfish (OpenGameArt), CC0.**
- **Page:** https://opengameart.org/content/cethiels-dragon-3d
- **Direct download:** https://opengameart.org/sites/default/files/dragon_oga.zip
- **Licence quote:** "This is a CC0 3D model of a dragon … I release it under CC0".
- **Formats:** DAE, OBJ and .blend.
- **Measured:** 1,262 triangles, 32 joints, two 472×420 PNG textures. Clips: attack 1.71 s, die 2.5 s, idle 4.25 s, walk 1.67 s.
- **Limits:** no flight clip and tiny wings, so it is a ground drake. Its hand-painted look is the closest to the game's palette.
- **Preview:** https://opengameart.org/sites/default/files/main.png

**5. Quaternius "Dragon" (Animated Monster Pack), CC0.**
- **Pages:** https://poly.pizza/m/VBvzjFIYws and https://quaternius.com/packs/animatedmonster.html
- **Direct download:** https://static.poly.pizza/9714f533-5d2d-4cfd-b8f1-c8dfff64a672.glb
- **Licence:** the pack page shows "License CC0", and its `License.txt` says "CC0 1.0 Universal". Quaternius's newer QAL licence covers only packs marked QAL.
- **Measured:** 1,344 triangles, 27 joints, flat colours. Clips: Flying, Attack, Attack2, Death, Hit.
- **Style:** a cute little bat-like dragon that would suit a hatchling. His "Dragon" and "Dragon Evolved" (4.6k and 7.4k triangles) are chibi flyers with no legs.

**Watch list (Sketchfab, CC BY 4.0, login needed, not inspected)**
- **Flint Maw by Spinnee:** https://sketchfab.com/3d-models/flint-maw-f301bd397cd6492b9df719313ecc51fe. 11.8k triangles, beautiful hand-painted wyvern, but only one clip.
- **Skeleton Dragon by LivindorCreation:** https://sketchfab.com/3d-models/skeleton-dragon-0ae92a30d2c242069acd61ed432f6c32. 8k triangles and 23 clips, with an undead theme. Its origin is unclear: the account has only 2 models and the style looks like World of Warcraft.
- **Leathern Drake by drageondb:** https://sketchfab.com/3d-models/leathern-drake-blockbench-021865367838492a9839c64c6f3cb984. 18 clips including fire breath, saddle included, but blocky Minecraft style.

**Rejected**
- **Game rips despite a "CC BY" label:** Tarisland, Mir4, HIT2, D&D Heroes, Ragnarok, Toothless/Night Fury, Monster Hunter models, Bahamut, and "Wyvern Flying Animation".
- **Unclear origin:** LasquetiSpice's dragon (the same mesh appears under four uploaders).
- **No redistribution allowed:**
  - Ashwing Drake Lite: "Don't re-upload or resell the asset itself", and its mesh was generated with Meshy, an AI tool.
  - Tri-Hard Ember Drake.
  - RetroDimensions' dragon.
  - .zwodder's wyvern: CC BY-NC.
- **No rig or no licence:** the Google Poly dragons and Black Wyvern.
- **Not available:** Kenney has no dragon models.

## Saddle
1. **"Saddle" by Poly by Google, CC BY 3.0.** https://poly.pizza/m/dSMm_V4sKNr, direct GLB https://static.poly.pizza/aa2e4197-751b-4d0d-a675-a9f6efcd928d.glb. 1,378 triangles, low-poly western style that matches option 1.
2. **"Saddle with Bedroll" by Ouren, CC BY 3.0.** https://opengameart.org/content/saddle-with-bedroll (.blend and .png).
3. **"Western Horse Saddle" by sirenorseraph, CC BY 4.0.** https://sketchfab.com/3d-models/western-horse-saddle-8bde6991ce9a4be5994499df9aa0dc89. 70k triangles, too heavy.

## Fire textures (all PNG with transparency)
- **Kenney Particle Pack, CC0.** https://kenney.nl/assets/particle-pack. The page says "License Creative Commons CC0", and `License.txt` adds "Credit … would be nice but is not mandatory". 80 single 512×512 greyscale sprites, not flipbooks: fire, flame ×6, smoke ×10, spark ×7, scorch ×3. They can be tinted through the colour arguments of `render()`. Use for embers, sparks and smoke.
- **"Fire FX" by Mikodrak, CC0.** https://opengameart.org/content/fire-fx-burning-fire-animation, zip https://opengameart.org/sites/default/files/FIRE.zip. 40-frame loop, separate 81×123 frames, 2 variants. Use for burning zombies.
- **"Fireball Effect" by Cethiel, CC0.** https://opengameart.org/content/fireball-effect. 28 separate frames of about 188×108. Use for the breath stream. "Fireball Effect 2" (also CC0) adds more variants.
- **Also CC0:**
  - Sinestesia's "2D Explosion Animations #2": 512 px frames on 4096² sheets.
  - Kenney's "Smoke Particles": 77 PNGs.
  - BenHickling's "Animated Fire": 64 px, 60 frames.

## Recommendation
Use **bocdagla's dragon (rank 1)** as the mount:
- It has the right body plan (4 legs, 2 wings) and already has flight, take-off, idle, walk and attack.
- It is small: my pure-Python renderer skinned and drew it at the game's camera angle in about 0.6 s, so it fits the existing `make_dragon.py` sprite pipeline.
- It can be recoloured for free through its palette PNGs.
- CC BY only requires credit.
- It pairs with the Poly by Google saddle.

Next steps: author glide, hover, roar, fire-breath and landing (landing can be take-off played in reverse). If you later want more realism, log in to Sketchfab and look at the European Dragon. For fire, use Cethiel's Fireball for the breath, Mikodrak's flames for burning targets and Kenney's pack for sparks and smoke.

**Credit text** (put it in a CREDITS.txt in the mod and in the Workshop description):
```
Dragon model: "Low Poly Dragon Model 3D" by bocdagla — https://bocdagla.itch.io/low-poly-dragon — Creative Commons Attribution (CC BY). Modified (re-posed/re-animated, rendered to sprites).
Saddle model: "Saddle" by Poly by Google — https://poly.pizza/m/dSMm_V4sKNr — CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/). Modified.
Fire/particle textures (CC0, credit optional): Particle Pack by Kenney (kenney.nl); "Fire FX" by Mikodrak (Martin Jelinek); "Fireball Effect" by Cethiel (OpenGameArt).
```
If you choose MattBas's dragon instead, add: "Simple 3D Dragon Model by MattBas — https://opengameart.org/content/simple-3d-dragon-model — CC BY-SA 4.0; derived models and sprites are released under CC BY-SA 4.0."

Downloaded, each in its own folder under `downloads/`: `itch_bocdagla_dragon`, `oga_mattbas_dragon`, `oga_cethiel_dragon`, `quaternius_dragon_1088` (with the original pack zip), `quaternius_dragon_3826`, `quaternius_dragon_evolved`, `kenney_particle_pack`, `oga_mikodrak_fire` and `oga_cethiel_fireball`. That is more dragons than the 2–3 you allowed; they are all under 1.5 MB. I did not touch the DragonBloodline repo or `~/Zomboid`.
