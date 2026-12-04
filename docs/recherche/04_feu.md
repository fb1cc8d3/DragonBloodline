The breath can look far better with Lua alone. Three findings make that possible: real additive glow (the overlay can add light onto the world), dynamic lights along the stream, and "permanent" vanilla fires that never spread. I built an offline mock-up showing the result next to the current blobs: `fire_preview.png` (path at the end).


V = checked in the game's bytecode or vanilla files. I = inferred, needs an in-game check.

## 1. Dynamic light along the breath

**Cheapest recipe (V).** This is the vanilla muzzle flash (`EffectsManager.startMuzzleFlash`):
```lua
local l = IsoLightSource.new(ix, iy, iz, r, g, b, radius, lifeTicks) -- 8th arg = life, in 30-fps ticks
getCell():getLamppostPositions():add(l)                              -- java.util.Stack is exposed to Lua
```
- **Temp lights (V).** In `LightingJNI.checkLights`, a light with `life ~= -1` is handed to `addTempLight(id, x, y, z+32, radius, r, g, b, life*lockFPS/30)` and removed from the Stack.
  - The native side then expires it by itself, so you never remove it, and it cannot be moved.
  - Its radius is not capped in Java.
- **Permanent lights (V).** `life = -1` lights use `addLight` with the radius capped at 20 and r, g, b clamped.
  - `addLamppost` and `removeLamppost` also force a full global light recalculation (`Core.dirtyGlobalLightsCount`).
  - That is what RetroRayGun does; fine for rare flashes, but use `Stack:add` for many lights per second.
- **Moving a light (V).** Vanilla only moves a burning character's light when the character changes tile: remove the old one, add a new one (radius 8, colour 0.61/0.175/0). See `IsoGameCharacter.onFireLightSourceCheck`.
- **Update rate (V).** The lighting thread runs at 15 FPS by default (`PerformanceSettings.lightingFps`). Spawning lights faster than 10–15 per second is wasted.
- **Vanilla values (V).**
  - Fire: colour (0.61, 0.175, 0), radius 5, 8 or 12 depending on the fire stage.
  - Muzzle flash: radius 18, life 6.
- **What gets lit.**
  - Floors and walls get the light (V; that is the whole point of the muzzle flash).
  - Characters get it through the model lighting path (call chain V, visible result I).
  - Lights live on whole tiles and one floor level. Put them at the **ground level under the stream**, not at the dragon's altitude (I).
- **Optional scene tint (I).** `WorldFlares.launchFlare(...)` tints the whole scene's ambient light, but its intensity flickers randomly. Test before using.

## 2. Vanilla fire visuals

- **Fire tiles (V).** Vanilla fires use the frames `Fire_01..03_0..29` and `Smoke_01..03_0..29` (small, medium, large), animated at about 30 fps.
  - They live in `Tiles2x.pack`; I parsed it and extracted them.
  - Each frame sits in a 128×256 tile canvas: `Fire_01_0` is 64×69 at (38,185), `Fire_02_0` 82×113 at (28,143), `Fire_03_0` 111×175 at (13,81).
  - **Lua can draw them (V):** `getTexture("Fire_03_12")` works. Place them with `getOffsetX/Y` and `getWidthOrig/HeightOrig`. They use normal (straight) alpha, so draw them without additive.
- **Loose textures in `media/textures/` (V).**
  - `FireFlame.png`: 1024×512, an 8×4 grid of 128² animation frames on black. Ready for additive drawing.
  - `FireSparksFlare.png`: 256², four quadrants (spark dots, glow flare, two spark bursts).
  - `FireSmokes.png`, and the muzzle flashes `weapons/firearm/fx/muzzle_flash_00..05.png`.
- **What Lua cannot use (V).**
  - The GPU fire/smoke particle system (`ParticlesFire`) has no public spawn function.
  - `IsoFireManager.explode` lights a 5×5 area and burns walls. It is destructive and has no flash sprite.
  - `MolotovSmash` does nothing.

## 3. Additive blending (V)

The chain:
- `getRenderer():setDoAdditive(true)` switches to blending `(GL_ONE, GL_ONE_MINUS_SRC_ALPHA)`, i.e. premultiplied alpha.
- The default shader just multiplies texture by colour and discards pixels with alpha exactly 0.
- A draw with vertex alpha exactly 0 is skipped entirely.
- The game composites the UI layer onto the world with that same additive mode (`Core.EndFrameUI`), so what you add in `OnPreUIDraw` is **added onto the world**.

```lua
local R = getRenderer()
R:setDoAdditive(true)
R:render(tex, x1,y1,x2,y2,x3,y3,x4,y4, u1,v1,u2,v2,u3,v3,u4,v4, r,g,b, 0.01) -- 20-float overload: rotated quad + atlas frame
R:setDoAdditive(false)
```
- **Vertex alpha.**
  - At about 0.01 the draw is pure additive. Below 0.004 it rounds to 0 and nothing is drawn.
  - Higher alpha makes the flame body also darken what is behind it.
- **Smoke in the same mode.** With premultiplied textures, smoke uses colour `(o,o,o,o)`, so one blend mode handles both fire and smoke.
- **Texture coordinates.** UVs are raw GPU coordinates: map them with `getXStart/XEnd/YStart/YEnd` and use power-of-two atlases. Corner order is probably top-left, top-right, bottom-right, bottom-left (I).
- **Caveat (V).** `setDoAdditive(false)` restores the plain transparent style, not the UI-FBO style the game uses by default (`getCore():getOptionUIFBO()` is on out of the box). Translucent UI panels drawn later in the same frame may look slightly more see-through (I, minor).
- **Don't use `R:glBlendFunc` (I).** The game's style change overrides it when the UI renders offscreen, which is the default.
- **Frame rate (I).** With UI offscreen on, `OnPreUIDraw` content refreshes at the "UI FPS" option (default 60).

## 4. Burning in the world

- **`SetOnFire()` (V).** Attaches a `Fire_01` animation to the body, adds a radius-8 light, plays `BurningFlesh`.
- **Burning zombies start grass fires (V).** A burning character can light the ground under it if the sandbox "Fire Spread" option is on. Call `zombie:setFireSpreadProbability(0)` right after `SetOnFire` to prevent wildfires.
- **`StartFire` fires are hard to contain (V).**
  - **Spread:** a fire can spread at a random time in the first half of its life, possibly almost immediately. You cannot disable this per fire, only with the sandbox option. `setLifeStage` is ignored on these fires.
  - **Damage:** each stage change calls `sq:Burn()`, which burns the floor, walls and objects.
  - **Rain** stops spreading but never puts out a burning fire (I).
  - **Ignition:** needs energy 30 outdoors, 40 indoors, 15 less on vegetation. The server NoFire option and safehouses block it.
- **Safe short ground fire: a "permanent" fire, the way vanilla campfires do it (V).** It never spreads and never burns the floor. It still ignites corpses and anyone standing on the square, has the vanilla light and plays the fire sound.
  ```lua
  local f = IsoFire.new(getCell(), sq)  -- perm = true
  f:setLifeStage(2)                     -- perm only: 0 Fire_01, 1 Fire_02+Smoke_02, 2 Fire_03+Smoke_03, 4 smoke only
  f:setLightRadius(6); sq:AddTileObject(f)
  -- decay with setLifeStage(1), then 0, then 4; then:
  sq:transmitRemoveItemFromSquare(f); sq:getProperties():unset(IsoFlagType.burning)
  ```
  - **Risk:** these never die by themselves, so a save while one burns would leave a fire forever.
  - **Mitigation:** remove them in `Events.OnSave`, and tag them so any that got saved are cleaned up on load.
- **Scorch marks.**
  - The only vanilla scorch is `sq:Burn()`. It also burns walls and objects, so offer it only as an opt-in, on outdoor squares with nothing but floor.
  - `IsoMarkers:addIsoMarker("media/textures/...png", sq, r,g,b,a)` draws a correct ground decal. But it only shows when the marker's floor level equals the player's (V), so it is invisible while riding. Draw the scorch in the overlay instead.

## 5. Sounds (V, names from media/scripts)

Play with `getWorld():getFreeEmitter(x,y,z):playSound(name)`.
- `BlowTorch`: hissing jet (welding loop, must be stopped).
- `CampfireLight`: ignition whoosh.
- `FlameTrapExplode` or `MolotovCocktailExplode`: impact burst.
- `BurningFlesh`: plays automatically with `SetOnFire`.
- `Fire` and `CampfireRunning`: loops.
- `BurnedObjectExploded`.

## 6. Proposed effect

**Physics.**
- Simulate in world metres. Project with 3 `isoToScreen` calls per frame, then do the per-particle maths in Lua.
- Use a Lua random-number table instead of hundreds of `ZombRandFloat` calls.
- Launch speed `v0 = dist·k/(1−e^(−k·0.42))` with drag k = 1.3. The flame front then lands in about 0.42 s at any altitude. The breath lasts 1.2 s.

| Layer (draw order) | Blend | Rate | Life | Size and motion |
|---|---|---|---|---|
| Scorch decal | premultiplied | 1 at impact | 20 s fade | 3–5 m ellipse, alpha 0.45 |
| Ground glow | additive | 1 | breath + 2 s | 8 m ellipse, (0.9, 0.38, 0.08) |
| Smoke | premultiplied | 14/s at impact + 30% of dying flames | 1.6–2.6 s | 0.8→3 m, rises 0.7–1.1 m/s, drifts with wind, opacity 0.42→0 |
| Stream glow | additive | 6 along the axis | every frame | 1→3.2 m, intensity 0.28, flickers |
| Vanilla ground flames `Fire_02/03_n` | normal | 10/s within 1.6 m | 0.6–1.0 s | 1 tile ±20%, animated at 30 fps |
| Flames (`DBL_FlameAtlas`) | additive (alpha 0.10 night, 0.30 day) | 110/s, about 80 alive | 0.6–0.9 s | see "Flame particles" below |
| Core streaks (`DBL_Streak`) | additive | 60/s | 0.16–0.26 s | 0.5 m wide, length = speed × 0.07 s |
| Embers | additive | 40/s | 0.6–1.3 s | 2 px streaks, 12° cone, gravity −4 after 0.25 s, one bounce, blink |
| Mouth flash, impact ring | additive | 1 each | breath / 0.35 s | 1.3 m / ring 0.6→3.2 m |

**Flame particles.**
- **Size:** 0.45→3 m. Young, fast flames are stretched along their velocity by 1+1.6(1−k)².
- **Motion:** 7° cone, turbulence 7 m/s², buoyancy 0.8, rising to 2.5 once on the ground.
- **Ground hit:** a splash. Speed ×0.45, plus 2.5 m/s outward and 1.5 m/s upward.
- **Look:** rotated along the velocity ±40°. Frame = k·56 plus a random 0–7.

**Brightness.** Additive gain 1.0 at night, about 0.6 in daylight; tie it to the existing `weather()`. Without that, additive washes out by day.

**Budget.** About 250–320 quads per frame, one `setDoAdditive` block, sorted by texture.

**Lights** (recipe from §1, at most 6 alive):
- Every 0.1 s at the impact: radius 10–12, (1, 0.42, 0.1) × flicker, life 5.
- Every 0.2 s at the ground point under mid-stream: radius 6.
- Then a 2 s fade at the impact.

**Ground fire (option).** 1–3 permanent fires near the impact for 4–8 s.

**Textures.** `gen_fire.py` (pure Python stdlib, about 4 s) generates them, all premultiplied RGBA, alpha at least 1/255 wherever there is colour:
- `DBL_FlameAtlas`: 1024², 8×8 = 64 frames of 128². The flame goes from a hot teardrop to licking tongues to wisps, and the frames play smoothly. Vanilla `FireFlame.png` is an alternative.
- `DBL_SmokeAtlas`: 512², 16 billows lit from the top.
- `DBL_Glow`: 128² radial.
- `DBL_Streak`: 256×64 tapered.
- `DBL_Scorch`: 256×128 ground blotch.
- `DBL_Ring`: 256×128.

**Future true-3D dragon.** The PZ camera is fixed, so camera-facing sprites placed in the world are the same quads with depth added. Emit from the jaw, and reuse the same lights and permanent fires. The dragon model should hide the smoke and glow behind it.

## Files
In a temporary working folder of the research agent (not kept; `fire_preview.png` and `textures_sheet.png` were copied to `images/`):
- `fire_preview.png`: top is the current v0.1 at night, middle the proposed effect at night, bottom the proposed effect by day.
- `textures_sheet.png`: the generated textures.
- `vanilla_fire_frames.png`: the vanilla fire and smoke frames.
- `tex/`: the six generated textures.
- `gen_fire.py`, `sim_preview.py`, `pngio.py`: texture generator, preview renderer, PNG reader/writer.
- `listm.py`, `fulldis.py`, `consts.py`, `cpstr.py`, `scanjar.py`: the bytecode tools I used.
