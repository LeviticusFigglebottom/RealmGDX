# Result 1224_224715_motion-ride_gt3 (part, 1 to come, 22:51 UTC, by GT3)
- branch: claude/prod-motion-ride @ 5d8cfc3be; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_every_script_loads: not run: green on 67e29b01; three scripts changed since (melee_contact.gd, saddle_fight.gd, rig_animator.gd), and the three suites here load them all.

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_ride_pose | PASS | 9 | 0.3 | 2 |
| test_saddle_fight | PASS | 92 | 2.3 | 2 |
