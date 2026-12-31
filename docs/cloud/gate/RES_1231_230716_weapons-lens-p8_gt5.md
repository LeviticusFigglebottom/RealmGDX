# Result 1231_230716_weapons-lens-p8_gt5 (FINAL, 23:35 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-31 23:23 UTC
- branch: claude/prod-weapons-p8 @ 31025fda; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_tight_camera | **red** (exit 5) | 121 | 3.4 | 0 | 0 |
| test_wall_camera | PASS | 73 | 3.4 | 0 | 0 |
| test_near_things | PASS | 150 | 3.8 | 0 | 0 |



### test_tight_camera: failing lines
```
  [FAIL] TC1 :: 0.9 m shaft, indoors, his face: nearest drawn head 0.27 m (yaw 0 pitch -0.9 arm 0.41 his own view 0.15), not drawn in 24 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, open, his back: nearest drawn head 0.23 m (yaw 225 pitch -0.3 arm 0.28 his own view 0.15), not drawn in 11 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, open, his face: nearest drawn head 0.33 m (yaw 0 pitch -0.3 arm 0.42 his own view 0.00), not drawn in 0 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his back: nearest drawn head 0.45 m (yaw 0 pitch -0.3 arm 0.56 his own view 0.00), not drawn in 0 of 24 looks
  [FAIL] TC1 :: 1.5 m shaft, indoors, his face: nearest drawn head 0.50 m (yaw 0 pitch 0.3 arm 0.58 his own view 0.00), not drawn in 0 of 24 looks
```

## Notes
- test_actor_fade_and_stick: not run: green on 31025fda, nothing that reaches it changed. test_hero_framing: not run: green on 31025fda, nothing that reaches it changed. 
- test_tight_camera on 31025fda: 32 of 37; all five red are TC1 (the lens nearer than allowed to a head that is drawn: 0.23 to 0.50 m), with an arm of 0.28 to 0.58 m, in the 0.9 m shaft indoors and the 1.5 m shaft indoors and open; in three of the five the head was drawn in all 24 looks. TC2 is green everywhere: he no longer comes and goes under a still camera.
