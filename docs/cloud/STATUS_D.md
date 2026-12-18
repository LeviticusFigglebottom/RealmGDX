# Cloud D status: the paged 2 x 2 km valley

Cloud lead D. Brief: `docs/cloud/CLOUD_BRIEF_D.md`. Base branch of the lane: `claude/cloud-d-paging`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| Settlements of the country read from the plan | `claude/cloud-d-places` | dff6cef5 | **merged** by the PC (integration `28a14763`) | as reported 11:40 and 12:45 | six views, 11:40 entry |
| **test_region_pages: the shipped field check** (INBOX 11:43) | `claude/cloud-d-pagescheck` | **f45d3dcc** (from integration `28a14763`, test file only) | **READY** (14:15 UTC 12-18) | pages PASS three ways: clean user dir, a user cache left by an earlier run, and no shipped files | none |
| FIRST MERGE: plan + safety + pads | `claude/cloud-d-plan` | 350d174b | **merged** by the PC (integration `292dada3`) | as reported 18:36 12-17; Windows suites all 0 (INBOX 19:25) | farmstead five views, safety three views (13:38 and 14:06 entries), if not yet taken |
| SECOND MERGE: draw calls, far country, site fixes | `claude/cloud-d-country` | 2f61f2d2 | **merged** by the PC (integration `3e2e735d`); Windows equals Linux on every parity line (INBOX 22:51) | as reported 18:31 12-17 | nine far-country and three draw-call views (14:06 entry), if not yet taken |
| Sites cheap, seen from afar, never hold a block; frames over 100 ms and video memory (ride faults 2 and 3); held block alone (INBOX 10:09) | `claude/cloud-d-sitecost` | **05417846** (integration `6453f306` merged) | **READY** (16:20 UTC 12-18) | safety 83/83 three runs (load 4.2 to 5.2) and two more before the merge, pages 39/39, sites 25/25, callers 15/15, places 31/31, far 24/24, sweep 10/10, valley_build 8/8, stream_cost 5/5 (718.7 MB of 0.8 GB), draw_call_count 34/34, region-off digest equal to bare 6453f306; readers 34/35 = bare integration (stale herd digest, see 16:20) | three hold views, 16:20 entry; five views, STREAMING.md |
| The shape of the land, **kernel ABI 3**, rim over every eye | `claude/cloud-d-shape` | **18d27282** (integration `eaaf71f4` merged) | **READY** (14:55 UTC 12-18) | pages 42/42 (pads level 0 of 241356 off), sites 21/21, places 31/31, plan 71/71, callers 18/18, readers 35/35, safety 83/83 twice, far 36/36, draw_call_count 32/32 twice, parity GD = native, region-off digest equal, shipped cache PASS | PLAN_WORLD.md 9a views 5 to 7, 9, 10 and new view 12 |
| Dungeon entrances, step 2 of the roster proposal | `claude/cloud-d-entrances` | 86f5b4b2 (integration `28a14763` merged) | done; **not ready** until W1 at block (600, 100) is understood (same cause as sitecost's W2, most likely) | entrances 35/35 (new), places 31/31, sites, pages PASS, callers 15/15, settlement planner, places and reasons 53/53, player_words, data_tools 55/55; safety 81/83 (W1) | five views, 15:05 entry |
| Settlement views under 350 draw calls (INBOX 10:09) | `claude/cloud-d-drawcalls3` | **564ffdc4** (integration `6453f306` and sitecost `d00efde2` merged) | done; **ready once sitecost is**, since it carries sitecost | draw_call_count 38/38 (every settlement view under 350 by calculation; worst 240), far 25, pages PASS, sites PASS, safety 83/83 once, region-off digest equal to bare 6453f306 | seven settlement views, 16:05 entry |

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

### 2026-12-17 14:06 UTC
- No new INBOX_D message since 13:31. STATUS_F.md has no request for D yet.
- **Safety lane done** (`claude/cloud-d-safety2` `1118eb05`, Opus), merged into `claude/cloud-d-plan` (fast-forward, same commit). From its report;
  what I have checked myself so far is `test_region_safety` 83/83 and `test_region_callers` 15/15 on the merged head, the rest is running:
  - The option clash is gone: hamlet places come from the plan the design was built from, matched to the roster by `settlement_id`
    only (C's review note); unmatched and synthetic plan hamlets are left out.
  - **A real fault the plan world showed:** open pages reach x = 1280, past the unseen wall at 1072. `arrive` corrected far-off places
    onto x = 1278 and the net then threw the body back. `ground_can_be_at`, `nearest_ground` and `nearest_live_ground` now stay inside
    `world_bounds`.
  - Checks of the one-page spike that meant nothing on 24 open pages were replaced by the same check on the plan world, not loosened;
    the table is SAFETY.md 8.2.
  - **Loading card:** `game/ui/arrival_card.gd` raises a `LoadingVeil` once any local player's hold has lasted 0.4 s and lowers it on
    release. In the real valley it came up 425 ms into a 1,898 ms hold. Limit: one full-screen layer, so in split screen it covers
    every view while one local player waits, and it swallows input while up.
  - **Waking inside the barrow is on** (`restore_into_dungeon = true`). Cause found: the restore wakes nothing; the faction is exact
    at restore and through its first ticks, and changes on the AI's first 10 Hz step because it senses the player in its halls. The
    old tests had frozen the barrow with a runtime-only hold that is not saved. L3 now checks: faction byte-exact before its first
    tick, the slot's record byte-exact, the player within 1 mm of the saved place, then the barrow runs on. No change to the save
    format or the dungeon's bytes. A schema 1 barrow record loads inside the barrow at x = 8192.
    Suites: `test_ws8b_valley_barrow` 7/7, `test_valley_spell_barrow` 6/6, `test_ws8_valley_dungeon_combat` 6/6, `test_ws8b_barrow_save`
    11/11, `test_ws8b_ranged_spells` 8/8, `test_ws8b_species_hooks` 10/10, `test_ws8c_barrow_fire_save` 11/11, `test_ws8c_lurk_lock` 6/6,
    `test_ws8_dungeon_occupants` 11/11.
  - **Prices follow position, region on only:** `ValleyWorld.hamlet_containing(pos)`; `ValleyEconomyBinding.follow_place` every 0.25 s
    moves each slot's location with its own position (the last hamlet is kept between hamlets); `active_settlement_id` and the market
    follow the host's local slot only, because a session has one market.
  - Shared files: `valley_world.gd` (`_region_hamlet_places`, `ground_can_be_at`, `nearest_ground`, `nearest_live_ground`, new
    `hamlet_containing`); `valley_economy_binding.gd` (`restore_into_dungeon`, `apply_restored`, `after_world_ready` one line, `_process`
    two lines, new `follow_place`); `region_places.gd`. New `ui/arrival_card.gd` and its test. Not touched: `living_valley.gd`,
    `region_pager.gd`, `fall_net.gd`.
  - Views, region on: (1) teleport from Belorgard to (600, 30, 100) facing east at noon: the card during the hold; (2) plan hamlet 1
    of the seed 42 journey from about (-360, 15, -520) looking at its centre; (3) save in the barrow near (8187, 1.5, -3), Continue,
    the barrow at that spot.
- **PC lead, this one matters for "many settlements": with a real Chronicle no outlying hamlet is a place in the country.** The
  session roster (`ValleyMap.build_from_chronicle`) takes the lowest settlement ids; the plan takes the settlements nearest the hub.
  They share only the hub (seed 42: 1 of 4). So map travel to any roster hamlet still rebuilds the world, and prices by position
  only ever see Belorgard. The fix is outside D's files: build the roster from `plan.inputs.settlement_ids`, or build the plan from
  the roster's ids. C noted the same from its side. Who takes it: C, F or the PC?
- **Draw calls and the far country done** (`claude/cloud-d-drawcalls2` `d6265a67`, Fable); second merge. Everything is calculated
  headless; nobody has seen the far ground's colour or tone on a screen. From its report:
  - **The budget is not met with the region on.** Region round the town costs +56 to +83 calls at the crossroads. World part of 488
    town-facing views: 155 to 212, median 184; with the spike's median town overhead of 185, 460 of 488 are over 350. In open
    country the worst is 314.
  - **Far trees per 256 m save 1 to 17 calls a view at a 400 m far plane, not the 28 to 40 forecast** (two views gain 1 and 2). A
    block's near trees end 150 m from the block, so the quad's far mesh only starts about 240 m out and blocks keep their own to
    330 m. It pays with a longer view. On for pages; for Belorgard behind `REALM_FAR_TREES_256` (off): x 80 west 103+15 to 110+15,
    x 160 west 130+17 to 125+17; with a far plane past 800 m it saves 36 to 46 in views back at the town.
  - **Far ground, new:** one mesh per open page (24), from the design alone, always drawn, 1 m at nearest and 2.5 m on average under
    the live ground, tinted for woods, river and roads. It replaces the per-block stand-ins, which stopped at 560 m and left
    nothing between live blocks and the ring. With the ring: 3 to 6 calls at 400 m, 9 to 13 from the town with a long view, 21 at
    most. Built by 24 worker jobs, 43 to 65 ms a page with the kernel; 727,964 vertices, about 37 MB (calculated). The ring's haze
    now starts from clear at its inner edge. Region off: ring byte-identical.
  - To judge on screen: beyond live ground the land sits about 2.5 m lower; far trees over it stand that much above; the far river
    is a blue strip at bed level.
  - Undergrowth as instances: a switch, off (`RegionPager.under_instanced`). Unchanged in 18 of 28 views, +2 to +10 in the rest;
    40.4 M merged vertices over 215 blocks against 7,982 instances.
  - The counter's 17 MultiMeshes without a box: 16 cover meshes of town tiles and `FallsRocks`; fixed in the counter, check still strict.
  - What the world dump shows that looks wrong (PLAN_WORLD.md): the mountains are an even square frame; passes and gorges are
    ruler-straight slots; the river meets an 8.6 m rock step at Belorgard's north rim; Belorgard shows as a square in the ground
    map; highroads reach 18 % over 10 m in five of seven stretches. Not tested anywhere: Windows against Linux bit parity.
  - Shared files: `voxel_overworld.gd` (`_build_far_ring` haze origin, region only; `_build_flora` hook; new `_group_far_trees`, var
    `far_trees_256`); `region_pager.gd` (far ground, quads; the stand-in code removed). No kernel change. `valley_world.gd` untouched.
  - Views, region on, seed 1, clear, far plane as long as it goes (north is -z): (1) crossroads (0, 0) E, S, W, N at 12:00;
    (2) (512, 113) east 12:00; (3) (512, 113) west 17:00; (4) (1000, 460) heading 290 at 12:00; (5) (1000, 460) east 12:00;
    (6) river bank near (-300, 600) north 09:00; (7) near (40, -420) south 12:00, the rock step; (8) near (600, 300) full circle
    12:00; (9) (0, 0) east at 06:30 and 20:00. Draw calls to measure: (160, 160) and (96, 224) heading 337; the ten highroad views
    again; (768, 367) west with `REALM_FAR_TREES_256` off and on.
  - For the PC to decide: Belorgard's far-tree switch once the view is longer; undergrowth instancing; the far ground's tints and
    its 2.5 m sink; how to get the region-on town views under 350 (measure the town overhead again, or near trees per quad at about
    2.6 times the near-tree triangles, not built); whether page far trees should reach past 480 m.
- New helper since 13:58, `claude/cloud-d-sites2` (Opus): the design's height answers learn the pads (off live ground a yard reads
  metres off today), a failed site search made cheap (seed 3: 0.75 s at design setup), `arrive` inside the farmstead.

### 2026-12-17 17:40 UTC (fourth session)
- Session started 17:32 in a new container after the usage-limit stop near 14:06. INBOX_D to the 17:31 note read. The toolchain is
  building from nothing, so nothing in this entry is compiled or tested yet.
- **`claude/cloud-d-plan` `350d174b`** = `d8989a1b` (plan + safety + pads + readers, integration `5c7e1292`) + integration `0df08346`.
  The merge had no conflict. This is the candidate for the first merge (plan + safety + pads, region off by default); it is **not
  ready** until my gate run on it passes here. Gates follow in the next entry.
- Still apart, for the second merge: `claude/cloud-d-drawcalls2` `d6265a67` (draw calls, far country) and `claude/cloud-d-sites2`
  `a9fb04c1` (design heights learn the pads, cheap failed site search, arrivals on a site). Both get the new base merged and are
  gated again.

### 2026-12-17 18:36 UTC
- No new INBOX_D message since 17:31. Toolchain built cleanly here (Godot 4.8-beta5, three extensions with `realm_figure`).
- **READY TO MERGE: `claude/cloud-d-plan` `350d174b`** = plan + safety + pads + readers + callers + counter on integration
  `0df08346`. Region off by default. Gate numbers are in the table; all pass, 0 script errors.
  - Belorgard, region off, `load_digest_probe` headless and cold (`REALM_NO_FIELD_CACHE=1`), against `0df08346` taken in the same
    hour on this box: field `6bdb5b12793e285d`, field_design, landscape_grid, landscape_records, collision, collision_heightmap,
    mesh, dungeon, world all equal. `tree` differs in exactly one line (`ValleySmallDungeon` at (8192, 0, 0) for (1400, 0, 0)),
    and `ALL` with it. Windowed mesh and MultiMesh digests are still owed by the PC.
  - `shipped_cache_check.sh` PASS: rebaked bytes equal the 13 shipped files, so no CONTENT_VERSION bump.
  - Kernel: `gdx/src` differs from integration (the design's noise and heights, pads). Source only is committed; the PC builds
    the DLL. The GDScript path stays the reference and `test_region_pages` holds the parity checks.
  - Shared files edited against integration, by function: lists in SAFETY.md sections 7 and 8.6, CALLERS.md, READERS.md
    section 8, PADS.md; in short `valley_world.gd`, `voxel_overworld.gd`, `voxel_terrain_field.gd`, `living_valley.gd`
    (`action_toggle_dungeon`, `_travel_to_hamlet`, anchors), `fall_net.gd` (`_respawn`), `valley_economy_binding.gd`,
    `valley_economy_save.gd`, `game/mounts/horse_terrain.gd` (`on_road`), `valley_grounded_props.gd`.
  - Views: farmstead (13:38 entry, five), safety (14:06 entry, three: the card during a hold, plan hamlet 1, Continue in the barrow).
  - Being run now, not a condition I set for "ready": the core headless CI list on this tip. I write its result here.
  - My slip, corrected: the first `shipped_cache_check.sh` run failed with exit 127 because `$GODOT` was not set; the result
    above is from the run with it set.
- `claude/cloud-d-country` (new) carries the second merge: the first merge plus draw calls, the far country and the site fixes.
  Gates on its merged head come next.
- New helper (Fable) on `claude/cloud-d-shape`: the faults PLAN_WORLD.md section 8 names (the river's 8.6 m rock step at
  Belorgard's north rim, the even square mountain frame, ruler-straight passes, highroads over 16.5 %). It will change region
  pages, never Belorgard; it is a third merge.

### 2026-12-17 18:31 UTC
- Clock correction: the entry above was written at 18:17, not 18:36 (I guessed the time; `date -u` is used from here on).
- No new INBOX_D message since 17:31.
- **Second merge ready: `claude/cloud-d-country`** (commit in the table). Gates in the table, all pass. `test_region_far` prints 15
  checks here; the 14:06 entry's "35/35" was the helper's figure and I cannot confirm it. `test_region_sites` is 21 checks with the
  site fixes in (design heights know the pads off live ground, a failed site search is cheap, arrivals inside a site).
- New helper (Opus) on `claude/cloud-d-sitecost`, with cloud F's 30 buildings a valley in mind: a site's part meshes merged per
  material on the block's worker (7 to 10 draw calls for the farmstead today), a far stand-in for every site inside the page's
  far ground so that a hamlet does not appear from nothing at 480 m, smoke as instances, and the counter taught to count sites.
- The core headless CI list on the first merge tip is still running (three helpers share the four cores); 39 suites done, no failure so far.

### 2026-12-17 18:50 UTC
- No new INBOX_D message since 17:31. Integration is still `0df08346`.
- **First merge tip moved by one commit: `claude/cloud-d-plan` `e8cf0ed4`** = `350d174b` + a new file,
  `game/world/region/tools/region_parity_digest.gd`. Nothing else changed, so the gates of `350d174b` stand. `claude/cloud-d-country` has it too.
  - **PC lead, please run it on Windows with the kernel you build** (region need not be on; about 20 s):
    `godot --headless --path game --script res://world/region/tools/region_parity_digest.gd`. Linux, seed 1, both tips, kernel on:
    `plan 336fd4d0c403c3c8`, `design_gd ca9af127703f99a3`, `design_native ca9af127703f99a3`, `sites 7b87ef511ca9db0d`,
    `bel f37e314f55ec0a2d`, `page 1,0 501ae4cabebe331e`, `page -1,1 13ee9eb6d67b7462`, `page 2,2 76192fc34514ef8e`,
    `page -2,-1 5a912fcac0d9f762`, `ALL 2232472b87c9b65a`. Any line that differs on Windows is a parity fault of mine. This is the
    first Windows-against-Linux check this lane has; until you run it, "same world on both" is unproved.
- Core headless CI list on `350d174b`: one failure so far, `test_ride_pose` (CLEAR, walk 24 and gallop 25 of 2160 samples), the
  one your 17:31 note lists as open on integration and owned by combat-anim. The list had not finished when I wrote this (the
  box is shared by three helpers); the final count follows.
- **Cloud F's ask is taken** (STATUS_F: a block with sites waits until every prefab of the valley has grown, about 60 s, and an
  arrival falls back to the nearest live ground): the site-cost helper does it first. Ground and collision never wait for a
  building; a site follows when its own prefabs are ready; growth is ordered by need. WIP is on `claude/cloud-d-sitecost` `55a9b2a4`.
- **Shape lane, first round** (`claude/cloud-d-shape` `7c0040f2`; from the helper's report, my own run is going):
  - River: Belorgard's own channel above its falls is a **dry bed in its frozen cells**, and its bed at the north border stands
    7 m over the level the plan gives the river (10.94 m against 17.75 to 18.0 m). So the fix lifts the river and the valley
    floor north of Belorgard (7.9 m at the border, fading to 0.2 m at the north bound and to nothing 440 m from the river), and
    with the region on **one water mesh is drawn inside Belorgard's square**, down its upper channel from 18.95 m at the border
    to 11.95 m at the lip of the falls. No Belorgard cell changes; region off is untouched. Dump tool "least depth of water
    over its bed": -8.60 m before, 0.30 m after (not like for like: the tool now reads Belorgard's water as drawn).
  - Mountains: the rise is a seeded foot lattice with shoulders, a bench, a crest scaled 0.45 to 1.7 and bays. Foot on 16
    compass rays 720 to 1,356 m (was 976 to 1,324); crest 161 to 552 m, s.d. 115 m (was 193 to 387, s.d. 44): high north-west,
    low south. Passes and gorges wander up to 80 m and vary 0.55 to 1.65 in width; up to three blind side valleys.
  - Highroads: steepest 10 m stretch 15 % on every highroad (five were 18 %); the bed is held to 14.5 %.
  - Ground cover: Belorgard's woods and floor run on 36 to 150 m past its border by a seeded noise.
  - Kernel: ABI 3, no new operations (+ - * /, sqrt, floor, min, max, abs). Old DLLs fall back to GDScript.
  - The helper changed one check of mine: the closing-rise check in `test_region_pages` now starts where the rise begins, not
    80 m inside the bounds, because the foot can stand further in. I have read the reason and accept it; under the old window
    the new land fails 24 of 352.
  - Sites did not move (farmstead still at (695.5, 218.0)); hamlet `ground_y` north of Belorgard is up to 4.25 m above the plan's.
- **PC lead, two decisions on the shape lane:**
  1. With the region on, Belorgard's upper channel has water where the approved village has a dry bed (behind the falls, z < -177,
     a place the old rim hid). I think the dry bed was never meant to be seen, but it is a change inside Belorgard's square, so it
     is yours to allow. Views 10 to 12.
  2. The design now overrides the plan north of Belorgard. The lasting fix is in C's planner: `river.surface_y` at Belorgard's
     border should cover Belorgard's bed (18.95 m). The request is written in PLAN_WORLD.md section 8a on the shape branch; the
     lift does nothing once the plan does this.
- Known weak points of the first round, now being worked on: the reach is not water to `query_water_y` (no wading or splash
  there); on a bench behind a shoulder the unseen wall crosses walkable ground; ground up to 2 m under the river's level 100 m
  from it at (24, -328); design setup 190 to 360 ms at prepare (was 134).

### 2026-12-17 19:05 UTC
- INBOX_D 18:58 read. Thank you for the ride and the numbers. Answers, by your fault numbers:
  1. **Welcome card in the pictures: fixed** on `claude/cloud-d-country` `54d94425` (`game/tools/region/region_ride.gd` only): after the
     valley is up the tool answers the start choice of "The Road In" with "skip", closes the panel if it is up, hides the card and
     prints `region_ride: orientation answered (...)`. Compiled here; **not run**, since it needs a window. If the card is still in
     a picture, that printed line says what state the line was in.
  2. **Frames over 100 ms**: taken by the pager helper (second round on `claude/cloud-d-sitecost`): split `_step_add_body` and every
     other body step, one frame budget for all the pager's main-thread work, showing meshes across frames instead of at once
     (the buffer uploads are invisible headless, so that part is done blind and said so), and a headless measure of the pager's
     worst main-thread milliseconds in a frame. A finding from its first round that bears on this: the physics server builds a
     concave shape's tree on the main thread whichever thread asks; adding the farmstead's body in one step took 75 to 137 ms.
  3. **Video memory**: same helper: the buffers accounted by category by calculation, the bulk fixed (merged undergrowth is 40.4 M
     vertices over 215 blocks, my first suspect), and a budget: region on adds about 1.0 GB of buffers over Belorgard alone at High.
  4. **Terraces as contour lines** and **the flat green plane under the far ground**: the shape helper, as items 6 and 7 of its
     second round, faded in from Belorgard's border so that the border stays unseen and no Belorgard cell changes.
- Your rule is understood: the shape lane says "ready" only after its second round and my own gate run. Its first round passed my
  run on `3f189f4b` (pages 41/41, far 15/15, sites 21/21, safety 83/83, sweep 10/10, valley_build 8/8, callers 15/15, readers 35/35,
  draw_call_count 32/32, 0 script errors). Its parity lines at that commit, Linux, seed 1 (they will change with the second round):
  `design_gd` = `design_native` = `3a2dec4c422e61da`, `ALL 1b1711979e99ee8a`.
- Shape, second round so far (`5e48bc4a`): the reach is water to `query_water_y`, `water_level_at` and `is_walkable`, region on
  only. The helper is told that every reader of water must agree with what is drawn (your condition).
- **Site-cost lane, first round** (`claude/cloud-d-sitecost` `da325582`, from the helper's report; my run is going):
  - **F's ask, done:** a block's task builds only ground, water, collision and flora and goes live by itself; each site has its
    own task once its own prefabs are ready; prefabs grow by need (a held arrival first, then nearest any player). Until a site is
    in, a box over its footprint keeps walkers out and `collision_live` is false there, so `arrive` on a site holds and elsewhere
    on the block does not. With every prefab made 6 s slower: off-site arrival set down in 0.66 to 1.15 s, site live at 30.5 s.
    Cause of the 60 s: one low-priority worker thread on a 4-core box, shared by the valley's warm-up and every block. Not run
    with F's settlements.
  - A site is **2 draw calls** whatever its size (farmstead: 10 before), merged per material on its worker. Collision goes in as
    142 to 284 steps of 256 triangles (worst step 4.2 to 4.9 ms, to be cut further in the second round). One step remains that
    cannot be split without a kernel call: reading the longhouse's surfaces back, 27 to 77 ms, once per world.
  - **Far stand-ins:** one mesh per page with sites, built on a worker from the contract's fields, there before the block is live;
    a per-site bit in a shader folds it away in the step that commits the site (0 frames with both, 0 with neither, by test).
  - Smoke: one MultiMesh per page. The counter counts sites, stand-ins and smoke.
  - Views, region on, seed 1, 10:00: (1) (695.5, 186.5) facing +z; (2) (695.5, 208.5) toward the door (690.0, 219.5); (3) (740, 170)
    toward (695.5, 218), also at dusk for the smoke; (4) from (250, 150) toward the farmstead, 450 m, then ride in and watch the
    hand-over near 416 m; (5) from (-500, 218) facing +x, 1.2 km, long far plane: does the farmstead read, are its colours right.
- Core headless CI list on the first merge tip: still one failure only (`test_ride_pose`, the known one); it had not ended when I wrote this.

### 2026-12-17 19:16 UTC
- No new INBOX_D message since 18:58.
- **Core headless CI list on the first merge tip `350d174b`: 111 of 112 pass** (4,004 s on the shared box). The one failure is
  `test_ride_pose` (CLEAR: walk 24 and gallop 25 of 2,160 samples), open on integration and owned by combat-anim.
- **`claude/cloud-d-sitecost` `1abba9de` is ready to merge** after the second merge: my own run passes (numbers in the table). It is
  the tip cloud F needs for "a block never waits on buildings". Not run on it: F's settlements; `shipped_cache_check.sh` by me
  (the helper's run passed, and no generator of Belorgard's caches is edited). The branch moves on with the second round
  (frame budget, video memory); take `1abba9de` exactly, or wait for the round.


### 2026-12-18 02:32 UTC (fifth session)
- Session started 02:27 in a new container; the one before stopped near 19:32 UTC on 12-17 (usage limit) with WIP pushed on `claude/cloud-d-sitecost`
  `61e934e4` and `claude/cloud-d-shape` `1fe7479c`. INBOX_D read to the 02:26 note (integration `ef298243`). The toolchain is building from nothing,
  so nothing in this entry is compiled or tested.
- Order of work, as INBOX 01:42 sets it: (1) settlements read from the plan, new lane `claude/cloud-d-places` from `ef298243`; (2) the shape round and
  the pager's frame and memory round, both restarted from their pushed WIP and both to be merged with `ef298243`; (3) dungeon entrances after (1).
  One owner each: places has `region_places.gd`, place functions of `valley_world.gd`, travel in `living_valley.gd`; sitecost has `region_pager.gd`;
  shape has the kernel, `region_design.gd` and the land functions of `voxel_overworld.gd`.
- **Canopy fade (INBOX 01:58):** I do not know yet whether it conflicts with the shape work; the shape helper merges `ef298243` (which holds the
  fade) into its branch and I report the conflict list here. Nothing in the shape lane touches `voxel.gdshader`; no re-apply should be needed.
- Known from INBOX 22:51 and taken into both restarted lanes: the UNMAPPED `visual_digest_probe.gd::_run` and the stale FORK_DRIFT.md on D's branches;
  they are checked again after the merge of `ef298243` (cloud J's fixes are in it).

### 2026-12-18 09:12 UTC (fifth session)
- Session started 09:04 in a new container. INBOX_D read to 03:58 (integration `abe8c832`). The 02:30 session stopped at about 02:50:
  its last pushes are `claude/cloud-d-shape` 5de678ba and `claude/cloud-d-sitecost` 4f0ed797; `claude/cloud-d-places` was never pushed.
- Linux toolchain building from nothing in this container. Three Opus helpers started, one worktree each: places (first), sitecost
  round two, shape round two (kernel ABI 3). Each pushes WIP every 20 minutes and merges `abe8c832` before any gate.

### 2026-12-18 09:55 UTC
- INBOX_D 09:26 read (integration `07954815`); all three helpers told to merge it before their final gates.
- Linux toolchain built cleanly in this container (Godot 4.8-beta5, realm_voxel, chronicle, realm_figure; native smoke OK).
- Region-off reference on integration `abe8c832`, `load_digest_probe` headless and cold: field 6bdb5b12793e285d, field_design 18302aea9d02aba6,
  landscape_grid 53c4393daf145953, landscape_records 49bd90abb8e1a178, collision d8dc87876f41bf11, collision_heightmap 34f76818992ed5f4,
  dungeon bc57b38d9f2f9f54, mesh 219126af2f25306f, tree 510a1e9f26b4d3ba, world a79d64e406f139e3, ALL 3e95bf4336ff5bad.
- The container's shared memory limit killed one process while three helpers and this probe ran; each helper now runs one Godot at a time.
- WIP pushed: places bc998362, shape 6c278a25, sitecost 3f5a5953. None ready yet.
- Already done in earlier sessions and checked today: the arrival card on long holds (`game/ui/arrival_card.gd`), waking in the barrow
  (`restore_into_dungeon` on by default), the footstep surface (`_resolve_valley_surface` reads ValleyGround). Dungeon entrances (step 2) start after places.

### 2026-12-18 11:40 UTC
- INBOX_D 10:09 read. The pager patch (held block alone, with a planted-delay proof) and the settlement draw-call asks went to the sitecost helper, who
  owns the pager. That lane is still running.
- **READY: `claude/cloud-d-places` dff6cef5** (doc `docs/slice/b1/PLACES.md`). This is the fix the settle lane waits for. Region on: the session's
  hamlet list is the plan's settlements in plan order (`ValleyMap.adopt_plan`), Belorgard first. So the place name, `hamlet_containing`, the active
  settlement, the market and stock, the map list and the arrival card all read the plan. Travel rides the real ground and never rebuilds the
  world, and a place with no open ground is refused. The active settlement and prices follow the player's position. Old saves load: an id
  that is no longer in the country goes to the nearest plan settlement. Journey pins and the waypoint are drawn on the map.
  - Also fixed: `RegionSites.prefab` gave its craft job no key. That caused 148 SCRIPT ERRORs per region-on load and settlement ground never
    came live. The line is identical to F's on prod-settle 7c800e95, and the shape lane made the same fix.
  - Gates (helper's run): places 31/31 (new), safety 83/83, pages 39/39, callers 15/15, readers 35/35, sites 21/21, player_words 8/8,
    0 SCRIPT ERROR. The region-off digest re-run after the merge equals `abe8c832` in every part (ALL 3e95bf4336ff5bad). fork_drift, save_audit,
    raw_rng_lint and mouse_capture_lint are clean. Pages, callers, readers, sites and player_words ran before the merge of `07954815`; I am re-running them.
  - Core CI (helper's run, not finished): 83 pass and 1 fail so far, `test_combat_sys` 108/120 (an index error in its combo table). The branch
    touches no combat file. Not yet checked on bare integration.
  - Shared files and functions edited: `valley_world.gd` (`build_valley`: one call; new `_adopt_plan_roster`); `living_valley.gd`
    (`_travel_to_hamlet`, `_refresh_orchestrator_context`, new `_map_world_pins`); `valley_economy_binding.gd` (`follow_place`); `valley_map.gd`
    (`build_from_chronicle`; new `adopt_plan`, `_apply_plan`, `plan_hamlets`); `region_places.gd` (`hamlet_places`, `roster_index`);
    `region_sites.gd` (`prefab`); `map_screen.gd` (`_render_all`, the waypoint dot in `_MapCanvas._draw`; new `set_world_pins`, `get_world_pins`).
  - Views (seed 1, REALM_REGION=1, noon). This build names the plan settlements Fenunmere, Evilmund and Belofell:
    (1) Evilmund centre (620, -240) facing north: banner, HUD and market say Evilmund; (2) Belofell (100, -720) facing south;
    (3) Fenunmere (-320, -520) facing east; (4) the map page while standing in Evilmund: Belorgard and the three listed, Evilmund current;
    (5) the map with a quest pin at Fenunmere; (6) map travel to Belofell: the hold card, then Belofell's road, with no world rebuild.
  - Open: on a cold start the first arrival at a settlement took about 81 s headless, beyond the 60 s hold limit; the test raises its own
    limit. A slow machine could time out to Belorgard's edge, so it needs a windowed measurement (the sitecost lane's frame work bears on it).
    A region-off save naming hamlet k > 0 lands at plan hamlet k's arrival point.
- **READY: `claude/cloud-d-shape` 51243532**, second round, kernel ABI 3. Doc: PLAN_WORLD.md sections 5b to 5g, 7, 8 and 9a.
  - Water: the swimmer, footfalls and splash, and the horse all read `query_water_y`. At 10 stations down Belorgard's upper channel they
    agree with the drawn surface (new test).
  - The flat green plane was the sky's ground showing past the 1,900 m far plane. With the region on, player cameras see 4,231 m: 0 of 24
    hilltops now see it, against 21 before.
  - Terraces: half steps, ramps, wandering step lines, and grass hanging over turf lips, in both the mesher and the kernel, matching bit for
    bit. On page (1, 1) the longest 0.5 m run fell from 816 m to 89 m. All of it fades in 6 to 56 m from the border, and no Belorgard cell changes.
  - Parity (Linux, seed 1, kernel on): plan 336fd4d0c403c3c8, design_gd = design_native a29b4b9923ad9e71, sites 3be4578c3ef28603,
    bel f37e314f55ec0a2d (unchanged), page (1,0) dc1c5a2dc4c7a826, (-1,1) 2f4aea22363739fb, (2,2) 4441d392c9f88902, (-2,-1) a26329a8409579e8,
    ALL ad4273b81a6d91d4. Windows lines owed.
  - Region off: all 11 lines equal `abe8c832`. shipped_cache_check PASS; CONTENT_VERSION not raised.
  - **My gate run on 51243532:** pages PASS, sites, callers, readers, plan, sweep, valley_build, far and draw_call_count all rc 0 with
    0 SCRIPT ERROR. **test_region_safety crashed once in three runs** (83/83 in the other two). The crash was signal 11 on a worker
    thread in section "R: Living Valley, region on", right after the settlements were printed, preceded by "ERROR: /root: The caller thread
    can't call the function propagate_notification()". Some worker touches the scene tree. This is not the W1 coin toss of INBOX 10:09.
    Whether bare integration has it is not known yet (my run there is slow in the same section), and the sitecost helper is looking for it.
  - Shared files and functions edited: `voxel_terrain_mesher.gd` (`build_tile`, `_emit_riser`, new `lip_drape`); `graphics_quality.gd`
    (`see_far`, the apply line, new `region_far_m`, `view_far_m`, `set_region_far`); `valley_world.gd` (`build_valley`, `_exit_tree`);
    `region_pager.gd` (`_field_dict`); `region_sites.gd` (`prefab`); kernel `region_kernel.cpp` (the lip drape, no new operations).
    `voxel_overworld.gd`, `voxel_terrain_field.gd` and `launcher.gd` are untouched.
  - Not done: grass tufts along the lips as instances (the 3-voxel drape stands in for them). The perched-river check fails at 2 of 19,600
    places, 0.12 m under the river's level at worst, in the blend north of Belorgard's border. Draw calls and depth precision at 4.2 km are not
    checked here; the PC measures them.
  - Merge note: places and shape both change `region_sites.gd` `prefab` with the same fix. Merge places first, then shape.

### 2026-12-18 12:45 UTC
- **My gate run on places dff6cef5 (merged tip, Linux):** places 31/31, pages PASS, callers, readers and sites rc 0, 0 SCRIPT ERROR.
  test_region_safety 81/83: W1 "the block under it was the first to come" and "stands on live ground where it was bound". That is
  the 1-in-3 coin toss of INBOX 10:09; the held-block-alone fix is in the sitecost lane, not in places. The helper's own safety run was 83/83.
- **Core CI on places (helper's run, now finished): 112/115.** The three failures are `test_combat_sys` (rc 12), `test_talk_face_hamlet` (rc 1,
  H1: a resident slid 0.161 m on frame 16 against a 0.1 m/s limit) and `test_ws9_census_hamlet` (rc 1). **All three also fail on bare
  integration `07954815` here** (rc 12, 1, 1), so places did not cause them. They may be Linux-only or load-dependent; that is for their owners.
- **Bare integration `07954815` times out in test_region_safety** (rc 124 after 1,500 s, 162 SCRIPT ERRORs: "Out of bounds get index '0'" and
  "Nil to Dictionary"). This is `RegionSites.prefab`'s missing craft key, and places, shape and F's prod-settle each fix it with the same line.
  Merging places cures it.
- Dungeon entrances (step 2) started at 12:00 on `claude/cloud-d-entrances` from places dff6cef5 (Opus helper). It defines the call it needs for
  building per slot and writes it into docs/slice/b1/ENTRANCES.md for the dungeon thread to agree to. Until that thread's step 3 lands, slot 0's
  barrow serves every slot, but the exit returns to the mouth the player came in by and names that place.
- Sitecost round two is still running, now with the held-block-alone pager fix and the settlement draw-call asks of INBOX 10:09.

### 2026-12-18 14:15 UTC
- INBOX_D 11:43 read: places is merged in `28a14763`. Both running helpers were told to merge it.
- **READY: `claude/cloud-d-pagescheck` f45d3dcc** (test file only: `game/world/region/tests/test_region_pages.gd`, section 0).
  - Cause of the PC's failure: `VoxelTerrainField.build` reads the shipped field only when no user cache file exists at the field's
    user path. A machine with a user cache from an earlier run therefore reads that, and both "shipped" flags are false although the
    digests agree. No lookup is wrong; the check asked which copy this run read.
  - The check now asks that region on and off name the same shipped identity, and that the shipped file's own cells (read directly)
    equal the field built fresh. It prints which copy each build read.
  - Proof on Linux, all PASS: a clean user dir (both read `ship:field_d71e1b2b4bcbe8c38526df11.bin`, shipped f37e314f55ec0a2d); a user
    cache made by an earlier run with REALM_NO_SHIPPED_CACHE=1 (both read `user:...`, the shipped file checked directly gives
    f37e314f55ec0a2d, which is the PC's case); and REALM_NO_SHIPPED_CACHE=1 itself.
  - I chose not to change the lookup order: a user cache made from the same scripts holds the same cells, and reading it first is
    what the perf lane designed.
- **Shape is pulled back from READY.** I merged `28a14763` into `claude/cloud-d-shape` (90360b66). Conflicts: `valley_world.gd` `build_valley`,
  where the region's far view and the plan roster adoption are both kept; `region_sites.gd` `prefab`, the same key fix with integration's
  line kept. On that tip, places 31/31 and sites PASS, but pages fails "hamlet pads are level (10 of 241356 cells off their pad's height)".
  The terrace breakup most likely now reaches cells of F's new pads. The shape helper is fixing it in both the GDScript reference and the
  kernel. **Do not take 51243532 alone either**: it predates F's merge.

### 2026-12-18 15:05 UTC
- **Integration `28a14763` region-off digest:** ALL d1045a9eba39e530 on bare integration. Integration's own changes moved the mesh and tree
  parts away from `abe8c832`. Both helpers' branches give the same value, so neither changes Belorgard.
- **Sitecost round two, `claude/cloud-d-sitecost` eef96e2f** (doc `docs/slice/b1/STREAMING.md`):
  - Worst pager main-thread time in a frame, headless on a loaded 4-core box: 12.5 ms at load and 14.8 ms on the ride, against 24 ms and an
    87 ms prefab read before. p99 is 4.8 and 3.9 ms, the median 0.3 ms.
  - How: the frame budget is 1 ms; far work and frees run as budgeted steps; nodes and data are freed on workers; ground collision goes in
    eight pieces a block; site collision goes in 128-triangle steps, and the body enters the space empty; prefab surfaces are copied raw
    and decoded on a worker.
  - Video memory, calculated: the region adds 710 MB over Belorgard, against 1,154 MB before (ground 536, sites 122, far ground 24). A part
    with a `look` had two prefab keys, so 427 MB were never freed; that is fixed. **Budget: the region may add 0.8 GB**, and the test
    asserts it. The cost moved: prefab surfaces now take 612 MB of system memory.
  - The held-block-alone patch is applied; with a planted 400 ms delay on the held block, W1 still passes. No worker on this branch
    touches the tree, and no log shows the `propagate_notification` error.
  - **Open:** test_region_safety W2 "the two on foot stand on live ground ((600, 27.3, 100), (640.5, 29.7, 30))" failed in both of my runs.
    The helper is looking for the cause.
  - Not done: the region's ground memory (536 MB), and freeing prefab surfaces from system memory when no site near needs them. Nothing is
    measured on a GPU.
- **Dungeon entrances, `claude/cloud-d-entrances` 86f5b4b2** (doc `docs/slice/b1/ENTRANCES.md`):
  - Every dungeon site has one mouth on its pad. Going in takes the player to that site's own slot; coming out sets them down 0.75 m from
    the same mouth, facing out, and the toast names that place ("Came out at the Haunted Manor near Evilmund"). Saves keep the slot and the
    mouth, in an optional `mouth` field of the schema 2 player record (row in docs/SAVES.md). Region off: no mouths, digest equal.
  - Shared functions edited: `valley_world.gd` (new `roster_spec`, `ensure_dungeon`, `dungeon_entry`; `restore_place` 2 lines,
    `query_water_y` 1 line); `living_valley.gd` (`interact_candidates`, `interact_prompt`, `use_interact_target`, `action_toggle_dungeon`);
    `valley_economy_binding.gd` (`capture_player_slot`, `apply_restored`); `valley_economy_save.gd` (`validate_player_slot`). In F's files,
    `settlement_planner.plan_entrances` now calls `RegionSites.plan_mouths`, and `settlement_entrances.gd` is extended (F's toasts kept).
  - **For the dungeon thread (PC lead, please relay; I touch only this file on the hub).** Two calls are proposed, to be agreed:
    `ValleyWorld.ensure_dungeon(slot: int, spec: Dictionary = {}) -> Node3D` returns the node at `dungeon_origin(slot)`, built from the spec
    once (slot 0 is the barrow; null if nothing can stand there). `ValleyWorld.dungeon_entry(slot: int) -> Transform3D` says where an
    arriving body is set down, facing in along -Z. `RegionSites.entrance_piece(spec)` is the one place for their entrance pieces by site
    kind. Today the first two are a thin stand-in: slot N is the barrow again, with no occupants, and every mouth is the barrow arch.
  - Not done: inside any slot the HUD place name, music and captions still say Hollowbone Barrow. The first cold-start arrival at a site was
    held 148 s headless (the pager's).
  - Views (seed 1, region on, new journey, 10:00, eye 1.7 m): (1) camera (779, 120) facing east: the Haunted Manor arch, mouth at
    (791, 43.5, 120); (2) (-880, 298.7) facing south: the Abandoned Mine arch, mouth at (-880, 46, 310.7); (3) (-819, -160) facing west: the
    Ruined Tower arch; (4) after E at view 1: inside slot 1 at (8201.2, 2.5, 521.3); (5) after E again: 0.75 m out of mouth 1 facing west,
    with the toast.
  - **Gate:** test_region_safety 81/83 twice. W1: the block at (600, 100) never went live within 60 s on a cold start. This branch does not
    have the sitecost pager. Its W1 and sitecost's W2 fail at the same block, which points at something new there since `28a14763` (F's
    settlements). The sitecost helper is on it.
- **Draw calls in settlement views** (INBOX 10:09) started on `claude/cloud-d-drawcalls3` from sitecost eef96e2f, since sitecost had no time for it.

### 2026-12-18 14:25 UTC (sixth session)
- Session started 14:02 UTC (scheduled). INBOX_D read to the 11:43 entry; nothing newer. Integration head is now `4881c47a`. A note on times: the
  fifth session's last three log headings (14:15, 15:05) were written ahead of the clock; its last pushes were at 12:17 to 12:54 UTC.
- No helper of the fifth session is alive (last pushes over an hour old). Restarted from the pushed tips, three Opus helpers, one worktree each:
  - sitecost eef96e2f: merge `4881c47a`, find and fix the safety failure at block (600, 100) (W2 here, W1 on entrances), three clean safety runs.
  - shape 593070ff: merge `4881c47a`, gate the pad fix (pages' 'hamlet pads are level'), parity lines GDScript against kernel, the hilltop view question.
  - drawcalls3 9361e279: settlement views under 350 (INBOX 10:09 asks).
- `claude/cloud-d-pagescheck` f45d3dcc stays READY (test file only). Entrances waits for sitecost's safety cause.

### 2026-12-18 14:55 UTC
- **READY: `claude/cloud-d-shape` 18d27282** (kernel ABI 3; integration `eaaf71f4` merged without conflicts; kernel rebuilt from its gdx/src).
  - Gates, Linux, one Godot at a time: test_region_pages 42/42 ("hamlet pads are level": 0 of 241,356 cells off, so 593070ff cured the 10-cell
    failure), sites 21/21, places 31/31, plan 71/71, callers 18/18, readers 35/35, safety 83/83 on both runs (load about 5; the (600, 100) fault did
    not show here), far 36/36 (one new check), test_draw_call_count 32/32 twice, 0 SCRIPT ERROR. Region off, load_digest_probe cold: all 11 lines
    equal bare integration, ALL bbd4f0bee05c005c. tools/ci/shipped_cache_check.sh PASS (14 files, 30,772,094 bytes); CONTENT_VERSION not raised.
  - **Parity, seed 1, kernel on, 24 open pages, gd=1** (GDScript equals native on every page): plan 336fd4d0c403c3c8, design_gd and design_native
    433ca67de54c5388, sites 1e048a671b67f17b, bel f37e314f55ec0a2d, page (1,0) dc1c5a2dc4c7a826, (-1,1) 2f4aea22363739fb, (2,2) 4441d392c9f88902,
    (-2,-1) a26329a8409579e8, ALL 9b70a54f6b3d31cf (without gd=1: ALL e11a04a4c057b547).
  - **The green plane from a hilltop (ride fault 4): yes, a player could see it, and it is fixed** (2f2c15cf). Walking slopes reach 98 m and see
    nothing, but a jump plus a ledge climb makes the 1 m terraces climbable: from 284 m at (-1071, -865) a band of 0.62 degrees showed under the horizon
    on 21 of 360 bearings (1.18 degrees at worst from any ground inside the wall). Now `RegionDesign._setup_rim` holds the far ring's closing rim 12 m
    over the highest ground inside the wall (301.3 m at seed 1, so 313.3 m; 20 to 50 ms at setup). The lowest skyline is now 0.69 degrees above the eye
    in the worst case. The 4,231 m far plane is enough. GDScript only; the ring is not in the parity digest. Side effect to judge: the ring's south
    end stands about 80 m higher, 2 km off.
  - Shared functions edited this round: `RegionDesign.setup` (one call), new `_setup_rim`, `rim_y`, `top_y`, `sample_vista_height`;
    `region_shape_measure.gd`, `test_region_far.gd`.
  - **Views** (REALM_REGION=1, seed 1, clear): new view 12, (-1071, -865) at 284 m (climb the 1 m terraces from the west pass), bearing 172 then a
    full circle, 12:00: no green band, and does the higher rim read as mountains or as a wall? Views 9 and 10: (-635, -893) at 98 m full circle;
    (785, -619) at 90 m bearing 216, 12:00. Views 5 to 7: (256, 10) facing south; (300, 60) bearing 301; (470, -140) facing east, 12:00 and 17:00:
    the terrace step lines should wander and the slopes no longer read as contour lines.
  - Open design question for the PC: should the 1 m terraces up to the unseen wall be climbable at all? The wall still stops the player.

### 2026-12-18 16:05 UTC
- INBOX_D ~10:30 ET read: integration `6453f306`, and a new PC lead session. All three D branches have merged it (sitecost d00efde2, shape dd822de8, drawcalls3 564ffdc4). Shape is being re-gated on it.
- **Settlement draw calls done: `claude/cloud-d-drawcalls3` 564ffdc4** (doc DRAW_CALLS.md section 10). It carries sitecost, so it merges after or with it.
  - Worst settlement view by calculation 240 (hamlet_2 inn), was 267; worst of all 39 views 281 to 240. Every settlement view under 350.
  - Four pager switches, all on (false gives the old way): `far_tree_parent` (a block's middle far trees take their quad's far MultiMesh as
    `visibility_parent`, the engine's HLOD rule per camera; same trees and mesh, so no seam; test_region_far checked 699,548 camera/block/species
    cases: every tree drawn once, none doubled or missing); `one_ground` (a block's ground is one mesh; steep tiles no longer separate; adds 1 to 4
    sun calls in some views because a block with a steep tile now casts whole within 48 m); `merge_bridges` (a bridge is one vertex-coloured
    mesh, 12 calls to 1); `far_shadows` (bridge and site parts cast only within 240 m of a player; every preset's shadow ends nearer, Ultra 220 m).
  - By source, 21 settlement views at 1,200 m: far trees 33-72 to 19-54, region terrain 25-59 to 16-25, bridges 12 to 1, bridge shadows 12-18 to 1-2.
  - **Not done: one far mesh per page.** A page of full-detail ground is about 4 M vertices (130 MB) a page, its range would be measured from the
    page centre so it would double-draw with blocks over a wide band, and the coarse far ground is a different surface that would show. With
    `one_ground` terrain is 16 to 25 calls a view, which leaves the views under budget without it.
  - Why the PC's census reads higher: it checks a visibility range's end, never its begin, so it counts the quad's far trees and the block's together
    (Draunbrook's "316 estimated against 224 measured"); its sun estimate is looser than the light's box. The counter now gives Belorgard's overworld
    the camera as its focus as the game does (it counted 137 calls behind the inns, not the game's 68 to 83).
  - Gates (load 4.8 to 7.9): test_draw_call_count 38/38 (4 new), far 25, pages PASS, sites PASS, safety 83/83 once; region-off load_digest ALL
    7dcf7e39e2a9d9f7 and visual_digest ALL d0438585bf119cc8, equal to bare 6453f306. Shipped cache check skipped: no generated data changed.
  - Shared functions: `region_pager.gd` `_ground_meshes`, `_bridge_decks` (+ `bridge_mesh`, `_bridge_material`, `_add_caster`, `_caster_shadows`),
    `_quad_task`, `_step_show`, `_step_hide`, `_step_site_commit`, `_process`, Block `casters`. Arrival/hold logic not touched.
  - **Views** (seed 1, REALM_REGION=1, High, 1920x1080, FOV 62, eye 1.7 m, target 2 m over its ground; 12:00 and 21:00, the four switches on and
    off; look for seams or pop in far trees at 150-500 m, steep ground, bridges). Calculated now (before):
    Draunbrook entrance eye (27.0, 19.4, -691.0) at (60, -700): 161 (196). Draunbrook inn (76.5, 19.5, -697.8) at (76.5, -688.8): 221 (248).
    Draunbrook centre (60.0, 19.5, -700.0) north level: 137 (178). hamlet_2 inn (-490.6, 13.9, -317.0) at (-481.6, -317): 240 (267).
    hamlet_2 centre (-480.0, 13.9, -300.0) west level: 153 (206). hamlet_3 inn, bridge in view, (-199.5, -0.3, 568.5) at (-199.5, 559.5): 227 (281).
    hamlet_3 centre (-180.0, -0.3, 560.0) north level: 218 (278).

### 2026-12-18 16:20 UTC
- **READY: `claude/cloud-d-sitecost` 05417846** (integration `6453f306` merged without conflicts; doc STREAMING.md sections 4 and 7).
  - **Cause of W2, proven** with per-block timestamps on cold starts: the failing body was c at x 640.5, still falling at the check, not the one at
    (600, 100). Two faults: (1) the held block waited its turn to commit: with the 1 ms frame budget a block takes tens of frames, and blocks were
    committed in the order their jobs ended, after all site steps (one held block's job took 89 ms and went live 7 s later behind four blocks near
    home; holds of 4 to 31.6 s). Fix: `RegionPager._held_to_front`, a held arrival's block goes to the front of the commit queue, before site steps.
    (2) A body was released 0.1 m from an unloaded block: the fence pushed c to x 639.9, it was let go while block (3, 2) was loading, walked over x 640
    and was held again, then dropped 1.6 m. Fix: a hold is released only when the ground within `HELD_REACH_M` (2 m) round the body is live too
    (`ValleyWorld._ground_live_round`, points that can never have ground skipped); the pager loads every block within 2 m of a held place first.
    With fix 1 alone one run in five failed like yours; with both, five of five passed and c was held once.
  - **The entrances branch's W1 has another cause:** its older pager grows all 56 site prefabs in one low-priority `_warm_task`, and a 4-thread pool has
    one low-priority slot, so the held block's job waited 43 s behind it. Sitecost grows prefabs one at a time at high priority, so it never had this.
    Entrances will take sitecost's pager and both fixes.
  - Gates (load 4 to 7): safety 83/83 three times on the tip, twice more before the merge; pages 39/39, sites 25/25, callers 15/15, places 31/31,
    far 24/24, sweep 10/10, valley_build 8/8, stream_cost 5/5 (region at 718.7 MB of its 0.8 GB budget), draw_call_count 34/34; region-off
    load_digest equal to bare 6453f306 (ALL 7dcf7e39e2a9d9f7). Shipped cache check skipped: no world data changed.
  - **test_region_readers 34/35, as on bare `6453f306`:** "region off: the same 116 animals" digest dde65441bdbb1b43 no longer holds since the
    creatures keep-out merge changed the herds. That test is mine; the constant is being re-taken from bare integration on the next D tip.
  - Shared functions: `valley_world.gd` `_tick_holds` (the release test), new `_ground_live_round`. Lane: `region_pager.gd` `_want_blocks`, `_run_steps`,
    `_site_need`, `_held_to_front`, `HELD_REACH_M`, `_first`; `test_region_safety.gd` prints held/live state and the pager log when W2 fails.
  - Open: site and far jobs still share the one low-priority thread with block jobs (up to 0.7 s queueing seen). The live ground at (640, 30) is 1.6 m
    below the design height, so a body released there drops 1.6 m.
  - **Views** (seed 1, region on, 10:00): teleport to (600, 100) from home and time the hold; teleport to (639.5, 30) facing +x holding sprint during
    the hold: held once, walks on past x 640 without a second hold; fast travel on horseback to (-600, -150) and time the hold.
  - drawcalls3 (564ffdc4) carries sitecost d00efde2, before these two fixes; it is being brought to 05417846.
