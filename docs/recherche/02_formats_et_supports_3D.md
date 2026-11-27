# Dragon Bloodline: 3D model formats and non-animal carriers (PZ 42.22.2)


**Bottom line:** yes, real 3D dragon models can be imported, as **.fbx or .glb**. The best first carrier is the vanilla Lua global **`Render3DItem`**, called from the **`RenderOpaqueObjectsInWorld`** event. A vehicle carrier gives bone animation and a properly seated rider, but costs far more work.

"@N" is a bytecode offset. **V** = verified in the code, **I** = inferred (needs an in-game test).

## 1. Model formats a mod can ship

| Format | Status | Evidence |
|---|---|---|
| **.fbx** | **V** supported | `FileTask_AbstractLoadModel.checkExtensionType` (.fbx → Fbx), `FileTask_LoadMesh.loadFBX` → `Jassimp.importFile` |
| **.glb** (binary glTF 2) | **V** supported | `.glb` → glTF → `loadGLTF`. The game ships 59 .glb files (`models_X/IsoObject/door_*.glb`, with a `DoorBone` and Open/Close clips, see `SpriteModel` strings) |
| **.x** | **V** supported (legacy, 4013 files) | `loadX` |
| **.txt** (PZ text format) | **V** | `loadTxt` → `ModelLoader.loadTxt`, from media/models |
| .gltf + .bin | **I**, works only by accident | A name with an unknown extension is treated as X (`loadX`). Assimp would still parse it, but `postProcess` is ignored. Use .glb instead |
| .obj, .dae, .blend, .3ds | **V** not supported | `libjassimp.dylib` only contains the importers XFileImporter, FBXImporter, glTFImporter and glTF2Importer |

**How a model script finds the file (V).**
- `mesh = Folder/Name` with no extension tries, in order: media/models_X/Folder/Name.fbx, then .glb, then .x, then media/models/Name.txt.
- Paths go through `ZomboidFileSystem.getString`, so the mod's own media folder works.
- Vanilla writes the .glb extension explicitly (`IsoObject/door_w_se.glb`). A .glb named without extension only gets a harmless debug warning from `ModelScript.checkMesh`.

**Import settings (V).**
- Post-process steps: MAKE_LEFT_HANDED, LIMIT_BONE_WEIGHTS (4 per vertex), TRIANGULATE, OPTIMIZE_MESHES, JOIN_IDENTICAL_VERTICES, FIND_INSTANCES. They can be adjusted with `postProcess = -FLAG;+FLAG` (FBX and glTF only).
- FBX: animation bones are scaled ×0.01 and rotated −90° about X (`loadFBX`@161-230). Vanilla FBX meshes use `scale = 0.01`.
- glTF: scale 1 and no rotation (`loadGLTF`@185-194), so a .glb is presumably in metres ≈ tiles (I).

**One model = one mesh, one texture (V).**
- `ProcessedAiScene.findMesh` takes `file|meshName`. With no name it takes the first mesh with bones, or else the first mesh.
- Assimp splits meshes by material, so the dragon needs **one material and one texture atlas** per model.
- Textures embedded in glb/fbx are ignored. The texture comes from `texture = X`, which loads media/textures/X.png.

**Skeletons and animations (V).**
- `static = true` ignores the bones. `static = false` builds an `ImportedSkeleton`.
- The skeleton root is `Dummy01` or `VehicleSkeleton`; if neither exists it falls back to the scene root, so any rig works.
- Maximum **60 bones**: `uniform mat4 MatrixPalette[60]` in vehicle.vert and basicEffect.vert.
- Clips embedded in the file become `SkinningData.animationClips`. The clip name is the text after the `|` (`ImportedSkeleton.processAnimation`@616-680), so Blender's "Armature|Flap" becomes "Flap".
- Other model keys: `scale`, `shader`, `invertX`, `cullFace`, `boneWeight`, `animationsMesh`, `undoCoreScale`, and `attachment { bone, offset, rotate, scale }`.

**Practical point:** the Mac has no Blender, but Python's stdlib can write a static .glb (JSON plus binary buffers) straight from make_dragon.py. A skinned .glb with animations is also possible, just more work.

## 2. Rendering pipeline (applies to every option)

The draw order is fixed in `FBORenderCell.performRenderTiles`:
1. Map tiles, from cached per-chunk textures.
2. The Lua event **`RenderOpaqueObjectsInWorld`** (`renderOpaqueObjectsEvent`@374).
3. Vehicles and characters, drawn directly as 3D every frame (`renderMovingObjects`@387).
4. Translucent objects such as trees.
5. **Fog** (`renderFog`@912).

So anything drawn in the world pass gets fog. The current `OnPreUIDraw` sprites are drawn after the fog, which is why the dragon stayed sharp in thick fog.

- **Vehicles (V):** no offscreen texture. `renderToTexture` stays false unless the debug global `toggleVehicleRenderToTexture()` is used. Depth uses the real height (`ModelSlotRenderData.init`@195). Light comes from the square under the vehicle (`initModel`@619), so it darkens at night.
- **Item models (V):** depth test on and depth writes on (`ItemModelRenderer.DoRender`). Depth uses the float x,y,z (`init`@528-620); light comes from the square passed in. No size limit, except an optional cached sprite capped at 512 px (see option 1).
- **Dropped world items and sprite models (V):** drawn into the cached chunk texture (`FBORenderCell.renderWorldInventoryObject` → `FBORenderItems.render`).

## 3. Carrier options (ranked)

| # | Carrier | Wild dragon at altitude | Mounted dragon (rider) | Animation | Render quality | Main risks |
|---|---|---|---|---|---|---|
| 1 | **`Render3DItem` in `Events.RenderOpaqueObjectsInWorld`** | **Yes**: any x,y,z every frame; no world object, nothing saved | Yes: draw at the player and keep the rider in the air as today. The dragon writes depth, so dragon and rider hide each other correctly | Flipbook of static meshes: swap the item, or `item:setWorldStaticModel`, each frame. No bones (`renderModel` returns early on non-static models) | Real 3D, depth, night light, fog | Yaw only for direct 3D (details below). Needs the user option **"3D ground items"**, otherwise a 2D icon is drawn. No shadow (keep the 2D one). Possible clipping of a very large model (I) |
| 2 | **Vehicle (`BaseVehicle`)**: dragon model plus a skinned part | Yes: teleport every tick with physics off | **Best**: the rider sits as a **passenger**; the engine draws them at the seat with the dragon's full rotation, and the camera height follows | **Real bones**: `vehicle:playPartAnim(part, "Fly")` plays clips embedded in the file, with `loop`, `rate`, `reverse`, `animate` | Real 3D, depth, night light, fog, a large ground shadow via `shadowExtents` | Heavy plumbing: Bullet physics switching back on, an invisible footprint on the ground, saved in the vehicle database, chunk unloading, vehicle menus/HUD, zombies, multiplayer (details below) |
| 3 | Model attached to the rider (new `ModelAttachment` plus `AttachedItems`) | No (needs a character) | Yes; offset, rotate and scale are re-read every frame | Static only; flipbook by attaching N frames and switching their scale between 0 and 1 (I) | Same as the character | Hacky; adds the attachment to FemaleBody/MaleBody at runtime; follows the sitting pose; character imposters and outlines (I) |
| 4 | `IsoWorldInventoryObject` (dropped item) | No | No | Static | Cached chunk texture | Tied to one square and one level. `setOffset` → `sync` + `invalidateRenderChunkLevel`, i.e. the whole chunk re-renders on every move |
| 5 | spriteModels / IsoObject | No | No | Door-style clips only | Cached chunk texture | Tied to a tile |
| 6 | UI3DScene / ISUI3DModel | UI only | UI only | — | No depth, fog or light | `UI3DScene` is a `UIElement` drawn in the UI pass, so it has today's problems |

### Option 1 details (V unless marked)
- `Render3DItem(item, sq, x, y, z, rot)` (a global in `LuaManager$GlobalObject`) calls `WorldItemModelDrawer.renderMain(item, sq, sq, x, y, z, 0, rot, true)`.
- x, y, z are **absolute** world coordinates; the Umbrella parameter names "xoffset/yoffset/zoffset" are misleading. Vanilla Fishing/Bobber.lua:34-37 calls it from this event every frame.
- `sq` must not be nil. Pass the ground square: it sets the lighting, and depth still uses the float z.
- `rot >= 0`: yaw only, always drawn directly in 3D.
- `rot < 0`: uses `item:setWorldXRotation/Y/Z`, so pitch, roll and yaw. But it may then be drawn as a cached sprite unless that sprite would exceed 512 px (`WorldItemAtlas$RenderJob.render`@88-113). For an 8 m dragon at normal zoom it probably does, so it would still be drawn in 3D (I).
- Scale = model script `scale` × `item:setWorldScale()`.
- The event fires every frame for each player.

### Option 2 details (V unless marked)
- **Spawn:** `addVehicleDebug(script, dir, skin, sq)` or `addVehicle(script, x, y, z)`; vanilla uses both.
- **Move:**
  ```lua
  local t = BaseVehicle.allocTransform()
  v:getWorldTransform(t)
  t:getOrigin():set(ox, height, oz)   -- height ≈ level × 2.449
  v:setWorldTransform(t)              -- updates the render transform and calls Bullet.teleportVehicle
  ```
  The origin's x and z include an offset Lua cannot read; compute it as `v:getX() - t:getOrigin():x()`.
- **Rotate:** `v:setAngles(x, y, z)` in degrees; vanilla ISVehicleAngles.lua:128 uses it. Its early exit compares whole degrees, but a fractional z value always goes through.
- **Height:** `BaseVehicle.update`@1475-1579 resets the logical z to 0 (or to a floor level) but keeps the rendered height. Culling uses the ground square, which is always drawn, and the shadow polygon, so a large `shadowExtents` keeps the dragon from popping out at the screen edge.
- **Physics:** call `setPhysicsActive(false)` every tick. `CarController.checkShouldBeActive` switches it back on when the vehicle isn't at rest, gets hit, or a player-driven vehicle is nearby. That is why the rider should be a passenger, not the driver. Crash damage uses the physics velocity, which stays 0.
- **Rider:** `ModelSlotRenderData.init`@878-1107 draws a seated character using the vehicle's height, seat offset and full rotation. The camera height comes from the vehicle (`IsoCamera$FrameState.calculateCameraZ`). The rider would use the car-seat pose unless a custom passenger animation is added (I).
- **Animation:** the main model can be skinned, but its animation player is not exposed to Lua. So put the animated dragon in a **part** (`model Default { file = … }` plus `anim Fly { anim = Flap, loop = true, rate = … }`), and show it with `part:setModelVisible("Default", true)`. Switching clips pops, because `playPartAnim` swaps tracks without blending.
- **Risks (I):** the ground footprint blocks or attracts zombies and pathfinding (use tiny `extents` and `physicsChassisShape`); vehicles are saved to the vehicle database, so remove the dragon on save and recreate it; it unloads when it leaves the loaded chunks; a vehicle with no wheels or doors may behave oddly; in multiplayer the server owns vehicle positions.

### Option 3 detail (V)
Lua can add an attachment point to the body models, and the game re-reads its offset, rotate and scale every frame (`transformToParent` → `makeAttachmentTransform`):
```lua
local a = ModelAttachment.new("dbl_mount")
a:setBone("Bip01")
ScriptManager.instance:getModelScript("FemaleBody"):addAttachment(a)   -- same for MaleBody
```

## 4. Recommendation

1. **Start with option 1 (Render3DItem).** It needs the least engine plumbing, has no gameplay side effects, and gets fog, night light and correct depth against the rider and buildings.
   - First test: one static `Dragon_Glide.glb` (`static = true`, `texture = DragonBloodline/dragon`) as the `WorldStaticModel` of a hidden item, drawn at altitude with yaw. This checks scale, axes, clipping, fog and night.
   - Then add a 12–16 frame flipbook (wing cycle, landed, mounted) generated by make_dragon.py as .glb files.
   - Keep the 2D ground shadow, and keep the current sprites as a fallback when `getCore():isOption3DGroundItem()` is false.
2. **Move to option 2 (vehicle)** only if bone animation, pitch/roll, or having the engine seat the rider on the dragon is worth the plumbing. Every call it needs is verified; the open risks are physics switching back on, the ground footprint and saving.
3. Options 3 to 6 are not recommended.
4. **Quick win for the current 2D version:** drawing the sprites in `RenderOpaqueObjectsInWorld` instead of `OnPreUIDraw` puts them before the fog (V). Trees drawn afterwards could then cover the dragon wrongly, because 2D sprites probably don't write depth (I).
