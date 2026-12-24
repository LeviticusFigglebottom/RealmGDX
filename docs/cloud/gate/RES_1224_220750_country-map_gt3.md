# Result 1224_220750_country-map_gt3 (part, 4 to come, 22:18 UTC, by GT3)
- branch: claude/prod-ui-country-map @ b29f773c6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

GT3 has test_map_country, map_wide, map_truth, map_old_save, place_signs, place_book. **Three names of the list are no suites on b29f773c: test_map_knowledge, test_valley_rumours, test_l10n** (map_knowledge.gd and valley_rumours.gd are game scripts; the lane's last lists had them too). Nearest: test_rumours_model, test_rumours_journey and test_map_stall for the rumours; for the words test_l10n_runtime_leak_audit, or data_tools with its l10n gates.

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_map_wide | PASS | 4 | 0.2 | 3 |
| test_place_signs | PASS | 50 | 2.4 | 3 |
