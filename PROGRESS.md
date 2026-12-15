# Sanctum of Ash · engineering log

## Preflight · 15 December 2026

- Viewed both 1344 × 756 source images before authoring code. The sheet defines a narrow, hooded, steel-clad hero with a low lantern, triangular mantle, ragged back panels and broad blade. The Verger's bare ribs, exposed hands and hooked halberd contrast with the Zealot's wide gilt pauldrons. Squared, ribbed piers flare into vaults above octagonal tripods. The play image establishes the high three-quarter camera, deep red runner, staggered slate, cold light from the left, warm pools, barred gate, layered slash and thin rune lines.
- Created an empty `references/.gdignore`. Also excluded evidence captures from the asset database.
- The workspace initially contained only the two reference JPEGs. No Git repository. Blender 5.3.1 is installed through Steam. Hardware reports an NVIDIA RTX 4050 Laptop GPU. No Godot binary found on PATH or in standard installs. Obtained a temporary official portable Windows 4.3 build, verified its SHA-512 against the release manifest and ran `--version` (4.3.stable.official.77dcf97d8). This enables the full engine test track.
- Use Blender's background Python with factory settings for exports. No source art or development tools are runtime dependencies.

## Gate status

1. Passed · Nave combat slice and visual baseline
2. Passed · enemy roster, rooms, rewards and vows
3. Passed · sanctuary, persistence and Malakor
4. Passed · lighting, presentation and audio
5. In progress · regression, visual evidence and documentation

The checks for each gate are a clean headless game load, the growing logic suite and targeted engine observations. Final visual verification uses a real window and viewport PNGs.

## Milestone 1 · passed

- Blender exported seven authored, vertex-painted GLBs. Penitent 1,328 tris, Verger 1,253, Vigil 336, halberd 336, pillar 1,256, tripod 802 and double gate 1,492. The initial 1,556-triangle gate was reduced by simplifying the rivet pattern.
- Added modular masonry, broken slate, torn runner, mosaic lancets, animated firelight, rune seal, raised occluder cutaway, damped 40.5° camera, input buffering, articulated locomotion, piercing lance, 3-hit cleave, dash ghosts and dash strike, cone commitment and recovery, flash, stun, hitstop, shake, sparks and hit labels.
- Resolved a Blender exporter logging incompatibility, an inherited method name collision, a generated mesh release problem on the 4.3 dummy renderer, and the difference between logical mouse coordinates and the headless display transform. Moved portable editor metadata beside the temporary engine to isolate it from the user's normal preferences.
- Final Godot 4.3 headless editor import and game boot with --quit both clean. 15/15 logic checks passed. Vulkan windowed smoke passed 8/8 including seven captures. Inspected the Nave, windup, slash, finisher, dash and cast. Retuned exposure, highlights, warm shadows, mantle hem, lamp and occlusion after reviewing the stills. Stained-glass floor light, embers and final presentation remain assigned to gate 4.


## Milestone 2 · passed

- Added the Zealot (1,395 tris), Acolyte (1,151), Wraith (1,036) and Gargoyle (814) to the reproducible Blender kit. Committed melee poses, charge tracks, slow orbs and ash teleports use distinct range and recovery rules.
- The seeded room bag visits each of five layouts before a repeat. Added 2–3 waves, brittle ceramics, body-blocking tombs, an arcade and basin, suspended bronze bells, a bone-lined pit, spike and fire traps, reward plinths, articulated gate leaves and glowing 3D reward icons.
- 18 Resource definitions, rarity-specific effects, 3 patron pairs, mechanical triggers, independent timers and a three-card selection screen. Added local Cinzel and Alegreya font files with their licenses. Ensured that Funeral Pyre and Broken Choir each have a way to trigger on their own.
- Reviewed all five rooms, gate labels, Vow panel and charged attacks in engine. Addressed the second gate being hidden by widening the cleared-room view, capping cropped columns and showing both reward names. Replaced a 4.3-incompatible text drawing signature.
- Godot headless import and --quit clean. 86/86 logic checks, 14/14 visual-driver checks with 13 PNGs. Fast route tests use direct damage to dispatch waves and real interaction inputs to claim and advance. Attack, recovery and hit logic are tested separately. No save from a player is used.


## Milestone 3 · passed

- Built the remaining 4 GLBs. Each dagger 356 triangles, Thurible Scythe 670 including the pendulum, training effigy 718, Archdeacon 1,423. Added 4-hit alternating dagger slashes, a wider 3-hit scythe kit and live swapping.
- Added the Sanctuary and its five permanent Mirror gifts, damage-testing effigy, shrine and rack prompts, JSON profiles, run metrics and end summaries. Test profiles live only under test_shots. A failed assertion exposed a stale health value on the current hub actor after a purchase. Corrected it and retested.
- High Altar features Malakor's staff cleave, three staggered eruptions, traveling bell, protected transition, crimson glass, one-time pair of Acolytes and exposed post-slam window. The sixth exit applies its chosen reward at the altar threshold so the final choice matters before the duel.
- Final import, boot and headless logic gate clean, 121/121 checks passed. Verified the Death → Sanctuary → Mirror → Rack → Run → boss → Victory → Sanctuary loop, save round trip and Last Vow. Tests accelerate kills to isolate transitions. Also ran the 22-capture windowed sequence and inspected the hub, both shop screens, the boss, crimson transition, deaths and victories. Fixed occlusion and two misencoded UI separators.


## Milestone 4 · passed

- Completed the live title camera, controls and pause flows, mouse and keyboard sliders, optional dither and vignette, HUD, Vow ledger, three stained-glass cards and summary panels. The largest supported ledger shows seven Vows and three duos without overlap. Added per-frame glass illumination, embers, a sunken arcade, open-door camera framing and combatant highlights.
- Re-exported all 15 articulated models in Blender 5.3.1. Triangle counts range from 336 to 1,492. Checked front and rear silhouette, weapon and lantern alignment, Zealot, skeletal robes, additional enemies, effigy and boss in an orthographic Godot model gallery. Compared lit captures with both supplied reference images. The references are design targets. All playable scenes use the new models and generated art.
- Added 24 cached 16-bit sounds including a seamless drone, four bells, separated buses, small pitch differences and capped simultaneous voices. Waveforms passed headroom, DC bias, energy and loop seam checks. In-engine audio cues and playback were exercised through Godot's dummy audio device.
- Fixed a degenerate zero-charge HUD polygon, crowding between damage numbers and health bars, disappearing slash edges behind armour, overlapping Sanctuary labels and geometry extending past parapets. Normalized text metrics for dummy and windowed renderers. Allowed the audio mixer to release voices on its wall clock before exit. A verbose Vulkan diagnostic also reported missing third-party overlay registrations for OBS and Epic on this computer. The game uses neither and no system registrations were changed.
- Godot 4.3 final headless import, boot and suite clean, 141/141. Windowed Forward+ smoke clean, 31/31 checks with 26 PNGs. Layout and model review runs generated 12 and 3 additional diagnostic captures respectively. 


## Milestone 5 · hardening in progress · 16 December local time

- Changed the smoke route to walk between Sanctuary stations, enter through the opening gate, move in combat, execute all three hits, dash, cast and inspect a selected Vow in the ledger. The main 27-shot route passed 44 checks. It still accelerates later fights for repeatable poses.
- Added an independent input-only combat driver. It observes the room, steers with simulated keys, aims via the projected cursor, and issues normal combat inputs. It starts from Play and a zero-upgrade profile and uses the rack, the reward drops and the gates. The first runs cleared with Vigil, daggers and scythe. Repeated with 200–250 ms input intervals to expose damage, healing and dodging under slower reactions.
- Added a Windows release preset. Obtained only the official x86-64 release entries and ZIP directory over HTTPS. Verified the extracted entries by size, CRC and architecture. Used Godot’s bundled licensing data and the included font notices for distribution. A separate release probe confirmed the EXE, PCK, 15 models, 18 Vows and fonts, then walked from Play to Chamber 1 and saved three rendered viewport captures.
- Fixed Firebrand and Mortal Tithe counters resetting at each gate, independent damage tick timing, the last fractional freeze tick and backup parsing. Added malformed profile, interrupted write, backup restore, stack refresh, duration, immunity, focus-loss pause and cross-room regression coverage. Headless iteration passed 158 checks.

- Split room baking from scene installation. NaveLoader prepares a single deterministic mesh recipe while the current room is playable. Godot node creation and graphics uploads stay on the main thread. The pre-animation regression run passed 158/158 after this change.

### Focused animation review

- Retained attack times, damage, enemy AI, warning times, i-frames and collision. The new two-link limb solver rotates shoulders and elbows to put the wrist at a target and keeps the weapon on the hand pivot. Idle breathing, running, a low dive, mantle and lamp inertia, a left-arm cast and short damage recoil operate on the visual hierarchy.
- The Knight winds up to 16%, snaps across the 18.5% gameplay marker and settles after 36%. The greatsword reverses across the body and ends in a planted diagonal slam. Daggers alternate under a lower stance. The scythe braces with the opposite hand and the thurible trails its moving hook. Heavy sword and knife blows have a steeper leading trail over the low sweep.
- Reworked the Verger, Zealot, Acolyte, Wraith, Gargoyle and Malakor to anticipate and recover using their own state clocks. The boss remembers the last performed verse during recovery. The crozier braces on the floor during the exposed slump. 
- Enlarged pose sheets exposed floor clipping and an off-hand gap. Added wrist clearance, constrained the scythe grip by the support arm's reach, improved momentum on abrupt turns and moved the Gargoyle's foreclaws and rear feet onto articulated targets. The original 158 tests remained green. The independent rig checks now sample 201 points per combo and dash attack for 2,613 poses across the three kits. They verify grip, floor clearance, animation timing, planted stance, recoil, cloth motion, monster tells and the boss's punish window.
