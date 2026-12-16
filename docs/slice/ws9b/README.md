# WS9b: draw calls of the hamlet, inn and dungeon, round two (headless part)

Branch `claude/cloud-ws9b`: slice-ws9 (`1271294`) + integration, merged up to `f82d09c`. Plan: WS9 and R26 in
`VERTICAL_SLICE_PLAN.md`; numbers: `docs/visual-audit/BASELINE.md:116-118, :140-145`; round one:
`docs/slice/ws9/README.md`.

**The numbers below are the headless census, a PROXY.** Godot `--headless` has no renderer; the census models what
Forward+ is handed (`tools/visual_audit/scene_census.gd`). The gate stays the windowed `perf_budget` (<= 350 draw
calls, >= 60 FPS 1% low, 1920x1080 High), owed to the PC below.

## What was built (merged, not removed: same props, colours and moving parts)

- **Shadow soups** (`game/world/shadow_proxy.gd`). Visual voxel tiles stop casting. The solid voxels cast through the
  greedy face soup `VoxelVolume.build_collision` makes for the same cells (the collision chunks' own faces, reused):
  position-only, shadows-only, double-sided (`cull_disabled`), so the depth each light keeps is the nearest face
  of each solid whatever the winding. Hamlet: ~550k soup triangles cast where 11.7M visual triangles did.
- **Sway twins**: grass, leaves and hanging strands keep their moving shadows through a twin of the visual tile that
  shares its mesh (no copy), is SHADOWS_ONLY and overrides its solid and glow surfaces with an alpha material (an
  alpha surface never enters a shadow pass; a shadows-only instance never enters a camera pass).
- **Per-light caster sets** (`game/world/light_caster_sets.gd`): each shadowed light of the dungeon's/inn's LightPool
  gets its own soup (the collision chunks within its range) and its own sway caster (`build_mesh` of its reach on a
  worker, non-sway surfaces removed) on a private render layer via `Light3D.shadow_caster_mask`; the area soups and
  area twins sit on layer 20, which the pooled omnis leave out. Suns, spots and fire lights still see the area
  casters. Until a light's sway caster is built, that light keeps the area layer (same shadow, more calls).
  LightPool is untouched.
- **Inn region tiles** (`game/scenes/inn/inn_matter_view.gd`): the burnable MatterRegion (56 chunk columns, 58 meshes,
  ~580 calls) draws as 8 m tiles. A burning chunk marks its tile dirty; dirty tiles are rebuilt on worker threads
  from a snapshot of the region (`_clone`: same palette and baked sky; at bind three chunks are meshed from both
  and compared array for array, else the old per-chunk path is used), visual mesh and soup in one job, swapped in
  on the main thread. One batch in flight; the main thread only copies 7.5 MB of voxels per batch. Region soups are
  registered with the per-light sets (`add_box`/`set_faces`), so a burning beam's shadow updates too.
- **Rats in one draw** (`game/actors/critters/critter_rig.gd`): a critter's 14 parts fold into one rigidly skinned mesh
  (shared per model) driven by a RenderingServer skeleton, like VoxelRig. Same vertices, colours, material, poses.
- **Flame field** (`game/rendering/voxel_flame_field.gd`): every torch, candle and brazier flame of the dungeon in one
  MultiMesh (was one each, ~40 in view). Each flame still animates its own cubes; the field places them.
- **Held-material bake** (`prop_baker.bake_owned(..., merge_shared)`): parts left alone only because the script holds
  their material (it lights or recolours it) merge per material and keep that same material object.
- **Small shadows off** (lead's lever 3): hamlet residents' held items, brazier coals and ember bed, and in dungeon/inn
  props parts under ~25 cm across (`bake_owned(..., small_shadow_radius = 0.15)`: gems, phials, glyphs, dart tips).
- **Hamlet residents**: only the 5 nearest a player within 32 m cast (`game/world/hamlet/hamlet_shadow_casters.gd`),
  exactly the valley's rule (`ai/valley_residents.gd SHADOW_CASTERS := 5`), with 6 m / 2-rank hysteresis.
- **Tile sizes**: hamlet 32 m (`HamletWorld.VIS_CHUNK 512`, at most two built at once for peak memory), dungeon/inn
  32 m (`dungeon.VISUAL_CHUNK 512`). Collision unchanged (64-voxel chunks).
- **Census**: models SHADOWS_ONLY (no camera pass), alpha surfaces (no shadow pass) and `shadow_caster_mask`; prints
  passes per group and a main-pass ranking; new "in play" eye per scene (hamlet: the green; inn: the taproom floor
  facing the hearth; dungeon: the great hall under the shaft) with `estimate_in_play` and `estimate_in_play_worst`.
  Async casters are flushed before it measures.
- **Dungeon Ambience-bus checks** (see below).
- Tests: `game/tests/ws9/test_ws9b_casters.gd` (27 checks; in the core list) and lowered census budgets.

## Census: before (round one, b28b0e7) and after

Same estimator for both (the "before" re-measured on b28b0e7 with this branch's `scene_census.gd`/`draw_breakdown.gd`
and census cases). Start view / worst of 8 headings; in play / its worst heading.

| Scene | Start view | Worst heading | In play | In play, worst | Camera / sun / omni / spot (start) | Mesh surfaces | Shadow surfaces | Geometry | Materials |
|---|---|---|---|---|---|---|---|---|---|
| Hamlet before | 883 | 932 | 787 | 902 | 111 / 772 / 0 / 0 | 214 | 206 | 149 | 6 |
| Hamlet after | **251** | **293** | **205** | **270** | 78 / 173 / 0 / 0 | 140 | 44 | 135 | 8 |
| Inn before | 1233 | 1233 | 797 | 1261 | 301 / 0 / 914 / 18 | 474 | 320 | 426 | 13 |
| Inn after | **256** | **259** | **154** | **286** | 82 / 0 / 163 / 11 | 139 | 87 | 146 | 15 |
| Dungeon before | 858 | 876 | 925 | 925 | 252 / 0 / 581 / 25 | 579 | 394 | 562 | 59 |
| Dungeon after | **272** | **272** | **246** | **246** | 138 / 0 / 120 / 14 | 241 | 137 | 248 | 61 |

Baked parts: hamlet 455, inn 282, dungeon 351 -> 403. "Mesh surfaces" now counts camera-pass surfaces only (a
shadows-only soup adds none). Materials went up by 2-3: the soup, skip and flame-field materials (one each, shared).

**Scaled to the windowed counter** with round one's calibration (measured/estimated before WS9: hamlet 9438/6998 =
1.35, inn 2503/3007 = 0.83, dungeon 2376/3172 = 0.75): hamlet ~339 start (~395 worst heading), inn ~213 (~238 worst
in play), dungeon ~204 (~184 in play). So the inn and dungeon should be under 350 with margin; the hamlet is near
it. The calibration is crude (the model was off -26% to +33%); the windowed run decides.

What is left (start view): hamlet: ~20 stations, events and residents at 1 camera + 4 sun calls each, the 12 sway
twins (48 sun calls), the tiles (23 camera calls). Inn: the four pooled shadow lights x 6 faces (soup + sway each =
48), the player rig in those faces (30), the gallows vista and gibbet bones (34), doors. Dungeon: props in the
camera pass (138: altar, alembic bench, font, traps, sentinel; many are script-held parts that move or glow on
their own), door leaves in torch shadows (28), the per-light casters (48). Next levers (the PC decides, they change
the look): 2 sun splits or a shorter `directional_shadow_max_distance` in the hamlet; `light_pool_shadow_slots` 4 ->
2 in the dungeon; dual-paraboloid omni shadows; occluders for the main pass (not modelled by the census).

## Decisions (one line each)

- Exact shadows first: soups are the collision's own faces (no low-detail proxy), drawn double-sided.
- Sway keeps its shadows (twins), never folded into the static soup (it moves).
- Per-light sets instead of editing LightPool (shared), via `shadow_caster_mask` and layers 16-20 (11-12 are used).
- Inn snapshot is checked at bind for byte-identical meshing; on mismatch the per-chunk path stays (no look risk).
- Resident shadows: copy the valley's accepted rule (5 nearest) rather than invent a new one.
- Small-shadow cut-off 0.15 m bounding radius (a hand-sized prop); bigger props keep their shadows.
- Hamlet tiles 32 m, not 64 m: 64 m pushed the hamlet census to OOM (four quarter-hamlet builds at once).
- No visibility-range fades (fog 0.0018 cannot hide a pop at hamlet distances; the lead prefers occluders indoors).
- Census budgets: measured + ~10% (materials kept at the old budget where measured equal); `min_baked_parts` kept.
- `docs/FORK_DRIFT.md` not committed (lead regenerates; `dungeon.gd` has spike copies).

## The dungeon Ambience-bus failures (test_wave7_dungeon_reliquary 1D, test_wave10_dungeon_alcove 1F, test_wave8_dungeon_hazards 1F)

Cause: **not a leak and not headless-only.** The world HUD (`ui/world_hud_orchestrator.gd`, step 7) mounts a
`SpatialAcousticsDirector` in every world, on every platform; while it lives it keeps its own low-pass and reverb on
the Ambience bus (`_ensure_bus_effects`) and removes exactly those on teardown (`_remove_bus_effects`). The
in-world checks still expected the bare baseline (written before the director was mounted in dungeon worlds), so
they saw 2/0. The leak check after `return_to_menu()` (6A, unchanged) passes: the bus is back at its baseline.
Fix (tests only): the in-world check now expects `baseline + the live director's own effects` (`_director_bus_fx()`
counts the bus effects that are a live director's `_lpf_fx`/`_reverb_fx`), so any other effect, or a director
leaving more than its own, still fails it, on the PC as headless. The digests were not touched (6D only failed
because a check had failed). Results: reliquary 32/32, alcove 38/38, hazards 38/38; digests printed unchanged in
form (WAVE7 `47f89905...`, WAVE10 `545dcd46...`, WAVE8 `1ec731ad...`).

## Edits to shared files (by function)

- `game/scenes/dungeon/dungeon.gd`: `_build_meshes_tiled` (visual tiles cast off, sway twins on the area layer, soups
  always built), new `_build_shadow_soups`, `_flame` (flames join one field); consts/vars after `VISUAL_CHUNK`
  (`VISUAL_CHUNK` 256 -> 512, `shadow_area_voxels`, `light_caster_sets`, `_flame_field`, two preloads).
- `game/scenes/dungeon/dungeon_hazards_warden.gd`: `_build_single_brazier` (ember bed and coals cast none),
  `_build_3d_world_props` (bake line). `dungeon_alchemy_alcove.gd` `_build_3d_sanctuary_props`,
  `dungeon_reliquary_bridge.gd` `_build_3d_altar`: the bake line only.
- `game/scenes/inn/inn_evening.gd` `_build_matter_view`: two lines before `bind` (palette for the snapshot, caster
  sets). `inn_matter_view.gd`: `_set_voxel`, `_remesh_pending`, new `bind` override and tile helpers.
  `inn_hearth_activities.gd` / `inn_patron_tales_and_gear.gd` `build_stations`: the bake line.
- `game/scenes/hamlet/hamlet_demo.gd` `load_history`: one line after the residents spawn (+ a preload const).
  slice-ws3 edits other functions of this file (`_bind_world_hud_to_hamlet`, `_unhandled_input`): no overlap.
  `hamlet_activity_stations.gd` `build_stations`, `hamlet_living_events.gd` `build_events`: the bake line.
- `game/world/hamlet/hamlet_world.gd`: `build_visuals`, new `_build_shadow_soups`, `_chunk_faces`, consts.
  `hamlet_npc_actor.gd` `configure_resident`: the held item casts none.
- `game/actors/critters/critter_rig.gd` (whole file: `setup`, new `sync_skin`, `bone_transform`, `fold`);
  `game/rendering/voxel_flame.gd` (`_ready`, `_process`, three vars; default behaviour unchanged without a field);
  `game/world/prop_baker.gd` (`bake_owned` options, new `_bake_shared`, `_shared_material`, `_format_key`,
  `_merge_shared`, `small_shadows_off`).
- `game/tools/visual_audit/scene_census.gd` `estimate` and `draw_breakdown.gd` `census`, new `pass_surfaces`
  (`route_perf.gd` not touched: cloud-ws7b, polish-r4 and b-ws6b edit it).
- Tests: `test_wave7_dungeon_reliquary.gd`, `test_wave10_dungeon_alcove.gd`, `test_wave8_dungeon_hazards.gd` (new
  `_director_bus_fx`, the in-world checks 1D/1F); `tests/ws9/*` census cases; `tools/ci/run_godot_headless_ci.ps1`
  (one row: `test_ws9b_casters`).

## Gates

Linux headless, 4 shared cores, a 16 GB box shared by ~7 agents (peak RSS: hamlet census 4.0 GB, inn 3.0 GB; round
one's README gave ~3.8 GB for the hamlet). Final runs with `XDG_DATA_HOME=<worktree>/.xdg_data` (test isolation rule).

| Gate | Command | Result |
|---|---|---|
| Core headless list | `XDG_DATA_HOME=<worktree>/.xdg_data bash tools/ci/run_godot_headless_ci.sh -q --timeout 1800` | **72/72** (67 Godot + 5 Python; run in two parts after a runner time limit: 60, then the last 12 with `--only`; incl. all census rows and `test_ws9b_casters`) |
| Data tools | `bash tools/ci/data_tools_ci.sh` | 51/55. Failing: `fork_drift doc check` (expected, not committed); `save_audit tests` + `save_audit mapping` (SAVES.md row for `game/tools/visual_audit/ws2_flagon_frames.gd` "matches no entry point": file and SAVES.md identical to integration f82d09c); `release_pkg tests` (expects `input=122/122`; f82d09c changed the smoke script to 124). All pre-existing on integration, none in files this lane touches |
| Overhaul checks | `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only; `perf_budget` needs the PC) |
| WS9b unit | `godot --headless --path game --script res://tests/ws9/test_ws9b_casters.gd` | 27/27 |
| Prop baker | `... res://tests/ws9/test_ws9_prop_baker.gd` | 18/18 |
| Census | `... res://tests/ws9/test_ws9_census_<hamlet,inn,dungeon>.gd` | all budgets pass (numbers above) |
| Dungeon scene tests | reliquary / alcove / hazards | 32/32, 38/38, 38/38 (were 30/32, 36/38, 36/38) |
| Hamlet scene tests | `test_wave7_hamlet_stations` / `test_wave9_hamlet_events` / `test_hamlet_integration` | 30/30 / 36/36 / 61/61 |
| Dungeon scene tests (more) | `test_dungeon_polish_integrated` / `test_ws8_vault_hud` | 23/23 / 3/3 |
| Inn scene tests | `scenes/inn/tests/smoke` / `test_m2_fixes` / `test_followups` / `test_settle_arson` | smoke OK; m2_fixes 1 fail (a player dropped on seated Brannoc's head), followups 8/9 (F3 world prompt while paused), settle_arson 4/6 (settle / note_bricks ms limits): **identical on unmodified integration 190c29a** (same checks fail; the arson ones are CPU timings on the shared box). Not in any CI list |

Determinism: no golden digest changed.

## Owed to the PC (windowed, 1920x1080, High preset, vsync off, nothing else running)

1. perf_budget per scene (<= 350 draw calls, >= 60 FPS 1% low):
   `godot --path game --script res://tests/overhaul_checks/perf_probe.gd -- scene=hamlet out=<dir>/perf_hamlet.json`
   and `scene=inn`, `scene=dungeon`; then `python3 tools/overhaul_checks/run_checks.py --probe-dir <dir> --strict --require-probes`.
   Expected: inn ~210-240, dungeon ~180-210, hamlet ~340 (near the line; if over, try item 5).
2. Route rows through the launcher, with the breakdown:
   `godot --path game --script res://tools/visual_audit/route_perf.gd -- out=<dir> --saves-root=<dir>/saves --prefs-dir=<dir>/prefs scenes_only=1 breakdown=1`
   (one scene: `only=hamlet`). Record p50 / max draw calls and FPS min / 1% low against BASELINE 9438 / 2503 / 2376.
   Also note VRAM and the hamlet's frame time: main-pass culling is now per 32 m tile (more camera triangles),
   shadow triangles fell from ~66M to ~23M per frame.
3. In play: walk to the hamlet green, the inn taproom floor facing the hearth, and the dungeon's great hall under the
   shaft; record draw calls there and turning on the spot (the census "in play" eyes).
4. Frames, look unchanged (compare with `docs/visual-audit/after/`, x77 scene frames from item 2, shots 07 and 08):
   - Hamlet, noon, from the spawn road and from the green: every house, fence and tree shadow as before (soups);
     grass and leaf shadows still sway (twins); no light leaks along wall bases or under eaves; the 5 nearest
     residents cast, a resident walking away loses its shadow past ~32-38 m without flicker.
   - Inn, evening, taproom: torch and hearth shadows of walls, beams, tables and hanging herbs as before; set the
     guest-room door alight (the Flame) and watch: the burning voxels and their shadows update within ~0.2 s.
   - Dungeon, great hall and the brazier ring: torch shadows of pillars, doors and hanging strands as before (the
     strands' shadows move); rats run, legs and tails move; every torch/candle/brazier flame flickers and rises as
     before; braziers' coals glow when lit; the altar gems, glyphs and phials glow and animate.
5. Optional (look changes, the PC decides): hamlet sun 2 splits or `directional_shadow_max_distance` 120; dungeon
   `light_pool_shadow_slots` 4 -> 2; `HamletShadowCasters.NEAREST` 5 -> 3.
