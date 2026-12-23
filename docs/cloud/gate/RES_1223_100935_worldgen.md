# Result 1223_100935_worldgen (part, 7 to come, 10:17 UTC, by GT3)
- branch: claude/prod-worldgen-lands @ 7c1422a05; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

0 pass, 1 not; SCRIPT ERROR 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_region_lands | **red** | 47 | 1.9 | 3 |

test_region_lands:
```
FAIL tiny frozen: at least 3 lands
FAIL tiny frozen: worlds differ (1 sets in 8)
FAIL tiny cold: at least 4 lands
FAIL tiny cold: worlds differ (2 sets in 8)
FAIL tiny hot: at least 4 lands
FAIL medium frozen: at least 3 lands
FAIL medium frozen: worlds differ (1 sets in 8)
FAIL medium cold: at least 4 lands
FAIL medium cold: worlds differ (2 sets in 8)
FAIL medium temperate: at least 6 lands
FAIL medium warm: at least 6 lands
FAIL medium hot: at least 5 lands
FAIL the smallest land's whole piece is 0.07 km2 (highland_moor in tiny temperate seed 5)
SUMMARY 13 FAILED (80 worlds)
```
