# Result 1223_063746_perf-ai3base (final, 07:03 UTC, by GT5; 1 of 1)
- branch: claude/cloud-n-living @ 2d92b4e3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, alone on the box; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_ai_round_three | **red** (exit 1) | 194 | 2.6 | 0 | 1 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 3.974, "p50": 3.945, "p95": 5.796, "p99": 7.006, "max": 33.918 } with_build={ "n": 30, "mean": 15.321, "p50": 15.65, "p95": 20.8, "p99": 21.925, "max": 21.925 } residents={ "n": 21150, "mean": 1.424, "p50": 1.341, "p95": 2.42
```

## Notes
- **The pair, alone on the box (nothing beside), in the order base, new, new, base, 06:49 to 07:01 UTC.** Tick without a rig build, ms (n 21120 a run):

| run | commit | mean | p50 | p95 | p99 | wildlife mean | wildlife p50 | wildlife p95 | with a build p95 |
|---|---|---|---|---|---|---|---|---|---|
| 1 | base 2d92b4e3 | 3.97 | 3.95 | 5.80 | 7.01 | 1.11 | 1.09 | 1.55 | 20.8 |
| 2 | new 6b9b2aab | 3.27 | 2.72 | 7.01 | 8.60 | 0.72 | 0.60 | 1.42 | 21.1 |
| 3 | new 6b9b2aab | 2.92 | 2.73 | 4.68 | 5.55 | 0.66 | 0.60 | 1.01 | 15.7 |
| 4 | base 2d92b4e3 | 3.28 | 3.06 | 5.30 | 6.52 | 0.93 | 0.91 | 1.49 | 18.0 |

- Red on both, by R3-PERF-02 only (p95 <= 4 ms, p99 <= 8 ms, 16 ms with a build): **the base has it too.** The new commit is lower in both its runs on wildlife (p50 0.60 against 0.91 and 1.09) and on the median of the whole tick (2.7 against 3.1 and 3.9).
- The box itself is uneven: residents and traffic, untouched between the two, also swing by up to a third from run to run, and the p95 of run 2 is the worst of all four. So trust the medians, not the p95. A cloud box gives no verdict on the Windows budget.
