# Result 1225_055452_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ 676d4ca4; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 05:55 UTC: test_valley_mounts, test_horse_river_country.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_mounts | 676d4ca4 | **FAIL** rc=7 | 422 | 4.7 | 0 |
| test_horse_river_country | 676d4ca4 | pass | 241 | 4.8 | 0 |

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
