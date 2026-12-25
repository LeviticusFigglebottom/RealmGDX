# Result 1225_145405_perf-asks3_gt8 (final, 15:26 UTC, by GT8)
- branch: claude/prod-perf-asks@3f3eb7d2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_band_view_asks | PASS | 0 | 31 | 0 | 0 |
| test_band_view_asks_planted_always | **FAIL** | 1 | 26 | 0 | 0 |
| test_band_view_asks_planted_bound | **FAIL** | 1 | 26 | 0 | 0 |
| test_band_view_asks_planted_still | **FAIL** | 1 | 27 | 0 | 0 |

**test_band_view_asks** (rc=0, 31 s)
```
BAND VIEW ASKS: 12 passed, 0 failed
```

**test_band_view_asks_planted_always** (rc=1, 26 s)
```
  [FAIL] AS1 :: forty looks on the move with 0 at his side: the key is not asked -- 40 times
  [FAIL] AS1 :: forty looks on the move with 2 at his side: the key is not asked -- 40 times
  [FAIL] AS2 :: forty looks standing alone: the key is not asked -- 40 times
  [FAIL] AS3 :: standing with a follower the one met is the key's pick -- asked 12 times, talk:hilda
  [FAIL] AS4 :: a target far behind him is not the one met -- talk:hilda
BAND VIEW ASKS: 7 passed, 5 failed
BAND VIEW ASKS: FAIL
```

**test_band_view_asks_planted_bound** (rc=1, 26 s)
```
  [FAIL] AS6 :: 2400 looks: the same cart, and each cart keeps the caravan it would have -- 11 part, a cart in reach 106 times
BAND VIEW ASKS: 11 passed, 1 failed
BAND VIEW ASKS: FAIL
```

**test_band_view_asks_planted_still** (rc=1, 27 s)
```
  [FAIL] AS5 :: nine hundred metres off he lives the same second in a few steps -- 0 steps, 0.00 s
  [FAIL] AS5 :: and nothing is lost when a player comes -- 0.017 s
BAND VIEW ASKS: 10 passed, 2 failed
BAND VIEW ASKS: FAIL
```

**Taken by GT8, 15:00 UTC: test_band_view_asks and its three plants.** What is not named here is not mine.

**Green as it is, and each of the three plants is caught:** always at AS1 to AS4, still at AS5 (two rows), bound at AS6.

