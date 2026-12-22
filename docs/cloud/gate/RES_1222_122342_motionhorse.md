# Result 1222_122342_motionhorse
- branch: claude/prod-motion-horse @ 8f7dca1bf857a2a0b18ebb89d827001d2a7b2179; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3 jobs + a niced measurement on 4 cores

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | PASS 37/37 | 4 | |
| test_horse_ride | PASS 40/40 | 4 | SLOPE fixed |
| test_ride_roads | **FAIL 12/15** | 772 | direct (not a row in run_godot_headless_ci.ps1) |
| test_valley_mounts | PASS 100/100 | 134 | PERF passes this time |

```
[FAIL] ROADS seed 1 -- 202 ways, 18163 m ridden, 12 stops of more than 2 s, 0 ways not ended; the rider steered round something at 9 places: [(108.4, 17.6), (-796.8, -154.5), (-483.1, 41.2), (-475.0, 43.3), (-459.6, 43.9), (-471.4, 43.3), (-480.4, 42.6), (-631.5, 127.9), (-760.0, -1.5)]
[FAIL] ROADS seed 2 -- 168 ways, 19100 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
[FAIL] ROADS seed 3 -- 150 ways, 17173 m ridden, 4 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-255.0, 836.0), (-100.9, 638.9)]
```
- (108.4, 17.6) is in all three seeds: something fixed near the start blocks the road (a seed-independent prop or the stable?). Seed 1 has a cluster round (-470, 43).
- "ways not ended" went 2 -> 0 since d962f0f0; stops went 9/3/1 -> 12/5/4 (more ways ridden is not the reason: fewer ways here).

- SCRIPT ERROR: 0; engine orphans: none reported
