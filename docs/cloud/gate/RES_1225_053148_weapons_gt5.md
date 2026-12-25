# Result 1225_053148_weapons_gt5 (final, 05:39 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 05:32 UTC
- branch: claude/prod-weapons-cloak @ f7fc82d8; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 306 | 2.5 | 0 | 0 |

### test_cloak_falls: failing lines
```
  [FAIL] CF6 hem 1.6, planted, only the ankle looked at: walks 0.0 (19839), trots 0.0 (54794), runs 0.0 (88954), back 0.0 (82362), left 0.0 (47463), right 0.0 (42425) cm (corners seen)
  [FAIL] CF5 hem 0.0 under the knee, walks: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; the hem 0 mm out, wanted 0; 0 corners of the boots seen under the cloth
  [FAIL] CF5 hem 0.0 under the knee, trots: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; the hem 0 mm out, wanted 0; 0 corners of the boots seen under the cloth
  [FAIL] CF5 hem 0.0 under the knee, back: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; the hem 0 mm out, wanted 0; 0 corners of the boots seen under the cloth
  [FAIL] CF5 hem 0.0 under the knee, left: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; the hem 0 mm out, wanted 0; 0 corners of the boots seen under the cloth
  [FAIL] CF5 hem 0.0 under the knee, right: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; the hem 0 mm out, wanted 0; 0 corners of the boots seen under the cloth
  [FAIL] CF6 hem 0.0, planted, only the ankle looked at: walks 0.0 (0), trots 0.0 (0), runs 0.0 (19904), back 0.0 (0), left 0.0 (0), right 0.0 (0) cm (corners seen)
```

## Notes
- test_cloak_falls, 33 of 40, and nowhere does a boot come through the cloth (0.0 cm in all seven rows). **CF5 is red five times for having seen nothing: with the hem at the knee (0.0) no corner of a boot is ever under the cloth when he walks, trots, steps back, left or right, only when he runs (19,904 corners), so these rows cannot be judged as they are written.** CF6 is the plant: looking only at the ankle finds no boot through the cloth either, at hem 0.0 and at 1.6, so there the plant does not bite.
