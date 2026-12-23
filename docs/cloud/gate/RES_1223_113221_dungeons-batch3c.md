# Result 1223_113221_dungeons-batch3c (final, 13:35 UTC, by GT8)
- branch: claude/pc-one-batch3@31a91c20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_biome_fauna | 0 | 103 | 0 | 1 |
| test_first_look | 0 | 236 | 0 | 1 |
| test_herds_unseen | 0 | 80 | 0 | 0 |
| test_muted_music | 0 | 1 | 0 | 1 |
| test_nature | 0 | 142 | 0 | 0 |
| test_settlement_dress | 0 | 90 | 0 | 0 |
| test_settlement_looks | 0 | 70 | 0 | 0 |
| test_settlement_reasons | 0 | 233 | 0 | 1 |
| test_shipped_cache | 1 | 54 | 0 | 0 |
| test_shipped_cache_fresh | 0 | 160 | 0 | 1 |
| test_stealth_gather_integrated | 0 | 3 | 0 | 0 |
| test_voxel_threads | 0 | 1 | 0 | 0 |
| test_walk_smooth | 124 | 1501 | 0 | 0 |
| test_wildlife_ecology_integrated | 0 | 2 | 0 | 1 |
| walk_smooth_hamlet_alone | 0 | 740 | 0 | 0 |

**test_biome_fauna** (rc=0, 103 s)
```
```

**test_first_look** (rc=0, 236 s)
```
FIRST_LOOK_SUMMARY: passed=15 failed=0
```

**test_herds_unseen** (rc=0, 80 s)
```
```

**test_muted_music** (rc=0, 1 s)
```
```

**test_nature** (rc=0, 142 s)
```
```

**test_settlement_dress** (rc=0, 90 s)
```
```

**test_settlement_looks** (rc=0, 70 s)
```
SUMMARY 10/10
```

**test_settlement_reasons** (rc=0, 233 s)
```
SETTLEMENT REASONS: PASS (53 passed, 0 failed)
SUMMARY 53/53
```

**test_shipped_cache** (rc=1, 54 s)
```
  [FAIL] [SC06] the shipped terrain meshes read back equal the mesher's output for the shipped field -- field=field_4b538a5644053c463eed7c2f.bin terrain=terrain_08f662bfab8e63017b2ae393.bin tiles [0, 9, 27, 63]
PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=6 failed=1 total=7
(tail)
  [PASS] [SC01] the shipped caches are there, of this content version -- kinds { "craft": 12, "dungeon": 1, "field": 1, "terrain": 1 }, 16048250 bytes
  [PASS] [SC02] every shipped file is listed with its hash -- 15 files
  [PASS] [SC03] the Windows preset packs them -- include_filter="*.json, *.plate, *.txt, *.html, *.gdshaderinc, shipped_cache/*.bin"
  [PASS] [SC04] the default inn finds its file; anything else takes the cold path; the switch turns it off -- inn=dungeon_30a4e8b91061522a7d6c46e5.bin other= field= off=
  [PASS] [SC05] a mod that changes terrain or prefab data misses the shipped files; the shipped data finds them again -- changed 2 files, inn before=dungeon_30a4e8b91061522a7d6c46e5.bin mod= back=dungeon_30a4e8b91061522a7d6c46e5.bin, data key 890f951d -> 75abfdfc
  [FAIL] [SC06] the shipped terrain meshes read back equal the mesher's output for the shipped field -- field=field_4b538a5644053c463eed7c2f.bin terrain=terrain_08f662bfab8e63017b2ae393.bin tiles [0, 9, 27, 63]
  [PASS] [SC07] the shipped inn is what its building scripts make today -- dungeon_30a4e8b91061522a7d6c46e5.bin, built in 14.0 s
PROD_PERF_SHIPPED_CACHE_SUMMARY: passed=6 failed=1 total=7
```

**test_shipped_cache_fresh** (rc=0, 160 s)
```
PROD_PERF_SHIPPED_CACHE_FRESH_SUMMARY: passed=2 failed=0 total=2
```

**test_stealth_gather_integrated** (rc=0, 3 s)
```
SUMMARY: 31/31 PASS, 0 FAIL (1204 ms)
```

**test_voxel_threads** (rc=0, 1 s)
```
```

**test_walk_smooth** (rc=124, 1501 s)
```
  [FAIL] hamlet@30 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] hamlet@60 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [FAIL] hamlet@144 rows -- no measurement came back: Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
== test_walk_smooth: 434 passed, 3 failed ==
```

**test_wildlife_ecology_integrated** (rc=0, 2 s)
```
WILDLIFE ECOLOGY SUITE: 37 passed, 0 failed
```

**walk_smooth_hamlet_alone** (rc=0, 740 s)
```
== test_walk_smooth: 52 passed, 0 failed ==
```

**test_shipped_cache SC06 is red because of the test, not the cache.** `_terrain_gate` reads the shipped field with `_cache_read`, which leaves `fld.bends` empty; the game fills it with `make_bends()` afterwards. So the test meshes the ground without its slopes (tile 0: 97332 vertices) and compares it with the sloping one that ships (4956). Tried here in a copy of that check: with `fld.make_bends()` after the read, all slots of tiles 0, 9, 27 and 63 are equal to the shipped file to the last value. The mend is that one line in `game/tests/prod_perf/test_shipped_cache.gd::_terrain_gate`; the baked files are right. claude/one 022f03905 not run: its shipped cache is another one, from before the slopes. (GT8 changed nothing on the branch.)

**test_walk_smooth: 434 checks green, the three `hamlet@...` rows without a measurement: the kernel killed the child for memory** ("Killed" in the log; it needs about 7 GB and had four jobs beside it). No verdict on the branch; `only=hamlet` runs again nearly alone. The rc 124 is my guard of 1500 s: the suite had just ended its last line.

**`only=hamlet`, nearly alone: 52 of 52 green, 740 s.** So test_walk_smooth is green on this branch; it only cannot share a small box.

In all: 13 of 14 green, test_shipped_cache red by its own fault as told above.


