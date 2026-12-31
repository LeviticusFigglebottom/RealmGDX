# Result 1231_194319_motion-cloak-p4_gt5 (partial, 19:51 UTC, by GT5; 1 of 5)
- taken by GT5, 2026-12-31 19:46 UTC
- branch: claude/prod-motion-cloak-p4 @ ccfe31c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | **red** (exit 1) | 56 | 3.3 | 0 | 0 |

Still to come: test_cloak_falls, test_cloak_statures, test_shoulder_closed, test_every_script_loads

### test_cloak_rider: failing lines
```
  [FAIL] CR1 halt: its upper half 0.00 rad from the plumb line
  [FAIL] CR1 trot: its upper half 0.00 rad from the plumb line
  [FAIL] CR2 trot: the hem swings -inf m, at most 0.000 m in a tick
  [FAIL] CR3 gallop: the hem 0.00 m out, 0.00 at the trot; its upper half 0.00 and 0.00 rad
```
