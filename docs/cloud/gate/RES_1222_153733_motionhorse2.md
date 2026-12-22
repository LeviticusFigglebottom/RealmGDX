# Result 1222_153733_motionhorse2
- branch: claude/prod-motion-horse @ 2a563669298676afe9f01f0183a03292945d3a83; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 3-4 jobs on 4 cores; answered by GT3 (the lead's order of 10:45 ET)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_horse_ride | PASS 40/40 | 5 | row |
| test_ride_roads | **FAIL** seeds 1, 2, 3 (the 20 LIP and WAY checks pass) | 1793 | direct; 2400 s guard |

```
  [FAIL] ROADS seed 1 -- 202 ways, 18382 m ridden, 5 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-631.3, 127.3), (-760.2, -2.3)]
  [FAIL] ROADS seed 2 -- 168 ways, 19278 m ridden, 6 stops of more than 2 s, 0 ways not ended; the rider steered round something at 5 places: [(108.4, 17.6), (-577.4, -818.6), (858.6, -157.4), (178.9, -539.5), (-320.3, 499.3)]
  [FAIL] ROADS seed 3 -- 150 ways, 17295 m ridden, 4 stops of more than 2 s, 0 ways not ended; the rider steered round something at 3 places: [(108.4, 17.6), (-254.9, 836.3), (-100.9, 638.9)]
```
Every STOP of more than 2 s:
```
STOP road east_farmland_lane back: at (111.9, 21.4, y 5.00)
STOP road road_2 to road road_7 out: at (-760.2, -2.3, y 33.25)
STOP road road_2 to road road_7 back: at (-764.0, 1.3, y 39.25)
STOP road road_6 to road road_7 out: at (-761.2, -3.1, y 33.75)
STOP road road_6 to road road_7 back: at (-762.0, 3.2, y 38.25)
STOP road east_farmland_lane back: at (110.9, 21.4, y 4.00)
STOP road road_1 out: at (-577.1, -819.1, y 43.00)
STOP road road_1 back: at (-576.2, -814.5, y 42.25)
STOP road road_7 out: at (859.1, -157.9, y 65.00)
STOP road road_7 back: at (854.3, -156.2, y 64.00)
STOP road road_3 to Keluthas street 2 out: at (180.4, -539.2, y 44.50)
STOP road east_farmland_lane back: at (110.9, 21.4, y 4.25)
STOP road road_13 out: at (-254.4, 836.2, y 11.00)
STOP road road_13 back: at (-258.6, 837.4, y 11.50)
STOP road road_12 to Draomere street 2 out: at (-100.8, 638.9, y -0.25)
```
- against 0dc508d2 (RES_1222_145031, addendum): the same stops and places, except seed 2 has one more stop: road_3 into Keluthas street 2 at (180.4, -539.2) (bodies named there: SiteCollision_settlement_hamlet_1_c).
- what the rider stands against, over all seeds: VoxelDressing/CraftCollision_37 18 times (the (108.4, 17.6) place by east_farmland_lane, in every seed), RegionPager/SiteCollision_entrance_site_1/2/3 14 times (road_1, road_7, road_13 run into a site entrance's collision), SiteCollision_settlement_hamlet_1_c 3 and hamlet_2_c 1 (a road's end into a hamlet street). The (-760, -2) stops where road_2 and road_6 meet road_7 are slope and drop refusals, no body.
- SCRIPT ERROR: 0; orphans: none reported.
