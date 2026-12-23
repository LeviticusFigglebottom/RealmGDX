# Request 1223_105543_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-lands
- commit: c22ba2b4cca881e22c4001a90249e6f024d018b1
- suites: test_region_lands with arguments: seeds=40 sizes=medium -- then seeds=40 for each of tiny, small, large, huge, all L, T and FAIL lines, each posted as soon as it is in -- then test_region_plan (its three goldens will differ: give the new values, twice), test_region_sites
