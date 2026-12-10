# VoxelWorld: what `game/` needs to switch at M3

Date: 2026-12-10 (M2 native perf pass). Code: `gdx/src/voxel_world.{h,cpp}` (Godot class), `gdx/src/world/vw_core.{h,cpp}`
(engine-independent core, namespace `vw`). Design and measurements: `docs/M1_TRACK_V.md`. Tests: `gdx/tests/vw_tests.cpp`
(`unit`, `invariance`, `race`, and `focus`, which is new).

`VoxelVolume` stays the dense parity oracle and the M2 runtime. At M3, the streamed world moves to `VoxelWorld`. The
Bubble-scale systems (MatterSim, VoxelLiquid, VoxelConditions, builders, VoxelMover) keep working on dense
`VoxelVolume` windows that are cut out of the world and written back.

## 1. Switch checklist for `game/` (owned by the content and game tracks, not done here)

1. **Project setting:** `rendering/lights_and_shadows/tighter_shadow_caster_culling=false` in `game/project.godot`.
   See section 4. Without it, omni lights in rooms lose shadow casters and walls get lighter (+11 % measured).
2. **Collision winding.** `VoxelWorld` collision faces are wound correctly (clockwise from outside, Godot's front face).
   - Drop `backface_collision = true` for VoxelWorld shapes.
   - Keep it for `VoxelVolume.build_collision` and `build_chunks` shapes, which use the reference's inward winding.
   - `VoxelCollisionJob.start(..., reverse_winding=true)` gives outward faces from a `VoxelVolume` too.
   - Only for porting: `set_legacy_collision_winding(true)` reproduces the old inward faces.
3. **Materials are 16-bit global ids.**
   - `register_volume_palette(vol, true)` maps a 256-entry `VoxelPalette` onto global ids and returns the id map.
   - `set_material(id, color, sway, glow, surface)` defines ids directly.
   - Saves store global ids, so the registration order must be stable. A name/version table is still to do (M3).
4. **Streaming loop** (main thread, once per frame):
   ```gdscript
   world.set_focus_points(player_voxel_positions)   # every player (MULTIPLAYER_READY rule 5); set_focus(p) = one point
   for id in actors: world.set_actor(id, voxel_pos) # collision is built only near registered actors
   world.update()                                   # integrate worker results, schedule jobs, evict
   world.process_sky(1000)                          # time-sliced sky-on-change, µs
   for o in world.poll(3000, 64):                   # per-frame upload budget (µs, items)
       match o.op:
           "mesh": _set_section_mesh(o.section, o.mesh)        # o.mesh may be null = section became empty
           "collision": _set_section_shape(o.section, o.faces)  # PackedVector3Array, outward winding
           "collision_off": _drop_section_shape(o.section)
           "evict": _drop_section(o.section)                    # mesh and shape
   ```
   - One MeshInstance3D per non-empty 64³ section. Section `s` covers voxels `s*64 .. s*64+63`.
   - Mesh vertices are in world units: `set_mesh_params(scale, offset)` is applied by the worker.
5. **Terrain.** M3's `TerrainFn` (map-driven) replaces `set_terrain_heightfield` and implements
   `vw::TerrainFn::generate(sx, sy, sz, out)`.
   - It must be pure: no writes into neighbours.
   - Content that crosses section borders is evaluated per section from anchors whose bounding box overlaps it. See
     `HeightfieldTerrain` walls.
   - Prefab stamping of cottages and the like follows the same rule, or goes through `write_back_volume` (section 2) as
     logged edits.
6. **Edits.** `set_voxel` logs a delta, queues sky-on-change and remeshes the affected sections. Edits to columns that
   are not loaded are kept as deltas and applied when the column streams in.
   - `save_deltas()` / `load_deltas()` give the save format and the network delta (`VOXD` v1, documented in
     M1_TRACK_V §1). `load_deltas` validates before applying anything.
7. **Bubble systems on a window** (section 2): use `extract_volume`, then MatterSim, liquids and builders on the
   window, then `write_back_volume`.

## 2. API (Godot class `VoxelWorld`)

| Method | Use |
|---|---|
| `set_material(id, color, sway, glow, surface)`, `register_volume_palette(vol, dedupe=true) -> PackedInt32Array`, `get_material_count()` | material registry (65,536 ids; 0 = air) |
| `set_mesh_params(scale, offset)` | metres per voxel and offset applied to mesh and collision vertices |
| `configure_streaming(height_voxels, mesh_radius, collision_radius, threads=0)` | start streaming mode (unbounded x/z) |
| `set_terrain_heightfield(seed, base, amp, period, mats)`, `set_terrain_structures(rate, wall, glow)` | built-in test terrain (the M3 TerrainFn replaces these) |
| `set_focus(voxel_pos)` | one focus point (clears the set) |
| **`set_focus_points(PackedVector3Array)`** *(new)* | focus set. The first point is the primary. Distance = to the nearest point; rings are scheduled nearest-first across all points; eviction is by min distance. One point behaves exactly like `set_focus` (`vw_tests focus`) |
| `get_focus_count()` *(new)* | number of focus points |
| `set_actor(id, voxel_pos)`, `remove_actor(id)` | collision ring around each actor (`collision_radius` sections) |
| `update()`, `poll(budget_usec, max_items=64) -> Array`, `jobs_inflight()`, `outputs_pending()` | streaming loop (section 1.4) |
| `get_voxel(x,y,z)`, `set_voxel(x,y,z,id)` | single voxels (main thread). `set_voxel` logs a delta |
| **`get_column_top(x, z) -> int`** *(new)* | highest non-air voxel, -1 if none. Same meaning as `VoxelVolume.get_column_top` |
| **`extract_volume(origin, size) -> {volume: VoxelVolume, ids: PackedInt32Array}`** *(new)* | dense copy of a window with a local palette (`ids[local] = global`, at most 255 materials, else an error and `{}`). Feed it to `MatterSim.import_volume` / `set_target`, VoxelLiquid, VoxelConditions, VoxelMover or a builder |
| **`write_back_volume(volume, origin, ids) -> int`** *(new)* | write the window back through `set_voxel`, so the changes are logged, sky is updated and sections remeshed. Only changed voxels are written. Returns the count |
| `process_sky(budget_usec) -> int`, `sky_pending()` | sky on change, time-sliced |
| `save_deltas() -> PackedByteArray`, `load_deltas(bytes) -> bool` | save/network deltas over the procedural base |
| `get_stats()`, `take_mesh_times()` | memory and perf counters |
| `import_volume(vol, origin, id_map)`, `bake_all_sky()`, `build_all_meshes()`, `build_section_mesh(s)`, `build_section_collision(s)`, `build_mesh_like_volume(from,to)`, `compare_with_volume(...)`, `set_legacy_collision_winding(on)` | bounded / parity path (imports a `VoxelVolume`; the origin must be 64-aligned) |

**MatterSim on a streamed world** (M3 pattern):
1. `w = world.extract_volume(o, size)`.
2. `sim.import_volume(w.volume, p2m)`.
3. `sim.set_target(w.volume, 32)`.
4. Tick the sim, and remesh its dirty chunks with `MatterRemesher` (below).
5. When the bubble closes or every N seconds, call `world.write_back_volume(w.volume, o, w.ids)`. Voxels the sim
   created get their global id from `w.ids` only if the material is already in the window's palette, so register
   the sim's product materials (ash, char, etc.) in the window palette first.

Not yet built (M3 work, noted):
- a registry name table in saves;
- plan overlaps in `VOXD` (reserved);
- a `TerrainFn` implemented in GDScript (TerrainFn is C++ by design: it runs on workers);
- direct `MatterSim` targets on `VoxelWorld` without the window copy.

## 3. M2 classes that ship with this (not in the reference)

| Class | What | Byte-identical to |
|---|---|---|
| `MatterRemesher` | `take_chunks(sim, kind, max, focus_points)`: a budget for voxel (kind 0) **and fluid/gas** (kind 1) chunks with a focus set. `build(sim, voxel_chunks, fluid_chunks, scale, offset, flags)`: voxel mesh, collision, liquid and gas on WorkerThreadPool, with the ArrayMesh commit on the workers too. **Incremental voxel meshing** caches each chunk's per-layer output and re-meshes only the layers a voxel change can reach (c-1 .. c+6) | `VoxelVolume.build_mesh` / `build_collision`, `MatterSim.build_liquid_mesh` / `build_gas_mesh` for the same chunk (perf_fire `verify=1`: 4,789 chunk outputs, 0 mismatches) |
| `VoxelMover` | `configure(radius, height, step, scale)`; `move_batch(volume, positions, velocities, dt) -> {positions, velocities, on_floor}`. The kinematic voxel-grid mover from the M0 decision: stateless, with a batch of N actors per call | n/a (replaces CharacterBody3D on the trimesh for Bubble NPCs) |
| `VoxelCollisionJob` | `start(volume, from, to, chunk, scale, offset, reverse_winding=false, make_shapes=false, threads=4)`, `is_done()`, `get_progress()`, `wait()`, `take_results()`, `get_timing()`. Collision off the main thread: a solidity snapshot is taken at `start()` (edits made after that are not seen) | `VoxelVolume.build_collision` per chunk |

`VoxelVolume.build_mesh`, `build_collision` and `build_chunks` now use native buffers. Their output is unchanged
(239/239).

## 4. Shadow-caster culling (`tighter_shadow_caster_culling`)

**What happens.** By default (`rendering/lights_and_shadows/tighter_shadow_caster_culling=true`), Godot 4 culls an
instance from a light's shadow pass when its AABB is outside the light's tightened caster volume. M1 found that with
64³ section instances, omni lights in rooms (the dungeon torches) drop sections that do cast onto visible receivers.
This lets light through:
- a brighter wall (+11 % box mean in dungeon room1);
- sharp lit wedges.

With the old 64-column instances (64 × 256 × 64) it practically never happens. Measured (M1_TRACK_V §2.2):

| room1 box mean | old path | VoxelWorld sections |
|---|---|---|
| culling on (default) | 11.52 | **12.78** (wrong) |
| `tighter_shadow_caster_culling=false` | 11.49 | 11.49 |
| sections with `custom_aabb` = the whole 64-column | n/a | 11.49 |

**Guidance.**
1. **Set `rendering/lights_and_shadows/tighter_shadow_caster_culling=false` in every project that renders VoxelWorld
   sections.** `spikes/world/project.godot` already does; `game/project.godot` must, before M3. It does not change
   the old path (11.52 vs 11.49).
2. If the extra shadow-caster draws ever show up in profiles, there are two alternatives. Measure first; do not
   assume.
   - Keep the setting on and give each section instance a `custom_aabb` that spans the full column height of the
     loaded world (as measured: 11.49).
   - Merge the sections of a column into one MeshInstance3D: fewer instances, and the AABB of the old path.
   The cost of the setting itself was not measured separately in M1. Measure it when the M3 hamlet has its torches lit.
3. M1 only saw the effect with omni lights. Directional (sun) shadows were not affected in the slice views (27/27
   pass), but that was not tested in isolation. Keep shadow-casting geometry on `GeometryInstance3D.SHADOW_CASTING_SETTING_ON` (sections) and turn shadow
   casting off for gas/liquid meshes from `MatterRemesher` (the MatterSim gas quads are billboards and must not cast).
4. Verify with the M1 tool: `spikes/world` dungeon `room1` captures, using `dungeon.gd` flags `aabb=col` and
   `noshadow`. Rule: o vs w box mean within the floor (≤ 0.25).

## 5. House-fire tick, M1 vs M2 DLL (`spikes/world/tools/perf_fire.gd`, verified A/B)
Interleaved runs on an isolated copy of `spikes/world`, 2 reps each, 300 scenario ticks, tick p50:

| DLL | remesh path | actor mover | tick p50 |
|---|---|---|---|
| M1 | legacy | CharacterBody3D | 92.6 ms |
| M2 | legacy | CharacterBody3D | 50.6 ms |
| M2 | batch (`MatterRemesher`) | CharacterBody3D | 32.9 ms |
| M2 | batch | VoxelMover | 10.4 ms |

- **Same mover, the native work alone is 92.6 → 32.9 ms (2.8×).** The 92.6 → 10.4 ms figure also swaps the actors
  from CharacterBody3D to VoxelMover (actors_move about 30 → 0.6 ms). Scripted actors keep the sim state equal, so
  all 8 runs share `state_md5 937eb39f…` and `voxels_md5 e2bbf7fe…`, but the last row is a mover change, not a
  remesher speedup.
- `fbudget=6` (fluid-chunk budget) defers liquid/gas meshes (backlog up to 10 chunks). Its saving is presentation
  lag, not free time; do not quote it as a speedup.
- `spikes/world/results/m2perf/final/` is the native agent's own A/B and did not finish: `v1_r2.log` holds only the
  Godot banner and there is no `summary.json`. The table above comes from the verifier's complete re-run, not
  from that folder.
