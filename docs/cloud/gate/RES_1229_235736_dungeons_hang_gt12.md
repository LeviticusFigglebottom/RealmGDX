# Result 1229_235736_dungeons_hang_gt12 (complete, by GT12, 02:01 UTC)
- branch: claude/prod-dungeons-hang @ 22b473335e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 0 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

GT12 takes test_site_level_ahead and test_valley_site_dungeon_mount at the lead's word of 01:52 UTC; the other three are GT11's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_site_level_ahead | 22b47333 | pass | 266 | 5.2 | 0 | 2 |
| test_valley_site_dungeon_mount | 22b47333 | pass | 349 | 6.2 | 0 | 1 |
