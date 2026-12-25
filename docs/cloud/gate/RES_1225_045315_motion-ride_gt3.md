# Result 1225_045315_motion-ride_gt3 (part, 2 to come, 05:33 UTC, by GT3)
- branch: claude/prod-motion-ride @ 6c3ea6d11; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_valley_saddle, test_we_horse_keys.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_valley_mounts: 107 of 112. Four of the five are one thing, and it is the test's clock, not the ride.** (An earlier wording here said she turns off her line and goes to the water: WRONG, I had it from the numbers and then looked.) Her track is printed now (probe_track.run2): from (9, 56) to (-107, 123) she keeps the heading of -60 degrees to the degree, no swerve, at the trot 6.4 m/s and then a clean gallop of 10.8 m/s, and stops at the river after 136 m, which is just the "136 m clear" the test had measured. She has simply used up the whole run before the test looks: it counts `_frames(240)`, twice, for four seconds each, and on a full box more ticks of the game go by in a frame (8 m between two prints of 15 frames, where 2.7 belong to a quarter of a second at the gallop). Once she stands, the rows for gallop, stamina, boom and "carried at her speed" are red. The mend: wait by game time or by distance, or run it with `--fixed-fps 60`.

The fifth is PERF, 177 us of 100 on a full box, 117 alone on 4d04747b0.

test_valley_saddle: superseded, runs on 2860be850 (RES_1225_052629_motion-ride_gt3.md), and test_valley_mounts there both ways, as it is and with --fixed-fps 60.

1 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: probe_track.run2, test_valley_mounts

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| probe_track.run2 | PASS | 89 | 4.1 | 2 |
| test_n_horse_e2e | **killed (memory?)** | 347 | 4.4 | 2 |
| test_valley_mounts | **red** | 375 | 4.6 | 2 |

test_n_horse_e2e:
```

test_n_horse_e2e: a horse kept
region settlement hamlet_1 "Draunbrook" at (280, -520): grain, green round green, 21 buildings, clanfolk, mixed_forest
region settlement hamlet_2 "Ithenholt" at (-220, 640): fish, street round well_square, 21 buildings, clanfolk, karst
region settlement hamlet_3 "Fenothas" at (-540, 240): timber, cross round timber_yard, 132 buildings, clanfolk, mixed_forest
  [PASS] HK09 :: the journey begins in the season he chose -- autumn
  [PASS] HK01 :: Maud sells the mare, and her card says how she is fed and shod -- Harrow's Stable | Maud Harrow, stablemaster | Harrow's Stable. Mind where you step. In town she eats from a stall or your own grain; out on the grass she costs you nothing. | Bramble | well fed | Shoes | sound | Harrow's Stable | She's yours, then. Treat her kindly and she'll carry you anywhere a ro
  [PASS] HK02 :: three nights in the stall stand on the slate and are settled when she is led out -- owed 6, paid 6, 'Saddled and waiting. Off you go. Maud wipes the slate with her sleeve. "6 coppers. Square."'
  [PASS] HK03 :: out on the grass she costs nothing -- (-6.0, 2.703125, 38.0) { "fed": true, "grain": 0, "coin": 0, "by": "grass", "home": false, "said": "" } { "belly": 100, "shoes": 20000, "owed": 0, "day": 36203, "fed": 36197, "told": 0, "nag": -1 }
  [PASS] HK04 :: in town a measure of his grain feeds her three days, then a stall boy for two coppers, and he is told -- { "fed": true, "grain": 0, "coin": 0, "by": "grain", "home": false, "said": "" } then { "fed": true, "grain": 0, "coin": 2, "by": "boy", "home": false, "said": "" }
  [PASS] HK05 :: hungry: the prompt and she herself say so, and she trots slower -- '[@interact] Mount Bramble (hungry)' / 'Bramble is hungry. She paws the ground and will not hurry.', trot 6.29 -> 5.34 m/s
  [PASS] HK06 :: a word first, a day later she is in her own stall -- { "belly": 0, "shoes": 19984, "owed": 0, "day": 36209, "fed": 0, "told": 0, "nag": 36209 }, stabled
```

test_valley_mounts:
```
  [FAIL] RIDE :: sprint held gallops — 0.00 m/s halt refusal { &"water": 57 }
  [FAIL] RIDE :: the gallop drains her stamina — 100.0 -> 100.0
  [FAIL] RIDE :: the boom and FOV grow with the gait — boom 5.60 -> 5.12, fov +0.5
  [FAIL] RIDE :: the rider is carried at her speed (what the wildlife reads) — sneak
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 177.1 us, idle 10.4 us, live average 310.6 us
```
