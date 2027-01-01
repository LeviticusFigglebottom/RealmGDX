# Result 1231_225115_motion-pair4-p4_gt8 (FINAL, 00:33 UTC, by GT8)
- branch: claude/prod-motion-trial-p4@39c5f903; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | PASS | 0 | 107 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 158 | 0 | 0 |
| test_hud_layout | PASS | 0 | 56 | 0 | 0 |
| test_n_fights_e2e | guard | 124 | 2700 | 0 | 0 |
| test_n_fights_e2e_part_careful | PASS | 0 | 2154 | 0 | 1 |
| test_n_fights_e2e_part_crag | PASS | 0 | 287 | 0 | 1 |
| test_n_fights_e2e_part_fall | PASS | 0 | 444 | 0 | 1 |
| test_roll_cloak | PASS | 0 | 72 | 0 | 0 |
| test_roll_held | PASS | 0 | 124 | 0 | 0 |
| test_roll_key | PASS | 0 | 153 | 0 | 0 |

**test_dodge_feet** (rc=0, 107 s)
```
```

**test_every_script_loads** (rc=0, 158 s)
```
```

**test_hud_layout** (rc=0, 56 s)
```
```

**test_n_fights_e2e** (rc=124, 2700 s)
```
  [FAIL] PARLEY :: on the path up the camp's men see him (they come) -- 0 roused
(tail)
  [PASS] CAMP :: they strike at him -- hp 77 -> 66, 3 roused, nearest 0.9 m
  reached by keys 3 times, by stepping 1
region settlement hamlet_1 "Galimar" at (180, 520): stone, street round shrine_close, 60 buildings, fjordfolk, karst
region settlement hamlet_2 "Evamere" at (-320, 500): fish, green round well_square, 29 buildings, fjordfolk, karst
region settlement hamlet_3 "Yruwyn" at (580, 20): timber, green round timber_yard, 30 buildings, fjordfolk, mixed_forest
  [PASS] BOOT :: New Journey through the wizard reaches the walked valley (n_fights_2_15)
    TOAST [2600.1] Your lungs burn. Swim up!
    TOAST [2620.3] Your scouting improves: level 1.
```

**test_n_fights_e2e_part_careful** (rc=0, 2154 s)
```
```

**test_n_fights_e2e_part_crag** (rc=0, 287 s)
```
```

**test_n_fights_e2e_part_fall** (rc=0, 444 s)
```
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
== 8 passed, 0 failed ==
```

**test_roll_cloak** (rc=0, 72 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

       ahead: { &"over": -0.15593563318253, &"at": 0.21666666666667, &"under": 0.1387218940258, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.02 }
       back: { &"over": -0.09075857639313, &"at": 0.31666666666667, &"under": 0.00017576247454, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.12 }
       left: { &"over": -0.21146054506302, &"at": 0.2, &"under": 0.06459628373384, &"seen": 34, &"late": 0.01666666666667, &"hangs": 0.00333333333333 }
       ahead as it was: { &"over": 0.63584624290466, &"at": 0.18333333333333, &"under": -0.59526594400406, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
       back as it was: { &"over": 0.92374073028564, &"at": 0.31666666666667, &"under": -0.81369068145752, &"seen": 34, &"late": 0.0, &"hangs": 0.08666666666667 }
       left as it was: { &"over": 0.61908774137497, &"at": 0.18333333333333, &"under": -0.5220045042038, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
  [PASS] RC1 ahead: the hem at most -0.16 m over the highest of him (at 0.22 s), 0.14 m over the floor at the lowest, 34 ticks
  [PASS] RC2 ahead: it goes round him 0.02 s after he goes over, and hangs 0.02 s after the roll
  [PASS] RC1 back: the hem at most -0.09 m over the highest of him (at 0.32 s), 0.00 m over the floor at the lowest, 34 ticks
  [PASS] RC2 back: it goes round him 0.02 s after he goes over, and hangs 0.12 s after the roll
  [PASS] RC1 left: the hem at most -0.21 m over the highest of him (at 0.20 s), 0.06 m over the floor at the lowest, 34 ticks
  [PASS] RC2 left: it goes round him 0.02 s after he goes over, and hangs 0.00 s after the roll
  [PASS] PLANT as it was, going back: 0.92 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=8 failed=0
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

**test_roll_key** (rc=0, 153 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

region settlement hamlet_1 "Gwynostead" at (-300, -580): timber, street round timber_yard, 9 buildings, fjordfolk, birch_hills
region settlement hamlet_2 "Evunric" at (120, 460): stone, green round shrine_close, 28 buildings, hearthfolk, temperate_meadow
region settlement hamlet_3 "Feniwyn" at (220, -640): cloth, scatter round fold, 7 buildings, fenfolk, highland_moor
--- text 1.75 on (914, 514)
  PASS: the game took text size 1.75 (HUD orchestrator, HUD, hub: [1.75, 1.75, 1.75])
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (6 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (8 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:101)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:102)
       [3] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 15 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (7 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (3 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:101)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:102)
       [3] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 6 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:95)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:97)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:101)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:102)
       [3] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 10 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:110)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:112)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:110)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:112)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:116)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:117)
       [3] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
  PASS: RL3 held for 0.4 s with that hitch in it: a run, no roll (10 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:119)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:123)
       [3] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:125)
       [3] _rolled (res://tests/ui/test_roll_key.gd:59)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:76)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:127)
       [2] _rest (res://tests/ui/test_roll_key.gd:86)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:129)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=14 failed=0 cut=0
```

**Taken by GT8, 22:51 UTC: test_roll_held, test_roll_key, test_roll_cloak, test_dodge_feet, test_hud_layout, test_every_script_loads, test_n_fights_e2e.** What is not named here is free.

**test_roll_cloak is green whole now** (6 of 8 red on e0eba0f1, 1231_205723): the hem stays under the highest of him and over the floor in all three ways, and goes round him 0.02 s after he goes over. test_roll_held (fixed 60), roll_key, dodge_feet, hud_layout and every_script_loads are green too.



**The pair 39c5f903: nothing red.** Six suites green whole; test_n_fights_e2e green in all three of its parts (careful 2154 s, most of it the search for two toll-takers, which stand in seed 15 only; crag 287 s; fall 444 s). "No verdict" is only the whole suite in one run, cut at 2700 s. In that run one row was red, PARLEY "the camp's men see him (they come), 0 roused"; in the part crag, begun anew, 3 came and the row is green: GT5 saw the same row red at the end of its long run, so it goes with the long run before it, not with the roll.

