# Result 1231_233817_interface-tap2-p4_gt8 (FINAL, 00:08 UTC, by GT8)
- branch: claude/prod-roll-tap@7da5cb55; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_roll_key | PASS | 0 | 140 | 0 | 0 |

**test_roll_key** (rc=0, 140 s)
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
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, standing: Shift tapped, he rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 as fast as it draws, walking: Shift tapped, he rolls (8 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 as fast as it draws: Shift held, he runs and lets go without a roll (true, false, 20 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, standing: Shift tapped, he rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 60 frames a second, walking: Shift tapped, he rolls (4 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 60 frames a second: Shift held, he runs and lets go without a roll (true, false, 12 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, standing: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:99)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:101)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL2 at 15 frames a second, walking: Shift tapped, he rolls (2 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:103)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:105)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:106)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:109)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
  PASS: RL2 at 15 frames a second: Shift held, he runs and lets go without a roll (true, false, 7 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:120)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL3 standing: a tap over a hitch of 250 ms rolls (4 frames, 306 ms)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:128)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:114)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:120)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL3 walking: a tap over a hitch of 250 ms rolls (3 frames, 313 ms)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:128)
       [2] _rolled (res://tests/ui/test_roll_key.gd:60)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:130)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:131)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
  PASS: RL3 held for 0.4 s with that hitch in it: a run, no roll (9 frames)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:133)
       [2] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:137)
       [3] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:70)
       [2] _rolls (res://tests/ui/test_roll_key.gd:139)
       [3] _rolled (res://tests/ui/test_roll_key.gd:62)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _press (res://tests/ui/test_roll_key.gd:79)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:141)
       [2] _rest (res://tests/ui/test_roll_key.gd:90)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:46)
       [1] _rolls (res://tests/ui/test_roll_key.gd:143)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=14 failed=0 cut=0
```

**Taken by GT8, 23:44 UTC: test_roll_key.** What is not named here is free.

test_roll_key: 14 of 14 with the mended row about the hitch of 250 ms.

