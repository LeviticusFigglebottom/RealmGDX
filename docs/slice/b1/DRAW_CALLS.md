# B1: draw calls of Belorgard and the paged valley, calculated

**Section 10 is the far country's draw-call work for the settlement views (2026-12-18, `claude/cloud-d-drawcalls3`). Sections 1 to 4 are the calculator and its calibration against the spike's one page (2026-12-16). Sections 5 to 9
are the paged 2 x 2 km valley as it stands on `claude/cloud-d-drawcalls2` (2026-12-17): what was built, and every
table calculated again (on base `643f7514`, before the pads lane's farmstead on page (1, 0), which will add its
craft to the views that hold it). Nothing in this file was measured on a GPU since the spike.**

A headless calculator of the draw calls a view costs, built because the cloud machines have no GPU. It counts what
Godot 4.8 Forward+ would draw from the scene itself, and it is calibrated against the PC's numbers in
`PAGING.md` section 2. Budget: 350 draw calls a frame.

- `game/tools/perf/draw_call_count.gd`: the counter (collect a scene once, then count any number of views).
- `game/tools/perf/draw_call_report.gd`: builds the valley with its visuals in six configurations (section 5), stands
  the pager at each viewpoint, counts a fixed list of views and a coarse search, prints the tables and writes JSON.
- `game/tools/perf/tests/test_draw_call_count.gd`: the counter's rules on small scenes, and a smoke run on the valley.
- `game/tools/perf/visual_digest_probe.gd`: a digest of what the overworld draws, headless (the far ring's arrays byte
  for byte; every mesh and MultiMesh by name, place, sizes and visibility range). `load_digest_probe.gd` hashes
  meshes only in a windowed run, so this is the headless proof that Belorgard's drawing did not change.

## 1. In short

- **What the page adds to a view is calculated to within 2 calls of the PC on all ten measured views** (east: +50,
  +54, +81, +97, +114 against the PC's +50, +53, +81, +97, +114; west: 0, 0, 0, 0, +28 against 0, -2, 0, 0, +28).
- **The absolute frame is not.** The model sees 16 to 146 calls where the PC counted 130 to 361. The difference is
  the same with and without the page (it does not depend on the page at all): 114 where the world is nearly empty,
  up to 246 with the town in view. It is what `ValleyWorld.build_valley` does not build and the model does not count:
  the HUD (the counter includes the 2D canvas), the hero, the residents and the rest of the living valley. Section 4.
- A distant block costs **ground 1 (plus 1 per steep 64 m tile), far trees 1 per species (5 in nearly every block),
  water 1 where there is a mere**: 6 to 10, usually 6 or 7. Between 150 m and about 250 m add 1 for its undergrowth.
- The spike's forecast "far trees per 256 m saves 28 to 40 calls in every view that faces the page" **did not hold
  once built**: it saves 1 to 17 at today's 400 m far plane (section 6 says why and when it pays).

## 2. How to run

```
# the test (synthetic rules + the valley, region off): 32 checks, about 90 s
godot --headless --path game --script res://tools/perf/tests/test_draw_call_count.gd
# the report, all six configurations: about 25 minutes and up to 4 GB on the cloud box
DRAW_CALL_JSON=/tmp/dc.json godot --headless --path game --script res://tools/perf/draw_call_report.gd
# some of them, without the search (about 2 minutes each with the region on, 4 with the search)
godot --headless --path game --script res://tools/perf/draw_call_report.gd -- configs=off,on search=0
```

`DRAW_CALL_TEST_SYNTHETIC_ONLY=1` runs only the synthetic checks (a second). The JSON holds every view with its
breakdown by category, by pager block and by far-tree species, the rows drawn for the PC's views, the calibration
table and the what-ifs.

The counter on its own:

```gdscript
var DC := preload("res://tools/perf/draw_call_count.gd")
var dc := DC.new()
dc.collect(world)                                  # again whenever nodes come, go, show or hide
var r := dc.count(DC.camera(pos, basis, 52.0, 16.0 / 9.0, 0.05, 400.0), {"hide_region": false, "live_m": 0.0})
# r.total, r.by_cat, r.by_block_cat, r.by_species_far, r.merged, r.shadow (per cascade), r.shadow_total
```

`live_m = 416` counts the pager's blocks as live within the pager's own load distance of the camera, whatever the
tree holds (the spike's search used it over a valley with all 16 blocks of its one page live). With 24 pages that is
no longer possible, and the report no longer uses it: it points the real pager at every viewpoint and waits.

## 3. The model

From the engine's source at the exact build the game runs (`4.8.beta5.official.a661dfdbc`,
`servers/rendering/renderer_scene_cull.cpp`, `renderer_rd/forward_clustered/render_forward_clustered.cpp`,
`renderer_viewport.cpp`):

| Rule | Source |
|---|---|
| An instance is drawn when it is visible in the tree, its layers meet the camera's cull mask, its world AABB meets the frustum (six planes, then the frustum's corners against the box's axes) | `_scene_cull`, `AABB::intersects_convex_shape` |
| The AABB is the mesh's (or `custom_aabb`) grown by `extra_cull_margin`; a MultiMesh's is the box of all its instances | `GeometryInstance3D`, `_multimesh_re_create_aabb` |
| Visibility range: distance from the camera to the AABB's centre against begin/end; the margins widen the range only when the fade mode is not "disabled" (a fading instance is drawn, in the alpha pass) | `_visibility_range_check`, `vd.position = transformed_aabb.get_center()` |
| One element per surface (MultiMesh: per surface of its mesh, none with 0 instances or `visible_instance_count` 0), one more per `next_pass` and per surface for `material_overlay` | `_geometry_instance_add_surface*` |
| The counter adds one per run of equal elements after sorting: meshes sharing surface and material are drawn instanced as one; a MultiMesh or a skinned mesh never merges | `_fill_instance_data` (`cant_repeat`) |
| The total is colour pass (opaque, motion and alpha lists) + every shadow pass + the 2D canvas | `RendererViewport::draw_viewports` |
| The depth prepass reuses the opaque list and is not counted | `_fill_instance_data` is called for OPAQUE, MOTION, ALPHA only |

The calibration in `docs/visual-audit/BASELINE.md` section 5 (100 boxes: 100; with a 4-split sun: 452; 100 boxes
sharing one mesh and material: 1) agrees with each of these.

**Categories** come from the names the builders give: ground (`VoxelTerrain/*`, a block's `Ground` and `Tile_*`),
flora near and far trees (Belorgard's `<species>_<rx>_<rz>` and `<species>_far_<rx>_<rz>`, a block's `<species>`
and `<species>_far`), undergrowth (`under_*`, `Under`), cover (`<variant>_c<tile>`), water (`VoxelWater`, `Water`),
far ring (`MountainHorizonVista2km` and the pager's far ground, `FarGround_<px>_<pz>`), far trees also a quad's
(`FarTrees_<px>_<pz>_<qx>_<qz>/<species>_far` and `<species>_far_b<k>`) and Belorgard's 256 m groups
(`<species>_far256_<qx>_<qz>`), undergrowth also a block's instanced `Under_<variant>`, buildings and
props (everything under `VoxelDressing`: craft cells, glow, boundaries, mill wheel, chimney smoke), actors, other.

**Shadows (estimated, reported apart).** One shadowed sun: AtmosphereRig's at 12:00 (elevation 55.9 degrees, yaw
-1.85), High preset (4 splits at the default 0.1 / 0.2 / 0.5 of 150 m). For each cascade the light-space box of the
camera's slice, unbounded toward the sun, exactly as `_light_instance_setup_directional_shadow` builds it;
`tighter_shadow_caster_culling` is off in `project.godot`, so the engine culls casters no further. Casters as the game
sets them: the tree shadow set (one MultiMesh per species, the trees within 50 m of the camera), craft cells within
60 m and steep ground tiles within 48 m of the camera; every other world mesh has shadows off. A view's world
shadows come to 0 to 37 calls.

**Headless meshes.** With `build_visuals: true` a headless build makes real `ArrayMesh` resources with AABBs and
surface counts. MultiMeshes are the exception: the headless server keeps a buffer written whole (the pager's) but
drops `set_instance_transform` (Belorgard's flora and cover), so their boxes would be empty. The counter rebuilds
those 462 boxes from the overworld's own records and uses one only when it holds as many instances as the
MultiMesh: trees from `_tree_hash` by 128 m region and species; cover from `ground_layer`, each cover MultiMesh
taking the next run of its variant's records in the order they were made; the nine rocks in the falls' pool from
`FALLS_ROCKS` and the field. 0 are left without a box, and the test fails if one is.

(After integration `5b5e526d` 17 had no box and were counted as always in view: 16 cover MultiMeshes of the eight
town tiles, because grass sown along a kerb can stand a step inside the next tile and the boxes were matched by
position, and the new `FallsRocks`. Fixed in the counter; no node of the game was changed.)

### Not counted, and why

| Left out | How big | Why |
|---|---|---|
| The 2D canvas (HUD) | part of the 114-call constant below | counted by the PC's counter, not built headless |
| The hero, residents, road people, carts, animals, waystones, stations: the living valley's own nodes | the rest of that constant, and up to 132 more with the town in view | `ValleyWorld.build_valley` does not build them; `LivingValley` builds the world without visuals headless |
| Motion-vector list (FSR2/TAA) | moving instances counted twice when it is on | only actors move; none in the model |
| Omni and spot shadows | none in the valley's own lights | dressing lights have `shadow_enabled = false` |
| Particles | the falls spray within 140 m counts 1 | weather particles belong to AtmosphereRig, not built |
| Occlusion culling | none | the game has no OccluderInstance3D and the project setting is off |
| LOD | none | the world's meshes have no LODs, so nothing switches |
| Merges in the alpha pass | at most a few | alpha elements are sorted by depth; counted one each |

## 4. Calibration against the PC

The ten views of PAGING.md section 2, camera as `player_controller.gd` places the third-person camera for a player
on the highroad (`region_ride.gd` `_road_z`) facing east or west: pivot 1.4 m over the feet, 4 m boom at pitch
-0.24, lens 0.10 above the boom, vertical FOV 52, 16:9, near 0.05, far 400. For each view the pager is pointed at the
camera and the report waits until every block within 416 m is live and nothing is being committed, then collects.
"Without" hides the pager node, as `region_ride.gd` did. Model = colour pass + estimated sun shadow passes.

| view | PC with | model | residual | PC without | model | residual | page adds, PC | model | error |
|---|---|---|---|---|---|---|---|---|---|
| x 0 east | 350 | 141 | 209 | 300 | 91 | 209 | +50 | +50 | 0 % |
| x 0 west | 231 | 84 | 147 | 231 | 84 | 147 | 0 | 0 | 0 |
| x 80 east | 283 | 128 | 155 | 230 | 74 | 156 | +53 | +54 | +2 % |
| x 80 west | 359 | 115 | 244 | 361 | 115 | 246 | -2 | 0 | +2 calls |
| x 160 east | 256 | 129 | 127 | 175 | 48 | 127 | +81 | +81 | 0 % |
| x 160 west | 354 | 144 | 210 | 354 | 144 | 210 | 0 | 0 | 0 |
| x 240 east | 239 | 124 | 115 | 142 | 27 | 115 | +97 | +97 | 0 % |
| x 240 west | 328 | 143 | 185 | 328 | 143 | 185 | 0 | 0 | 0 |
| x 320 east | 244 | 130 | 114 | 130 | 16 | 114 | +114 | +114 | 0 % |
| x 320 west | 324 | 146 | 178 | 296 | 118 | 178 | +28 | +28 | 0 % |

- **The differences match**: every view within 2 calls, the five facing views within 2 %. The page's own shadows
  add nothing in any of them (its meshes cast none; its trees join the overworld's shadow set, which hiding the pager
  does not hide).
- **The residual is the same with and without the page in every view** (to 2 calls), so it is not the page and not
  the model's treatment of it. It is 114-127 looking east from x 160 on, where the world in view is the page or
  nothing, and 147-246 looking back at the town. Read it as about 114 that go wherever the player goes (HUD, hero and
  its shadows) plus 0-132 of the town's life (residents, the market, stations, props of the living valley;
  `docs/ai-budget/BUDGET.md` measured 47-55 for the AI characters alone in the square).
- So a view's frame on the PC is about **model + 114** away from the town and **model + 150 to 246** toward it.
  The report prints both bounds for the views toward the town.

Two bugs were found by this calibration and fixed before the table above: the quick distance reject treated the far
plane as a sphere (the frustum's far corners are 1.4 times the far distance away at FOV 52; it lost 9 calls at x 0 east), and the pager's
proxies were missed by name (siblings of "Proxy" are auto-named; 2 calls at x 240 east).

What could not be checked: the shadow estimate on its own (the PC's numbers carry shadows, HUD and actors
together, and the page adds no shadow calls to separate them by). A run that measures the counter on the PC with
the sun's shadows switched off, at the same ten views, would calibrate it.

## 5. The paged valley: what was built (2026-12-17)

The region is now 24 open pages round Belorgard (pages -2..2 on both axes, 2560 m across; the plan's bounds are
+-1000 m and the unseen wall stands at +-1072 m). `PLAN_WORLD.md` section 6 describes the far country; in short:

| | before (spike, and `cloud-d-plan` `6e5d692b`) | now |
|---|---|---|
| A page's far trees | one MultiMesh per species per 128 m block, beyond 150 m, built with the block | per 256 m quad, built from the page's field by its own worker job (`RegionPager._quad_task`): per species one MultiMesh for the quad, drawn far off, and one per block, drawn at the middle distance. Switch `RegionPager.far_trees_256` (on; off gives the old way) |
| Belorgard's far trees | per species per 128 m region | the same; the 256 m grouping is behind `VoxelOverworld.far_trees_256` / `REALM_FAR_TREES_256=1`, **off** (it adds 20 MultiMeshes and sets `visibility_range_end` on 66 (`visual_digest_probe.gd`: 570 -> 590 nodes), so Belorgard's MultiMesh digest moves) |
| Ground not yet live | a stand-in per block, only for pages whose field was built (within 560 m); nothing further out | one far-ground mesh per page for all 24 pages, from the design, always drawn, lying under the live ground: 1 draw call a page in view |
| Far ring | 16 m cells from +-1280 to +-2048, baked haze from the plan's bounds (0.25 already at its inner edge) | the same mesh, hazed from its own inner edge (0 where it meets the pages) |
| A block's undergrowth | one merged mesh | the same; a MultiMesh per variant behind `RegionPager.under_instanced`, **off** (section 7) |

The report's configurations (one valley build each; `draw_call_report.gd -- configs=...`):

| name | region | pages' far trees | Belorgard's far trees | pages' undergrowth |
|---|---|---|---|---|
| `off` | off | - | per 128 m | - |
| `off_bel256` | off | - | **per 256 m** | - |
| `on_before` | on | per 128 m block | per 128 m | merged |
| `on` (as it stands) | on | **per 256 m quad** | per 128 m | merged |
| `on_bel256` | on | per 256 m quad | **per 256 m** | merged |
| `on_under` | on | per 256 m quad | per 128 m | **a MultiMesh per variant** |

## 6. The tables (calculated, headless; far plane 400 m)

Each cell: colour pass + estimated shadow passes (far trees, undergrowth of the colour pass). The pager was stood at
each viewpoint until every block within 416 m, every quad of far trees and all far ground were in the tree. The ten
highroad views are the PC's third-person camera of section 4; the rest are an eye 1.7 m over the ground, FOV 62.

| view | off | off_bel256 | on_before | on | on_bel256 | on_under |
|---|---|---|---|---|---|---|
| highroad x 0 looking east | 82 + 15 (18, 5) | 82 + 15 (18, 5) | 141 + 15 (55, 5) | 135 + 15 (49, 5) | 135 + 15 (49, 5) | 135 + 15 (49, 5) |
| highroad x 0 looking west | 78 + 13 (14, 5) | 78 + 13 (14, 5) | 152 + 13 (59, 5) | 139 + 13 (46, 5) | 139 + 13 (46, 5) | 139 + 13 (46, 5) |
| highroad x 80 looking east | 60 + 15 (12, 4) | 60 + 15 (12, 4) | 126 + 15 (51, 5) | 122 + 15 (47, 5) | 122 + 15 (47, 5) | 124 + 15 (47, 7) |
| **highroad x 80 looking west** | **103 + 15 (29, 5)** | **110 + 15 (36, 5)** | 167 + 15 (63, 5) | 161 + 15 (57, 5) | 168 + 15 (64, 5) | 161 + 15 (57, 5) |
| highroad x 160 looking east | 38 + 11 (0, 2) | 38 + 11 (0, 2) | 118 + 11 (47, 5) | 117 + 11 (46, 5) | 117 + 11 (46, 5) | 119 + 11 (46, 7) |
| **highroad x 160 looking west** | **130 + 17 (37, 6)** | **125 + 17 (32, 6)** | 154 + 17 (48, 6) | 152 + 17 (46, 6) | 147 + 17 (41, 6) | 152 + 17 (46, 6) |
| highroad x 240 looking east | 15 + 4 (0, 0) | 15 + 4 (0, 0) | 104 + 13 (39, 4) | 96 + 13 (31, 4) | 96 + 13 (31, 4) | 101 + 13 (31, 9) |
| highroad x 240 looking west | 130 + 15 (48, 5) | 117 + 15 (35, 5) | 166 + 15 (66, 5) | 160 + 15 (60, 5) | 147 + 15 (47, 5) | 160 + 15 (60, 5) |
| highroad x 320 looking east | 2 + 0 (0, 0) | 2 + 0 (0, 0) | 104 + 14 (47, 5) | 96 + 14 (39, 5) | 96 + 14 (39, 5) | 100 + 14 (39, 9) |
| highroad x 320 looking west | 107 + 0 (49, 3) | 107 + 0 (49, 3) | 160 + 12 (68, 4) | 161 + 12 (69, 4) | 161 + 12 (69, 4) | 161 + 12 (69, 4) |
| crossroads looking N (-z) | 83 + 20 (18, 5) | 83 + 20 (18, 5) | 175 + 20 (78, 5) | 158 + 20 (61, 5) | 158 + 20 (61, 5) | 158 + 20 (61, 5) |
| crossroads looking NE | 78 + 22 (17, 5) | 78 + 22 (17, 5) | 154 + 22 (68, 5) | 144 + 22 (58, 5) | 144 + 22 (58, 5) | 144 + 22 (58, 5) |
| crossroads looking E (+x) | 87 + 12 (26, 5) | 87 + 12 (26, 5) | 176 + 12 (83, 5) | 162 + 12 (69, 5) | 162 + 12 (69, 5) | 162 + 12 (69, 5) |
| crossroads looking SE | 79 + 22 (21, 5) | 79 + 22 (21, 5) | 148 + 22 (64, 5) | 135 + 22 (51, 5) | 135 + 22 (51, 5) | 135 + 22 (51, 5) |
| crossroads looking S (+z) | 86 + 17 (24, 5) | 86 + 17 (24, 5) | 169 + 17 (69, 5) | 159 + 17 (59, 5) | 159 + 17 (59, 5) | 159 + 17 (59, 5) |
| crossroads looking SW | 82 + 20 (15, 6) | 82 + 20 (15, 6) | 161 + 20 (63, 6) | 150 + 20 (52, 6) | 150 + 20 (52, 6) | 150 + 20 (52, 6) |
| crossroads looking W (-x) | 78 + 13 (19, 4) | 78 + 13 (19, 4) | 166 + 13 (72, 4) | 156 + 13 (62, 4) | 156 + 13 (62, 4) | 156 + 13 (62, 4) |
| crossroads looking NW | 75 + 19 (16, 4) | 75 + 19 (16, 4) | 162 + 19 (71, 4) | 149 + 19 (58, 4) | 149 + 19 (58, 4) | 149 + 19 (58, 4) |
| east border (x 248) to the town | 145 + 15 (56, 4) | 132 + 15 (43, 4) | 197 + 15 (84, 4) | 191 + 15 (78, 4) | 178 + 15 (65, 4) | 191 + 15 (78, 4) |
| west border (x -248) to the town | 138 + 22 (55, 4) | 119 + 22 (36, 4) | 186 + 22 (87, 4) | 174 + 22 (75, 4) | 155 + 22 (56, 4) | 174 + 22 (75, 4) |
| north border (z -248) to the town | 141 + 21 (60, 4) | 123 + 21 (42, 4) | 173 + 23 (78, 4) | 172 + 23 (77, 4) | 154 + 23 (59, 4) | 172 + 23 (77, 4) |
| south border (z 248) to the town | 134 + 28 (53, 4) | 115 + 28 (34, 4) | 180 + 28 (83, 4) | 167 + 28 (70, 4) | 148 + 28 (51, 4) | 167 + 28 (70, 4) |
| east highroad (512, 113) looking E | - | - | 131 + 12 (62, 5) | 120 + 12 (51, 5) | 120 + 12 (51, 5) | 128 + 12 (51, 13) |
| east highroad (512, 113) looking W | - | - | 154 + 10 (75, 4) | 153 + 10 (74, 4) | 138 + 10 (59, 4) | 158 + 10 (74, 9) |
| east highroad (768, 367) looking E | - | - | 123 + 13 (45, 5) | 114 + 13 (36, 5) | 114 + 13 (36, 5) | 120 + 13 (36, 11) |
| east highroad (768, 367) looking W | - | - | 119 + 17 (46, 6) | 115 + 17 (42, 6) | 115 + 17 (42, 6) | 125 + 17 (42, 16) |
| east highroad (1000, 460) looking E | - | - | 71 + 16 (12, 4) | 73 + 16 (14, 4) | 73 + 16 (14, 4) | 78 + 16 (14, 9) |
| east highroad (1000, 460) looking W | - | - | 112 + 12 (54, 5) | 100 + 12 (42, 5) | 100 + 12 (42, 5) | 109 + 12 (42, 14) |

What the tables say:

- **The region round Belorgard costs far more than the spike's one page did.** With pages on every side, every
  view from the town now faces open country: the crossroads views go from 75-87 to 135-162 (+56 to +83), and the
  views back toward the town from 103-145 to 152-191. Far trees are the largest part of it (46-78 of a view).
- **Far trees per 256 m on the pages saves 1 to 17 calls a view at this far plane, not 28 to 40** (`on_before` to
  `on`: -17 at the crossroads looking north, -13 or -14 in five views, -1 looking east from x 160, +1 in one view,
  +2 in one). The forecast in the spike's section 5 assumed a quad's MultiMesh would simply take the place of its
  four. It cannot: a block's near trees stop 150 m from the block's own box, a quad's centre is some 90 m from a
  block's, so the quad's far trees may only begin about 240 m out or a tree would be drawn as two different meshes,
  and until then the blocks need far trees of their own (to about 330 m) or trees would be missing. With the far
  plane at 400 m most far trees in a view lie inside that band. `test_region_far` checks the two rules on every
  species of every live quad (55 checked: no tree undrawn, none as two meshes at any distance).
- **It pays as the view grows** (next table): beyond 330 m a quad is 1 call a species where blocks were 4.
- **Belorgard's own regrouping (the switch), at the two views asked for:** x 80 looking west **103 -> 110 (+7)**,
  x 160 looking west **130 -> 125 (-5)**, region off. With the region on: 161 -> 168 and 152 -> 147. It is worth
  -13 to -19 from the four borders looking in, 0 from the crossroads (every region of the town is within the middle
  band there). At x 80 the groups' MultiMeshes come on top of the regions' own, which are still within 330 m.
  Recommendation: leave it off at a 400 m far plane; turn it on when the far plane grows (next table).
- **The two PC views that were over budget are not cured by regrouping far trees.** On the PC's measured totals
  (PC + the model's change, section 4's method), region off: x 80 west 359-361 -> about 366-368 with the switch,
  x 160 west 354 -> about 349. What would cure them is in the residual (210-246 calls of HUD, hero and town life)
  or in the middle band (below).

### A longer view

The same views with the far plane further out (colour pass; in brackets the far ground and ring / far trees):

| view | config | 400 m | 800 m | 1600 m | 3200 m |
|---|---|---|---|---|---|
| crossroads looking E | on | 162 (6 / 69) | 174 (13 / 70) | 174 (13 / 70) | 174 (13 / 70) |
| crossroads looking S | on | 159 (6 / 59) | 184 (13 / 61) | 184 (13 / 61) | 184 (13 / 61) |
| east border (x 248) to the town | on | 191 (3 / 78) | 209 (8 / 78) | 214 (13 / 78) | 214 (13 / 78) |
| | on_bel256 | 178 (3 / 65) | 196 (8 / 65) | 201 (13 / 65) | 201 (13 / 65) |
| highroad x 320 looking west | on | 161 (4 / 69) | 195 (7 / 83) | 202 (14 / 83) | 202 (14 / 83) |
| | on_bel256 | 161 (4 / 69) | 181 (7 / 69) | 188 (14 / 69) | 188 (14 / 69) |
| east highroad (512, 113) looking W | on_before | 154 (5 / 75) | 239 (10 / 106) | 245 (16 / 106) | 245 (16 / 106) |
| | on | 153 (5 / 74) | 238 (10 / 105) | 244 (16 / 105) | 244 (16 / 105) |
| | on_bel256 | 138 (5 / 59) | 202 (10 / 69) | 208 (16 / 69) | 208 (16 / 69) |
| east highroad (768, 367) looking W | on_before | 119 (4 / 46) | 237 (7 / 107) | 288 (17 / 121) | 288 (17 / 121) |
| | on | 115 (4 / 42) | 230 (7 / 100) | 281 (17 / 114) | 281 (17 / 114) |
| | on_bel256 | 115 (4 / 42) | 198 (7 / 68) | 235 (17 / 68) | 235 (17 / 68) |
| east highroad (1000, 460) looking W | on | 100 (6 / 42) | 136 (10 / 62) | 252 (16 / 110) | 257 (21 / 110) |
| | on_bel256 | 100 (6 / 42) | 128 (10 / 54) | 206 (16 / 64) | 211 (21 / 64) |

- **The far ground and ring cost 3 to 6 calls at 400 m and at most 21 at any distance**: one per page whose box
  meets the view (24 pages) plus the ring. From the town it is 9 to 13; 21 is the whole valley seen from its east
  edge. Nothing else of the far country draws: no stand-ins, no per-block pieces.
- **What a longer view really costs is Belorgard seen from outside.** Its far trees have no end distance, so from
  the east highroad looking back all 16 regions x up to 5 species draw: far trees 42 -> 114 at (768, 367), and the
  town's craft, ground and water come with them (the frame 115 -> 281). **With the far plane past 800 m the
  Belorgard switch is worth 36 to 46 calls in those views** (281 -> 235, 244 -> 208, 252 -> 206). That is the case
  for turning it on, and the PC lead's decision to take with the longer view.
- The pages' far trees do not grow with the far plane beyond 480 m: a quad's far trees are kept only within
  416 m (`far_tree_m`) of a player. Past that the far ground carries the woods as a tint. Raising `far_tree_m`
  costs 5 calls a quad in view.

### The search

64 m points, 16 headings, eye 1.7 and 2.6 m, colour + shadow. Region off: 2,016 views from 64 points. Region on:
3,040 views from 96 points (Belorgard's 64 and 32 on a strip east to x 736), the pager stood at each.

| | region off | region on |
|---|---|---|
| worst view | (224, 96) heading 292: 154 + 27 = **181** | (160, 160) heading 337: 182 + 30 = **212** |
| next | (32, 224) heading 337: 141 + 37 = 178; (160, 160) heading 315: 147 + 30 = 177 | (96, 224) heading 337: 177 + 32 = 209; (160, 96) heading 270: 188 + 20 = 208 |
| Belorgard views toward the town (488) | 108-181, median 148 | 155-212, median 184 |
| of them over 350 with +114 (HUD, hero) | 0 | 0 |
| with the town's median overhead (+185) | 62 | **460** |
| with its largest (+246) | 488 | 488 |
| views from the country east (1,024) | - | 100-200, median 138; the worst + 114 = 314 |

- **Budget, honestly: with the region on, the views across the town are over 350 by the model** whenever the town's
  life costs what the PC measured at x 160-320 looking west (+178 to +210): 184 + 185 = 369 at the median, 212 + 185
  = 397 at the worst. Out in the country every view is under (at most 200 + 114 = 314). Region off, the picture is
  the spike's (worst 181, was 178).
- The overheads are the spike's calibration, taken with one page and before two integrations; they need taking
  again on the PC (section 9).
- In the worst region-on views far trees are 53-73, ground 38-46 (the pages' blocks add 6-13 ground meshes),
  buildings 23-27, near trees 7-20, shadows 20-38. "other 14" at (160, 96) heading 270 is new since the spike and
  was not looked into (it came with integration, not with this lane).

## 7. Undergrowth as instances: a switch, off

`RegionPager.under_instanced = true` makes a block's thickets, rocks and deadfall a MultiMesh per variant
(`Under_<variant>`, same 150 m + 91 m range and fade as the merged mesh).

| | merged (default) | instanced |
|---|---|---|
| draw calls, the 28 views of section 6 | 0-6 of a view | the same in 18 views; **+2 to +10** in the 10 that look over open country (x 80 to 320 east: +2, +2, +5, +4; the east highroad: +8, +5, +6, +10, +5, +9) |
| undergrowth data over the 215 blocks the report loaded | 40,402,300 vertices: 187,900 a block, 3.0 M a page | 7,982 instances: 37 a block at 48 bytes, plus each variant's mesh once |
| video memory | 6.4 MB a block, about 100 MB a page, at the 34 bytes a vertex PAGING.md's figures imply (calculated; the PC measured 170 MB on the spike's wooded page) | a few kB a block (calculated) |

It is off because the budget is already broken in the calculated views with the region on (section 6): the brief's
rule was to turn it on only if it stays inside 350. The cost is real and small where the town is in view (0) and
largest on the open road (+10 at (768, 367) looking west: 115 -> 125 colour). **The saving is about a third of a
page's video memory. For the PC lead to decide**; if video memory matters more than 10 calls in open country, turn
it on: nothing else changes. Not measured: the instanced path's frame time and its fade (the merged mesh fades as
one; a MultiMesh fades the same way by its range).

## 8. What else changed in cost

- **Far-tree quads are a second scatter of the same ground.** A quad job runs the flora scatter over its four
  blocks (on a worker, low priority): 636 to 1,411 ms for the slowest of 63 jobs in each of five runs on this shared
  4-core box; the blocks scatter again for their near trees and collision. One quad job at a time. Sharing the
  scatter between a quad and its blocks would halve that; not done.
- **Far ground: 24 meshes, 727,964 vertices, about 37 MB** of vertex and index data (calculated: 48 + 6 bytes a
  vertex), built once after the valley on low-priority workers: 43 to 65 ms a page with the native design kernel,
  330 to 400 ms from GDScript; all 24 are in the tree about a second after the build on this box. One enters a frame.
- The per-block stand-ins and their 16 main-thread steps a page are gone.

## 9. For a person with a GPU

1. The frame, region on, at the model's worst views: (160, 160) heading 337 and (96, 224) heading 337 (toward the
   town from the south-east), and the crossroads looking east. Read the counter and `draw_breakdown.gd`. The model
   says world part 209-212 and 174; the frame is that plus HUD, hero and town life, which only the PC can split.
2. The ten highroad views again, region on, for a new calibration: the model's "with" column of section 6 (`on`)
   is what to compare with.
3. With the longer far plane: the east highroad at (768, 367) looking west, `REALM_FAR_TREES_256` off and on. The
   model says the colour pass falls by 46 at 1600 m. That, and whether Belorgard's trees show a seam where its
   256 m groups take over (240 to 330 m out), decides the switch.
4. `RegionPager.under_instanced` on and off, standing at (768, 367): video memory and the frame.
5. Still open from the spike: the ten views with the sun's shadows off, to calibrate the shadow estimate alone.

## 10. The settlement views: the far country's draw calls by source (2026-12-18)

The PC lead's census of Draunbrook (`hamlet_1`; `docs/prod/perf/README.md`, settlement_census at 1080p, High) put
the region pager's far tree tiles at 50-107 calls, its terrain blocks at 66-93, the sun's cascades at 100-120 and
the settlement's own content at 20-50, and asked for: the far-tree tiles merged or coarser, one mesh per page for
far terrain, no shadows from far tiles beyond their cascade; target under 350 in every settlement view.

### The counter by source

`draw_call_count.gd` `count()` now returns `by_source` (and `shadow_by_source` for the cascades), split as the
census splits a frame: `valley` (Belorgard's overworld and anything not the pager's), `far_trees` (a quad's
`FarTrees_*` MultiMeshes), `region_terrain` (a block's ground, steep tiles and water), `region_flora` (a block's
near trees, undergrowth, cover), `far_country` (the pages' far ground, the far ring, sites' stand-ins),
`settlement` (live sites' meshes and smoke) and `region_other` (bridges). It also follows `visibility_parent` (a node
is drawn only while its parent is hidden for being nearer than its begin, the engine's HLOD rule) and the pager's
`_casters` (shadows within `RegionPager.CASTER_M`).

`game/tools/perf/settlement_draw_calls.gd` counts every plan settlement of seed 1 with the region on: the
entrance, square and inn views of `settlement_photos.gd` and four level views from the centre (N, E, S, W), plus
the views of section 6, eye 1.7 m, FOV 62, 16:9. The pager stands at each view until every block within its load
distance, every quad of far trees, all far ground and every site of a live block are in; the overworld is given
the camera as its focus, as in the game (so `VoxelOverworld._cull_from_outside` hides Belorgard beyond 416 m when
the camera is off its page). Colour pass at far planes 1,200 m (the census) and 1,900 m (the game, High); the
sun's cascades as the engine culls them (High: 4 splits to 150 m, AtmosphereRig's sun in spring) at 12:00 and
21:00 (the moon, 12 degrees up). "Worst" is the largest colour pass + cascades over the two far planes and hours.

```
godot --headless --path game --script res://tools/perf/settlement_draw_calls.gd [-- configs=before,after] [only=hamlet_1] [extra=0] [fixed=0]
DRAW_CALL_JSON=<path> DRAW_CALL_DETAIL=1 ...   # every row as JSON; each view's split by source and category
```

About 8 minutes for both configurations on the cloud box. `test_draw_call_count.gd` runs the "after" views and
fails if any is at 350 or over (`DRAW_CALL_TEST_SETTLEMENTS=0` skips it).

**Why the census reads higher than this.** The census's estimate (`scene_census.gd`) checks only a node's
visibility range end, never its begin, so it counts a quad's far MultiMesh and its blocks' middle ones together
wherever both are in reach: its "region pager 316" at Draunbrook's entrance was measured at 224 by hiding the pager.
Its sun estimate fits a sphere round each split and keeps every caster laterally inside it; the engine's light-space
box (section 3) is tighter. The PC's real frame also holds the HUD, the hero and the settlement's people and animals,
none of which the headless build makes (section 4: about +114 away from the town).

### What changed (four switches on `RegionPager`, each false gives the way before)

| switch | what | why it is seamless |
|---|---|---|
| `far_tree_parent` | a block's middle-distance far trees (`<species>_far_b<k>`) take their quad's far MultiMesh (`<species>_far`) as `visibility_parent`: they draw only while the camera is nearer the quad's centre than the quad's begin | the quad's MultiMesh holds the very same trees with the same mesh (`test_region_far`: tree for tree). Where it draws, the middle ones were drawing the same triangles on top of it, so hiding them changes no pixel; where it does not draw, the middle ones keep their old ranges. The engine decides it per camera each frame (`RendererSceneCull::_visibility_cull`), so any number of players and cameras. The quad's MultiMesh enters the tree before its blocks' and leaves after them |
| `one_ground` | a block's ground is one mesh: its steep tiles (relief over 10 m) are no longer meshes of their own | the same tiles from the same mesher in one call (`mesh_tiles` over the block's four tiles, as the flat ones always were), same material. The steep tiles cast their shadow within 48 m of a player; now a block with a steep tile casts its whole ground within 48 m of its box (the flat tiles' steps are 0.25 m; a steep tile's own flats cast already). 1 to 4 sun calls more in some views (blocks, not tiles, near the camera) |
| `merge_bridges` | a bridge's 3 + 3 a pier boxes, each with its own StandardMaterial3D, are one mesh in vertex colours | the same boxes (BoxMesh arrays), normals and colours (sRGB vertex colour as the albedo, roughness 0.9): 12 calls to 1 at Draunbrook's crossings |
| `far_shadows` | a bridge or site part that casts does so only while a player is within `CASTER_M` = 240 m of its box (as Belorgard's craft within 60 m and steep tiles within 48 m) | every preset's directional shadow ends nearer (Ultra 220 m, fading from 176 m; High 150 m), so a caster turned off could reach a cascade only with a shadow over 20 m long into the fading edge. It matters at a low sun, when the light box reaches far toward it |

**One far-terrain mesh per page: not done, and why.** A block's ground is 252,000 vertices (0.25 m cells; 45 live
blocks hold 11.3 M at Draunbrook). A page's ground in one mesh at that detail would be 4 M vertices (about 130 MB) on
top of the blocks', which collision and streaming still need, for every page in reach. A page mesh's distance is
measured from its centre (up to 271 m from a block's), so it cannot hand over to the blocks by visibility range
without drawing both over a wide band. The page's own far ground (one mesh a page, 8 m cells, 1.5 m under) is
already what draws past the load ring, but it is not the same surface, so using it nearer would show. With
`one_ground` a block is 1 call (plus water where there is a mere), so the terrain of a view is 6 to 25 calls.

**Far trees: the floor.** A MultiMesh draws one species, so a view's far trees are species x (blocks in the middle
band + quads past it). Merging species into one mesh would bake 1,300-2,600 vertices a tree into a quad of
600-5,000 trees (millions of vertices a quad); a page-wide MultiMesh would need the middle band out to 696 m (its
centre is up to 271 m from a block's), more calls not fewer. `far_tree_parent` removes the band where both drew.

### Before and after, by source (calculated; colour pass at 1,200 m by source; cascades at 12:00 and 21:00)

"before" is the pager with all four switches off (the far country as on `eef96e2f` and integration `eaaf71f4`),
"after" as it stands. Region on, seed 1, High. Cells "a -> b" changed; one number did not.

| view | worst: before -> after | colour 1,200 m | far trees | region terrain | region flora | far country | settlement | other (bridges) | valley | sun 12 h | sun 21 h |
|---|---|---|---|---|---|---|---|---|---|---|---|
| hamlet_1 a_entrance | 196 -> **161** | 168 -> 133 | 55 -> 37 | 42 -> 25 | 57 | 8 | 5 | 0 | 1 | 17 | 28 |
| hamlet_1 b_square | 169 -> **141** | 148 -> 120 | 48 -> 30 | 32 -> 22 | 51 | 11 | 5 | 0 | 1 | 15 | 20 |
| hamlet_1 c_inn | 248 -> **221** | 216 -> 189 | 51 -> 32 | 31 -> 23 | 47 | 14 | 5 | 0 | 68 | 26 | 19 |
| hamlet_1 centre looking N (-z) | 178 -> **137** | 163 -> 122 | 51 -> 40 | 53 -> 23 | 49 | 4 | 5 | 0 | 1 | 15 | 11 |
| hamlet_1 centre looking E (+x) | 170 -> **141** | 150 -> 121 | 49 -> 31 | 35 -> 24 | 51 | 9 | 5 | 0 | 1 | 15 | 20 |
| hamlet_1 centre looking S (+z) | 241 -> **214** | 218 -> 191 | 52 -> 33 | 32 -> 24 | 47 | 14 | 5 | 0 | 68 | 17 | 12 |
| hamlet_1 centre looking W (-x) | 164 -> **136** | 149 -> 121 | 52 -> 41 | 38 -> 21 | 42 | 10 | 5 | 0 | 2 | 15 | 15 |
| hamlet_2 a_entrance | 186 -> **146** | 154 -> 114 | 58 -> 42 | 42 -> 18 | 39 | 5 | 9 | 0 | 1 | 32 | 29 |
| hamlet_2 b_square | 265 -> **235** | 227 -> 199 | 45 -> 35 | 34 -> 16 | 47 | 13 | 6 | 0 | 82 | 18 | 34 -> 32 |
| hamlet_2 c_inn | 267 -> **240** | 217 -> 194 | 46 -> 34 | 28 -> 17 | 46 | 12 | 7 | 0 | 78 | 21 | 44 -> 40 |
| hamlet_2 centre looking N (-z) | 176 -> **138** | 148 -> 112 | 59 -> 40 | 36 -> 19 | 36 | 7 | 9 | 0 | 1 | 28 -> 26 | 21 -> 20 |
| hamlet_2 centre looking E (+x) | 261 -> **233** | 222 -> 197 | 50 -> 37 | 29 -> 17 | 45 | 12 | 6 | 0 | 80 | 12 | 33 -> 30 |
| hamlet_2 centre looking S (+z) | 215 -> **191** | 195 -> 171 | 49 -> 47 | 41 -> 19 | 54 | 13 | 5 | 0 | 33 | 20 | 15 |
| hamlet_2 centre looking W (-x) | 206 -> **153** | 182 -> 132 | 64 -> 54 | 59 -> 19 | 44 | 6 | 8 | 0 | 1 | 21 -> 18 | 24 -> 21 |
| hamlet_3 a_entrance | 159 -> **124** | 139 -> 104 | 44 -> 28 | 41 -> 22 | 38 | 7 | 8 | 0 | 1 | 20 | 19 |
| hamlet_3 b_square | 169 -> **143** | 149 -> 123 | 55 -> 40 | 32 -> 21 | 50 | 5 | 6 | 0 | 1 | 20 | 17 |
| hamlet_3 c_inn | 281 -> **227** | 240 -> 198 | 51 -> 36 | 37 -> 21 | 39 | 11 | 10 | 12 -> 1 | 80 | 35 -> 23 | 27 -> 16 |
| hamlet_3 centre looking N (-z) | 278 -> **218** | 232 -> 188 | 47 -> 30 | 35 -> 19 | 34 | 11 | 10 | 12 -> 1 | 83 | 40 -> 24 | 27 -> 16 |
| hamlet_3 centre looking E (+x) | 173 -> **130** | 136 -> 104 | 33 -> 19 | 34 -> 16 | 32 | 12 | 6 | 0 | 19 | 15 | 36 -> 25 |
| hamlet_3 centre looking S (+z) | 169 -> **136** | 152 -> 119 | 49 -> 32 | 39 -> 23 | 51 | 6 | 6 | 0 | 1 | 17 | 11 |
| hamlet_3 centre looking W (-x) | 188 -> **160** | 167 -> 145 | 72 -> 50 | 25 | 53 | 8 | 8 | 0 | 1 | 21 -> 15 | 15 |
| crossroads looking N (-z) | 185 -> **161** | 165 -> 141 | 43 -> 30 | 26 -> 15 | 0 | 13 | 0 | 0 | 83 | 20 | 14 |
| crossroads looking NE | 175 -> **150** | 150 -> 125 | 41 -> 23 | 22 -> 15 | 0 | 9 | 0 | 0 | 78 | 20 | 25 |
| crossroads looking E (+x) | 193 -> **166** | 169 -> 142 | 44 -> 29 | 24 -> 12 | 0 | 14 | 0 | 0 | 87 | 16 | 24 |
| crossroads looking SE | 177 -> **147** | 153 -> 123 | 32 -> 21 | 32 -> 13 | 0 | 10 | 0 | 0 | 79 | 22 | 24 |
| crossroads looking S (+z) | 203 -> **165** | 183 -> 145 | 37 -> 28 | 35 -> 17 | 0 | 13 | 0 | 12 -> 1 | 86 | 20 | 15 |
| crossroads looking SW | 196 -> **155** | 176 -> 135 | 39 -> 25 | 34 -> 18 | 0 | 9 | 0 | 12 -> 1 | 82 | 18 | 20 |
| crossroads looking W (-x) | 182 -> **149** | 166 -> 133 | 43 -> 28 | 32 -> 14 | 0 | 13 | 0 | 0 | 78 | 15 | 16 |
| crossroads looking NW | 179 -> **146** | 158 -> 125 | 42 -> 25 | 32 -> 16 | 0 | 9 | 0 | 0 | 75 | 21 | 21 |
| east border (x 248) looking at the town | 231 -> **219** | 215 -> 202 | 22 -> 19 | 20 -> 10 | 6 | 13 | 0 | 0 | 154 | 16 | 16 -> 17 |
| west border (x -248) looking at the town | 232 -> **223** | 192 -> 183 | 20 -> 18 | 15 -> 8 | 0 | 14 | 0 | 0 | 143 | 24 | 40 |
| north border (z -248) looking at the town | 220 -> **214** | 193 -> 185 | 17 | 14 -> 6 | 0 | 13 | 0 | 0 | 149 | 27 -> 29 | 17 -> 18 |
| south border (z 248) looking at the town | 220 -> **212** | 190 -> 181 | 17 -> 16 | 16 -> 8 | 0 | 14 | 0 | 0 | 143 | 30 -> 31 | 22 -> 23 |
| east highroad x 512 looking E | 163 -> **118** | 142 -> 97 | 51 -> 33 | 46 -> 19 | 33 | 6 | 5 | 0 | 1 | 14 -> 15 | 21 |
| east highroad x 512 looking W | 213 -> **182** | 196 -> 164 | 39 -> 24 | 31 -> 14 | 26 | 12 | 0 | 0 | 88 | 12 -> 13 | 12 -> 13 |
| east highroad x 768 looking E | 153 -> **104** | 128 -> 75 | 36 -> 22 | 58 -> 19 | 30 | 3 | 0 | 0 | 1 | 15 -> 17 | 25 -> 29 |
| east highroad x 768 looking W | 240 -> **197** | 216 -> 170 | 48 -> 32 | 51 -> 21 | 38 | 12 | 0 | 0 | 67 | 18 -> 21 | 18 -> 21 |
| east highroad x 1000 looking E | 102 -> **67** | 78 -> 51 | 14 -> 8 | 30 -> 9 | 31 | 2 | 0 | 0 | 1 | 19 -> 13 | 24 -> 16 |
| east highroad x 1000 looking W | 211 -> **187** | 188 -> 166 | 44 -> 31 | 29 -> 20 | 35 | 11 | 2 | 0 | 67 | 12 -> 10 | 12 -> 10 |

- **Every settlement view is under 350, before and after; the worst is now 240** (`hamlet_2 c_inn`, was 267; all
  views: 281 -> 240). Over the 21 settlement views: far trees 33-72 -> 19-54 (-29 % in all), region terrain
  25-59 -> 16-25, bridges 12 -> 1 and their shadows 12-18 -> 1-2; flora, far country, the settlement's own sites
  and Belorgard unchanged.
- The colour pass at 1,900 m is within 11 calls of 1,200 m in every view (nothing of the pager is drawn past 480 m
  but far ground; Belorgard past 416 m is hidden from another page).
- The largest source left in the inn and square views of hamlets 1 to 3 is Belorgard behind them (19 to 83 calls
  within 416 m of the camera), then the region's near flora (32 to 57: near trees, undergrowth, cover).
- Add the PC's overhead (HUD, hero, people: section 4, and 12 to 41 for Draunbrook's people and animals) to compare
  with the PC's frame.

### For the PC: the views to photograph and count

Seed 1, `REALM_REGION=1`, High, 1920x1080, a free camera at the eye position (1.7 m over the ground), looking at the
target 2 m over its ground (the level views: horizontally), FOV 62. Each with the switches as shipped (on) and, to
see the change, with `RegionPager.far_tree_parent / one_ground / far_shadows / merge_bridges = false`; at 12:00 and
21:00. Compare the frames for any seam or pop: far trees between 150 and 500 m, steep ground, bridges.

| view | eye (x, y, z) | looking at (x, z) | model after (before) |
|---|---|---|---|
| Draunbrook (hamlet_1) entrance | (27.0, 19.4, -691.0) | (60, -700) | 161 (196) |
| Draunbrook inn | (76.5, 19.5, -697.8) | (76.5, -688.8) | 221 (248) |
| Draunbrook centre looking N | (60.0, 19.5, -700.0) | (60, -750), level | 137 (178) |
| hamlet_2 inn | (-490.6, 13.9, -317.0) | (-481.6, -317) | 240 (267) |
| hamlet_2 centre looking W | (-480.0, 13.9, -300.0) | (-530, -300), level | 153 (206) |
| hamlet_3 inn (a bridge in view) | (-199.5, -0.3, 568.5) | (-199.5, 559.5) | 227 (281) |
| hamlet_3 centre looking N | (-180.0, -0.3, 560.0) | (-180, 510), level | 218 (278) |
