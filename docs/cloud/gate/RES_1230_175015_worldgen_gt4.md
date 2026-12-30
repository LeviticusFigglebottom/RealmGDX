# Result 1230_175015_worldgen_gt4 (part, 18:03 UTC, 1 to come)
- branch: claude/prod-worldgen-five-try3; run on ad3057bb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 1

**GT4 has zz_survey.gd and test_towns_on_river.** 

**test_towns_on_river does not load on ad3057bb0c:** line 49 uses RegionPlan, and the file has no line for it (region_plan.gd has no class_name; test_wide_country and test_region_plan each have `const RegionPlan := preload("res://world/region/region_plan.gd")`). GT4 runs a copy with that one line added; its whole output comes here under its own name.

**zz_survey: 20 of 20 journeys, 0 SCRIPT ERROR; whole output below.** What stands out:

- Every journey has one town and one city. 38 of the 40 stand on a river (edge 74 to 112 m); 37 of those have a bridge 83 to 249 m off, with "true" behind it.
- **Two towns are founded on a mine, far from the river:** free_cities:4 Drailbrook (edge 1657 m) and frontier_colonies:2 Halilmere (1472 m). In frontier_colonies:2 the city, too, stands apart: Elorthas (city) is on a river, but the nearest bridge is 2696 m off ("false").
- **Two journeys show no place "ruled realm":** frontier_colonies:2 and shattered_provinces:2.
- **dark_age:3: road_99 has three points in the water off a bridge** (1079.9, 3663.0), (1080.0, 3672.9), (1080.0, 3680.0).
- The validator says "wants 3 or 4" outlying hamlets of every single one (it finds 5 to 14).

```
SURVEY daggerfall_classic:1 Ulorford town pop 759 river edge 98 radius 59 bridge 145 true ruled realm
SURVEY daggerfall_classic:1 Wilowyn city pop 1941 river edge 93 radius 72 bridge 116 true ruled -
SURVEY   V hamlets: 6 outlying hamlets, wants 3 or 4
SURVEY daggerfall_classic:1 done 7 facts
SURVEY daggerfall_classic:2 Noraeias town pop 430 river edge 74 radius 56 bridge 83 true ruled -
SURVEY daggerfall_classic:2 Elorthas city pop 2299 river edge 98 radius 74 bridge 119 true ruled realm
SURVEY   V hamlets: 10 outlying hamlets, wants 3 or 4
SURVEY daggerfall_classic:2 done 11 facts
SURVEY daggerfall_classic:3 Caelaeven town pop 1001 river edge 100 radius 60 bridge 111 true ruled realm
SURVEY daggerfall_classic:3 Norafell city pop 2197 river edge 89 radius 74 bridge 104 true ruled -
SURVEY   V hamlets: 13 outlying hamlets, wants 3 or 4
SURVEY daggerfall_classic:3 done 14 facts
SURVEY dark_age:1 Ashilwyn town pop 802 river edge 91 radius 59 bridge 176 true ruled -
SURVEY dark_age:1 Wilowyn city pop 1309 river edge 85 radius 70 bridge 97 true ruled realm
SURVEY   V hamlets: 9 outlying hamlets, wants 3 or 4
SURVEY dark_age:1 done 10 facts
SURVEY dark_age:2 Elorthas town pop 1190 river edge 94 radius 61 bridge 100 true ruled realm
SURVEY dark_age:2 Halilmere city pop 956 river edge 84 radius 60 bridge 157 true ruled -
SURVEY   V hamlets: 8 outlying hamlets, wants 3 or 4
SURVEY dark_age:2 done 9 facts
SURVEY dark_age:3 Zanodor city pop 1492 river edge 97 radius 71 bridge 152 true ruled realm
SURVEY dark_age:3 Yrestead town pop 441 river edge 91 radius 56 bridge 126 true ruled -
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY   V road 'road_99'.points[10] (1079.938, 3663.0) is in the water off a bridge
SURVEY   V road 'road_99'.points[11] (1080.0, 3672.875) is in the water off a bridge
SURVEY   V road 'road_99'.points[12] (1080.0, 3680.0) is in the water off a bridge
SURVEY dark_age:3 done 6 facts
SURVEY free_cities:1 Wilowyn city pop 1558 river edge 96 radius 71 bridge 187 true ruled realm
SURVEY free_cities:1 Fenunmere town pop 476 river edge 80 radius 56 bridge 84 true ruled -
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY free_cities:1 done 6 facts
SURVEY free_cities:2 Halilmere city pop 2154 river edge 89 radius 74 bridge 153 true ruled realm
SURVEY free_cities:2 Caelenmere town pop 408 river edge 91 radius 56 bridge 103 true ruled -
SURVEY   V hamlets: 7 outlying hamlets, wants 3 or 4
SURVEY free_cities:2 done 8 facts
SURVEY free_cities:3 Varunmar town pop 823 river edge 84 radius 59 bridge 89 true ruled -
SURVEY free_cities:3 Fenedor city pop 2214 river edge 112 radius 74 bridge 188 true ruled realm
SURVEY   V hamlets: 6 outlying hamlets, wants 3 or 4
SURVEY free_cities:3 done 7 facts
SURVEY free_cities:4 Drailbrook town pop 600 mine edge 1657 radius 79 bridge 1692 - ruled -
SURVEY free_cities:4 Pellaven city pop 4989 river edge 106 radius 91 bridge 122 true ruled realm
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY free_cities:4 done 6 facts
SURVEY frontier_colonies:1 Fenothas town pop 1507 river edge 100 radius 62 bridge 157 true ruled realm
SURVEY frontier_colonies:1 Ashilwyn city pop 891 river edge 99 radius 60 bridge 109 true ruled -
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:1 done 15 facts
SURVEY frontier_colonies:2 Halilmere town pop 469 mine edge 1472 radius 78 bridge 1497 - ruled -
SURVEY frontier_colonies:2 Elorthas city pop 526 river edge 82 radius 57 bridge 2696 false ruled -
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:2 done 12 facts
SURVEY frontier_colonies:3 Moraedor town pop 698 river edge 75 radius 58 bridge 180 true ruled realm
SURVEY frontier_colonies:3 Aliwick city pop 559 river edge 84 radius 57 bridge 137 true ruled -
SURVEY   V hamlets: 13 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:3 done 14 facts
SURVEY frontier_colonies:4 Ashebrook town pop 594 river edge 75 radius 57 bridge 145 true ruled realm
SURVEY frontier_colonies:4 Belenwick city pop 1992 river edge 88 radius 64 bridge 119 true ruled -
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:4 done 12 facts
SURVEY old_empire:1 Fenothas city pop 1808 river edge 102 radius 72 bridge 113 true ruled realm
SURVEY old_empire:1 Rosiador town pop 559 river edge 93 radius 57 bridge 105 true ruled -
SURVEY   V hamlets: 6 outlying hamlets, wants 3 or 4
SURVEY old_empire:1 done 7 facts
SURVEY old_empire:2 Eviric town pop 830 river edge 89 radius 59 bridge 99 true ruled realm
SURVEY old_empire:2 Pelluric city pop 1980 river edge 93 radius 73 bridge 249 true ruled -
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY old_empire:2 done 15 facts
SURVEY old_empire:3 Ulobrook town pop 700 river edge 85 radius 58 bridge 90 true ruled -
SURVEY old_empire:3 Ulormund city pop 2141 river edge 98 radius 74 bridge 187 true ruled realm
SURVEY   V hamlets: 13 outlying hamlets, wants 3 or 4
SURVEY old_empire:3 done 14 facts
SURVEY shattered_provinces:1 Zanuven city pop 1392 river edge 88 radius 71 bridge 94 true ruled -
SURVEY shattered_provinces:1 Bramilholt town pop 1204 river edge 83 radius 61 bridge 105 true ruled realm
SURVEY   V hamlets: 9 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:1 done 10 facts
SURVEY shattered_provinces:2 Torilwick town pop 525 river edge 89 radius 57 bridge 99 true ruled -
SURVEY shattered_provinces:2 Elorthas city pop 1287 river edge 96 radius 62 bridge 165 true ruled -
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:2 done 15 facts
SURVEY shattered_provinces:3 Norarwick city pop 4189 river edge 112 radius 80 bridge 117 true ruled realm
SURVEY shattered_provinces:3 Zanodor town pop 1192 river edge 97 radius 61 bridge 249 true ruled -
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:3 done 6 facts
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey last ten | frontier_colonies:1 frontier_colonies:2 frontier_colonies:3 frontier_colonies:4 old_empire:1 old_empire:2 old_empire:3 shattered_provinces:1 shattered_provinces:2 shattered_provinces:3 | PASS | 355 | 3.3 | 0 | - | ad3057bb |
| zz_survey first ten | daggerfall_classic:1 daggerfall_classic:2 daggerfall_classic:3 dark_age:1 dark_age:2 dark_age:3 free_cities:1 free_cities:2 free_cities:3 free_cities:4 | PASS | 462 | 3.4 | 0 | - | ad3057bb |
| test_towns_on_river | - | RED (exit 1) | 3 | 0 | 1 | - | ad3057bb |

test_towns_on_river, the failing lines:
```
SCRIPT ERROR: Parse Error: Identifier "RegionPlan" not declared in the current scope.
```

To come: test_towns_on_river with its preload
