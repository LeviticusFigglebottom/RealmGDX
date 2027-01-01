# RES 0101_105014_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:35 UTC. claude/prod-creatures-doors-p4 beea18510. **Taken by GT7, 10:58 UTC: test_every_script_loads, test_foe_doors.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**FD3 is red in its counter-check, not in its rule:** through the boards his blows take nothing (as they should), but with the door open they take nothing either. `_strikes` sets `a.rotation.y = atan2(out.x, out.y)`; his front is -Z (test_n_home_e2e:125 turns him with `atan2(-d.x, -d.y)`), so I think he strikes with his back to the foe. A run of a copy with that one line turned is waiting here; until it is green this is a guess, and "his blows through the boards hurt nobody" is not shown.

## Red
- `test_foe_doors` rc 1, 249 s, 0 SCRIPT ERROR, peak 4899 MB, 1 beside at start
    - [FAIL] FD3 his own blows through the boards: 0.0, and with the door open: 0.0
    - SUMMARY: 8/9 PASS, 1 FAIL
- `test_foe_doors: he turned towards the foe in FD3` rc 1, 284 s, 0 SCRIPT ERROR, peak 4829 MB, 0 beside at start
    - [FAIL] FD3 his own blows through the boards: 0.0, and with the door open: 0.0
    - SUMMARY: 8/9 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | beea18510 | pass | 154 | 3.6 | 0 |
