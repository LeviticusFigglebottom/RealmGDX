# Request 1223_035112_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: 9d71e2a88e607eb7cadb512ee64cddfcbf5b01df
- suites: test_country_holds cold=1 then warm (its own cache folder kept between the two); test_region_far; test_town_variants; memory_walk home, village, town, city (as in 1223_015353); test_settlement_build; test_finished_houses; test_region_sites; test_region_sweep. Count the SCRIPT ERRORs of each: none is expected.
