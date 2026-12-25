# Result 1224_234451_people-joined_gt8 (final, 12:58 UTC, by GT8)
- branch: claude/prod-people-places@efbf42eb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_court_day | PASS | 0 | 202 | 0 | 1 |
| test_data_packs | **FAIL** | 1 | 142 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 124 | 0 | 0 |
| test_settlement_planner | PASS | 0 | 192 | 0 | 0 |
| test_town_plans | PASS | 0 | 34 | 0 | 0 |

**test_court_day** (rc=0, 202 s)
```
COURT_DAY_SUMMARY: passed=36 failed=0
```

**test_data_packs** (rc=1, 142 s)
```
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='f99a4584'
test_data_packs: 571 passed, 1 failed
(tail)
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

data digest through DataRoot  : d1f01536d316f643bb4b10450bd610d1bda9c6c26ab0cf3e177bbc9a75e80079 (854 files)
data digest through DataPacks : d1f01536d316f643bb4b10450bd610d1bda9c6c26ab0cf3e177bbc9a75e80079
data digest, independent read : f1880252b25a167ea324d2476e375cd5c40d0cca231d1c55625d87b796257b3c (854 files)
FAIL [cache.no_pack_still_hits_the_shipped_files]: inn='' key='f99a4584'
test_data_packs: 571 passed, 1 failed
```

**test_every_script_loads** (rc=0, 124 s)
```
```

**test_settlement_planner** (rc=0, 192 s)
```
SUMMARY 22/22
```

**test_town_plans** (rc=0, 34 s)
```
```

**Taken by GT8, 03:55 UTC: test_place_folk, test_place_folk_walk, test_land_dress, test_every_script_loads, test_data_packs, test_shipped_cache, test_finished_houses, test_figures, test_skirts, test_in_stocks, test_we_places, test_hamlet_people_names, test_town_council_hall, test_court_day, test_w_court_live, test_valley_life.** What is not named here is not mine.

**Closed: 1225_040241_people-joined (6c50e647) replaces this request.** What is not listed did not run here. test_data_packs: see its line; the bake is the usual cause.

