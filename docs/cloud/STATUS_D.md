# Cloud D status: the paged 2 x 2 km valley

Cloud lead D. Brief: `docs/cloud/CLOUD_BRIEF_D.md`. Base branch of the lane: `claude/cloud-d-paging`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: spike + integration `187b7e51` + C's region plan `ad0d6ad7` | `claude/cloud-d-paging` | 6b90c07b | merged, conflicts settled, pushed | `test_region_pages` 20/20, `test_region_plan` 66/66 (Linux, 4 cores). Belorgard with the region off: every `load_digest_probe` line equals integration `187b7e51` (headless, cold, ALL `95ddd42d37cc5afe`) | none |
| 1 safety (hold until ground is live, dungeon at x = 8192, world position over `hamlet_idx`) | `claude/cloud-d-safety` | - | running since 07:05 | - | - |
| 2 region plan as the world (`RegionDesign` from C's plan, noise in the kernel, all pages, outer rise) | `claude/cloud-d-plan` | - | running since 07:05 | - | - |
| 3 draw calls (headless count first; far trees per 256 m, far ring, undergrowth as instances after part 2) | `claude/cloud-d-drawcalls` | - | running since 07:05: the headless counter, calibrated against PAGING.md's table | - | - |
| 4 building pads, site plans per page, one farmstead | - | - | waits for part 2 (one owner of the kernel at a time) | - | - |
| 5 remaining callers of PAGING.md section 4 | - | - | waits for part 2 | - | - |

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
