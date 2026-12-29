# Result 1229_153950_perf-horse_gt8 (3 answered, 9 to come, 29 December 16:03 UTC, by GT8)
- branch: claude/prod-perf-r29@2aa7ad6b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_riding_growers. Waiting: test_audio_bank, test_band_view_asks, test_horse_ride, test_horse_river_country, test_houses_ahead, test_mix_desk, test_stand_tick, test_valley_mounts.

Taken whole by GT8, 15:50 UTC. Run on 2aa7ad6b, the branch's newest commit, not on e8f53dfd: between the two only horse_body.gd changed in the game (it goes back to the motion lane's).

The PLANTED rows are runs with the planted fault: there a FAIL is the right answer (ST2 and RG2 must be red), a PASS would be the finding.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| PLANTED_riding_growers | PASS | 0 | 163 | 0 | 0 |
| PLANTED_stand_tick | **FAIL** | 3 | 48 | 0 | 0 |
| test_horse_asks | PASS | 0 | 41 | 0 | 0 |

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

**test_horse_asks** (rc=0, 41 s)
```
```
