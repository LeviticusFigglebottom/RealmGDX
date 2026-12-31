# Result 1231_191425_motion-roll2-p4_gt5 (final, 19:22 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-31 19:15 UTC
- branch: claude/prod-motion-roll-p4 @ 622eedda; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_dodge_feet | **red** (exit 2) | 116 | 3.3 | 0 | 0 |

### test_dodge_feet: failing lines
```
  [FAIL] DF7 :: eyes on one foe, light, ahead: quick, 1.54 m, lowest sole -0.018, slides 0.026, ends 0.22
  [FAIL] DF7 :: eyes on one foe, light, ahead_left: quick, 1.54 m, lowest sole -0.018, slides 0.025, ends 0.22
DODGE FEET: FAIL (69 of 71)
```

## Notes
- test_dodge_feet: 69 of 71 (68 on 12b71c79): DF6, the roll to the left, is mended. The two DF7 rows left (eyes on one foe, light, ahead and ahead_left) are the same as before to the millimetre, lowest sole and slide; the lane may weigh the bound.
