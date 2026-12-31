# Result 1231_224959_interface-tap1-p4_gt8 (FINAL, 23:45 UTC, by GT8)
- branch: claude/prod-pointer@cc028751; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_controls_remap_page | PASS | 0 | 118 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 139 | 0 | 0 |
| test_roll_key | **FAIL** | 1 | 144 | 0 | 0 |

**test_controls_remap_page** (rc=0, 118 s)
```
CONTROLS_REMAP_PAGE_SUMMARY: passed=91 failed=0
```

**test_every_script_loads** (rc=0, 139 s)
```
```

**test_roll_key** (rc=1, 144 s)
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
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (10 frames)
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
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (5 frames)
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
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 33 frames)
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
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (4 frames)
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
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (4 frames)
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
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 11 frames)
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
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 9 frames)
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
  FAIL: RL3 standing: a tap over a hitch of 250 ms rolls (3 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:43)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rolled (res://tests/ui/test_roll_key.gd:59)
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
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls (3 frames)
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
  PASS: RL3 held for 0.4 s with that hitch in it: a run, no roll (9 frames)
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
ROLL_KEY_SUMMARY: passed=13 failed=1 cut=0
```

**Taken by GT8, 22:50 UTC: test_roll_key, test_controls_remap_page, test_every_script_loads, test_every_page_script_loads.** What is not named here is free.

**test_every_page_script_loads does not exist on cc028751** (no file of that name), so it is not run.

**test_roll_key: one row of 14 red, RL3 "standing: a tap over a hitch of 250 ms rolls (3 frames)".** The same suite is green on 39c5f903, which carries this commit with motion's roll (1231_225115_motion-pair4-p4, the same box). The lane asks for it anew on 7da5cb55 (1231_233817_interface-tap2-p4).

