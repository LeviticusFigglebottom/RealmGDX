# RES 0101_105014_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:48 UTC. claude/prod-creatures-doors-p4 beea18510. **Taken by GT7, 10:58 UTC: test_every_script_loads, test_foe_doors.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**FD3 is settled: the rule holds, the test strikes the wrong way.** With him held towards the foe, his blows take 0.0 through the boards and 34.2 health with the door open: green.
**Cause:** `_strikes` sets only `a.rotation.y`. The body is turned back by `a.face_yaw`, and the blow goes where the camera looks (`living_valley.gd:3809`, from `player_ctrl.cam_yaw`), so he struck away from the foe and both counts were 0.
**Mend for the test,** after each of its `a.rotation.y = atan2(out.x, out.y)` and again in the loop of 50 frames (I held it there too and did not try without):
```
a.face_yaw = a.rotation.y
lv.player_ctrl.cam_yaw = wrapf(a.face_yaw + PI, -PI, PI)
```
The sign in the test is right; the three extra rows below are my tries on the way (the first, turned about, was a wrong guess).

## Red
- `test_foe_doors` rc 1, 249 s, 0 SCRIPT ERROR, peak 4899 MB, 1 beside at start
    - [FAIL] FD3 his own blows through the boards: 0.0, and with the door open: 0.0
    - SUMMARY: 8/9 PASS, 1 FAIL
- `test_foe_doors: he turned towards the foe in FD3` rc 1, 284 s, 0 SCRIPT ERROR, peak 4829 MB, 0 beside at start
    - [FAIL] FD3 his own blows through the boards: 0.0, and with the door open: 0.0
    - SUMMARY: 8/9 PASS, 1 FAIL
- `test_foe_doors: FD3 looked into` rc 1, 310 s, 0 SCRIPT ERROR, peak 4914 MB, 1 beside at start
    - [FAIL] FD3 his own blows through the boards: 0.0, and with the door open: 0.0
    - SUMMARY: 8/9 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | beea18510 | pass | 154 | 3.6 | 0 |
| test_foe_doors --  face_yaw held towards the foe in FD3 | beea18510 | pass | 280 | 4.9 | 0 |
