# Result 1230_idle_z-r29-tip-944c2e58_gt8 (final, 30 December 14:52 UTC, by GT8)
- branch: claude/cloud-z-r29@944c2e58; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**FOR THE LEAD AND Z, PROVED: the tip needs the other half of SLOPES' cure.** `game/world/wild/memory/memory_stand.gd` as in 606c77eb (claude/prod-slopes-falls), five lines, no conflict on 48c5fc53. Without it test_another_ground is red (2 of 2 runs: two memorials stand at the other journey's spots); with it green (2 of 2, 0 differ). The tip d972e8f9 still lacks it. `git show 606c77eb -- game/world/wild/memory/memory_stand.gd | git apply`

**Begun before Z asks (cloud-z-r29 first).** 944c2e58 is ca5d25ea (GT8: seven green there, RES_1230_idle_z-r29-tip-ca5d25ea) and SLOPES' load of an old journey: what that reaches, saves and the map. Taken by GT8, 13:40 UTC: test_another_ground test_save_released_formats test_map_old_save test_two_journeys test_load_paths test_continue_there test_save_behind_play test_known_land.

**test_another_ground, one row red on the join, for the lead's choice on SLOPES' load:** "and the same when it is opened inside another journey: 2 differ", both of MemoryPlaces (rows 0 and 1, `mid`: (-25.97, 3.25, 95.27) for (106.31, 4.75, 37.25), and (45.99, 3.0, 123.96) for (16.41, 2.0, 84.49)): the places told of the past stand elsewhere when the old journey is opened out of the new one. What d8b9d9e8 is about (uncovered map, rumours) is green here, both rows. On d8b9d9e8 alone the whole suite was green (GT13, 1230_125315). Red in the second run too, the same two rows and the same numbers.
**The cause: half of SLOPES' own cure is missing here.** On claude/prod-slopes-falls 606c77eb has two parts, `MapKnowledge.begin_load` (which d8b9d9e8 brings) and six lines in game/world/wild/memory/memory_stand.gd: a memorial still in the making (`_busy`) when the journey changes is waited for and set down anew, "another journey's spot" else. The second part is not in d8b9d9e8, nor in 48c5fc53. That GT13 had d8b9d9e8 green fits: it hangs on whether the worker was done by then. On WORLDGEN's claude/prod-country-b11-mend 5877ce1b, which has both parts, the same suite is green, 0 differ (1230_134010). The tip d972e8f9 lacks the lines as well. Proved: 48c5fc53 with only that part of 606c77eb laid in is green twice (rows CURED).
The rest of the list is green on 944c2e58: continue_there, known_land, load_paths, map_old_save, save_behind_play, save_released_formats, two_journeys.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_another_ground | **FAIL** | 1 | 261 | 0 | 0 |
| CURED_48c5fc53_run1_test_another_ground | PASS | 0 | 253 | 0 | 0 |
| CURED_48c5fc53_run2_test_another_ground | PASS | 0 | 288 | 0 | 0 |
| test_another_ground | **FAIL** | 1 | 289 | 0 | 0 |
| test_continue_there | PASS | 0 | 465 | 0 | 0 |
| test_known_land | PASS | 0 | 1 | 0 | 0 |
| test_load_paths | PASS | 0 | 47 | 0 | 0 |
| test_map_old_save | PASS | 0 | 221 | 0 | 0 |
| test_save_behind_play | PASS | 0 | 1014 | 0 | 0 |
| test_save_released_formats | PASS | 0 | 56 | 0 | 0 |
| test_two_journeys | PASS | 0 | 324 | 0 | 0 |

**AGAIN_test_another_ground** (rc=1, 261 s)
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

**CURED_48c5fc53_run1_test_another_ground** (rc=0, 253 s)
```
SUMMARY PASS
```

**CURED_48c5fc53_run2_test_another_ground** (rc=0, 288 s)
```
SUMMARY PASS
```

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

**test_continue_there** (rc=0, 465 s)
```
```

**test_known_land** (rc=0, 1 s)
```
KNOWN LAND: 10/10 passed
```

**test_load_paths** (rc=0, 47 s)
```
LOAD_PATHS passed=7 failed=0 (3688 ms)
```

**test_map_old_save** (rc=0, 221 s)
```
```

**test_save_behind_play** (rc=0, 1014 s)
```
```

**test_save_released_formats** (rc=0, 56 s)
```
RELEASED_SAVE_FORMATS_SUMMARY: passed=50 failed=0
```

**test_two_journeys** (rc=0, 324 s)
```
SUMMARY test_two_journeys: 9 passed, 0 failed
```
