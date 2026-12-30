# Result 1230_115709_perf-r3join_gt4 (final)
- branch: claude/prod-perf-r3-join; run on 4d2c38e5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 2 not green; SCRIPT ERROR 0

**FINAL. One measurement, both requests: old (86ae59887d), join (4d2c38e5bf), old, join, on one box, no other test beside. No difference that these four runs can show.** The steady tick's mean is 5.60 and 5.31 ms on the old, 5.12 and 5.75 ms on the join: 5.46 against 5.43. Two runs of the SAME commit lie further apart (0.29 and 0.63 ms) than the two commits do.

| ms | steady mean | p50 | p95 | p99 | with_build mean | p95 | residents mean | traffic mean | wildlife mean |
|---|---|---|---|---|---|---|---|---|---|
| run 1, old | 5.601 | 5.487 | 8.015 | 9.943 | 18.3 | 31.964 | 2.315 | 1.782 | 1.216 |
| run 2, join | 5.118 | 5.06 | 7.351 | 9.133 | 20.056 | 43.422 | 2.248 | 1.57 | 1.037 |
| run 3, old | 5.309 | 5.397 | 7.165 | 8.025 | 17.602 | 30.036 | 2.191 | 1.684 | 1.16 |
| run 4, join | 5.747 | 5.81 | 7.546 | 8.397 | 18.057 | 32.824 | 2.467 | 1.767 | 1.199 |

- R3-PERF-02 is red in all four, on the old commit as on the join: the steady p95 is 7.2 to 8.0 ms here, the budget 4. So this box says nothing about the budget itself, only about old against join. All else in the suite is green.
- The join has 23 residents for 19 and builds 37 rigs for 33 (the guests of the Flagon's first evening), and the residents' part does not cost clearly more: 2.32 and 2.19 against 2.25 and 2.47 ms.
- Two runs a side can miss a difference under about half a millisecond. Beside them ran only GT4's look at the queue and, early in run 1, two small pushes.

All R3-PERF lines, whole:
```
run 1, old
[PASS] [R3-PERF-01] Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one -- max_builds_per_tick=1 ticks_with_a_build=30 rigs_built=33 residents=19 worker=622 ms
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 5.601, "p50": 5.487, "p95": 8.015, "p99": 9.943, "max": 30.233 } with_build={ "n": 30, "mean": 18.3, "p50": 16.671, "p95": 31.964, "p99": 43.198, "max": 43.198 } residents={ "n": 21150, "mean": 2.315, "p50": 2.182, "p95": 3.556, "p99": 4.401, "max": 26.421 } traffic={ "n": 21150, "mean": 1.782, "p50": 1.781, "p95": 2.853, "p99": 4.043, "max": 27.812 } wildlife={ "n": 21150, "mean": 1.216, "p50": 1.176, "p95": 1.651, "p99": 2.139, "max": 27.911 }
[PASS] [R3-PERF-03] Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint -- routes=156 identical=156 boxes=74 corners=268 cold={ "n": 156, "mean": 3.801, "p50": 1.837, "p95": 15.777, "p99": 23.898, "max": 23.985 } warm={ "n": 156, "mean": 2.645, "p50": 1.149, "p95": 9.406, "p99": 22.868, "max": 22.956 }

run 2, join
[PASS] [R3-PERF-01] Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one -- max_builds_per_tick=1 ticks_with_a_build=34 rigs_built=37 residents=23 worker=954 ms
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.118, "p50": 5.06, "p95": 7.351, "p99": 9.133, "max": 25.561 } with_build={ "n": 34, "mean": 20.056, "p50": 16.303, "p95": 43.422, "p99": 56.743, "max": 56.743 } residents={ "n": 21150, "mean": 2.248, "p50": 2.154, "p95": 3.37, "p99": 4.345, "max": 23.909 } traffic={ "n": 21150, "mean": 1.57, "p50": 1.587, "p95": 2.443, "p99": 3.823, "max": 38.238 } wildlife={ "n": 21150, "mean": 1.037, "p50": 0.997, "p95": 1.469, "p99": 1.853, "max": 40.964 }
[PASS] [R3-PERF-03] Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint -- routes=156 identical=156 boxes=74 corners=268 cold={ "n": 156, "mean": 4.425, "p50": 2.009, "p95": 18.021, "p99": 22.704, "max": 36.425 } warm={ "n": 156, "mean": 2.898, "p50": 1.237, "p95": 11.642, "p99": 21.61, "max": 21.723 }

run 3, old
[PASS] [R3-PERF-01] Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one -- max_builds_per_tick=1 ticks_with_a_build=30 rigs_built=33 residents=19 worker=543 ms
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21120, "mean": 5.309, "p50": 5.397, "p95": 7.165, "p99": 8.025, "max": 32.06 } with_build={ "n": 30, "mean": 17.602, "p50": 16.126, "p95": 30.036, "p99": 41.626, "max": 41.626 } residents={ "n": 21150, "mean": 2.191, "p50": 2.128, "p95": 3.143, "p99": 3.694, "max": 27.704 } traffic={ "n": 21150, "mean": 1.684, "p50": 1.729, "p95": 2.656, "p99": 3.813, "max": 26.115 } wildlife={ "n": 21150, "mean": 1.16, "p50": 1.169, "p95": 1.425, "p99": 1.631, "max": 26.871 }
[PASS] [R3-PERF-03] Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint -- routes=156 identical=156 boxes=74 corners=268 cold={ "n": 156, "mean": 4.11, "p50": 2.043, "p95": 16.555, "p99": 24.173, "max": 24.231 } warm={ "n": 156, "mean": 2.719, "p50": 1.254, "p95": 9.501, "p99": 22.933, "max": 23.079 }

run 4, join
[PASS] [R3-PERF-01] Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one -- max_builds_per_tick=1 ticks_with_a_build=34 rigs_built=37 residents=23 worker=678 ms
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.747, "p50": 5.81, "p95": 7.546, "p99": 8.397, "max": 12.67 } with_build={ "n": 34, "mean": 18.057, "p50": 16.809, "p95": 32.824, "p99": 40.816, "max": 40.816 } residents={ "n": 21150, "mean": 2.467, "p50": 2.4, "p95": 3.472, "p99": 4.005, "max": 16.55 } traffic={ "n": 21150, "mean": 1.767, "p50": 1.83, "p95": 2.655, "p99": 3.645, "max": 28.672 } wildlife={ "n": 21150, "mean": 1.199, "p50": 1.193, "p95": 1.433, "p99": 1.644, "max": 26.069 }
[PASS] [R3-PERF-03] Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint -- routes=156 identical=156 boxes=74 corners=268 cold={ "n": 156, "mean": 3.949, "p50": 1.808, "p95": 17.295, "p99": 22.412, "max": 22.777 } warm={ "n": 156, "mean": 2.754, "p50": 1.232, "p95": 11.712, "p99": 21.422, "max": 22.146 }

```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_ai_round_three run 2, join | - | RED (exit 1) | 268 | 4.2 | 0 | 13 | 4d2c38e5 |
| test_ai_round_three run 4, join | - | RED (exit 1) | 283 | 4.3 | 0 | 13 | 4d2c38e5 |

test_ai_round_three run 2, join, the failing lines:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.118, "p50": 5.06, "p95": 7.351, "p99": 9.133, "max": 25.561 } with_build={ "n": 34, "mean": 20.056, "p50": 16.303, "p95": 43.422, "p99": 56.743, "max": 56.743 } residents={ "n": 21150, "mean": 2.248, "p50": 2.154, "p95": 3.37, "p99": 4.345, "max": 23.909 } traffic={ "n": 21150, "mean": 1.57, "p50": 1.587, "p95": 2.443, "p99": 3.823, "max": 38.238 } wildlife={ "n": 21150, "mean": 1.037, "p50": 0.997, "p95": 1.469, "p99":
```

test_ai_round_three run 4, join, the failing lines:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 5.747, "p50": 5.81, "p95": 7.546, "p99": 8.397, "max": 12.67 } with_build={ "n": 34, "mean": 18.057, "p50": 16.809, "p95": 32.824, "p99": 40.816, "max": 40.816 } residents={ "n": 21150, "mean": 2.467, "p50": 2.4, "p95": 3.472, "p99": 4.005, "max": 16.55 } traffic={ "n": 21150, "mean": 1.767, "p50": 1.83, "p95": 2.655, "p99": 3.645, "max": 28.672 } wildlife={ "n": 21150, "mean": 1.199, "p50": 1.193, "p95": 1.433, "p99": 1.
```
