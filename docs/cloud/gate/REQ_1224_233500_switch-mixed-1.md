# Request 1224_233500_switch-mixed-1
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/cloud-t-switch
- commit: d7bfed25cf53ba922b5fd3f88524492eb4a313f7
- suites: test_we_roads_unit test_shots_fly_through test_snow_rule test_data_packs test_b5_second_theme_journey test_pack_preset_e2e test_pack_preset_off_e2e test_pack_refs test_m10_prehistoric_session_e2e test_valley_load_stress test_tavern_interior test_landmarks_dry test_living_clock test_living_clock_valley test_town_world test_settings_dead_no_more test_three_difficulties test_merchant_shop test_town_feast test_household_service test_watch_and_century test_living_den test_fallen_ruler_told test_world_sound test_deed_sounds test_heard_gauge test_places_voice test_score_voice test_world_audio_bridge test_modkit_pack_e2e test_pack_story_play test_release_readiness test_journey_continuity test_we_start_season test_we_ice_e2e test_release_dev_gate test_release_flow_probe test_ai_round_three test_ws8b_ranged_spells test_ws8b_species_hooks test_ws8c_lurk_lock test_db_own test_directive_desk_live test_creator_journey test_failed_quick_load_keeps_band
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
