# A 3D dragon built on the B42 animal system: research report (PZ 42.22.2)


## Verdict: feasible
The game side works, checked in the code:
- A mod can add a new animal type with its own skeleton, mesh and animations.
- Lua can steer it every tick and keep it in the air.
- It is drawn in true 3D in the world, with depth, lighting and fog.

The main cost and risk is building the rigged, animated mesh without Blender. A Python `.X` writer can do it.

Outside evidence: a Workshop mod, "Horse Mod [B42.20+/MP]" (ID 3661336777), already adds horses you can ride ([top-mods listing](https://top-mods.com/mods/project-zomboid/gameplay/16688-horse-mod-b42-20-mp.html)).

## 1. What the mod must provide
| File | Role |
|---|---|
| `media/lua/shared/.../DBL_AnimalDef.lua` | the `AnimalDefinitions.stages/breeds/genome/animals["dragon"]` entries |
| `media/scripts/.../dbl_models.txt` | `model DBL_Dragon {mesh = Skinned/DBL_Dragon, shader = animalEffect, static = false, animationsMesh = DBL_Dragon, attachment head {bone = Bip01_Head}}` and `animationsMesh DBL_Dragon {meshFile = Skinned/DBL_Dragon, animationDirectory = DBL_Dragon, animationPrefix = DBL_Dragon_}` |
| `media/models_X/Skinned/DBL_Dragon.x` | the skinned mesh |
| `media/anims_X/DBL_Dragon/DBL_Dragon_{Idle,Walk,Fly,Glide,Hover,Roar,Breath,Land}.x` | one animation per file |
| `media/textures/Body/DBL_DragonRed.png` | the breed's texture (the game reads skins from `media/textures/Body/<name>.png`, `ModelInstanceTextureCreator.init`) |
| `media/actiongroups/dragon/actionGroup.xml` (`<initial>idle</initial>`) + `idle/idle.xml` | one single state, no `to_*.xml` transitions |
| `media/AnimSets/dragon/idle/*.xml` | one animation node per pose |
| Translations | `IGUI_AnimalType_dragon`, `IGUI_Breed_red` |

**How the game reads it (all VERIFIED unless marked):**
- **Definitions:** read lazily from the Lua table `AnimalDefinitions.animals` (`AnimalDefinitions.loadAnimalDefinitions@27-57`).
- **Model:** the model script used is the `bodyModel` field (`AnimalVisual.getModelScript@184`). The `modelscript` key is never read.
- **A growth stage is required:** `AnimalData.initSize` calls `currentStage.getAgeToGrow`.
- **Suggested settings:** `hungerMultiplier`, `thirstMultiplier` and `healthLossMultiplier` = 0 (`CowDefinitions.lua:209`: "set it to 0 to ignore hunger"). Also `wild=false`, `alwaysFleeHumans=false`, `canBeAlerted=false`, `canBePicked=false`, `canBeAttached=false`, `idleSoundVolume=0`, `shadoww=0`.
- **Action group:** taken from the `animset` field (`IsoAnimal.initType@26-39`) and loaded with `getMediaFile("actiongroups/<name>")`. A one-state group keeps the animation in "idle" whatever the AI does (state-name mapping INFERRED from the folder names).
- **Mod animation nodes merge with vanilla:** `AnimationSet.Load` uses `resolveAllDirectories` and `AnimState.Parse` uses `resolveAllFiles`.
- **How a node is chosen:**
  - It must pass all its `m_Conditions` on the character's variables (BOOL, STRING, GTR…).
  - Among passing nodes, the highest `m_ConditionPriority` wins, then the node with the most conditions (`AnimNode.compareSelectionConditions`, `AnimState.getAnimNodes@142-227`).
  - Lua picks the pose with `animal:setVariable("DBL_Pose","fly")`, and `m_BlendTime` cross-fades.
  - `m_SpeedScale` accepts a variable name (the cow uses `animalSpeed`, `AnimSets/cow/walk/defaultWalk.xml:6`), so a `DBL_Flap` variable can set the wing-beat speed (INFERRED for a custom variable).
  - Bake the tail sway into every clip.
- **The mod's own skeleton works:**
  - `ModelManager.loadModAnimations` goes through every `animationsMesh` script, mod ones included, and loads the mod's `anims_X/<dir>` from both its `common` and version folders.
  - It runs from `Core.ResetLua`, after `initAnimationMeshes`.
  - Animations bind to the mod's own mesh, so there is no need to reuse the cow skeleton.
- **File format:** all vanilla animal meshes and animations are text `.X` files. The loader also accepts `.fbx` and `.glb`, but vanilla only uses `.glb` for static doors. Stick with `.X`.
- **Bone names the game expects:** `Bip01` is the root used for movement and counter-rotation, `Bip01_Head` is the head-turn bone (`IsoAnimal.onAnimPlayerCreated`). Keep `Bip01` still in every animation and put the body bob on the pelvis.
- **Limits:** at most 60 bones and 4 weights per vertex (`animalEffect.vert:16`).

## 2. Spawning and steering it from Lua
**Spawn:**
```lua
local a = IsoAnimal.new(getCell(), xi, yi, zi, "dragon", "red")  -- as in ISDebugAvatarUI.lua:287
a:addToWorld()                                                  -- as in DebugContextMenu.lua:1460
a:setIsInvincible(true); a:setCollidable(false)
a:getData():setSizeForced(1.0)  -- sets the size directly; otherwise genes and the random "dwarf" defect change it
a:setStateMachineLocked(true)   -- the AI refuses state changes while locked (StateMachine.changeState@0-23)
```

**Every OnTick:**
- Call `setX/Y/Z`, `setLastX/Y/Z`, `setFallTime(0)`, `setLastFallSpeed(0)` and `setbFalling(false)`.
- Call `a:setTargetAndCurrentDirection(hx, hy)`. It turns the model instantly (VERIFIED); `setDirectionAngle` only sets the forward direction and the model turns gradually.
- Call `a:getBehavior():setBlockMovement(true)`. Wandering checks this flag, and it resets itself after a while, so set it every tick.

**Hovering:** the same trick as for the rider works (VERIFIED in code).
- `IsoAnimal` is a subclass of `IsoPlayer`.
- In the air, the game takes the first existing square below as its current square.
- It does not snap the height to that square while the character is falling (`IsoGameCharacter.shouldSnapZToCurrentSquare`).

**Removing it:** `a:delete()` takes it out of the world, the square and the update lists (VERIFIED).

**Saving:**
- Animals are saved with the world. When a chunk unloads, `AnimalPopulationManager.removeChunkFromWorld` stores them as virtual animals (VERIFIED).
- `IsoAnimal.load@162-179` looks up the animal type with no null check. If the user removes the mod while a dragon is saved, loading will likely crash (code VERIFIED, impact INFERRED).
- **Approach:** treat the 3D animal as a throwaway puppet of the existing Lua dragon table.
  - Delete it in `Events.OnSave` (fired by `GameWindow.save`) and recreate it in `OnPostSave`.
  - At load, delete any leftover "dragon" animals found with `getCell():getAnimals()`.
  - Only keep the puppet within about 30 tiles of the player.

## 3. Rendering
- **Drawn directly in the world, no fixed-size picture:**
  - For characters, `ModelCameraRenderData.init@158` sets `useWorldIso=true`.
  - `CharacterModelCamera.Begin` then uses the world projection (`Core.DoPushIsoStuff`), which covers the whole screen.
  - There is no per-character offscreen texture, so an 8 m wingspan will not be cut off (VERIFIED).
- **Fog:** the draw order in `FBORenderCell.performRenderTiles` is tiles, then players (@241), then moving objects such as animals (@387), then translucent objects (@818), then fog (@912). The dragon is fogged like everything else (VERIFIED).
- **Night:** the dragon uses its square's light, and the animal shader applies ambient plus 5 lights, so it darkens at night (VERIFIED).
- **Behind buildings:** the shader writes depth, so buildings should hide it. INFERRED; test this on a model this large.
- **Size:**
  - World size = mesh size × 1.5 × the animal's size × the model script `scale` (VERIFIED).
  - One floor is 2.449 units (VERIFIED).
  - The human body is 0.98 mesh units tall, so 1 mesh unit ≈ 1.84 m and an 8 m wingspan ≈ 4.35 mesh units (INFERRED).
  - No size cap other than `minSize`/`maxSize` (INFERRED).
- **Problem, edge of screen:** the game decides "on screen" from the object's square, and for a hovering animal that is the ground square (`IsoObject.isOnScreen`, VERIFIED). A high wild dragon will vanish once the ground under it leaves the bottom of the screen. The ridden dragon stays at screen centre, so it is fine.
- **Problem, shadow:** the vanilla animal shadow is drawn at the animal's own height, so it would float in the air (VERIFIED). Set `shadoww=0` and keep the mod's ground shadow.

## 4. The rider
- **No vanilla riding:** no horse, ride or mount code in the 5125 game classes (VERIFIED). Keep the current approach: player pinned and seated.
- **Best vanilla pose: `Bob_IdleDriving`** (`AnimSets/player-vehicle/idle/default.xml:4`), seated with the arms forward like holding reins.
  - Its root offset is 0,0,0, so the player's position becomes the saddle point.
  - For comparison, `Bob_SatChair` lifts the body 0.315 units and `Bob_SitGround_Idle` is cross-legged.
  - Keyframes VERIFIED; how it looks is INFERRED.
- **Better pose:** a custom `Bob_DBL_Ride.x` with the legs spread, made in Python by editing that text file. The game loads any mod `anims_X` subfolder onto the human body (`ModelManager.loadHumanAnimations`, VERIFIED). The TrueActionsDancing mod in the user's Workshop folder adds its own player animations the same way (its own `anims_X` folders plus animation nodes in `AnimSets/player/emote`).
- **Triggering it with no furniture or vehicle:**
  - Keep `reportEvent("EventSitOnGround")`, already proven in game.
  - Add two mod nodes: `media/AnimSets/player/sitonground/DBL_RideIn.xml` (not looped) and `media/AnimSets/player/sitonground-sitting/DBL_Ride.xml` (looped).
  - Give both `m_ConditionPriority` 10 and the condition `DBL_Riding` = true.
  - Call `player:setVariable("DBL_Riding", true)` before the event and clear it on dismount.
- **It holds while the player is moved each tick:** the seated state only ends on `forceGetUp` or real walking, and `setIgnoreMovement` already blocks walking.
- **Facing:** call `setTargetAndCurrentDirection` on the rider in the same tick as the dragon.
- **Saddle position:** compute it in Lua: height `z + h/2.449`, plus the rotated horizontal offset. The game's `getAttachmentWorldPos` gets the height wrong when z is not a whole number or the offset is large (`@193-221`).
- **No more sprite holes:** both models are depth-tested, so the cut-outs in the "mounted" sprites are no longer needed.

## 5. Building the mesh: effort and risk
**What a vanilla `.X` file contains** (looked at `Chicken_Hen.x` and `Chk_Walk.x`):
- a bone hierarchy (`Dummy01` → `Bip01` → …), each with a 4×4 matrix;
- the mesh with normals, a material and texture file name, and texture coordinates;
- a skin header (max weights per vertex, per face, number of bones);
- per-bone skin weights: bone name, vertex indices, weights, bind-pose offset matrix;
- 4800 animation ticks per second;
- one named animation: per bone, keys for scale, rotation (w,x,y,z) and position.

Each animation file repeats the mesh and skeleton.

**Plan:**
- Reuse `make_dragon.py`'s tubes along spine, neck and tail; position along the chain gives natural bone weights.
- About 45 bones: spine 4, neck 4, head and jaw, tail 8, wings 2×5, legs 4×3.
- A palette texture written with `write_png`, texture coordinates pointing at colour swatches.
- Animations as procedural sine waves.
- A Python checker that re-skins frames from our own `.X` and draws them with the existing rasterizer, to catch errors before the game.

**Estimate:**
- exporter and rig: 2–3 days;
- animations: 1–2 days;
- definitions, animation sets and Lua changes: 1–2 days;
- then 3–5 in-game test rounds.

Risk is medium: axis, handedness and bind-pose mistakes only show in game. The mesh is assumed to face +Z with +Y up (INFERRED from vanilla sizes).

## Main risks
1. A save crashes if the mod is removed while a dragon animal is saved. The OnSave delete above avoids it.
2. Wild dragons flying high vanish at the bottom of the screen. Option: keep sprites for distant wild flyovers.
3. Mistakes in the hand-written `.X` files: exploded mesh, wrong axes.
4. Leftover AI: the animal turning to face things, idle emotes, warnings from the locked AI.
5. Vanilla animal right-click menus and info panel showing on the dragon (pet, pick up).
6. Animations load only at game start (the Horse Mod notes the same). Restart the game after every animation change.
7. Depth glitches on such a large model (INFERRED).

## What the first in-game test should check (no new mesh needed)
Make a test animal `dbltest`: a copy of the cow with `bodyModel = "CowBody"`, `animset = "dragon"`, the one-state action group, and nodes that play `Cow_Walk` or `Cow_Run` depending on `DBL_Pose`. Spawn it with a debug key, `setSizeForced(3)`, lock it, and fly it in a circle at z 2–6. Log and check:
1. It shows in the air without snapping to the ground.
2. It darkens at night, is fogged, and is hidden behind buildings.
3. It does not drift or follow its own AI, and turns instantly.
4. Whether it pops in and out at screen edges.
5. Save, quit and reload, counting "dbltest" animals with `getCell():getAnimals()`.
6. What happens when its chunk unloads.
7. The rider node: `Bob_IdleDriving` while seated on it, pelvis on the saddle point.

Only after that, write the `.X` exporter, starting with a two-bone test mesh.

Source: [Horse Mod (B42.20+/MP) on top-mods](https://top-mods.com/mods/project-zomboid/gameplay/16688-horse-mod-b42-20-mp.html)
