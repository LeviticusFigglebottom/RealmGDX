# Result 0101_110614_worldgen-w6-p4_gt4 (FINAL)
- branch: claude/prod-worldgen-five-try43-p4; run on 754557bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**Four of five green on 754557bf (quarter_things, common_rules, culture_halls, second_mouths).** test_db_mouths and the second run of biome_looks go to the newer fdab99e1 (0101_121431).
**test_biome_looks, two rows:** "every border changes colour over >= 20 m": the three narrowest are 12, 13 and 17 m, all others 21 m and more; and "the map builds on workers" took 36 s for 20 s allowed, with three games side by side: that one is the clock.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_quarter_things | - | PASS | 97 | 3.1 | 0 | - | 754557bf |
| test_common_rules | - | PASS | 53 | 3.0 | 0 | - | 754557bf |
| test_culture_halls | - | PASS | 153 | 3.1 | 0 | - | 754557bf |
| test_second_mouths | - | PASS | 405 | 3.3 | 0 | - | 754557bf |
| test_biome_looks | - | RED (exit 1) | 233 | 3.3 | 0 | - | 754557bf |

test_biome_looks, the failing lines:
```
FAIL the map builds on workers in 36223 ms
FAIL every border changes colour over >= 20 m ([12, 13, 17, 21, 21, 22, 25, 33, 34, 34, 36, 37, 41, 41, 43, 45, 45, 47, 48, 48, 49, 49, 49, 50, 52, 52, 54, 58, 61, 63, 64, 66, 68, 70, 71, 73, 78, 79, 79, 80, 81, 82, 83, 90, 104, 105, 107, 108, 111, 113, 119, 120, 120, 122])
FAIL: 354 passed, 2 failed
```
