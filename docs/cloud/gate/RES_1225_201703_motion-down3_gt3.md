# Result 1225_201703_motion-down3_gt3 (final, 20:31 UTC, by GT3)
- branch: claude/prod-motion-getting-down @ f32b58fe7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All answered.** test_ride_pose 63 of 63, test_mount_saved_e2e green, test_getting_down 7 of 8.

**The one red row, STILL, is the test's direction, not the descent (measured).** The test turns the camera to `-PI/2` as "away from her ... he is at +x", but he comes down at -x: he stands at x 15.24, she at x 16.24. So forward sends him into her. With a copy of the test on the same commit:
- forward held on for 200 ticks more, camera at -PI/2: `move_dir` stays (0, 0, 0), he stays at 0.02 m; `down_u` 0.00, `mount_active` false, so the descent has let go of him.
- then the camera at +PI/2, nothing else changed: `move_dir` (-1, 0, 0), 1.62 m after 40 ticks, 3.49 after 80, 7.18 after 160.

`cam_yaw = PI * 0.5` in that test asks what the row means. Not tried: whether 80 ticks are then enough for the row's 0.3 m (the near foot leaves the iron only at tick 42).

test_getting_down:
    [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
    [PASS] CLOTH :: three bodies lie under him and behind him -- 3, 0.16 m from his seat, 1.72 m from her feet at most
    [PASS] FEET :: he stands still: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 42
    [PASS] FEET :: his hips do not jump -- longest step 0.067 m
    [PASS] PLANT :: a foot beside the iron is seen -- 1.21 m
    [PASS] FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 42
    [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m and 0.000 rad before, 0.02 m after
    [PASS] ELSE :: no room beside her: he comes down where there is, and stands free -- , plain true, at (0.0, 0.000176, -2.099998)

test_mount_saved_e2e, SAVE:
    [PASS] SAVE :: up: he is half way -- 0.43
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: up: the journey goes on
    [PASS] SAVE :: up: he is in the saddle or beside her, whole -- rides true, 0.81 m from her
    [PASS] SAVE :: up: and goes where he wants -- rides true, [0.0, 3.81, 13.16] m; held false, input true
    [PASS] SAVE :: down: he is half way -- 0.64
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: down: the journey goes on
    [PASS] SAVE :: down: he is in the saddle or beside her, whole -- rides false, 1.00 m from her
    [PASS] SAVE :: down: and goes where he wants -- rides false, [5.66, 5.56, 5.52] m; held false, input true

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_getting_down, test_mount_saved_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_getting_down | **red** | 126 | 4.2 | 1 |
| test_mount_saved_e2e | PASS | 298 | 4.7 | 1 |
| test_ride_pose | PASS | 48 | 3.1 | 1 |

test_getting_down:
```
  [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m and 0.000 rad before, 0.02 m after
```
