# Result 1231_195457_motion-cloak3-p4_gt5 (FINAL, 20:04 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-31 19:58 UTC
- branch: claude/prod-motion-cloak-p4 @ ff285d00; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_cloak_falls | **red** (exit 1) | 86 | 3.4 | 0 | 0 |
| test_cloak_statures | PASS | 131 | 3.5 | 0 | 0 |
| test_cloak_rider | **red** (exit 1) | 120 | 3.3 | 0 | 0 |



### test_cloak_falls: failing lines
```
  [FAIL] CF7 cloak, walk: it slants 17 degrees, its last link 1 more than its first; the hem swings 105 mm
  [FAIL] CF7 mail+cloak, walk: it slants 17 degrees, its last link 1 more than its first; the hem swings 105 mm
```

### test_cloak_rider: failing lines
```
  [FAIL] CR0 the cloak was laid in 0 and 0 ticks
  [FAIL] CR1 halt: its upper half 0.00 rad from the plumb line
  [FAIL] CR1 trot: its upper half 0.00 rad from the plumb line
  [FAIL] CR2 trot: the hem swings -inf m, at most 0.000 m in a tick
  [FAIL] CR3 gallop: the hem 0.00 m out, 0.00 at the trot; its upper half 0.00 and 0.00 rad
```

## Notes
- test_cloak_falls: 74 of 76, CF1 (the run) is mended, CF7 (the walk: slant 17 degrees, last link 1 more than the first, hem 105 mm) is left in both dresses. **test_cloak_rider still measures nothing on ff285d00: CR0, the cloak was laid in 0 and 0 ticks.** Its other rows, the green ones too, say nothing.
