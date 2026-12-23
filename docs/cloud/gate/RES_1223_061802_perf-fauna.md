# Result 1223_061802_perf-fauna (final, 07:19 UTC, by GT5; 10 of 10)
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
| test_wildlife_ecology_integrated | PASS | 2 | 0.3 | 0 | 1 |
| test_walk_smooth | PASS | 910 | 4.3 | 0 | 0 |
| test_stealth_gather_integrated | PASS | 2 | 0.2 | 0 | 0 |

test_herds_unseen:
```
  [FAIL] PART :: of those out of sight a part is moved on in a frame - 141 of 141 at most
HERDS UNSEEN: FAIL (7/8)
```

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 2.648, "p50": 2.443, "p95": 4.334, "p99": 5.919, "max": 28.474 } with_build={ "n": 30, "mean": 12.114, "p50": 12.084, "p95": 15.503, "p99": 17.264, "max": 17.264 } residents={ "n": 21150, "mean": 1.005, "p50": 0.891, "p95": 1
```

## Notes
- **test_herds_unseen PART: the test's first frame, not the herds.** GT5 ran a copy that prints frame 0 and leaves it out of the maximum: 141 of 141 are moved on in frame 0 (every `away` is still INF), then at most 18 of 141 in any later frame; 8/8 green. The branch has the same mend since (6b9b2aab); its run stands in RES_1223_063246_perf-herds2.
- test_ai_round_three R3-PERF-02 is a time budget: steady p95 4.33 ms (4 allowed), p99 5.9, mean 2.65; with a rig build p95 15.5 (16 allowed). Two other jobs beside. It fails so on the bases too (4.3 to 5.8 ms, GT and GT4): a number, not a verdict.
