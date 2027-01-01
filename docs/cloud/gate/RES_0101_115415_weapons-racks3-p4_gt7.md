# RES 0101_115415_weapons-racks3-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:07 UTC. claude/prod-weapons-waster-p4 d3204f1c0. **Taken by GT7, 11:55 UTC: test_practice_arms, test_every_script_loads, test_worn_tools, test_hand_grip, test_weapon_fit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**PA3 is green again in all three yards.** What is left red is PA4, and only bucklers: in barracks 2 and in cottages 1, 2 and 3 a buckler does not touch what it leans on.

## Red
- `test_practice_arms` rc 1, 62 s, 0 SCRIPT ERROR, peak 3673 MB, 1 beside at start
    - [FAIL] PA4 barracks 2: each touches what it leans on :: ["buckler", "buckler"]
    - [FAIL] PA4 cottage 1: each touches what it leans on :: ["buckler"]
    - [FAIL] PA4 cottage 2: each touches what it leans on :: ["buckler"]
    - [FAIL] PA4 cottage 3: each touches what it leans on :: ["buckler"]
    - test_practice_arms: FAIL (4 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_worn_tools | d3204f1c0 | pass | 44 | 3.7 | 0 |
| test_weapon_fit | d3204f1c0 | pass | 54 | 3.6 | 0 |
| test_every_script_loads | d3204f1c0 | pass | 143 | 3.6 | 0 |
| test_hand_grip | d3204f1c0 | pass | 67 | 3.6 | 0 |
