# Result 1222_130159_motionhorse
- branch: claude/prod-motion-horse @ 278a9b1fd45d8e48bee4de8d4740fcfe9d3975ab; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_horse_ride | PASS 40/40 | 4 | row |
| test_ride_roads | **FAIL** (seeds 1 and 2 red; seed 3 cut by the 900 s guard) | 901 | direct; rerun with a 2400 s guard running now, seed 3 follows in this file |

```
  [FAIL] ROADS seed 1 -- 202 ways, 18166 m ridden, 8 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-483.1, 41.2), (-475.0, 43.3), (-631.3, 127.3), (-760.2, -2.3)]
  [FAIL] ROADS seed 2 -- 168 ways, 19103 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
```
- all LIP and WAY checks pass. Against 8f7dca1b (RES_1222_122342): seed 1 stops 12 -> 8, steered-round places 9 -> 5 (the (-796.8,-154.5), (-459.6..-480.4, 42-44) cluster is gone except (-483.1,41.2) and (-475.0,43.3)); seed 2 the same 5 stops and 5 places.
- (108.4, 17.6) still in every seed: the rider stands against `VoxelDressing/CraftCollision_37` (normals (-1,0,0) and (0,0,1)) at y 4.0, and road east_farmland_lane back STOPs at (110.9, 21.4). So it is a dressing prop's collision box on that lane, seed-independent.
- the other stops are at region site entrances: `RegionPager/SiteCollision_entrance_site_3` (road_1, (-577, -819)), `SiteCollision_entrance_site_2` (road_7, (859, -158)), seed 3 `SiteCollision_entrance_site_1` (road_13, (-254, 836)): the road runs into the entrance's collision.
- SCRIPT ERROR: 0; orphans: none reported
