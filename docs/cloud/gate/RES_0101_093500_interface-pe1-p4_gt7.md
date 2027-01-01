# RES 0101_093500_interface-pe1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:16 UTC. claude/prod-interface-p4 2d0ea7b30. **Taken by GT7, 09:36 UTC: test_stall_window, test_country_errand, test_sk_magic_tutor, test_loot_by_hand, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **5 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 4 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 2d0ea7b30 | pass | 113 | 3.6 | 0 |
| test_stall_window | 2d0ea7b30 | pass | 115 | 4.8 | yes |
| test_country_errand | 2d0ea7b30 | pass | 509 | 6.2 | yes |
| test_loot_by_hand | 2d0ea7b30 | pass | 103 | 4.9 | yes |
| test_sk_magic_tutor | 2d0ea7b30 | pass | 433 | 5.6 | yes |
