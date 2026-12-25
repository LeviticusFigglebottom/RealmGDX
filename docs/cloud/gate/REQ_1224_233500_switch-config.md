# Request 1224_233500_switch-config
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_config_live_people test_config_live_quests test_config_live_magic test_config_live_combat test_config_live_camera test_config_live_road_sims test_config_live_wilds test_preset_rules_reach test_preset_rules_by_rule test_config_live_world test_config_chronicle_reach test_config_seed_worlds test_config_region_reach test_config_live_look_knobs test_config_live_phase_b_reach test_config_live_wave6_reach test_config_live_wave7b_gameplay_rules test_config_live_wave8a_magic_history test_config_live_wave9_society_factions test_config_live_wave12_rng_salts test_world_living_politics test_world_living_economy
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
