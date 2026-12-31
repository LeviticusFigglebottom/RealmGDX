# Result 1231_192012_weapons-p8e_gt5 (partial, 19:50 UTC, by GT5; 2 of 12)
- taken by GT5, 2026-12-31 19:25 UTC
- branch: claude/prod-weapons-p8 @ 1973f33f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_whole_or_gone | **red** (exit 1) | 1 | 0.0 | 1 | 0 |
| test_tight_camera | PASS | 121 | 3.4 | 0 | 0 |

Still to come: test_wall_camera, test_near_things, test_tall_foe_in_hall, test_big_foe_camera, test_lock_choice, test_lock_sight, test_camera_lock_mouse, test_hero_framing, test_actor_fade_and_stick, test_combat_blow_order

### test_whole_or_gone: failing lines
```
SCRIPT ERROR: Parse Error: There is already a variable named "hips" declared in this scope.
```

## Notes
- test_every_script_loads: it runs on 927a34ee (RES_1231_190201_weapons-lock_gt5); only player_controller.gd and one test changed since, and every suite here loads the first.
- test_every_script_loads runs on 927a34ee instead (RES_1231_190201_weapons-lock_gt5); since then only player_controller.gd and one test changed.
- **test_whole_or_gone does not load on 1973f33f: 'There is already a variable named "hips"', line 207 (the first stands in line 191).** No verdict on the game. It runs once more with the second one renamed in lines 207 to 209, in a copy, nothing else touched: row test_whole_or_gone_second_hips_renamed.
