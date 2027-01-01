# Result 0101_001438_motion-cloak10-p4_gt9 (part, 5 to come, by GT9)
- branch: claude/prod-motion-board-p4 @ 8977da1c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 5 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 00:18 UTC: test_cloak_under_board, test_cloak_rider, test_cloak_falls, test_roll_cloak, test_cloak_statures, test_every_script_loads.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_cloak_rider [--fixed-fps 60] | 8977da1c | **FAIL** rc=1 | 40 | 3.5 | 0 |

**test_cloak_rider [--fixed-fps 60]** @ 8977da1c (rc=1, 40 s)
```
  [FAIL] CR6 gallop: it bends to and fro by 0.15 rad; as it was 0.15
  [FAIL] CR3 gallop: the hem 0.55 m out, 0.40 at the trot; its upper half 0.55 and 0.36 rad
  [FAIL] CR4 halt: the hem 0.410 m into her croup at most
  [FAIL] CR4 trot: the hem 0.357 m into her croup at most
  [FAIL] CR4 canter: the hem 0.289 m into her croup at most
  [FAIL] CR4 gallop: the hem 0.257 m into her croup at most
  [FAIL] PLANT as it was it neither streams nor lies on her
```
