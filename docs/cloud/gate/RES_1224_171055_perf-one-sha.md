# Result 1224_171055_perf-one-sha (partial, 18:13 UTC, by GT5; 3 of 17)
- taken by GT5, 2026-12-24 17:20 UTC
- branch: claude/prod-perf-arrive @ 118f6fbc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 220 | 2.1 | 0 | 0 |
| test_arrival_view | PASS | 586 | 4.6 | 0 | 0 |
| test_region_line | PASS | 1475 | 5.2 | 0 | 0 |

Still to come: test_region_sweep, test_country_holds, test_roadside, test_no_read_back, test_region_far, test_region_pages, test_finished_houses, test_town_variants, test_live_play_fixes_b, test_barrow_pieces, test_continue_there, test_journey_card, test_leaving_asks, caches
