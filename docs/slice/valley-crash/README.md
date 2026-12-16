# valley-crash: the intermittent signal 11 during valley load

Branch `claude/cloud-valley-crash` (from `claude/overhaul-integration` @ 799aa17). Headless only; no frames owed.

## Root cause

`VoxelCraftJob` (game/world/grammar/voxel_craft_job.gd) grows the valley's ~86 unique prefabs as a
`WorkerThreadPool` group task. Every building task reaches two **static, lazily filled caches** that were not
thread-safe:

1. `M4BiomeData._cache` (game/world/structures/m4_biome_data.gd). `profile()` is called by every M4/M5 building
   task, and by the disk-cache hit path `_cache_read()` at **voxel_craft_job.gd:139**
   (`M4BiomeData.profile(&"temperate_meadow", &"hearthfolk", "")`). In a fresh process the cache is empty, so the
   first tasks all miss at once, each builds a profile, and each runs `_cache[cache_key] = prof`, while another
   task is already on the hit path at **m4_biome_data.gd:229** (`return _clone_profile(_cache[cache_key])`). An
   insert can rehash the Dictionary under a reader, and a second insert of the same key releases the first
   profile while another thread is still copying it. The result is a use-after-free.
2. `CottageGrammar._data_cache` / `_data_dir_cache` (game/world/grammar/cottage_grammar.gd). `_load()` is the same
   has/insert pattern, called from `plan_for()` in every cottage task (crashes at **cottage_grammar.gd:1536**
   `return _data_cache[rel]`, reached through `_roof_style` / `plan_for`).

Evidence (Linux headless, Godot 4.8-beta5, 4 cores). Crash logs from the stress test before the fix:

```
ERROR: /root: The caller thread can't call the function `propagate_notification()` on this node. ...
   GDScript backtrace (most recent call first):
       [0] profile (res://world/structures/m4_biome_data.gd:229)
       [1] _cache_read (res://world/grammar/voxel_craft_job.gd:139)
       [2] _grow (res://world/grammar/voxel_craft_job.gd:52)
handle_crash: Program crashed with signal 11
```

and, from the same race on the cottage side:

```
       [0] _load (res://world/grammar/cottage_grammar.gd:1536)
       [1] _roof_style (res://world/grammar/cottage_grammar.gd:806)
       [2] plan_for (res://world/grammar/cottage_grammar.gd:375)
```

Some runs end with a bare exit 139 and no handler output, which matches the PC's "exit 139 during valley load".
This is the same crash as the one lane ws6-magic saw in `test_overhaul_p6b_live_combat`, and the one in the
cloud lead's integration log (`test_valley_deeds_live`, 92344e6). All three are at m4_biome_data.gd:229 through
voxel_craft_job.gd:139.

**About the `/root ... propagate_notification()` line.** It is a symptom of the heap corruption, not a separate
bug. Nothing in `M4BiomeData.profile()`, `_build_palette()` or `VoxelPalette._init()` touches the SceneTree:
there is no `load()`, `get_tree()`, autoload, Node or Engine call, and the project has no `[autoload]` section.
The worker thread reads a freed `Dictionary`/`Variant`. A virtual call through that garbage lands in an
unrelated object's `_notification`, which here happens to forward to `/root`, and the next access segfaults.
After the fix, 0 ERROR or WARNING lines appeared in any stress-run log (short and long).

**Not the cause** (checked): the terrain mesher's static colour tables are filled on the main thread before any
task runs (`voxel_overworld.gd` `M.ensure_tables()`). `DataRoot._cached` is resolved on the main thread in
`VoxelCraftJob.start()` (`_sources_hash`). The craft's own `_cache` (structure/prop/boundary_piece) is never
touched by `_grow`. `VoxelPalette.pick` / `apply_to` only read. Every other `WorkerThreadPool` dispatch in
game/world/ waits for its tasks synchronously.

## Fix

- `M4BiomeData`: a static `Mutex` (`_cache_lock`) guards `_cache`. `profile()` locks, then runs the old body
  (renamed `_profile_locked`), then unlocks. `clear_cache()` locks too. Each caller still gets its own clone.
- `CottageGrammar`: a static `Mutex` (`_data_lock`) guards `_data_cache` and `_data_dir_cache`.
  `data_dir()` / `_load()` lock and then call the old bodies (`_data_dir_locked` / `_load_locked`).
  `reset_cache()` locks too. Godot's `Mutex` is recursive, so `_load_locked` calling `data_dir()` is fine.
- `VoxelCraftJob.start()`: **copy-on-dispatch**. Tasks read their own `duplicate(true)` of each site spec, not the
  site plan's Dictionaries, which the main thread keeps using while the prefabs grow.
- **Owner waits before free.** `ValleyLandscapeBuilder._notification(PREDELETE)` (a new function) waits on a
  craft job that is still pending, so a landscape torn down mid-load cannot free the job under its tasks.
  `VoxelCraftJob._notification(PREDELETE)` (new) is a last resort: it warns, then waits for the group so that
  tasks already inside `_grow` finish before the memory goes. Tasks that had not started find no instance and do
  nothing; the pool's group is reclaimed, so there is no "Pages in use ... WorkerThreadPool::Group" leak at exit.
  An earlier draft of the test dropped a bare job without its owner. That run printed "null instance" script
  errors from tasks that started during PREDELETE and once hung at quit. That is why the owner, not the job,
  does the waiting.
- The locks are held only on first touch (a few ms of JSON parsing) and while cloning a profile. Neither cost
  shows up in the craft time (whole job ~4-8 s, unchanged).

World generation output is unchanged:
- Landscape digest `aef8932a95cc7e6e` on every load before the fix (20 loads) and after it (29 loads).
- The craft prefab signature (every prefab's key, vertex count, collision triangles and size, SHA-256) is
  `42a5ce5564f76537` before and after.

## Gate: test_valley_load_stress

`game/tests/world/test_valley_load_stress.gd` empties the static caches before every round (`M4BiomeData.clear_cache()`,
`CottageGrammar.reset_cache()`), so every round starts the way a fresh process does. It runs four phases:

| phase | what it does |
|---|---|
| race (R rounds) | 4 tasks per core call, at the same instant, the exact line-139 `M4BiomeData.profile(...)` and `CottageGrammar.plan_for(cottage)`. Every copy must equal the main thread's. This is the forced-adversarial schedule. |
| hammer (K rounds) | the real `VoxelCraftJob` with only the valley's non-M5 buildings (13; disk-cache hits). Every worker enters `_cache_read` -> `profile()` together. Prefab signatures must agree. |
| craft (M cycles) | the whole site plan's job (86 prefabs), then a landscape freed while its craft job is in flight |
| loads (N) | `living_valley.tscn` instantiate, build, 3 frames, `prepare_for_teardown`, free. The landscape digest must be the same every load; 0 orphans at the end. |

- Core list (short, ~1 min): `test_valley_load_stress`, race 400 / hammer 5 / craft 1 / loads 1.
- Full profile (long, ~10-12 min): `test_valley_load_stress_long.gd`, race 3000 / hammer 100 / craft 3 / loads 10.
- Overrides: `-- --race=R --hammer=K --craft=M --loads=N`, or `REALM_VALLEY_STRESS_RACE/_HAMMER/_CRAFT/_LOADS`.

## Reproduction rate, before and after (Linux headless, 4 cores, one Godot process at a time)

| run | before the fix (base 799aa17 world code) | after the fix |
|---|---|---|
| short core version (race 400, hammer 5, craft 1) | **6/6 runs crashed** (exit 134/139), all in the race phase within the first 100 rounds | **5/5 runs pass**, 0 ERROR lines (plus 1 earlier run with the bare-job drop variant, see Fix) |
| race only, 300 rounds | **3/3 crashed** in < 50 rounds (2 at m4_biome_data:229, 1 at cottage_grammar:1536) | 3/3 pass (900 rounds x 16 tasks, 0 bad copies) |
| hammer only, 100 rounds (real VoxelCraftJob) | **4/5 runs crashed** (at about rounds 10, 50, 60 and 80); the 5th leaked a WorkerThreadPool group | covered by the long runs below |
| whole craft job cycles | 2 crashes in 37 cycles (~5 %) | - |
| long version (race 3000, hammer 100, craft 3, loads 10) | - | **2/2 runs pass**: 6000 race rounds, 200 hammer rounds (2000 building tasks), 6 craft cycles, 20 valley loads; 0 crashes, 0 ERROR lines |
| plain valley loads | 0/20 loads crashed (2 runs x 10) | 3 + 20 + 5 + 1 loads, 0 crashes |

Plain valley loads alone are not a reliable reproducer on this machine. The race window is the first touch of a
cache, so in one load it is open for only a few microseconds. That is why the test forces the schedule (the race
and hammer phases). The forced test reproduced the crash in 100 % of the runs before the fix, in seconds, and
0 % after.

## Collision / merge notes

- `overhaul-world` changes `VoxelCraftJob._grow` (1 line: the `PEN_STRUCTURES` check) and
  `ValleyLandscapeBuilder.prepare()` (and others in those files). This lane touches neither function. It changes
  `VoxelCraftJob.start()` (copy-on-dispatch), adds `VoxelCraftJob._notification` and adds
  `ValleyLandscapeBuilder._notification` (inserted just above the "Preparation & Determinism" banner, after the
  var block, which overhaul-world also extends: a textual neighbour, but not the same lines).
  **Merge point:** overhaul-world's `voxel_craft.gd` WIP adds new pen structures to the craft. If any of its new
  builders keep a static cache filled lazily from `_grow`, they need the same lock. Nothing in its current diff
  adds a `static var`.
- `m4_biome_data.gd` and `cottage_grammar.gd` are not changed on any watched branch (cloud-ws4/5/6/7/8/10/11,
  overhaul-world/ai/polish, slice-ws1/ws9).
- `tools/ci/run_godot_headless_ci.ps1` gets one row in the core table (after `test_world_grammar`) and one in the
  full table (after `test_ws8_vault_hud`, which now ends in a comma).
- No edits to living_valley.gd, valley_world.gd, world_hud_orchestrator.gd, launcher.gd or main_menu.gd.

## Decisions

- Mutex inside the caches, not only "warm on the main thread": other main-thread code can call `profile()` while the
  job runs (prepare / overworld build before `job.wait()`), and a lock covers every caller.
- The lock is held during the first build and the clone. This is simpler than double-checked insertion, and the
  cost is negligible.
- The test empties the static caches before each round, so a single process replays the first-touch race of a
  fresh game many times.

## Gates

All gates were run on this branch with the Linux toolchain (`bash tools/ci/cloud_linux_toolchain.sh`), one Godot process at a time.

| command | result |
|---|---|
| `bash tools/ci/run_godot_headless_ci.sh -q` (core list, includes the new `test_valley_load_stress`, 119.9 s) | **28/28 passed** (23 Godot + 5 Python) |
| `godot --headless --path game --script res://tests/world/test_valley_load_stress_long.gd` (full-profile row) | 2/2 runs ALL_PASS 6/6 (736 s, 565 s) |
| `godot --headless --path game --script res://scenes/valley/tests/test_valley_polish.gd` (where the cloud saw the crash) | ALL_PASS 21/21 |
| `bash tools/ci/data_tools_ci.sh` | 55/55 passed |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only; nothing it reports changed) |
| `python -I -B tools/input_lint/input_lint.py --data data/input/actions.json --scan game --strict-raw` | 0 errors, 0 raw keys |
| `python -I -B tools/determinism_lint/raw_rng_lint.py check` | 0 errors / 0 uses |

`test_world_grammar` (the world-grammar digests) passes unchanged in the core list. The new test scripts have no
committed `.uid`, because their neighbours in game/tests/world/ have none tracked either.

## Frames owed

None (no visual change).
