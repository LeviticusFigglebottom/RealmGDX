# RES 1231_211827_quests-u_gt7
- **in work, 5 to go**, GT7, 2026-12-31 21:28 UTC. claude/prod-quests-interface-trial2-p4 0a3f38f2f. **Taken by GT7, 21:24 UTC: test_first_evening_hall, test_to_the_crag, test_task_card_live, test_orientation_card_moves_on, test_orientation_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

**test_task_card_live still does not load here: line 106, `var beat := line.card_beat()`.** Mend: `var beat: Dictionary = line.card_beat()`; a copy with that runs beside it.

## Red
- `test_first_evening_hall` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "by" variable because the value doesn't have a set type.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
