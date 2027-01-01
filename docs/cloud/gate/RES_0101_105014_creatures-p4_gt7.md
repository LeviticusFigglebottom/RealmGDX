# RES 0101_105014_creatures-p4_gt7
- **in work, 1 to go**, GT7, 2027-01-01 11:43 UTC. claude/prod-creatures-doors-p4 beea18510. **Taken by GT7, 10:58 UTC: test_every_script_loads, test_foe_doors.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**FD3 is red in its counter-check, not in its rule:** through the boards his blows take nothing (as they should), but with the door open they take nothing either, so "his blows through the boards hurt nobody" is not shown.
**My first guess was wrong:** I thought `_strikes` turned his back to the foe (`atan2(out.x, out.y)`, his front being -Z). A copy with that line turned gives the same red, 0.0 and 0.0. The run that prints each blow shows: the blow is made whole (windup, active, recover), the foe 1.3 m off keeps his 85 health, and he himself steps AWAY from the foe. So I now look at `face_yaw` and `player_ctrl.cam_yaw`, which the test does not set (living_valley.gd:3809 takes his front from the camera); a run with both held towards the foe is under way.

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
