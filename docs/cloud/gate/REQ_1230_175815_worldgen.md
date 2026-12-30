# Request 1230_175815_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try7
- commit: 4ea6b4d3423de37d5d624eefdeba463775391c5b
Number 4 again (new journeys are given it on this try branch); only what the last cures reach. Every indented line before a FAIL uncut, please:
- every_script_loads
- game/world/settlement/tests/test_quarters.gd
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/dress/tests/test_quarter_edge_places.gd
- game/world/settlement/dress/tests/test_settlement_dress.gd
- game/world/settlement/tests/test_hamlets_whole.gd
- game/world/region/tests/test_hamlet_hours.gd
- game/tests/townlife/test_town_inn_bed.gd -- seed=1 let=1
- game/tests/townlife/test_town_inn_bed.gd -- seed=2 let=1
- game/world/region/tests/test_who_stands_where.gd
