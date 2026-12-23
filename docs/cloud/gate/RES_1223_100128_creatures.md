# Result 1223_100128_creatures (part, 1 to come, 10:17 UTC, by GT3)
- branch: claude/prod-lord-probe @ 09573912b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_db_bosses_unit | PASS | 27 | 1.9 | 2 |
| test_db_trophy | PASS | 167 | 2.5 | 2 |
| test_lord_fights | **red** | 272 | 2.5 | 0 |

test_lord_fights:
```
  [FAIL] bog_hag: LF4 his hall holds him -- 14.0 x 3.6 m; he 4.54 high, 2.84 to a side (size 1.00), low
SUMMARY: 87/88 PASS, 1 FAIL
```
