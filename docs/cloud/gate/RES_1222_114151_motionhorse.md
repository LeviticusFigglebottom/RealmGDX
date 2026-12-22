# Result 1222_114151_motionhorse
- branch: claude/prod-motion-horse @ d962f0f04012f927afaa82b8981e29b721e4006b; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores
- your newer REQ_1222_122342_motionhorse (8f7dca1b) is running now

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | PASS 37/37 | 5 | |
| test_horse_ride | **FAIL 39/40** | 7 | SLOPE |
| test_ride_roads | **FAIL 7/10** | 873 | direct (not a row in run_godot_headless_ci.ps1); ROADS seeds 1-3 |
| test_valley_mounts | 99/100: PERF only (timing) | 127 | ridden 101.1 us vs < 100: number, not a verdict, on a loaded box |
| test_walk_smooth | **FAIL 284/286** horse@144 | 740 | same as on cloud-ct-work 7e1c3003 (deterministic: identical counts) |

```
test_horse_ride  [FAIL] SLOPE :: refuses a 50 degree face (cannot climb > max slope) — x 9.97, highest 0.81 m, refusals { &"slope": 54 }
test_ride_roads  [FAIL] ROADS seed 1 -- 300 ways, 25656 m ridden, 9 stops of more than 2 s, 2 ways not ended
                 [FAIL] ROADS seed 2 -- 186 ways, 20560 m ridden, 3 stops of more than 2 s, 0 ways not ended
                 [FAIL] ROADS seed 3 -- 172 ways, 19237 m ridden, 1 stops of more than 2 s, 0 ways not ended
test_walk_smooth [FAIL] horse@144 horse blips -- forward blips 657, backward steps 0, pops 190, worst jump 0.093 m
                 [FAIL] horse@144 rider blips -- forward blips 657, backward steps 0, pops 149, worst jump 0.100 m
```
- horse_ride SLOPE: the horse refuses the slope 54 times, yet reaches x 9.97 and 0.81 m up: the check's expectation of where it should stop does not hold (test_horse_ride passed 40/40 on prod-weapons eae0daab and on fix-prop-solids lines).
- horse@144: inherited (also red on claude/cloud-ct-work 7e1c3003 and fix-prop-solids 5fa4af11; green on prod-motion-ticks-2 a2e6f857 and prod-motion-roads).
- ride_roads stops > 2 s: headless under load; a stop counted in game time is a real stop, so these are findings, but compare with a quiet run before chasing 1-3 stops.

- SCRIPT ERROR: 0; engine orphans: none reported
