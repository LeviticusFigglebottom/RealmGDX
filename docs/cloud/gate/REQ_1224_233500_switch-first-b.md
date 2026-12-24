# Request 1224_233500_switch-first-b
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/cloud-t-switch
- commit: d7bfed25cf53ba922b5fd3f88524492eb4a313f7
- suites: test_camp_days_e2e test_camp_pay_e2e test_world_opening test_config_live_defeat test_valley_extended_wiring_save test_controls_remap_page test_world_key_receivers_saddle test_every_place_page_inn test_ws8_dungeon_occupants test_ws8c_barrow_fire_save test_site_puzzles_by_hand test_ruler_save test_ws5b_people_save test_valley_saddle test_flagon_door test_sk_magic_saves test_fix_defeat test_defeat_frame test_town_market_day test_town_election_day test_map_stall test_compass_goal test_first_morning test_orientation_line test_orientation_never_sticks test_orientation_card_moves_on test_ws9_census_dungeon test_inn_purse test_two_slot_valley_soak test_qa_first_hour_and_save_fuzz_bot test_valley_site_dungeons_live_backend test_db_barrow_king test_n_horse_e2e test_save_behind_play test_save_long_war test_ws8_valley_dungeon_combat test_barrow_mouth test_barrow_keeps_him
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
