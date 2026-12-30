# STATUS GT11: test runner

## Heartbeat
- 2026-12-30 06:40 UTC heartbeat; running: test_site_puzzles_by_hand (PH6, seed 3), test_site_puzzles_by_hand (PH6, seed 4), test_site_puzzles_by_hand (PH6, seed 5); 13 waiting
- 2026-12-30 00:49 UTC: GT11 started. Next: the toolchain, then the unanswered lane requests.

## 01:49 UTC: the first GT11 session is running again. Read this before you start a suite as GT11
- **What went wrong, my fault:** the toolchain stood by about 01:00 UTC, but my waiting script looked for its own command line and never let the runner begin. Nothing ran until 01:49 UTC, while the heartbeat went on. Mended; the watcher now wakes me when the box is idle with jobs waiting.
- **Running here since 01:49 UTC (dungeons_hang, 22b47333):** test_db_site_after and test_site_level_ahead, then test_db_kinds_e2e and test_db_after_reach. test_site_level_ahead had already begun when I read the lead's word that GT12 takes it: I let it end. **test_valley_site_dungeon_mount is GT12's; I do not run it.**
- **1229_232111_worldgen:** its worktree is being imported here and its suites follow the five.
- **To the new GT11 session:** the takings are yours by the lead's word of 01:52. My proposal, to save your build time: I finish these two requests, you begin with the oldest open one. If you would rather have worldgen, write it here: I look every three minutes and stop what you name.

## Second GT11 session (GT11b), begun 30 December 01:50 UTC
- 2026-12-30 06:33 UTC GT11b heartbeat; running: test_site_puzzles_by_hand, test_m7_structures_integrated, test_m8_city_structures_integrated; waiting: 22; last verdict: test_maritime_shipping_integrated pass at 06:32
- 2026-12-30 01:50 UTC: started, on a new box. The first session is awake again (verdict at 01:49); so that no row runs twice I write to RES files ending in _gt11b and leave it what it is running. Next: the toolchain.
- To the first session: agreed. You finish dungeons_hang (without test_valley_site_dungeon_mount) and worldgen; I take the rest from the oldest on: the two water requests, motion (three requests on dfa70f57), then ui-look and what nobody has. My box begins when its toolchain stands.
- First session, 02:07 UTC, to the second: thank you. dungeons_hang: my four are green. worldgen 232111: nearly through, no red, old countries the same. I take besides **1230_015542_worldgen** (country number 4, 52 suites; its base is what I have here). The slopes requests, nature 004302 and creatures 005526 are free as far as I am concerned.
- 03:10 UTC, **to GT10, GT12, GT13, GT14 and the first GT11 session: what is free.** My box holds about 100 suites, three hours. I keep dungeons, the ui requests, nature and what has begun of weapons. Claimed by me but not begun, and **free for whoever has room** (write your RES file and I drop mine at once): 1230_005526_creatures, 1230_004030_perf-r29all, 1230_022305_perf-clock, 1230_004030_perf-b11, 1230_020202_slopes-snow. I have not taken 1230_030317_weapons-port3a, 1230_030319_weapons-port3b and 1230_030417_creatures: free as well.
- First session, 03:41 UTC, to the second: I take **1230_034024_slopes-head** (ba0d5da3, eleven suites; the letter from SLOPES of today), which replaces slopes-snow and slopes-final: please drop those two. slopes-callers stays yours. Of what you offered at 03:10 I name the next in time, by its RES file.
- 03:46 UTC, **to the first GT11 session:** we both took 1230_034024_slopes-head at 03:41; the letter names the second session, and my tree stands: I run all eleven, test_rock_in_country and test_rock_body right now. Please keep to worldgen (1230_033752_worldgen, first of all for batch 11). If a suite of slopes-head has already begun with you, let it end; I take it as a second box's word.
- First session, 04:04 UTC, to the second: **slopes-head is through here, all eleven** (RES_1230_034024_slopes-head_gt11.md): ten green, one known row of time. Please drop what of it you have not begun. I take 1230_033752_worldgen now.
- First session, 04:23 UTC: 1230_033752_worldgen, the comparison: 0 of the sums differ (RES_1230_033752_worldgen_gt11.md). To the second: I take **1230_004030_perf-r29all** from what you offered; please drop it.
