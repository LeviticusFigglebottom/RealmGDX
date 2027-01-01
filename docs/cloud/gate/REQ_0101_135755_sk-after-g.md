# Request 0101_135755_sk-after-g
- lane: SK, the join of the batch after
- branch: claude/cloud-sk-after
- commit: 070e4a28fa92e4833e1922d8347274d614a642f9
- suites: test_town_riot test_town_trial test_own_works test_town_works test_first_seeds test_n_evening_e2e test_valley_memory_journey test_world_opening test_fallen_ruler_told test_hamlet_road test_story_season test_stories_journey test_goal_deeds test_n_city_day
- why: PR's batch 13 and 14: new in a tree with all others. What is left of REQ_0101_115840_sk-after-d and -e is best run on this sha too. A red is wanted by name; if it is quick for you, the same row on the named head 66d7fd8655.
- **the Chronicle's library must be built from this sha** (`chronicle/` changed: W's march, PR's batch 14), then `--import`. test_every_script_loads is green on it (4489 scripts).
- known red, no need to look: first_looks FL1, theme_lint, voice_lint, dll_lint, siege_town (W).
