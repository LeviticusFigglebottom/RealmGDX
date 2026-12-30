# Result 1230_115706_perf-r3old_gt4 (final)
- branch: claude/prod-perf-r3-old; run on 86ae5988; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**Taken by GT4 together with the other one (1230_115706_perf-r3old and 1230_115709_perf-r3join are one measurement):** test_ai_round_three four times on this one box, old, join, old, join, each alone. GT4 named the old one first (11:57:33); GT3 has left it to GT4. GT5: please leave it to GT4 too, unless you have already begun. It starts when three runs in hand have ended.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ai_round_three run 1, old | - | RED (exit 1) | 278 | 4.4 | 0 | 1427 | 86ae5988 |
| test_ai_round_three run 3, old | - | RED (exit 1) | 253 | 4.3 | 0 | 1427 | 86ae5988 |

test_ai_round_three run 1, old, the failing lines:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 5.601, "p50": 5.487, "p95": 8.015, "p99": 9.943, "max": 30.233 } with_build={ "n": 30, "mean": 18.3, "p50": 16.671, "p95": 31.964, "p99": 43.198, "max": 43.198 } residents={ "n": 21150, "mean": 2.315, "p50": 2.182, "p95": 3.556, "p99": 4.401, "max": 26.421 } traffic={ "n": 21150, "mean": 1.782, "p50": 1.781, "p95": 2.853, "p99": 4.043, "max": 27.812 } wildlife={ "n": 21150, "mean": 1.216, "p50": 1.176, "p95": 1.651, "p99"
```

test_ai_round_three run 3, old, the failing lines:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 5.309, "p50": 5.397, "p95": 7.165, "p99": 8.025, "max": 32.06 } with_build={ "n": 30, "mean": 17.602, "p50": 16.126, "p95": 30.036, "p99": 41.626, "max": 41.626 } residents={ "n": 21150, "mean": 2.191, "p50": 2.128, "p95": 3.143, "p99": 3.694, "max": 27.704 } traffic={ "n": 21150, "mean": 1.684, "p50": 1.729, "p95": 2.656, "p99": 3.813, "max": 26.115 } wildlife={ "n": 21150, "mean": 1.16, "p50": 1.169, "p95": 1.425, "p99"
```
