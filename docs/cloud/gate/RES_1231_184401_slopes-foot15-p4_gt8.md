# Result 1231_184401_slopes-foot15-p4_gt8 (part, 2 to come, 19:17 UTC, by GT8)
- branch: claude/prod-slopes-falls@749c6436; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_falls_footing | **FAIL** | 1 | 859 | 0 | 1 |
| test_falls_rim | **FAIL** | 1 | 133 | 0 | 0 |
| test_step_slopes | PASS | 0 | 692 | 0 | 0 |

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

**Taken by GT8, 18:57 UTC: test_falls_footing, test_falls_rim, test_work_free_notch, test_step_slopes, test_work_free.** What is not named here is free.

**test_falls_rim: the game's rows are all green (FR1 to FR6); only the plant of FR6 misses its mark.** "Told only so far as the river's line" gives 6 places, the test asks for more than 8 (half a metre on: 1); the other plant, 0.2 m too high, bites with 6062. By its rows it is the test's threshold, not the water: the limit or the plant is the lane's to set. It was red in the same row family on earlier shas (e982fb7b, edb4bd56).

**test_falls_footing: FF1 is the one red row, and the rock is no longer its cause.** 2 of 62,798 places hold a man, both beside each other at (-108.5, 20.9, -170.5) and (-108.25, 20.9, -170.5); in all looks he touches only `Flora_1_0_open` at 90 degrees: a plant's body on both sides, not FallsRockBody. The place held on edb4bd56 (-69.5, 11.2, -174.75) is not in the list any more.

