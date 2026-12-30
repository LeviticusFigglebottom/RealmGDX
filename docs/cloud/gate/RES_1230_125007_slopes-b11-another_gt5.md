# Result 1230_125007_slopes-b11-another_gt5 (partial, 12:56 UTC, by GT5; 3 of 9)
- taken by GT5, 2026-12-30 12:50 UTC
- branch: claude/prod-slopes-b11fix @ 3fe0adcb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_known_land | PASS | 3 | 0.2 | 0 | 0 |
| test_country_rumours | PASS | 155 | 4.3 | 0 | 0 |
| test_another_ground | PASS | 276 | 4.9 | 0 | 0 |

Still to come: test_far_view_and_vote, test_known_land_journey, test_map_stall, test_map_wide, test_rumours_journey, test_rumours_model

## Notes
- **test_rumours was NOT run: there is no suite of that name on 3fe0adcb.** In its place the other suites of game/tests/rumours run: test_country_rumours test_far_view_and_vote test_known_land_journey test_map_stall test_map_wide test_rumours_journey test_rumours_model. If another one was meant, please name it.
