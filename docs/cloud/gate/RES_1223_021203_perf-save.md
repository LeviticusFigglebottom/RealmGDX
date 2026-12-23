# Result 1223_021203_perf-save (final, 04:25 UTC, by GT3; 16 of 16)
- branch: claude/prod-perf-savecopy @ 66e1645d; test_health_and_minute on the newer 8e1e38cd; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 3 other jobs beside; SCRIPT ERROR 0

| suite | verdict | seconds | peak GB |
|---|---|---|---|
| test_save_behind_play | PASS | 41 | 1.4 |
| test_valley_save_behind_play | PASS | 101 | 4.4 |
| test_save_released_formats | PASS | 32 | 1.3 |
| test_save_scale_recovery_and_migration | PASS | 4 | 0.2 |
| test_save_memory | PASS | 123 | 2.8 |
| test_quests_integrated | **red** | 52 | 0.4 |
| test_orientation_save_and_multislot | PASS | 34 | 1.2 |
| test_notables_integrated | PASS | 2 | 0.0 |
| test_weather_climate_integrated | PASS | 4 | 0.3 |
| test_home_land | **red** | 255 | 3.0 |
| test_m9_magic_combat_integrated | PASS | 18 | 0.3 |
| test_shipyards_armada_integrated | PASS | 18 | 0.4 |
| test_maritime_shipping_integrated | PASS | 24 | 0.4 |
| test_journey_card | PASS | 145 | 2.9 |
| test_continue_there | PASS | 147 | 2.8 |
| test_health_and_minute, run 2 | PASS | 215 | 2.9 |

test_quests_integrated:
```
[FAIL] [M4-Q2] old_empire seed 1 y0 hash matches golden (0x70b775e428ccd866) & ChronicleView is read-only/seed-free
INTEGRATED QUESTS SUITE: FAIL (63/64 passed, failed=1, 49361 ms)
```

test_home_land:
```
FAIL the old save: its own ground
FAIL saved again and loaded: its own ground
FAIL and stands on the old ground
SUMMARY 3 FAILED
```

## Notes
- test_quests_integrated M4-Q2 is old: claude/one 53349156 and claude/prod-worldgen2 05c7bd30 have the same single red (the pinned hash 0x70b775e428ccd866 of old_empire seed 1). Nothing of this branch.
- test_home_land: the known red of the candidate line since f19a6d39 (watering place, mill road, switchback cut into old journeys; RES_1222_231347_dungeons.md), repaired on claude/prod-dungeon-ends 9c2107a4. The branch begins at 1a3250cd, before that repair.
