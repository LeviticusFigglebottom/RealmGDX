# Request
- lane: worldgen
- branch: claude/prod-worldgen-shapes-ten
- commit: 65e82579d0843bd2bbf7b5add29854af3ef8fda7
- suites: test_every_script_loads, test_settlement_planner, test_settlement_looks, test_settlement_tiers, test_town_duties, test_settlement_placement, test_region_plan, test_region_lay, test_country_settings, test_hamlets_whole, test_house_entries, test_settlement_doors
- note: village shapes for BATCH 10, behind batch 9's. test_region_plan's golden digests may be red (they hold the plan of the number before): please name them. Also please run two tools and give their last lines (SHAPES, ALIKE, SHUT, LACKS) in full: game/world/settlement/tools/village_numbers.gd, and the same with "-- shapes=1" (headless, some minutes each).
