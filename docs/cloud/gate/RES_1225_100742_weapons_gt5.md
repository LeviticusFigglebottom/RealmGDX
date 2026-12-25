# Result 1225_100742_weapons_gt5 (final, 10:17 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-25 10:09 UTC
- branch: claude/prod-weapons-cloak @ d2869c40; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 263 | 2.6 | 0 | 0 |



### test_cloak_falls: failing lines
```
  [FAIL] CF8 shield on his back, walks: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 shield on his back, runs: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 shield on his back, back: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 shield on his back, left: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
  [FAIL] CF8 shield on his back, right: a boot 0.0 cm through the cloth at (0.0, 0.0, 0.0), frame 0, in 0 of 90 looks; 0 corners met cloth; the hem goes 40 mm in a frame at most
```

## Notes
- test_at_ease: GT10 claimed them first.
- **test_cloak_falls, 45 of 50: CF5 and CF6, red on f7fc82d8, are green now. Red are five rows of CF8, new: with a shield on his back (back, left, right, runs, walks) not one corner of a boot ever meets the cloth (0 of 90 looks), so the rows have nothing to judge and count as red; no boot is through the cloth.** The hem's quickest step, 40 mm in a frame, is the same in all five.
