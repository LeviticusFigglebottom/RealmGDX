# Request 1230_162503_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try4
- commit: 93897a24d9f6111c6871245370789375c503122a

Number 4 again, with the faults of 1230_150412 and 1230_155715 cured. Please these only, in this order, each by itself; planted lines too, the indented lines before a FAIL uncut:
- game/tests every_script_loads (the usual one)
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/tests/test_settlement_voice.gd
- game/world/settlement/tests/test_settlement_looks.gd
- game/world/settlement/tests/test_settlement_animals.gd
- game/world/settlement/tests/test_settlement_services.gd
- game/world/settlement/dress/tests/test_settlement_dress.gd
- game/world/settlement/dress/tests/test_quarter_edge_places.gd
- game/world/settlement/tests/test_quarters.gd
- game/world/settlement/tests/test_hamlets_whole.gd
- game/world/region/tests/test_biome_looks.gd
- game/world/region/tests/test_roadside.gd
- game/world/region/tests/test_region_pages.gd
- game/world/region/tests/test_wide_journey.gd
- game/world/grammar/tests/test_post_rail.gd
- game/world/grammar/tests/test_wall_grain.gd
- game/world/dungeons/db/tests/test_db_mouths.gd
- game/tests/we/test_we_water_unit.gd
- game/tests/hamlets/test_hamlet_book.gd
- game/tests/ui/test_place_signs.gd
- the settlement sky suite (people out by day), if the tree has it under that name

What is left of 1230_155715 need not be run: this takes its place. 1230_161035 (number 5) stands as it is.
