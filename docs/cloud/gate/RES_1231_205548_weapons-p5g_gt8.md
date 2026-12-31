# Result 1231_205548_weapons-p5g_gt8 (FINAL, 21:33 UTC, by GT8)
- branch: claude/prod-weapons-p4@e3379654; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_gear_on_back | **FAIL** | 1 | 63 | 0 | 0 |

**test_gear_on_back** (rc=1, 63 s)
```
  [FAIL] GB1 :: bow_short, sit, stow_back recurve_bow: 6.8 cm off at the nearest (tick 110)
  [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 19.2 cm off (tick 10), socket (0.0, 0.24, 0.04)
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] GB1 :: bow_short, sit, stow_back recurve_bow: 6.8 cm off at the nearest (tick 110)
  [FAIL] GB2 :: bow_short, sit, stow_back recurve_bow: its middle 19.2 cm off (tick 10), socket (0.0, 0.24, 0.04)
GEAR ON BACK: 103 checks, 2 failed
```

**Taken by GT8, 21:09 UTC: test_gear_on_back.** What is not named here is free.

**test_gear_on_back in its short form: 2 of 103 red, both the recurve bow on a sitting man's back** (bow_short: 6.8 cm off at the nearest, its middle 19.2 cm off). The whole table (all=1) was not asked for and not run; on a807e7a7 it had 55 of 975 red.

