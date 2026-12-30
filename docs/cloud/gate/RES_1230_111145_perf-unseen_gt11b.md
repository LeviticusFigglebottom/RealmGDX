# Result 1230_111145_perf-unseen_gt11b (part, 8 to come, 11:32 UTC, by GT11's second session)
- branch: claude/prod-perf-unseen @ b99b382799; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

Taken by GT11b, 11:12 UTC: the suites named here; what nobody has named is free.

Still to come: test_ai_round_three, test_flagon_own_hall, test_room_sight, test_struck_people, test_tavern_interior, test_town_dead, test_valley_life, test_valley_soak

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | b99b382799 | pass | 160 | 3.1 | 0 | 0 | 2 |
| test_flagon_look | b99b382799 | pass | 49 | 3.3 | 0 | 0 | 2 |
| test_room_sight | b99b382799 | RED | 150 | 4.3 | 0 | 1 | 2 |
| test_stand_tick | b99b382799 | pass | 45 | 3.2 | 0 | 0 | 2 |

### test_room_sight, run 1: RED (exit 1)
```
FAIL RS3 13 in the hall, 8 of them drawn, 13 at what they do; 45 meshes in all
--- last lines
PASS RS5 (planted) the door said to be in the back wall, seen from straight before the true one: missing ["torwald_reed", "garren_pike", "torwald_reed", "garren_pike", "torwald_reed"]
ROOM SIGHT: 1 failed
WARNING: 12 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
