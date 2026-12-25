# Request 1225_001114_country-map
- lane: country-map
- branch: claude/prod-ui-country-map
- commit: e72fd72ed14fa58577145aa50150848b01d578a8
- suites: test_map_wide test_place_signs test_place_book test_map_old_save test_compass_goal test_rumours_model test_rumours_journey test_wild_places_journey test_every_script_loads test_l10n_runtime_leak_audit test_player_screens test_hud_layout test_whole_notices test_pages_ahead test_controls_remap_page test_controls_remap_journey test_pad_reach_all_screens test_text_fit_largest test_ui_safe_zone test_player_words test_told_spell_keys test_playable_wave4_wiring
- note: Takes the place of 1224_220750_country-map and of what is left of 1224_214914_chart-survey: drop both. test_map_truth 42/42 and test_map_country 22/22 are green on the PC on 6342d1508, the same map code, and are not asked.
