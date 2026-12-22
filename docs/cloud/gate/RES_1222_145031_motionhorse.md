# Result 1222_145031_motionhorse
Superseded before it started: REQ_1222_153733_motionhorse2 is claude/prod-motion-horse on the newer 2a563669; GT runs the union (ride_pose, horse_ride, creatures, valley_mounts, ride_roads) there. Answer in RES_1222_153733_motionhorse2.md.

## Addendum from GT3: this request did run in full on 0dc508d2 (14:56-15:45 UTC) before the supersede
- branch: claude/prod-motion-horse @ 0dc508d24c5efe6da986d90a1d122f5bd691b4d8; base 278a9b1f; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_horse_ride | PASS 40/40 | 4 | row |
| test_ride_pose | PASS 37/37 | 6 | row |
| test_creatures | FAIL 892/893: BAKED shard_wraith stale, the same at the base 278a9b1f | 60 | direct; not this branch (prod-creatures-2 7dda1952 has it fixed: 131 baked, none stale) |
| test_valley_mounts | 99/100: only PERF, timing, no verdict | 147 | row; ridden 287.7 us (bar 100), idle 5.5 us, live average 321.4 us under 4 jobs + a 4.7 GB suite beside |
| test_ride_roads | **FAIL** seeds 1, 2, 3 (LIP and WAY all pass) | 1730 | direct; 2400 s guard (it needs more than 900 s with 3-4 jobs beside) |

```
  [FAIL] ROADS seed 1 -- 202 ways, 18191 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-631.3, 127.3), (-760.2, -2.3)]
  [FAIL] ROADS seed 2 -- 168 ways, 19112 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
  [FAIL] ROADS seed 3 -- 150 ways, 17166 m ridden, 4 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-254.9, 836.3), (-100.9, 638.9)]
```
- against 278a9b1f (RES_1222_130159): seed 1 stops 8 -> 5 and steered-round places 5 -> 3 (the road_10 stops at (-483, 41) and (-475, 43) are gone); seed 2 unchanged (5 and 5); seed 3 unchanged (4 stops, 3 places: east_farmland_lane, road_13 at the entrance_site_1 collision, road_12 into Draomere street 2). (108.4, 17.6), CraftCollision_37 by east_farmland_lane, is still in both.
- SCRIPT ERROR: 0; orphans: none reported.
