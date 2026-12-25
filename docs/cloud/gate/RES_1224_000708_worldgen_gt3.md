# Result 1224_000708_worldgen_gt3 (final, 00:27 UTC, by GT3)
- branch: claude/prod-worldgen-country @ 85cb80fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

| sha | Belorgard flora digest | live digest |
|---|---|---|
| f78f54926 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 85cb80fd4 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| c73faba80 (pc-playtest3) | 5ed088a7ce4409e4/11203 | not printed: its test is older and has no live digest |
| e3c1bbae2 (from 1224_234836) | e49e11a9e773e9be/11126 | 958a15b216946b3b/6196 |

**Your side did not move them: 85cb80fd4 is as its parent, and both hold the two pins of the test.** (I had guessed 85cb80fd4 in 1224_234836_worldgen_gt3; that was wrong.) The playtest's side has another scatter altogether. So it came in with a merge between the two, 838098107 to e3c1bbae2; the suspect is 6f49b6927, "Join batch 2", which brings next6 (native code is the same throughout). 48dea1b85 (just before it) and 6f49b6927 run now, digests only, to say so or not.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora.48dea1b85_then_6f49b6927 | PASS | 383 | 3.4 | 2 |
| test_biome_flora.c73faba80 | PASS | 80 | 3.0 | 2 |
| test_biome_flora.f78f54926_then_85cb80fd4 | PASS | 332 | 3.4 | 2 |
