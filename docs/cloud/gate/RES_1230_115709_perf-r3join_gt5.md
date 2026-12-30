# Result 1230_115709_perf-r3join_gt5 (final, 12:03 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 11:58 UTC
- branch: claude/prod-perf-r3-join @ 4d2c38e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ai_round_three | **red** (exit 1) | 296 | 4.2 | 0 | 2 |



### test_ai_round_three: failing lines
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.07, "p50": 4.961, "p95": 7.323, "p99": 8.249, "max": 26.462 } with_build={ "n": 34, "mean": 17.777, "p50": 17.527, "p95": 30.302, "p99": 46.067, "max": 46.067 } residents={ "n": 21150, "mean": 2.327, "p50": 2.239, "p95": 3.648, "p99": 4.172, "max": 17.685 } traffic={ "n": 21150, "mean": 1.55, "p50": 1.494, "p95": 2.711, "p99": 3.377, "max": 25.336 } wildlife={ "n": 21150, "mean": 0.926, "p50": 0.946, "p95": 1.215, "p99": 1.454, "max": 27.399 }
```

## Notes
- GT4 has this measurement (both requests as one, alternating, each run alone). The run here had begun already and stays as a second voice: it ran BESIDE the run of the other commit, so its times are not to be compared; only its verdict counts.
