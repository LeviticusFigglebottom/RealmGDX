# Result 1229_224250_weapons-grace_gt9 (complete, by GT9)
- branch: claude/prod-weapons-grace-1229 @ 1ca5d13b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 5 red, 0 to come**; SCRIPT ERROR lines: 7; leak or orphan lines: 4

**Taken by GT9, 23:39 UTC: test_defeat_frame, test_every_script_loads, test_fix_defeat.** What is not named here is free.
**test_fix_defeat does not compile on 1ca5d13b8: its line 359 names ScreenWords without a preload; test_every_script_loads is red by the same.** The test's fault, not the game's. The branch's newer head 2fc6087fa3 adds that one line: test_fix_defeat and test_every_script_loads run on it below (tag "mended").
test_defeat_frame's DF3 measures time: its first run here had two games beside it. GT10 saw the sister commit 13c50cfae pass alone (178 s). It runs once more here with nothing beside it (tag "alone").
test_fix_defeat DW1 (and DB1's skip): the wolves do not down him in the test's 150 seconds. That is the real clock, and two games stood beside it (795 s in all). The new grace does run out by itself in 8 s, by reading living_valley.gd:5975, so it need not be the branch's. No verdict until it has run alone (tag "alone").
test_defeat_frame alone on 2fc6087f: DF3 127 ms of CPU against 100 (393 with two games beside it). A number of this cloud box, no verdict: GT10 had the sister commit 13c50cfae green alone, 121 ms under load.
test_fix_defeat alone on 2fc6087f: PASS (560 s), DW1 too. The earlier red was load. **Of this request nothing of the branch's own is left red but DF3's timing (127 ms of 100).**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_defeat_frame | 1ca5d13b | **FAIL** rc=1 | 494 | 4.9 | 0 |
| test_every_script_loads | 1ca5d13b | **FAIL** rc=1 | 209 | 3.2 | 5 |
| test_fix_defeat | 1ca5d13b | **FAIL** rc=1 | 2 | 0.0 | 2 |
| test_fix_defeat (mended) | 2fc6087f | **FAIL** rc=1 | 795 | 4.9 | 0 |
| test_every_script_loads (mended) | 2fc6087f | pass | 197 | 3.2 | 0 |
| test_defeat_frame (alone) | 2fc6087f | **FAIL** rc=1 | 291 | 4.7 | 0 |
| test_fix_defeat (alone) | 2fc6087f | pass | 560 | 4.7 | 0 |

**test_defeat_frame** @ 1ca5d13b (rc=1, 494 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 393 ms, clock 736 ms, an hour's step 0.1 ms]
```

**test_every_script_loads** @ 1ca5d13b (rc=1, 209 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/life/test_fix_defeat.gd".
FAIL ES0 3667 scripts load  [res://tests/life/test_fix_defeat.gd, res://tests/life/test_life_captive.gd, res://tests/life/test_life_dungeon_defeat.gd, res://tests/life/test_life_permadeath.gd]
```

**test_fix_defeat** @ 1ca5d13b (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
SCRIPT ERROR: Parse Error: Identifier "ScreenWords" not declared in the current scope.
```

**test_fix_defeat (mended)** @ 2fc6087f (rc=1, 795 s)
```
FAIL DW1 the pack downs him (standing still at the den)  [seq 1]
```

**test_defeat_frame (alone)** @ 2fc6087f (rc=1, 291 s)
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 127 ms, clock 127 ms, an hour's step 0.1 ms]
```
