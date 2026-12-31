# Result 1231_205723_motion-roll5-p4_gt8 (FINAL, 21:33 UTC, by GT8)
- branch: claude/prod-motion-roll-p4@e0eba0f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | PASS | 0 | 94 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 137 | 0 | 0 |
| test_hud_layout | PASS | 0 | 44 | 0 | 0 |
| test_roll_cloak | **FAIL** | 1 | 66 | 0 | 0 |
| test_roll_held | PASS | 0 | 106 | 0 | 0 |

**test_dodge_feet** (rc=0, 94 s)
```
```

**test_every_script_loads** (rc=0, 137 s)
```
```

**test_hud_layout** (rc=0, 44 s)
```
```

**test_roll_cloak** (rc=1, 66 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       ahead: { &"over": 0.23716807365417, &"at": 0.16666666666667, &"under": -0.11464453905821, &"seen": 34, &"late": 0.0, &"hangs": 0.02 }
       back: { &"over": 0.43420326709747, &"at": 0.31666666666667, &"under": -0.16783892035484, &"seen": 34, &"late": 0.0, &"hangs": 0.12 }
       left: { &"over": 0.24393910169601, &"at": 0.2, &"under": -0.19466640472412, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
       ahead as it was: { &"over": 0.76986980438232, &"at": 0.16666666666667, &"under": -0.59598435878754, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
       back as it was: { &"over": 1.06456220149994, &"at": 0.31666666666667, &"under": -0.80964394330978, &"seen": 34, &"late": 0.0, &"hangs": 0.08666666666667 }
       left as it was: { &"over": 0.7590646147728, &"at": 0.18333333333333, &"under": -0.50933854699135, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
  [FAIL] RC1 ahead: the hem at most 0.24 m over the highest of him (at 0.17 s), -0.11 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 ahead: it goes round him 0.00 s after he goes over, and hangs 0.02 s after the roll
  [FAIL] RC1 back: the hem at most 0.43 m over the highest of him (at 0.32 s), -0.17 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 back: it goes round him 0.00 s after he goes over, and hangs 0.12 s after the roll
  [FAIL] RC1 left: the hem at most 0.24 m over the highest of him (at 0.20 s), -0.19 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 left: it goes round him 0.00 s after he goes over, and hangs 0.00 s after the roll
  [PASS] PLANT as it was, going back: 1.06 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=2 failed=6
```

**test_roll_held** (rc=0, 106 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [PASS] [RH1] arming_sword: 15 presses from the blow landing on, 15 rolls; the longest waited 0.35 s
       as it was: 4 of 15
  [PASS] [RH1] great_dane_axe: 23 presses from the blow landing on, 23 rolls; the longest waited 0.62 s
       as it was: 4 of 23
  [PASS] [RH1] ash_spear: 18 presses from the blow landing on, 18 rolls; the longest waited 0.43 s
       as it was: 5 of 18
  [PASS] [RH1] rondel_dagger: 10 presses from the blow landing on, 10 rolls; the longest waited 0.18 s
       as it was: 4 of 10
  [PASS] [RH1] spell_staff: 12 presses from the blow landing on, 12 rolls; the longest waited 0.40 s
       as it was: 0 of 12
  [PASS] [RH1] bastard_longsword: 19 presses from the blow landing on, 19 rolls; the longest waited 0.48 s
       as it was: 4 of 19
  [PASS] [PLANT] as it was 76 of these presses did nothing
  [PASS] [RH2] pressed going left, the keys to the right when he may: he goes 1.00 to the right
  [PASS] [RH3] a blow waits, then the roll is pressed: 1 roll, 0 further blows
  [PASS] [RH3] a roll waits, then a blow is pressed: 0 rolls, 1 further blow
  [PASS] [RH4] thrown down while the roll waits: 0 rolls, [[&"down", 0.03333333333333]]
  [PASS] [RH4] a page while the roll waits: 0 rolls, [[&"page", 0.03333333333333]]
  [PASS] [RH5] 2 breath left: 0 rolls, the gasp 1 times, [[&"breath", 0.0]]
       held 0.00 s, three minutes: { "presses": 104, "rolls": 32, "late": 45, "rolled": 32, "breath": 27 }
       held 0.20 s, three minutes: { "presses": 104, "rolls": 45, "rolled": 45, "late": 17, "newer": 13, "breath": 29 }
       held 0.30 s, three minutes: { "presses": 104, "rolls": 51, "rolled": 51, "down": 1, "newer": 16, "breath": 30, "late": 6 }
       held 0.45 s, three minutes: { "presses": 104, "rolls": 52, "rolled": 52, "down": 1, "newer": 17, "breath": 31, "late": 3 }
       held 0.65 s, three minutes: { "presses": 104, "rolls": 53, "rolled": 53, "down": 2, "newer": 17, "breath": 31, "late": 1 }
  [PASS] [RH6] presses that did nothing, too early: 45 of 104 as it was, 1 of 104 now; rolls 32, 53
       RH7 not asked: Shift is not bound to the roll on this branch
ROLL_HELD_SUMMARY: passed=14 failed=0
```

**Taken by GT8, 21:09 UTC: test_every_script_loads, test_roll_cloak, test_dodge_feet, test_roll_held, test_hud_layout.** What is not named here is free.

**test_roll_cloak, its first run: 2 of 8 rows green, RC1 and RC2 red in all three ways he rolls.** The rows are quoted above. RC1: the hem goes 0.24 m (ahead, left) and 0.43 m (back) over the highest of him and 0.11 to 0.19 m under the floor. RC2: it goes round him 0.00 s after he goes over in all three, a number of exactly nothing three times, so look first whether the test's start of "goes over" is found at all.
test_every_script_loads, test_dodge_feet, test_roll_held and test_hud_layout are green.

