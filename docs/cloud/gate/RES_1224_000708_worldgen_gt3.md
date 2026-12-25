# Result 1224_000708_worldgen_gt3 (final, 01:39 UTC, by GT3)
- branch: claude/prod-worldgen-country @ 85cb80fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

| sha | Belorgard flora digest | live digest |
|---|---|---|
| f78f54926 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 85cb80fd4 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 48dea1b85 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| **6f49b6927 "Join batch 2"** | **e49e11a9e773e9be/11126** | **958a15b216946b3b/6196** |
| 800d2654b | e49e11a9e773e9be/11126 | 958a15b216946b3b/6196 |
| c73faba80 (pc-playtest3) | 5ed088a7ce4409e4/11203 | not printed: its test is older and has no live digest |
| e3c1bbae2 (from 1224_234836) | e49e11a9e773e9be/11126 | 958a15b216946b3b/6196 |

**6f49b6927, "Join batch 2 under look's cure" (b3ca605ad, next6), moved Belorgard's two trees.** 48dea1b85, its first parent, still holds both pins; from 6f49b6927 on every commit has the new two. Your 85cb80fd4 has no part in it, nor pc-playtest3's merge, the caches (same with and without them) or the switch (it came later). This answers 1225_013010_worldgen too; 980789b18 and ec723966e are not needed after that, as you said.

**CORRECTION: earlier tonight I wrote here that 6f49b6927 holds the pins. That was wrong:** the change to that commit had failed without my seeing it, and 48dea1b85 ran a second time. Now git's own word for the commit stands before each run in the log.

Where to look, by reading only: what the batch brings that keeps plants off ground in Belorgard. Candidates are 298e92a83 ("the woods know the scenic places' ground before the first tree is sown") with 234a3370f ("no crown reaches into a clearing"), and fac22ead5 (a loom and a potter's wheel in Belorgard). If those are wanted, the two pins (test_biome_flora.gd BEL_DIGEST and LIVE_DIGEST) want the new numbers.

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora.48dea1b85_then_6f49b6927 | PASS | 383 | 3.4 | 2 |
| test_biome_flora.800d2654b_6f49b6927_980789b18_ec723966e | PASS | 369 | 3.5 | 2 |
| test_biome_flora.c73faba80 | PASS | 80 | 3.0 | 2 |
| test_biome_flora.f78f54926_then_85cb80fd4 | PASS | 332 | 3.4 | 2 |
