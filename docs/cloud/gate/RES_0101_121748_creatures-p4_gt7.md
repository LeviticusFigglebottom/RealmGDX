# RES 0101_121748_creatures-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 12:30 UTC. claude/prod-creatures-crag-p4 3b650e21f. **Taken by GT7, 12:25 UTC: test_every_script_loads, test_every_foe_hurts, test_door_in_a_fight, test_creature_voices.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 3b650e21f | pass | 119 | 3.6 | 0 |
| test_every_foe_hurts | 3b650e21f | pass | 89 | 4.7 | 0 |
| test_door_in_a_fight | 3b650e21f | pass | 87 | 4.8 | 0 |
| test_creature_voices | 3b650e21f | pass | 74 | 4.7 | yes |
