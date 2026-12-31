# Result 1231_194319_motion-cloak-p4_gt5 (FINAL, 20:01 UTC, by GT5; 7 of 6)
- taken by GT5, 2026-12-31 19:46 UTC
- branch: claude/prod-motion-cloak-p4 @ ccfe31c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_rider | **red** (exit 1) | 56 | 3.3 | 0 | 0 |
| test_cloak_falls | **red** (exit 1) | 82 | 3.4 | 0 | 0 |
| test_cloak_statures | PASS | 118 | 3.5 | 0 | 0 |
| test_every_script_loads | PASS | 183 | 3.3 | 0 | 0 |
| test_cloak_falls_on_batch11 | PASS | 64 | 3.4 | 0 | 0 |
| test_cloak_rider_with_a_skeleton_id | **red** (exit 1) | 56 | 3.3 | 0 | 0 |
| test_shoulder_closed | PASS | 560 | 3.5 | 0 | 0 |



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

### test_cloak_rider_with_a_skeleton_id: 18 lines
```
       halt: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 0.0 }
       trot: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 6.4 }
       canter: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 8.2 }
       gallop: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 10.8 }
       halt as it was: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 0.0 }
       trot as it was: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 6.4 }
       canter as it was: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 8.2 }
       gallop as it was: { &"laid": false, &"top": 0.0, &"hem": 0.0, &"swing": -inf, &"jump": 0.0, &"into": 0.0, &"v": 10.8 }
  [FAIL] CR1 halt: its upper half 0.00 rad from the plumb line
  [FAIL] CR1 trot: its upper half 0.00 rad from the plumb line
  [FAIL] CR2 trot: the hem swings -inf m, at most 0.000 m in a tick
  [FAIL] CR3 gallop: the hem 0.00 m out, 0.00 at the trot; its upper half 0.00 and 0.00 rad
  [PASS] CR4 halt: the hem 0.000 m into her croup at most
  [PASS] CR4 trot: the hem 0.000 m into her croup at most
  [PASS] CR4 canter: the hem 0.000 m into her croup at most
  [PASS] CR4 gallop: the hem 0.000 m into her croup at most
  [PASS] PLANT as it was it neither streams nor lies on her
CLOAK_RIDER_SUMMARY: passed=5 failed=4
```

### test_cloak_rider_with_a_skeleton_id: failing lines
```
  [FAIL] CR1 halt: its upper half 0.00 rad from the plumb line
  [FAIL] CR1 trot: its upper half 0.00 rad from the plumb line
  [FAIL] CR2 trot: the hem swings -inf m, at most 0.000 m in a tick
  [FAIL] CR3 gallop: the hem 0.00 m out, 0.00 at the trot; its upper half 0.00 and 0.00 rad
```

## Notes
- **test_cloak_rider, 4 red: the test measured nothing here (every figure 0 or -inf), so it is no verdict on the cloak.** Without a renderer the rig has no skeleton id, and _cloak_hangs goes back at once (voxel_rig.gd 1263: not _skeleton.is_valid()). test_cloak_falls gives it one in its line 119: a.rig._skeleton = root.get_world_3d().space. The same line is wanted here after the rider is dressed. Its green rows CR4 and PLANT are empty for the same reason. It runs again in a copy with that line.
- The lane has mended the test itself (59d6c7b7); test_cloak_rider runs on ff285d00 in RES_1231_195457_motion-cloak3-p4_gt5, which answers 1231_195315_motion-cloak2-p4 too.
- test_cloak_falls: green on batch 11 (968a66c2), four rows red here, so they come from this branch (CF1 run, CF7 walk). It runs again on ff285d00, which is meant to mend them.
- **Correction: my one-line cure was half of it.** With only the skeleton id the test still measures nothing (row test_cloak_rider_with_a_skeleton_id, all figures 0). The figure must be asked for too (_use_full), as the lane's own mend 59d6c7b7 does. That version runs on ff285d00 in RES_1231_195457_motion-cloak3-p4_gt5.
