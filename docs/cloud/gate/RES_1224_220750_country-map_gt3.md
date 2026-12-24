# Result 1224_220750_country-map_gt3 (final, 22:45 UTC, by GT3)
- branch: claude/prod-ui-country-map @ b29f773c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

GT3 has test_map_country, map_wide, map_truth, map_old_save, place_signs, place_book. **Three names of the list are no suites on b29f773c: test_map_knowledge, test_valley_rumours, test_l10n** (map_knowledge.gd and valley_rumours.gd are game scripts; the lane's last lists had them too). Nearest: test_rumours_model, test_rumours_journey and test_map_stall for the rumours; for the words test_l10n_runtime_leak_audit, or data_tools with its l10n gates.

**test_map_country, 16 of 19, the same three rows as GT8 had on 1a506f24. Two are the test's own, by its source:**

- **CM3 "ten far spots":** the ground is right at every sheet drawn (0.16 m off at the most, 1.5 allowed). `drawn` is keyed by the sheet's kind, and the ten spots lie on eight sheets of 768 m (reckoned from half = 1000: 616 + 384), so it can hold eight entries at the most. Key it by the spot.
- **CM3 "one sheet at a time":** `most` and `together` are numbers set inside the lambda `fine`; GDScript gives a lambda its own copy of them, so outside they stay 0 whatever is kept. An Array or Dictionary for the two would do.
- **CM5 "accept on bare land sets his pin in the middle":** open. The pin lies at (239, 16), which is the middle of the chart as he held it (238.8, 15.6) before the test moved it 400 m; it is wanted at 400 m from him. So either `_free_at` is not taken while the chart is in his hand, or the pin goes by the old middle. GT8 had the like (97, 16).
- Beside that, 3100 times "Rect2 size is negative", all from the test's own `_overlaps` (line 62); harmless here, but it buries the log.

**test_map_truth, 8 of 9, MT3: as the map opens, the Flagon is not on the chart by its name.** The same row, to the figure, as GT8 had on 1a506f24, so no second run. claude/prod-ui-chart-survey 5469db97, from which the country's map is made, is green (1224_214914): it came with the country's map.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_map_country, test_map_old_save, test_map_truth, test_place_book

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_map_country | **red** | 388 | 4.0 | 3 |
| test_map_old_save | PASS | 224 | 4.2 | 2 |
| test_map_truth | **red** | 201 | 3.9 | 2 |
| test_map_wide | PASS | 4 | 0.2 | 3 |
| test_place_book | PASS | 446 | 4.0 | 3 |
| test_place_signs | PASS | 50 | 2.4 | 3 |

test_map_country:
```
CHECK FAIL CM3: ten far spots, each drawn in a finer hand with its own ground { "land:768:616:0": 0.0141842762013, "land:768:576:384": 0.00178339547319, "land:768:-192:616": 0.01535111635507, "land:768:-576:384": 0.00122069207207, "land:768:-616:0": 0.00243123560093, "land:768:-576:-384": 0.02693596425886, "land:768:192:-616": 0.15785326508674, "land:768:576:-384": 0.00152458764831 }
CHECK FAIL CM3: one sheet at a time, and at most 0 kept [0, 0]
CHECK FAIL CM5: accept on bare land sets his pin in the middle { "id": 1, "title": "", "pos": (239.0, 10.17361, 16.0) }
TEST map_country FAIL (19 checks, 3 failed)
```

test_map_truth:
```
CHECK FAIL MT3: the Flagon stands on the chart by its name as it opens [{  }, (4.9, 3.259167, 15.6), [], 15, [P: (-232.1134, -89.4), S: (474.0269, 210.0)]]
TEST map_truth FAIL (9 checks, 1 failed)
```
