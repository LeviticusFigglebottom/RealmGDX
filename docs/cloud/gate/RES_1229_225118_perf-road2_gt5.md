# Result 1229_225118_perf-road2_gt5 (final, 04:26 UTC, by GT5; 6 of 6)
- taken by GT5, 2026-12-30 03:06 UTC
- branch: claude/prod-perf-r29b @ 7336b6a9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 120 | 3.2 | 0 | 0 |
| test_road_round | **red** (exit 2) | 489 | 6.0 | 0 | 1 |
| test_road_life_journey | **red** (exit 1) | 473 | 5.1 | 0 | 1 |
| test_unseen_rest | PASS | 104 | 3.2 | 0 | 0 |
| test_road_round_again | **red** (exit 2) | 428 | 5.9 | 0 | 1 |
| test_road_life_journey_again | PASS | 451 | 5.1 | 0 | 1 |



### test_road_round: failing lines
```
FAIL RR1 a whole round is what the old way gives that moment  [166 rounds, 1072 parties, 20 wrong [["12112884038813", "road_3", "moving"], ["12112885038812", "road_3", "moving"], ["12112884038813", "road_3", "moving"]], 0.073 m off at most]
FAIL RR3 nobody near leaps more than before  [walking 3.506 (before 1.001), riding 1.037 (before 3.545)]
ROAD ROUND: 2 FAILED
```

### test_road_life_journey: failing lines
```
FAIL RJ5 no body appeared in plain view near the player  [popped 1, deferred 4]
```

### test_road_round_again: failing lines
```
FAIL RR1 a whole round is what the old way gives that moment  [166 rounds, 1072 parties, 20 wrong [["12112884038813", "road_3", "moving"], ["12112885038812", "road_3", "moving"], ["12112884038813", "road_3", "moving"]], 0.073 m off at most]
FAIL RR3 nobody near leaps more than before  [walking 3.506 (before 1.019), riding 1.037 (before 3.545)]
ROAD ROUND: 2 FAILED
```

## Notes
- Both reds look like this branch's. test_road_life_journey RJ5: one body appeared in plain view (popped 1, deferred 4), the same numbers GT6 had on eab816e4; the suite is green on fed5ee5c. RJ21, red on eab816e4, is green now. test_road_round: RR3, walking, a party near him goes 3.506 m in one frame where the old way gives 1.001 at most, which may be the same thing a player sees as RJ5; riding it is better than before (1.037 against 3.545). RR1: in 20 of 1072 parties the round says something else than the old way, all printed ones on road_3 and all in 'moving'; places at most 0.073 m off (0.03 allowed). RR2, RR4 and the plant are right. Each runs once more.
- test_road_round, the second run: the same two reds with the same numbers (20 of 1072, all on road_3; walking 3.506 m). So neither is chance or load.
- Put right: test_road_life_journey is green in its second run here, RJ5 with it. So RJ5 (popped 1, deferred 4) comes and goes on this branch: red here once and at GT6 once, green here once; green on fed5ee5c. test_road_round stays red with the same numbers in both runs.
