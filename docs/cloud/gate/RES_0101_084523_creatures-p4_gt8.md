# Result 0101_084523_creatures-p4_gt8 (FINAL, 09:42 UTC, by GT8)
- branch: claude/prod-creatures-cragz-p4@6fee4b1f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_crowd_leaves | PASS | 0 | 67 | 0 | 0 |
| test_hand_bars | PASS | 0 | 0 | 0 | 0 |
| test_n_fights_e2e_part_careful | PASS | 0 | 384 | 0 | 1 |
| test_n_fights_e2e_part_crag | PASS | 0 | 239 | 0 | 1 |
| test_n_fights_e2e_part_fall | PASS | 0 | 439 | 0 | 1 |
| test_rock_bars | PASS | 0 | 218 | 0 | 1 |
| test_town_nav | PASS | 0 | 2 | 0 | 0 |
| test_ws5b_watch_pursuit | PASS | 0 | 124 | 0 | 1 |

**test_crowd_leaves** (rc=0, 67 s)
```
```

**test_hand_bars** (rc=0, 0 s)
```
== test_hand_bars: 13 passed, 0 failed ==
```

**test_n_fights_e2e_part_careful** (rc=0, 384 s)
```
```

**test_n_fights_e2e_part_crag** (rc=0, 239 s)
```
```

**test_n_fights_e2e_part_fall** (rc=0, 439 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 8 passed, 0 failed ==
```

**test_rock_bars** (rc=0, 218 s)
```
```

**test_town_nav** (rc=0, 2 s)
```
```

**test_ws5b_watch_pursuit** (rc=0, 124 s)
```
```

**Taken by GT8, 08:48 UTC: test_town_nav, test_rock_bars, test_hand_bars, test_crowd_leaves, test_ws5b_watch_pursuit, test_n_fights_e2e.** What is not named here is free.

**All of GT8's are green on 6fee4b1f:** n_fights_e2e in its three parts (careful 384 s, crag, fall), ws5b_watch_pursuit, rock_bars, crowd_leaves, and town_nav and hand_bars, which are pure logic and take a second or two. n_family_e2e is GT6's.

