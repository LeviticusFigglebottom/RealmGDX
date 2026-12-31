# Result 1231_211225_motion-pair3-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-motion-trial-p4 @ 276822a2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 21:20 UTC: test_every_script_loads, test_roll_key, test_roll_held, test_roll_cloak, test_dodge_feet, test_hud_layout.** What is not named here is free.

**test_hud_layout: not MOTION's.** The same seven rows are red on INTERFACE's own fd14ed76 (1231_202827_interface-trade-p4_gt6). The roll's row in the help makes seven keys on the first evening where the suite allows four to six (L2, six times), and `@roll` is no action of the input map (L4; controls_help.gd:37). INTERFACE: either drop a row, or let the suite know both.

**test_roll_held RH7: the pair meets here, and it looks like the test's fault, not the game's.** INTERFACE's bc8473f182 counts a press as a tap when it is let go within 0.2 s OR within two drawn frames (player_controller.gd, ROLL_TAP_FRAMES, `Engine.get_process_frames()`). The suite switches the hero's own tick off and steps him by hand, so I expect no frame to be drawn during its 0.40 s and the second rule to be always true. Two rows red, both the 0.40 s hold; the 0.10 s tap is green. test_roll_key, which plays in real frames, is green on the same commit. To prove it: let the suite await two frames within the hold.

**test_roll_cloak: the same rows and the same numbers as on the roll alone** (e0eba0f1, 1231_205723_motion-roll5-p4_gt8), so the pair did not do it; RC1 and RC2 are red all three ways, RC3 and the planted one are green. Every line is quoted below.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 276822a2 | pass | 116 | 3.5 | 0 |
| test_roll_key | 276822a2 | pass | 116 | 4.7 | 0 |
| test_roll_held [--fixed-fps 60] | 276822a2 | **FAIL** rc=1 | 88 | 3.5 | 0 |
| test_roll_cloak | 276822a2 | **FAIL** rc=1 | 54 | 3.6 | 0 |
| test_dodge_feet | 276822a2 | pass | 84 | 3.5 | 0 |
| test_hud_layout | 276822a2 | **FAIL** rc=7 | 42 | 3.5 | 0 |

test_roll_key @ 276822a2, lines asked for:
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
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:100)
       [3] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 56 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (8 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (7 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:100)
       [3] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 25 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:93)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:95)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:97)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:100)
       [3] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:108)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:110)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:112)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:108)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:110)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:112)
       [2] _rolled (res://tests/ui/test_roll_key.gd:57)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:116)
       [3] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:67)
       [2] _rolls (res://tests/ui/test_roll_key.gd:118)
       [3] _rolled (res://tests/ui/test_roll_key.gd:59)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _press (res://tests/ui/test_roll_key.gd:74)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:120)
       [2] _rest (res://tests/ui/test_roll_key.gd:84)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:122)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=13 failed=0 cut=0
```

**test_roll_held [--fixed-fps 60]** @ 276822a2 (rc=1, 88 s)
```
  [FAIL] [RH7] Shift down for 0.40 s from the blow landing: 1 rolls, [[&"rolled", 0.0]]
  [FAIL] [RH7] Shift held 0.40 s, walking: 1 rolls
```

**test_roll_cloak** @ 276822a2 (rc=1, 54 s)
```
  [FAIL] RC1 ahead: the hem at most 0.24 m over the highest of him (at 0.17 s), -0.11 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 ahead: it goes round him 0.00 s after he goes over, and hangs 0.02 s after the roll
  [FAIL] RC1 back: the hem at most 0.42 m over the highest of him (at 0.32 s), -0.17 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 back: it goes round him 0.00 s after he goes over, and hangs 0.12 s after the roll
  [FAIL] RC1 left: the hem at most 0.24 m over the highest of him (at 0.20 s), -0.20 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 left: it goes round him 0.00 s after he goes over, and hangs 0.00 s after the roll
```

test_roll_cloak @ 276822a2, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
       ahead: { &"over": 0.23718750476837, &"at": 0.16666666666667, &"under": -0.11208213537931, &"seen": 34, &"late": 0.0, &"hangs": 0.02 }
       back: { &"over": 0.41778028011322, &"at": 0.31666666666667, &"under": -0.16776733517647, &"seen": 34, &"late": 0.0, &"hangs": 0.12 }
       left: { &"over": 0.24399489164352, &"at": 0.2, &"under": -0.19667233943939, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
       ahead as it was: { &"over": 0.77007246017456, &"at": 0.16666666666667, &"under": -0.59395672798157, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
       back as it was: { &"over": 1.06453323364258, &"at": 0.31666666666667, &"under": -0.81358750581741, &"seen": 34, &"late": 0.0, &"hangs": 0.08666666666667 }
       left as it was: { &"over": 0.75905698537827, &"at": 0.18333333333333, &"under": -0.50925384879112, &"seen": 34, &"late": 0.0, &"hangs": 0.00333333333333 }
  [FAIL] RC1 ahead: the hem at most 0.24 m over the highest of him (at 0.17 s), -0.11 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 ahead: it goes round him 0.00 s after he goes over, and hangs 0.02 s after the roll
  [FAIL] RC1 back: the hem at most 0.42 m over the highest of him (at 0.32 s), -0.17 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 back: it goes round him 0.00 s after he goes over, and hangs 0.12 s after the roll
  [FAIL] RC1 left: the hem at most 0.24 m over the highest of him (at 0.20 s), -0.20 m over the floor at the lowest, 34 ticks
  [FAIL] RC2 left: it goes round him 0.00 s after he goes over, and hangs 0.00 s after the roll
  [PASS] PLANT as it was, going back: 1.06 m over him
  [PASS] RC3 no breath: his hips go down 0.28 m by 0.08 s, half a second on -0.012 m, no roll
ROLL_CLOAK_SUMMARY: passed=2 failed=6
```

**test_hud_layout** @ 276822a2 (rc=7, 42 s)
```
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L2 inn help: the first evening's keys (7), then all (19)  
FAIL L2 valley help: the first evening's keys (7), then all (20)  
FAIL L4 every help row names a real input action  [&"@roll", &"@roll"]
test_hud_layout: 136 checks, 7 failed
```
