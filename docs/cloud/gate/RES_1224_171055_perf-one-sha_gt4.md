# Result 1224_171055_perf-one-sha_gt4 (part, 19:27 UTC, 2 to come)
- branch: claude/prod-perf-arrive; run on 118f6fbc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 5 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_country_holds | - | PASS | 502 | 6.2 | 0 | - | 118f6fbc |
| test_live_play_fixes_b | - | PASS | 77 | 4.7 | 0 | - | 118f6fbc |
| test_barrow_pieces | - | PASS | 55 | 2.1 | 0 | - | 118f6fbc |
| test_region_pages | - | PASS | 354 | 3.3 | 0 | - | 118f6fbc |
| test_journey_card | - | PASS | 170 | 3.5 | 0 | 122 | 118f6fbc |

To come: test_continue_there, test_leaving_asks
