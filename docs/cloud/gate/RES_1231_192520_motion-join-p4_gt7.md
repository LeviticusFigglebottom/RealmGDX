# RES 1231_192520_motion-join-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 08:00 UTC. claude/prod-motion-trial-p4 3c43cf4a1. **Taken by GT7, 19:41 UTC: test_roll_held, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_roll_held` rc 1, 88 s, 0 SCRIPT ERROR, peak 3422 MB, 1 beside at start
    - [FAIL] [RH1] great_dane_axe: 23 presses from the blow landing on, 22 rolls; the longest waited 0.58 s
    - [FAIL] [RH7] Shift down for 0.10 s from the blow landing: 0 rolls, []
    - [FAIL] [RH7] Shift tapped, walking: 0 roll at once, []

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 3c43cf4a1 | pass | 121 | 3.4 | 0 |
