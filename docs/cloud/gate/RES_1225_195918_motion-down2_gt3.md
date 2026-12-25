# Result 1225_195918_motion-down2_gt3 (part, 5 to come, 20:15 UTC, by GT3)
- branch: claude/prod-motion-getting-down @ dfeb680b1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_getting_on, test_horse_river, test_n_horse_e2e, test_valley_mounts, test_valley_saddle.** Whoever takes one of these: name it in your RES file, and it leaves this list.

4 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_getting_down, test_mount_saved_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | PASS | 37 | 2.9 | 2 |
| test_every_script_loads | PASS | 128 | 3.0 | 1 |
| test_getting_down | **red** | 195 | 4.2 | 2 |
| test_mount_saved_e2e | **red** | 323 | 4.7 | 2 |
| test_ride_pose | PASS | 44 | 3.1 | 1 |
| test_saddle_fight | PASS | 78 | 3.1 | 2 |

test_getting_down:
```
  [FAIL] CLOTH :: three bodies lie under him and behind him -- 3, 0.16 m from his seat, 1.72 m from her feet at most
  [FAIL] FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 3
  [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m before, 0.02 m after
```

test_mount_saved_e2e:
```
  [FAIL] SAVE :: up: and goes where he wants -- 0.01 m
```
