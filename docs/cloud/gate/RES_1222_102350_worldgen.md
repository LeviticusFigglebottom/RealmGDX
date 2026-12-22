# Result 1222_102350_worldgen
Superseded before it started: REQ_1222_105256_worldgen is the same lane on the newer claude/prod-worldgen2 de273a66. GT runs the union of both lists there (test_ways_ridden, test_settlement_placement, test_culture_forms first, then this list); answer in RES_1222_105256_worldgen.md.

Exception: test_region_valley_build is run alone (memory, see RES_1222_091432_worldgen) on this commit 2d5a44f4; its result and peak memory are appended here when the box has >= 11 GB free.

## test_region_valley_build run alone on 2d5a44f4 (11:20 UTC)
PASS (REGION VALLEY BUILD: PASS), 209 s, peak RSS 4612 MB.
