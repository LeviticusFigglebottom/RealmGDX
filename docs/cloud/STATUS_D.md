# Cloud D status: the paged 2 x 2 km valley

Cloud lead D. Brief: `docs/cloud/CLOUD_BRIEF_D.md`. Base branch of the lane: `claude/cloud-d-paging`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: spike + integration `187b7e51` + C's region plan `ad0d6ad7` + callers | `claude/cloud-d-paging` | ccd7b8c6 | merged, conflicts settled, pushed | `test_region_pages` 20/20, `test_region_plan` 66/66 (Linux, 4 cores). Belorgard with the region off: every `load_digest_probe` line equals integration `187b7e51` (headless, cold, ALL `95ddd42d37cc5afe`) | none |
| 1 safety (hold until ground is live, dungeon at x = 8192, world position over `hamlet_idx`) | `claude/cloud-d-safety` | - | running since 07:05 | - | - |
| 2 region plan as the world (`RegionDesign` from C's plan, noise in the kernel, all pages, outer rise) | `claude/cloud-d-plan` | - | running since 07:05 | - | - |
| 3 draw calls (headless count first; far trees per 256 m, far ring, undergrowth as instances after part 2) | `claude/cloud-d-drawcalls` | - | running since 07:05: the headless counter, calibrated against PAGING.md's table | - | - |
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
