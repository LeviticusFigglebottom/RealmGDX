# Result 1225_114848_perf-horse3_gt5 (final, 14:08 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-25 13:20 UTC
- branch: claude/prod-perf-mounts @ e932d0e0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_horse_asks | PASS | 69 | 3.0 | 0 | 0 |
| test_horse_ride | PASS | 71 | 3.0 | 0 | 1 |
| test_horse_gaits | PASS | 70 | 3.0 | 0 | 0 |
| test_every_script_loads | PASS | 230 | 3.1 | 0 | 0 |
| test_valley_mounts | **red** (exit 1) | 454 | 4.4 | 0 | 2 |
| test_whistle_town | PASS | 987 | 4.3 | 0 | 1 |



### test_valley_mounts: failing lines
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 305.6 us, idle 12.2 us, live average 270.0 us
```

## Notes
- test_valley_mounts: only PERF, a time (306 us ridden, two games beside); on this box, alone, it read 231 to 350 this morning on three other commits. All else in it is green. 1225_122508_perf-hbench, old against new, runs here later with nothing beside it.
