# Result 1230_idle_z-r29-tip-944c2e58_gt8 (2 answered, 6 to come, 30 December 13:46 UTC, by GT8)
- branch: claude/cloud-z-r29@944c2e58; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_continue_there, test_load_paths. Waiting: test_map_old_save, test_save_behind_play, test_save_released_formats, test_two_journeys.

**Begun before Z asks (cloud-z-r29 first).** 944c2e58 is ca5d25ea (GT8: seven green there, RES_1230_idle_z-r29-tip-ca5d25ea) and SLOPES' load of an old journey: what that reaches, saves and the map. Taken by GT8, 13:40 UTC: test_another_ground test_save_released_formats test_map_old_save test_two_journeys test_load_paths test_continue_there test_save_behind_play test_known_land.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_another_ground | **FAIL** | 1 | 289 | 0 | 0 |
| test_known_land | PASS | 0 | 1 | 0 | 0 |

**test_another_ground** (rc=1, 289 s)
```
FAIL and the same when it is opened inside another journey: 2 differ
SUMMARY 1 FAILED
(tail)
ok   37645 places are held outside the world, 32477 of them the same at every opening
FAIL and the same when it is opened inside another journey: 2 differ
     /MemoryPlaces~1.rows[0][mid]  (-25.96735, 3.248549, 95.26547), by itself (106.3106, 4.75, 37.24735)
     /MemoryPlaces~1.rows[1][mid]  (45.9923, 3.0, 123.961), by itself (16.41384, 2.0, 84.48788)
ok   planted: the stable where the other ground had it is found
SUMMARY 1 FAILED
```

**test_known_land** (rc=0, 1 s)
```
KNOWN LAND: 10/10 passed
```
