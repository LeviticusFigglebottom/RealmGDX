# RES 0101_125429_weapons-sword-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:08 UTC. claude/prod-weapons-sword-p4 01053e0cb. **Taken by GT7, 12:56 UTC: test_practice_arms, test_every_script_loads, test_weapon_fit, test_worn_tools, test_hand_grip, test_item_loop, test_spear_stands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**PA3 is the same red as on 31ef71c00 (0101_112557), -0.65 cells in all three yards.** claude/prod-weapons-waster-p4 has it green since d3204f1c0. This commit stands straight on 66d7fd865 and is not built on that branch's mend; if it is meant to hold the racks too, they are the older ones.

## Red
- `test_practice_arms` rc 1, 34 s, 0 SCRIPT ERROR, peak 3601 MB, 1 beside at start
    - [FAIL] PA3 yard 1: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 7: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 23: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - test_practice_arms: FAIL (3 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_weapon_fit | 01053e0cb | pass | 48 | 3.6 | 0 |
| test_worn_tools | 01053e0cb | pass | 40 | 3.7 | 0 |
| test_item_loop | 01053e0cb | pass | 34 | 3.6 | 0 |
| test_spear_stands | 01053e0cb | pass | 36 | 3.6 | 0 |
| test_every_script_loads | 01053e0cb | pass | 115 | 3.6 | 0 |
| test_hand_grip | 01053e0cb | pass | 54 | 3.6 | 0 |
