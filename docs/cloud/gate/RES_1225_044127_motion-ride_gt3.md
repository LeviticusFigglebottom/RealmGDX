# Result 1225_044127_motion-ride_gt3 (part, 1 to come, 05:10 UTC, by GT3)
- branch: claude/prod-motion-ride @ 35658503d; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_we_horse_unit.** Whoever takes one of these: name it in your RES file, and it leaves this list.

test_valley_saddle, test_valley_mounts, test_we_horse_keys, test_n_horse_e2e: superseded by 6c3ea6d11, answered in RES_1225_045315_motion-ride_gt3.md. test_dismount_hillside ran on 35658503d; test_saddle_fight, test_ride_beats_running and test_we_horse_unit run on 6c3ea6d11 (which holds 35658503d).

**test_ride_beats_running: GREEN,** and with it the row that was red on a206c197 (5.7 m off the road at (487, 280)): 1986 m in 206 s (9.6 m/s) against 394 s on foot, never held, at most 2.8 m off the road.

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_ride_beats_running

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | PASS | 56 | 2.9 | 2 |
| test_ride_beats_running | PASS | 758 | 4.4 | 2 |
| test_saddle_fight | PASS | 87 | 2.8 | 1 |
