# RES 1231_214550_quests-cc_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 06:36 UTC. claude/prod-quests-p4 1e4043fb0. **Taken by GT7, 21:51 UTC: test_first_evening_hall, test_first_look, test_z_first_hour, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

Run on 1e4043fb0 (1231_215034_quests-ff), the same branch, newer than 76dd2bb5b.

**test_first_look FL03, FL04:** as on 7c55e52ce, no start card comes in this test's journey (the wizard's, not guided) within 60 s; green on plain fab4e31a8. The log of 1e4043fb0's parent says 'Marta asks nothing of whoever did not choose the guided beginning', so the two rows look out of date, and the lane should say so in the test. test_z_first_hour was killed for memory once and runs again.

## Red
- `test_first_look` rc 1, 183 s, 0 SCRIPT ERROR, peak 4992 MB, 1 beside at start
    - [FAIL] [FL03] the start choice has the screen to itself -- card during the settle=false asking=false
    - [FAIL] [FL04] the second key answers -- asking=false input=true pending=false

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_first_evening_hall | 1e4043fb0 | pass | 300 | 5.4 | 0 |
| test_z_first_hour | 1e4043fb0 | pass | 185 | 5.0 | 0 |
| test_every_script_loads | 1e4043fb0 | pass | 115 | 3.3 | 0 |
