# RES 1231_192434_motion-held-p4_gt7
- **in work, 3 to go**, GT7, 2026-12-31 19:58 UTC. claude/prod-motion-roll-p4 e99fb4789. **Taken by GT7, 19:41 UTC: test_roll_held, test_dodge_feet, test_guard_held, test_pressed_home, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_roll_held` rc 1, 86 s, 0 SCRIPT ERROR, peak 3418 MB, 0 beside at start
    - [FAIL] [RH1] great_dane_axe: 23 presses from the blow landing on, 22 rolls; the longest waited 0.58 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_pressed_home | e99fb4789 | pass | 34 | 3.4 | 0 |
