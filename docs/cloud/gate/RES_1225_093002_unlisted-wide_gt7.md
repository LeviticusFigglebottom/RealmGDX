# RES 1225_093002_unlisted-wide_gt7
- **in work, 3 to go**, GT7, 2026-12-25 09:56 UTC. claude/cloud-z-batch9 e6a20152c. **Taken by GT7, 09:27 UTC: test_dress_countries, test_settlement_tiers, test_settlement_planner, test_poi_setpieces, test_first_look, test_z_long_play.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

## Red
- `test_dress_countries` rc 1, 145 s, 0 SCRIPT ERROR, peak 3025 MB, 2 beside at start
    - FAIL seed 1 frozen: 1 breaches in 3 settlements ["settlement_hamlet_1: the inn settlement_hamlet_1_b0 has no hitching rail"]
    - FAIL seed 5 frozen: 1 breaches in 3 settlements ["settlement_hamlet_2: the plot of settlement_hamlet_2_b5 is bare (0 pieces)"]
    - SUMMARY FAILED (2 breaches in 108 settlements of 36 countries)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_settlement_planner | e6a20152c | pass | 228 | 3.0 | 0 |
| test_settlement_tiers | e6a20152c | pass | 325 | 3.1 | 0 |
