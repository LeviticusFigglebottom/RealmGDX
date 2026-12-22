# Result 1222_153710_motionclimb
- branch: claude/fix-swim-climb @ 048d58169bf358a06dca74a91931c0cda9d8e0f3; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME; all direct runs (not rows in run_godot_headless_ci.ps1)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_climb_out | **FAIL 21/27** (exit 6) | 159 | CO2 x6 |
| test_swim_and_needs | PASS 36/36 | 28 | digest c3a61e48e49d6316... |
| test_out_of_the_water | **FAIL** 3 (exit 3) | 593 | OW1, OW2, OW4 |

```
test_climb_out        [FAIL] CO2 :: 0.067 m in the longest tick, fists 0.28 m from the edge's height
                      [FAIL] CO2 :: 0.052 m ... fists 0.28 m   [FAIL] CO2 :: 0.088 m ... fists 0.26 m
                      [FAIL] CO2 :: 0.052 m ... fists 0.28 m   [FAIL] CO2 :: 0.060 m ... fists 0.30 m
                      [FAIL] CO2 :: 0.052 m ... fists 0.25 m
test_out_of_the_water [FAIL] OW1 :: 48 places in cloth, 3 hold him, the longest 40.0 s, 1 climbs
                      [FAIL] OW2 :: 48 places in plate, 4 hold him, the longest 40.0 s, 1 climbs
                      [FAIL] OW4 :: planted, without the climb 1 of 16 hold him
```
- CO2: every climb's hands stop 0.25-0.30 m short of the edge's height (and a 5-9 cm jump in the longest tick).
- OW1/OW2: of 48 shore places, 3 (cloth) and 4 (plate) keep him in the water for the full 40 s, and only 1 climb happens.

- SCRIPT ERROR: 0; engine orphans: none reported
