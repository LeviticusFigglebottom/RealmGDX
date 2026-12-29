# Result 1229_153950_perf-horse_gt8 (10 answered, 4 to come, 29 December 16:26 UTC, by GT8)
- branch: claude/prod-perf-r29@2aa7ad6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_horse_river_country. Waiting: test_houses_ahead, test_mix_desk, test_valley_mounts.

Taken whole by GT8, 15:50 UTC. Run on 2aa7ad6b, the branch's newest commit, not on e8f53dfd: between the two only horse_body.gd changed in the game (it goes back to the motion lane's).

The PLANTED rows are runs with the planted fault: there a FAIL is the right answer (ST2 and RG2 must be red), a PASS would be the finding.

**test_riding_growers proves nothing about RG2 on this box, and its plant does not bite here.** Four runs (4 cores, others beside): with the plant RG2 PASSES both times (at most 1 grower at once, 1 kind begun in 12 s, so "as many as standing" is never reached); without the plant see the rows below. As soon as he stands, 4 grow at once and 76 to 97 kinds are begun in 12 s. So while he rides hardly any kind ahead is ASKED for here; the cap of 2 is never what holds it back.
What I looked at: a scratch copy of the test (rows PROBE_*, only counters added) says `_short` true in 0 of 1740 frames and `_all_held` in 0, so it is not the "ground first" branch of `most`. Not measured, a place to look: `_want_ahead` is only called with `_ground_whole`, and returns early while a nearer kind is unfinished.
The test needs a row that at least 3 kinds were waiting ahead while he rode; without it RG2 says nothing.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| PLANTED_riding_growers | PASS | 0 | 163 | 0 | 0 |
| PLANTED_stand_tick | **FAIL** | 3 | 48 | 0 | 0 |
| PROBE_PLANT_riding_growers | PASS | 0 | 137 | 0 | 0 |
| PROBE_riding_growers | **FAIL** | 1 | 115 | 0 | 0 |
| test_audio_bank | PASS | 0 | 51 | 0 | 0 |
| test_band_view_asks | PASS | 0 | 38 | 0 | 0 |
| test_horse_asks | PASS | 0 | 41 | 0 | 0 |
| test_horse_ride | PASS | 0 | 48 | 0 | 1 |
| test_riding_growers | **FAIL** | 1 | 128 | 0 | 0 |
| test_stand_tick | PASS | 0 | 43 | 0 | 0 |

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
