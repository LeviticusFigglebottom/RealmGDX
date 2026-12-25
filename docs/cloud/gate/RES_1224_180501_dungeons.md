# Result 1224_180501_dungeons (final, 15:05 UTC, by GT8)
- branch: claude/prod-puzzles-by-hand@162dd335; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| byhand_s10_ | PASS | 0 | 384 | 0 | 0 |
| byhand_s11_ | PASS | 0 | 344 | 0 | 0 |
| byhand_s12_ | PASS | 0 | 318 | 0 | 0 |
| byhand_s7_ | PASS | 0 | 259 | 0 | 0 |
| byhand_s8_ | PASS | 0 | 268 | 0 | 0 |
| byhand_s9_ | PASS | 0 | 351 | 0 | 0 |
| test_band_view_asks | PASS | 0 | 31 | 0 | 0 |
| test_band_view_asks_planted_always | **FAIL** | 1 | 26 | 0 | 0 |
| test_band_view_asks_planted_bound | **FAIL** | 1 | 26 | 0 | 0 |
| test_band_view_asks_planted_still | **FAIL** | 1 | 27 | 0 | 0 |

**byhand_s10_** (rc=0, 384 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_s11_** (rc=0, 344 s)
```
PASS lines: 23
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 23/23 PASS, 0 FAIL
```

**byhand_s12_** (rc=0, 318 s)
```
PASS lines: 23
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 23/23 PASS, 0 FAIL
```

**byhand_s7_** (rc=0, 259 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_s8_** (rc=0, 268 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

**byhand_s9_** (rc=0, 351 s)
```
PASS lines: 21
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
=== PUZZLES BY HAND ===
SUMMARY: 21/21 PASS, 0 FAIL
```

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

GT8 has all six. REALM_PZ_QUICK=1 stands beside REALM_PZ_ONLY: the named seed is played whole, only the building of the other valleys is left out.

