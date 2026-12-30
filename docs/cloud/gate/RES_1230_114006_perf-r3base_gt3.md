# Result 1230_114006_perf-r3base_gt3 (part, 1 to come, 11:49 UTC, by GT3)
- branch: claude/cloud-z-r29 @ 4d2c38e5b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ai_round_three.alone.** Whoever takes one of these: name it in your RES file, and it leaves this list.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_ai_round_three

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ai_round_three | **red** | 256 | 4.2 | 2 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21115, "mean": 3.798, "p50": 3.817, "p95": 5.07, "p99": 5.879, "max": 31.894 } with_build={ "n": 35, "mean": 14.163, "p50": 13.685, "p95": 17.663, "p99": 27.341, "max": 27.341 } residents={ "n": 21150, "mean": 1.734, "p50": 1.674, "p95": 2.
```
