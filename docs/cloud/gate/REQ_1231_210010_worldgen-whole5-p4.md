# Request 1231_210010_worldgen-whole5-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try23-p4
- commit: 32284118126ef31c1b440ff090bfd66046d297aa
Number 5, the same code as 1231_204009 without the tool that did not load there; this takes the place of what is left of that request. old_empire 1 to 4 has passed there. Whole output, FAIL lines uncut.
FIRST:
- every_script_loads
THEN, parts, any order, by as many runners as like:
- game/world/settlement/tests/test_towns_whole.gd -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4
- the same for shattered_provinces, free_cities, frontier_colonies (1 to 4 each)
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/tests/test_hamlets_whole.gd
- game/world/settlement/tests/test_house_trades.gd, test_settlement_people.gd
- game/world/structures/tests/test_quarter_things.gd
