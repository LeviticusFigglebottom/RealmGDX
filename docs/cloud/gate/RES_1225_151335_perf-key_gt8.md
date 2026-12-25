# Result 1225_151335_perf-key_gt8 (final, 15:27 UTC, by GT8)
- branch: claude/prod-perf-key@07719068; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_band_view_asks | PASS | 0 | 35 | 0 | 0 |
| test_band_view_asks_planted_always | **FAIL** | 1 | 34 | 0 | 0 |
| test_band_view_asks_planted_still | **FAIL** | 1 | 35 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 132 | 0 | 0 |

**test_band_view_asks** (rc=0, 35 s)
```
BAND VIEW ASKS: 10 passed, 0 failed
```

**test_band_view_asks_planted_always** (rc=1, 34 s)
```
  [FAIL] AS1 :: forty looks on the move with 0 at his side: the key is not asked -- 40 times
  [FAIL] AS1 :: forty looks on the move with 2 at his side: the key is not asked -- 40 times
  [FAIL] AS2 :: forty looks standing alone: the key is not asked -- 40 times
  [FAIL] AS3 :: standing with a follower the one met is the key's pick -- asked 12 times, talk:hilda
  [FAIL] AS4 :: a target far behind him is not the one met -- talk:hilda
BAND VIEW ASKS: 5 passed, 5 failed
BAND VIEW ASKS: FAIL
```

**test_band_view_asks_planted_still** (rc=1, 35 s)
```
  [FAIL] AS5 :: nine hundred metres off he lives the same second in a few steps -- 0 steps, 0.00 s
  [FAIL] AS5 :: and nothing is lost when a player comes -- 0.017 s
BAND VIEW ASKS: 8 passed, 2 failed
BAND VIEW ASKS: FAIL
```

**test_every_script_loads** (rc=0, 132 s)
```
```

**Taken by GT8, 15:19 UTC: test_every_script_loads, test_band_view_asks, test_n_band_e2e, test_sellsword_muster_journey.** What is not named here is not mine.

**test_n_band_e2e and test_sellsword_muster_journey: not run here,** as the note asks: GT10 has both from 3f3eb7d2 (1225_145013_perf-asks1): the first green, the second red with the exit 7 it has without this change too.

**As the note asks: always is red at AS1 and AS2, still at AS5; bare green, every script loads.**

