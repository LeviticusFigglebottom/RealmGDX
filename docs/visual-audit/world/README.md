# World track: voxel overworld

Branch `claude/overhaul-world`. Images in `after/` are frames from the real game (valley scene, hero spawned,
1920x1080, 256-colour PNG). `before/` holds the baseline frames 07-10 and the hamlet reference
`x77_scene_hamlet_1920x1080.png`.

## What changed

- **Ground.** The whole 512 m basin is voxel terrain: 0.25 m cells, greedy-meshed in 64 tiles of 64 m, with a
  greedy-meshed lower-detail ring from 256 m to 1024 m (`MountainHorizonVista2km`). Terraces are deliberate
  steps; a bump pass removes every lone raised or sunk cell. Roads are part of the ground (setts in town,
  rutted earth outside). Level pads sit under every building and vignette.
- **Flora.** Trees (2 oaks, birch, 2 pines), thickets, rocks, deadfall and ground cover (grass, flowers, ferns,
  reeds, wheat, crop rows) are voxel models, drawn as MultiMeshes per 128 m region. Pieces of 4 voxels or fewer
  are removed from every model, and undergrowth only stands on one plateau.
- **Roadsides.** `valley_site_plan.gd` places every vignette of the world grammar (28 outside towns: cart
  rests, beehive gardens, shrines, wells, camps, folds, hay ricks, milestones, signposts) plus drystone walls,
  hedges and fences along the roads. Each is voxel craft merged per 64 m tile.
- **Belorgard.** Tavern, smithy, granary, market cross, five cottages, farmstead and watchtower are frame-first
  timber voxel buildings; well, stalls, training yard, lamps, benches, barrels and carts are voxel props.
- **Water.** River, pond and falls are stepped voxel water with their own shader. The falls drop in white
  voxel ropes over stepped rock instead of a white sheet.
- **Day clock.** The atmosphere rig runs a 30-minute day from 08:30 (`set_hour`, `get_hour`,
  `get_time_of_day_label`); test `game/tests/world/test_day_clock.gd`.
- **Switches.** `world.terrain_mode` and `world.town_mode`, both default voxel. The heightfield and PBR town
  paths are still in the tree because not every gate passes.
- **Shot 10** is redefined in `tools/visual_audit/shots.json`: the Deepwood trail has no shrine (one there
  broke the vignette spacing rule), so the shot now looks up the trail past the fence and the standing stones.

## Gates

| Gate | Result | Number |
|---|---|---|
| `ground_confetti`: 0 single-voxel islands | PASS | 3 windows of 64 m (highroad, square, Deepwood): 0 singles, 0 tiny clusters, 0 bumps each; whole-basin terrain bumps 0 |
| `road_vignettes`: gaps of 75 m or less | PASS | 6 of 6 roads; longest gap 52.4 m; 28 vignettes over 1004 m |
| No bare 50 m cell | NOT MEASURED | no separate check was run; the gap figures above are the only evidence |
| Shots 07-10 recaptured, beside the hamlet | DONE, short of the hamlet | see "What still fails" |
| 350 draw calls or fewer on the 30 s paths | FAIL | `route_perf` median / max: square 691 / 1407, highroad 274 / 573, Deepwood 268 / 338 |
| 60 FPS 1% lows | FAIL (machine shared) | square 47.6, highroad 55.1, Deepwood 69.7; the title screen alone gave 42 in the same run |
| No streaming hitch over 33 ms on the highroad | FAIL | one 118.6 ms frame in `route_perf`; the baseline build has the same 117 ms frame |

The confetti gate was measured with `game/tests/world/valley_confetti_probe.gd`, which dumps a 64 m window of
the ground layer; the shared `terrain_dump_probe.gd` still writes only a header for the valley (request filed).

World-only draw calls (hero hidden, still frames): highroad at 130 m 156, cart rest 249, highroad at 200 m
101, square 347, falls 206, Deepwood 164. The hero alone costs 165 calls, and NPCs and the remaining PBR
landmarks add the rest at the square.

World-only fly-through of the highroad at 8 m/s: two runs with a worst frame of 16 to 23 ms, and one later
run with 26 to 35 ms frames near x = 154 to 160 (worst 34.6 ms). The cause of the later run is not found.

## What still fails or is unfinished

- Draw calls at the square are about double the limit with hero and NPCs in view.
- The hamlet is still denser and warmer: it has bunting, more props per metre and tighter streets. Belorgard
  now has the same building language but reads as a spread-out village green.
- Bridge, watermill and jetty, quarry, waygate and barrow arch are still the old PBR meshes. The watermill
  walk-up was not fixed.
- The heightfield path is not deleted.
- The region banner still says "Starlit Night" at midday: the banner is UI-owned (request filed with the patch).
- Scene load rose from about 25 s to 44-59 s.
- The granary's dynamic stock visual and the wheat MultiMesh are replaced by static voxel versions in voxel town.
- Shader items of spec 4.1 and the atmosphere tuning of spec 4.2 are not done beyond `albedo_gain`.
- The images in `after/` predate the last two flora changes (speck removal, undergrowth on plateaus only);
  expect slightly fewer ferns and bushes on terrace edges than shown.

## CI

- Core Godot profile: 17 of 18 pass. `mouse_capture_lint check` fails on `capture_contact_sheet.gd` and
  `route_perf.gd` (cursor writes in lead-owned capture tools; it failed the same way before this track's work).
- `data_tools_ci.sh`: 46 of 50 pass. Failing: `save_audit tests` and `save_audit mapping` (4 unmapped
  lead-owned visual-audit tools), `mouse_capture_lint check` and the `input_lint tests` case that runs that
  same lint. None is in this track's files.
- `overhaul_checks_ci.sh`: exits OK (report-only). Its static `road_vignettes` pass reports the Deepwood trail
  bare for 124 m because it does not see runtime-placed vignettes; the live layout probe gives the PASS above.
- `test_overhaul_p4_valley_world.gd` (not in the core profile): 9 of 10. P4-06 fails: it asks for 180 draw
  calls and 4,000 organic flora nodes, which describe the old heightfield build (564 calls headless, flora
  counted as 0 because voxel flora is not in the old stats). Request filed.
