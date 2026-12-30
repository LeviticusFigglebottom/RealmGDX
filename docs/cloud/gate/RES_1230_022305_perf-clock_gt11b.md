# Result 1230_022305_perf-clock_gt11b (part, 10 to come, 05:20 UTC, by GT11's second session)
- branch: claude/prod-perf-r29c @ 7c2fe4a9fa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red); a red runs once more alone
- first runs: **3 pass, 0 not**; SCRIPT ERROR lines, all runs: 0

taken whole.

Still to come: test_dg_alive_walls_e2e, test_life_law_country, test_play_clock, test_pleas_chronicle, test_pleas_live, test_pleas_play, test_villains_journey, test_we_country_e2e, test_we_sickness_journey, test_we_snow_seen

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_story_fight_fall | 7c2fe4a9fa | pass | 33 | 3.1 | 0 | 0 | 2 |
| test_weather_carry | 7c2fe4a9fa | pass | 33 | 3.1 | 0 | 0 | 2 |
| test_every_script_loads | 7c2fe4a9fa | pass | 112 | 3.2 | 0 | 0 | 2 |
