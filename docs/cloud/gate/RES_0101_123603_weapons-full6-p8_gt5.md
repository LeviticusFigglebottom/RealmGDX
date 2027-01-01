# Result 0101_123603_weapons-full6-p8_gt5 (FINAL, 12:55 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 12:38 UTC
- branch: claude/prod-weapons-lens-0735 @ b456e151; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_tall_foe_in_hall | **red** (exit 1) | 66 | 3.5 | 0 | 0 |
| test_big_foe_camera | PASS | 95 | 3.5 | 0 | 0 |



### test_tall_foe_in_hall: failing lines
```
  [FAIL] TF1 :: a host without one: 1 of 24 not whole: corner, 3.0 m, 2.1 tall: { "his crest": (-1.06, 0.52) } (arm 1.9, lens 2.8 up, pitch -0.66, fov 61, tight true)
```

## Notes
- f53def45 (0101_124617) is newer
