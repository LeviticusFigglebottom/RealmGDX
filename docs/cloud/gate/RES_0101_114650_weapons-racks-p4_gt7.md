# RES 0101_114650_weapons-racks-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:52 UTC. claude/prod-weapons-waster-p4 746d4f680. **Taken by GT7, 11:48 UTC: test_practice_arms, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_practice_arms` rc 1, 60 s, 0 SCRIPT ERROR, peak 3666 MB, 1 beside at start
    - [FAIL] PA3 yard 1: they stand on the ledge :: lowest at 11.99 of 4
    - [FAIL] PA3 yard 7: they stand on the ledge :: lowest at 11.99 of 4
    - [FAIL] PA3 yard 23: they stand on the ledge :: lowest at 11.99 of 4
    - [FAIL] PA4 barracks 2: each touches what it leans on :: ["heater_shield", "heater_shield"]
    - [FAIL] PA4 barracks 3: none through another :: ["great_dane_axe and arming_sword by (1.8, 14.6, 1.0)", "great_dane_axe and arming_sword by (1.0, 14.6, 1.8)"]
    - [FAIL] PA4 cottage 1: each touches what it leans on :: ["buckler"]
    - [FAIL] PA4 cottage 2: each touches what it leans on :: ["buckler"]
    - [FAIL] PA4 cottage 3: each touches what it leans on :: ["buckler"]
    - test_practice_arms: FAIL (8 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 746d4f680 | pass | 137 | 3.6 | 0 |
