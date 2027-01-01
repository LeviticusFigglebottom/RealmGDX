# RES 0101_020829_quests-yi_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:08 UTC. claude/prod-quests-p4 097e4739e. **Taken by GT7, 02:11 UTC: test_trade_met, test_errand_met, test_first_evening_hall, test_z_first_hour, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

test_first_evening_hall: superseded by 0101_030037_quests-za. What began after 03:22 UTC ran on the newer 6c6337701; the table names it.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 097e4739e | pass | 126 | 3.4 | 0 |
| test_trade_met | 097e4739e | pass | 156 | 5.1 | yes |
| test_errand_met | 6c6337701 | pass | 205 | 5.1 | 0 |
| test_z_first_hour | 6c6337701 | pass | 161 | 5.0 | 0 |
