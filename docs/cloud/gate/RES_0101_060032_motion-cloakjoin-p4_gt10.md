# Result 0101_060032_motion-cloakjoin-p4_gt10 (part, 10 to come, by GT10)
- branch: claude/prod-motion-board-p4 @ 3fa18264; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 suites green, 1 red at the first run, 10 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 06:03 UTC: test_cloak_under_board, test_cloak_falls, test_cloak_statures, test_cloak_rider, test_roll_cloak, test_gear_on_back, test_shoulder_closed, test_arm_clear, test_figures, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | 3fa18264 | **FAIL** rc=1 | 62 | 3.8 | 0 |
| test_shoulder_closed | 3fa18264 | pass | 423 | 3.9 | 0 |

**test_cloak_falls [--fixed-fps 60]** @ 3fa18264 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```

test_cloak_falls [--fixed-fps 60] @ 3fa18264, lines asked for:
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 cloak, trot: it slants 30.0 degrees, its last link 10.4 more than its first; the hem swings 101 mm
  [PASS] CF7 cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [PASS] CF7 mail+cloak, trot: it slants 30.0 degrees, its last link 10.3 more than its first; the hem swings 101 mm
  [PASS] CF7 mail+cloak, run: it slants 38.4 degrees, its last link 13.9 more than its first; the hem swings 107 mm
  [PASS] CF7 mail+cloak: from shoulder to hem it slants 17 degrees at a walk, 30 at a trot, 38 at a run
```
