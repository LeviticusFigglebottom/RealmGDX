# Result 1224_184226_worldgen_gt5 (partial, 19:24 UTC, by GT5; 1 of 3)
- taken by GT5, 2026-12-24 19:10 UTC
- branch: claude/prod-worldgen-country @ 86450d4b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_plan | PASS | 155 | 2.1 | 0 | 1 |

Still to come: test_region_pages, test_biome_looks

## Notes
- Taken from the six rows of GT3 that had not begun 20 minutes after the claim (QUEUE.md rule 2). test_biome_flora and the seven sets of test_ways_ridden are still free.
- test_region_plan ran on 86450d4b; test_region_pages and test_biome_looks run on 0ba9f26c, the newer commit of the branch. test_region_sites is asked again there and is in RES_1224_192352_worldgen_gt5.
