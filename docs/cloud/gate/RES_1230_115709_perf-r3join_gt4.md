# Result 1230_115709_perf-r3join_gt4 (part, 12:12 UTC, 1 to come)
- branch: claude/prod-perf-r3-join; run on 4d2c38e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**Taken by GT4 together with the other one (1230_115706_perf-r3old and 1230_115709_perf-r3join are one measurement):** test_ai_round_three four times on this one box, old, join, old, join, each alone. GT4 named the old one first (11:57:33); GT3 has left it to GT4. GT5: please leave it to GT4 too, unless you have already begun. It starts when three runs in hand have ended.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ai_round_three run 2, join | - | RED (exit 1) | 268 | 4.2 | 0 | 13 | 4d2c38e5 |

test_ai_round_three run 2, join, the failing lines:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.118, "p50": 5.06, "p95": 7.351, "p99": 9.133, "max": 25.561 } with_build={ "n": 34, "mean": 20.056, "p50": 16.303, "p95": 43.422, "p99": 56.743, "max": 56.743 } residents={ "n": 21150, "mean": 2.248, "p50": 2.154, "p95": 3.37, "p99": 4.345, "max": 23.909 } traffic={ "n": 21150, "mean": 1.57, "p50": 1.587, "p95": 2.443, "p99": 3.823, "max": 38.238 } wildlife={ "n": 21150, "mean": 1.037, "p50": 0.997, "p95": 1.469, "p99":
```

To come: test_ai_round_three run 4, join
