# Sanctum of Ash

A 3D fixed-angle Gothic action roguelike built with **Godot 4.3 (GDScript)** and **Blender 5.3** — featuring stylized late-PS1/early-PS2 low-poly models, 3 playable weapons, 18 Patron Vows + 3 Duo synergies, 5 modular cathedral chambers, a 2-phase boss encounter, procedural 16-bit PCM audio, and a Sanctuary meta-progression hub.

![Title Screen](docs/screenshots/title.png)

## Showcase

| Combat & Telegraphs | Saints' Vows (Boons) |
|---|---|
| ![Combat Slash](docs/screenshots/slash.png) | ![Saints' Vows](docs/screenshots/vows.png) |

| High Altar Boss (Archdeacon Malakor) | Blender Low-Poly Character Kit |
|---|---|
| ![Boss Fight](docs/screenshots/boss.png) | ![Characters](docs/screenshots/characters.png) |

## Features

- **3 Playable Weapons (Swappable in the Sanctuary):**
  - **Vigil Greatsword:** Wide 3-hit cleave with heavy diagonal slam finisher.
  - **Penitent Twin Daggers:** Rapid 4-hit alternating flurry with elevated crit chance.
  - **Thurible Scythe:** Long-reach sweeping arcs with a physics-driven hanging incense censer.
- **Saints' Vows (Blessing System):** 3 Gothic Patrons (*Saint Ignis*, *Saint Vespers*, *Saint Crimson*), 18 `Resource`-based Vows across Common/Rare/Epic rarities, and 3 Duo synergies that alter combat mechanics and slash/dash VFX.
- **7-Chamber Roguelike Loop:** 5 modular Gothic room templates (*Nave Hall*, *Cloister Courtyard*, *Reliquary Crypt*, *Belltower Bridge*, *Ossuary Pit*) with Hades-style 2-door reward choices leading to Chamber 7: **Archdeacon Malakor, The Ashen Choir** (2-phase boss fight).
- **Sanctuary Hub & Persistence:** Spend *Ash* at the **Reliquary Mirror** for permanent upgrades (Vitality, Extra Dash, Attack Power, Cast Cooldown, *Last Vow* death defiance), test combos on the **Training Effigy**, and persist progress to JSON with backup recovery.
- **100% Self-Contained Pipeline:**
  - 15 reproducible Blender `.glb` models (`tools/build_assets.py`, 336–1,492 tris each).
  - Two-link IK limb solver + spring-damped secondary motion (`entities/pose_spring.gd`).
  - 24 procedurally synthesized 16-bit PCM sounds (`assets_proc/organ.gd` + `autoload/audio_manager.gd`).
  - Toggleable retro dither/vignette post-process shader (`assets_proc/retro.gdshader`).

## Controls

| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| Move & Aim Direction | `W A S D` / Arrow Keys | Left Stick (Right Stick optional aim) |
| Primary Attack / Combo | `Left Click` | Face Button (South/West) |
| Dash (i-frames + Dash-Strike) | `Space` / `Shift` | Shoulder / East |
| Relic Cast | `Right Click` / `Q` | Trigger / North |
| Interact (Doors, Mirror, Rack) | `E` | Interact |
| Choose Vow Card | `1` / `2` / `3` or Click | D-Pad / Confirm |
| Pause | `Esc` | Start |

## Running the Project

### Play Standalone (Windows)
Download the latest release (`Sanctum of Ash.exe`) from **GitHub Releases** and double-click to play.

### Open in Godot 4.3+
1. Clone this repository.
2. Open `project.godot` in **Godot 4.3+** (Forward+ renderer).
3. Press `F5` to play.

### Run Automated Tests
```bash
godot --headless --path . --script res://tests/run_tests.gd
```

## Project Structure

- `autoload/` — `EventBus`, `GameManager`, `RunManager`, `AudioManager`, `SaveManager`, `VFXManager`
- `assets/models/` — 15 exported Blender `.glb` models (`tools/build_assets.py` to regenerate)
- `assets_proc/` — procedural stone/carpet textures, custom `.gdshader` files, PCM audio synth (`organ.gd`)
- `combat/` — hitboxes, projectiles, weapon kits, Vow system (`data/vows/*.tres`)
- `entities/` — `knight.gd`, `combatant.gd`, `pose_spring.gd`, 5 enemy archetypes, and `malakor.gd`
- `world/` — Sanctuary hub, 5 modular Gothic room layouts, `nave_loader.gd`, doors, traps
- `ui/` — custom Gothic theme (`cathedral_theme.gd`), HUD, Vows modal, Mirror/Rack overlays, Title Screen
- `tests/` — headless logic suite, 2,613-pose rig verification (`motion_checks.gd`), Vulkan visual smoke & bot drivers
