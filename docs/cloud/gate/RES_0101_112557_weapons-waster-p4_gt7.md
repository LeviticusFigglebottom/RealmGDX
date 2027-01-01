# RES 0101_112557_weapons-waster-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:37 UTC. claude/prod-weapons-waster-p4 31ef71c00. **Taken by GT7, 11:29 UTC: test_practice_arms, test_every_script_loads, test_weapon_fit, test_hand_grip, test_item_loop, test_spear_stands.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**PA3, the three yards alike:** everything about the rack is right but the leaning: the nearest point stands at -0.65 cells (allowed: 0.35 either way). Negative means past the rail's line (69.5 cells), by 4 cm, at a height of 12 to 24 cells; yet no point is in the wood. PA1, PA2 and the other PA3 rows are green.

## Red
- `test_practice_arms` rc 1, 38 s, 0 SCRIPT ERROR, peak 3618 MB, 1 beside at start
    - [FAIL] PA3 yard 1: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 7: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - [FAIL] PA3 yard 23: they lean on the rails :: 0 points in the wood, nearest -0.65 cells off
    - test_practice_arms: FAIL (3 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_item_loop | 31ef71c00 | pass | 44 | 3.6 | 0 |
| test_spear_stands | 31ef71c00 | pass | 44 | 3.6 | 0 |
| test_every_script_loads | 31ef71c00 | pass | 135 | 3.6 | 0 |
| test_weapon_fit | 31ef71c00 | pass | 52 | 3.6 | 0 |
| test_hand_grip | 31ef71c00 | pass | 64 | 3.6 | 0 |
