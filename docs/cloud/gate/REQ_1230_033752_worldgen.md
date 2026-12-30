# Request 1230_033752_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-r29
- commit: 4c3553a168614c02a58e4bce6b5f4ec2a15f92ba
- For batch 11, first of all. This REPLACES 1230_032006_worldgen (27f955f057): one commit more, so please run nothing further there; name what you had.
- FIRST, the comparison: game/world/region/tools/country_sums.gd with -- seeds=1,3,6 revs=1,2,3,4 pages=0, once on A = 62c9a3d8ec49621e68a445ba69eba6c474b32da7 and once on B = 4c3553a168614c02a58e4bce6b5f4ec2a15f92ba (one seed and number a job, as you like). Diff the lines that begin with SUM, for each seed and number: how many on A, on B, differing. Then seed 6, numbers 3 and 4, once more with pages=1 on both. B prints a line LAID with milliseconds and files read; A has none, so give the wall time of both jobs. Only the ratio counts.
- Then on B only what the change reaches: test_lay_work, test_every_script_loads, test_quarter_edge, test_quarter_edge_places, test_village_ground, test_place_ground, test_place_works, test_settlement_dress, test_settlement_planner, test_quarters, test_dungeon_roster.
- For each red: its FAIL lines, and whether it is green on A.
- 1230_015542_worldgen (number 4 as the default): please finish it as it stands, on its own sha; its reds are what I work from.
