# Result 1230_102551_perf-flora0_gt11 (final, 10:52 UTC, by GT11)
- branch: claude/prod-perf-r29d @ 2201f305; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, at most 3 jobs on 4 cores; as the CI runs a suite (its own --fixed-fps; a SCRIPT ERROR is red)
- first runs: **0 pass, 1 not**; SCRIPT ERROR lines, all runs: 0

**Taken by GT11, 10:28 UTC: test_biome_flora.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | leak/orphan lines | jobs beside |
|---|---|---|---|---|---|---|---|
| test_biome_flora | 2201f305 | **FAIL** rc=1 | 266 | 4.2 | 0 | 0 | 0 |
| test_biome_flora (again, alone) | 2201f305 | **FAIL** rc=1 | 271 | 4.1 | 0 | 0 | 0 |

**test_biome_flora** @ 2201f305 (rc=1, 266 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (a02d0c922049fc0a/11064, expected e49e11a9e773e9be/11126)
FAIL A the woods the game plants in Belorgard unchanged (eac46e3a7b81416c/6150, expected 958a15b216946b3b/6196)
```

**test_biome_flora (again, alone)** @ 2201f305 (rc=1, 271 s)
```
FAIL A Belorgard's flora scatter and shared variants unchanged (a02d0c922049fc0a/11064, expected e49e11a9e773e9be/11126)
FAIL A the woods the game plants in Belorgard unchanged (eac46e3a7b81416c/6150, expected 958a15b216946b3b/6196)
```
