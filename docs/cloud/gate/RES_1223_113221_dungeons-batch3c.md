# Result 1223_113221_dungeons-batch3c (part, 10 to come, 12:15 UTC, by GT8)
- branch: claude/pc-one-batch3@31a91c20; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|
| test_nature | 0 | 142 | 0 | 0 |
| test_shipped_cache | 1 | 54 | 0 | 0 |
| test_shipped_cache_fresh | 0 | 160 | 0 | 1 |
| test_voxel_threads | 0 | 1 | 0 | 0 |

**test_nature** (rc=0, 142 s)
```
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

**test_voxel_threads** (rc=0, 1 s)
```
```


