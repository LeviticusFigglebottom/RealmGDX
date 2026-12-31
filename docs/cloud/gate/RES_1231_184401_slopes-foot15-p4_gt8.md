# Result 1231_184401_slopes-foot15-p4_gt8 (final, 19:35 UTC, by GT8)
- branch: claude/prod-slopes-falls@749c6436; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_falls_footing | **FAIL** | 1 | 859 | 0 | 1 |
| test_falls_rim | **FAIL** | 1 | 133 | 0 | 0 |
| test_step_slopes | PASS | 0 | 692 | 0 | 0 |
| test_work_free | PASS | 0 | 1028 | 0 | 1 |
| test_work_free_notch | **FAIL** | 1 | 120 | 0 | 0 |

**test_falls_footing** (rc=1, 859 s)
```
FAIL-LIST (-108.5, 20.9236, -170.5) [(0.45, 0.63, 0.06) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(0.45, 0.63, 0.06) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.16, 0.62, -0.27) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.16, 0.62, -0.27) floor false, hangs 0.1 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.16, 0.62, -0.27) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.02, 0.63, 0.21) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.02, 0.62, 0.21) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(0.45, 0.63, 0.06) floor false, hangs 0.1 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg]
FAIL-LIST (-108.25, 20.9236, -170.5) [(0.2, 0.63, 0.06) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(0.2, 0.63, 0.06) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.41, 0.62, -0.27) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.41, 0.62, -0.27) floor false, hangs 0.1 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.41, 0.62, -0.27) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.27, 0.63, 0.21) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(-0.27, 0.62, 0.21) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg] [(0.2, 0.63, 0.06) floor false, hangs 0.5 s, way [], air steps 0, touches Flora_1_0_open 90 deg Flora_1_0_open 90 deg]
FAIL FF1 2 of 62798 places round the falls hold a man [(-108.5, 20.9236, -170.5), (-108.25, 20.9236, -170.5)] (29 looked into); planted, a pit: 9 of 9
```

**test_falls_rim** (rc=1, 133 s)
```
FAIL FR6 planted, told only so far as the river's line: 6 places (half a metre on: 1)
(tail)
ok   FR4 the still water ends in the air at 0 places []
ok   FR4 planted, the water by the steps of the ground, as it was: 15 places
ok   FR6 at 0 places the world tells another water than is drawn []
FAIL FR6 planted, told only so far as the river's line: 6 places (half a metre on: 1)
ok   FR6 planted, told 0.2 m too high: 6062 places
ok   FR5 349 stones: 0.75 of the 5360 cells of the seam have one near, 0 off the ground, 0 under the sheet
ok   FR5 planted: every eighth stone (0.20 of the seam), and all a metre up (349 of 349 off the ground): each is told; as laid 0.75
test_falls_rim: 1 FAILED
```

**test_step_slopes** (rc=0, 692 s)
```
```

**test_work_free** (rc=0, 1028 s)
```
```

**test_work_free_notch** (rc=1, 120 s)
```
FAIL-LIST a townsman, wait 0.50, again 0.00: out of 6 of 9, not out: ["0/1 (0.28, -0.16, -0.53) freed 2 stood 0 floor 18 wall 0 hangs 0.22 way 0 v (1.6, 1.3, 0.0)", "1/1 (0.16, -0.4, -0.32) freed 2 stood 0 floor 7 wall 1 hangs 0.38 way 0 v (0.0, -2.8, 0.0)", "2/1 (0.15, -0.26, -0.23) freed 1 stood 0 floor 7 wall 0 hangs 0.40 way 0 v (1.3, 2.0, 0.0)"]
FAIL-LIST a townsman, wait 0.90, again 0.00: out of 6 of 9, not out: ["0/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 13 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "1/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)", "2/1 (0.26, -0.16, 0.0) freed 0 stood 0 floor 14 wall 0 hangs 0.43 way 0 v (1.6, 1.3, 0.0)"]
FAIL-LIST a townsman, wait 0.50, again 0.15: out of 6 of 9, not out: ["0/1 (0.28, -0.16, -0.53) freed 3 stood 0 floor 18 wall 0 hangs 0.38 way 0 v (1.6, 1.3, 0.0)", "1/1 (0.27, -0.16, -0.53) freed 2 stood 0 floor 15 wall 0 hangs 0.22 way 0 v (1.6, 1.3, 0.0)", "2/1 (0.07, -0.34, -0.23) freed 2 stood 0 floor 6 wall 0 hangs 0.35 way 1 v (0.0, 0.0, 0.0)"]
FAIL-LIST a townsman, wait 0.90, again 0.15: out of 6 of 9, not out: ["0/1 (0.2, -0.2, -0.42) freed 1 stood 0 floor 7 wall 0 hangs 0.53 way 0 v (1.4, 1.6, 0.0)", "1/1 (0.16, -0.4, -0.23) freed 1 stood 0 floor 31 wall 1 hangs 0.38 way 0 v (0.0, -2.8, 0.0)", "2/1 (0.13, -0.3, -0.23) freed 1 stood 0 floor 15 wall 0 hangs 0.68 way 0 v (1.2, 2.1, 0.0)"]
FAIL WF1 a townsman gets out of 6 of 9 notches on his own way: ticks he stood behind the lip [106, 0, 137, 106, 0, 133, 109, 0, 107], aside [8.99499702453613, 0.60174906253815, 0.77492958307266, 9.02108001708984, 0.45261943340302, 0.86321580410004, 9.01115608215332, 0.57609683275223, 0.93276166915894]; up the steep face he ran, which is no way out, at []
FAIL-LIST a townsman notch 0 way 1: (0.28, -0.16, -0.53) freed 2 stood 0 floor 18 wall 0 hangs 0.22 way 0 v (1.6, 1.3, 0.0)
FAIL-LIST a townsman notch 1 way 1: (0.16, -0.4, -0.32) freed 2 stood 0 floor 7 wall 1 hangs 0.38 way 0 v (0.0, -2.8, 0.0)
FAIL-LIST a townsman notch 2 way 1: (0.15, -0.26, -0.23) freed 1 stood 0 floor 7 wall 0 hangs 0.40 way 0 v (1.3, 2.0, 0.0)
FAIL WF1 a player in the notch with a lip of 1.00: ways that bring him out [1, 3, 5, 7], he rested at (-0.001039, 40.42176, 0.0)
```

**Taken by GT8, 18:57 UTC: test_falls_footing, test_falls_rim, test_work_free_notch, test_step_slopes, test_work_free.** What is not named here is free.

**test_falls_rim: the game's rows are all green (FR1 to FR6); only the plant of FR6 misses its mark.** "Told only so far as the river's line" gives 6 places, the test asks for more than 8 (half a metre on: 1); the other plant, 0.2 m too high, bites with 6062. By its rows it is the test's threshold, not the water: the limit or the plant is the lane's to set. It was red in the same row family on earlier shas (e982fb7b, edb4bd56).

**test_falls_footing: FF1 is the one red row, and the rock is no longer its cause.** 2 of 62,798 places hold a man, both beside each other at (-108.5, 20.9, -170.5) and (-108.25, 20.9, -170.5); in all looks he touches only `Flora_1_0_open` at 90 degrees: a plant's body on both sides, not FallsRockBody. The place held on edb4bd56 (-69.5, 11.2, -174.75) is not in the list any more.

**test_work_free_notch: two rows red.** A player in the notch with a lip of 1.00 comes out by ways 1, 3, 5, 7 only, not by 0, the open side (with lips of 0.60 to 0.95 he does); a townsman gets out of 6 of 9 notches, never of the three with way 1. The newer 655c6023 (1231_192136_slopes-notch17-p4) and 3885b208 (foot16: rim and footing) are taken by GT8.

