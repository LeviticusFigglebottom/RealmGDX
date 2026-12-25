# Result 1225_093112_dungeons_gt8 (part, 2 to come, 09:59 UTC, by GT8)
- branch: claude/prod-mouths@6b11aaa2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| datalint | PASS | 0 | 20 | 0 | 0 |
| test_country_kept | PASS | 0 | 479 | 0 | 1 |
| test_every_script_loads | PASS | 0 | 130 | 0 | 0 |

**datalint** (rc=0, 20 s)
```
SUMMARY datalint tests rc=0, data against the baseline rc=0
```

**test_country_kept** (rc=0, 479 s)
```
```

**test_every_script_loads** (rc=0, 130 s)
```
```

**Taken by GT8 whole, 09:43 UTC, before everything else on this box: test_country_kept whole, test_every_script_loads, test_db_mouths_walk, test_region_entrances, datalint.**

**test_country_kept, WHOLE and by itself: green, exit code 0, 479 s, 191 rows good,** seeds 1, 2, 3 and the three travelled journeys. It ends by itself now. datalint: 0 errors, 26 warnings (R104, ui/out_of_play.json), nothing past the baseline.

