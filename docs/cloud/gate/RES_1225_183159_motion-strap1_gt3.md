# Result 1225_183159_motion-strap1_gt3 (final, 18:35 UTC, by GT3)
- branch: claude/prod-motion-mount @ 9d35530ec; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_horse_ride | PASS | 41 | 2.9 | 1 |
| test_ride_pose | **red** | 41 | 3.1 | 0 |
| test_saddle_fight | PASS | 66 | 3.1 | 1 |

test_ride_pose:
```
  [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
  [FAIL] STRAP :: halt: as long as with nobody in the iron — 0.463 m, 0.773 with nobody
  [FAIL] STRAP :: walk: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: trot: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: canter: it stays that long — 0.311 m longer or shorter at worst
  [FAIL] STRAP :: gallop: it stays that long — 0.311 m longer or shorter at worst
```
