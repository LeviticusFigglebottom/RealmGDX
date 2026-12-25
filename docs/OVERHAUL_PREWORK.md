# Visual overhaul pre-work: index and cross-spec rulings

Written 2026-12-14 in a cloud session, from reading the code and data at `main` `fb3428b`. Nothing here was run or rendered (the GDExtensions are Windows-only). Every look, feel and frame-cost number is a starting design. Lines marked **VERIFY IN LIVE PLAY** need the running game. The local session that builds the overhaul owns these docs from here on and revises them wherever live play proves them wrong.

## The five specs

| Package | Spec | Track | First things it changes |
|---|---|---|---|
| C, UI and HUD | `docs/UI_GODOT_AUDIT_SPEC.md` | UI | 32 real surfaces (not 16); stop full-screen menus (waystones open the full-screen codex today); 32-unit safe margin; one-line caption pill; restore panel grain the R0 fix flattened; remove developer text from player screens |
| B, character and gear | `docs/VOXEL_GEAR_SPEC.md` | Gear | rig scale 1.0; retire `Craft_*` and smooth weapon meshes behind `display.legacy_gear`; 12 weapons and 3 shields as 1/16 m grids; shield on a forearm mount; pose-key rules PR1 and PR2 that stop the fist entering the chest |
| A, overworld | `docs/VOXEL_WORLD_OVERHAUL_SPEC.md` | World | 0.25 m macro terrain with 1/16 m kept for buildings and props; the three sources of ground confetti; 27 roadside vignette types; the first 150 m slice on the west road out of Belorgard behind `world.terrain_mode`; shader fixes (wetness clamp, metal response, direct-light AO) |
| D, camera, controls and combat | `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` | Camera and combat | camera numbers for a scale-1.0 hero (pivot 1.40 m); one mouse-capture owner per player slot; six weapon families instead of today's two; real swept hits, i-frames and block facing; lock-on, crosshair and converging projectiles; input fixes (keys 1 to 4, valley actions outside `actions.json`) |
| E, AI | `docs/AI_BEHAVIOR_AUDIT_SPEC.md` | AI | Belorgard resident schedules built on the existing `NpcBrain`; one shared bark gate; road traffic and wildlife; bandit and wolf state machines with a 0.40 s telegraph floor, attack tokens and leashes |

## Rulings where the specs touch

Each shared number has one owner. If two specs disagree, the owner's spec wins and the other is updated when the track starts.

| Topic | Owner | Ruling |
|---|---|---|
| Camera pivot, distance, FOV | Combat (`COMBAT_CONTROLS` §2) | Combat's numbers (pivot 1.40 m, distance 3.8 m, vertical FOV 52) are the start. They must pass Gear's camera requirements C1 to C5 (`VOXEL_GEAR_SPEC` §6): hero and villager heads at the same screen height, a full door frame visible. |
| Hero body height and props | Gear (`VOXEL_GEAR_SPEC` §6) | Scale 1.0 everywhere. The dungeon inn bar at 18 vox drops to 13 to 14 vox (World owns the file). |
| Block cone, dodge i-frames, parry windows | Combat (§4) | Combat's per-family values win. The AI spec's assumed 120° block cone and flat 0.28 s i-frames are placeholders. |
| Enemy telegraph floor | Combat and AI share | 0.40 s, stored once as `telegraph_min_ms` in `feedback.json` and clamped in code. The 15 `archetypes.json` attacks under it are raised in data. |
| Caption pill | UI (`UI_GODOT_AUDIT` §3) | One caption on screen, one line, 37 units tall; the speaker's name, never the role id; hidden while a player screen is open. AI's bark gate (48 characters, 6 s cooldown, 12 m) feeds it. |
| Weapon slots and lock-on input | Combat (§7) | New `weapon_slot_1..4`, `lock_on` and dodge actions go into `data/input/actions.json`; keys 1 to 4 stop changing stance. |
| Metal response in `voxel.gdshader` | World (§4) | World adds the dry METAL value Gear needs for steel to read as metal. |
| First AI road probe | World (§6) | The probe moves to the west-road slice, where the cart rest is placed first. The east highroad follows in the scale-out. |
| Draw calls | World (§3 budget) | 350 total at 1080p High. Characters get 60 of it, which needs Gear's merged or single-draw rig. Calibrate the counter first (does the depth prepass double opaque draws?). |
| Switches for old paths | each track | `display.legacy_gear` (Gear), `world.terrain_mode` and `world.town_mode` (World). The lead adds the client-pref rows. Old paths are deleted once their replacement passes. |

## Not done here

- **New UI plates.** Plates for the gameplay HUD (with caption pill, toasts and a first-person inset), pause and settings, new and load journey, character, crafting, map with waypost travel, and codex were not made in this pass. `UI_GODOT_AUDIT_SPEC.md` §4 names them (`hud.html`, `pause.html`, `journey.html`, `character.html`, `crafting.html`, `map.html`, `codex.html`) and gives each one's skin, register and max size. The local session makes them first in the UI track, in the style of the existing plates.
- **Anything rendered.** No captures, no performance numbers. The automated checks in PR #30 (`claude/overhaul-checks`) give a headless baseline; gear clipping, ground confetti and draw calls need its Godot probes on Aaron's PC.
