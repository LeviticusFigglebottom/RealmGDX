# Result 1225_005743_dungeons-db-two6_gt3 (part, 1 to come, 03:54 UTC, by GT3)
- branch: claude/cloud-db-small @ e2397ce04; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_db_boss_duels.** Whoever takes one of these: name it in your RES file, and it leaves this list.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_history | PASS | 51 | 2.7 | 2 |
| test_db_posts | **red** | 765 | 3.3 | 2 |
| test_db_secret_search | PASS | 74 | 3.0 | 2 |
| test_site_secrets | PASS | 124 | 2.5 | 2 |

test_db_posts:
```
  [FAIL] PO3 every one of 565 priced rooms holds a meant thing -- ["bot_geode_deep_delve_t5_s1 L0R05"]
SUMMARY: 22/23 PASS, 1 FAIL (726445 ms)
```
