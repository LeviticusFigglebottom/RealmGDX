# Result 1229_184400_perf-swing_gt5 (final, 18:58 UTC, by GT5; 8 of 8)
- taken by GT5, 2026-12-29 18:44 UTC
- branch: claude/prod-perf-r29 @ 5e6f9a5f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_brawl_cost | PASS | 76 | 5.4 | 0 | 0 |
| test_swing_cost | PASS | 102 | 3.2 | 0 | 0 |
| test_swing_contact | PASS | 60 | 3.2 | 0 | 0 |
| test_wind_mercy_lock | PASS | 56 | 3.2 | 0 | 0 |
| test_weapon_fit | PASS | 62 | 3.1 | 0 | 0 |
| test_house_back | PASS | 54 | 3.1 | 0 | 0 |
| test_rig | **red** (exit 1) | 55 | 3.2 | 0 | 0 |
| test_rig_again | **red** (exit 1) | 66 | 3.2 | 0 | 0 |



### test_rig: failing lines
```
FAIL stairs
  FAILED stairs: walked up six 4-voxel stairs (y 0.509, want 1.500)
```

### test_rig_again: failing lines
```
FAIL stairs
  FAILED stairs: walked up six 4-voxel stairs (y 0.509, want 1.500)
```

## Notes
- test_rig, the stairs row (y 0.509, want 1.500): not this branch's. The same row with the same number stands on 86ae5988 and on fed5ee5c (GT3, RES_1229_154444_motion-r29c_gt3): HeroWay leads him off an open flight of steps. Motion has mended it in d487f9c61, which this branch does not have yet. GT5's cross-checks were taken back for that reason.
- test_rig, the stairs row (y 0.509, want 1.500): not this branch's. The same row with the same number stands on 86ae5988 and on fed5ee5c (GT3, RES_1229_154444_motion-r29c_gt3): HeroWay leads him off an open flight of steps. Motion says it is mended in d487f9c61, which this branch does not have. GT5's cross-checks were taken back for that reason.
