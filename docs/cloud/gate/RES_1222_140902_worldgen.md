# Result 1222_140902_worldgen
- branch: claude/prod-worldgen2 @ bc60d3950f8e982d5eae1e3c1110affe7171d688; Godot 4.8-beta5 Linux headless (no GPU), isolated XDG_DATA_HOME, 1500 s guard, 3 jobs on 4 cores; answered by GT3 (parts as they finish)

## test_ways_ridden (direct), one run per set
### set=0: FAIL (exit 1, 395 s; it exited by itself), SCRIPT ERROR 0
```
ok   set 0: a country opened, seed 1
ok   its seed is the one asked for, 3 towns
       ["town:hearthfolk", "town:fjordfolk", "village:clanfolk"]; 8 gates, 1 bridges
ok   a sill 0.14 m high across the way is felt
ok   and is under a horse's bulk
ok   a sill 0.90 m high across the way is felt
ok   and stands in the way of a horse's bulk
         town: @StaticBody3D@976 BoxShape3D (41.7, 90.0, 39.5), 24.4 m off in the way at (24.8, -690.7), hearthfolk town, road_1 [near: lamp_post 7.5 m off]
         road: @StaticBody3D@8748 BoxShape3D (6.5, 1.7, 6.0), 4.2 m off in the way at (-769.2, -126.9), road_4 [near: ]
         road: @StaticBody3D@8755 BoxShape3D (6.6, 1.7, 6.1), 4.7 m off in the way at (-750.1, -103.3), road_4 [near: ]
         road: @StaticBody3D@15409 BoxShape3D (6.5, 1.7, 6.0), 5.0 m off in the way at (-293.5, 364.1), road_9 [near: ]
         road: no ground (planned at 31.3, found at 33.7) at (-787.4, 145.3), road_10
         road: no ground (planned at 31.5, found at 34.1) at (-788.9, 146.6), road_10
         road: no ground (planned at 31.7, found at 34.4) at (-790.5, 147.9), road_10
         road: no ground (planned at 32.0, found at 34.7) at (-792.0, 149.1), road_10
         road: no ground (planned at 32.2, found at 35.1) at (-793.6, 150.4), road_10
         road: no ground (planned at 32.5, found at 35.4) at (-795.1, 151.7), road_10
         road: no ground (planned at 32.8, found at 35.7) at (-796.7, 152.9), road_10
         road: no ground (planned at 33.1, found at 36.0) at (-798.2, 154.2), road_10
         road: no ground (planned at 33.3, found at 36.4) at (-799.8, 155.5), road_10
       4495 m of way felt, three tracks
ok   every track felt was judged (132213 heights)
ok   the ground was there under every step (0 places it was not)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
FAIL town: 1 places a cart would stop at
FAIL road: 46 places a cart would stop at
       set 0: 47 places in all
SUMMARY 2 FAILED
```
set=1 .. set=4 are running one after another.

## Suites (direct: none is a row in run_godot_headless_ci.ps1)
| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_dress | **FAIL** 2 | 45 | below |
| test_settlement_placement | PASS | 74 | |
| test_settlement_tiers | PASS | 159 | |

```
     settlement_hamlet_3: the plot of settlement_hamlet_3_b2 is bare (0 pieces)
FAIL seed 1: the rule holds on 3 settlements (1 breaches)
--
     settlement_hamlet_1: the plot of settlement_hamlet_1_b2 is bare (0 pieces)
FAIL seed 3: the rule holds on 3 settlements (1 breaches)
```
- one bare plot per failing seed (GT's 122721 run had 3 breaches on seed 1 and 1 on seed 3). Base not yet run.
- the other 10 suites are running.
