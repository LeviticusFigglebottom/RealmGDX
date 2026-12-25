# Request
- lane: worldgen
- branch: claude/prod-worldgen-shapes-ten
- commit: 34aef7389a44be4a72a158bfc60f1306376455fb
- suites: res://tests/test_every_script_loads.gd ; res://world/settlement/tests/test_settlement_doors.gd (seeds=1) ; res://world/settlement/tests/test_settlement_planner.gd ; res://world/settlement/tests/test_hamlets_whole.gd ; res://world/settlement/dress/tests/test_quarter_edge.gd ; res://world/settlement/tests/test_quarters.gd three times: seeds=1,2 ; seeds=5,7 ; seeds=9,10
- also, a count, not a pass or fail: res://world/settlement/tools/house_overlaps.gd for each of the six presets old_empire, dark_age, free_cities, frontier_colonies, shattered_provinces, daggerfall_classic (preset=NAME), seeds 1 to 6, country numbers 2 and 3. Please give each preset's last lines (houses, overlaps) and every overlap named.
- note: WORK IN PROGRESS, so red rows are wanted in full. test_settlement_doors now names the one door of 53 that is shut off: please copy those three lines. test_quarters lays journeys through the menu now, so it is slower than before.
