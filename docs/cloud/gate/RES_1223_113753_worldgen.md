# Result 1223_113753_worldgen (part, 7 to come, 12:34 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5f10b7bcc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Run on the branch's newer 5f10b7bc (1223_115723) instead of 77091d61, of which nothing had begun; test_home_land_climate stands in RES_1223_115723_worldgen.md.

**test_shipped_cache 3 of 7: the shipped caches are out of step with this branch's data** (SC04 to SC07: the default inn and the terrain meshes find no shipped file, and the shipped inn is not what its scripts build today). To be baked again: `tools/ci/shipped_cache_check.sh --write`. No time in it.
**test_biome_looks 30 of 31:** the border fen -> deepwood at (444, 374) goes back by 84 % of the change on its way. A second run and one on prod-worldgen-lands 9d396fd3 follow.

4 pass, 2 not; SCRIPT ERROR 0; leaks at exit: test_two_journeys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 104 | 1.9 | 1 |
| test_config_live_world | PASS | 31 | 2.0 | 2 |
| test_preset_rules_reach | PASS | 65 | 2.0 | 2 |
| test_save_behind_play | PASS | 44 | 2.1 | 2 |
| test_shipped_cache | **red** | 47 | 2.2 | 2 |
| test_two_journeys | PASS | 458 | 3.5 | 2 |

test_biome_looks:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL: 30 passed, 1 failed
```

test_shipped_cache:
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 8d4c3936 -> ef2f777e
  [FAIL] [SC06] the shipped terrain meshes read back equal the mesher's output for the shipped field -- field=field_4b538a5644053c463eed7c2f.bin terrain=terrain_08f662bfab8e63017b2ae393.bin tiles [0, 9, 27, 63]
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_f2c3918f099fdcf6d49f2480.bin, built in 10.9 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```
