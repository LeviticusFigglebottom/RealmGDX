# Result 1224_234836_worldgen_gt3 (final, 00:01 UTC, by GT3)
- branch: claude/prod-worldgen-country @ e3c1bbae2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_biome_flora | **red** | 454 | 3.5 | 2 |

test_biome_flora:
```
FAIL A Belorgard's flora scatter and shared variants unchanged (e49e11a9e773e9be/11126, expected ba7fc91e1d7def84/11126)
FAIL A the woods the game plants in Belorgard unchanged (958a15b216946b3b/6196, expected 707b5885e203055b/6198)
FAILS 2
```
