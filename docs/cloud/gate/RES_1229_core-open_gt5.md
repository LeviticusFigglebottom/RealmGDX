# Result 1229_core-open_gt5 (final, 20:54 UTC, by GT5; 8 of 8)
- taken by GT5, 2026-12-29 20:29 UTC
- branch: claude/fix-playtest3-logic @ fed5ee5c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_country_horse | PASS | 341 | 4.7 | 0 | 1 |
| test_country_fight | PASS | 322 | 4.7 | 0 | 0 |
| test_country_companion | PASS | 278 | 4.9 | 0 | 0 |
| test_we_shelter | PASS | 167 | 3.0 | 0 | 0 |
| test_we_sight | PASS | 47 | 3.1 | 0 | 0 |
| test_score_in_inn | PASS | 80 | 5.0 | 0 | 0 |
| test_we_road_ahead | PASS | 213 | 4.7 | 0 | 0 |
| test_w_day_enough_live | PASS | 606 | 5.6 | 0 | 1 |



## Notes
- Nobody asked for this: GT5's queue is empty, so by point 5 of the brief it runs core suites that no runner had answered on 25 December, on fed5ee5c, to see what else the ten commits touched. Every red runs on 86ae5988 too. Requests pass before it at any time.
