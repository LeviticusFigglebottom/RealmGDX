# Result 1222_122721_worldgen
- branch: claude/prod-worldgen2 @ fe1cc6c843e2e2c69d9d0447c54c647158e49a46; Godot 4.8-beta5 Linux headless, isolated XDG_DATA_HOME, 3-4 jobs + a niced measurement on 4 cores
- all Godot suites are direct runs (not rows in run_godot_headless_ci.ps1)

| suite | verdict | seconds | notes |
|---|---|---|---|
| test_settlement_placement | **FAIL** 1 | 148 | 4 faults (was 27 at de273a66) |
| test_region_lay | PASS | 91 | |
| test_m4_structures_in_game | PASS | 226 | |
| test_region_sites | PASS | 174 | |
| test_settlement_tiers | PASS 21/21 | 337 | |
| test_region_pages | **FAIL** 1 | 348 | Belorgard shipped field cache missing (unchanged) |
| test_settlement_doors | PASS | 300 | |
| test_house_room | **FAIL** 1 kind | 796 | 2 imperial w3 cottages |
| data_tools | **FAIL 68/70** | 519 | save_audit x2 only (inherited from trial-stage3); mod_lint now passes |
| test_ways_ridden set=0..4 | **FAIL** every set; all 5 exit (rc 1), no hang | 347 / 200 / 252 / 201 / 259 | lines below |

```
test_settlement_placement  FAIL nothing loose, nothing askew: 4 faults { "way": 2, "wall": 2 }
test_region_pages          FAIL Belorgard's shipped field cache is the one named ... (f37e314f55ec0a2d; shipped -; ...)
test_house_room            FAIL cottage: 2 of 20 without the room (least open floor 3.0 m) imperial w3: way to the bed_double under 0.9 m
data_tools                 UNMAPPED entry point: game/tools/combat_anim/pose_dump.gd::_run, game/tools/perf/title_save_notice.gd::_run
```

## test_ways_ridden, set=0..4: FAIL/SUMMARY lines and every line with 9 leading blanks

### set=0 (exit 1)
```
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 702.6 m off in the way at (60.0, -700.0), hearthfolk town, road_1 [near: village_well 0.0 m off]
         town: @StaticBody3D@976 BoxShape3D (41.7, 90.0, 39.5), 24.4 m off in the way at (24.8, -690.7), hearthfolk town, road_1 [near: lamp_post 7.5 m off]
         town: a lip of 2.31 m at (59.8, -699.9), hearthfolk town, road_1
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 565.7 m off in the way at (-479.8, -299.6), fjordfolk town, road_2 [near: roadside_campfire 0.4 m off]
         town: a lip of 0.69 m at (-479.9, -299.9), fjordfolk town, road_2
         town: a slope of 0.44 in a metre at (-479.1, -298.1), fjordfolk town, road_2
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 587.2 m off in the way at (-180.3, 558.8), clanfolk village, road_9 [near: village_well 1.2 m off]
         town: a lip of 2.31 m at (-180.1, 559.5), clanfolk village, road_9
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 702.6 m off in the way at (60.0, -700.0), hearthfolk town, hamlet_1 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.31 m at (60.1, -700.0), hearthfolk town, hamlet_1 street 1
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 705.5 m off in the way at (59.1, -703.1), hearthfolk town, hamlet_1 street 2 [near: bench 1.0 m off]
         town: a lip of 2.31 m at (60.0, -700.1), hearthfolk town, hamlet_1 street 2
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 814.9 m off in the way at (-799.2, -159.1), road_4 [near: barrow_arch 1.2 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 812.9 m off in the way at (-797.6, -157.4), road_4 [near: barrow_arch 3.6 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 811.0 m off in the way at (-795.9, -155.6), road_4 [near: barrow_arch 6.0 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 809.4 m off in the way at (-794.6, -154.1), road_4 [near: barrow_arch 8.0 m off]
         road: @StaticBody3D@9459 BoxShape3D (6.6, 1.7, 6.1), 4.2 m off in the way at (-792.9, -152.4), road_4 [near: ]
         road: @StaticBody3D@8697 BoxShape3D (6.5, 1.7, 6.0), 4.2 m off in the way at (-769.2, -126.9), road_4 [near: ]
         road: @StaticBody3D@8704 BoxShape3D (6.6, 1.7, 6.1), 4.7 m off in the way at (-750.1, -103.3), road_4 [near: ]
         road: a lip of 2.03 m at (-798.3, -158.1), road_4
         road: a slope of 1.00 in a metre at (-796.9, -156.6), road_4
         road: a slope of 0.50 in a metre at (-795.5, -155.1), road_4
         road: a slope of 2.11 in a metre at (-794.1, -153.6), road_4
         road: SiteCollision_entrance_site_1 ConcavePolygonShape3D , 805.1 m off in the way at (799.1, -98.2), road_5 [near: barrow_arch 2.0 m off]
FAIL town: 25 places a cart would stop at
FAIL road: 61 places a cart would stop at
SUMMARY 2 FAILED
```

### set=1 (exit 1)
```
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 640.3 m off in the way at (-400.0, -500.0), hedgefolk village, road_1 [near: village_well 0.0 m off]
         town: a lip of 2.38 m at (-400.1, -499.9), hedgefolk village, road_1
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 541.5 m off in the way at (-540.0, -40.0), fenfolk town, road_7 [near: village_well 0.0 m off]
         town: a lip of 2.25 m at (-540.1, -39.9), fenfolk town, road_7
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 592.5 m off in the way at (-321.5, 497.7), imperial city, road_10 [near: market_fountain 2.7 m off]
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 593.5 m off in the way at (-320.2, 499.8), imperial city, road_10 [near: market_fountain 0.3 m off]
         town: a lip of 0.12 m at (-321.1, 498.2), imperial city, road_10
         town: a lip of 0.25 m at (-320.1, 499.9), imperial city, road_10
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 541.5 m off in the way at (-540.0, -40.0), fenfolk town, hamlet_1 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.25 m at (-539.9, -40.2), fenfolk town, hamlet_1 street 1
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 593.6 m off in the way at (-320.0, 500.0), imperial city, hamlet_2 street 1 [near: market_fountain 0.0 m off]
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 595.7 m off in the way at (-320.0, 502.4), imperial city, hamlet_2 street 1 [near: market_fountain 2.4 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 873.8 m off in the way at (859.2, -159.2), road_2 [near: barrow_arch 1.2 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 872.1 m off in the way at (857.7, -157.7), road_2 [near: barrow_arch 3.2 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 870.1 m off in the way at (856.0, -156.0), road_2 [near: barrow_arch 5.6 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 868.5 m off in the way at (854.6, -154.6), road_2 [near: barrow_arch 7.6 m off]
         road: a lip of 2.15 m at (858.3, -158.3), road_2
         road: a lip of 1.75 m at (856.9, -156.9), road_2
         road: a slope of 0.50 in a metre at (855.5, -155.5), road_2
         road: a slope of 2.30 in a metre at (854.0, -154.0), road_2
FAIL town: 26 places a cart would stop at
FAIL road: 8 places a cart would stop at
SUMMARY 2 FAILED
```

### set=2 (exit 1)
```
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 582.9 m off in the way at (-220.3, -539.7), steppe_riders town, road_1 [near: roadside_campfire 0.4 m off]
         town: a lip of 0.69 m at (-220.1, -539.9), steppe_riders town, road_1
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 563.6 m off in the way at (500.0, -260.0), hearthfolk village, road_5 [near: village_well 0.0 m off]
         town: a lip of 2.31 m at (500.0, -259.9), hearthfolk village, road_5
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 673.8 m off in the way at (-140.5, 659.0), wellfolk town, road_16 [near: village_well 1.1 m off]
         town: a lip of 2.31 m at (-140.3, 659.5), wellfolk town, road_16
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 674.7 m off in the way at (-140.0, 660.0), wellfolk town, hamlet_1 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.25 m at (-139.9, 660.1), wellfolk town, hamlet_1 street 1
         town: a slope of 2.25 in a metre at (-138.5, 661.6), wellfolk town, hamlet_1 street 1
         town: a lip of 2.25 m at (-139.9, 659.9), wellfolk town, hamlet_1 street 2
         town: a slope of 2.25 in a metre at (-138.5, 658.5), wellfolk town, hamlet_1 street 2
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 583.3 m off in the way at (-219.7, -540.3), steppe_riders town, hamlet_2 street 1 [near: roadside_campfire 0.4 m off]
         road: @StaticBody3D@6553 BoxShape3D (6.6, 1.7, 6.1), 4.8 m off in the way at (297.1, -384.7), road_3 [near: ]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 949.0 m off in the way at (-880.0, -355.2), road_4 [near: barrow_arch 4.8 m off]
         road: a lip of 0.38 m at (-880.0, -357.8), road_4
         road: a lip of 0.58 m at (-880.0, -355.4), road_4
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 916.2 m off in the way at (-903.2, 153.4), road_13 [near: barrow_arch 7.3 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 915.6 m off in the way at (-902.3, 155.2), road_13 [near: barrow_arch 5.3 m off]
         road: SiteCollision_entrance_site_2 ConcavePolygonShape3D , 915.0 m off in the way at (-901.5, 157.0), road_13 [near: barrow_arch 3.3 m off]
         road: a lip of 0.89 m at (-903.0, 153.9), road_13
         road: a lip of 2.21 m at (-902.0, 156.0), road_13
         road: a slope of 1.00 in a metre at (-901.2, 157.5), road_13
         road: SiteCollision_entrance_site_1 ConcavePolygonShape3D , 871.4 m off in the way at (-254.2, 833.5), road_17 [near: barrow_arch 8.7 m off]
         road: SiteCollision_entrance_site_1 ConcavePolygonShape3D , 873.6 m off in the way at (-255.8, 835.3), road_17 [near: barrow_arch 6.3 m off]
         gate: a slope of 0.33 in a metre at (434.4, -266.3), hearthfolk village hamlet_3 [near: ]
         gate: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 3.1 m off in the way at (518.5, -204.6), hearthfolk village hamlet_3 [near: ]
         gate: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 1.7 m off in the way at (519.2, -202.3), hearthfolk village hamlet_3 [near: ]
         gate: a lip of 0.19 m at (518.7, -204.0), hearthfolk village hamlet_3 [near: ]
         gate: a slope of 2.38 in a metre at (519.3, -202.1), hearthfolk village hamlet_3 [near: ]
FAIL gate: 5 places a cart would stop at
FAIL town: 17 places a cart would stop at
FAIL road: 18 places a cart would stop at
SUMMARY 3 FAILED
```

### set=3 (exit 1)
```
         road: SiteCollision_entrance_site_1 ConcavePolygonShape3D , 861.0 m off in the way at (100.0, -855.2), road_1 [near: barrow_arch 4.8 m off]
         road: a lip of 0.59 m at (100.0, -855.4), road_1
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 549.2 m off in the way at (-100.0, -540.0), forgefolk town, road_4 [near: forge_yard 0.0 m off]
         town: a lip of 0.50 m at (-95.8, -538.9), forgefolk town, road_4
         town: a lip of 0.56 m at (-99.2, -539.8), forgefolk town, road_4
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 506.2 m off in the way at (499.9, -79.6), canopy_kin town, road_6 [near: roadside_campfire 0.4 m off]
         town: a lip of 0.25 m at (500.0, -79.9), canopy_kin town, road_6
         town: a slope of 0.33 in a metre at (465.7, 40.0), canopy_kin town, road_9
         town: a slope of 0.62 in a metre at (467.7, 40.0), canopy_kin town, road_9
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 759.7 m off in the way at (93.9, 753.9), imperial village, road_17 [near: herm 1.2 m off]
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 761.6 m off in the way at (95.6, 755.6), imperial village, road_17 [near: herm 1.3 m off]
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 764.5 m off in the way at (98.1, 758.1), imperial village, road_17 [near: market_fountain 2.6 m off]
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 766.4 m off in the way at (99.8, 759.8), imperial village, road_17 [near: market_fountain 0.2 m off]
         town: a lip of 0.12 m at (94.7, 754.7), imperial village, road_17
FAIL town: 27 places a cart would stop at
FAIL road: 2 places a cart would stop at
SUMMARY 2 FAILED
```

### set=4 (exit 1)
```
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 702.6 m off in the way at (60.0, -700.0), clanfolk village, road_1 [near: village_well 0.0 m off]
         town: a lip of 2.31 m at (59.8, -699.9), clanfolk village, road_1
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 566.0 m off in the way at (-480.0, -300.0), clanfolk village, road_2 [near: village_well 0.0 m off]
         town: a lip of 0.12 m at (-479.9, -299.9), clanfolk village, road_2
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 587.2 m off in the way at (-180.3, 558.8), clanfolk village, road_9 [near: village_well 1.2 m off]
         town: a lip of 2.31 m at (-180.1, 559.5), clanfolk village, road_9
         town: SiteCollision_settlement_hamlet_1_ ConcavePolygonShape3D , 702.6 m off in the way at (60.0, -700.0), clanfolk village, hamlet_1 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.31 m at (60.1, -700.0), clanfolk village, hamlet_1 street 1
         town: SiteCollision_settlement_hamlet_2_ ConcavePolygonShape3D , 566.0 m off in the way at (-480.0, -300.0), clanfolk village, hamlet_2 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.06 m at (-480.1, -300.1), clanfolk village, hamlet_2 street 1
         town: SiteCollision_settlement_hamlet_3_ ConcavePolygonShape3D , 588.2 m off in the way at (-180.0, 560.0), clanfolk village, hamlet_3 street 1 [near: village_well 0.0 m off]
         town: a lip of 2.31 m at (-180.0, 560.2), clanfolk village, hamlet_3 street 1
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 814.9 m off in the way at (-799.2, -159.1), road_4 [near: barrow_arch 1.2 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 812.9 m off in the way at (-797.6, -157.4), road_4 [near: barrow_arch 3.6 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 811.0 m off in the way at (-795.9, -155.6), road_4 [near: barrow_arch 6.0 m off]
         road: SiteCollision_entrance_site_3 ConcavePolygonShape3D , 809.4 m off in the way at (-794.6, -154.1), road_4 [near: barrow_arch 8.0 m off]
         road: @StaticBody3D@9553 BoxShape3D (6.6, 1.7, 6.1), 4.2 m off in the way at (-792.9, -152.4), road_4 [near: ]
         road: @StaticBody3D@8789 BoxShape3D (6.5, 1.7, 6.0), 4.2 m off in the way at (-769.2, -126.9), road_4 [near: ]
         road: @StaticBody3D@8796 BoxShape3D (6.6, 1.7, 6.1), 4.7 m off in the way at (-750.1, -103.3), road_4 [near: ]
         road: a lip of 2.03 m at (-798.3, -158.1), road_4
         road: a slope of 1.00 in a metre at (-796.9, -156.6), road_4
         road: a slope of 0.50 in a metre at (-795.5, -155.1), road_4
         road: a slope of 2.11 in a metre at (-794.1, -153.6), road_4
         road: SiteCollision_entrance_site_1 ConcavePolygonShape3D , 805.1 m off in the way at (799.1, -98.2), road_5 [near: barrow_arch 2.0 m off]
FAIL town: 12 places a cart would stop at
FAIL road: 61 places a cart would stop at
SUMMARY 2 FAILED
```

- SCRIPT ERROR: 0 in every log; engine orphans: none reported
