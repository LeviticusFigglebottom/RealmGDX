# Request 1222_220425_dungeons
- lane: dungeons
- branch: claude/prod-dungeon-ends
- commit: 073d6f857a65830a2fec4f9cf33b32429f0a8ba9
- suites: PLAYTEST BLOCKER, please first: test_barrow_mouth (plus plant=wall and plant=village, both must go red) test_barrow_end (plus plant=afloat, leak, aloft, forget: red) test_key_as_told test_orientation_live test_home_land test_overhaul_p4_valley_world test_live_play_fixes_b test_region_entrances test_region_safety test_region_readers test_settlement_reasons test_living_valley_integrated test_valley_mounts test_ui_safe_zone . Then: test_way_back (plus -- --seeds 2 --kinds none plant=ledge: red) test_dungeon_puzzles_integrated (plus plant=machine: red) test_valley_site_dungeon_mount test_ws8b_valley_barrow test_barrow_halls test_barrow_keeps_him test_vault_journey test_vault_hero test_item_loop test_items_valley_live test_ws5c_one_purse test_esc_takes_the_top test_flagon_door
