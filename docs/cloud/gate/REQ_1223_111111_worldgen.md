# Request 1223_111111_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-lands
- commit: 9d396fd330017cb6d9cd87cf4bdf837c39469ec3
- suites: test_region_lands with arguments: seeds=40 sizes=medium -- then seeds=40 for each of tiny, small, large, huge, then seeds=200 sizes=medium climates=temperate,warm,hot; all L, T, W and FAIL lines, each posted as soon as it is in -- then test_region_plan (its three goldens will differ: give the new values, twice), test_region_sites. This request takes the place of 1223_110612, 1223_110451 and 1223_105543: what of those has not run yet need not run
