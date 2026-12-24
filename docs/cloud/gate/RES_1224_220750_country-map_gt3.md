# Result 1224_220750_country-map_gt3 (part, 3 to come, 22:23 UTC, by GT3)
- branch: claude/prod-ui-country-map @ b29f773c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

GT3 has test_map_country, map_wide, map_truth, map_old_save, place_signs, place_book. **Three names of the list are no suites on b29f773c: test_map_knowledge, test_valley_rumours, test_l10n** (map_knowledge.gd and valley_rumours.gd are game scripts; the lane's last lists had them too). Nearest: test_rumours_model, test_rumours_journey and test_map_stall for the rumours; for the words test_l10n_runtime_leak_audit, or data_tools with its l10n gates.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_map_country

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_map_country | **red** | 388 | 4.0 | 3 |
| test_map_wide | PASS | 4 | 0.2 | 3 |
| test_place_signs | PASS | 50 | 2.4 | 3 |

test_map_country:
```
CHECK FAIL CM3: ten far spots, each drawn in a finer hand with its own ground { "land:768:616:0": 0.0141842762013, "land:768:576:384": 0.00178339547319, "land:768:-192:616": 0.01535111635507, "land:768:-576:384": 0.00122069207207, "land:768:-616:0": 0.00243123560093, "land:768:-576:-384": 0.02693596425886, "land:768:192:-616": 0.15785326508674, "land:768:576:-384": 0.00152458764831 }
CHECK FAIL CM3: one sheet at a time, and at most 0 kept [0, 0]
CHECK FAIL CM5: accept on bare land sets his pin in the middle { "id": 1, "title": "", "pos": (239.0, 10.17361, 16.0) }
TEST map_country FAIL (19 checks, 3 failed)
```
