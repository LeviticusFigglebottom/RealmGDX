# Result 1224_230437_weapons_gt3 (final, 23:20 UTC, by GT3)
- branch: claude/prod-weapons-throw @ 747608336; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_throwing on 74760833: 26 of 29, no script error any more (the hint is asked for by its right name).**

**FAR, both rows: nearer, and wrong the other way now.** Where it comes down is the same to the centimetre as on ae00c249 (GT4); the feather has moved from short of it to beyond it:

| | comes down at z | feather on ae00c249 | feather on 74760833 | off now (1.2 m allowed) |
|---|---|---|---|---|
| knife | 47.84 | 40.28 (7.6 m short) | 52.70 | 4.9 m too far |
| javelin | 70.57 | 50.30 (20.3 m short) | 73.68 | 3.1 m too far |

So reckoning with the hard throw was right, and something the flight loses is still left out of `falls_short`: more for the light knife than for the javelin, which looks like the air's drag, or a send-off a little under the hard throw's speed. That is read from the figures, not tried. The angles are right (11 and 28 degrees).

REST "he can take it up" is the known one, the test's own (GT10: the tied horse wins the key, 1224_213831_country-pt3_gt10).

**test_shot_as_drawn on 74760833: 103 of 104. AS10 is mended: he leans back 11 degrees with the javelin and 6 with the knife (16 allowed; 23 and 21 on 04cdc90d), and the plant finds the old bend out (25 and 20).**

Red is the plant of the new AS11 alone: with the old switch the shot turns no more than with the new blend (0.4 degrees a centimetre in both, 3.0 wanted of the plant). **The slide does not get to the switch:** it stands at BODY_CLOSE_M = 0.85 m, and the mark comes no nearer than 0.98 m (`out.z` in the green row beside it: "from 0.98 to 2.05 m"). `_slide` counts i from -50; begun some 20 or more centimetres nearer it would cross 0.85. Until then the green AS11 covers only the outer two thirds of the blend (0.85 to 1.25 m). From the source and the figures, not tried; no second run.

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_shot_as_drawn, test_throwing

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_shot_as_drawn | **red** | 436 | 3.9 | 2 |
| test_throwing | **red** | 252 | 3.6 | 2 |

test_shot_as_drawn:
```
  [FAIL] AS11 planted, the old switch: 0.4 degrees in one centimetre, at 0.99 m
```

test_throwing:
```
CHECK FAIL REST he can take it up life
CHECK FAIL FAR wpn.thrown.knife: and there it comes down (31.33679, 2.49435, 47.83881), the feather (31.33926, 2.5, 52.69808)
CHECK FAIL FAR wpn.thrown.javelin: and there it comes down (31.36006, 2.204081, 70.56931), the feather (31.42883, 2.0124, 73.68211)
TEST throwing FAIL (29 checks, 3 failed)
```
