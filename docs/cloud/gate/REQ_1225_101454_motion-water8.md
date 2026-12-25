# Request 1225_101454_motion-water8
- lane: motion-water8
- branch: claude/prod-motion-water
- commit: c2766f7945e092ab7fdc2c3804b72831ca802962
- suites: test_every_script_loads test_n_water_e2e test_n_water_rules test_climb_out test_line_climb test_character_creator test_hero_voice_place
- note: replaces 1225_100021_motion-water7 (its test did not load, my fault, thank you GT6). test_n_water_e2e THREE times, on different machines, the one where it failed among them: every DROWN, SAVE and SWIM line whole. CO16 of test_climb_out, LC11 of test_line_climb, CHOKE and EDGE of test_n_water_rules.
