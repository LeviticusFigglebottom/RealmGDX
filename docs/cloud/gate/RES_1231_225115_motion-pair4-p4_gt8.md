# Result 1231_225115_motion-pair4-p4_gt8 (part, 3 to come, 22:59 UTC, by GT8)
- branch: claude/prod-motion-trial-p4@39c5f903; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | PASS | 0 | 107 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 158 | 0 | 0 |
| test_hud_layout | PASS | 0 | 56 | 0 | 0 |
| test_roll_held | PASS | 0 | 124 | 0 | 0 |

**test_dodge_feet** (rc=0, 107 s)
```
```

**test_every_script_loads** (rc=0, 158 s)
```
```

**test_hud_layout** (rc=0, 56 s)
```
```

**test_roll_held** (rc=0, 124 s)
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
  [PASS] [RH7] Shift down for 0.10 s from the blow landing: 1 rolls, [[&"rolled", 0.25]]
  [PASS] [RH7] Shift down for 0.40 s from the blow landing: 0 rolls, []
  [PASS] [RH7] Shift held 0.40 s, walking: 0 rolls
  [PASS] [RH7] Shift tapped, walking: 1 roll at once, [[&"rolled", 0.0]]
ROLL_HELD_SUMMARY: passed=18 failed=0
```

**Taken by GT8, 22:51 UTC: test_roll_held, test_roll_key, test_roll_cloak, test_dodge_feet, test_hud_layout, test_every_script_loads, test_n_fights_e2e.** What is not named here is free.

