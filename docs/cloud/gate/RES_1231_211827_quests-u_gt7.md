# RES 1231_211827_quests-u_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:45 UTC. claude/prod-quests-interface-trial2-p4 0a3f38f2f. **Taken by GT7, 21:24 UTC: test_first_evening_hall, test_to_the_crag, test_task_card_live, test_orientation_card_moves_on, test_orientation_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 4 red.** SCRIPT ERROR lines: 4. Orphan or leak lines: 0 suites.

**test_task_card_live still does not load here: line 106, `var beat := line.card_beat()`.** **The type is only the symptom (21:45 UTC, I was wrong before): `card_beat()` does not exist in this tree any more.** A copy with the type written out loads and then stops at the same line: "Nonexistent function 'card_beat' in base 'Node (ValleyOrientation)'". The interface lane's test calls what the quests branch has taken away; the same holds for 1231_204931_quests-r.
**test_first_evening_hall and test_to_the_crag do not load for the same reason** (test_first_evening_hall.gd:131, `var by := ...`, no type to infer in the joined tree; on the quests branch itself, 7c55e52ce, the suite loads and is green, 293 s). Both are superseded by 1231_212816_quests-x, where the line is changed.

## Red
- `test_first_evening_hall` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "by" variable because the value doesn't have a set type.
- `test_to_the_crag` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Could not resolve class "res://tests/playtest3/test_first_evening_hall.gd".
- `test_task_card_live` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "beat" variable because the value doesn't have a set type.
- `test_task_card_live:mended copy, line 106 typed` rc -15, 725 s, 1 SCRIPT ERROR, peak 5019 MB, 0 beside at start
    - SCRIPT ERROR: Invalid call. Nonexistent function 'card_beat' in base 'Node (ValleyOrientation)'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_orientation_card_moves_on | 0a3f38f2f | pass | 163 | 4.8 | 0 |
| test_orientation_live | 0a3f38f2f | pass | 288 | 5.0 | 0 |
