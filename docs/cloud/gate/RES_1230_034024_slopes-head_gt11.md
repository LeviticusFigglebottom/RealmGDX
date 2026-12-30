# Result 1230_034024_slopes-head_gt11 (part, 1 to come, 04:02 UTC, by GT11)
- branch: claude/prod-slopes-r29 @ ba0d5da3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **10 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

taken by GT11, first session: all eleven suites; test_rock_in_country and test_rock_body first.

Still to come: test_ai_round_three (again, alone)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_rock_in_country | ba0d5da3 | pass | 176 | 4.4 | 0 | 1 | 2 |
| test_rock_body | ba0d5da3 | pass | 31 | 2.9 | 0 | 0 | 2 |
| test_every_script_loads | ba0d5da3 | pass | 99 | 2.9 | 0 | 0 | 2 |
| test_rock_bars | ba0d5da3 | pass | 227 | 4.1 | 0 | 1 | 2 |
| test_falls_rim | ba0d5da3 | pass | 92 | 4.0 | 0 | 1 | 2 |
| test_wild_monsters | ba0d5da3 | pass | 61 | 2.9 | 0 | 0 | 2 |
| test_nature | ba0d5da3 | pass | 138 | 5.6 | 0 | 0 | 2 |
| test_walk_round_live | ba0d5da3 | pass | 140 | 3.9 | 0 | 1 | 2 |
| test_herds_unseen | ba0d5da3 | pass | 41 | 2.8 | 0 | 0 | 1 |
| test_horse_ride | ba0d5da3 | pass | 32 | 2.9 | 0 | 1 | 0 |
| test_ai_round_three | ba0d5da3 | **FAIL** rc=1 | 168 | 4.1 | 0 | 2 | 1 |

**test_ai_round_three** @ ba0d5da3 (rc=1, 168 s)
```
  [FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21119, "mean": 2.486, "p50": 2.443, "p95": 3.375, "p99": 4.507, "max": 16.513 } with_build={ "n": 31, "mean": 10.19, "p50": 9.56, "p95": 19.117, "p99": 19.957, "max": 19.957 } residents={ "n": 21150, "mean": 0.892, "p50": 0.83, "p95": 1.434, "p99": 1.739, "max": 14.946 } traffic={ "n": 21150, "mean": 0.899, "p50": 0.896, "p95": 1.288, "p99": 2.651, "max": 16.924 } wildlife={ "n": 21150, "mean": 0.551, "p50": 0.544, "p95": 0.662, "p99": 0.83, "max": 4.954 }
```
