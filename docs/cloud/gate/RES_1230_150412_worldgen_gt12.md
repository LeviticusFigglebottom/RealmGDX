# Result 1230_150412_worldgen_gt12 (complete, by GT12, 16:24 UTC)
- branch: claude/prod-worldgen-four-try1 @ 3d268baf0a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **2 pass, 4 not, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 2

**Skipped at the lane's word (1230_154109_worldgen):** test_place_signs and test_player_words, not begun here. They run on f32e8a6fbc.

`test_water_unit` is not on this commit; test_we_water_unit (tests/we), red in round 1230_015542 (GT11), runs in its place.
**test_town_duties** is better than on 580f8a80 (there ten villages lacked something, and ten had none built): the row "a smithy, a watch and a stable are built in each" is green now, five villages of seed 1 still have no stable among their duties. A plan, not repeated.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_place_ground | 3d268baf | pass | 531 | 3.2 | 0 | 2 |
| test_region_places.again | 3d268baf | **killed (memory?)** rc=-9 | 102 | 4.2 | 0 | 0 |
| test_region_places | 3d268baf | **FAIL** rc=1 | 317 | 6.9 | 1 | 1 |
| test_town_duties | 3d268baf | **FAIL** rc=1 | 310 | 3.2 | 0 | 1 |
| test_town_pride | 3d268baf | pass | 165 | 3.1 | 0 | 2 |
| test_we_water_unit | 3d268baf | **FAIL** rc=1 | 219 | 3.9 | 0 | 1 |

**test_region_places.again** @ 3d268baf (rc=-9, 102 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

ok   P0 the roster becomes the plan's hamlets in the plan's order (["hub", "hamlet_1", "hamlet_2", "hamlet_3"])
ok   P0 the hub keeps its entry; each other hamlet carries its plan settlement id, name, place, biome and culture; a synthetic one gets its own id
ok   P0 the roster finds each by settlement id, and its roads join them all
ok   P0 RegionPlaces matches plan to roster by plan id, the synthetic hamlet too ([0, 1, 2, 3])
ok   P0 a roster not made from the plan is still matched by settlement id ([0, 2])
ok   P0 a roster built again from the Chronicle (a load) is the country's again
ok   P0 the save names the plan's settlements
--- region on, seed 1
```

**test_region_places** @ 3d268baf (rc=1, 317 s)
```
     plan settlements [216172782113783809, 216172782113783820, 216172782113783831, 216172782113783829, 216172782113783821, 216172782113783842, 216172782113783830, 216172782113783822, 216172782113783840, 216172782113783811, 216172782113783824, 216172782113783831, 216172782113783829, 216172782113783829, 216172782113783829, 216172782113783821, 216172782113783821, 216172782113783842, 216172782113783842, 216172782113783822, 216172782113783822, 216172782113783822, 216172782113783811, 216172782113783811, 216172782113783824] ["Draidor", "Fenunmere", "Evilmund", "Belofell", "Wilowyn", "Galormar", "Varuford", "Ulorford", "Lorithas", "Belildor", "Gwynuwyn", "Evilmund", "Belofell", "Belofell", "Belofell", "Wilowyn", "Wilowyn", "Galormar", "Galormar", "Ulorford", "Ulorford", "Ulorford", "Belildor", "Belildor", "Gwynuwyn"]; roster [216172782113783809, 216172782113783820, 216172782113783831, 216172782113783829, 216172782113783821, 216172782113783842, 216172782113783830, 216172782113783822, 216172782113783840, 216172782113783811, 216172782113783824]
FAIL P1 the session's hamlets are the plan's 25 settlements, in its order, by plan id
     plan settlements [216172782113783809, 216172782113783820, 216172782113783831, 216172782113783829, 216172782113783821, 216172782113783842, 216172782113783830, 216172782113783822, 216172782113783840, 216172782113783811, 216172782113783824, 216172782113783831, 216172782113783829, 216172782113783829, 216172782113783829, 216172782113783821, 216172782113783821, 216172782113783842, 216172782113783842, 216172782113783822, 216172782113783822, 216172782113783822, 216172782113783811, 216172782113783811, 216172782113783824] ["Draidor", "Fenunmere", "Evilmund", "Belofell", "Wilowyn", "Galormar", "Varuford", "Ulorford", "Lorithas", "Belildor", "Gwynuwyn", "Evilmund", "Belofell", "Belofell", "Belofell", "Wilowyn", "Wilowyn", "Galormar", "Galormar", "Ulorford", "Ulorford", "Ulorford", "Belildor", "Belildor", "Gwynuwyn"]; roster [216172782113783809, 216172782113783820, 216172782113783831, 216172782113783829, 216172782113783821, 216172782113783842, 216172782113783830, 216172782113783822, 216172782113783840, 216172782113783811, 216172782113783824]
FAIL P1 the world's places are all of them ([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 2, 3, 3, 3, 4, 4, 5, 5, 7, 7, 7, 9, 9, 10])
     hamlet_9: at (1040.0, 93.75014, -2220.0), containing 9, active 216172782113783811, name 'Belildor', district 'Belildor'
     hamlet_10: at (2280.0, 103.5001, -1780.0), containing 10, active 216172782113783824, name 'Gwynuwyn', district 'Gwynuwyn'
          at: _region_on (res://world/region/tests/test_region_places.gd:162)
          GDScript backtrace (most recent call first):
              [0] _region_on (res://world/region/tests/test_region_places.gd:162)
              [1] _frames (res://world/region/tests/test_region_places.gd:52)
     region off: landscape 493c4a3f3115d889e3ddc079c468649f0c3ddac0dd0b717ec8ca00469b6d1349, hamlet d8c60d74a012e0cff49f8563689d3826cb207f14ab1367df6865d2f87982ffc0, map 2a463901078fd1dcb6b0435a6dcca1c73497cc08dab7edeaea573de0e1ed7d58
REGION PLACES: FAILED (52 passed, 2 failed)
```

**test_town_duties** @ 3d268baf (rc=1, 310 s)
```
FAIL each has all its duties; lacking 5: ["hearthfolk village of seed 1: stable", "imperial village of seed 1: stable", "fenfolk village of seed 1: stable", "steppe_riders village of seed 1: stable", "hedgefolk village of seed 1: stable"]
SUMMARY 1 FAILED
```

**test_we_water_unit** @ 3d268baf (rc=1, 219 s)
```
     page (0, -1): 11 tiles of water in 4870 ms
       tile 13: [0, 0, 3438, 0, 6], first 
       tile 27: [0, 0, 2192, 0, 9], first 
       tile 42: [0, 0, 1367, 0, 4], first 
       tile 58: [0, 0, 2686, 0, 5], first 
       tile 5: [52, 0, 2205, 0, 22], first (119.2, -704.8) water 25.29 ground 23.00..23.50 skin 25.24
       tile 13: [47, 0, 2901, 0, 11], first (71.8, -640.8) water 24.38 ground 22.50..22.50 skin 24.30
       tile 20: [36, 0, 2695, 0, 7], first (10.8, -576.2) water 23.59 ground 21.50..21.50 skin 23.48
       tile 21: [21, 0, 759, 0, 25], first (73.2, -627.8) water 24.31 ground 23.50..24.00 skin 24.13
       tile 27: [23, 0, 1951, 0, 27], first (-30.2, -514.2) water 22.75 ground 21.00..21.50 skin 22.69
       tile 28: [13, 0, 974, 0, 8], first (0.8, -550.2) water 23.25 ground 22.50..22.50 skin 23.19
       tile 35: [77, 0, 2474, 0, 53], first (-57.8, -451.2) water 21.95 ground 21.00..21.00 skin 21.88
       tile 42: [30, 0, 1205, 0, 20], first (-65.2, -384.2) water 21.12 ground 20.00..20.00 skin 21.03
FAIL H (fault) a horse that does not scramble up a bank is caught in the river at 0 places
```
