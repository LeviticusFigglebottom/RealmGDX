# Result 1223_113753_worldgen (final, 16:09 UTC, by GT3)
- branch: claude/prod-worldgen-home @ 5f10b7bcc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Run on the branch's newer 5f10b7bc (1223_115723) instead of 77091d61, of which nothing had begun; test_home_land_climate stands in RES_1223_115723_worldgen.md.

**test_shipped_cache 3 of 7: the shipped caches are out of step with this branch's data** (SC04 to SC07: the default inn and the terrain meshes find no shipped file, and the shipped inn is not what its scripts build today). To be baked again: `tools/ci/shipped_cache_check.sh --write`. No time in it.
**test_biome_looks 30 of 31:** the border fen -> deepwood at (444, 374) goes back by 84 % of the change on its way. The same in a second run and on prod-worldgen-lands 9d396fd3 (85 %); green on 58325f1f, which has the older lands: there the test meets no fen beside a deepwood at all. So the new choice of lands brings the two together, and the fault is in how that one border is mixed.

**test_home_land: six rows red, and not by this branch.** An old journey does not keep the ground and the 35 houses it was played on. They are the same six rows, 1678 of 1792 places among them, that stand in RES_1223_113127_lead-batch3a.md; they came with 9037f89c (natural slopes), which this branch contains. New journeys and the barrow's rows are green. No second run of 20 minutes for it.

**test_region_far 27 of 28:** on page (-1, 1) one far cell lies level with the field cell it should lie under (-0.00 m, at (-420, 572); 1.42 m under on average). It is green on 31a91c20. A run on 1f092a55, which contains this branch, follows (RES_1223_125532_worldgen.md).

**test_shipped_cache_fresh 1 of 2: the same thing as test_shipped_cache, 15 files** made otherwise today than they are shipped. One rebake, once the look of the land is settled, mends both.

The old journey's six rows of test_home_land are mended on claude/prod-slopes-keep bd0264cb (GT4, RES_1223_143221_weapons-slopes8.md).

7 pass, 7 not; SCRIPT ERROR lines 0; leaks at exit: test_home_land, test_shipped_cache_fresh, test_two_journeys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_looks | **red** | 104 | 1.9 | 1 |
| test_biome_looks.on_forms_58325f1f | PASS | 68 | 1.9 | 2 |
| test_biome_looks.on_prod-worldgen-lands_9d396fd3 | **red** | 92 | 1.9 | 3 |
| test_biome_looks.run2 | **red** | 94 | 1.9 | 3 |
| test_config_live_world | PASS | 31 | 2.0 | 2 |
| test_country_biomes | PASS | 2 | 0 | 2 |
| test_home_land | **red** | 1410 | 3.8 | 2 |
| test_nature | PASS | 145 | 4.4 | 2 |
| test_preset_rules_reach | PASS | 65 | 2.0 | 2 |
| test_region_far | **red** | 367 | 4.3 | 2 |
| test_save_behind_play | PASS | 44 | 2.1 | 2 |
| test_shipped_cache | **red** | 47 | 2.2 | 2 |
| test_shipped_cache_fresh | **red** | 132 | 3.3 | 3 |
| test_two_journeys | PASS | 458 | 3.5 | 2 |

test_biome_looks:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL: 30 passed, 1 failed
```

test_biome_looks.on_prod-worldgen-lands_9d396fd3:
```
FAIL border fen/deepwood: near monotone (worst step back 85 %)
FAIL: 30 passed, 1 failed
```

test_biome_looks.run2:
```
FAIL border fen/deepwood: near monotone (worst step back 84 %)
FAIL: 30 passed, 1 failed
```

test_home_land:
```
FAIL the old save: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -192), (-32, 
FAIL the old save: its own 35 houses
FAIL saved again and loaded: its own ground but for the places repaired since: 10 of 10 named squares changed, others changed: [(-256, -256), (-240, -256), (-96, -256), (-80, -256), (-256, -240), (-240, -240), (-96, -240), (-80, -240), (-96, -224), (-80, -224), (16, -224), (-96, -208), (-80, -208), (-16, -208), (0, -208), (16, -208), (-256, -192), (-240, -192), (-112, -192), (-96, -192), (-80, -19
FAIL saved again and loaded: its own 35 houses
FAIL a journey looks only at what moved after it
FAIL who stands on the ground of today is left there (1678 of 1792 places)
SUMMARY 6 FAILED
```

test_region_far:
```
FAIL page (-1, 1): every far cell lies under each of the 1024 field cells it covers (the nearest comes within -0.00 m, at (-420, 572), 999 m from a road and 999 m from the river; 1.42 m under on average)
REGION FAR: 1 FAILED (28 checks)
```

test_shipped_cache:
```
  [FAIL] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn= other= field= off=
  [FAIL] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before= mod= back=, data key 8d4c3936 -> ef2f777e
  [FAIL] [SC06] the shipped terrain meshes read back equal the mesher's output for the shipped field -- field=field_4b538a5644053c463eed7c2f.bin terrain=terrain_08f662bfab8e63017b2ae393.bin tiles [0, 9, 27, 63]
  [FAIL] [SC07] the shipped inn is what its building scripts make today -- dungeon_f2c3918f099fdcf6d49f2480.bin, built in 10.9 s; STALE: the game shows the old level. Rebake with tools/ci/shipped_cache_check.sh --write
```

test_shipped_cache_fresh:
```
  [FAIL] [SF02] the rebaked files equal the shipped ones -- 15 files; STALE, rebake with tools/ci/shipped_cache_check.sh --write: craft_00b04764ff50abcaf66164a6.bin shipped but no longer made, craft_0fafa6229d0879eb45d5deda.bin made but not shipped, craft_175750f866d49de991d003fe.bin made but not shipped, craft_183283c9fef6520fcafee316.bin made but not shipped, craft_1ebe0f5d21af026dfaef72de.bin s
```
