# Result 1225_143111_motion-tail1_gt5 (final, 14:46 UTC, by GT5; 4 of 4)
- taken by GT5, 2026-12-25 14:33 UTC
- branch: claude/prod-motion-tail @ baa8b2b3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ride_pose | PASS | 72 | 3.1 | 0 | 1 |
| test_horse_ride | PASS | 93 | 2.9 | 0 | 1 |
| test_creatures | **red** (exit 1) | 151 | 3.0 | 0 | 1 |
| test_every_script_loads | PASS | 224 | 3.0 | 0 | 0 |



### test_creatures: failing lines
```
  [FAIL] BAKED :: every creature is baked from its present data - 128 baked, stale ["mammoth", "mammoth_young"] (run tools/creatures/bake_creatures.gd)
```

## Notes
- test_creatures: 910 of 911. **BAKED: the baked mammoth and mammoth_young are not of their present data; they want tools/creatures/bake_creatures.gd.** The horse is among the 128 that are right. Either a change of the horse's tail reaches the mammoths' data or it came with batch 10; not looked into.
