# Result 1230_114004_perf-unseen2_gt11b (part, 4 to come, 12:03 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen @ 82619fde41; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **4 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:40 UTC: the suites named here; what nobody has named is free.

Still to come: test_ai_round_three, test_town_dead, test_valley_life, test_valley_soak

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | 82619fde41 | pass | 124 | 3.1 | 0 | 0 | 2 |
| test_live_play_fixes_b | 82619fde41 | pass | 143 | 6.0 | 0 | 1 | 1 |
| test_ai_round_three | 82619fde41 | RED | 265 | 4.3 | 0 | 3 | 1 |
| test_room_sight | 82619fde41 | pass | 175 | 4.3 | 0 | 1 | 1 |
| test_struck_people | 82619fde41 | pass | 198 | 4.5 | 0 | 0 | 1 |

### test_ai_round_three, run 1: RED (exit 1)
```
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21116, "mean": 4.118, "p50": 4.082, "p95": 5.851, "p99": 6.808, "max": 15.175 } with_build={ "n": 34, "mean": 16.722, "p50": 15.149, "p95": 30.811, "p99": 45.515, "max": 45.515 } residents={ "n": 21150, "mean": 1.878, "p50": 1.824, "p95": 2.7
--- last lines
  [PASS] [R3-99] Zero script errors and zero orphan nodes after teardown -- errors=0 (before teardown 0) orphans=0 
AI_ROUND_THREE_RESULT passed=8 failed=1
WARNING: 13 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_ai_round_three R3-PERF-02 hangs on the box: here the steady tick's p95 was 5.9 ms (4 wanted) with two games beside it, 4.1 ms on b99b3827 an hour ago. A number, no verdict; the alternating measurement 1230_115706/115709 will tell.
