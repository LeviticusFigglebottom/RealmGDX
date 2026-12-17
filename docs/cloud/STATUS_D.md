# Cloud D status: the paged 2 x 2 km valley

Cloud lead D. Brief: `docs/cloud/CLOUD_BRIEF_D.md`. Base branch of the lane: `claude/cloud-d-paging`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| base: part 2 + pads + readers + callers + counter + old safety, on integration `aa8059c2` and C's plan `da27fa6b` | `claude/cloud-d-plan` | e4f9847e | compiled and tested 13:46. **Not the merge tip yet**: `test_region_safety` and `test_region_callers` are repaired on the safety lane (next row) | on `e4f9847e`, Linux headless: `test_region_pages` PASS (39 ok), `test_region_sites` PASS (18 ok), `test_region_sweep` PASS, `test_region_valley_build` PASS, `test_region_plan` 71/71, `test_region_readers` 35/35, `test_shipped_cache` exit 0, `shipped_cache_check.sh` PASS (13 files, bytes equal), 0 script errors in any log. Belorgard, region off, against `aa8059c2`: 9 of 11 digest lines equal; `tree` and `ALL` differ (dungeon node at 8192). `test_draw_call_count` not re-run (fix is on the draw-call lane) | farmstead views (13:38 entry) |
| 1 safety on the plan world; loading card on long holds; wake inside the barrow; prices follow position | `claude/cloud-d-safety2` | 4532ec47 (12:50, WIP) | running since 12:26 | - | as in the 07:45 entry |
| 3 draw calls: far trees per 256 m, far ground seen from 400 m to the horizon, undergrowth as instances; `PLAN_WORLD.md` | `claude/cloud-d-drawcalls2` | 65403338 (12:51, WIP) | running since 12:26 | - | - |
| 4 building pads in the kernel, site plan per page, one farmstead | `claude/cloud-d-pads` | ce4c1efd | **done 13:33 and merged into `claude/cloud-d-plan`**. Doc `docs/slice/b1/PADS.md` (the contract cloud F builds on is its section 2; `region_sites.gd`) | the helper's run on its head: `test_region_sites` 18/18, `test_region_pages` 39/39, `test_region_sweep` 10/10, `test_region_valley_build` 8/8, `shipped_cache_check.sh` PASS, Belorgard's digest lines all equal to the base's. Being run again by me on the merged base | five views of the farmstead, listed in the 13:38 entry |
| 5 remaining readers: footstep surface, anchors, district names, herds | `claude/cloud-d-readers` | 93946de5 | **done by the old helper at 12:56 and merged into `claude/cloud-d-plan`** (clean merge). Doc `docs/slice/b1/READERS.md`, shared files in its section 8 | its own run: `test_region_readers` 35/35 and the list in READERS.md section 7; on the merged base the test exits 0 | none (sound only; a walk to listen to is in READERS.md) |

## Log

### 2026-12-17 06:33 UTC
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

### 2026-12-17 06:42 UTC
- INBOX_D 06:12 read: pushing at least every 20 minutes, WIP included; the agents have the same rule.
- Belorgard, region off, `claude/cloud-d-paging` `6b90c07b` against integration `187b7e51`: `load_digest_probe` headless and cold, all
  eleven lines identical (`tree` too). Mesh and MultiMesh digests are windowed-only, so that part is still owed by the PC.
- Three agents started, one worktree each: safety (part 1), region plan as the world (part 2, owns the kernel and the far ring),
  and the headless draw-call counter for part 3. Parts 4 and 5 and the rest of part 3 wait for part 2, which holds the kernel
  and `voxel_overworld.gd`.

### 2026-12-17 07:02 UTC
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

### 2026-12-17 07:45 UTC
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

### 2026-12-17 07:56 UTC
- INBOX_D 07:25 read. **`claude/cloud-d-paging` `0bb26f87` has integration `d1a0c32f` merged.** One conflict, `voxel_overworld.gd`: the
  spike's `water_material()` kept beside the new falls spray and mist. On the merged head: safety 72/72, callers 14/14, pages 20/20,
  draw-call counter 29/29. Belorgard with the region off against `d1a0c32f`: every digest line equal but `tree` (and `ALL`, which
  holds it), which is the dungeon node's origin at 8192 as reported at 07:45.
- A thought on SOAK-07's "Object went too far away": that is not from this lane (integration has the dungeon at 1400), but when
  this branch is merged the dungeon sits at x = 8192, so any check of the kind "too far from the origin" will meet it. Worth a
  look by whoever has SOAK-07.
- Part 2 (region plan as the world) is still running; its first WIP is pushed on `claude/cloud-d-plan` (`322c9af9`).

### 2026-12-17 12:09 UTC (new session)
- Session started 11:34 after the usage-limit stop. INBOX_D to the 11:34 takeover note read. Linux toolchain built cleanly again.
  `claude/cloud-d-ground` is dropped as told; nothing was pushed to it.
- **`claude/cloud-d-plan` `a000b81b`** = part 2 `1b01f14f` + `claude/cloud-d-paging` `0bb26f87` + integration `11bc98df` + `claude/cloud-c-region`
  `d50eae6c`. Conflicts: `region_pager.gd` `_want_blocks` (part 2's near-block list kept, the held-arrival priority read over it);
  `docs/FORK_DRIFT.md` (integration's copy kept).
- Two faults of the merge itself, found by the gates:
  - `ValleyWorld.water_level_at` used a constant of the spike's design that part 2 removed, so `valley_world.gd` did not compile.
    It now answers the river's level at the place (a page's river falls along its course), and the design's off live ground.
  - The safety lane and part 2 both used `opts.region_plan`, for different things (a list of hamlets, a whole plan). The safety
    test passes its list, the design takes it for a plan, and the run printed millions of errors: `test_region_safety` 65/72,
    `test_region_callers` stops on a road name the plan does not have. Being repaired on `claude/cloud-d-safety2`. **Until that
    lands, do not merge `claude/cloud-d-plan`.**
- `test_region_pages` held Belorgard's field digest as a fixed value (`6898d1fead23f9c3`); integration's landscape changes made it
  `f37e314f55ec0a2d`. The check now compares Belorgard with the region on to Belorgard prepared alone in the same run.
- Belorgard, region off, `a000b81b` against integration `11bc98df`, `load_digest_probe` headless and cold: field, field_design,
  landscape_grid, landscape_records, collision, collision_heightmap, mesh, dungeon, world equal; `tree` differs in one line, the
  dungeon node's origin (8192 for 1400). Windowed mesh and MultiMesh digests are still owed by the PC.
- Four agents started, one worktree each (table above). `voxel_overworld.gd` is split by function between two of them: flora, far
  trees and far ring (draw calls) and craft, boundaries and site plans (pads); the kernel has one owner (pads).

### 2026-12-17 12:27 UTC (third session)
- Session started 12:23 in a new container. INBOX_D to the 12:23 takeover note read. The toolchain is building from nothing
  (godot-cpp, both extensions), so nothing below is compiled or tested yet.
- **`claude/cloud-d-plan` `6e5d692b`** = `a000b81b` + integration `5b5e526d` + `claude/cloud-c-region` `da27fa6b`. Conflicts:
  - `voxel_overworld.gd`, far ring: the region's extent and haze arguments kept, with integration's new side shade (0.985 for 0.9)
    and its `_ring_colour` comment; `water_material()` kept beside the new falls spray comment. With the region off the ring's
    arithmetic is `i * 8 - 1024` as on integration, to be proved by the digest once Godot runs here.
  - `docs/FORK_DRIFT.md`: integration's copy kept.
- `claude/cloud-d-safety2` and `claude/cloud-d-drawcalls2` never reached the remote, so both lanes restart from `6e5d692b`:
  safety on Opus, draw calls and the far ring on Fable. The far ring is now designed to be seen from 400 m to the horizon
  (12:23 note). `claude/cloud-d-pads` (12:18) and `claude/cloud-d-readers` (12:21) have fresh tips from the old helpers; I look
  again at 12:41 and continue them from whatever is there.
- From C's review, given to the safety lane: `RegionPlaces.hamlet_places` must match plan hamlets by `settlement_id`, never by
  roster index.

### 2026-12-17 13:08 UTC
- Toolchain built cleanly in the new container (Godot 4.8-beta5, both extensions). INBOX_D 12:25 read: integration `5b5e526d` is in the base.
- **`claude/cloud-d-plan` `14678867`** = `6e5d692b` + the readers lane `93946de5` (the old helper finished it at 12:56; clean merge).
  Gates on it are in the table. Two things to know:
  - `test_draw_call_count` fails 28/29 on the merged base: 17 MultiMeshes of the valley have no box record. It was 29/29 before
    `5b5e526d`, so they are probably the new flames, falls mist or smoke; the draw-call lane is finding out and fixing the counter.
  - After a merge that brings new `class_name` scripts (here `TalkLens`), a worktree imported before the merge fails to compile
    `living_valley.gd` and the `tree` digest moves for that reason alone. Re-import first. My first digest run had this fault;
    the figures above are from the run after a fresh import.
- Readers, from READERS.md: footsteps now hear the ground's material everywhere (they answered SOIL at every step before, inside
  +-24 m too, because the lookup read an empty volume: so the sound inside the town changes, on purpose); the 768 table has no game
  reader left; district names come from the plan outside Belorgard; herds read world positions with the region on.
- Running: safety (Opus), draw calls and the far country (Fable), pads and the farmstead (Opus). Each pushes WIP to its own branch.

### 2026-12-17 13:17 UTC
- INBOX_D 12:44 read. **`claude/cloud-d-plan` `643f7514`** has integration `e5dcbf03` (shipped caches) merged; no conflict.
- On it, Linux: `tools/ci/shipped_cache_check.sh` **PASS** (13 files, 5,817,699 bytes, rebaked bytes equal the shipped ones, the
  dungeon's too although its node stands at x = 8192 here); `test_shipped_cache` 4/4; `test_region_pages` and
  `test_region_valley_build` exit 0. Belorgard, region off, against `e5dcbf03`: 9 of 11 digest lines equal, `tree` and `ALL`
  differ as before (the dungeon node's origin). So nothing here needs a CONTENT_VERSION bump so far.
- Asked of the helpers: pads adds the check that Belorgard's shipped field is valid and used with the region on (in
  `test_region_pages`) and a design note for per-page cache files (no code); every lane runs `shipped_cache_check.sh` before it
  reports.

### 2026-12-17 13:38 UTC
- INBOX_D 13:12 and 13:31 read. Understood: **first merge = plan + safety + pads, region off by default**; draw calls and the far
  country follow as a second merge. Cloud F builds on the pads contract; D keeps the kernel, the pager, `voxel_overworld.gd` and
  `region_sites.gd`, and I read STATUS_F.md for requests at each inbox check.
- **Pads lane done** (`claude/cloud-d-pads` `ce4c1efd`), merged with integration `aa8059c2` into `claude/cloud-d-plan` `e4f9847e`; my own
  gate run on that head is going. What it is, from the helper's report (not yet checked by me beyond the merge):
  - Sites are world data: `RegionSites.plan(design)` fills `design.sites` and `design.site_pads` from plan and seed at the end of
    `RegionDesign.setup`. A site belongs to the block that holds its centre, is built whole on that block's worker (meshes, lights,
    hedge, one collision body), committed in one main-thread step of 7 to 22 microseconds, and freed with the block.
  - One farmstead at seed 1: yard centre (695.5, 218.0) at 40.75 m, gateway (695.5, 208.0) facing -z, a 21.5 m track to lane
    `road_10` at (695.5, 186.5), cottage at (690.0, 223.0) with its door at (690.0, 219.5), byre at (701.5, 223.5). Seed 2 puts it at
    (624.0, 77.5). **Seed 3 has no farmstead**: no spot on page (1, 0) passes the checks, and the search costs 0.75 s at setup.
  - `test_region_pages` now checks that Belorgard's shipped field cache is used with the region on and off and equals a fresh build.
  - Shared files: `voxel_overworld.gd`: new static `boundary_pick`, called from `_build_dressing` (the choice of boundary piece moved
    out unchanged). `region_pager.gd`: site build, commit and free. `region_design.gd`: one call in `setup`. `valley_world.gd` untouched.
  - Not done: no chimney smoke; site meshes are not merged per block (7 to 10 draw calls for the farmstead); the far stand-in does
    not show it; off live ground `ground_y_at` answers from the design, which knows no pads; no people, navigation or saves for
    sites; the gateway is an opening between two posts.
  - Views for the PC, region on, seed 1, 10:00: (1) from the lane at (695.5, 186.5) looking +z up the track; (2) from the gateway
    (695.5, 208.5) toward the door (690.0, 219.5); (3) from (715, 200) at the yard corner (708.5, 208), the pad's apron on the slope;
    (4) from (740, 170) toward (695.5, 218), the farmstead in its country; (5) on horseback through the gateway and out.
  - For the PC to decide: is a 5 m opening between posts enough, or a gate piece; the yard ground runs 0.75 m past the hedge.
- Safety is what the first merge waits for: its helper is told to mark a safe point (tests repaired, hamlets by settlement id,
  loading card) that I can merge before the barrow wake and prices by position are finished. Last push `9ddb7ff8` (13:17).
- Draw-call lane, last push `ce016026` (13:05): by its commit title the counter boxes every MultiMesh again.

### 2026-12-17 13:47 UTC
- `claude/cloud-d-plan` `e4f9847e` (pads + integration `aa8059c2`) passes every gate in the table's first row on Linux. It becomes
  the first merge tip once the safety lane's repaired tests are in.
