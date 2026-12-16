# World track: voxel overworld

Branch `claude/overhaul-world`. Images in `after/` are frames from the real game (valley scene, hero spawned,
1920x1080, 256-colour PNG), all taken in one `capture_contact_sheet.gd only=01,07,08,09,10,12 extras=1` run at the
final code. `before/` holds the baseline frames 07-10 and the hamlet reference `x77_scene_hamlet_1920x1080.png`.

## What changed

- **Ground.** The whole 512 m basin is voxel terrain: 0.25 m cells, greedy-meshed in 64 tiles of 64 m, with a
  lower-detail ring from 256 m to 1024 m. Terraces are deliberate steps; a bump pass removes every lone raised or
  sunk cell. Roads are part of the ground (setts in town, rutted earth outside). Level pads sit under every
  building and vignette. The field is cached in `user://cache/voxel_field_<key>.bin`.
- **Belorgard square.** One level floor at y 3.25 laid over the road beds too (it had 0.25 m ledges where roads
  crossed it), a voxel fountain in the middle (stepped basin, bowl, four spouts, lantern finial), stalls, bunting,
  benches, carts and lamps around it.
- **Flora.** Trees, thickets, rocks, deadfall and ground cover are voxel models drawn as MultiMeshes per 128 m
  region. Hedges are leafy 2x2x2 clumps with a ragged top instead of boxes. Every landmark has a 14 m approach
  corridor kept clear of trees (the shrine's approach point stood on an oak).
- **Roadsides.** `valley_site_plan.gd` places every vignette of the world grammar plus walls, hedges and fences;
  each is voxel craft merged per 64 m tile.
- **Water.** River, pond and falls are stepped voxel water. The falls have fewer, broken white ropes over a darker
  sheet, and the pool has blobbed foam instead of a ring.
- **Load time.** Grown building volumes (cottage grammar and M4 builders) are cached in `user://cache/craft_*.bin`;
  a cached building is byte-identical to a fresh one (mesh, colours, collision, lights, door, wheel, chimney).
- **Tree shadows** are refilled with one MultiMesh buffer write per species instead of one call per tree.
- **Deleted.** The heightfield terrain path, the PBR town and the `world.terrain_mode` / `world.town_mode` switches
  (decision 16).

## Gates (all at the final commit)

| # | Gate | Result | Number |
|---|---|---|---|
| 1 | `ground_confetti` through the shared probe | PASS | 4 windows of 64 m (highroad, square, Deepwood, falls): 0 singles, 0 tiny, 0 bumps; whole-basin bumps 0 |
| 2 | `road_vignettes` live, gaps of 75 m or less | PASS | 0 of 6 roads fail; longest gap 52.4 m; 28 vignettes over 1004 m |
| 2b | No bare 50 m cell | PASS | 0 of 100 cells bare; the emptiest has 27 pieces |
| 3 | Landmark-dry test | PASS | 51 of 51 |
| 4 | Camera sweep, 0 frames inside drawn geometry | FAIL (not World geometry) | 69,244 frames, 0 behind collision, 9 inside a mesh: 6 in AI `SeatsAndTables`, 3 in villager bodies; 0 in World meshes (request 15) |
| 5 | 350 draw calls or fewer | FAIL with the waypost, PASS without | see table below |
| 6 | 60 FPS 1% lows | PASS except the highroad (57.6) | see table below |
| 7 | No frame over 33 ms on the highroad | FAIL | one 119.5 ms frame where the region banner first appears (x 54-56); request 12 |
| 8 | Scene load 30 s or less | PASS warm, FAIL cold | 26.5 s with the craft and field caches warm, 36.4 s cold |
| 9 | Shots recaptured and judged | DONE | 23 images in `after/` |
| 10 | Three CI scripts | see CI | |

### Performance (route_perf, 1920x1080 unless noted, nothing else running)

Draw calls with the RealmTravelWaypost3D (lead-owned) in view, and with it hidden (`hide=RealmTravelWaypost3D`):

| Path | Max with waypost | Waypost share | p50 / max without | 1% low (fps) | Frames over 33 ms | World-only at the worst frame |
|---|---|---|---|---|---|---|
| Square | 673 | 395 | 203 / 278 | 66.0 | one 37.4 ms on the first frame | 100 |
| Square 2560x1440 | 713 | 397 | 233 / 317 | 82.7 | none | 133 |
| Highroad | 369 | 138 | 154 / 226 | 57.6 | 119.5 ms at (56,-5), 60.2 ms at (19,-1) | 38 |
| Deepwood | 201 | - | 183 / 211 | 76.6 | none | 100 |
| Combat camp | 485 | 171 | 184 / 316 | 81.3 | none | 148 |

Title screen 1% low 118.6 fps. World-only highroad fly-through at 8 m/s (0 to 220 m, twice): p50 7.5-7.8 ms, 1% low
78-86 fps, worst 58 ms at x 77 (first pass, region banner) and 39 ms at x 182.

Load stages (cold / warm): resource load 12.7 / 12.7 s, overworld and nav boxes 15.1 / 6.7 s, dressing 8.4 / 2.7 s.

## Images judged

- 01 title: the menu-owned backdrop bake (a voxel well and cottages) reads cleanly; this track did not re-bake it.
- 07 / 12 square: level floor, fountain in the centre, stalls and bunting; read well. A "Crickets chirp in the cool
  night air" caption shows at midday (audio caption, not World).
- 08 cottage and Flagon, 09 highroad bridge and mill, 10 Deepwood trail: correct, no clipping seen.
- x40 landmarks (11): all show their landmark. The shrine sits far behind the hero, small in frame; the standing
  stones are behind the fence and read faintly; the falls shot stands close to the sheet.
- x50 highroad 040-220 m: vignettes and walls along the road; at 130 m and 175 m a terrace step crosses the road
  as a dark one-cell ledge.
- x60 square at midnight: lamps and windows lit, fountain readable.

## What still fails or is unfinished

- The waypost (lead-owned) costs about 395 calls at the square; without it every path is within 350.
- The 120 ms highroad frame is the UI region banner's first show (request 12).
- Cold scene load is 36.4 s; warm is 26.5 s.
- Camera sweep: 9 frames in AI meshes (request 15).
- `test_valley_life.gd` LIFE-04 fails 11/12 at the 30-minute day (request 14; not changed by World's fountain).
- One windowed square capture segfaulted (exit 139) during load; a retry passed. Not reproduced.
- The hamlet is still denser and warmer than Belorgard.

## CI

- `run_godot_headless_ci.ps1 -Profile core`: 18 of 18 pass.
- `data_tools_ci.sh`: 51 of 52. `ui_art tests` fails (menu_gilt / card_selected hash mismatch, UI-owned).
- `overhaul_checks_ci.sh`: exit 0 (report-only). Without a probe run it reports `ground_confetti` NEEDS_PC and a
  static `road_vignettes` FAIL (it reads only the literal tables, 12 vignettes); the live probes give the PASS rows
  above.
- Other suites run: `test_overhaul_p4_valley_world` 10/10, `test_world_grammar` 49/49, `test_day_clock` 22/22,
  `test_resident_schedules` 13/13.
