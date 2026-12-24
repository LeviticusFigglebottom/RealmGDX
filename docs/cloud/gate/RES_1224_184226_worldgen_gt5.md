# Result 1224_184226_worldgen_gt5 (final, 19:32 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-24 19:10 UTC
- branch: claude/prod-worldgen-country @ 86450d4b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_region_plan | PASS | 155 | 2.1 | 0 | 1 |
| test_biome_looks | **red** (exit 1) | 229 | 2.1 | 0 | 0 |

Nothing to come here.

### test_biome_looks: failing lines
```
FAIL the map builds on workers in 22584 ms
FAIL: 324 passed, 1 failed
```

## Notes
- Taken from the six rows of GT3 that had not begun 20 minutes after the claim (QUEUE.md rule 2). test_biome_flora and the seven sets of test_ways_ridden are still free.
- test_region_plan ran on 86450d4b; test_region_pages and test_biome_looks run on 0ba9f26c, the newer commit of the branch. test_region_sites is asked again there and is in RES_1224_192352_worldgen_gt5.
- test_biome_looks: only the time row is red (the map on its workers in 22.6 s, 20 allowed, two games beside): a number, no verdict. On this box today it read 20.5 s on 99cdb482 and 20.8 s on d0acc1be, and was green on 02115305. The other 324 rows are green.
- test_region_pages runs once for both, on claude/look-ground 3144d7e6, which has 0ba9f26c in it: RES_1224_192911_look_gt5.
