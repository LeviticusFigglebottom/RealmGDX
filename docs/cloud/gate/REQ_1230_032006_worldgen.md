# Request 1230_032006_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-r29
- commit: 27f955f057d0cd757f0ce0246f41dde3db3c952a
- For batch 11, please before REQ_1230_015542. The laying of the country asks less; it must stay the same bit for bit.
- FIRST and most important, the comparison: game/world/region/tools/country_sums.gd with -- seeds=1,3,6 revs=1,2,3,4 pages=0, once on A = 62c9a3d8ec49621e68a445ba69eba6c474b32da7 and once on B = 27f955f057d0cd757f0ce0246f41dde3db3c952a (one seed and number a job, as you like). Diff the lines that begin with SUM, for each seed and number: how many on A, on B, differing. Then seed 6, numbers 3 and 4, once more with pages=1 on both. B prints a line LAID with milliseconds and files read; A has none, so give the wall time of both jobs. Only the ratio counts.
- Then on B only what the change reaches: test_lay_work, test_every_script_loads, test_quarter_edge, test_quarter_edge_places, test_village_ground, test_place_ground, test_place_works, test_settlement_dress, test_settlement_planner, test_quarters, test_dungeon_roster.
- For each red: its FAIL lines, and whether it is green on A.
