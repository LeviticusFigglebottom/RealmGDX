# Request 1224_233500_switch-first-a
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/pc-country-on (since 00:08 UTC, 25 Dec; before: claude/cloud-t-switch d7bfed25c)
- commit: ec5216f17 (**what is not begun yet runs HERE**; rows already answered on d7bfed25c stand)
- suites: test_camp_e2e test_camp_mod_e2e test_config_menu_offer test_first_evening test_pack_dungeon_e2e test_world_days_follow test_controls_remap_journey test_text_fit_inn_talk test_pad_first_hour test_ws8b_barrow_save test_site_kept test_valley_site_draw test_valley_spell_barrow test_valley_mounts test_key_as_told test_esc_hamlet_inn test_we_horse_e2e test_inn_hour test_town_work_time test_town_fair_day test_wild_encounter_save test_z_first_hour test_map_truth test_world_furnished_inn test_orientation_save_and_multislot test_flagon_night_counts test_orientation_live test_ws9_census_inn test_inn_town test_four_slot_lockstep_soak test_save_released_formats test_db_site_after test_db_barrow_traps test_we_horse_keys test_save_memory test_valley_save_behind_play test_barrow_end test_ws8b_valley_barrow
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
