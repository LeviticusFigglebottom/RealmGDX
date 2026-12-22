# Result 1222_130159_motionhorse
- branch: claude/prod-motion-horse @ 278a9b1fd45d8e48bee4de8d4740fcfe9d3975ab; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_horse_ride | PASS 40/40 | 4 | row |
| test_ride_roads | **FAIL** seeds 1, 2, 3 red (rerun to the end: exit 1, 1022 s; LIP and WAY all pass) | 1022 | direct; the first run was cut at seed 3 by the 900 s guard |

```
  [FAIL] ROADS seed 1 -- 202 ways, 18166 m ridden, 8 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-483.1, 41.2), (-475.0, 43.3), (-631.3, 127.3), (-760.2, -2.3)]
  [FAIL] ROADS seed 2 -- 168 ways, 19103 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
```
- all LIP and WAY checks pass. Against 8f7dca1b (RES_1222_122342): seed 1 stops 12 -> 8, steered-round places 9 -> 5 (the (-796.8,-154.5), (-459.6..-480.4, 42-44) cluster is gone except (-483.1,41.2) and (-475.0,43.3)); seed 2 the same 5 stops and 5 places.
- (108.4, 17.6) still in every seed: the rider stands against `VoxelDressing/CraftCollision_37` (normals (-1,0,0) and (0,0,1)) at y 4.0, and road east_farmland_lane back STOPs at (110.9, 21.4). So it is a dressing prop's collision box on that lane, seed-independent.
- the other stops are at region site entrances: `RegionPager/SiteCollision_entrance_site_3` (road_1, (-577, -819)), `SiteCollision_entrance_site_2` (road_7, (859, -158)), seed 3 `SiteCollision_entrance_site_1` (road_13, (-254, 836)): the road runs into the entrance's collision.
- SCRIPT ERROR: 0; orphans: none reported

## Rerun to the end (14:15 UTC, 2400 s guard, niced, 3 jobs beside)
```
  [FAIL] ROADS seed 1 -- 202 ways, 18161 m ridden, 8 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-483.1, 41.2), (-475.0, 43.3), (-631.3, 127.3), (-760.2, -2.3)]
  [FAIL] ROADS seed 2 -- 168 ways, 19098 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
  [FAIL] ROADS seed 3 -- 150 ways, 17167 m ridden, 4 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-254.9, 836.3), (-100.9, 638.9)]
```
Every STOP of more than 2 s, and what the rider stood against:
```
STOP road east_farmland_lane back: at (111.9, 21.4, y 5.00)
STOP road road_10 out: at (-483.5, 41.0, y 9.00)
STOP road road_10 out: at (-475.0, 43.3, y 7.50)
STOP road road_2 to road road_7 out: at (-760.2, -2.3, y 33.25)
STOP road road_2 to road road_7 back: at (-764.0, 1.3, y 39.25)
STOP road road_6 to road road_7 out: at (-761.2, -3.1, y 33.75)
STOP road road_6 to road road_7 back: at (-762.0, 3.2, y 38.25)
STOP road east_farmland_lane back: at (110.9, 21.4, y 4.00)
STOP road road_1 out: at (-577.1, -819.1, y 43.00)
STOP road road_1 back: at (-576.2, -814.5, y 42.25)
STOP road road_7 out: at (859.1, -157.9, y 65.00)
STOP road road_7 back: at (854.5, -156.4, y 64.00)
STOP road east_farmland_lane back: at (110.9, 21.4, y 4.25)
STOP road road_13 out: at (-254.4, 836.2, y 11.00)
STOP road road_13 back: at (-258.6, 837.4, y 11.50)
STOP road road_12 to Draomere street 2 out: at (-100.8, 638.9, y -0.25)
```
Bodies named in the stand lines: CraftCollision_37 (VoxelDressing) 18 times, SiteCollision_entrance_site_1/2/3 12 times, SiteCollision_settlement_hamlet_2_c once (seed 3, road_12 into Draomere street 2 at (-100.8, 638.9)). Seed 1's (-483, 41)/(-475, 43) stops on road_10 stand beside unnamed `RegionPager/@StaticBody3D@24806/24807` (normal (0,0,-1)); the (-760, -2) stops where road_2 and road_6 meet road_7 are slope and drop refusals (ground rising 1-3 m, or falling 2-4 m, within 3 m), no body.

## Note (14:52 UTC)
test_ride_roads on 278a9b1f is not rerun: REQ_1222_145031_motionhorse (0dc508d2) includes it and is queued.
