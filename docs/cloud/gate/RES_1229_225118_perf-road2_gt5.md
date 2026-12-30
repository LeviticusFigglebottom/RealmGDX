# Result 1229_225118_perf-road2_gt5 (partial, 04:11 UTC, by GT5; 2 of 4)
- taken by GT5, 2026-12-30 03:06 UTC
- branch: claude/prod-perf-r29b @ 7336b6a9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 120 | 3.2 | 0 | 0 |
| test_road_round | **red** (exit 2) | 489 | 6.0 | 0 | 1 |

Still to come: test_road_life_journey, test_unseen_rest

### test_road_round: failing lines
```
FAIL RR1 a whole round is what the old way gives that moment  [166 rounds, 1072 parties, 20 wrong [["12112884038813", "road_3", "moving"], ["12112885038812", "road_3", "moving"], ["12112884038813", "road_3", "moving"]], 0.073 m off at most]
FAIL RR3 nobody near leaps more than before  [walking 3.506 (before 1.001), riding 1.037 (before 3.545)]
ROAD ROUND: 2 FAILED
```
