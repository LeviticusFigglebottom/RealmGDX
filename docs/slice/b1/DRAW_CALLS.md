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

## 5. Facts for the next task (calculated, not implemented)

All colour-pass draws from the model (region on, the pager's 416 m rule). "On the PC" applies the model's change
to the PC's measured total for the same view, which is right as far as the differences are (section 4).

### What a block costs

From the five highroad views looking east (`by_block_cat` in the JSON). Distance is from the camera to the block's
centre; the visibility ranges measure from the centre of each MultiMesh's or mesh's own box.

| distance | ground | far trees | near trees | undergrowth | cover | water | a block, total |
|---|---|---|---|---|---|---|---|
| beyond about 250 m | 1, +1 per steep 64 m tile (up to 4) | 1 per species: 5 (3 in one block) | 0 | 0 | 0 | 1 with a mere | **6-10, usually 6-7** |
| 150 to about 250 m | same | 5 | 0 | 1 | 0 | same | 7-8 |
| under 150 m | same | 0-5 (a species' box centre still beyond 150 m) | 1 per species, up to 5 | 1 | 3-10 within 76 m (per 64 m tile and variant) | same | 8-18 |
| not live (beyond 416 m) | | | | | | | 1 (its proxy) |

The far trees of the visible distant blocks are the five species almost everywhere: at x 0 looking east the page
shows 38 far-tree calls from 8 blocks (oak_a 8, oak_b 8, birch_a 8, pine_a 7, pine_b 7 over the whole view, Belorgard
included). Of a facing view's page calls, ground is 12-22, undergrowth 0-6, water 0-3.

### Far trees per 256 m, undergrowth as MultiMeshes, the far ring as one mesh

| view (region on) | now | far trees per 256 m everywhere (far: now -> then) | only the page's per 256 m | undergrowth one MultiMesh per variant per block | far ring one mesh | far trees per 256 m + ring |
|---|---|---|---|---|---|---|
| highroad x 0 east | 126 | 90 (56 -> 20) | 98 (38 -> 10) | 136 (5 -> 15) | 126 | 90 |
| highroad x 80 east | 113 | 79 (52 -> 18) | 83 (40 -> 10) | 123 (5 -> 15) | 113 | 79 |
| highroad x 160 east | 118 | 78 (60 -> 20) | 78 (60 -> 20) | 128 (5 -> 15) | 118 | 78 |
| highroad x 240 east | 111 | 80 (51 -> 20) | 80 (51 -> 20) | 121 (5 -> 15) | 109 (3 -> 1) | 78 |
| highroad x 320 east | 115 | 80 (54 -> 19) | 80 (54 -> 19) | 126 (6 -> 17) | 115 | 80 |
| crossroads looking E | 135 | 91 (64 -> 20) | 107 (38 -> 10) | 145 | 135 | 91 |
| highroad x 80 west | 100 | 81 (29 -> 10) | 100 | 109 | 100 | 81 |
| highroad x 160 west | 127 | 106 (37 -> 16) | 127 | 139 | 127 | 106 |
| highroad x 240 west | 127 | 99 (48 -> 20) | 127 | 137 | 127 | 99 |
| highroad x 320 west | 133 | 104 (49 -> 20) | 133 | 143 | 133 | 104 |
| worst toward the town, (32, 224) heading 22 | 164 | 126 (66 -> 28) | 154 (20 -> 10) | 174 | 161 (4 -> 1) | 123 |

The same changes on the PC's measured totals:

| view | PC now | far trees per 256 m | only the page's | far trees + ring |
|---|---|---|---|---|
| x 0 east | 350 | **314** | 322 | 314 |
| x 80 east | 283 | 249 | 253 | 249 |
| x 160 east | 256 | 216 | 216 | 216 |
| x 240 east | 239 | 208 | 208 | 206 |
| x 320 east | 244 | 209 | 209 | 209 |
| x 80 west | 359 | **340** | 359 | 340 |
| x 160 west | 354 | **333** | 354 | 333 |
| x 240 west | 328 | 300 | 328 | 300 |
| x 320 west | 324 | 295 | 324 | 295 |

- **Far trees per species per 256 m** (four 128 m MultiMeshes of a species become one) brings every measured view under
  350, Belorgard's two over-budget town views included, but only if Belorgard's own far trees are regrouped too;
  the page's alone leave those two at 359 and 354. It saves 28-40 calls in a facing view. A 256 m far-tree
  MultiMesh would be drawn whenever any of its four would be; the count assumes that. Its visibility range would
  then measure from the 256 m group's centre: a group whose centre is within 150 m of the camera would not draw
  its far trees at all, so near trees must cover that ring (or the near/far switch move to the 128 m pieces).
- **Undergrowth as one MultiMesh per variant per block costs more calls, not fewer**: each block holds 2-3 variants
  (`undergrowth_variant_draws`: every page block and every Belorgard region has 2 or 3), so a block's 1 call becomes 2-3
  and a view's 4-6 become 11-18 (+7 to +12). It is worth doing for video memory (PAGING.md section 6, item 5), not
  for draw calls, and only if its range keeps it to the same 150-250 m.
- **The far ring is already one mesh** (`MountainHorizonVista2km`, 1 call). What is not one mesh is the pager's proxies,
  one per block that is not live: 0 in most views, 2-3 where the view reaches past the live blocks (x 240 east, the
  north and south borders, the worst views). Folding them into the ring saves 0-3.

### Belorgard's own views back toward the town

The PC measured two over 350, both on the highroad looking west, both with the page shown or not (the page adds 0
to them):

| view | PC | model (colour + shadow) | largest categories in the model | not in the model (residual) |
|---|---|---|---|---|
| x 80 looking west | 359 / 361 | 115 (100 + 15) | far trees 29, ground 23, cover 21, buildings 13 | **244-246** |
| x 160 looking west | 354 / 354 | 144 (127 + 17) | far trees 37, ground 32, buildings 25, flora near 15 | **210** |
| x 240 looking west | 328 | 143 (127 + 16) | far trees 48, ground 27, buildings 25 | 185 |
| x 320 looking west | 324 (296 without the page) | 146 (133 + 13) | far trees 49, ground 27, buildings 23 | 178 |

- **The largest part of these views is not the world.** In the two over budget, 210-246 of the 354-361 calls are what
  the model does not build: the HUD and the hero (about 114 anywhere) and 96-132 more with the town in view
  (residents, market, stations, carts and props of the living valley). Of the world, far trees are the largest
  category (29-49), then ground (23-32) and the town's craft cells (13-25).
- The search finds the town-facing views heavier than the two the PC measured: 488 eye-height views from 64 m points
  in Belorgard with the town within 45 degrees of the heading have a world part of 104-178 (median 145) with the region
  off and 104-200 (median 152) with it on (the page behind the town from the south-east). The heaviest are from the
  south rim, (32, 224) and (96, 224) looking north, and from (224, 96) looking west-north-west: 175-200, against 115
  and 144 for the PC's two. **With the median town residual (185) 38 of them pass 350 with the region off and 104 with it
  on; with the largest (246) nearly all do.** Their largest categories: far trees 47-70, ground 28-35, buildings
  23-29, cover 11-22, shadows 27-37. Far trees per 256 m takes 30-40 off each of them (e.g. 200 -> 162 at (32, 224)).
- Which residual applies to a view is not known without the PC: it depends on who is standing in the square. The
  next measurement to make is the PC's own breakdown at those views
  (`tools/visual_audit/draw_breakdown.gd`, `route_perf.gd breakdown=1`), which splits the residual into HUD, hero
  and town.

## 6. The views (region off / on)

Eye views: a player's eye 1.7 m over the ground (2.6 m mounted gives the same numbers to a call), looking level,
vertical FOV 62 (the first-person default; the third-person 52 of section 4 sees less). Colour pass, then the
estimated shadow passes per cascade.

| view | region off | region on (without the page) | shadow | largest |
|---|---|---|---|---|
| crossroads looking N | 79 | 83 (79) | 19 [5, 5, 5, 4] | ground 21, far trees 21, flora near 13 |
| crossroads looking NE | 74 | 113 (74) | 22 [5, 5, 6, 6] | far trees 45, ground 24, buildings 16 |
| crossroads looking E | 85 | 135 (85) | 12 [5, 4, 3, 0] | far trees 64, ground 25, buildings 18 |
| crossroads looking SE | 74 | 112 (74) | 22 [5, 5, 6, 6] | far trees 49, ground 21, buildings 17 |
| crossroads looking S | 83 | 89 (83) | 17 [4, 4, 5, 4] | far trees 29, ground 20, buildings 14 |
| crossroads looking SW | 76 | 76 (76) | 20 [4, 4, 6, 6] | ground 19, far trees 15, buildings 15 |
| crossroads looking W | 77 | 77 (77) | 12 [4, 4, 4, 0] | ground 20, far trees 19, flora near 11 |
| crossroads looking NW | 67 | 67 (67) | 18 [4, 4, 5, 5] | ground 19, far trees 16, buildings 10 |
| east border (x 248) to the town | 142 | 142 (142) | 15-16 | far trees 56, ground 31, buildings 27 |
| west border (x -248) to the town | 135 | 135 (135) | 21 | far trees 55, ground 32, buildings 26 |
| north border (z -248) to the town | 138 | 153 (138) | 19 | far trees 70, ground 31, buildings 27 |
| south border (z 248) to the town | 133 | 148 (133) | 28 | far trees 63, ground 32, buildings 25 |

The worst views of the search (64 m points, 16 headings, eye 1.7 and 2.6 m; ranked by colour + shadow):

| region | view | colour + shadow | largest |
|---|---|---|---|
| off | (224, 96) heading 292 (toward the town) | 151 + 27 = 178 | far trees 50, ground 32, buildings 26, cover 22 |
| off | (32, 224) heading 337 | 139 + 37 = 176 | far trees 47, ground 33, buildings 24 |
| off | (96, 224) heading 337 | 143 + 32 = 175 | far trees 50, ground 31, buildings 26 |
| off | (160, 160) heading 315 | 144 + 30 = 174 | far trees 43, buildings 29, ground 28, flora near 20 |
| off | (-96, 224) heading 22 | 137 + 35 = 172 | far trees 55, ground 31, buildings 25 |
| on | (32, 224) heading 22 | 164 + 36 = 200 | far trees 66, ground 30, buildings 26, cover 19 |
| on | (224, 224) heading 0 | 162 + 30 = 192 | far trees 79, ground 32, buildings 16 |
| on | (96, 224) heading 0 | 161 + 30 = 191 | far trees 68, ground 31, buildings 25 |
| on | (224, 224) heading 337 | 160 + 31 = 191 | far trees 70, ground 34, buildings 23 |
| on | (96, 160) heading 0 | 160 + 29 = 189 | far trees 55, ground 35, buildings 24, flora near 20 |

Headings: 0 = -z (north), 90 = +x (east). Every worst view looks across or toward the town from the south or east
rim: the town's craft and Belorgard's far trees together, with the page's far trees at the side when it is open.
On the PC these are the views to try first (add 114 to 246, section 4).

## 7. For a person with a GPU

1. Stand at (32, 224) and at (224, 96) on Belorgard's south and east rims, face the town (headings 337 and 292),
   region off and on: the model's heaviest town views (world part 175-200). Read the counter, and the breakdown
   (`draw_breakdown.gd`) to split the residual into HUD, hero and town life.
2. The ten highroad views again with the sun's shadows switched off: that separates the shadow estimate (section 3)
   from the rest of the residual.
3. After far trees go to 256 m: x 0 east should read about 314, x 80 west about 340, x 160 west about 333.
