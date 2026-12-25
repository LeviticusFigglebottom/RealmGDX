# Result 1225_181207_motion-mount7_gt3 (part, 1 to come, 18:25 UTC, by GT3)
- branch: claude/prod-motion-mount @ 84babe9a5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_ride_pose: 53 of 53.** MOUNT and DISMOUNT whole:
    [PASS] MOUNT :: both hands are on the saddle until he is over it — 76 readings, 0.102 m off at the worst: l at 0.38, (0.198698, -0.421552, 0.268166)
    [PASS] MOUNT :: the climb starts where the hips stood beside her — 0.000 m
    [PASS] MOUNT :: the hips never jump: at most 5.4 m/s, and no tick's step differs from the last by 2 cm — largest step 0.058 m, largest change 0.007 m
    [PASS] MOUNT :: the hips rise over the seat on the way — peak 1.92 seat 1.75
    [PASS] MOUNT :: mount_start and mount_seated are emitted — [&"mount_start", &"mount_seated"]
    [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.27 m before the hip, 0.27 before
    [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 46 ticks, 0.077 m off at the worst
    [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
    [PASS] DISMOUNT :: the descent starts in the saddle — 0.012 m
    [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.063 m, largest change 0.009 m
    [PASS] DISMOUNT :: it ends standing beside her — hips 0.81 m over the feet (standing 0.84)
    [PASS] DISMOUNT :: dismount_start and dismount_land are emitted

4 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_getting_on

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_cloak_falls | PASS | 43 | 2.9 | 2 |
| test_getting_on | PASS | 196 | 4.4 | 2 |
| test_ride_pose | PASS | 41 | 3.1 | 1 |
| test_saddle_fight | PASS | 72 | 3.1 | 2 |
