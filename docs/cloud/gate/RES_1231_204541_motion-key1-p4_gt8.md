# Result 1231_204541_motion-key1-p4_gt8 (FINAL, 21:31 UTC, by GT8)
- branch: claude/prod-motion-trial-p4@357f9305; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_roll_key_as_it_is_first | PASS | 0 | 143 | 0 | 0 |
| test_roll_key_as_it_is_second | PASS | 0 | 119 | 0 | 0 |
| test_roll_key_fixed_fps_60 | PASS | 0 | 131 | 0 | 0 |

**test_roll_key_as_it_is_first** (rc=0, 143 s)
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
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:60)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:62)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift tapped: he rolls
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:65)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:66)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:69)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:71)
       [2] _rolled (res://tests/ui/test_roll_key.gd:55)
       [3] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift held: he runs, and lets go without a roll (true, false)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:75)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:77)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:44)
       [2] _rolls (res://tests/ui/test_roll_key.gd:79)
       [3] _rolled (res://tests/ui/test_roll_key.gd:55)
       [4] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:46)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:81)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:83)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=4 failed=0 cut=0
```

**test_roll_key_as_it_is_second** (rc=0, 119 s)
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
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:60)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:62)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift tapped: he rolls
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:65)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:66)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:69)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:71)
       [2] _rolled (res://tests/ui/test_roll_key.gd:55)
       [3] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift held: he runs, and lets go without a roll (true, false)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:75)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:77)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:44)
       [2] _rolls (res://tests/ui/test_roll_key.gd:79)
       [3] _rolled (res://tests/ui/test_roll_key.gd:55)
       [4] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:46)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:81)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:83)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=4 failed=0 cut=0
```

**test_roll_key_fixed_fps_60** (rc=0, 131 s)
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
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:60)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:62)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift tapped: he rolls
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:65)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:66)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:69)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:71)
       [2] _rolled (res://tests/ui/test_roll_key.gd:55)
       [3] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 Shift held: he runs, and lets go without a roll (true, false)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:75)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:77)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:44)
       [2] _rolls (res://tests/ui/test_roll_key.gd:79)
       [3] _rolled (res://tests/ui/test_roll_key.gd:55)
       [4] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _tap (res://tests/ui/test_roll_key.gd:46)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:81)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
ERROR: Condition "det == 0" is true.
   at: affine_invert (core/math/transform_2d.cpp:51)
   GDScript backtrace (most recent call first):
       [0] _key (res://tests/ui/test_roll_key.gd:40)
       [1] _rolls (res://tests/ui/test_roll_key.gd:83)
       [2] settle (res://tests/ui/text_fit_host.gd:64)
  PASS: RL1 where the run is a switch, Alt rolls and Shift does not
ROLL_KEY_SUMMARY: passed=4 failed=0 cut=0
```

**Taken by GT8, 20:46 UTC: test_roll_key.** What is not named here is free.

**The question of the request: test_roll_key is green in all three runs on 357f9305 (twice as it is, once with --fixed-fps 60), and in all three without the roll on 7e57acbe (1231_204542_motion-key2-p4).** The red GT7 saw did not come back here in six runs, two to three games beside each other. So it is neither the pair as such nor the frame rate; a busy box is left as the likely cause, not shown.

