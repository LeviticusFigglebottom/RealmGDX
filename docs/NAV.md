# NAV — Voxel Navigation (`VoxelNav`, M3 Track NAV)

Native C++17 multi-storey, dynamic-voxel navigation graph and deterministic pathfinder exposed to Godot via the `realm_voxel` GDExtension (`VoxelNav` wrapping `nav::Graph`).

- **Core (engine-independent):** `gdx/src/nav/nav_core.h`, `gdx/src/nav/nav_core.cpp`
- **GDExtension wrapper:** `gdx/src/nav/voxel_nav.h`, `gdx/src/nav/voxel_nav.cpp` (registered in `gdx/src/register_types.cpp` and `gdx/SConstruct`)
- **Native tests & perf benches:** `gdx/tests/nav_tests.cpp`, `gdx/tests/nav_build.sh`
- **Spike scenes, Godot gates, PhysicsWalker harness, visual captures:** `spikes/nav/` (`nav_helpers.gd`, `tests/physics_walker.gd`, `tests/test_nav_gates.gd`, `tools/capture_nav.gd`, `results/`)

---

## 1. Model and Coordinate Conventions

- **Units:** voxel coordinates (`1 voxel = 1/16 m = 6.25 cm`, `docs/SCALE.md`). Every stand's `y` is the agent's feet (the air voxel directly above the floor top `y - 1`). Both `find_path()` and `flood()` return continuous voxel-space stand points (`(x + 0.5, y, z + 0.5)`, with deterministic small sub-voxel nudges on 69-column corner stands so every returned stand satisfies `capsule_clear`).
- **Stand rule (single walkable layer per floor):** a column `(x, z)` yields a stand at `y` when:
  1. `solid(x, y - 1, z)` is true, `solid(x, y, z)` is false, and `nostand(x, y - 1, z)` is false (non-walkable bedding/straw pallets never generate walk-over stands);
  2. the centre column `(x, z)` is clear over `[y, y + height)`;
  3. every column `(x + dx, z + dz)` in the capsule disc (`dx^2 + dz^2 <= radius^2`, exact **69 columns** for `R = 4.5` matching `walkability.gd` & `CottageInterior.DISC`) is inside the region and clear over `[y + step, y + height)` — or, on continuous walkable ramps (`walk_rule.gd` rounded-bottom `sag` + `SLOPE_LIFT <= 8`), rises monotonically in `<= step` steps with clear headroom `[ceil(rest_y) + step + 2, ceil(rest_y) + height)`;
  4. **Opposing-wall physics-margin check (`Body.margin`, default `0.16` vox = `RigActor.safe_margin = 0.01 m`):** when opposing columns at `±pinch_r` (`±5` for `R = 4.5`) leave clear width `2 * pinch_r - 1 < 2 * (radius + margin)`, both sides cannot be solid above the analytical lower-hemisphere + `_step_up` clearance height `pinch_y_off = step + floor(R - sqrt(R^2 - (half_gap - margin)^2))` (`y + 7` for default human). This rejects `9`-voxel full-height doorways and `h >= 8` furniture pinches that physically jam `RigActor`, while allowing `w >= 10` openings and `h <= 7` low benches that `RigActor` clears with `0` mantles. Set `{margin = 0.0}` for exact zero-margin `walkability.gd` parity.
  A single column holds as many stands as stacked floors exist (e.g. ground floor + upper storey), one layer per floor.
- **Edges (8-connected, fixed order E W S N, SE NE SW NW):**
  - Connects to the nearest stand in each neighbour column within `[ya - max_drop, ya + step]`.
  - **No diagonal corner-cutting:** a diagonal edge requires stands in both orthogonal neighbours within `[max(ya, yb) - step, min(ya, yb) + step]`.
  - **H1 step-up headroom (`docs/SCALE.md §2 H1`):** an uphill move (`yb > ya`) verifies headroom `[ya + height, yb + height)` across `(x, z)` and its full capsule disc, matching `RigActor._step_up` vertical lift before stepping forward.
  - **Symmetric going rule (`docs/SCALE.md §8 G2`, `walk_rule.gd`):** both uphill (`rb > ra`) and downhill (`ra > rb`) moves look `look` cells ahead along the step direction (and both cardinal axes on diagonals) using rounded-bottom rest heights `r = y + lift`, rejecting slopes steeper than `step + 0.5 + slope * (k - 1) * cell_len`. Walkable ramps (`3/4d`, `1/1d`, `4/4d`, `4/3g`, `3/2g`, `3/2d`) pass up and down; `4-in-2` scarps are blocked both uphill and downhill even for narrow bodies (`R = 1.5`).
  - **Wall-clearance centering (`Tile::clr`):** each stand stores a 0..3 circular-ring clearance score (`CLR_PEN = {10, 4, 1, 0}`) so A* naturally centers routes down staircases, hallways, and around exterior walls instead of scraping at minimum clearance.
- **Dynamic links:**
  - **Doors (`add_door`):** doorway box is treated as dynamic air in `eff`; stands inside carry the door tag and check `OPEN` / `CLOSED` / `LOCKED` (+ agent `open_doors`, `keys`, `door_cost >= 0`) per query with **zero rebuild** on `set_door_state`. Padded door thresholds allow an unkeyed agent standing on the threshold to retreat off the door (`dt == NONE16`), never to cross through (`fd == dt` blocked when impassable). **Logical/voxel decoupling:** `update_volume` / `update_world` preserves registered logical doors; destruction/fire systems that destroy a registered door should call `remove_doors_in_box(from, to, threads)` (or `remove_door` / `set_door_state`).
  - **Stairs (`add_stair`):** strict half-open `[from, to)` tagging; paths emit explicit `stair` spans and keep entry/exit anchored while smoothing centered stair flights cleanly across risers without 20-tread oscillation.
  - **Ladders (`add_ladder`):** validates bottom stand, top stand, horizontal reach `<= 12`, `top.y > bottom.y`, **full capsule-disc vertical shaft clearance** `[bottom.y, top.y + height)`, AND **full capsule-disc horizontal top-landing sweep** `(nbx, nty, nbz) -> (ntx, nty, ntz)`. Ladder edges respect door locks at endpoints (`passable_tags`) and `agent.climb`.
  - **Slot reuse:** removed/replaced doors, stairs, and ladders reclaim tombstone slots (preventing `uint16_t` tag wraparound over >65k dynamic edit cycles).
- **Tile storage & atomic incremental rebuild:** columns live in `16 x 16` tiles. `update_from` / `update_volume` / `update_world` execute both voxel loading and dirty-tile rebuild atomically under a single write lock (`0` torn states), rebuilding stands within `max(disc, pinch_r)` and edges within `max(look + 1, 3)` columns — byte-identical to a full rebuild. Small tile batches (`< 32` tiles, e.g. `64^3` = 16 tiles) run inline on the calling thread to avoid OS thread-spawn stalls on loaded hosts.
- **Deterministic A* + 3D-faithful swept-capsule smoothing:**
  - Admissible, consistent octile+vertical heuristic (`10 * max(|dx|, |dz|) + 4 * min(|dx|, |dz|) + 3 * |dy|`), `int64_t` `g`-cost (no 32-bit wrap), 4-ary min-heap with strict `(f, h, node_id)` tie-breaking.
  - Greedy binary-searched string pulling between anchors (`segment_ok`): enforces DDA connectivity, diagonal pit-corner safety, clearance preservation (`clr >= min(min_c, 1)`), octile-based cost monotonicity (preserves ditch detours without Manhattan overcounting), **3D vertical chord fidelity** (never tunnels underground through hills or floats over valleys), and transition-aware swept capsule clearance.
- **Wall-snap safety:** `nearest_stand` / `find_path` require a 4-connected supercover LOS check (`snap_los_clear`) so queries never silently snap through solid walls into or out of sealed rooms.
- **Multiplayer-ready, TSan-clean & writer-fair (`docs/MULTIPLAYER_READY.md`):**
  - Zero singletons and zero `thread_local` global state: per-graph RAII `scratch_pool`, `std::atomic<int> fault`, all public `nav::Graph` query methods locked, and a fair writer-preferring gate (`writers_waiting` + `gate_cv` around `std::shared_mutex`) preventing writer starvation under heavy concurrent readers.
- **Multi-agent steering scope (`docs/SCALE.md §10 N1`):** `VoxelNav` provides static and dynamic-voxel graph pathfinding; dynamic agent-agent local avoidance (ORCA/RVO) and narrow-doorway make-way belong in the M3 NPC steering layer.

---

## 2. GDScript API Contract (`VoxelNav`)

### Constants
- `VoxelNav.OPEN` (`0`), `VoxelNav.CLOSED` (`1`), `VoxelNav.LOCKED` (`2`)

### Region, Voxels, Non-Walkable Surfaces, and Build
| Method | Signature / Behaviour |
|---|---|
| `setup` | `setup(from: Vector3i, to: Vector3i, body: Dictionary = {})` — initializes region `[from, to)` (clamps `ny <= 32767`) and sanitized body `{radius=4.5, height=26, step=4, max_drop=4, slope=1.1, look=6, margin=0.16}` (`SCALE.md §0` + `RigActor.safe_margin`). |
| `set_non_walkable_materials` | `set_non_walkable_materials(material_ids: PackedInt32Array)` — palette material IDs marked `VOX_NOSTAND` during `load_volume` / `update_volume` (e.g. bedding/straw so beds never generate walk-over stands). |
| `load_volume` | `load_volume(volume: VoxelVolume, from: Vector3i, to: Vector3i, offset: Vector3i = Vector3i.ZERO)` — copies collision solidity (`id != 0 && sway <= 0`) and `VOX_NOSTAND` flags. |
| `load_world` | `load_world(world: VoxelWorld, from: Vector3i, to: Vector3i)` — copies collision solidity under `vw::World::ReadGuard` (held across both `fill_padded` and `solid_tab` indexing). |
| `build` | `build(threads: int = 1)` — builds all tiles deterministically (`build(1)` byte-identical to `build(N)`). |
| `update_volume` | `update_volume(volume: VoxelVolume, from: Vector3i, to: Vector3i, offset: Vector3i = Vector3i.ZERO, threads: int = 1)` — **atomically** loads dirty box and incrementally rebuilds affected tiles under one write lock. |
| `update_world` | `update_world(world: VoxelWorld, from: Vector3i, to: Vector3i, threads: int = 1)` — **atomically** loads dirty box from `VoxelWorld` and incrementally rebuilds under one write lock. |
| `set_solid` / `set_nostand` / `add_no_stand_box` / `rebuild_box` | Direct per-voxel solid / no-stand edits, box no-stand marking (`add_no_stand_box(from, to, threads)`), and incremental `rebuild_box(from, to, threads)`. |

### Links
- `add_door(id: int, from: Vector3i, to: Vector3i, state: int = OPEN, key: int = 0)`
- `set_door_state(id: int, state: int) -> bool` (validates `0 <= state <= LOCKED`; dynamic toggle, zero rebuild)
- `get_door_state(id: int) -> int` (`-1` if absent)
- `remove_door(id: int)` / `remove_doors_in_box(from: Vector3i, to: Vector3i, threads: int = 1) -> int`
- `add_stair(id: int, from: Vector3i, to: Vector3i)` / `remove_stair(id: int)`
- `add_ladder(id: int, bottom: Vector3i, top: Vector3i)` / `remove_ladder(id: int)` / `get_ladder(id: int) -> Dictionary {valid, why}` (returns `{valid: false, why: "ladder not found"}` when absent)

### Queries (Thread-Safe, Writer-Fair Shared Lock)
- `find_path(from: Vector3, to: Vector3, agent: Dictionary = {}) -> Dictionary`
  - Rejects non-finite (`NaN`/`Inf`) or out-of-range coordinates safely without UB.
  - `agent` keys: `{open_doors=true, climb=true, keys=PackedInt32Array(), door_cost=40 (clamped >= 0), max_expand=4000000 (self start==goal succeeds even at 0), smooth=true}`
  - Returns `{ok: bool, partial: bool, why: String, points: PackedVector3Array, raw_points: PackedVector3Array, links: Array[{kind, id, from, to}], cost: int, expanded: int}`
- `find_paths(from: PackedVector3Array, to: PackedVector3Array, agent: Dictionary = {}, threads: int = 1) -> Array[Dictionary]` — parallel multi-agent batch query.
- `is_stand(voxel: Vector3i) -> bool`
- `nearest_stand(point: Vector3, snap_r: int = 6) -> Vector3i` (wall-LOS guarded; `Vector3i(INT_MIN, ...)` if none)
- `flood(from: Vector3, agent: Dictionary = {}) -> PackedVector3Array` (atomic single-lock reachability flood returning continuous stand points matching `find_path()` and `capsule_clear()`)
- `capsule_clear(feet: Vector3) -> bool` (returns `false` underground `y < reg.y0` or outside region)
- `get_stats() -> Dictionary {nodes, edges, tiles, columns, ladders_valid, build_ms}`
- `get_graph_hash() -> int` (canonical FNV-1a 64-bit hash over tiles, presence-flagged user link IDs, and ladder edges; `id == -1` never collides with untagged `NONE16`)
- `set_fault(fault: int)` (atomic fault injection for negative controls: `0`=none, `1`=corner-cut, `2`=skip wall disc, `3`=skip slope rule, `4`=zero dirty edge halo, `5`=shared scratch race, `6`=skip `segment_ok`)

### Example (GDScript)

```gdscript
var nav := VoxelNav.new()
nav.setup(Vector3i.ZERO, vol.get_size(), {})  # SCALE.md defaults + RigActor safe_margin=0.16
nav.set_non_walkable_materials(NavHelpers.bedding_material_ids(pal))
nav.load_volume(vol, Vector3i.ZERO, vol.get_size(), Vector3i.ZERO)
nav.build(4)

nav.add_door(100, front_from, front_to, VoxelNav.LOCKED, 7)
nav.add_door(150, back_from, back_to, VoxelNav.OPEN, 0)
nav.add_stair(200, stair_from, stair_to)

# Two independent agents querying concurrently (no singleton):
var guard_path := nav.find_path(street_pos, upper_bed_pos, {keys = PackedInt32Array([7])})
var guest_path := nav.find_path(street_pos, upper_bed_pos, {})  # detours via open back door 150

# Fire destroys a registered locked door -> clear voxels, update_volume, and remove logical door:
vol.fill_box(burn_from, burn_to - Vector3i.ONE, 0)
nav.update_volume(vol, burn_from, burn_to, Vector3i.ZERO, 4)
nav.remove_doors_in_box(burn_from, burn_to, 4)
```

---

## 3. Verification Gates and Negative Controls

### Build & Run Commands (run from repo root)
- Isolated DLL + native test binaries (WSL `hymn`, `-j4` max; copies DLL only to `spikes/nav/bin/`):
  `wsl -d hymn -- bash gdx/tests/nav_build.sh all`
- Native C++ gates (Linux + Windows):
  `wsl -d hymn -- ./gdx/tests/nav_tests`
  `.\gdx\tests\nav_tests.exe`
- Godot headless GDExtension gates (on a clean checkout without `spikes/nav/.godot/`, run `--import` once first):
  `Godot_v4.8-beta5_win64_console.exe --headless --path spikes/nav --import`
  `Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path spikes/nav --script res://tests/test_nav_gates.gd`
- Visual captures (windowed):
  `Godot_v4.8-beta5_win64_console.exe --path spikes/nav --fixed-fps 30 --script res://tools/capture_nav.gd`
- Existing regression suites (isolated build in `~/nav_build/reg`):
  `wsl -d hymn -- bash gdx/tests/nav_build.sh regress`

### Native C++ Gate Table (`nav_tests` Linux & `nav_tests.exe` Windows Run 1 & 2: **39 / 39 PASS**)

| Gate | Result | Exact Measured Numbers | Negative Control |
|---|---|---|---|
| Stand parity vs `ref_stand` (multi-storey) | **PASS** | `0` mismatches / `23,434` stands (`6,288` multi-layer cols) | `fault=2` (skip disc): **FAILS** (`2,135` mismatches) |
| Multi-storey path validity (doors + boxed stairs) | **PASS** | Up `raw=228, smooth=21, links=3`; Down `raw=228, smooth=23` | `fault=6` (skip `segment_ok`): **FAILS** (clips pillar at `67.75, 1, 85.5`) |
| Door state toggles (`OPEN`/`CLOSED`/`LOCKED` + keys) | **PASS** | Locked inner blocks (`partial=7`); locked front detours (`cost=1755`, hash unchanged); `CLOSED` blocks `open_doors=false` | — |
| Ladder hardening (pinhole / wall-teleport / mid-shaft beam / locked landing) | **PASS** | Valid climb (`raw=48, smooth=9`, `LK_LADDER`); pinhole (`shaft blocked`), brick wall (`top landing blocked`), mid-shaft beam (`shaft blocked`), unkeyed locked landing (`ok=0`, keyed `ok=1`) | All 4 bypasses rejected with exact reasons |
| Diagonal corner-cutting | **PASS** | Pinch blocked (`good_ok=0`) | `fault=1`: **FAILS** validator (`diagonal corner-cutting at raw step 6`) |
| Sloped terrain parity (`3/4d, 1/1d, 4/4d, 4/3g, 3/2g, 3/2d` + symmetric `4/2` scarp) | **PASS** | All 6 walkable ramps pass up+down (`1/1`); `4/2` scarp blocked up+down for both `R=4.5` & `R=1.5` (`0/0`) | `fault=3`: **FAILS** (climbs & drops `4/2` scarp, `1/1`) |
| 3D smoother hill fidelity & ditch non-cutting | **PASS** | 1:3 hill keeps crest (`smooth=4, peak_y=17`); ditch detour preserved (`raw_ditch=0, smooth_ditch=0, pts=5`) | `fault=6`: **FAILS** hill (`py=1 vs stand=3`) & cuts ditch (`bad_ditch=32`) |
| Doorway width parity (`SCALE.md` + `RigActor.safe_margin`) | **PASS** | `w=9` blocked (`0`), `w=10` & `w=12` pass (`1`) | `margin=0`: passes `w=9` (`w9_ctrl=1`) |
| H1 step-up headroom (`SCALE.md §2 H1`) | **PASS** | Headroom `27/28/29` blocked (`0`), headroom `30` passes (`1`) | — |
| 4-going boxed stair centering & smoothing | **PASS** | Centered `avg_off=0.50 <= 1.2`, smooth descent `dn_stair_wps=3` (`dn_total=7`) | — |
| Non-walkable surface (`VOX_NOSTAND`) | **PASS** | `0` stands on straw pallet, routes around cleanly | Without flag: `288` walk-over stands |
| Wall-snap rejection & padded `LOCKED` door non-bypass | **PASS** | Sealed closet `snap_none=1, ok=0`; threshold `bypass=0, retreat=1, keyed=1` | — |
| Door tombstone reuse (>66k cycles) + `remove_doors_in_box` | **PASS** | `doors_sz=1` after 66k add/remove cycles, `LOCKED` intact (`lock_ok=1`), `rem=1` | — |
| Boundary door/stair parity, half-open `[from,to)`, `id == -1` hash | **PASS** | `bnd=1, rem=1, neg1_diff=1, ho=1, st=1` | — |
| Input validation (NaN/Inf, underground `capsule_clear`, negative `door_cost`, `max_expand=0`, bad `DoorState`, clamping) | **PASS** | `ug=0, negdc_cost=160, self0=1`, 0 UBSan errors | — |
| Concurrent atomic `update_from` + TSan + writer fairness | **PASS** | `torn=0`, 60 writes under 3 tight readers in `60.6 ms` Linux / `80–89 ms` Win (`reader_ops=216–249`) | — |
| Coverage (non-enclosed vs sealed) | **PASS** | `14,170 / 14,170` (100%) open reached; `0 / 48` sealed | Sealed room excluded |
| Incremental rebuild (burned door / collapsed floor / tile-boundary) | **PASS** | Burned `1715 -> 308`, collapsed `420 -> 573`, tile-boundary: all 3 byte-identical | Skip `rebuild_box`: **FAILS**; `fault=4`: **FAILS** |
| Determinism & MT safety (1 vs 4 threads, 64 queries) | **PASS** | Cross-platform hash `12753327841998024806` (Linux == Windows Run 1 & 2); `0/64` diffs | `fault=5`: **FAILS** (`47` Linux / `54–59` Win divergences) |
| `VoxelWorld` `HeightfieldTerrain` integration | **PASS** | `14,400` stands, swaying tufts non-solid, sloped path valid (`raw=95 -> smooth=4`) | — |

### Sanitizers & Regressions
- **ASan + UBSan** (`-O1 -g -fsanitize=address,undefined`): **0 memory errors, 0 leaks, 0 UB errors** (`38/39` gates pass; only `100m` wall-clock perf exceeds budget under ASan instrumentation at `198.9 ms`).
- **ThreadSanitizer** (`-O1 -g -fsanitize=thread`, concurrent queries across all public read APIs + `update_from`/`add_door`/`set_door_state`/`remove_door`): **`TSAN_OK` — 0 data races**.
- **Regressions (`nav_build.sh regress`):** `vw_tests`: **0 failure(s)**; `stream_tests`: **0 failures (`32.1 s`)**.

### Godot GDExtension Gate Table (`spikes/nav/tests/test_nav_gates.gd`: **18 / 18 PASS**)

| Gate | Result | Exact Measured Numbers | Negative Control |
|---|---|---|---|
| All 64 real v2 cottages (`2000..2063`, walkability parity `margin=0.0`) | **PASS** | `64/64` houses, `49` multi-storey (`98/98` stairs), `842/842` (100%) furniture use points reached & independently validated | `fault=2` on `2003` **FAILS** (`capsule_clear`); `fault=6` **FAILS** (clips pillar) |
| 64 real v2 cottages (default `RigActor` `margin=0.16`) | **PASS** | `55/64` pass (`2008, 2030, 2038` + all 5 `h=7` bench passages pass; flags only 9 M2 `CottageInterior` `w=9, h>=12` pinches where `RigActor` jams or must mantle) | — |
| Straw-pallet walk-over blocked (`2024` & `2055`) | **PASS** | `fixed=0` pallet stands | Without flag: `raw_ctrl=444` stands |
| `NavPhysicsWalker` real `RigActor` walks (`2001, 2003, 2008, 2011, 2030, 2038`, player+NPC+sprint, up+down) | **PASS** | `28/28` legs arrived, `0` stuck, `0` levitation, `<= 1` mantle/leg (total `9` across 28 legs vs `79` on `2001` NPC alone before fix) | — |
| Doorway width physics parity (`w=9` vs `w=10, 12`) | **PASS** | `w=9` blocked in both `VoxelNav` & `RigActor`; `w=10` & `w=12` pass both | — |
| H1 low-ceiling step-up physics parity | **PASS** | Headroom `28` blocked in both; headroom `30` passes both | — |
| Burned door incremental `update_volume` + registered `LOCKED` door (`remove_doors_in_box`) | **PASS** | Cost `3522 -> 425`, `hash_eq=true`; logical lock preserved by `update_volume`, cleared by `remove_doors_in_box` (`rem=1, hash_eq=true`) | Skip update: **FAILS** (`stale=3522`) |
| Locked/closed doors + padded threshold non-bypass | **PASS** | Open `370` -> Locked detour `3535` (via `150`, hash unchanged) -> Keyholder `410`; `pad_sealed_ok=false`, `CLOSED` blocks `open_doors=false` | — |
| GDExtension ladder hardening & `get_ladder(absent)` | **PASS** | Pinhole (`shaft blocked`), wall (`top landing blocked`), beam (`shaft blocked`) rejected; valid ladder climbs; absent returns `{valid:false, why:"ladder not found"}` | All 3 bypasses rejected |
| Outdoor `VoxelWorld` 3D smoothing + scarp + `update_world` | **PASS** | `A_pts=7, B_pts=6`, smoothed `under=1.67, over=1.81` vox (zero tunneling), scarp detoured up+down (`true/true`), `update_world` hash matches full rebuild | — |
| GDExtension contracts (`flood` centers, underground `capsule_clear`, wall-snap, inputs) | **PASS** | `flood=2536 (0 clear fails)`, `ug=false`, `closet_ok=false`, `negdc=180`, `self0=true`, `bad_st=false`, `nan_ok=false` | — |
| GDExtension determinism & MT batch (`find_paths`) | **PASS** | `build(1)==build(4)` hash equal; `0/24` diffs (`1 vs 4` threads) | `fault=5`: **FAILS** (`19` divergences) |
| GDExtension `64^3` build perf | **PASS** | `1t p95 = 4.97 ms`, `4t p95 = 4.88 ms` (`3,136` nodes) | — |

### Performance Summary

| Benchmark | Linux Native (`nav_tests`) | Windows Native (`nav_tests.exe`, Run 1 / Run 2) | Godot GDExtension |
|---|---|---|---|
| `64^3` section build (1 thread) | p50 `3.63 ms` / p95 `4.13 ms` | p50 `4.67 / 4.76 ms` / p95 `4.87 / 4.84 ms` | p95 `4.97 ms` |
| `64^3` section build (4 threads) | p50 `3.12 ms` / p95 `3.64 ms` | p50 `4.62 / 4.79 ms` / p95 `4.78 / 4.95 ms` | p95 `4.88 ms` |
| Dirty-box rebuild (`14x34x2` in `128x96x128`) | p50 `1.10 ms` / p95 `1.56 ms` | p50 `1.68 ms` / p95 `1.80 ms` | — |
| `100 m` (`1600`-voxel) staggered-wall valley (40 queries) | p50 `44.91 ms` / p95 `48.34 ms` (`40/40` ok, avg `1695 -> 45` pts) | p50 `64.46 ms` / p95 `66.43 ms` (`40/40` ok, avg `1695 -> 45` pts) | — |

---

## 4. Visual Captures (`spikes/nav/results/`)

All four captures below render actual smoothed `res.points` (never `raw_points`) via `spikes/nav/tools/capture_nav.gd` and were visually inspected:

- `spikes/nav/results/nav_cottage_stairs.png`: North-west 3/4 dollhouse cross-section of real furnished v2 cottage `2003` (north wall and stair-side plank panel cut away while keeping the entire upper floor, furniture, and stair treads intact). The smoothed cyan path enters the ground floor, transitions to one clean centered orange line climbing end-to-end up all 11 exposed timber stair treads (`raw=199 -> smooth=19`), and continues in cyan around the timber balustrade across solid upper planks to the quilt beds beside the upstairs villager.
- `spikes/nav/results/nav_burned_door.png`: Side-by-side BEFORE (left) vs AFTER (right) on cottage `2005`. Before burning, the red-barricaded north doorway forces a clearance-centered red detour around the exterior walls and in through the front door (`cost = 3522`). After burning and calling incremental `update_volume`, charred embers glow at the threshold and a bright green path steps directly inside (`cost = 425`).
- `spikes/nav/results/nav_locked_detour.png`: Elevated 3/4 cutaway of cottage `2005` with the front doorway marked red (`LOCKED, key=7`). The gold keyholder path steps directly inside (`cost = 441`) while the unkeyed cyan path wraps cleanly around the east exterior wall with visible wall clearance and enters via the green-marked open back door (`cost = 3532`).
- `spikes/nav/results/nav_outdoor_crossing.png`: Sloped `VoxelWorld` wildflower meadow with oak trees, stone boulders, and a rocky 4-in-2 scarp cliff. Actual smoothed `res.points` ribbons (`5`, `5`, and `8` waypoints) sweep smoothly across the hillside without octile doglegs, underground tunneling, or floating: cyan and magenta cross cleanly around trees and boulders beside two villagers, while the yellow path refuses the rocky scarp and climbs the gentle grassy ramp.
- `spikes/nav/results/nav_contact_sheet.png`: 2x2 overview combining all four renders.
