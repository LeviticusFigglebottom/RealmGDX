# Result 1231_232434_weapons-lens2-p8_gt4 (FINAL)
- branch: claude/prod-weapons-p8; run on 0ab33d31; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

test_tight_camera: superseded by 1231_233452_weapons-lens3-p8, run there on 0a094f28.
test_whole_or_gone: the four reds are WG2, the same as another runner has on this sha; the lane has a newer commit (weapons-lens3, GT6). test_tight_camera runs there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_near_things | - | PASS | 197 | 3.8 | 0 | - | 0ab33d31 |
| test_wall_camera | - | PASS | 97 | 3.4 | 0 | - | 0ab33d31 |
| test_whole_or_gone | - | RED (exit 4) | 200 | 3.4 | 0 | - | 0ab33d31 |

test_whole_or_gone, the failing lines:
```
  [FAIL] WG2 :: a host without one: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host without one: 53 ticks, the worst: 0.47 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
  [FAIL] WG2 :: a host with its own view: 12 ticks, the worst: 0.49 m, into the corner after 0.40 s, own view 0.00, faded 0.00, arm 0.50
  [FAIL] WG2 :: the Flagon's upper floor, a host with its own view: 54 ticks, the worst: 0.46 m, looks round in the passage's end after 1.52 s, own view 0.00, faded 0.00, arm 0.55
```
