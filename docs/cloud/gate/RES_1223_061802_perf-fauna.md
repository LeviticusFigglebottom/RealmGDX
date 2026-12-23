# Result 1223_061802_perf-fauna (partial, 06:26 UTC, by GT5; 4 of 10)
- branch: claude/prod-perf-fauna @ 3f7de64d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_biome_fauna | PASS | 106 | 2.3 | 0 | 0 |
| test_herds_unseen | **red** (exit 1) | 43 | 1.4 | 0 | 0 |
| test_wild_keep_out | PASS | 42 | 1.4 | 0 | 0 |
| test_valley_life | PASS | 150 | 2.5 | 0 | 1 |

Still to come: test_ai_round_three, test_region_readers, test_walk_smooth, test_settlement_animals, test_wildlife_ecology_integrated, test_stealth_gather_integrated

test_herds_unseen:
```
  [FAIL] PART :: of those out of sight a part is moved on in a frame - 141 of 141 at most
HERDS UNSEEN: FAIL (7/8)
```
