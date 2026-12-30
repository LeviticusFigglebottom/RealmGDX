# Result 1229_235736_dungeons_hang_gt11 (part, 4 to come, 01:49 UTC, by GT11)
- branch: claude/prod-dungeons-hang @ 22b47333; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **1 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, 00:50 UTC: all five suites of the request.

Still to come: test_db_after_reach, test_db_kinds_e2e, test_site_level_ahead, test_valley_site_dungeon_mount

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_db_site_after | 22b47333 | pass | 46 | 3.0 | 0 | 0 | 0 |
