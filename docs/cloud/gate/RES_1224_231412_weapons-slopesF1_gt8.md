# Result 1224_231412_weapons-slopesF1_gt8 (part, 1 to come, 23:21 UTC, by GT8)
- branch: claude/prod-living-waters@f134390f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_built_waters | PASS | 0 | 47 | 0 | 0 |
| test_built_waters_weather | **FAIL** | 1 | 209 | 0 | 1 |
| test_water | PASS | 0 | 92 | 0 | 0 |
| test_water_query_wired | PASS | 0 | 37 | 0 | 0 |

**test_built_waters** (rc=0, 47 s)
```
```

**test_built_waters_weather** (rc=1, 209 s)
```
FAIL W2 it bears him, dry  [0.11 over the ice]
FAIL W5 (fault) one that asks nobody is water in this frost  [0.11]
FAIL W3 and he stands on it where he was  [(1.540501, 4.001914, -5.558062), ice at 3.81]
FAIL W4 the thaw gives the water back  [frost 0.00, he stands -0.11 under it]
BUILT WATERS WEATHER: 6/10 passed
```

**test_water** (rc=0, 92 s)
```
```

**test_water_query_wired** (rc=0, 37 s)
```
```

**Taken by GT8, 23:15 UTC: test_built_waters, test_built_waters_weather, test_water, test_water_query_wired, test_we_water_e2e.** What is not named here is not mine.

