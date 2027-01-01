# Result 0101_075354_motion-gown-p4_gt9 (part, 7 to come, by GT9)
- branch: claude/prod-motion-board-p4 @ 83268718; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 7 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 07:57 UTC: test_cloak_falls, test_cloak_rider, test_cloak_under_board, test_gear_on_back, test_roll_cloak, test_shoulder_closed, test_statures, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_falls [--fixed-fps 60] | 83268718 | **FAIL** rc=1 | 62 | 3.8 | 0 |

**test_cloak_falls [--fixed-fps 60]** @ 83268718 (rc=1, 62 s)
```
  [FAIL] CF7 cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
  [FAIL] CF7 mail+cloak, walk: it slants 16.9 degrees, its last link 1.8 more than its first; the hem swings 121 mm
```
