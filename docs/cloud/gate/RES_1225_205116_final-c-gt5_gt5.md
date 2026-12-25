# Result 1225_205116_final-c-gt5_gt5 (final, 21:47 UTC, by GT5; 10 of 10)
- taken by GT5, 2026-12-25 20:52 UTC
- branch: claude/cloud-z-final @ 4efd5919; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_war_start_own | PASS | 116 | 3.1 | 0 | 0 |
| test_country_war | PASS | 277 | 4.3 | 0 | 1 |
| test_seat_ways | PASS | 52 | 3.1 | 0 | 0 |
| test_trade_runs | PASS | 312 | 3.2 | 0 | 0 |
| test_siege_near | PASS | 490 | 5.1 | 0 | 1 |
| test_road_life_journey | PASS | 487 | 5.2 | 0 | 1 |
| test_trade_met | PASS | 190 | 4.8 | 0 | 1 |
| test_seat_told | PASS | 172 | 5.0 | 0 | 1 |
| test_enlist_journey | PASS | 1969 | 5.0 | 0 | 1 |
| test_region_ride | PASS | 146 | 5.0 | 0 | 1 |



## Notes
- test_region_ride runs on 86ae5988, the branch's newer head, because it rides and that head changes getting on and off; the other nine run on 4efd5919 as asked, nothing in d2183722 reaches them. My container restarted at 21:02: test_enlist_journey and test_trade_runs were cut off and began again, no verdict was lost.
