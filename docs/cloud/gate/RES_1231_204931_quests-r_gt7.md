# RES 1231_204931_quests-r_gt7
- **in work, 3 to go**, GT7, 2026-12-31 21:04 UTC. claude/prod-quests-interface-trial1-p4 3393d8d6f. **Taken by GT7, 20:57 UTC: test_orientation_card_moves_on, test_task_card_live, test_orientation_live, test_first_evening_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_orientation_card_moves_on` rc 1, 197 s, 0 SCRIPT ERROR, peak 4864 MB, 1 beside at start
    - FAIL OM6 each is told once, one after the other, and goes by itself  [0, 0, []]
    - ORIENTATION MOVES ON: FAIL (5 checks, 1 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
