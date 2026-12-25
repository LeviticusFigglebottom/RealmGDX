# Result 1225_122606_people-places_gt8 (part, 5 to come, 12:59 UTC, by GT8)
- branch: claude/prod-people-places@e436766f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_arms_worn | PASS | 0 | 38 | 0 | 0 |
| test_body_rules | **FAIL** | 1 | 50 | 0 | 0 |
| test_court_day | **FAIL** | 1 | 176 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 145 | 0 | 0 |
| test_figure_sculpt | PASS | 0 | 47 | 0 | 0 |
| test_figures | PASS | 0 | 42 | 0 | 0 |

**test_arms_worn** (rc=0, 38 s)
```
```

**test_body_rules** (rc=1, 50 s)
```
FAIL npc kit aproned f: the hands 0.74 times as bright as the face
FAIL npc kit smith m: the hands 0.77 times as bright as the face
FAIL named vela_loom: the hands 0.76 times as bright as the face
FAIL named dain_copper: the hands 0.76 times as bright as the face
FAIL named harl_tenpenny: the hands 0.73 times as bright as the face
FAIL named rowan_ash: the hands 0.74 times as bright as the face
FAIL named pip_larkspur: the hands 0.76 times as bright as the face
FAIL named rusk_hallam: the hands 0.70 times as bright as the face
FAIL merchant m: the hands 0.69 times as bright as the face
FAIL bard f: the hands 0.65 times as bright as the face
FAIL healer m: the hands 0.75 times as bright as the face
FAIL healer f: the hands 0.61 times as bright as the face
FAIL canopy_kin child m: the hands 0.61 times as bright as the face
FAIL canopy_kin youth m: the hands 0.78 times as bright as the face
FAIL canopy_kin youth f: the hands 0.54 times as bright as the face
FAIL canopy_kin adult m: the hands 0.68 times as bright as the face
FAIL canopy_kin adult f: the hands 0.55 times as bright as the face
FAIL canopy_kin elder m: the hands 0.31 times as bright as the face
FAIL canopy_kin elder f: the hands 0.62 times as bright as the face
FAIL canopy_kin ruler m: the hands 0.44 times as bright as the face
FAIL canopy_kin priest f: the hands 0.66 times as bright as the face
FAIL canopy_kin merchant f: the hands 0.59 times as bright as the face
FAIL canopy_kin rich m: the hands 0.65 times as bright as the face
FAIL clanfolk elder m: the hands 0.74 times as bright as the face
FAIL clanfolk elder f: the hands 0.78 times as bright as the face
FAIL clanfolk rich f: the hands 0.75 times as bright as the face
FAIL fenfolk youth f: the hands 0.71 times as bright as the face
FAIL fjordfolk adult m: the hands 0.78 times as bright as the face
FAIL fjordfolk elder m: the hands 0.77 times as bright as the face
FAIL forgefolk child f: the hands 0.77 times as bright as the face
FAIL forgefolk youth f: the hands 0.70 times as bright as the face
FAIL forgefolk elder f: the hands 0.78 times as bright as the face
FAIL forgefolk ruler m: the hands 0.75 times as bright as the face
FAIL hearthfolk child f: the hands 0.63 times as bright as the face
FAIL hearthfolk youth f: the hands 0.68 times as bright as the face
FAIL hearthfolk adult m: the hands 0.77 times as bright as the face
FAIL hearthfolk elder m: the hands 0.77 times as bright as the face
FAIL hedgefolk youth m: the hands 0.73 times as bright as the face
FAIL imperial child f: the hands 0.70 times as bright as the face
FAIL imperial youth f: the hands 0.76 times as bright as the face
FAIL imperial adult f: the hands 0.71 times as bright as the face
FAIL imperial rich f: the hands 0.74 times as bright as the face
FAIL steppe_riders child m: the hands 0.67 times as bright as the face
FAIL steppe_riders adult f: the hands 0.72 times as bright as the face
FAIL steppe_riders ruler m: the hands 0.72 times as bright as the face
FAIL steppe_riders rich f: the hands 0.72 times as bright as the face
FAIL wellfolk child m: the hands 0.71 times as bright as the face
FAIL wellfolk youth m: the hands 0.57 times as bright as the face
FAIL wellfolk adult f: the hands 0.58 times as bright as the face
FAIL wellfolk elder m: the hands 0.71 times as bright as the face
FAIL wellfolk elder f: the hands 0.68 times as bright as the face
FAIL wellfolk priest m: the hands 0.66 times as bright as the face
FAIL wellfolk rich f: the hands 0.57 times as bright as the face
FAIL wellfolk rich m: the hands 0.72 times as bright as the face
BODY RULES: 3523 passed, 54 failed
```

**test_court_day** (rc=1, 176 s)
```
  [FAIL] [D1] a case chosen at the bench is called; nobody stands there yet, nothing can be judged -- called, moved 0.71, card false
COURT_DAY_SUMMARY: passed=35 failed=1
(tail)
  [PASS] [C0] New Journey (day_new) boots the valley -- a newcomer 
  [PASS] [D8] a newcomer's first day is their own -- 1996
  [PASS] [D8] the town holds its bench by itself; the newcomer may speak at it, not judge -- ["plead_for", "plead_against", "leave"]
  [PASS] [D8] it is heard once, and the reeve judges -- acquit
  [PASS] [D9] nobody is held afterwards -- 0
COURT_DAY_SUMMARY: passed=35 failed=1
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_every_script_loads** (rc=0, 145 s)
```
```

**test_figure_sculpt** (rc=0, 47 s)
```
```

**test_figures** (rc=0, 42 s)
```
```

**Taken by GT8, 12:51 UTC: test_every_script_loads, test_shipped_cache, test_court_day, test_body_rules, test_place_folk, test_place_folk_walk, test_w_bodies, test_figure_sculpt, test_arms_worn, test_figures, test_worn_tools.** What is not named here is not mine.

**test_body_rules red: the hands darker than the face, 55 bodies** (the rows, 0.31 at the worst: canopy_kin elder m):
```
FAIL npc kit aproned f: the hands 0.74 times as bright as the face
FAIL npc kit smith m: the hands 0.77 times as bright as the face
FAIL named vela_loom: the hands 0.76 times as bright as the face
FAIL named dain_copper: the hands 0.76 times as bright as the face
FAIL named harl_tenpenny: the hands 0.73 times as bright as the face
FAIL named rowan_ash: the hands 0.74 times as bright as the face
FAIL named pip_larkspur: the hands 0.76 times as bright as the face
FAIL named rusk_hallam: the hands 0.70 times as bright as the face
FAIL merchant m: the hands 0.69 times as bright as the face
FAIL bard f: the hands 0.65 times as bright as the face
FAIL healer m: the hands 0.75 times as bright as the face
FAIL healer f: the hands 0.61 times as bright as the face
FAIL canopy_kin child m: the hands 0.61 times as bright as the face
FAIL canopy_kin youth m: the hands 0.78 times as bright as the face
FAIL canopy_kin youth f: the hands 0.54 times as bright as the face
FAIL canopy_kin adult m: the hands 0.68 times as bright as the face
FAIL canopy_kin adult f: the hands 0.55 times as bright as the face
FAIL canopy_kin elder m: the hands 0.31 times as bright as the face
FAIL canopy_kin elder f: the hands 0.62 times as bright as the face
FAIL canopy_kin ruler m: the hands 0.44 times as bright as the face
FAIL canopy_kin priest f: the hands 0.66 times as bright as the face
FAIL canopy_kin merchant f: the hands 0.59 times as bright as the face
FAIL canopy_kin rich m: the hands 0.65 times as bright as the face
FAIL clanfolk elder m: the hands 0.74 times as bright as the face
FAIL clanfolk elder f: the hands 0.78 times as bright as the face
FAIL clanfolk rich f: the hands 0.75 times as bright as the face
FAIL fenfolk youth f: the hands 0.71 times as bright as the face
FAIL fjordfolk adult m: the hands 0.78 times as bright as the face
FAIL fjordfolk elder m: the hands 0.77 times as bright as the face
FAIL forgefolk child f: the hands 0.77 times as bright as the face
FAIL forgefolk youth f: the hands 0.70 times as bright as the face
FAIL forgefolk elder f: the hands 0.78 times as bright as the face
FAIL forgefolk ruler m: the hands 0.75 times as bright as the face
FAIL hearthfolk child f: the hands 0.63 times as bright as the face
FAIL hearthfolk youth f: the hands 0.68 times as bright as the face
FAIL hearthfolk adult m: the hands 0.77 times as bright as the face
FAIL hearthfolk elder m: the hands 0.77 times as bright as the face
FAIL hedgefolk youth m: the hands 0.73 times as bright as the face
FAIL imperial child f: the hands 0.70 times as bright as the face
FAIL imperial youth f: the hands 0.76 times as bright as the face
FAIL imperial adult f: the hands 0.71 times as bright as the face
FAIL imperial rich f: the hands 0.74 times as bright as the face
FAIL steppe_riders child m: the hands 0.67 times as bright as the face
FAIL steppe_riders adult f: the hands 0.72 times as bright as the face
FAIL steppe_riders ruler m: the hands 0.72 times as bright as the face
FAIL steppe_riders rich f: the hands 0.72 times as bright as the face
FAIL wellfolk child m: the hands 0.71 times as bright as the face
FAIL wellfolk youth m: the hands 0.57 times as bright as the face
FAIL wellfolk adult f: the hands 0.58 times as bright as the face
FAIL wellfolk elder m: the hands 0.71 times as bright as the face
FAIL wellfolk elder f: the hands 0.68 times as bright as the face
FAIL wellfolk priest m: the hands 0.66 times as bright as the face
FAIL wellfolk rich f: the hands 0.57 times as bright as the face
FAIL wellfolk rich m: the hands 0.72 times as bright as the face
```

