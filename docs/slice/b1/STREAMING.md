# B1 streaming: the pager's frame time and video memory (branch `claude/cloud-d-sitecost`, round two)

The PC lead's ride on the first merge (INBOX_D 2026-12-17 18:58) found two faults this round answers:
frames up to 163 ms after the load and 205 ms with no block live, `_step_add_body` 8.7 to 10.9 ms by itself
(budget: no frame over 100 ms); and 3.6 to 3.9 GB of video memory, 2.9 to 3.1 GB of it buffers (8 GB cards must be
able to turn the region on). Round one (sites, stand-ins, per-site readiness) is in PADS.md section 9.

## 1. One frame budget for all the pager's main-thread work

`RegionPager._process` is the pager's only main-thread work. In it:

- **The wants** (`_want_sites`, `_want_pages`, `_want_blocks`, `_want_far`) only look and dispatch. Whatever they find
  ready for the tree goes into a step of its own (`_misc_steps`), so nothing of size runs outside the budget: the far
  ground (`_step_far_ground`), a page's stand-ins and smoke (`_step_far_sites`), a quad's far trees (`_step_quad_show`
  then `_step_quad_kids`, a few MultiMeshes a step), a quad let go (`_step_unhang`). Each want is timed as a step.
- **Steps** run until `frame_budget_us` (now **1 ms**, was 2 ms; at 60 frames a second that is 60 ms of steps a second, about five blocks, where a ride at a gallop needs one or two) is spent, at least one a frame; misc steps (sites,
  prefab reads, quads, far) first, then the blocks' commits in the order their tasks finished. The frame's time and its
  longest step are kept (`frame_us`, `stats.over`, per-step histograms in `stats.steps`).
- **A block's commit**, planned on its worker (`_plan_commit`): its ground collision a 129 x 65 piece a step, eight a block
  (cut on the worker; a 129 x 129 quarter reached 2.5 ms, 99 times in 100, on the busy box), the ground body; its flora boxes 32 a step on bodies of at most 32 boxes, each body
  added in a step of its own (`_step_add_body` was a whole 32 m cell's boxes in round one: the PC's 8.7-10.9 ms); its
  decks; its buffers, one mesh or MultiMesh a step within `upload_budget_bytes` (4 MB) a frame, packed on a worker;
  then its root, and its children **a few a step** (`_step_show_kids`, 0.4 ms of them a step), so a block's meshes
  show across frames, never all at once.
- **Letting go**: shadow trees and relief tiles off (`_step_hide`, relief tiles now dropped by node in one pass, not by
  comparing whole dictionaries), then the block's nodes out of the tree a few a step (`_step_free_kids`), and freed
  **on a worker** with their meshes and buffers (`_free_unhung`); a block's tree hash and its task's output are given
  back on a worker too. Bodies one a step (`_step_free_body`).
- **Page fields** are made, set up and let go on workers (the field's tens of megabytes used to be freed on the main
  thread in `_want_pages`).
- **Sites**: a prefab surface read (`_step_site_read`) is the last step of its frame: on a card it makes the GPU wait for
  everything queued before it, so one a frame. It now copies the raw buffers only; a site's worker decodes them
  (`RegionSites.decode_raw`) where the rendering server's own decoding cost the main thread 13 ms a surface on
  average and 87 ms at worst. A site's collision goes in **128 triangles a step** (was 256: 4.2-4.9 ms on the PC), and
  its body enters the space empty with the first of them, so the commit no longer puts hundreds of shapes into the
  broadphase at once (the fence keeps walkers out until the commit, as before).

Nothing on the main thread grows with a block's size: a step is an eighth of a block's height map, 32 boxes, one buffer, 0.4 ms of
nodes, 128 triangles or one prefab surface. Not visible headless (no renderer): the GPU side of uploads, rendering
instances and pipeline compiles; the PC measures those.

### Measured headless (`test_region_stream_cost`, this shared 4-core box, load average 4 to 6)

The test loads cold at the crossroads (0, 0), then rides east to west at 33 m/s along the highroad's line (2,120 m),
and prints the pager's main-thread time in every frame (all of `_process`).

| | before (lane tip 4f0ed797 + integration, prefab fix only) | after (this round) |
|---|---|---|
| cold load: worst frame / p99 / median | 6.9 / 3.6 / 0.4 ms (with sites merged: 24.4 / 6.7 ms, reads 87 ms) | 11.5-21.0 / 4.1-5.7 / 0.3 ms |
| ride: worst frame / p99 / median | 11.6 / 2.9 / 0.4 ms (merged: 22.9 / 5.8 ms) | 12.7-27.0 / 3.2-3.9 / 0.4 ms |
| worst single step, by name | `_want_far` 17.5 ms (far ground and stand-ins added there), `_step_site_read` 87 ms merged | none structural; spikes in trivial steps (`_want_sites` 12-21 ms, a loop over 14 sites) |
| steps with p99 over 2 ms | `_step_quad_show` (5 ms), `_step_site_read` (10 ms merged), `_step_hide` (4 ms) | none of those seen 200 times or more; `_step_hide` 0.75 ms, `_step_quad_kids` 1.25 ms, `_step_site_read` 0.5 ms |
| sweep (`test_region_sweep`, 22,477 frames, sites not drawn) | | worst 12.6 ms, p99 2.17 ms, median 0.38 ms |

The worst frames headless are the scheduler's: frames over 8 ms are 10 to 25 of 11,500, each in a step that does
next to nothing (a loop over the pages), and they move between runs. The gates are: p99 under 5 ms, worst under
35 ms headless, every kind of step seen 200 times or more under 2 ms 99 times in 100. Before/after on the PC is the
lead's to measure (views below); the 163 and 205 ms frames are not reproducible headless.

## 2. Video memory by category (`tools/perf/vram_count.gd`, by calculation)

Vertex, index and instance buffers of the live tree, the renderer's own strides; each mesh once (`test_region_stream_cost`
prints the table with no block live, at the crossroads, and the most held on the ride, at (-826, 36), 52 blocks live):

| category | before | after | note |
|---|---|---|---|
| Belorgard (its own nodes) | 1,001 MB | 1,001 MB | unchanged (not this lane) |
| region ground | 536 MB | 536 MB | 9.0 M vertices at the crossroads, 37.6 bytes each with indices: one quad a 0.5 m cell (the kernel's mesher) |
| site prefabs held on the card | **583 MB** | **0** | every prefab of the valley (54 with cloud F's settlements) kept for per-part drawing; now let go once read |
| sites (live, merged) | 125 MB | 125 MB | 2 draw calls a site again (`merge_sites` back on) |
| far ground | 24 MB | 24 MB | always drawn |
| undergrowth | 0.8 MB | 0.8 MB | instanced since round two's start: was one merged mesh, 40.4 M vertices over 215 blocks on the PC |
| far trees / near trees / cover / water / stand-ins / smoke | 4.0 / 3.0 / 1.3 / 1.6 / 2.1 / 0.0 MB | same | |
| **region over Belorgard, most on the ride** | **1,154 MB** (test's formula: region - shared sites + prefabs) | **696 MB** | |

**Budget: the region adds at most 0.8 GB of buffers over Belorgard's by this calculation** (`test_region_stream_cost`
asserts it; 696 MB now). Belorgard plus region: 1.70 GB calculated (was 2.16). The PC measured 2.9-3.1 GB of buffers
against 2.16 GB calculated (x 1.4: the renderer's own buffers, the second copy of MultiMesh buffers for motion
vectors under TAA/FSR, shadow-pass instances); the same factor gives about 2.4 GB of buffers and about 3.1 GB of
video memory in all with the region on: room on an 8 GB card. To be confirmed on the PC (view 2).

System memory, the price of letting the prefab meshes go: their surfaces are kept in memory for merging and the
stand-ins, **680 MB for 54 prefabs** (raw buffers, decoded the first time a site needs them). Headless (no visuals, a
server) the prefab meshes are let go once grown. Not done: dropping the surfaces of prefabs no site near any player
needs (they can be grown again, or read from the craft job's prefab cache).

Not reduced: the region's ground (536 MB at the peak, 9.2 MB a live block). It is the kernel mesher's one quad per
cell; compressed vertex attributes (16-bit positions against each mesh's box) would save about a third but can open
hairline cracks where two blocks' meshes meet, and need the PC's eyes; a coarser middle distance is the shape lane's.

## 3. Round one kept

- A site is 2 draw calls (`test_region_far`: the farmstead 2, 10 per part), its stand-in 1 a page, 0 frames with both
  or neither; a site never holds its block; `arrive` holds only on a site not yet live (`test_region_sites`).
- With cloud F's settlements (14 sites, 54 prefabs): the far test counts one stand-in call per page with sites
  (the farmstead's page one; other pages add theirs) instead of exactly 1 in view.
- Region off byte-equal: `load_digest_probe` cold on this branch gives integration 28a14763's lines exactly, both run
  here (`ALL d1045a9eba39e530`).

## 4. Found on the way

- Integration's prefab cache (`CraftJob._grow` reads `keys[i]`) broke `RegionSites.prefab` (every growth an error):
  the job is now given its key; a prefab read whole from that cache brings its surfaces, so nothing is read back.
- `RegionPager._key_t0` was read for a growth begun before a test swapped the kit (an error in `test_region_sites`).
- `test_region_sites` waited a fixed 10 s after the farmstead's block for its arrivals; the site follows its prefabs,
  and the longhouse grows in 5 s on a quiet box and 11-14 s on a busy one, so it now waits for the site's commit (two
  minutes at most), then 10 s. Its last check counted every site fence in the valley; with cloud F's settlements other
  live blocks' sites can still be coming, so it counts the farmstead's own.
- `test_region_sweep`'s memory baseline is now taken once the sites' prefabs have all grown (a world-lifetime cache:
  54 prefabs with the settlements took 42 s, and were counted as a leak).

- **test_region_safety W1 flake** (INBOX_D 10:09, about 1 run in 3): with two jobs the pager started the neighbour block
  28 m away beside the held arrival's block, and either could go live first. `_want_blocks` now starts no other block
  while a held arrival's block builds (the PC lead's patch, applied as given, with its W1 diagnostic line). Proved with
  a planted delay, not committed: the held block (1, 0) (2, 2) made 400 ms slower (its job 630 ms): W1 passes, the
  held block first (`W1 diag` line), 83 of 83; then two plain runs, 83 of 83 each.
- **Worker threads and the scene tree** (the `propagate_notification()` error and signal 11 seen once on the shape
  branch): on this branch every node enters or leaves the tree in a main-thread step. Workers only build branches that
  are not in the tree (`_block_task`, `_quad_task`, `_site_task`, `_far_ground_task`, `_far_sites_task`) and free nodes
  already taken out of it (`_free_unhung`); a block's task output and tree hash are dropped there as plain data (their
  nodes are in the tree and only lose a reference). No region run of this round printed that error (all logs searched).
  Its source on the shape branch is not found here.

- **Merged with integration 28a14763** (cloud F's dressed settlements, D places): `RegionSites.build` keeps F's
  dressed path (buildings as one shadow-casting "Structures" mesh, now through the upload steps; small props in the
  dress mesh; the dress's own smoke) and feeds it from the merged surfaces. A part with a `look` now has one prefab key
  everywhere (`RegionSites.part_key`): before, the pager asked for and read the plain key while the prefab was stored
  under the styled one, so 427 MB of dressed buildings' meshes stayed on the card and their surfaces were never read.
  Dress props drawn by their own mesh ask `RegionSites.prefab_drawable` (a let-go mesh made again from its surfaces
  and kept: 16.5 MB held). The page smoke leaves out dressed sites (their dress smokes while live, to 260 m, inside
  the 416 m at which a block is live). Edit outside the lane: `settlement_dress.gd` `_prefab`, one line.
  After the merge: region 693.5 MB at the most on the ride (710 MB with the kept props), surfaces in system memory
  612 MB for 54 prefabs.

- **test_region_safety W2 (and the entrances branch's W1) after the settlements' merge** (the lead's two runs 82 of
  83: "W2 the two on foot stand on live ground ((600, 27.3, 100), (640.5, 29.7, 30))"). Not block (600, 100): the
  first body there stood on live ground; the second, c, was still falling at 640.5. Found with the pager's log and
  per-block stamps (asked, job start, job end, seen, live) in the test, cold, fresh XDG_DATA_HOME:
  1. *A held block's commit waited in line.* With the main-thread budget at 1 ms a frame a block's commit takes tens
     of frames, and `_run_steps` committed in the order the jobs finished, after every misc (site) step. The held
     block (1, 0) (2, 2) finished its 89 ms job at 29.9 s and went live at 37.0 s, behind four blocks near home; in
     W2 it was even behind its own release (let go 4 s after the test saw it go: a block being let go cannot be asked
     for again). Holds lasted 4 to 31.6 s. Fix: `RegionPager._held_to_front` moves a block in the commit queue that a
     held place lies on (committing or being let go) to the front, and its steps go before the misc steps. W2's
     holds now 2.4 to 4.3 s.
  2. *Set down a step from an unloaded block.* c is written to (650, 30); the fence of its unloaded block pushes it
     out to x 639.9, in block (2, 2). Released there with block (3, 2) still to come, the run it was told while held
     carried it over x 640 the same frame, and it was held again (0.4 to 0.6 s), then fell 1.6 m (the live ground at
     (640.5, 30) is 1.6 m under the design's) and had not landed at the check 90 frames on. The world was right to
     hold it the second time; the fault was letting go a body 0.1 m from ground still to come. Fix: a hold is let go
     only when the ground `RegionPager.HELD_REACH_M` (2 m) round it is live too (`ValleyWorld._ground_live_round`,
     points that can never have ground skipped), and the pager brings every block within 2 m of a held place first.
     c is now held once (set down at 639.9 after 3 to 4.3 s) and stands at the check. Shared file:
     `valley_world.gd` (`_tick_holds` release test, new `_ground_live_round`).
  Runs here: with neither fix 5 of 5 passed, but the holds took 4 to 31.6 s and c's second hold 0.4 to 0.5 s (the
  lead's two failures were the late tail); with the commit-order fix alone 1 of 5 failed exactly as the lead's did
  (c re-held 0.6 s, 0.83 m over the ground and not on the floor at the check, load 4.7); with both, 5 of 5 pass 83 of
  83 (load 4 to 7), c held once.
- **The entrances branch's W1** (claude/cloud-d-entrances 86f5b4b2, which has the older pager) is another cause, also
  from the settlements: its `_warm_task` grows every site prefab in ONE low-priority task, and the pool has one
  low-priority thread on 4 cores, so the held block's job (also low priority) waits for all 56 prefabs: run here,
  "block (1, 0) (2, 2) live: job 81 ms, 43293 ms after it was asked for", the hold 44.0 s (the lead's 60 s timeout is
  near). Passing `true` (high priority) to that one `add_task` (region_pager.gd line 202 there): the hold 2.2 s, 83 of
  83. This branch grows prefabs one at a time at high priority (GROWERS), so it never had it; on merge the entrances
  branch takes this pager, and the commit-order and edge fixes above are needed there as well.

## 5. Views for the PC lead (region on, seed 1, default New Journey, 10:00)

1. **First crossing, frame times.** From Belorgard's west edge ride west along the highroad at a gallop to (-826, 36).
   Record the worst frame, frames over 100 ms and over 50 ms. Before: 163 ms after the load.
2. **Video memory.** Stand at (-826, 36) facing west (-x) once the ground round you is in (about 10 s): read video
   memory and its buffers. Calculated: 1.70 GB of buffers (Belorgard 1.0, region 0.70). Before: 3.6-3.9 GB, buffers
   2.9-3.1 GB.
3. **No block live.** Load or teleport to (0, 0) at the crossroads, region on: frame times of the cold load (before:
   205 ms in the "no block live" case).
4. **The farmstead hand-over.** From (250, 150) facing the farmstead (695.5, 218), ride in: the stand-in gives way to
   the live site near 416 m without a frame over 100 ms; then (695.5, 186.5) facing +z: the farmstead whole, 2 calls.
5. **Blocks showing across frames.** At view 1's ride, look for ground or flora appearing piece by piece at the edge
   of the far plane (400 m; blocks are wanted at 416 m): it should be hidden by distance, and must not be seen near.

## 6. Not done

- Settlement draw calls (INBOX_D 10:09: far tree tiles 50-107, region terrain blocks 66-93, sun cascades 100-120 at
  Draunbrook; target under 350): not started this round (time). The asks stand: far-tree tiles merged or coarser far
  off, far terrain one mesh a page, no shadows from far tiles beyond their cascade.
- Region ground buffers (536 MB at the peak): see section 2.
- The prefab surfaces in system memory (680 MB with the settlements): not yet let go when no site near a player needs
  them.
- Nothing here is measured on a GPU: uploads, instance creation and pipeline compiles are the PC's (section 5).

## 7. Gates (commit in the report)

| Gate | Result |
|---|---|
| test_region_pages | PASS, 39 of 39 |
| test_region_safety | PASS, 83 of 83, three runs on the tip (load 4.2 to 5.2), and two more with both fixes before the merge of 6453f306; with the commit-order fix alone one run of five was 82 of 83 (section 4) |
| test_region_callers | PASS, 15 of 15 |
| test_region_readers | 34 of 35: "region off: the same 116 animals ... (digest dde65441bdbb1b43)" fails; bare integration 6453f306 fails the same check the same way (its creatures' keep-out changed the herds; the test's HERDS_OFF_DIGEST is stale), not this lane |
| test_region_places | PASS, 31 of 31 |
| test_region_sites | PASS, 25 of 25 |
| test_region_far | PASS, 24 of 24 |
| test_region_sweep | PASS, 10 of 10 |
| test_region_valley_build | PASS, 8 of 8 |
| test_region_stream_cost | PASS, 5 of 5: region 718.7 MB of 0.8 GB on the ride |
| test_draw_call_count | PASS, 34 of 34 |
| load_digest_probe, region off, cold | every line equal to bare integration 6453f306's, run here on both (`ALL 7dcf7e39e2a9d9f7`) |
| shipped_cache_check | not run: no world data changed |

Shared files edited: `game/world/settlement/dress/settlement_dress.gd` `_prefab` (one line, cloud F's file); `valley_world.gd` (`_tick_holds`'s release test, new `_ground_live_round`, section 4); none of `voxel_overworld.gd`, `voxel_terrain_field.gd`, `launcher.gd`
(the pager reads `VoxelOverworld._relief_tiles` as before, and now replaces its contents in place in `_step_hide`).
Lane files: `region_pager.gd` (`_process`, `_exit_tree`, `_run_steps`, `_want_pages`, `_page_task`, `_want_far`,
`_want_sites`, `far_ready`, `far_sites_ready`, `_want_blocks` (held block alone, HELD_REACH_M), new `_held_to_front`, `_step_site_shape`, `_step_site_commit`, `_step_hide`, `_plan_commit`, `_quarters`, `_step_ground_quarter`,
`_step_free_kids`, `_step_key_ready`, new `_step_quad_kids`, `_step_far_ground`, `_step_far_sites`, `_step_unhang`,
`_free_unhung`), `region_sites.gd` (`prefab`, `read_surface`, `mark_key_ready`, `build`, `_mesh_of`, new
`_surface_arrays`, `raw_decodable`, `decode_raw`, SHAPE_TRIS), tests `test_region_stream_cost`, `test_region_far`, `test_region_safety` (W1 diagnostic line, W2 diagnostic on failure), `test_region_sites` (`_run` wait, `_slow` fence count),
`test_region_sites`, `test_region_sweep`.
