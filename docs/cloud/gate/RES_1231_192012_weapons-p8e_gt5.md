# Result 1231_192012_weapons-p8e_gt5 (partial, 19:26 UTC, by GT5; 0 of 12)
- taken by GT5, 2026-12-31 19:25 UTC
- branch: claude/prod-weapons-p8 @ 1973f33f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|

Still to come: test_whole_or_gone, test_tight_camera, test_wall_camera, test_near_things, test_tall_foe_in_hall, test_big_foe_camera, test_lock_choice, test_lock_sight, test_camera_lock_mouse, test_hero_framing, test_actor_fade_and_stick, test_combat_blow_order

## Notes
- test_every_script_loads: it runs on 927a34ee (RES_1231_190201_weapons-lock_gt5); only player_controller.gd and one test changed since, and every suite here loads the first.
- test_every_script_loads runs on 927a34ee instead (RES_1231_190201_weapons-lock_gt5); since then only player_controller.gd and one test changed.
