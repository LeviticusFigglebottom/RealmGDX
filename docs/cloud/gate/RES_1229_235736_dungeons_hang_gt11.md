# Result 1229_235736_dungeons_hang_gt11 (final, 01:57 UTC, by GT11)
- branch: claude/prod-dungeons-hang @ 22b47333; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **4 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 00:50 UTC: all five suites of the request.

Begun only at 01:49 UTC by a fault of my own start script, not of the branch. test_valley_site_dungeon_mount is GT12's by the lead's word of 01:52 UTC and does not run here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_site_after | 22b47333 | pass | 46 | 3.0 | 0 | 0 | 0 |
| test_db_kinds_e2e | 22b47333 | pass | 129 | 4.6 | 0 | 1 | 1 |
| test_site_level_ahead | 22b47333 | pass | 220 | 5.2 | 0 | 0 | 1 |
| test_db_after_reach | 22b47333 | pass | 324 | 5.9 | 0 | 0 | 1 |
