# Result 1230_180509_preview-dungeons_gt11b (part, 4 to come, 18:14 UTC, by GT11's second session)
- branch: claude/prod-dungeons-r29-z @ 6655e0bec7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **6 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 18:06 UTC: the suites named here; what nobody has named is free.

Still to come: test_db_lord_ship, test_dungeon_watch, test_site_composer, test_valley_site_dungeon_mount

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_site_made | 6655e0bec7 | pass | 43 | 3.2 | 0 | 0 | 2 |
| test_slain_stay_down | 6655e0bec7 | pass | 37 | 3.2 | 0 | 0 | 2 |
| test_every_script_loads | 6655e0bec7 | pass | 126 | 3.3 | 0 | 0 | 2 |
| test_last_procession | 6655e0bec7 | pass | 52 | 3.8 | 0 | 0 | 2 |
| test_site_late_ways | 6655e0bec7 | pass | 161 | 5.0 | 0 | 0 | 2 |
| test_db_mouths | 6655e0bec7 | pass | 278 | 3.4 | 0 | 0 | 2 |
