# Result 1230_115706_perf-r3old_gt5 (final, 12:02 UTC, by GT5; 1 of 1)
- taken by GT5, 2026-12-30 11:57 UTC
- branch: claude/prod-perf-r3-old @ 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ai_round_three | **red** (exit 1) | 290 | 4.3 | 0 | 2 |



### test_ai_round_three: failing lines
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21119, "mean": 5.484, "p50": 5.593, "p95": 7.707, "p99": 8.705, "max": 50.395 } with_build={ "n": 31, "mean": 19.981, "p50": 18.741, "p95": 29.353, "p99": 41.44, "max": 41.44 } residents={ "n": 21150, "mean": 2.379, "p50": 2.351, "p95": 3.583, "p99": 4.293, "max": 46.384 } traffic={ "n": 21150, "mean": 1.732, "p50": 1.721, "p95": 2.991, "p99": 3.432, "max": 35.987 } wildlife={ "n": 21150, "mean": 1.095, "p50": 1.134, "p95": 1.429, "p99": 1.763, "max": 36.873 }
```

## Notes
- test_ai_round_three: GT4 claimed them first.
- GT4 has this measurement (both requests as one, alternating, each run alone). The run here had begun already and stays as a second voice: it ran BESIDE the run of the other commit, so its times are not to be compared; only its verdict counts.
