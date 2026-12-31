# Result 1231_175130_weapons-p8_gt5 (FINAL, 18:13 UTC, by GT5; 7 of 6)
- taken by GT5, 2026-12-31 17:51 UTC
- branch: claude/prod-weapons-p8 @ 0d01e58d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_whole_or_gone | **red** (exit 4) | 108 | 3.4 | 0 | 0 |
| test_wall_camera | PASS | 75 | 3.4 | 0 | 0 |
| test_tight_camera | **red** (exit 2) | 123 | 3.4 | 0 | 0 |
| test_hero_framing | PASS | 1 | 0.0 | 0 | 0 |
| test_camera_lock_mouse | PASS | 59 | 3.2 | 0 | 0 |
| test_every_script_loads | PASS | 183 | 3.1 | 0 | 0 |
| test_tight_camera_with_the_old_test_file | PASS | 120 | 3.4 | 0 | 0 |



### test_whole_or_gone: failing lines
```
  [FAIL] WG4 :: a host without one: 4 ticks, the worst: 1.73 m, down and back after 2.33 s, own view 0.00, faded 0.00, arm 1.59
  [FAIL] WG5 :: a host without one: in the corner the view is his own 1.00, his hands false
  [FAIL] WG4 :: a host with its own view: 3 ticks, the worst: 1.76 m, down and back after 2.33 s, own view 0.00, faded 0.00, arm 1.59
  [FAIL] WG5 :: a host with its own view: in the corner the view is his own 1.00, his hands false
```

### test_tight_camera: failing lines
```
  [FAIL] TC2 :: 0.9 m shaft, indoors, quarter: he came or went 8 times under a still camera
  [FAIL] TC2 :: 1.5 m shaft, open, quarter: he came or went 1 times under a still camera
```

## Notes
- test_whole_or_gone, 4 of 11 red: WG4 in both hosts (leaps of 1.76 and 1.73 m, 0.45 allowed) and WG5 in both hosts (the view is his own, his hands are not shown). WG1, WG2, WG3 and the planted WG6 are green. The suite is new on this commit: there is no base row for it.
- **test_tight_camera, 2 of 37 red (TC2: 0.9 m shaft indoors, he came or went 8 times; 1.5 m shaft in the open, once): the commit's own stricter line shows it.** With the test file of the commit before (last row) the same game code is green, 37 of 37. The new line also counts him as gone at fade 0.97, so what it counts now is the fade going to and fro under a still camera.
