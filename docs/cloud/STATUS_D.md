# Cloud D status: the paged 2 x 2 km valley

Cloud lead D. Brief: `docs/cloud/CLOUD_BRIEF_D.md`. Base branch of the lane: `claude/cloud-d-paging`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: spike + integration `d1a0c32f` + C's region plan `ad0d6ad7` + callers, draw-call counter, safety | `claude/cloud-d-paging` | 0bb26f87 | merged, conflicts settled, pushed | `test_region_pages` 20/20, `test_region_plan` 66/66 (Linux, 4 cores). Belorgard with the region off: every `load_digest_probe` line equals integration `187b7e51` (headless, cold, ALL `95ddd42d37cc5afe`) | none |
| 1 safety: arrivals held until the ground is live, dungeon at x = 8192, world position over `hamlet_idx` | `claude/cloud-d-safety` (merged into `claude/cloud-d-paging` `40add6c2`) | 56b66961 | done; three points for the PC lead in the Log | `test_region_safety` 72/72; barrow save 11/11 and 11/11, spell barrow 6/6, dungeon combat 6/6, valley barrow 5/5, economy 54/54, mounts 97/97; singleton lint 0, input lint 0; `save_audit --check` OK | barrow in first person, strafing along a torch-lit wall: weapon shimmer at x = 8192; quick save and load at about (600, 100) with the region on |
| 2 region plan as the world (`RegionDesign` from C's plan, noise in the kernel, all pages, outer rise) | `claude/cloud-d-plan` | - | running since 07:05 | - | - |
| 3 draw calls: headless counter done; far trees per 256 m, undergrowth and far ring wait for part 2 | `claude/cloud-d-drawcalls` (merged into `claude/cloud-d-paging`) | 54d5c7ae | counter done and calibrated; the changes themselves not started | `test_draw_call_count` 29/29; what the page adds matches the PC within 2 calls on all ten views | (32, 224) heading 337 and (224, 96) heading 292, region off and on: read the counter; the ten highroad views again with sun shadows off |
| 4 building pads, site plans per page, one farmstead | - | - | waits for part 2 (one owner of the kernel at a time) | - | - |
| 5 callers: horse road test, grounded props, waystones by world position | `claude/cloud-d-callers` (merged into `claude/cloud-d-paging` `ccd7b8c6`) | 2e27e668 | done but district names (with part 2) and the 768 ground table (kept, see Log) | `test_region_callers` 14/14, `test_region_pages` 20/20, grounded props 54/54, waystones 37/37, prop collision 35/35, mounts 97/97, horse ride 39/39; digests with the region off unchanged | ride east past x = 256 to (430, 10) with `REALM_REGION=1`: road pace and hoof sound hold on the road, drop 30 m off it |

## Log

### 2026-12-17 06:50 UTC
- Session started 06:12. INBOX_D 05:02 and 05:06 read. Linux toolchain built cleanly (Godot 4.8-beta5, both extensions).
- `claude/cloud-d-paging` = spike `438583d5` + integration `187b7e51` + `claude/cloud-c-region` `ad0d6ad7`. Two files conflicted
  with the perf lane, both settled by hand:
  - `voxel_overworld.gd`: the perf lane's worker flora scan and the spike's `_scatter_flora(cells, within)` are one function.
    Belorgard's rows still run on workers behind the loading card; a page block scans in line on its own worker.
  - `voxel_terrain_field.gd`: worker waits pump the loading card only for main-thread builds (`_wait_group`), because a page
    builds on a worker and must not call the pump.
- **Found and fixed: on a 4-thread machine no page ever loaded.** The page task ran at low priority and waited for its own
  low-priority groups; a 4-thread pool has one low-priority slot, so the task waited on itself for ever. The spike's gate 4
  timed out here (0 blocks live after 240 s). The PC has 24 threads and 7 such slots, which is why the spike passed there.
  Fix in `6b90c07b`: the task that hands out the work runs at high priority, the work stays low. Gate 4 now passes: page field
  4.3 s, all 15 blocks live. Block tasks have no nested groups; they run one at a time on 4 threads.

### 2026-12-17 07:08 UTC
- INBOX_D 06:12 read: pushing at least every 20 minutes, WIP included; the agents have the same rule.
- Belorgard, region off, `claude/cloud-d-paging` `6b90c07b` against integration `187b7e51`: `load_digest_probe` headless and cold, all
  eleven lines identical (`tree` too). Mesh and MultiMesh digests are windowed-only, so that part is still owed by the PC.
- Three agents started, one worktree each: safety (part 1), region plan as the world (part 2, owns the kernel and the far ring),
  and the headless draw-call counter for part 3. Parts 4 and 5 and the rest of part 3 wait for part 2, which holds the kernel
  and `voxel_overworld.gd`.

### 2026-12-17 07:02 UTC (the two entries above are stamped about 20 minutes late: the session clock, not the work)
- **Part 5, callers, is in `claude/cloud-d-paging` `ccd7b8c6`** (lane `claude/cloud-d-callers` `2e27e668`, doc `docs/slice/b1/CALLERS.md`).
  `ValleyWorld` answers `terrain_field_at`, `terrain_y_at`, `road_edge_at`, `river_edge_at`, `height_range_at`, `ground_mat_at`,
  `water_level_at` for any world position: Belorgard's field inside it, the page's field once built, the design otherwise.
  Shared files edited: `valley_world.gd` (one block after `ground_y_at`), `game/mounts/horse_terrain.gd` `on_road` (+2 lines),
  `valley_grounded_props.gd` (`_blocked`, `_toward_road`, `_fit`, `_record`, `_wreck_spot`).
- Design answer against field answer on page (1, 0), 4096 points: height differs 0.089 m on average, 0.78 m at worst (a road bed
  graded into a slope); "on the road" agrees at every road point. So a height read before a page builds can move by up to 0.8 m.
- **Not done:** the 768 ground table stays. `valley_pillar_hub`, `valley_activity_stations`, `valley_road_encounters` and
  `valley_wilderness_sites` still read it. Found on the way: `sample_terrain_y` clamps to +-24 m, so anything those two files
  ground farther out stands at the table's edge height. That is a live fault in the shipped valley, not in this lane's files.
- Not done: district names (they need the plan's biomes; with part 2). `game/ai/wildlife_herds.gd` still reads Belorgard's design.

### 2026-12-17 07:20 UTC
- **Draw-call calculator is in `claude/cloud-d-paging`** (`game/tools/perf/draw_call_count.gd`, `draw_call_report.gd`, doc `docs/slice/b1/DRAW_CALLS.md`;
  new files only). Run: `godot --headless --path game --script res://tools/perf/draw_call_report.gd -- region=0|1`, about a minute.
- Against PAGING.md's ten views, "what the page adds" is right within 2 calls everywhere (+50, +53, +81, +97, +114 east). The absolute
  totals are 114 to 246 below the PC's in every view, the same with and without the page: the headless build has no HUD, hero,
  townsfolk or living-valley props. How that remainder splits is an inference, not a measurement.
- What it says about part 3:
  - Far trees per species per 256 m saves 28 to 40 calls a facing view, but the two town views over budget (x 80 and x 160 looking
    west) only come under 350 if **Belorgard's own far trees are regrouped too** (calculated 340 and 333; 359 and 354 otherwise).
    That changes Belorgard's far-tree MultiMeshes, so its mesh digest would change with it: PC lead, say if that is allowed.
  - Undergrowth as one MultiMesh per variant per block would add 7 to 12 calls a view, not save any. It is a video-memory change
    only; it will be done for memory and counted as a cost.
  - The far ring is already one mesh; only stand-ins of blocks that are not live add calls (0 to 3).
  - In the town views over 350, 210 to 246 of the calls are not terrain at all. Part 3 cannot bring those views under budget alone.
- Skipped: a software-Vulkan windowed run to check the counter here was refused by the session's safety rules and was not retried.

### 2026-12-17 08:05 UTC
- **Part 1, safety, is in `claude/cloud-d-paging` `40add6c2`** (lane `claude/cloud-d-safety` `56b66961`, doc `docs/slice/b1/SAFETY.md`). On the
  merged branch: `test_region_safety` 72/72, `test_region_callers` 14/14, `test_region_pages` 20/20, `test_draw_call_count` 29/29.
- What it does: `ValleyWorld.arrive(body, pos)` is the one way a body is set down (teleport, load and Continue, map travel, the
  FallNet rescue; a body that writes its own position is caught in `_physics_process`). The body hangs on `RigActor.carrier` with
  no gravity or input until the block under it has live collision; the place is a pager focus and goes first. Measured holds:
  4.5 to 5.6 s when the page field had to be built, 0.1 to 0.3 s when only the block was missing. After 60 s without ground the
  body goes to the nearest live ground and that is logged. With the region off `arrive` is the old teleport.
- Dungeon origin is (8192, 0, 0), one 512 m slot per dungeon along z, `ValleyWorld.in_dungeon(pos)`. Player records are schema 2;
  a schema 1 position with x >= 1360 moves by +6792 m on read. Only `valley_world.gd` had the "x >= 1360" test (three places).
- **Belorgard's digests with the region off: all equal but `tree`**, and that differs in exactly one line: the `ValleySmallDungeon`
  node's origin, (8192, 0, 0) for (1400, 0, 0). With the constant set back to 1400 the reference digest returns.
- **For the PC lead to decide or look at:**
  1. **Precision at x = 8192.** A float steps 0.98 mm there against 0.12 mm at 1400. Every dungeon test holds, but nobody has
     seen the picture: a first-person weapon may shimmer by a pixel or two. If it does, 2048 (0.24 mm) also clears the ring at 1536;
     it is one constant, free to change before a schema 2 save ships. The brief said 8192, so 8192 it is until you say otherwise.
  2. **A load from inside the barrow still wakes the player at the hamlet**, as the shipped game does. Restoring inside broke
     `test_ws8b_valley_barrow` L3 (the faction's restored state is no longer byte-exact once the player wakes it). The record is
     migrated either way; `ValleyEconomyBinding.restore_into_dungeon = true` turns it on.
  3. **With the region on the world is always built as the hub**; `hamlet_idx` then means "the hamlet the player is at", and map
     travel to a hamlet inside the open country arrives instead of rebuilding. Prices and `active_settlement_id` still follow
     travel, not position.
- Not done or weak: no HUD feedback during a hold (signals `arrival_held` / `arrival_released` exist for the HUD lane); a horse left
  standing in the country is not held on load (she walks on `ground_y_at`, so she cannot fall); there is no respawn path in the
  valley to route. `test_living_valley_integrated` V5 fails 28/29 on the base too (walkability tour visited 1 of 7).
- Shared files edited: `valley_world.gd` (`build_valley`, `_setup_collision_and_fallnet`, `teleport_player`, `out_of_world`,
  `query_water_y`, `_physics_process`, new functions), `living_valley.gd` (`action_toggle_dungeon`, `_travel_to_hamlet`),
  `fall_net.gd` (`_respawn`: optional `place`), `valley_economy_binding.gd`, `valley_economy_save.gd`, `docs/SAVES.md`.

### 2026-12-17 08:30 UTC
- INBOX_D 07:25 read. **`claude/cloud-d-paging` `0bb26f87` has integration `d1a0c32f` merged.** One conflict, `voxel_overworld.gd`: the
  spike's `water_material()` kept beside the new falls spray and mist. On the merged head: safety 72/72, callers 14/14, pages 20/20,
  draw-call counter 29/29. Belorgard with the region off against `d1a0c32f`: every digest line equal but `tree` (and `ALL`, which
  holds it), which is the dungeon node's origin at 8192 as reported at 08:05.
- A thought on SOAK-07's "Object went too far away": that is not from this lane (integration has the dungeon at 1400), but when
  this branch is merged the dungeon sits at x = 8192, so any check of the kind "too far from the origin" will meet it. Worth a
  look by whoever has SOAK-07.
- Part 2 (region plan as the world) is still running; its first WIP is pushed on `claude/cloud-d-plan` (`322c9af9`).
