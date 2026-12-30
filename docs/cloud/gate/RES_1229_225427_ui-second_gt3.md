# Result 1229_225427_ui-second_gt3 (part, 1 to come, 00:23 UTC, by GT3)
- branch: claude/prod-ui-r29-second @ fa65f3d6e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_ride_to_barrow.on_6cde8006.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- **test_fight_prompts** is not in the tree of the asked commit, under any folder, and git finds no file of that name in the history I have. Nothing was run for it. Which suite is meant? The other rows run.

- **Given over to GT6**, who has them in work: test_key_by_the_look, test_interact_pick, test_hall_pages_by_keys, test_valley_mounts, test_valley_interact_pick. **GT3 keeps** test_z_belorgard_fit (running), test_plot_join, test_ride_to_barrow, test_orientation_live, and has test_every_script_loads green.

- **test_ride_to_barrow RB0, red:** standing beside his horse at 60 and at 90 degrees, 1.1 m and 1.6 m, and looking at her, the key means the stable's card, not her: 8 of 12 places right. The same four places were wrong on 86ae59887 (with the test file laid in, today), and all 12 were right on cde09a0db (motion). Repeat and 6cde80064 are queued: they say whether this branch brings it back.
  **Proved the test's own, not the game's:** red again in the repeat; green in every row (12 of 12, the ride too) with one line more in `_means`, after `a.face_yaw = ...`: `v.player_ctrl.cam_yaw = a.face_yaw + PI`. On this branch the key goes by the lens (`interact_forward`), and the test turned only his body. Please put the line in; it will be needed in the build's join too.

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 136 | 3.0 | 2 |
| test_orientation_live | PASS | 243 | 5.5 | 1 |
| test_plot_join | PASS | 379 | 4.7 | 1 |
| test_ride_to_barrow | **red** | 221 | 4.7 | 1 |
| test_ride_to_barrow.again | **red** | 227 | 4.7 | 1 |
| test_ride_to_barrow.lens_turned | PASS | 228 | 4.6 | 1 |
| test_z_belorgard_fit | PASS | 1140 | 4.3 | 2 |

test_ride_to_barrow:
```
FAIL RB0 looking at her from either side, the key means her at 8 of 12 places ["60 at 1.1 m: card", "60 at 1.6 m: card", "90 at 1.1 m: card", "90 at 1.6 m: card"]
RIDE TO BARROW: 1 FAILED
```

test_ride_to_barrow.again:
```
FAIL RB0 looking at her from either side, the key means her at 8 of 12 places ["60 at 1.1 m: card", "60 at 1.6 m: card", "90 at 1.1 m: card", "90 at 1.6 m: card"]
RIDE TO BARROW: 1 FAILED
```
