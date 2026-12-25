# Result 1225_045315_motion-ride_gt3 (part, 1 to come, 05:45 UTC, by GT3)
- branch: claude/prod-motion-ride @ 6c3ea6d11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_n_horse_e2e.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_valley_mounts: 107 of 112. Four of the five are one thing, and it is the test's clock, not the ride.** (An earlier wording here said she turns off her line and goes to the water: WRONG, I had it from the numbers and then looked.) Her track is printed now (probe_track.run2): from (9, 56) to (-107, 123) she keeps the heading of -60 degrees to the degree, no swerve, at the trot 6.4 m/s and then a clean gallop of 10.8 m/s, and stops at the river after 136 m, which is just the "136 m clear" the test had measured. She has simply used up the whole run before the test looks: it counts `_frames(240)`, twice, for four seconds each, and on a full box more ticks of the game go by in a frame (8 m between two prints of 15 frames, where 2.7 belong to a quarter of a second at the gallop). Once she stands, the rows for gallop, stamina, boom and "carried at her speed" are red. The mend: wait by game time or by distance, or run it with `--fixed-fps 60`.

The fifth is PERF, 177 us of 100 on a full box, 117 alone on 4d04747b0.

test_valley_saddle: superseded, runs on 2860be850 (RES_1225_052629_motion-ride_gt3.md), and test_valley_mounts there both ways, as it is and with --fixed-fps 60.

test_n_horse_e2e: killed for memory on 6c3ea6d11, no verdict; runs again on 2860be850.

test_we_horse_keys: 28 of 30 on 6c3ea6d11, the two old HOLLOW rows.

**What is still to come here runs on c735d44ed, the newest of the branch** (test_whistle_town, test_valley_saddle, test_valley_mounts with --fixed-fps 60, test_n_horse_e2e).

2 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: probe_track.run2, test_valley_mounts, test_valley_saddle, test_we_horse_keys

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_track.run2 | PASS | 89 | 4.1 | 2 |
| test_valley_mounts | **red** | 375 | 4.6 | 2 |
| test_valley_saddle | PASS | 582 | 4.6 | 2 |
| test_we_horse_keys | **red** | 527 | 4.4 | 1 |

test_valley_mounts:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 57 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.12, fov +0.5
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.1 us, idle 10.4 us, live average 310.6 us
```

test_we_horse_keys:
```
  [FAIL] HOLLOW :: in the hollow the key hunts, and says the licence covers it -- [@interact] Read the tracks in Stag Hollow (your licence covers it)
  [FAIL] HOLLOW :: a deer falls to him, and it is no deed -- 0 pieces, deeds 1 -> 1
```
