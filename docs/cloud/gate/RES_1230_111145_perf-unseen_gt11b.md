# Result 1230_111145_perf-unseen_gt11b (whole, 11:45 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen @ b99b382799; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **6 pass, 5 not**; SCRIPT ERROR lines, all runs: 1

Taken by GT11b, 11:12 UTC: the suites named here; what nobody has named is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | b99b382799 | pass | 160 | 3.1 | 0 | 0 | 2 |
| test_flagon_look | b99b382799 | pass | 49 | 3.3 | 0 | 0 | 2 |
| test_room_sight | b99b382799 | RED | 150 | 4.3 | 0 | 1 | 2 |
| test_stand_tick | b99b382799 | pass | 45 | 3.2 | 0 | 0 | 2 |
| test_ai_round_three | b99b382799 | RED | 227 | 4.2 | 0 | 3 | 2 |
| test_ai_round_three (run 2, alone) | b99b382799 | killed (memory?) | 24 | 3.0 | 0 | 0 | 0 |
| test_room_sight~on_z-r29_8622dc8d | 8622dc8d71 | no such suite on this commit |  |  |  |  |  |
| test_flagon_own_hall | b99b382799 | pass | 130 | 4.4 | 0 | 0 | 2 |
| test_tavern_interior | b99b382799 | pass | 112 | 3.9 | 0 | 0 | 2 |
| test_town_dead | b99b382799 | pass | 181 | 4.4 | 0 | 0 | 2 |
| test_struck_people | b99b382799 | RED (exit 0, but SCRIPT ERROR) | 216 | 4.5 | 1 | 0 | 2 |
| test_valley_life | b99b382799 | RED | 223 | 4.2 | 0 | 3 | 2 |

### test_room_sight, run 1: RED (exit 1)
```
FAIL RS3 13 in the hall, 8 of them drawn, 13 at what they do; 45 meshes in all
--- last lines
PASS RS5 (planted) the door said to be in the back wall, seen from straight before the true one: missing ["torwald_reed", "garren_pike", "torwald_reed", "garren_pike", "torwald_reed"]
ROOM SIGHT: 1 failed
WARNING: 12 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_ai_round_three, run 1: RED (exit 1)
```
[FAIL] [R3-PERF-02] The AI director's tick holds its headless budget: p95 <= 4 ms and p99 <= 8 ms without a rig build, p95 <= 16 ms with one -- steady={ "n": 21115, "mean": 3.083, "p50": 3.069, "p95": 4.111, "p99": 4.727, "max": 38.762 } with_build={ "n": 35, "mean": 13.954, "p50": 12.576, "p95": 23.068, "p99": 34.014, "max": 34.014 } residents={ "n": 21150, "mean": 1.428, "p50": 1.38, "p95": 2.04
--- last lines
  [PASS] [R3-99] Zero script errors and zero orphan nodes after teardown -- errors=0 (before teardown 0) orphans=0 
AI_ROUND_THREE_RESULT passed=8 failed=1
WARNING: 13 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

### test_ai_round_three, run 2: killed (memory?) (exit -9)
```
(no FAIL line)
--- last lines
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
```

### test_struck_people, run 1: RED (exit 0, but SCRIPT ERROR) (exit 0)
```
SCRIPT ERROR: Invalid access to property or key '0' on a base object of type 'Dictionary'.
at: _down_and_up (res://tests/playtest3/test_struck_people.gd:309)
--- last lines
PASS SP2b caught up with and struck again, they give up  [["Rowan Ash", true, "begs", "I give up! Let me be!"]]
PASS SP2b let be, they run on home  [["home", "on_foot"]]
INFO the last change of bodies took 28.6 ms
RESULT 0 failed
```

### test_valley_life, run 1: RED (exit 1)
```
[FAIL] [LIFE-01] AiDirector is mounted with 19 residents and the old route-walkers are gone -- agents=23 legacy=0 clock_mode=follow
[FAIL] [LIFE-02] At 06:00, 12:00, 18:00 and 00:00 every resident is in the zone and activity the schedule table gives -- checked=92 mismatches=0
[FAIL] [LIFE-04] From 05:30 to 09:00 people leave their doors, walk to work and are at their stations (>= 90 %), none inside a wall -- sim=263s awake=16 at_place=16 peak_walking=10 in_wall=1 Brannoc Ashby(in wall)
--- last lines
  [PASS] [LIFE-11] Zero script errors and zero orphan nodes after teardown -- errors=0 (before teardown 0) orphans=0 
AI_VALLEY_LIFE_SUMMARY: passed=16 failed=3 total=19
WARNING: 12 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

Replaced by 1230_114004_perf-unseen2 before the reds could run a second time. test_room_sight is this branch's own. test_valley_life is an old red of the join (GT13: the town has 23 residents, the test counts 19).
