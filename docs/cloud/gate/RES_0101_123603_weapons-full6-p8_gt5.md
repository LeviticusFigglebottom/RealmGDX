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
- test_tall_foe_in_hall, 6 of 7: both TF2 rows are green. The red one is TF1 without a view of its own, one place of 24: corner, 3.0 m, 2.1 tall, "his crest" at -1.06, so 6 % out at the side (-1.30 on bc1598be). test_big_foe_camera is green. The others go on the newer f53def45 (0101_124617).
