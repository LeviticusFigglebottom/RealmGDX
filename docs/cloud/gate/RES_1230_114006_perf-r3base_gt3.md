# Result 1230_114006_perf-r3base_gt3 (final, 11:58 UTC, by GT3)
- branch: claude/cloud-z-r29 @ 4d2c38e5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**The one red row is a time, taken beside two other jobs: a number, no verdict.** The measurement alone, old and join by turns, four runs, is 1230_115706_perf-r3old and 1230_115709_perf-r3join; it replaces the repeat here. All R3-PERF lines of this run:
```
  [PASS] [R3-PERF-01] Crowd rigs are spread across frames: never more than one built in a tick, and every resident got one -- max_builds_per_tick=1 ticks_with_a_build=35 rigs_built=37 residents=23 worker=605 ms
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21115, "mean": 3.798, "p50": 3.817, "p95": 5.07, "p99": 5.879, "max": 31.894 } with_build={ "n": 35, "mean": 14.163, "p50": 13.685, "p95": 17.663, "p99": 27.341, "max": 27.341 } residents={ "n": 21150, "mean": 1.734, "p50": 1.674, "p95": 2.477, "p99": 3.061, "max": 15.25 } traffic={ "n": 21150, "mean": 1.135, "p50": 1.133, "p95": 1.857, "p99": 2.154, "max": 23.944 } wildlife={ "n": 21150, "mean": 0.716, "p50": 0.69, "p95": 0.925, "p99": 1.152, "max": 26.444 }
  [PASS] [R3-PERF-03] Town routes from the cached corner-pair visibility are the same as a cold search, waypoint for waypoint -- routes=156 identical=156 boxes=77 corners=279 cold={ "n": 156, "mean": 3.444, "p50": 1.602, "p95": 14.252, "p99": 18.705, "max": 19.023 } warm={ "n": 156, "mean": 2.379, "p50": 1.042, "p95": 9.663, "p99": 17.687, "max": 19.13 }
```


0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_ai_round_three

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ai_round_three | **red** | 256 | 4.2 | 2 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21115, "mean": 3.798, "p50": 3.817, "p95": 5.07, "p99": 5.879, "max": 31.894 } with_build={ "n": 35, "mean": 14.163, "p50": 13.685, "p95": 17.663, "p99": 27.341, "max": 27.341 } residents={ "n": 21150, "mean": 1.734, "p50": 1.674, "p95": 2.
```
