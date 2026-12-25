# Request
- lane: worldgen
- branch: claude/prod-worldgen-shapes-ten
- commit: a1620d6234e1da7a98c45b46c5351c415b99b7f8
- replaces what is still open of 1225_192158_worldgen (its house_overlaps count is still wanted, on THIS commit)
- suites, in this order: res://world/settlement/tests/test_parish.gd (seeds=1,3 ; then seeds=6,8) ; res://tests/test_every_script_loads.gd ; res://world/settlement/tests/test_quarters.gd (seeds=8,6 ; then seeds=9,2) ; res://world/settlement/tests/test_settlement_doors.gd (seeds=1) ; res://world/settlement/tests/test_hamlets_whole.gd ; res://world/settlement/tests/test_settlement_planner.gd
- a measure, no pass or fail: REALM_REGION=1 godot --headless --path game --script res://world/settlement/tools/parish_cost.gd , alone on the box if possible. Please give ALL its lines (PARISH, REC, and the indented hamlet lines).
- a measure: res://world/settlement/tools/house_overlaps.gd for old_empire, dark_age, free_cities, frontier_colonies, shattered_provinces, daggerfall_classic (preset=NAME), seeds 1 to 6, numbers 2 and 3: each preset's last lines and every overlap named.
- pictures: REALM_REGION=1 godot --headless --path game --script res://world/settlement/tools/square_plans.gd -- out=/abs/dir seeds=6,1,3,2,8 tiers= quarters=1 journey=1 parish=1 span=110 ; it writes PNG by itself, no GPU is needed. Please commit the PNG files under docs/cloud/worldgen_plans/ on claude/cloud-hub and give its log lines SQUARE, QUARTER, PART, KINDS.
- note: WORK IN PROGRESS, red rows are wanted in full. test_parish is new and has never run.
