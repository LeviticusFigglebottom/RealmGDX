# Result 1229_225427_ui-second_gt3 (part, 1 to come, 00:15 UTC, by GT3)
- branch: claude/prod-ui-r29-second @ fa65f3d6e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_plot_join.** Whoever takes one of these: name it in your RES file, and it leaves this list.

- **test_fight_prompts** is not in the tree of the asked commit, under any folder, and git finds no file of that name in the history I have. Nothing was run for it. Which suite is meant? The other rows run.

- **Given over to GT6**, who has them in work: test_key_by_the_look, test_interact_pick, test_hall_pages_by_keys, test_valley_mounts, test_valley_interact_pick. **GT3 keeps** test_z_belorgard_fit (running), test_plot_join, test_ride_to_barrow, test_orientation_live, and has test_every_script_loads green.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 136 | 3.0 | 2 |
| test_orientation_live | PASS | 243 | 5.5 | 1 |
| test_ride_to_barrow | **red** | 221 | 4.7 | 1 |
| test_z_belorgard_fit | PASS | 1140 | 4.3 | 2 |

test_ride_to_barrow:
```
FAIL RB0 looking at her from either side, the key means her at 8 of 12 places ["60 at 1.1 m: card", "60 at 1.6 m: card", "90 at 1.1 m: card", "90 at 1.6 m: card"]
RIDE TO BARROW: 1 FAILED
```
