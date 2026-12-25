# Result 1225_045315_motion-ride_gt3 (part, 3 to come, 05:25 UTC, by GT3)
- branch: claude/prod-motion-ride @ 6c3ea6d11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_n_horse_e2e, test_valley_saddle, test_we_horse_keys.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_valley_mounts: 107 of 112. Four of the five are one thing, and it is the ride's: she leaves a clear line and ends at the water.** The test chooses the very heading of 4d04747b0, "300 degrees, 136 m clear" (dry and unblocked, asked step by step), and there she galloped at 9.6 m/s, refusal { }. Here she trots off at 6.4 m/s (3.8 there), and four seconds of sprint later she is at a halt, 0.00 m/s, `refusal { water: 57 }`. In eight seconds she can have made some 60 m of the 136, so the water was not on her line: she has turned off it. New since then is that she goes round a thing in her way by herself; it looks as if that turn does not ask for water on the side it takes, or does not come back to the line he holds. The rows for stamina, boom and "carried at her speed" fail because she stands. (By the numbers; her track is not printed. test_ride_beats_running and test_saddle_fight are green on the same game.)

The fifth is PERF, 177 us of 100 on a full box, 117 alone on 4d04747b0.

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: probe_track.run2, test_valley_mounts

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_track.run2 | PASS | 89 | 4.1 | 2 |
| test_valley_mounts | **red** | 375 | 4.6 | 2 |

test_valley_mounts:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 57 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.12, fov +0.5
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.1 us, idle 10.4 us, live average 310.6 us
```
