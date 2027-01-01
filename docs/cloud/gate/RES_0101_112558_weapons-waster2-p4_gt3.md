# Result 0101_112558_weapons-waster2-p4_gt3 (FINAL, 16:43 UTC, by GT3)
- branch: claude/prod-weapons-waster-p4 @ 25158f459; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_viewmodel_coverage, test_post_feet and test_prop_solids green on 31ef71c007; the others play on 25158f4593, the lane's newest.**

over_the_way, one_mark, overhaul_p4_valley_world, valley_life, worn_tools GREEN on 25158f4593.

test_yard_lessons_near GREEN (peak 4.7 GB; it had needed 9.1 before).

**test_ai_round_three RED in R3-PERF-02 alone, also with the machine for itself: p95 5.41 ms (4.64 beside two others), 4 is asked. A number, not a verdict:** the cloud's machines have never held this budget, earlier pages have it red alone on the bare base too (4.3 to 5.8 ms). It wants the number of the owner's machine.

**FINAL.**

9 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_ai_round_three, test_ai_round_three.once_more, test_valley_life

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ai_round_three | **red** | 235 | 4.7 | 2 |
| test_ai_round_three.once_more | **red** | 222 | 4.9 | 0 |
| test_one_mark | PASS | 62 | 5.2 | 1 |
| test_over_the_way | PASS | 119 | 3.6 | 1 |
| test_overhaul_p4_valley_world | PASS | 169 | 6.8 | 1 |
| test_post_feet | PASS | 159 | 3.5 | 2 |
| test_prop_solids | PASS | 56 | 3.5 | 2 |
| test_valley_life | PASS | 221 | 4.6 | 1 |
| test_viewmodel_coverage | PASS | 56 | 3.6 | 2 |
| test_worn_tools | PASS | 55 | 3.6 | 1 |
| test_yard_lessons_near | PASS | 273 | 4.7 | 0 |

test_ai_round_three:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 3.459, "p50": 3.416, "p95": 4.638, "p99": 5.538, "max": 23.815 } with_build={ "n": 34, "mean": 12.048, "p50": 11.688, "p95": 16.59, "p99": 23.15, "max": 23.15 } residents={ "n": 21150, "mean": 1.648, "p50": 1.578, "p95": 2.43
```

test_ai_round_three.once_more:
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 3.709, "p50": 3.601, "p95": 5.41, "p99": 6.521, "max": 26.5 } with_build={ "n": 34, "mean": 13.125, "p50": 12.423, "p95": 19.787, "p99": 23.741, "max": 23.741 } residents={ "n": 21150, "mean": 1.765, "p50": 1.677, "p95": 2.64
```
