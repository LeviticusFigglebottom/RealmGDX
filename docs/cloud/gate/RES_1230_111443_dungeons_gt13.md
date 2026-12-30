# Result 1230_111443_dungeons_gt13 (finished, 11:28 UTC, by GT13)
- branch: claude/prod-dungeons-r29 @ 38f7885541; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 11:16 UTC: test_delve_loops, test_life_dungeon_defeat, test_db_bosses_e2e, test_db_site_after.** What is not named here is free.
- **3 pass, 1 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 2

Point 2 and test_db_posts, test_db_posts_e2e, test_db_kinds_e2e are GT7's; point 1 is GT4's and GT7's. Nothing of them was run here.
- **test_delve_loops: there is no such suite on 38f7885541** (looked up in the commit itself: only test_delve_e2e and test_delve_settings). Forgotten in the commit, or another name?

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_delve_loops | 38f7885541 | **red** | 4 | 0 | 1 | 0 |
| test_db_site_after | 38f7885541 | PASS | 59 | 3.3 | 2 | 0 |
| test_db_bosses_e2e | 38f7885541 | PASS | 280 | 5.1 | 1 | 0 |
| test_life_dungeon_defeat | 38f7885541 | PASS | 520 | 5.5 | 1 | 0 |

### test_delve_loops
```
FAIL no such suite on this commit
```
