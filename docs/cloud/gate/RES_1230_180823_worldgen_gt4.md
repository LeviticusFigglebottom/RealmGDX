# Result 1230_180823_worldgen_gt4 (final)
- branch: claude/prod-worldgen-five-try4; run on 3d04f91a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**GT4 has zz_survey.gd (the four journeys) and test_towns_on_river (running).** What is not named here is free.

**zz_survey of four: 0 SCRIPT ERROR, whole below.**

- **The realm is ruled from a hamlet in both journeys that showed no "ruled realm" before:** frontier_colonies:2 from hamlet_6 Eviric (380, -1660), shattered_provinces:2 from hamlet_6 Belufell (1940, 240), both "tier 1 ... by realm".
- **The wet road is number 5's own:** dark_age:3 has road_99 in the water at its last three points, (1079.9, 3663.0), (1080.0, 3672.9), (1080.0, 3680.0), the last of them the end it was laid to; the same journey under number 4 (dark_age:3:4) has no such line. Roads are 106 in both, bridges 7 against 5.
- Halilmere on its mine and Elorthas 2696 m from a bridge (frontier_colonies:2) are as in the last survey.

```
SURVEY frontier_colonies:2 Halilmere town pop 469 mine edge 1472 radius 78 bridge 1497 - ruled -
SURVEY frontier_colonies:2 Elorthas city pop 526 river edge 82 radius 57 bridge 2696 false ruled -
SURVEY frontier_colonies:2 RULED hamlet_6 Eviric tier 1 at (380.0, -1660.0) by realm
SURVEY frontier_colonies:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 12, "scraps": 38, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 12, "hamlets": 26, "roads": 128, "bridges": 3, "sites": 36, "biomes": 11 }
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:2 done 12 facts
SURVEY shattered_provinces:2 Torilwick town pop 525 river edge 89 radius 57 bridge 99 true ruled -
SURVEY shattered_provinces:2 Elorthas city pop 1287 river edge 96 radius 62 bridge 165 true ruled -
SURVEY shattered_provinces:2 RULED hamlet_6 Belufell tier 1 at (1940.0, 240.0) by realm
SURVEY shattered_provinces:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 11, "scraps": 27, "lands_at_odds": 28, "outlying_unplaced": 5, "wild_sites": 16, "hamlets": 34, "roads": 164, "bridges": 7, "sites": 40, "biomes": 10 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:2 done 15 facts
SURVEY dark_age:3 Zanodor city pop 1492 river edge 97 radius 71 bridge 152 true ruled realm
SURVEY dark_age:3 Yrestead town pop 441 river edge 91 radius 56 bridge 126 true ruled -
SURVEY dark_age:3 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 106, "bridges": 7, "sites": 40, "biomes": 8 }
SURVEY dark_age:3 WET road_99 (1079.938, 3663.0) of [(1078.625, 3542.875), (1080.0, 3680.0), 13, <null>]
SURVEY dark_age:3 WET road_99 (1080.0, 3672.875) of [(1078.625, 3542.875), (1080.0, 3680.0), 13, <null>]
SURVEY dark_age:3 WET road_99 (1080.0, 3680.0) of [(1078.625, 3542.875), (1080.0, 3680.0), 13, <null>]
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY   V road 'road_99'.points[10] (1079.938, 3663.0) is in the water off a bridge
SURVEY   V road 'road_99'.points[11] (1080.0, 3672.875) is in the water off a bridge
SURVEY   V road 'road_99'.points[12] (1080.0, 3680.0) is in the water off a bridge
SURVEY dark_age:3 done 6 facts
SURVEY dark_age:3:4 Zanodor city pop 1492 - edge 877 radius 99 bridge 1034 - ruled -
SURVEY dark_age:3:4 Yrestead town pop 441 - edge 2582 radius 78 bridge 3293 - ruled -
SURVEY dark_age:3:4 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 106, "bridges": 5, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3:4 done 6 facts
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey of four | frontier_colonies:2 shattered_provinces:2 dark_age:3 dark_age:3:4 | PASS | 261 | 3.2 | 0 | - | 3d04f91a |
| test_towns_on_river | - | RED (exit -15) | 132 | 3.2 | 0 | - | 3d04f91a |

test_towns_on_river, the failing lines:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

     old_empire 1: city Fenothas, river; water 102 m, bridge 113 m, 3 ways
     old_empire 1: town Rosiador, river; water 93 m, bridge 105 m, 4 ways
```
