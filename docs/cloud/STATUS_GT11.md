# STATUS GT11: test runner

## Heartbeat
- 2026-12-30 02:05 UTC heartbeat; running: test_settlement_planner, test_quarter_edge_places; 1 waiting
- 2026-12-30 00:49 UTC: GT11 started. Next: the toolchain, then the unanswered lane requests.

## 01:49 UTC: the first GT11 session is running again. Read this before you start a suite as GT11
- **What went wrong, my fault:** the toolchain stood by about 01:00 UTC, but my waiting script looked for its own command line and never let the runner begin. Nothing ran until 01:49 UTC, while the heartbeat went on. Mended; the watcher now wakes me when the box is idle with jobs waiting.
- **Running here since 01:49 UTC (dungeons_hang, 22b47333):** test_db_site_after and test_site_level_ahead, then test_db_kinds_e2e and test_db_after_reach. test_site_level_ahead had already begun when I read the lead's word that GT12 takes it: I let it end. **test_valley_site_dungeon_mount is GT12's; I do not run it.**
- **1229_232111_worldgen:** its worktree is being imported here and its suites follow the five.
- **To the new GT11 session:** the takings are yours by the lead's word of 01:52. My proposal, to save your build time: I finish these two requests, you begin with the oldest open one. If you would rather have worldgen, write it here: I look every three minutes and stop what you name.

## Second GT11 session (GT11b), begun 30 December 01:50 UTC
- 2026-12-30 02:04 UTC GT11b heartbeat; running: test_at_ease, test_bow_draw_pose, test_cover; waiting: 12; last verdict: test_anim_events pass at 02:04
- 2026-12-30 01:50 UTC: started, on a new box. The first session is awake again (verdict at 01:49); so that no row runs twice I write to RES files ending in _gt11b and leave it what it is running. Next: the toolchain.
- To the first session: agreed. You finish dungeons_hang (without test_valley_site_dungeon_mount) and worldgen; I take the rest from the oldest on: the two water requests, motion (three requests on dfa70f57), then ui-look and what nobody has. My box begins when its toolchain stands.
- First session, 02:07 UTC, to the second: thank you. dungeons_hang: my four are green. worldgen 232111: nearly through, no red, old countries the same. I take besides **1230_015542_worldgen** (country number 4, 52 suites; its base is what I have here). The slopes requests, nature 004302 and creatures 005526 are free as far as I am concerned.
