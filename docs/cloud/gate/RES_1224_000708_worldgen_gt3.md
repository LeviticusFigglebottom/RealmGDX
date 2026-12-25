# Result 1224_000708_worldgen_gt3 (part, 1 to come, 00:29 UTC, by GT3)
- branch: claude/prod-worldgen-country @ 85cb80fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

| sha | Belorgard flora digest | live digest |
|---|---|---|
| f78f54926 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 85cb80fd4 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 48dea1b85 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 6f49b6927 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| c73faba80 (pc-playtest3) | 5ed088a7ce4409e4/11203 | not printed: its test is older and has no live digest |
| e3c1bbae2 (from 1224_234836) | e49e11a9e773e9be/11126 | 958a15b216946b3b/6196 |

**Your side did not move them, and neither did "Join batch 2".** f78f54926, 85cb80fd4, 48dea1b85 and 6f49b6927 all hold the two pins of the test. (My guess of 85cb80fd4 was wrong.) They move between 6f49b6927 and e3c1bbae2, and there is little there: the merge 800d2654b of your 85cb80fd4, the merge 980789b18 of pc-playtest3 c73faba80 (which has another scatter altogether), and ec723966e, the caches baked anew. 980789b18 and ec723966e are still to run here, after the switch rehearsal as the lead ordered.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora.48dea1b85_then_6f49b6927 | PASS | 383 | 3.4 | 2 |
| test_biome_flora.c73faba80 | PASS | 80 | 3.0 | 2 |
| test_biome_flora.f78f54926_then_85cb80fd4 | PASS | 332 | 3.4 | 2 |
