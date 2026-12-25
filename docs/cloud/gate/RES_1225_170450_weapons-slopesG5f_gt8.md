# Result 1225_170450_weapons-slopesG5f_gt8 (final, 18:24 UTC, by GT8)
- branch: claude/prod-living-waters@2569310a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_horse_river | PASS | 0 | 138 | 0 | 1 |
| test_old_jetty | PASS | 0 | 356 | 0 | 1 |
| test_post_feet | PASS | 0 | 142 | 0 | 0 |
| test_region_callers | **FAIL** | 1 | 113 | 0 | 0 |
| test_region_pages | **FAIL** | 1 | 365 | 0 | 1 |
| test_river_fall | PASS | 0 | 133 | 0 | 0 |
| test_water_query_wired | PASS | 0 | 49 | 0 | 0 |
| test_we_water_unit | PASS | 0 | 159 | 0 | 0 |

**test_horse_river** (rc=0, 138 s)
```
```

**test_old_jetty** (rc=0, 356 s)
```
SUMMARY test_old_jetty: 0 failed
```

**test_post_feet** (rc=0, 142 s)
```
SUMMARY test_post_feet: 0 failed
```

**test_region_callers** (rc=1, 113 s)
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
(tail)
     design vs field on page (1, 0), 4096 points:
       height  |field - design|: mean 0.086, median 0.074, p95 0.227, p99 0.308, max 2.019 m
       road edge, either within 10 m (278 pts): mean 0.010, median 0.000, p95 0.095, p99 0.211, max 0.255 m; max anywhere 0.255 m; on-road answers differ at 0 of 65 road points
       water edge, either within 20 m (143 pts): mean 63.055, median 60.905, p95 80.533, p99 84.707, max 85.358 m
       material: same id 28.0%, same road / not-road class 99.9%
       field height span under 1 m x 1 m: mean 0.161, median 0.000, p95 0.500, p99 0.500, max 4.500 m
ok   design and field agree on 'on the road' at all but 0 of 65 road points
18 checks, 1 failed
```

**test_region_pages** (rc=1, 365 s)
```
FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (5566fa59fdf6bf6a; shipped -; read this run: on false, off false, user:voxel_field_38817b776e1200630dbb37d5.bin and user:voxel_field_38817b776e1200630dbb37d5.bin)
(tail)
     360647 page (0, -1) field dropped
     360958 page (1, -1) field dropped
     361710 page (1, 0) field dropped
     361793 page (0, 1) field dropped
     361952 page (1, 1) field dropped
     worst main-thread step 16145 us (_step_flora_shapes)
ok   orphan nodes after teardown: 0
REGION PAGES: 1 FAILED
```

**test_river_fall** (rc=0, 133 s)
```
SUMMARY test_river_fall: 16 checks, 0 failed
```

**test_water_query_wired** (rc=0, 49 s)
```
```

**test_we_water_unit** (rc=0, 159 s)
```
```

**All eight have run (18:24 UTC): six green; one new red, test_region_callers (below); test_region_pages has only its known row** (Belorgard's shipped field cache is not in the tree).

**Taken by GT8, 17:05 UTC: test_river_fall, test_we_water_unit, test_region_callers, test_post_feet, test_old_jetty, test_region_pages, test_water_query_wired, test_horse_river.** What is not named here is not mine.

**18:12 UTC: the eight go now, before all else, in the order they are named.** They waited behind what was marked as due by 20:00 and the owner's version; nothing else kept them.

**test_region_callers 17/18, new on this commit (green on 8a9371fd and 4b859b79):**
```
FAIL at 3641 points of Belorgard's north-west quarter: 340 lie in the reach's water and answer its surface (285 wrong; 124 of them too deep to walk now), the other 3301 answer as with the region off (0 changed)
```
Points in the river's water no longer answer its surface: 285 of 340 wrong, where the same test found them right before the cure of the water's level.
**test_we_water_unit 23/23: the river as drawn and as reckoned lie at one level again** (19/23 on look-walls bb39b584). test_river_fall 16/16, test_post_feet green.

