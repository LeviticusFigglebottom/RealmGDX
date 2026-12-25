# Result 1225_055452_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 676d4ca4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT10, 05:55 UTC: test_valley_mounts, test_horse_river_country.** What is not named here is free.

**test_horse_river_country is green. test_valley_mounts 105 of 112, and the four RIDE rows are the test's clock once more; the new track shows it word for word:**
```
ride  60: (-78.1, 106.4) 10.8 m/s gallop, 0 degrees off his way
ride 120: (-103.7, 121.2) 10.8 m/s gallop, 0 degrees off his way
ride 150: (-107.1, 123.2) 0.0 m/s halt, 0 degrees off his way water
```
She trots, canters and gallops at 10.8 m/s, never off his way, and stands before the river at the end of the measured stretch well before frame 240, when the rows look. The two SWING rows (0.157 and 0.163 rad in a frame, 0.15 allowed) and PERF (271.9 us beside other games) go by the length of a frame too. The suite runs again with --fixed-fps 60 (row `fixed_fps_60`); on c735d44e that gave 111 of 112, with only PERF red (GT3).

**With --fixed-fps 60 it is 111 of 112:** the RIDE and SWING rows are all green. Left red:
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.9 us, idle 10.4 us, live average 287.9 us
```
That is a time, measured beside other games.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_mounts | 676d4ca4 | **FAIL** rc=7 | 422 | 4.7 | 0 |
| test_horse_river_country | 676d4ca4 | pass | 241 | 4.8 | 0 |
| test_valley_mounts (fixed_fps_60) | 676d4ca4 | **FAIL** rc=1 | 293 | 4.8 | 0 |

**test_valley_mounts** @ 676d4ca4 (rc=7, 422 s)
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 235 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.00, fov +0.0
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.157 rad in a frame, hips 0.175
  [FAIL] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.163 rad in a frame, hips 0.146
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 271.9 us, idle 14.2 us, live average 429.0 us
SUMMARY 105/112
```

**test_valley_mounts (fixed_fps_60)** @ 676d4ca4 (rc=1, 293 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.9 us, idle 10.4 us, live average 287.9 us
SUMMARY 111/112
```
