# Result 1231_215034_quests-ff_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on 1e4043fb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

**test_own_life_unasked on 1e4043fb: four of six.**
- **OU1:** the first line leaves her alone (waiting, nothing told, no road in the journal), but the plate at the top shows the aim of one who has none: "Find work in town: the notice board by the market cross, or ask at the Flagon." (`hud.goal.free`, free_goal.gd:24), to a noble of 68. The row wants no aim at all. Either FreeGoal keeps silent for one who has a life here, or the row lets that line stand; the lane's to say.
- **OU4 (planted, a stranger):** Marta ought to call; `first_keys` names `wilkin` alone. The row begins the line anew (`from_dict(0, {})`, `offer`, `wait_for_him`) after OU3 has said yes, so what the scenes remember of OU3 may still stand; read, not tried.

test_own_life_beggar: superseded by 1231_220719_quests-hh, run there on e44b3e04.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_orientation_line | - | PASS | 92 | 3.3 | 0 | - | 1e4043fb |
| test_own_life_unasked | - | RED (exit 1) | 388 | 4.6 | 0 | - | 1e4043fb |
| test_guided_road_laws | - | PASS | 64 | 3.3 | 0 | - | 1e4043fb |

test_own_life_unasked, the failing lines:
```
CHECK FAIL OU1 no road, no card, no aim (New Journey's road: ) ["waiting", "", "Find work in town: the notice board by the market cross, or ask at the Flagon.", [], []]
CHECK FAIL OU4 planted: she would call to a stranger { "wilkin": true }
```
