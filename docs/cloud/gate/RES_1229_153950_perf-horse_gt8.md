# Result 1229_153950_perf-horse_gt8 (final, 29 December 16:52 UTC, by GT8)
- branch: claude/prod-perf-r29@2aa7ad6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8. Run on 2aa7ad6b, the branch's newest commit, not on e8f53dfd: between the two only horse_body.gd changed in the game (it goes back to the motion lane's).

The PLANTED rows are runs with the planted fault: there a FAIL is the right answer, a PASS is a finding. test_stand_tick's plant bites (ST2, ST3).

**test_riding_growers: RG2 comes out by chance on this box, and its plant does not bite here.** Four runs, 4 cores, others beside; the PROBE rows are a scratch copy with nothing but counters added:

| run | RG2, while he rides, 12 s | verdict |
|---|---|---|
| test | at most 0 at once, 0 kinds | red (it asks for 1 or 2) |
| probe | at most 3 at once, 3 kinds | red |
| test, planted | at most 1 at once, 1 kind | green, should be red |
| probe, planted | at most 1 at once, 1 kind | green, should be red |

As soon as he stands, 4 grow at once and 76 to 97 kinds are begun in 12 s. So on the ride 0 to 3 kinds are begun in all: too few for RG2 to say anything about the cap of 2, or for the plant to show.
Measured: `_short` and `_all_held` are true in no frame of the watch, so it is not the "ground first" branch of `most`. Not measured, only read in the code: the cap binds only kinds farther than load_m + HOLD_MORE_M, so the 3 at once may be nearer ones that his circle brought in and need not be a fault of the game; and `_want_ahead` runs only with `_ground_whole` and returns early while a nearer kind is unfinished, which may be why so few are asked for.
Proposal: count only the kinds beyond that distance, and demand first that at least 3 of them wait while he rides.

**test_valley_mounts, two runs here and two on fed5ee5cde, all with others beside: here two different rows, each red once.** PERF, a ridden horse tick: 108.4 us at first (red), 54.0 us in the second run (green); fed5ee5cde 46.1 and 52.1 us. So the first figure was the box's load, and horse_body.gd going back costs nothing that shows here. SOUND, "she breathes with the gallop, once a stride": red in the second run, 7 breaths in 7.8 strides where the row wants at least 8 breaths (green in the first run and twice on fed5ee5cde; GT3 saw the same 7 on dfeb680b1 on 25 December). All four runs have the same 7.8 strides and 31 slowed ticks, only the breaths go 8, 7, 8, 8: 7.8 strides against a floor of 8 breaths leaves the row no room.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| AGAIN_test_valley_mounts | **FAIL** | 1 | 226 | 0 | 2 |
| FED5EE5C_test_valley_mounts | PASS | 0 | 232 | 0 | 2 |
| PLANTED_riding_growers | PASS | 0 | 163 | 0 | 0 |
| PLANTED_stand_tick | **FAIL** | 3 | 48 | 0 | 0 |
| PROBE_PLANT_riding_growers | PASS | 0 | 137 | 0 | 0 |
| PROBE_riding_growers | **FAIL** | 1 | 115 | 0 | 0 |
| test_audio_bank | PASS | 0 | 51 | 0 | 0 |
| test_band_view_asks | PASS | 0 | 38 | 0 | 0 |
| test_horse_asks | PASS | 0 | 41 | 0 | 0 |
| test_horse_ride | PASS | 0 | 48 | 0 | 1 |
| test_horse_river_country | PASS | 0 | 152 | 0 | 1 |
| test_houses_ahead | PASS | 0 | 168 | 0 | 0 |
| test_mix_desk | PASS | 0 | 72 | 0 | 0 |
| test_riding_growers | **FAIL** | 1 | 128 | 0 | 0 |
| test_stand_tick | PASS | 0 | 43 | 0 | 0 |
| test_valley_mounts | **FAIL** | 1 | 242 | 0 | 2 |

**AGAIN_test_valley_mounts** (rc=1, 226 s)
```
  [FAIL] SOUND :: she breathes with the gallop, once a stride — 7 breaths in 7.8 strides; she slowed in 31 of 360 ticks
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 67.0 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**FED5EE5C_test_valley_mounts** (rc=0, 232 s)
```
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 112/112
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**PLANTED_riding_growers** (rc=0, 163 s)
```
SUMMARY PASS
```

**PLANTED_stand_tick** (rc=3, 48 s)
```
FAIL ST2 behind his back at 30 m: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST2 a mile off: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST3 turned to: posed in that frame, 0.0691 rad from the one posed all along
STAND TICK: FAIL (3)
(tail)
ok   ST1 beside him: posed in 240 of 240 frames, in 0 of them a bone stood otherwise
FAIL ST2 behind his back at 30 m: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST2 a mile off: posed 0 times in ten seconds, 10.0000 s of his time lost
FAIL ST3 turned to: posed in that frame, 0.0691 rad from the one posed all along
ok   ST4 the levy's 10 men beside him: posed in 240 of 240 frames, otherwise 0 times
STAND TICK: FAIL (3)
```

**PROBE_PLANT_riding_growers** (rc=0, 137 s)
```
SUMMARY PASS
```

**PROBE_riding_growers** (rc=1, 115 s)
```
FAIL RG2 what lies ahead, while he rides  [at most 3 at once, 3 kinds in 12 s]
SUMMARY 1 FAILED
(tail)
PROBE 12000 ms: 1736 frames, _short in 0, _all_held in 0
FAIL RG2 what lies ahead, while he rides  [at most 3 at once, 3 kinds in 12 s]
PROBE 2500 ms: 363 frames, _short in 0, _all_held in 0
PROBE 12000 ms: 1635 frames, _short in 0, _all_held in 0
PASS RG3 and while he stands  [at most 4 at once, 76 kinds in 12 s]
SUMMARY 1 FAILED
```

**test_audio_bank** (rc=0, 51 s)
```
AUDIO_BANK_TESTS: passed=126 failed=0 digest=d12aed0bc850e906287abd3c2fae4b75fc3f9d7dae8373a27e240659d046ff98
```

**test_band_view_asks** (rc=0, 38 s)
```
BAND VIEW ASKS: 10 passed, 0 failed
```

**test_horse_asks** (rc=0, 41 s)
```
```

**test_horse_ride** (rc=0, 48 s)
```
  [PASS] ORPHANS :: no orphan nodes — orphans=0
SUMMARY 96/96
```

**test_horse_river_country** (rc=0, 152 s)
```
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_houses_ahead** (rc=0, 168 s)
```
SUMMARY PASS
```

**test_mix_desk** (rc=0, 72 s)
```
```

**test_riding_growers** (rc=1, 128 s)
```
FAIL RG2 what lies ahead, while he rides  [at most 0 at once, 0 kinds in 12 s]
SUMMARY 1 FAILED
(tail)
region settlement hamlet_10 "Gwynuwyn" at (2280, -1780): grain, green round green, 26 buildings, fjordfolk, temperate_meadow
PASS the country has its great place  [Galormar]
PASS RG1 near him, while he rides  [4 at once of 4 kinds, all there after 3.9 s: true]
FAIL RG2 what lies ahead, while he rides  [at most 0 at once, 0 kinds in 12 s]
PASS RG3 and while he stands  [at most 4 at once, 93 kinds in 12 s]
SUMMARY 1 FAILED
```

**test_stand_tick** (rc=0, 43 s)
```
```

**test_valley_mounts** (rc=1, 242 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 108.4 us, idle 1.5 us, live average 100.7 us
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
(tail)
region settlement hamlet_3 "Belofell" at (100, -720): fish, strand round well_square, 29 buildings, clanfolk, fen
  [PASS] SAVE :: a quick save with her stabled loads back stabled —  { "owned": true, "horse_id": "bramble", "name": "Bramble", "state": "stabled", "pos": (18.79456, 2.25, 44.57004), "stamina": 68.2 }
  [PASS] ORPHANS :: no orphan nodes after both valleys are freed — orphans=0
SUMMARY 111/112
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```
