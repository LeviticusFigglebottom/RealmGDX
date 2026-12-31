# Result 1231_215034_quests-ff_gt4 (part, 22:00 UTC, 2 to come)
- branch: claude/prod-quests-p4; run on 1e4043fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_orientation_line | - | PASS | 92 | 3.3 | 0 | - | 1e4043fb |
| test_own_life_unasked | - | RED (exit 1) | 388 | 4.6 | 0 | - | 1e4043fb |

test_own_life_unasked, the failing lines:
```
CHECK FAIL OU1 no road, no card, no aim (New Journey's road: ) ["waiting", "", "Find work in town: the notice board by the market cross, or ask at the Flagon.", [], []]
CHECK FAIL OU4 planted: she would call to a stranger { "wilkin": true }
```

To come: test_own_life_beggar, test_guided_road_laws
