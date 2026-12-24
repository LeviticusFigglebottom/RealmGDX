# Request 1224_233500_switch-mixed-3
- lane: switch (T, the lead's order of 17:30 ET: the open country is ON for a new journey tonight)
- branch: claude/cloud-t-switch
- commit: d7bfed25cf53ba922b5fd3f88524492eb4a313f7
- suites: test_ws3_talk test_ws3_valley_talk_live test_martas_room test_health_and_minute test_talk_face_valley test_ws9_census_valley test_ws9_census_hamlet test_walk_round_live test_vault_hero test_vault_fight test_vault_journey test_arrival_view test_no_unseen_wall test_border_walk_1 test_border_walk_2 test_border_walk_3 test_border_walk_4 test_hub_bridge_ridden test_m_collectors_live test_m_caravan_road test_m_realm_watch test_l10n_runtime_leak_audit test_settlement_start test_db_boss_bodies test_db_first_room test_db_secret_search test_db_loot_ten test_db_trophy test_db_bots test_l10n_locale_pack_override test_m13_sdk_scaffold_roundtrip test_institutional_realm_hub test_realm_enterprise_hub test_realm_civic_martial_hub test_realm_artisans_hub test_realm_agrarian_hub test_realm_court_spectacle_hub test_pages_after_load test_overhaul_p1_ui_detox test_live_play_fixes_a test_live_play_fixes_b test_measured_ride test_valley_life test_valley_soak test_gauge_depth
- how: leave REALM_REGION UNSET, that is the point. **For a red row run the same sha once with `REALM_REGION=0`**: green there = the switch's, red there = the tree's own. Say which, with the failing lines. Known red: rows on the shipped cache alone.
- clock: 1500 s; a suite that builds the country takes about a minute more than before.
- parts: please split it, each claims what he begins at once.
