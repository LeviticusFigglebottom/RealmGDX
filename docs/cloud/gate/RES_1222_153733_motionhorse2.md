# Result 1222_153733_motionhorse2
- branch: claude/prod-motion-horse @ 2a563669298676afe9f01f0183a03292945d3a83; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME
- union of 145031 and 153733

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_ride_pose | PASS 37/37 | 6 | |
| test_horse_ride | PASS 40/40 | 5 | |
| test_creatures | **FAIL 892/893** | 46 | direct; BAKED shard_wraith stale: inherited (overhaul-integration ae62fb98); green on prod-creatures-2 |
| test_valley_mounts | 99/100: PERF only | 123 | ridden 103.3 us vs < 100: number, not a verdict (loaded box) |
| test_ride_roads | **FAIL 20/23** | 931 | direct; ROADS seeds 1-3 |

```
[FAIL] ROADS seed 1 -- 202 ways, 18387 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-631.3, 127.3), (-760.2, -2.3)]
[FAIL] ROADS seed 2 -- 168 ways, 19272 m ridden, 6 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
[FAIL] ROADS seed 3 -- 150 ways, 17295 m ridden, 4 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-254.9, 836.3), (-100.9, 638.9)]
```
- vs 8f7dca1b: stops 12/5/4 -> 5/6/4; seed 1's cluster round (-470, 43) is gone; (108.4, 17.6) is still in every seed, and seed 2's five places are identical to 8f7dca1b's (deterministic obstacles, not load).
- test_ride_roads peaks at ~3.5 GB here.

- SCRIPT ERROR: 0; engine orphans: none reported
