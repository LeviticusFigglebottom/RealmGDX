# RES 1225_102115_perf-horse1_gt7
- **in work, 2 to go**, GT7, 2026-12-25 10:58 UTC. claude/prod-perf-mounts 7f92c69b5. **Taken by GT7, 10:23 UTC: test_every_script_loads, test_horse_asks, test_horse_ride, test_horse_river, test_horse_river_country, test_whistle_town, test_ride_beats_running, test_dg_earth_e2e, test_dg_country_e2e, test_valley_mounts.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **7 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 6 suites.

## Red
- `test_horse_asks` rc 1, 46 s, 0 SCRIPT ERROR, peak 2920 MB, 1 beside at start
    - FAIL HA1 spots asked twice in a step: 1 of 400 steps, 14.1 questions a step; planted 801, 16.1 a step
    - HORSE ASKS: FAIL (1)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_horse_ride | 7f92c69b5 | pass | 66 | 2.9 | yes |
| test_every_script_loads | 7f92c69b5 | pass | 181 | 3.0 | 0 |
| test_horse_river | 7f92c69b5 | pass | 153 | 4.2 | yes |
| test_horse_river_country | 7f92c69b5 | pass | 232 | 4.8 | yes |
| test_ride_beats_running | 7f92c69b5 | pass | 740 | 4.7 | yes |
| test_whistle_town | 7f92c69b5 | pass | 1067 | 4.4 | yes |
| test_dg_country_e2e | 7f92c69b5 | pass | 322 | 4.8 | yes |
