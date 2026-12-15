# Sanctum of Ash

## Runtime boundaries

Godot 4.3 is the compatibility floor. The single authored entry scene owns the lifetime of the stage, actors, camera and interface. Every room is assembled from a deterministic recipe. Replacing the current room discards its collision, timers and effects together. An explicit mode controls which inputs reach gameplay. The physics clock advances combat in seconds and presentation has its own time source.

- **EventBus** carries typed events across gameplay, audio, feedback and interface boundaries.
- **GameManager** owns current interaction mode and impact freezes.
- **RunManager** owns transient chamber, reward, combat loadout and encounter state.
- **SaveManager** owns persistent player data and settings. Tests use a separate profile.
- **VFXManager** owns short-lived animated geometry, hit numbers and impact feedback.
- **AudioManager** owns synthesized sounds and playback voices.

## Art pipeline

`tools/build_assets.py` runs inside Blender with factory settings. The authored shape language combines tapered polygon rings, split bevels, flat-coloured triangles and custom silhouettes. Each file has local pivots for the parts that move. Assets use metres, Y up and +Z forward after glTF conversion. The standing origin sits at the sole, weapon origin in the grip. Blender scene coordinates are converted explicitly from the same design space. Colour is encoded per corner. Godot materials add weathering, rim and impact response. The game ships with the GLBs, so neither Blender nor Python is needed to play.

The environment uses batched procedural masonry and floor detail alongside the authored modular kit. Gameplay positions are projected onto the XZ plane. The front and near side stay open for the diagonal camera. Damage tests operate on the same geometric definitions that drive the warning marks.

## Verification

Import assets with the editor before testing a fresh checkout. Use the Godot executable for headless boot, `tests/run_tests.gd` for deterministic checks, and the windowed `tests/visual_smoke.gd` for input and render coverage. The `references/` and `test_shots/` directories are excluded from import.

## Combat step

`world/main.gd` runs a single ordered 60 Hz step gated by `GameManager.tick`. Inputs enter short buffers from unhandled events, including during hitstop. Knight motion and attacks resolve before enemies, then moving projectiles and visual lifetimes. `WarningMark` parameterizes shader geometry and CPU hit tests from one set of reach, forward and width values. The floor is the gameplay plane. CharacterBody3D performs sliding against static room solids while soft steering handles mutual separation. `AshCamera` transforms screen axes to world vectors and uses a critically damped analytical spring. A second light layer lifts moving armour in brazier shadows. Generated meshes retain their resources through node destruction for the Godot 4.3 dummy renderer.

`tests/game_harness.gd` maps projected targets back to physical viewport coordinates before dispatching InputEvents. This matters in headless mode, where the virtual display can have a much smaller resolution than the canvas.


## Encounters and rewards

`ChamberFlow` controls waves, end-of-room reward collection, the gate choice and deferred swaps. Its references point to the active room and field. A seeded RandomNumberGenerator separates the room order from ambient visual randomness. The fourth and fifth rooms are drawn without replacement. Layout IDs 0–4 cover normal rooms. IDs 5 and 6 are reserved for the High Altar and safe Nave.

`VowBook` duplicates immutable .tres definitions into a run. `VowCombat` handles input, strike, projectile, kill and retaliation triggers. Timed circles append a pulse to an ordered queue. Consequent deaths schedule another tick to avoid recursive multi-kill chains. Each foe owns a `Conditions` object for half-second damage, stack limits, chill and root. Combat, interface and visual effects share the same patron metadata.


## Profiles, altar and Sanctuary

`SaveManager` writes a sibling temporary JSON file before moving aside the previous profile. The normal path is `user://save_data.json`. A prior valid version can be read from .bak. Ranges are constrained on load. A profile holds Ash, upgrades, selected weapon, lifetime metrics and settings. A Continue starts in the safe Nave. Chamber progress and Vows are deliberately run-local. The two Godot test bootstraps call a QA-only profile selector before instantiating the entry scene.

The Sanctuary controller adds a distinct effigy, physical rack and glowing mirror to a safe hall. The high altar uses a Foe subclass with a separate cast cycle. Its threshold clamps the first phase to guarantee a single transition, even under a large critical hit. Boss-owned warnings and waves are cancelled on phase change or defeat.


## Presentation and sound

The title orbits the first hall in real time. A perspective camera at 40.5° pitch follows the player at a 31° yaw, with a spring, cursor lead, edge bias and a wider view of open gates. Architecture close to the viewer cuts away above a fitted cap. The upper faces of the flagstones and runner sit below the warning shader. The undercroft extends the silhouette below the room. A second camera-independent material draws coloured glass reflections. Ember instances animate in a vertex shader. A canvas layer grades only the 3D view, underneath the interface.

The HUD draws from the active camera's canvas projections. The menu and hit-test regions share the same logical coordinates. Space for the hero, navigation prompts, labels, status bars and combat controls is reserved separately. The ledger accommodates the maximum seven Vows and three simultaneous links. Cinzel supplies the display lettering and Alegreya the body text and damage figures.

`AshOrgan` generates 24 distinct mono buffers at 22,050 Hz, PCM16. AudioManager routes the cached sound effects through a reverberant bus and the eight-second seamless drone through a second bus. There are 15 ordinary playback slots and two reserved for bells. The renderer-independent tests generate and examine the buffers. Windowed tests also play them using the dummy audio output. The playback shutdown waits for the asynchronous mixing thread before quitting.

