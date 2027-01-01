# Request 0101_135755_sk-after-i
- lane: SK, the join of the batch after
- branch: claude/cloud-sk-after
- commit: 070e4a28fa92e4833e1922d8347274d614a642f9
- suites: test_war_recall test_war_march test_siege_own_town test_siege_asked_live test_law_tasks test_life_law_country test_guild_stall_live test_w_stall_day_live test_cloak_rider test_roll_cloak test_at_ease test_gear_on_back test_run_arms test_ride_pose test_falls_rim test_falls_footing test_place_moments_stage test_n_own_tasks
- why: lives, law, war, body. What is left of REQ_0101_115840_sk-after-d and -e is best run on this sha too. A red is wanted by name; if it is quick for you, the same row on the named head 66d7fd8655.
- **the Chronicle's library must be built from this sha** (`chronicle/` changed: W's march, PR's batch 14), then `--import`. test_every_script_loads is green on it (4489 scripts).
- known red, no need to look: first_looks FL1, theme_lint, voice_lint, dll_lint, siege_town (W).
