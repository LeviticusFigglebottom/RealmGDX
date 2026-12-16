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

## Round three (paused on the PC 2026-12-15, headless parts finished in the cloud 2026-12-16)

Scope: the waterfall, roads, Belorgard's density, the walkable Sunken Flagon and its door, cold load. Everything
below was checked headless on Linux (Godot 4.8-beta5, cloud toolchain). Every frame and every windowed number is
in "Owed to the PC" at the end; nothing here has been looked at rendered.

### What the paused WIP commit (42b8637) held, and the review

| Part | WIP content | Review |
|---|---|---|
| Falls | `falls_bed` / `falls_rib_top` in `valley_landscape_builder.gd`: lip, two ledges, pool, three chutes split by two rock ribs; `WET` terrain material (field, mesher, shader); stepped water tiers with landing foam (`voxel_water.gdshader` UV/COLOR.b); a `FallsSpray` GPUParticles3D | Kept. **Fixed:** the ledge/rib jitter hashed with `sin()` (`fposmod(sin(..) * 43758.5)`), which can round differently between C libraries and feeds the field and its cache key; now an integer hash. |
| Roads | `tiles_r` road-bed flags in the field (cache magic VFL3), `_road_grade` / `_emit_graded` in the mesher: a 0.25 m step on a road bed is drawn as a ramp (heights and collision unchanged) | Kept; correct (`buf.quad` takes the material byte). Refactor: padded heights moved to `_padded_heights`, `road_grade_flags()` added for tests. |
| Belorgard | `_town_life()`: 27 props and 5 gardens (washing lines, wains, smith's stock, trough, coops, trade signs, benches, woodpiles); five new craft props; signs with five emblems | Kept; all six new prop kinds build with no error (palette groups exist). Extended with `_town_fringe()` (below). |
| Tavern | `_tavern_hall` (12 x 9 m two-storey hall: taproom, bar, kegs, hearth, three trestle tables, stair ramp, loft), `TAVERN_NAV` nav boxes, pad and forecourt at 3.0 m, `belorgard_places.json` v3 inn zones moved inside with `"furniture": "world"`, `test_tavern_interior.gd` | Kept; the test passed 48/48 as committed. **Gaps found:** (1) no door contract for WS2; the legacy `tavern_door` anchor (-14.5, -14.5) is 9.6 m from the real door (-23, -18.8); (2) `"furniture": "world"` is read by nobody: `ValleyResidents._build_furniture` (AI) still builds its benches, tables, serving board and casks at those seats, now inside World's hall (doubled furniture, z-fighting) — AI hand-off below; (3) the test was not in the core list. |
| Tools | `load_phases.gd`, `prefab_slices.gd`, `town_map_dump.gd` | Kept. `town_map_dump.gd` writes a file and was unmapped in `docs/SAVES.md` (data_tools_ci `save_audit` FAIL); mapped as `none:tooling`. |
| Threading | `voxel_craft_job.gd::_grow`: structures listed in `VoxelCraft.PEN_STRUCTURES` (the hall) skip the grammar cache and build through `build_prop` | Kept as is. This is the only change in the craft-job worker path on this branch; no dispatch change (the cloud-valley-crash lane owns that file's threading). |

### Built in round three (this session)

- **Door contract for WS2** (`ValleyLandscapeBuilder.tavern_entry`, `at_tavern_door(p)`, `in_tavern(p)`): door
  (-23.0, 3.0625, -18.8125) on the threshold, `outside` 1.15 m out on the forecourt, `inside` 1.05 m in on the taproom
  floor, `out_dir` (0, 0, 1), `yaw_out`, door 1.25 x 2.375 m, floor 3.0625, loft 6.75, taproom bounds,
  `interior: "sunken_flagon"`. Tested on the real collision in `test_tavern_interior` (2b).
- **Belorgard fringe** (`ValleySitePlan._town_fringe`): four back-lot cottages (seeds 24, 25 new; 22, 23 reused
  from the craft cache) with gardens, woodpiles, a washing line, a coop, a fold, a hay rick, bee skeps, a crate stack
  and an orchard of eight hand-planted trees; their chimneys join the one smoke MultiMesh.
- **Static `road_vignettes`** reads the world grammar's seeded plan (`docs/world-grammar/valley_plan_seed1.json`,
  config `static_plan`); it is no longer a standing FAIL that needs the PC.
- **New core tests:** `test_valley_ground` (road ledges, town density, falls tiers and ribs, wet rock, field
  determinism fresh vs cached and seed 1 vs 2); `test_tavern_interior` (now with the door contract) and
  `test_landmarks_dry` registered in `run_godot_headless_ci.ps1`.

Decisions (one line each) are 49-56 in `docs/VOXEL_WORLD_OVERHAUL_SPEC.md` section 8.

### Gates (headless, Linux, branch head; machine shared by ~7 agents, load average 14-18 on 4 cores)

| Gate | Command | Result |
|---|---|---|
| Roads: vignette spacing, static | `python3 -I -B tools/overhaul_checks/road_vignettes.py` | PASS: 0/6 roads fail, longest gap 52.4 m (45-75 m), 28 vignettes over 1004 m (was FAIL 5/6, 166 m, 12) |
| Roads: vignette spacing, live | `world_layout_probe.gd` headless, then `road_vignettes.py --layout` | PASS: 0/6, 52.4 m, 28 vignettes (same as static) |
| Roads: no stair across a road bed | `test_valley_ground` (a) | `road_ledges=0`, `road_steps_graded=331`, 28 off-bed steps (bridges, pads, square: level by design) |
| Ground confetti, 4 windows (falls, square, highroad, Deepwood) | `valley_confetti_probe.gd` per window + `ground_confetti.py` | PASS each: 0 singles, 0 tiny, 0 bumps |
| Falls | `test_valley_ground` (c) | bed never rises downstream (0), 4 levels in every chute, 44 rib cells all >= 0.5 m over the sheet, 683 wet-rock samples |
| Belorgard density | `test_valley_ground` (b) | 114 pieces within 62 m (round two 66, WIP 96); bare 8 m cells 4 of 86 (round two 53 of 93, WIP 28 of 91) |
| Tavern interior + door | `test_tavern_interior` | 60/60 |
| Landmarks dry | `test_landmarks_dry` | 55/55 (51 + the four new cottage doors) |
| Determinism W5 | `test_valley_ground` (d), `test_world_grammar` WG-19..22 | fresh field == cached field, `field_digest=95312ac758b19e26` (first 16 hex, seed 1); seed 2 differs |
| World grammar golden | `test_world_grammar` | see CI below (WG-13 seed-1 plan unchanged) |

Goldens: no stored golden was changed or regenerated. The world's output changed on purpose (falls, road grade
flags, town fringe pads), but the only stored world golden, `docs/world-grammar/valley_plan_seed1.json`, is the
roadside plan and is unchanged; the field digest above is new and only printed. **PC review item:** run
`test_valley_ground` on Windows and compare its `field_digest` with the Linux one above (the integer hash should
make them equal; a mismatch is a platform float difference elsewhere in the field to report, not to "fix").

### Cold load (headless, this machine; the windowed 30 s gate is owed)

`godot --headless --path game --script res://tools/visual_audit/load_phases.gd`, after the integration merge:

| Run | Total | Resource load | Ready + 4 frames | Field build | Overworld + nav | Dressing |
|---|---|---|---|---|---|---|
| Cold (no field or craft cache: first run after the merge) | 146.4 s | 27.9 s | 118.5 s | 94.1 s (design 45.1, tiles 47.2) | 11.8 s | 11.7 s |
| Warm (both caches hit) | 56.9 s | 23.2 s | 33.7 s | 0.4 s (cached) | 10.3 s | 10.1 s |

Before the merge the same cold run took 173.1 s (field 113.6 s). `REALM_NO_FIELD_CACHE=1` runs were OOM-killed
twice (the 13.6 GB memory group is shared by every agent's Godot). These numbers are 4 to 5 times the PC's (36.4 s
cold / 26.5 s warm) because the 4 cores were 4x oversubscribed: they show where the time goes, not whether 30 s is
met. Round three adds to the cold path: two new cottage grows (seeds 24, 25; on workers, parallel to the field) and
the hall's Pen build (1.2 s alone, not cached); the warm path adds the hall's build only. Not done: caching Pen
structures (it would touch the craft-job cache path the crash lane is working in).

### CI at the branch head

After merging integration `799aa17`:
- `bash tools/ci/run_godot_headless_ci.sh` (core): **30/30 PASS** (5 Python + 25 Godot) in 967 s; world suites:
  `test_world_grammar` 49/49 (WG-13 golden plan unchanged), `test_valley_ground` 16/16, `test_tavern_interior` 60/60,
  `test_landmarks_dry` 55/55, `test_day_clock` PASS, `test_resident_schedules` PASS (inn zones moved inside).
- `bash tools/ci/data_tools_ci.sh`: **54/55**; the one FAIL is `fork_drift doc check` (the WIP's three tool scripts
  change the scanned-file count; by the lead's rule `docs/FORK_DRIFT.md` is regenerated at merge, not here).
- `bash tools/ci/overhaul_checks_ci.sh`: exit 0, pytest 67/67; `rig_scale` PASS, `road_vignettes` PASS (static),
  `ground_confetti` / `gear_clearance` / `perf_budget` / `ui_layout` runtime NEEDS_PC without a probe dir (the
  ground_confetti probe was run headless separately: PASS, table above).

### Hand-offs

- **WS2 (Sunken Flagon interior transition):** read `world.landscape.tavern_entry`. Trigger: `at_tavern_door(feet)`
  with the hero moving along `-out_dir` (entering), or an interact prompt there. On return, place the hero at
  `outside` with `rotation.y = yaw_out`. Move the valley's "Rest at the Tavern" interact (`living_valley.gd`
  `tavern_w`, anchor `tavern_door` in `valley_world.gd`) onto `tavern_entry["door"]`; World left the legacy anchor
  where it is because wave 7/8 station tests measure from it. World does not touch `living_valley.gd`.
- **AI track:** `ValleyResidents._build_furniture` must skip seats and tables of zones whose JSON has
  `"furniture": "world"` (`inn_bar`, `inn_tables`), and drop the serving board and casks at the inn bar: World's
  hall already has the benches, tables, bar and kegs at those positions. Until then the inn furniture is doubled.
  (Not edited here: `overhaul-ai` changes that function.)

### Owed to the PC (frames and windowed numbers)

All with `capture_contact_sheet.gd` (shots and extras) or `world_dev_capture.gd` (poses: `name:x,z,height,look_x,look_z,look_height`, heights over the ground), 1920x1080, High.

1. **Falls:** `world_dev_capture.gd -- hour=12 poses="falls_front:-76,-150,1.7,-82,-171,5;falls_side:-64,-166,2.5,-82,-170,4;falls_lip:-93,-182,1.7,-82,-166,0"` and again `hour=17.5`.
   Must show: three tiers in three chutes, the two ribs standing out of the water, white only where water lands,
   dark wet rock either side, spray at the pool, no pale wall. Also `x40_landmark_waterfall_cascade` (extras=1).
2. **Roads:** `capture_contact_sheet.gd only=09 extras=1` frames `x50_highroad_130m` and `x50_highroad_175m` (round
   two showed a dark one-cell ledge across the road there; it must be a smooth grade now), plus shot 10.
3. **Belorgard:** shots 07 and 12 at 12:00 and 17:30; `x60_square_midnight`; and `world_dev_capture.gd -- hour=10 poses="fringe_sw:-8,30,1.7,-30,40,2;fringe_n:-2,-50,1.7,-27,-40,2;fringe_se:20,24,1.7,37,34,2"`.
   Must show: lived-in edges (cottages, gardens, orchard, lines, wains), judged side by side with the hamlet
   reference `before/x77_scene_hamlet_1920x1080.png` ("denser and warmer").
4. **Tavern:** shot 08 at 17:30; `world_dev_capture.gd -- hour=20 poses="flagon_door:-23,-13,1.7,-23,-18.8,1.5;taproom_hearth:-21,-20.5,1.6,-23,-27.3,1.0;taproom_bar:-25,-21,1.6,-19,-23.5,1.2;flagon_loft:-23,-22.5,5.4,-18,-26,4.5"`.
   Must show: an open doorway with no step, warm hearth and lantern light, bar and kegs, tables and benches (no
   doubled AI benches once the AI hand-off lands), the stair, the loft; camera never inside a wall.
5. **Windowed numbers:** cold scene load with `REALM_NO_FIELD_CACHE=1` and warm (`load_phases.gd`, no
   `--headless`; gate <= 30 s cold), `route_perf.gd` square and highroad (draw calls <= 350 without the waypost,
   1% low >= 60) to confirm the fringe and the falls spray cost no calls beyond the one particle system, and
   `test_valley_ground` on Windows for the field digest.
