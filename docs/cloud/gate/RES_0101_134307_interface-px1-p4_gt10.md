# Result 0101_134307_interface-px1-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-interface-p4 @ 5dbbf544; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 1

**Taken by GT10, 13:46 UTC: test_map_country, test_map_quarters, test_place_book, test_every_script_loads.** What is not named here is free.
test_map_quarters: the same script error as on a4b6bf9bb3 (line 74), so it is not repeated.
test_map_country CM25: red twice.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_map_country | 5dbbf544 | **FAIL** rc=1 | 389 | 5.7 | 0 |
| test_map_quarters | 5dbbf544 | **FAIL**, a script error left it standing; ended by the runner | 526 | 3.7 | 1 |
| test_place_book | 5dbbf544 | pass | 219 | 5.4 | 0 |
| test_every_script_loads | 5dbbf544 | pass | 161 | 3.7 | 0 |
| test_map_country (once more) | 5dbbf544 | **FAIL** rc=1 | 413 | 5.8 | 0 |

**test_map_country** @ 5dbbf544 (rc=1, 389 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
TEST map_country FAIL (79 checks, 1 failed)
```

**test_map_quarters** @ 5dbbf544 (rc=98, 526 s)
```
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array[Dictionary]')
```

**test_map_country (once more)** @ 5dbbf544 (rc=1, 413 s)
```
CHECK FAIL CM25: close over the town its houses of trade say what they are for, beside their roofs 0
TEST map_country FAIL (79 checks, 1 failed)
```
