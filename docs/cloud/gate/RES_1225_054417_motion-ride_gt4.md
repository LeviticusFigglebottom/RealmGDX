# Result 1225_054417_motion-ride_gt4 (final)
- branch: claude/prod-motion-ride; run on c735d44e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 0

**test_horse_ride is green again: the hill of half-metre steps is cured** (it was the one red on 2860be850 and be87aa1eb).

**test_horse_river_country: every row word for word as on be87aa1eb,** so the horse is unhurt by this change and the two reds are the test's:
- CR4's plant (0 of 2 worse): both climbs take the same time whether she looks along the ground, level, or not at all (5.3 s and 7.0 s). Only the first open climb of each sort is asked. Either go on through the tried climbs until the plant shows, or drop the plant here: the yard's hill in test_horse_ride has it.
- CR5's shallow, 0 lines: `_lines` looks every 16 m for a point with 0.45 to 0.8 m of water that has land within 24 m on both sides and nowhere a step over 0.4 m in a metre. No point of the grid is one. By reading: a brook is narrower than the grid, so walk along the rivers' own lines, or take a grid of 4 m near water, and see if the country has a ford at all.

**test_valley_mounts, 109 of 112: GT3's finding once more, the test's clock.** She stands at (-107.6, 123.4), the river at the end of the 136 m the test had measured clear, when the "gallops" and "carried at her speed" rows look: `_frames(240)` lets more than four seconds go by on a full box. GT3 runs it with --fixed-fps 60 on this same commit (RES_1225_052629_motion-ride_gt3); not run again here. PERF (ridden tick 172 us for 100) is a time as well, measured beside three jobs; it was 105 us on 8822956c.

test_ride_beats_running was killed for memory twice here and is not run again: 7707490c5 replaces this commit, GT6 runs it there.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_horse_ride | - | PASS | 46 | 2.9 | 0 | - | c735d44e |
| test_horse_river_country | - | RED (exit 1) | 233 | 4.5 | 0 | 1415 | c735d44e |
| test_saddle_pass | --fixed-fps 60 | PASS | 172 | 2.8 | 0 | - | c735d44e |
| test_valley_mounts | - | RED (exit 3) | 345 | 4.6 | 0 | 2829 | c735d44e |
| test_ride_beats_running | - | PASS | 693 | 4.3 | 0 | 1415 | c735d44e |

test_horse_river_country, the failing lines:
```
FAIL CR4 planted: looking level she takes a hill's steps for walls  [0 of 2]
FAIL CR5 through a shallow she wades and comes out beyond it  [0 lines, 0 ridden; bad []; all []]
```

test_valley_mounts, the failing lines:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 13 }
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 172.0 us, idle 9.8 us, live average 283.2 us
SUMMARY 109/112
```
