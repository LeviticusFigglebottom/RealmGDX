# Request 1225_015909_dungeons
- lane: dungeons
- branch: claude/prod-places
- commit: e523e50cc2b6ab51007a85bf9d7222b8abbc6f82
- suites: claude/prod-places at e523e50cc (the joined tree: DB's cloud-db-two6, prod-content, the broken cave walls, geode and blight). First: test_lord_halls (LH4's limit is 0.26 now), test_wide_bodies (WB4: a lord stuck in ice_cavern seed 1 before), test_site_dungeon_build (every part; beast_nest seed 8919 was red), test_site_presets (P2b tower_downward is known red, being mended), test_site_dungeon_plan, test_site_content, test_site_puzzles (alone, for T1). Then: test_room_blueprints, test_site_kept, test_site_closed, test_barrow_ways_round, test_db_kinds, test_db_judge, test_db_bosses_unit, test_db_loot_rules, test_db_site_after, test_dungeon_space. op_lint and lambda_lint are green here. Not final; please skip what seen.py calls SAME.
