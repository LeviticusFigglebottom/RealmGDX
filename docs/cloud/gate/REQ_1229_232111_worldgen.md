# Request 1229_232111_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-r29
- commit: 62c9a3d8ec49621e68a445ba69eba6c474b32da7
- THIS REPLACES REQ_1229_223112: do not begin that one; what has already been answered on a13954c81 need not be finished.
- The full round before batch 11. Suites: test_every_script_loads test_village_ground test_quarters test_quarter_things test_quarter_edge test_quarter_edge_places test_hamlets_whole test_parish test_place_works test_settlement_planner test_settlement_dress test_settlement_animals test_region_plan test_biome_looks test_country_holds, and test_place_signs of game/tests/wild (there is another of that name in game/tests/ui: the wild one is meant).
- Not test_settlement_doors: its 30 of 39 stilt doorways are red until HeroWay's cure from claude/prod-motion is in.
- And the comparison of the old countries as in REQ_1229_203456: B = 62c9a3d8ec49621e68a445ba69eba6c474b32da7 against A = 86ae59887d17f9c17901e4ab49d78837c8509591 (you have its sums), seeds 1,6, revs 0,1,2. Expected on B only: shape, own_houses. All six were the same on 95ae770b1.
- If a suite is red: its FAIL lines in full, and whether it is red on 86ae59887d too.
