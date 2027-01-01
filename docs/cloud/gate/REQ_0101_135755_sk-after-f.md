# Request 0101_135755_sk-after-f
- lane: SK, the join of the batch after
- branch: claude/cloud-sk-after
- commit: 070e4a28fa92e4833e1922d8347274d614a642f9
- suites: test_first_evening_keys test_first_evening_hall test_orientation_live test_one_truth test_first_lesson test_talk_scenes test_talk_stays test_quest_where test_errands_walked test_sk_ways test_compass_goal test_z_first_hour test_pad_first_hour test_every_store_read_back
- why: the first evening and the talk, on everything but MQ's large lines. What is left of REQ_0101_115840_sk-after-d and -e is best run on this sha too. A red is wanted by name; if it is quick for you, the same row on the named head 66d7fd8655.
- **the Chronicle's library must be built from this sha** (`chronicle/` changed: W's march, PR's batch 14), then `--import`. test_every_script_loads is green on it (4489 scripts).
- known red, no need to look: first_looks FL1, theme_lint, voice_lint, dll_lint, siege_town (W).
