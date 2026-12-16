# WS9: draw calls of the hamlet, inn and dungeon scenes and the valley's waypost (headless part)

Branch `claude/slice-ws9`, continued in the cloud from the PC lead's paused WIP (`f99ff5f`). Plan: WS9 and R26 in
`VERTICAL_SLICE_PLAN.md`; numbers: `docs/visual-audit/BASELINE.md:116-118, :140-145`.

**Everything below the "census" heading is a headless PROXY.** Godot `--headless` has no renderer, so no draw call is
counted here. The census counts what the renderer is given (visible geometry, mesh surfaces, the surfaces of shadow
casters, materials) and models Forward+'s count for the start view (`scene_census.estimate`: one call per surface in
view, plus one per sun split / omni face / spot a caster falls in). The gate stays the windowed `perf_budget`
(<= 350 draw calls, >= 60 FPS 1% low at 1920x1080 High), owed to the PC below.

## What was built

- `game/world/prop_baker.gd` + `game/world/baked_prop.gdshader` (moved from `world/hamlet/`): merges a prop's plain
  box MeshInstance3Ds into one mesh per moving part, one shared material. Each vertex carries its box's own material:
  albedo (sRGB, exact), roughness, metallic, specular, emission. Same props, same colours and materials, merged, not
  removed. `bake_owned(root, holder)` leaves alone every node, material and mesh the building script holds in a
  variable (it may hide, turn, recolour or light them); a held Node3D stays its own pivot (legs, arms, lids, dials).
- Baked: the hamlet's stations and fair (WIP, now via `bake_owned`), the inn's hearth stations and patron/gear
  stations, the dungeon's alchemy alcove, hazards warden and reliquary altar, and the realm-travel waypost (now one
  surface with each box's exact material instead of e3ff8a9's two surfaces with one roughness/metallic for all).
- Voxel meshes in bigger tiles, collision unchanged: hamlet 256-voxel (16 m) visual tiles (WIP); dungeon and inn
  `dungeon.gd` `_build_meshes_tiled` (16 m visual tiles via `build_mesh`; collision still per 64-voxel chunk via
  `build_collision`, the same faces and shape count as `build_chunks`). `visual_chunk_voxels <= chunk_size` restores
  the old path.
- Headless tests: `tests/ws9/test_ws9_prop_baker.gd` (18 checks) and `tests/ws9/test_ws9_census_{hamlet,inn,dungeon,
  valley}.gd` on `tests/ws9/ws9_census_case.gd`. Each census mounts the waypost as the launcher does (the route_perf
  rows include it); the valley one also builds a visual twin of the Hollowbone Barrow's WS8 occupant faction (headless
  boots the valley without visuals). Registered in the core list.
- `draw_breakdown.census()` extended (surfaces, shadow surfaces, materials, baked parts, unmerged box leaves).

## Review of the WIP (`f99ff5f`) and what was fixed

- Albedo was stored as linear colour in the 8-bit vertex colour: dark colours lost precision (sRGB 0.1 came back as
  ~0.108). Now sRGB is stored and the shader converts, as StandardMaterial3D's albedo uniform does.
- A mirrored part (negative scale) kept its winding, so it would draw inside out. Fixed and tested (the winding test
  fails 12/12 triangles without the fix).
- Groups merged across different render layers / GI modes (took the first part's); specular was dropped; a scripted
  node's children were merged (the script may own them); materials with rim, clearcoat, non-Burley diffuse, blend
  modes etc. were baked as plain. All fixed.
- The WIP faded baked props out at 70-120 m "where the fog has them": the hamlet's fog density is 0.0018, so at 90 m
  the fog is only 15%; props would visibly pop. Removed (the option stays, off).
- `test_wave7_hamlet_stations` W7H-06 and `test_wave9_hamlet_events` count "visual parts" by MeshInstance3D; the WIP
  bake would have dropped them under their floors (60, 90). They now count a baked mesh as the parts it merged
  (meta `baked_parts`), which keeps the gate's meaning.
- The WIP had no `.uid` files for its new scripts and an unmapped writer for docs/SAVES.md (`scene_census.gd`); both
  added. Dead code in `route_perf._scene_experiments` and `scene_census.estimate` removed.

## Census, before (integration 799aa17) and after (this branch)

Start view = the local player's eye (or the scene camera) as each scene starts, 70 deg FOV, 1920x1080.

| Scene | Start-view estimate | Worst of 8 headings | Mesh surfaces | Shadow-caster surfaces | Geometry nodes | Materials | Box parts merged |
|---|---|---|---|---|---|---|---|
| Hamlet | 6998 -> 881 | 6998 -> 934 | 1723 -> 214 | 1715 -> 206 | 1039 -> 149 | 111 -> 6 | 455 |
| Inn | 3007 -> 1233 | 3007 -> 1233 | 861 -> 474 | 707 -> 320 | 727 -> 426 | 81 -> 13 | 282 |
| Dungeon | 3172 -> 859 | 3172 -> 877 | 1025 -> 580 | 841 -> 395 | 913 -> 563 | 128 -> 59 | 351 |
| Valley square (headless: no world visuals) | 22 -> 19 | 28 -> 25 | 22 -> 21 | 13 -> 12 | 21 -> 21 | 4 -> 3 | 76 |
| Waypost alone (in every scene) | | | 10 -> 9 (1 mesh + 8 labels) | 2 -> 1 | | 2 -> 1 | 76 |
| Barrow faction twin (WS8) | | | 5 | 5 | 3 MultiMeshes, 8 instances | | |

Calibration of the proxy against the windowed BASELINE (before): hamlet 6998 vs 9438 measured, inn 3007 vs 2503,
dungeon 3172 vs 2376. The model is off by -26% to +33% per scene, so the after numbers say "about 4-8x fewer", not
"within 350". Scaled by those ratios the after numbers suggest roughly hamlet ~1200, inn ~1030, dungeon ~640 windowed:
still over 350. What is left (start view, after):
- Hamlet: the voxel tiles (445; two surfaces each, every tile in all 4 sun splits), then ~30 resident rigs at 8-10
  each. Next levers: the sun's split setup (BASELINE:140-145) and single-mesh rigs; both change the look or shared
  rig code and need the PC's eyes.
- Inn: the live MatterRegion meshes (`MatterView`, 584; they rebuild as voxels burn, so not tiled here), voxel tiles
  (350), rats (112), the player rig.
- Dungeon: voxel tiles (435; 4 shadowed omnis and 2 shadowed spots), rats (84), dust MultiMeshes.
- The vault HUD (WS8) and every HUD are 2D canvas items: the 3D census does not count them.
- The hamlet's 16,215 "confetti" voxels are inside the voxel tile meshes: they cost triangles, not draw calls. They
  were not removed (the hamlet's look is the target, BASELINE:117).

## Decisions (one line each)

- The baker lives in `world/` (used by hamlet, inn, dungeon and ui), not `world/hamlet/`.
- `bake_owned` everywhere instead of hand-listed keeps: a script reference makes a part safe automatically.
- No distance fade on baked props (look first); no shadow changes (look; owed to the PC as an experiment).
- Dungeon visual tile 256 voxels like the hamlet's; collision chunks untouched (fall-through protection unchanged).
- Inn MatterRegion meshes untouched (they rebuild on fire; a bigger tile makes each rebuild costlier).
- Census tests mount the waypost (the windowed rows travel through the launcher, which mounts it everywhere).
- Budgets are the measured after values plus ~10%; `min_baked_parts` makes "merged, not removed" a gate.
- `docs/FORK_DRIFT.md` is not committed (the PC lead regenerates it at each merge; `dungeon.gd` has spike copies).

## Edits to shared files

- `game/scenes/dungeon/dungeon.gd`: `_build_meshes` (split into the old path and `_build_meshes_tiled`), new helpers
  `_build_meshes_tiled`, `_xz_tiles`, `_dungeon_chunk_body`, const `VISUAL_CHUNK` + var `visual_chunk_voxels`
  after `const CACHE`. WS8's `_ready` / HUD edits untouched (merged cleanly).
- `game/scenes/dungeon/dungeon_{alchemy_alcove,hazards_warden,reliquary_bridge}.gd`: one `bake_owned` line at the end
  of `_build_3d_sanctuary_props`, `_build_3d_world_props`, `_build_3d_altar`, plus a `PropBakerT` const.
- `game/scenes/inn/inn_{hearth_activities,patron_tales_and_gear}.gd`: one line in `build_stations` + const.
- `game/scenes/hamlet/hamlet_{activity_stations,living_events}.gd`: the WIP's bake calls (now `bake_owned`).
- `game/ui/realm_travel_waypost_3d.gd`: `_bake_boxes` now calls the baker; `_local_to` removed (unused).
- `game/tools/visual_audit/route_perf.gd` (also edited by overhaul-ai and ws4-clock): the WIP's `scenes_only=1`,
  `only=`, `experiments=1` flags in `_initialize`, `_run`, `_other_scenes`, new `_calls_now`, `_scene_experiments`,
  `_orbit`. The 799aa17 merge conflict (ws4's `rollover=0` beside them) was resolved keeping both.
- `game/tools/visual_audit/draw_breakdown.gd`: `_tidy`, `measure(depth)`, `census`, `time_groups` (WIP + extended).
- `game/tests/wave7_hamlet/test_wave7_hamlet_stations.gd`, `game/tests/wave9_hamlet_events/test_wave9_hamlet_events.gd`:
  `_count_mesh_instances` counts baked parts.
- `docs/SAVES.md`: one `none:tooling` row for `scene_census.gd`. `tools/ci/run_godot_headless_ci.ps1`: 5 core rows.

## Gates

GATES_PLACEHOLDER

## Owed to the PC (windowed, 1920x1080, High preset, vsync off, nothing else running)

1. The perf_budget gate per scene (<= 350 draw calls, >= 60 FPS 1% low):
   `godot --path game --script res://tests/overhaul_checks/perf_probe.gd -- scene=hamlet out=<dir>/perf_hamlet.json`
   and the same with `scene=inn`, `scene=dungeon`, `scene=valley`; then
   `python3 tools/overhaul_checks/run_checks.py --probe-dir <dir> --strict --require-probes`.
2. The route rows through the launcher (as BASELINE measured them), with the shadow experiments and the orbit row:
   `godot --path game --script res://tools/visual_audit/route_perf.gd -- out=<dir> --saves-root=<dir>/saves --prefs-dir=<dir>/prefs scenes_only=1 breakdown=1 experiments=1`
   (one scene: add `only=hamlet`). Expected: draw calls well under BASELINE's 9438 / 2503 / 2376; record p50 / max.
3. The valley square with the waypost (it was 395 of 673): `route_perf.gd -- out=<dir> --saves-root=... --prefs-dir=... scenes=0 rollover=0`
   (square row), and once with `hide=RealmTravelWaypost3D` for its share. Expected: waypost share <= ~15.
4. Frames (look unchanged; the bake must be invisible): shot 07 (Belorgard square, waypost in view, noon), shot 08
   (cottage and Flagon), x77 scene frames (`x77_scene_hamlet`, `x77_scene_inn`, `x77_scene_dungeon`, written by
   route_perf in item 2). Compare with `docs/visual-audit/after/`: stall, notice board, anvil, hearth, archery butts,
   bunting, crier, goose and hound in the hamlet; the inn's hearth and patron stations; the alembic bench, font,
   lectern, braziers, traps, warden and reliquary altar in the dungeon; the waypost's lantern glow and brass. Colours,
   roughness and glow must match; no prop missing; the crier's legs, bell arm, the hound's legs and tail, the coffer
   lid, rune dials and sluice wheel still move.
5. Optional experiments (look changes, the PC decides): hamlet sun `directional_shadow_mode` 2 splits or a shorter
   `directional_shadow_max_distance`; dungeon `light_pool_shadow_slots` 4 -> 2; `HamletWorld.VIS_CHUNK` /
   `dungeon.VISUAL_CHUNK` 512.
