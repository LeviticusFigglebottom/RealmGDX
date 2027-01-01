# RES 0101_125429_weapons-sword-p4_gt7
- **in work, 6 to go**, GT7, 2027-01-01 13:00 UTC. claude/prod-weapons-sword-p4 01053e0cb. **Taken by GT7, 12:56 UTC: test_practice_arms, test_every_script_loads, test_weapon_fit, test_worn_tools, test_hand_grip, test_item_loop, test_spear_stands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_practice_arms` rc 1, 34 s, 0 SCRIPT ERROR, peak 3601 MB, 1 beside at start
    - [FAIL] PA3 yard 1: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 7: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 23: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - test_practice_arms: FAIL (3 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
