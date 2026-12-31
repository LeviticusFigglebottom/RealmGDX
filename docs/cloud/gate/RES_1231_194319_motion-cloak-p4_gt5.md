# Result 1231_194319_motion-cloak-p4_gt5 (partial, 19:52 UTC, by GT5; 2 of 6)
- taken by GT5, 2026-12-31 19:46 UTC
- branch: claude/prod-motion-cloak-p4 @ ccfe31c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | **red** (exit 1) | 56 | 3.3 | 0 | 0 |
| test_cloak_falls | **red** (exit 1) | 82 | 3.4 | 0 | 0 |

Still to come: test_cloak_falls_on_batch11, test_cloak_statures, test_shoulder_closed, test_every_script_loads

### test_cloak_rider: failing lines
```
  [FAIL] CR1 halt: its upper half 0.00 rad from the plumb line
  [FAIL] CR1 trot: its upper half 0.00 rad from the plumb line
  [FAIL] CR2 trot: the hem swings -inf m, at most 0.000 m in a tick
  [FAIL] CR3 gallop: the hem 0.00 m out, 0.00 at the trot; its upper half 0.00 and 0.00 rad
```

### test_cloak_falls: failing lines
```
  [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 109 mm
  [FAIL] CF1 cloak, run, phase 2: 30 mm in a frame, 1 times back; ; it is 0.96 m long, pushed 0.77 m down, 0.12 out (0.15 rad), slant 0.32, links [0.2401124984026, 0.28011250495911, 0.28011250495911]
  [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 2 more than its first; the hem swings 109 mm
  [FAIL] CF1 mail+cloak, run, phase 2: 30 mm in a frame, 1 times back; ; it is 0.96 m long, pushed 0.77 m down, 0.12 out (0.15 rad), slant 0.32, links [0.2401124984026, 0.28011250495911, 0.28011250495911]
```
