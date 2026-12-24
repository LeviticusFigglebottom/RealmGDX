# Result 1224_215139_country-map_gt8 (final, 22:50 UTC, by GT8)
- branch: claude/prod-ui-country-map@1a506f24; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_compass_goal | **FAIL** | 1 | 160 | 0 | 1 |
| test_controls_remap_page | PASS | 0 | 96 | 0 | 0 |
| test_map_country | **FAIL** | 1 | 283 | 0 | 1 |
| test_map_old_save | PASS | 0 | 230 | 0 | 1 |
| test_map_truth | **FAIL** | 1 | 202 | 0 | 1 |
| test_map_wide | PASS | 0 | 3 | 0 | 0 |
| test_text_fit_largest | PASS | 0 | 105 | 0 | 0 |

**test_compass_goal** (rc=1, 160 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has [{ "bearing": -0.38831871817247, "kind": "wild", "sign": "L2 8,15 8,6|P 2,2 14,2 14,7 2,7", "state": "heard" }]
TEST compass_goal FAIL (37 checks, 1 failed)
(tail)
      CG13, CG15: not judged without a window (gdrun.sh -w)
CHECK ok   CG16: 30 to 40 cm over a head at 1.15 m and one at 2.05 m; Ser Aldric stands 1.73 m [0.35, 0.35]
CHECK ok   CG17: E is Ser Aldric's while the step asks for him; the plain rule alone gives his neighbour ["comp:ask:x", "combat:duelist_ser_aldric", "comp:ask:x"]
CHECK ok   CG18: nothing followed: the mark leads to the story's lead, and to nothing without one [0.0, 115.98632561147, true]
CHECK ok   CG14: 21 words for a side of the sky, all true []
TEST compass_goal FAIL (37 checks, 1 failed)
WARNING: 371 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_controls_remap_page** (rc=0, 96 s)
```
CONTROLS_REMAP_PAGE_SUMMARY: passed=75 failed=0
```

**test_map_country** (rc=1, 283 s)
```
CHECK FAIL CM3: ten far spots, each drawn in a finer hand with its own ground { "land:768:616:0": 0.0141842762013, "land:768:576:384": 0.00178339547319, "land:768:-192:616": 0.01535111635507, "land:768:-576:384": 0.00122069207207, "land:768:-616:0": 0.00243123560093, "land:768:-576:-384": 0.02693596425886, "land:768:192:-616": 0.15785326508674, "land:768:576:-384": 0.00152458764831 }
CHECK FAIL CM3: one sheet at a time, and at most 0 kept [0, 0]
CHECK FAIL CM5: accept on bare land sets his pin in the middle { "id": 1, "title": "", "pos": (97.0, 4.811632, 16.0) }
TEST map_country FAIL (17 checks, 3 failed)
```

**test_map_old_save** (rc=0, 230 s)
```
```

**test_map_truth** (rc=1, 202 s)
```
CHECK FAIL MT3: the Flagon stands on the chart by its name as it opens [{  }, (4.9, 3.259167, 15.6), [], 15, [P: (-232.1134, -89.4), S: (474.0269, 210.0)]]
TEST map_truth FAIL (9 checks, 1 failed)
(tail)
CHECK ok   MT2: 278 points of the roads lie on the drawn roads []
CHECK ok   MT2: 11 cottages are drawn where they stand []
CHECK ok   MT3: he stands on the chart where he stands 
CHECK ok   MT3: so does the goal ["Down the Meadow Road", { "key": "orient_arrival", "title": "Down the Meadow Road", "pos": (-23.0, 3.0625, -18.8125), "person": false, "tall": 0.0, "way": "" }]
CHECK FAIL MT3: the Flagon stands on the chart by its name as it opens [{  }, (4.9, 3.259167, 15.6), [], 15, [P: (-232.1134, -89.4), S: (474.0269, 210.0)]]
TEST map_truth FAIL (9 checks, 1 failed)
WARNING: 371 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_map_wide** (rc=0, 3 s)
```
```

**test_text_fit_largest** (rc=0, 105 s)
```
TEXT_FIT_LARGEST_SUMMARY: passed=139 failed=0 cut=0
```

**Taken by GT8, 21:52 UTC: test_map_country, test_map_truth, test_map_wide, test_map_old_save, test_compass_goal.** What is not named here is not mine.
**And taken by GT8, 21:56 UTC: test_controls_remap_page, test_text_fit_largest.**

