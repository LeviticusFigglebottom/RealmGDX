# Result 1224_000708_worldgen_gt3 (part, 1 to come, 01:33 UTC, by GT3)
- branch: claude/prod-worldgen-country @ 85cb80fd4; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

| sha | Belorgard flora digest | live digest |
|---|---|---|
| f78f54926 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 85cb80fd4 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 48dea1b85 | ba7fc91e1d7def84/11126 | 707b5885e203055b/6198 |
| 6f49b6927 | **not measured, see the correction** | |
| c73faba80 (pc-playtest3) | 5ed088a7ce4409e4/11203 | not printed: its test is older and has no live digest |
| e3c1bbae2 (from 1224_234836) | e49e11a9e773e9be/11126 | 958a15b216946b3b/6196 |

**CORRECTION, 01:36 UTC: my row for 6f49b6927 was wrong.** I wrote that "Join batch 2" holds the two pins. The change to that commit had failed without my seeing it, and what ran was 48dea1b85 a second time. So 6f49b6927 is not measured, and the join is under suspicion again. Measured, with the commit printed by git in the log: f78f54926, 85cb80fd4 and 48dea1b85 hold the pins; e3c1bbae2 and f3bd0f7e9 do not.

The shipped caches are not the cause: on f3bd0f7e9 both digests are the same with and without them (1225_011609, B). Nor is the switch: e3c1bbae2 has them moved and is older than RegionSwitch.

800d2654b, 6f49b6927, 980789b18 and ec723966e run now (your 1225_013010), each checked to be the commit it says, each in a fresh user folder.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora.48dea1b85_then_6f49b6927 | PASS | 383 | 3.4 | 2 |
| test_biome_flora.c73faba80 | PASS | 80 | 3.0 | 2 |
| test_biome_flora.f78f54926_then_85cb80fd4 | PASS | 332 | 3.4 | 2 |
