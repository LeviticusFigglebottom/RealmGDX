# Result 1223_061802_perf-fauna (partial, 06:31 UTC, by GT5; 7 of 10)
- branch: claude/prod-perf-fauna @ 3f7de64d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_biome_fauna | PASS | 106 | 2.3 | 0 | 0 |
| test_herds_unseen | **red** (exit 1) | 43 | 1.4 | 0 | 0 |
| test_wild_keep_out | PASS | 42 | 1.4 | 0 | 0 |
| test_valley_life | PASS | 150 | 2.5 | 0 | 1 |
| test_ai_round_three | **red** (exit 1) | 198 | 2.5 | 0 | 1 |
| test_region_readers | PASS | 65 | 2.3 | 0 | 0 |
| test_settlement_animals | PASS | 48 | 1.5 | 0 | 0 |

Still to come: test_walk_smooth, test_wildlife_ecology_integrated, test_stealth_gather_integrated

test_herds_unseen:
```
  [FAIL] PART :: of those out of sight a part is moved on in a frame - 141 of 141 at most
HERDS UNSEEN: FAIL (7/8)
```

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 2.648, "p50": 2.443, "p95": 4.334, "p99": 5.919, "max": 28.474 } with_build={ "n": 30, "mean": 12.114, "p50": 12.084, "p95": 15.503, "p99": 17.264, "max": 17.264 } residents={ "n": 21150, "mean": 1.005, "p50": 0.891, "p95": 1
```
