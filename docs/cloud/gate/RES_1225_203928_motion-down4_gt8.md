# Result 1225_203928_motion-down4_gt8 (final, 21:02 UTC, by GT8)
- branch: claude/prod-motion-getting-down@2a08af3e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 160 | 0 | 0 |
| test_getting_down | PASS | 0 | 186 | 0 | 1 |
| test_getting_on | PASS | 0 | 168 | 0 | 1 |
| test_n_horse_e2e | PASS | 0 | 353 | 0 | 1 |
| test_ride_pose | PASS | 0 | 49 | 0 | 1 |
| test_valley_mounts | **FAIL** | 1 | 302 | 0 | 2 |

**test_every_script_loads** (rc=0, 160 s)
```
```

**test_getting_down** (rc=0, 186 s)
```
```

**test_getting_on** (rc=0, 168 s)
```
```

**test_n_horse_e2e** (rc=0, 353 s)
```
test_n_horse_e2e: 13 passed, 0 failed
```

**test_ride_pose** (rc=0, 49 s)
```
SUMMARY 63/63
```

**test_valley_mounts** (rc=1, 302 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 193.6 us, idle 6.5 us, live average 225.3 us
SUMMARY 111/112
(tail)
region settlement hamlet_1 "Fenunmere" at (-320, -520): grain, green round green, 13 buildings, fenfolk, mixed_forest
region settlement hamlet_2 "Evilmund" at (620, -280): timber, street round timber_yard, 25 buildings, clanfolk, deepwood
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 68.2 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 2829 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**Taken by GT8, 20:41 UTC: test_getting_down, test_valley_mounts, test_every_script_loads, test_ride_pose, test_getting_on, test_n_horse_e2e.** What is not named here is not mine.

**All green so far; test_valley_mounts 111 of 112, only PERF on a full box (no judgement). The horse starts again with forward held (1.63 m; 0.05 m on 70b9dff0).** STILL and FEET rows of test_getting_down, SOUND and SWING rows of test_valley_mounts:
```
  [PASS] FEET :: he stands still: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 42
  [PASS] FEET :: his hips do not jump -- longest step 0.067 m
  [PASS] FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 42
  [PASS] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m and 0.000 rad before, 0.42 m after
  [PASS] SWING :: tp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: tp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.109
  [PASS] SWING :: fp: mounted while she faces him, view and body end on her heading — view 3.14 -> 0.00 rad off, body 0.00
  [PASS] SWING :: fp: and turn softly, no frame more than 0.15 rad — view 0.051 rad in a frame, hips 0.232
  [PASS] SWING :: forward held meanwhile rides her on the way she faces — she turned 0.00 rad at most and went 1.63 m
  [PASS] SWING :: the mouse turns the view meanwhile, and from then on it is his — by hand 0.168 rad, afterwards 0.0000
  [PASS] SWING :: a blow ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: getting off ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: an open page ends the turn where it is — afterwards 0.0000 rad
  [PASS] SWING :: and closing the page does not start it again
  [PASS] SWING :: Reduce Camera Motion: the view is on her heading at once
  [PASS] SWING :: planted: a view that jumps is over the measure — 3.14 rad
  [PASS] SOUND :: Bramble has her voice
  [PASS] SOUND :: the ride before played her hooves and her first-mount neigh — 127 hoofbeats, greeted true
  [PASS] SOUND :: at the walk: hoofbeats and no dust — walk, 17 hoofbeats
  [PASS] SOUND :: galloping: hoofbeats by the ground under her, each a cue on disk, through the audio bridge — gallop, kinds ["turf"], 65 bridge events
  [PASS] SOUND :: she breathes with the gallop, once a stride — 8 breaths in 7.8 strides; she slowed in 31 of 360 ticks
  [PASS] SOUND :: dust at the gallop on dry ground — 16 puffs, 184 cubes alive
  [PASS] SOUND :: in the rain: the hooves still sound, no dust — 38 hoofbeats, 0 puffs
  [PASS] SOUND :: whistled for, she neighs from where she is
  [PASS] SOUND :: the first mount of a session is greeted, a second is not
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 193.6 us, idle 6.5 us, live average 225.3 us
  [PASS] PERF :: posing her whole body (37 joints, four legs solved to the ground) costs under 0.4 ms a tick — 99 us
  [PASS] PERF :: the horse is one MeshInstance3D of one surface, with her tack or without (one draw call, plus its shadow)
SUMMARY 111/112
```

**test_n_horse_e2e green too: all six have run.**

