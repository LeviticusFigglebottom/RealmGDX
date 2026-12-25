# REALM: Living World (RealmGDX)

A voxel RPG set in a world that lives on its own. It runs on **stock Godot 4.8-beta5** plus our C++ GDExtension, a 1:1 rebuild of the REALM fork's engine modules. The REALM base content is used with its author's blessing.

## Play it

### Option A: download a build (no Godot needed, Windows)
Open this repo's **Releases** page, download the latest `.zip`, unzip it, and run the `.exe`.
Keep the `.exe`, `.pck` and `.dll` together in one folder.

### Option B: run from source in the Godot editor (Windows)
1. Install **Godot 4.8-beta5**. The exact version matters, because the extension is built against its API. Get it from the Godot downloads archive.
2. Clone this repo.
3. In Godot, use **Import** and pick one of these:
   - `game/project.godot`: the real game project. M2 "One Evening at the Inn" is in progress.
   - `spikes/rig/project.godot`: the playable prototype (player, combat, village). Run `res://scenes/rig/rig_village.tscn`.
   - `spikes/chronicle_view/project.godot`: the history/world-simulation viewer.
4. The first import takes a minute. The GDExtension DLLs are already in each project's `bin/` folder, and Godot loads them from the `.gdextension` file, so there is nothing to build.

### How the GDExtension works
Each project has a `realm_voxel.gdextension` (and `chronicle.gdextension`) file that points at prebuilt DLLs in `bin/`. Godot loads them when the project opens. The DLLs are **Windows x86_64** only for now.

Linux `.so` builds come from the same build scripts (MinGW/GCC in WSL). macOS would need a Mac to build.

To rebuild the DLLs yourself, use `gdx/build.sh` (voxel engine) and `chronicle/` (the history sim; see its README). Both are built from WSL Ubuntu with g++/MinGW 13.

### Prototype controls
| Key | Action |
|---|---|
| WASD | move |
| Mouse | look |
| Shift | sprint |
| C or Ctrl | crouch |
| Space | jump / mantle |
| V | first/third person |
| LMB | attack (hold for a heavy) |
| RMB | block |
| Alt | dodge |
| F | shove |
| Q | swap blade / axe |
| B | switch combat style (simple / directional) |
| X | sit |

In **directional** mode, the direction you move the mouse at the start of a swing picks the swing.

## Where things are
| Path | What |
|---|---|
| `docs/GAME_PLAN.md` | The master plan, pillars, milestones and owner decisions (§8) |
| `STATUS.md` | Current state |
| `gdx/` | C++ GDExtension: VoxelVolume, VoxelWorld (streaming), VoxelLiquid, VoxelConditions, MatterSim |
| `chronicle/` | Deterministic C++ world/history simulation, CLI and GDExtension |
| `game/` | The game project |
| `data/` | Config, presets, biomes, cultures, quests, magic, combat, monsters, structures and crafting (all data-driven) |
| `reference/game` | The original REALM content (parity oracle). The fork's engine binary is not in this repo. |
| `harness/` | Bit-exact dump and pixel-parity tools |
