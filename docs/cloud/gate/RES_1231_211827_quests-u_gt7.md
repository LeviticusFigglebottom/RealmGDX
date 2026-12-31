# RES 1231_211827_quests-u_gt7
- **in work, 3 to go**, GT7, 2026-12-31 21:43 UTC. claude/prod-quests-interface-trial2-p4 0a3f38f2f. **Taken by GT7, 21:24 UTC: test_first_evening_hall, test_to_the_crag, test_task_card_live, test_orientation_card_moves_on, test_orientation_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 3 red.** SCRIPT ERROR lines: 3. Orphan or leak lines: 0 suites.

**test_task_card_live still does not load here: line 106, `var beat := line.card_beat()`.** Mend: `var beat: Dictionary = line.card_beat()`; a copy with that runs beside it.
**test_first_evening_hall and test_to_the_crag do not load for the same reason** (test_first_evening_hall.gd:131, `var by := ...`, no type to infer in the joined tree; on the quests branch itself, 7c55e52ce, the suite loads and is green, 293 s). Both are superseded by 1231_212816_quests-x, where the line is changed.

## Red
- `test_first_evening_hall` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "by" variable because the value doesn't have a set type.
- `test_to_the_crag` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/playtest3/test_first_evening_hall.gd".
- `test_task_card_live` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "beat" variable because the value doesn't have a set type.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
