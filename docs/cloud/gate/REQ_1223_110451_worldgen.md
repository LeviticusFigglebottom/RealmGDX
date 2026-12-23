# Request 1223_110451_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-lands
- commit: 6e9cf217b002d9120c2e9950e1e41659d9408466
- suites: test_region_lands with arguments: seeds=40 sizes=medium -- then seeds=40 for each of tiny, small, large, huge, then seeds=200 sizes=medium climates=temperate,warm,hot (how often the overlays oasis and blighted_land come); all L, T and FAIL lines, each posted as soon as it is in -- then test_region_plan (its three goldens will differ: give the new values, twice), test_region_sites. This request takes the place of 1223_105543: what of that one has not run yet need not run
