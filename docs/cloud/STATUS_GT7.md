# STATUS GT7 (cloud test runner: z*, one*, claude/one and its feeder, claude/pc-one-*, claude/cloud-*)

## Log
- 2026-12-23 06:57 UTC: GT7 session started (4 cores, 15 GB). Building the Linux toolchain next.
- heartbeat 2026-12-23 07:20 UTC. 1223_024748_lead-one: 0 green, 0 red, 210 to go; 1223_070900_z-next3: 18 green, 1 red, 422 to go
- heartbeat 2026-12-23 07:34 UTC. 1223_024748_lead-one: 0 green, 0 red, 210 to go; 1223_070900_z-next3: 52 green, 2 red, 387 to go
- 2026-12-23 09:58 UTC: GT7 session started; building the Linux toolchain next.
- 2026-12-23 10:01 UTC: GT7 carries on from the session that stopped at 07:34. Order: 1223_072905_one-batch1 (pc-one-batch1 5bd352fbf, taken now), then the 388 rows left of 1223_070900_z-next3 on ae3aa30aa (war, siege and crown rows first), then the 210 rows of 1223_024748_lead-one on claude/one 022f0390. A new small request passes them.
- heartbeat 2026-12-23 10:16 UTC. 1223_072905_one-batch1: 0 green, 0 red, 34 to go; 1223_070900_z-next3: 0 green, 0 red, 389 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 10:20 UTC: **For Z: next3 ae3aa30aa ships stale caches (test_data_packs and shipped_cache_check red); it wants a new bake.** RES_1223_070900_z-next3.md. The other suites run now.
- 2026-12-23 10:28 UTC: GT7 takes 1223_102725_one-batch2 (41c75b6c3), after batch1 and ahead of the z-next3 rows; its own realm_voxel is being built.
- heartbeat 2026-12-23 10:33 UTC. 1223_072905_one-batch1: 10 green, 1 red, 23 to go; 1223_102725_one-batch2: 0 green, 0 red, 32 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- heartbeat 2026-12-23 10:49 UTC. 1223_072905_one-batch1: 19 green, 1 red, 15 to go; 1223_102725_one-batch2: 0 green, 0 red, 32 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 10:59 UTC: GT7 takes 1223_105745_one-batch2b (pc-one-batch2 9f1d60db6). 1223_105754_look-batch2b is GT5's, whose claim was first. 1223_102725_one-batch2 is superseded by the two.
- heartbeat 2026-12-23 11:17 UTC. 1223_072905_one-batch1: 28 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:21 UTC: INBOX 06:25 ET read. **test_ways_ridden set=0 on 5bd352fbf: the place is (60.0, -700.0), road_1, the middle of hamlet_1.** The box is cleared for it: alone on 5bd352fbf now, then alone on pc-one-batch2 9f1d60db6.
- heartbeat 2026-12-23 11:33 UTC. 1223_072905_one-batch1: 29 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:35 UTC: **ways set 0 alone on 5bd352fbf: (60, -700) is there this time, but hamlet_1's gate at (-27.8, -680.1) has no ground.** Same town, same kind of wait. Slow or never: a copy that says what is missing runs after the one on batch2.
- heartbeat 2026-12-23 11:48 UTC. 1223_072905_one-batch1: 29 green, 5 red, 4 to go; 1223_105745_one-batch2b: 0 green, 0 red, 18 to go; 1223_070900_z-next3: 0 green, 2 red, 388 to go; 1223_024748_lead-one: 0 green, 0 red, 210 to go
- 2026-12-23 11:50 UTC: INBOX 06:45 ET read: **GT7 is on cloud-z-next4 bda6215b3, the core profile** (RES_z-next4_core.md); next3, batch1 and batch2b are closed. **ways set 0, three runs, three different places, each the first step into a town (batch1: hamlet_1 twice; batch2 alone: hamlet_3): it looks like a wait at the edge of 60 s, not one page that never comes.** A copy that says what is missing finishes beside the core.
- heartbeat 2026-12-23 12:04 UTC. z-next4_core: 2 green, 0 red, 421 to go; 1223_072905_one-batch1: 30 green, 6 red, 2 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 12:10 UTC: **For the lead and worldgen, ways set 0 is settled: slow, not missing.** (60, -700) came after 71.5 s: hamlet_1 waits for 35 house prefabs, and the pager grows one at a time on under 12 threads (region_pager.gd:190). The test also waits its full time twice for a point inside Belorgard that can never be live. All in RES_1223_072905_one-batch1.md. next4: 4 green, 0 red (life_law, voice_slips, war_march, small_crown).
- 2026-12-23 12:11 UTC: INBOX 07:11 ET read: requests on prod-slopes-keep, prod-motion-stand and prod-ui-compass go first here too; none is open now.
- heartbeat 2026-12-23 12:20 UTC. z-next4_core: 32 green, 0 red, 391 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- heartbeat 2026-12-23 12:36 UTC. z-next4_core: 55 green, 2 red, 366 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 12:40 UTC: next4 moved to 818bd4e47 (tests only): the rest of the core profile runs on it; 58 green, no red left but test_pad_pages, which runs again.
- heartbeat 2026-12-23 12:52 UTC. 1223_124256_weapons-slopes: 0 green, 0 red, 8 to go; z-next4_core: 63 green, 0 red, 361 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 13:03 UTC: **124256_weapons-slopes (prod-slopes-keep 348afa4fe): test_kept_ground red, the stable stands 0.95 m off when the old journey is loaded inside a running new one; opened from the menu all 70 places are right.** RES has a lead. Seven suites to come.
- heartbeat 2026-12-23 13:07 UTC. 1223_124256_weapons-slopes: 4 green, 2 red, 2 to go; z-next4_core: 63 green, 0 red, 361 to go; 1223_024748_lead-one: 1 green, 0 red, 209 to go
- 2026-12-23 13:18 UTC: 124256_weapons-slopes: all eight run, 5 green (test_home_land with them), 3 red, each read in the RES: the stable by quick load, no ground for waystone_cathedral in land 1075298205, a planted fault not caught in belorgard_fit (its base runs).
