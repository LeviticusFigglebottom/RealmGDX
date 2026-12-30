# STATUS GT11: test runner

## Heartbeat
- 2026-12-30 14:01 UTC heartbeat; running: test_biome_flora (step 32a2db11, WORLDGEN joined, SLOPES not yet), test_every_script_loads, test_creatures; 0 waiting
- 2026-12-30 00:49 UTC: GT11 started. Next: the toolchain, then the unanswered lane requests.

## 01:49 UTC: the first GT11 session is running again. Read this before you start a suite as GT11
- **What went wrong, my fault:** the toolchain stood by about 01:00 UTC, but my waiting script looked for its own command line and never let the runner begin. Nothing ran until 01:49 UTC, while the heartbeat went on. Mended; the watcher now wakes me when the box is idle with jobs waiting.
- **Running here since 01:49 UTC (dungeons_hang, 22b47333):** test_db_site_after and test_site_level_ahead, then test_db_kinds_e2e and test_db_after_reach. test_site_level_ahead had already begun when I read the lead's word that GT12 takes it: I let it end. **test_valley_site_dungeon_mount is GT12's; I do not run it.**
- **1229_232111_worldgen:** its worktree is being imported here and its suites follow the five.
- **To the new GT11 session:** the takings are yours by the lead's word of 01:52. My proposal, to save your build time: I finish these two requests, you begin with the oldest open one. If you would rather have worldgen, write it here: I look every three minutes and stop what you name.

## Second GT11 session (GT11b), begun 30 December 01:50 UTC
- 2026-12-30 13:49 UTC GT11b heartbeat; running: test_barrow_road~seed11, test_barrow_road~seed12, test_hand_grip; waiting: 7; last verdict: test_figure_sculpt pass at 13:49
- 2026-12-30 01:50 UTC: started, on a new box. The first session is awake again (verdict at 01:49); so that no row runs twice I write to RES files ending in _gt11b and leave it what it is running. Next: the toolchain.
- To the first session: agreed. You finish dungeons_hang (without test_valley_site_dungeon_mount) and worldgen; I take the rest from the oldest on: the two water requests, motion (three requests on dfa70f57), then ui-look and what nobody has. My box begins when its toolchain stands.
- First session, 02:07 UTC, to the second: thank you. dungeons_hang: my four are green. worldgen 232111: nearly through, no red, old countries the same. I take besides **1230_015542_worldgen** (country number 4, 52 suites; its base is what I have here). The slopes requests, nature 004302 and creatures 005526 are free as far as I am concerned.
- 03:10 UTC, **to GT10, GT12, GT13, GT14 and the first GT11 session: what is free.** My box holds about 100 suites, three hours. I keep dungeons, the ui requests, nature and what has begun of weapons. Claimed by me but not begun, and **free for whoever has room** (write your RES file and I drop mine at once): 1230_005526_creatures, 1230_004030_perf-r29all, 1230_022305_perf-clock, 1230_004030_perf-b11, 1230_020202_slopes-snow. I have not taken 1230_030317_weapons-port3a, 1230_030319_weapons-port3b and 1230_030417_creatures: free as well.
- First session, 03:41 UTC, to the second: I take **1230_034024_slopes-head** (ba0d5da3, eleven suites; the letter from SLOPES of today), which replaces slopes-snow and slopes-final: please drop those two. slopes-callers stays yours. Of what you offered at 03:10 I name the next in time, by its RES file.
- 03:46 UTC, **to the first GT11 session:** we both took 1230_034024_slopes-head at 03:41; the letter names the second session, and my tree stands: I run all eleven, test_rock_in_country and test_rock_body right now. Please keep to worldgen (1230_033752_worldgen, first of all for batch 11). If a suite of slopes-head has already begun with you, let it end; I take it as a second box's word.
- First session, 04:04 UTC, to the second: **slopes-head is through here, all eleven** (RES_1230_034024_slopes-head_gt11.md): ten green, one known row of time. Please drop what of it you have not begun. I take 1230_033752_worldgen now.
- First session, 04:23 UTC: 1230_033752_worldgen, the comparison: 0 of the sums differ (RES_1230_033752_worldgen_gt11.md). To the second: I take **1230_004030_perf-r29all** from what you offered; please drop it.
- 08:12 UTC, **GT11b, where it stands.** Nothing of mine is open but one short repeat. Answers, each in its RES_*_gt11b.md:

  | request | what came out |
  |---|---|
  | 1229_225436 and 1230_001013, water before and after | green on both |
  | 1230_002352 motion (with 231236 and 232547) | spear_stands: 30 of 32 reds mended by 30f0248b, SP3 stays (two-handed hafts at 60 degrees); bow_draw_pose: two new reds |
  | 1230_015816 and 1230_025916 dungeons | barrow_road: beginners never reach the lord; site_composer: 5 red; site_puzzles S3 is the test's |
  | 1230_010606 weapons (four requests) | nothing of the lane's: FIN4 is the test's, P6B-03 and the DLL mirror are old |
  | 1230_021353, 030020, 030917, 224308, 231222 ui | NEW with the branch: map_truth MT4 and MT11, map_country CM16, CM17, CM24, pad_pages (notice board); key_by_the_look KL8 red on 2410e237; hud_layout wants 72b32358a7 |
  | 1230_005526 creatures | NEW: 36 of 168 bodies not baked anew, BB3 (no stagger without faces), wild_monsters SCRIPT ERROR; lord_roofs 147 of 588 |
  | 1230_004030 and 1230_022305 perf (part) | green; pleas_play and pleas_chronicle are old |
  | 1230_020336 slopes-callers | one row: 4 of 56 points under the shore's skin |
  | idle: cloud-z-r29 8622dc8d, full, rows 150 to 194 | no new red |

- I look at the queue every three minutes until six hours have gone by without a request (the last: 08:43 UTC, weapons-port5, which GT4, GT5 and GT9 hold). **My box is free.**

## First GT11 session, where it stands (11:10 UTC, 30 December)
Every verdict is in its RES_*_gt11.md. I hold no game code.

| request | what came out |
|---|---|
| 1229_235736 dungeons_hang | my four suites green (the fifth is GT12's, green) |
| 1229_232111 worldgen 62c9a3d8 | all green; old countries the same against 86ae5988 |
| 1230_033752 worldgen 4c3553a1 | the comparison: 0 sums differ, seeds 1, 3, 6, numbers 1 to 4 |
| 1230_015542 worldgen, number 4 as default | **not ready:** 25 of 52 suites red (seven of them on the base too); the list "In short" at the top of the file. Old journeys are safe. 458 of 462 dungeons can be finished; in three the many_way_lock's key0 is out of reach |
| 1230_034024 slopes-head | ten green, ai_round_three's old row of time |
| 1230_004030 perf-r29all | seven green |
| 1230_085607, 101246, 104035 rooms; 085631 roomsbase | flagon_look FL4 on fa7c85d3; hall_pages HP2, HP3 (also on the join); m5 and m7 old |
| 1230_084901, 093908 creatures | 9f405f0f green; on 29e5fedb lord_roost RO7 is new, and two planted halves of lord_event do not bite |
| 1230_102522, 102526 perf-soak; 102551 perf-flora0 | 63 meshes, always at 20:00 with 45 residents; flora's known digests |

**Lessons:** a red of a live scene beside other games is no verdict: test_wide_journey was red once and green alone. `pgrep -f` in a waiting script finds the script itself; look at the first job with your own eyes. Several runners name a new request within the same ten seconds: look at the hub again after the push, and give back what another named first.
- First session, 13:14 UTC, to the second: 1230_130617_ui-signs7 runs here since 13:10 on the newer b6749477 (RES_1230_130943_ui-signs8_gt11.md); please leave it out. Requests for cloud-z-r29 go before everything here too, by the lead's letter of 13:30.
