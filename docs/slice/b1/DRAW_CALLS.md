# B1: draw calls of Belorgard and the streamed page, calculated

A headless calculator of the draw calls a view costs, built because the cloud machines have no GPU. It counts what
Godot 4.8 Forward+ would draw from the scene itself, and it is calibrated against the PC's numbers in
`PAGING.md` section 2. Budget: 350 draw calls a frame.

- `game/tools/perf/draw_call_count.gd`: the counter (collect a scene once, then count any number of views).
- `game/tools/perf/draw_call_report.gd`: builds the valley with its visuals, region off and on, counts a fixed list
  of views and a coarse search, prints the tables below and writes JSON.
- `game/tools/perf/tests/test_draw_call_count.gd`: the counter's rules on small scenes, and a smoke run on the valley.

## 1. In short

- **What the page adds to a view is calculated to within 2 calls of the PC on all ten measured views** (east: +50,
  +54, +81, +97, +114 against the PC's +50, +53, +81, +97, +114; west: 0, 0, 0, 0, +28 against 0, -2, 0, 0, +28).
- **The absolute frame is not.** The model sees 16 to 146 calls where the PC counted 130 to 361. The difference is
  the same with and without the page (it does not depend on the page at all): 114 where the world is nearly empty,
  up to 246 with the town in view. It is what `ValleyWorld.build_valley` does not build and the model does not count:
  the HUD (the counter includes the 2D canvas), the hero, the residents and the rest of the living valley. Section 4.
- A distant block costs **ground 1 (plus 1 per steep 64 m tile), far trees 1 per species (5 in nearly every block),
  water 1 where there is a mere**: 6 to 10, usually 6 or 7. Between 150 m and about 250 m add 1 for its undergrowth.
- Far trees per 256 m instead of per 128 m saves **28 to 40 calls in every view that faces the page** (section 5).

## 2. How to run

```
# the test (synthetic rules + the valley, region off): 29 checks, about 40 s
godot --headless --path game --script res://tools/perf/tests/test_draw_call_count.gd
# the report, region off then on: about 60 s on the cloud box (valley builds 13-35 s each)
DRAW_CALL_JSON=/tmp/dc.json godot --headless --path game --script res://tools/perf/draw_call_report.gd
# only one of them
godot --headless --path game --script res://tools/perf/draw_call_report.gd -- region=0   # or region=1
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

`live_m = 416` counts the pager's blocks as live within the pager's own load distance of the camera and their
proxies as shown beyond it, whatever the tree holds; the search uses it over a valley with all 16 blocks live. On
the ten PC views it gives exactly what pointing the real pager at the camera and waiting gives.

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
far ring (`MountainHorizonVista2km` and the pager's proxies: every mesh the pager holds directly), buildings and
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
those 461 boxes from the overworld's own records (`_tree_hash` for trees by 128 m region and species,
`ground_layer` for cover by 64 m tile and variant) and uses one only when it holds as many instances as the
MultiMesh: all 461 match, 0 are left without a box.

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
