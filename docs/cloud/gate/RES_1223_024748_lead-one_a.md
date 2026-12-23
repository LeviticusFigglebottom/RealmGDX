# Result 1223_024748_lead-one, FIRST half (rows 1 to 192 of 384; 23 Dec 03:05 UTC, by GT3)
- branch: claude/cloud-z-one @ 2d41240c
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 other jobs beside; extensions built from the branch's own sources; SCRIPT ERROR 0
- **13 green, 1 red of the rows to run; 14 done.** The 5 Python checks are green.

## Reds

**test_yard_lessons_near** (rc=1, 243s, 1 run; trial-s4b a62d002e: 1 of 1 green)
```
[FAIL] YN6 tp: the tapped spell strikes the wall where the crosshair is -- 5 m turned 0: 0.00 m (lens beside the hand 10.6 deg); 5 m turned 20: 0.00 m (lens beside the hand 10.0 deg); 5 m turned -20: 0.00 m (lens beside the hand 8.9 deg); 15 m turned 0: 0.00 m (lens beside the hand 6.4 deg); 15 m turned 20: 0.00 m ON  ValleyTerrainCollision:<StaticBody3D#939222109141> (lens beside the hand 3.6 deg); 15 m turned -20: 8.85 m ON  BoundaryCollision_10:<StaticBody3D#990006743014> (lens beside the hand 3.1 deg)
SUMMARY: 35/36 PASS, 1 FAIL
```

## Green (seconds)
test_every_foe_hurts 93, test_bout_and_guard 134, test_shots_and_shrubs 56, test_bare_foes_aim 95, test_overhaul_p4_valley_world 94, lint_player_singleton 4, test_step0_core 30, test_foes_come 399, test_water_query_wired 28, test_mod_pack_multi_layer_stress 2, test_commands 2, test_theme_data 28, test_theme_fantasy_digest 8
