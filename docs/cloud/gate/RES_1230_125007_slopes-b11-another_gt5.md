# Result 1230_125007_slopes-b11-another_gt5 (final, 13:12 UTC, by GT5; 11 of 11)
- taken by GT5, 2026-12-30 12:50 UTC
- branch: claude/prod-slopes-b11fix @ 3fe0adcb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_known_land | PASS | 3 | 0.2 | 0 | 0 |
| test_country_rumours | PASS | 155 | 4.3 | 0 | 0 |
| test_another_ground | PASS | 276 | 4.9 | 0 | 0 |
| test_known_land_journey | **red** (exit 1) | 136 | 4.4 | 1 | 0 |
| test_far_view_and_vote | PASS | 279 | 5.0 | 0 | 1 |
| test_map_stall | PASS | 210 | 4.6 | 0 | 1 |
| test_known_land_journey_again | **red** (exit 1) | 168 | 4.4 | 1 | 0 |
| test_map_wide | PASS | 3 | 0.2 | 0 | 0 |
| test_known_land_journey_on_base | **red** (exit 1) | 141 | 4.3 | 1 | 1 |
| test_rumours_model | PASS | 50 | 3.0 | 0 | 0 |
| test_rumours_journey | PASS | 518 | 4.9 | 0 | 1 |



### test_known_land_journey: failing lines
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
```

### test_known_land_journey_again: failing lines
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
```

### test_known_land_journey_on_base: failing lines
```
SCRIPT ERROR: Invalid access to property or key 'atlas_view' on a base object of type 'Nil'.
FAIL KJ1a the map key opens the atlas on the valley's sheet
```

## Notes
- **test_rumours was NOT run: there is no suite of that name on 3fe0adcb.** In its place the other suites of game/tests/rumours run: test_country_rumours test_far_view_and_vote test_known_land_journey test_map_stall test_map_wide test_rumours_journey test_rumours_model. If another one was meant, please name it.
- **test_known_land_journey: OLD, the test's.** Red the same way on 86ae5988, twice here. By the code: the map key opens the drawn map now (route_open_map_to_atlas is false, living_valley.gd:1500; row G03 of test_playable_wave4_wiring asks for just that), and this suite still waits for the old atlas, so it stops at its first row with the SCRIPT ERROR at line 103 and checks nothing more. Not of this commit.
