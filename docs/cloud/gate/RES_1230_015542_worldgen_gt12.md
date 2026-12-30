# Result 1230_015542_worldgen_gt12 (complete, by GT12, 06:34 UTC)
- branch: claude/prod-worldgen-number4 @ 580f8a80db; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **16 pass, 21 not, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT12, 04:36 UTC, from the end of GT11's "still to come"** (claimed at 02:07, not begun): the suites named here. GT11 keeps the other nine: test_biome_looks, test_dress_countries, test_modkit_pack_e2e, test_n_angling_e2e, test_poi_setpieces, test_post_rail, test_site_puzzles_by_hand, test_we_settlement_sky, test_wide_journey. If GT11 has begun one of mine, both rows count.

**test_wide_country, both red rows: the test's, not old journeys'.** Line 293 lays its "near" country with `Inputs.build(1, rows, 0, {})`, without a number, and so gets the new default, the wide one; a 2,000 m country can no longer come out, and the plant after it has nothing to catch. Cure: name the old number there. Journeys already begun are asked by test_country_kept, green on this commit (GT11). Not run on the base; not repeated.

**Also taken by GT12, 04:52 UTC:** the 18 suites of the request that no RES file names (the settlement suites, quarters, road_days, place_works, street_net, town ...); see the list above.

**05:06 UTC:** test_region_pages and test_place_room given back: GT11 has the one and runs the other in four parts. The bases of test_roadside (green) and test_region_sites (red) are GT11's.

**test_region_sites, "the same seed and plan give the same sites": not a time.** The row compares two digests only (test_region_sites.gd:78); the milliseconds in it are just told. A second design from the same seed and plan gives OTHER sites than the first, on 580f8a80 (first digest 394e7047fdbe4d0b, twice) and on the base 62c9a3d8 (b9ee823826c68a2c). So it is older than the switch, but it wants a look: either the test hands the second design something else than the first had, or the laying of sites hangs on more than seed and plan.

**test_we_roof_every_km RK1 (corrected 06:08 UTC):** red on the base too, but the switch makes it about ten times worse. The figure is all the road that lies more than 500 m from any roof, not one stretch: nine seeds have 29 to 836 m of it on 62c9a3d8 and 4.4 to 12.1 km on 580f8a80.

**A red of the settlement suites gets its run on 62c9a3d8 instead of a repeat:** they ask plans, which come out alike each time.

**So far (05:36 UTC).** test_quarters and test_settlement_animals are green on 62c9a3d8 (hub, RES_1229_232111_worldgen_gt11): the switch's. test_settlement_start and test_settlement_services say the same thing from two sides: **from hamlet_6 on, the wide country's hamlets have no inn and no bed** (seed 1: hamlet_6 to hamlet_11; seed 2 likewise), so a journey cannot begin there; either these hamlets are meant to be without, and the two tests must ask only those near home, or their inns are missing. test_walk_smooth: two rows of the settlement at a gallop (crowds@30, load@60), the standing foot moves at 0.54 and 0.56 of the body's speed; its base run follows.

**Bases run (06:08 UTC).** Green on 62c9a3d8, so the switch's: test_settlement_looks, _services, _start, _tiers, _voice, test_town_duties, test_town_pride (and test_quarters, _animals, above). Red there too: test_settlement_placement (2 faults and one plant not caught on the base; 16 faults and two plants with the switch).
test_settlement_doors was killed for memory at about 10 GB beside one other game: no verdict, though two rows of seed 1 were red by then. It runs again alone, on both.

**test_settlement_planner:** green on 62c9a3d8 in 286 s (RES_1229_232111_worldgen_gt11); here red, and 2148 s beside one to two other games. One row is a time (547.5 ms a settlement, gate 400). Several rows ask for what the older villages are made of (their shapes: every one is "" here; the string along the road; landmark; density): villages made of quarters do not have these words, so the lane must say for each whether the row or the country is to change. The first two do not hang on that: 1 of 40 dungeon entrances does not face its trail on an allowed pad, and 40 faults in footprints, roads, doors, pads and reach.

**Last rows (06:36 UTC).** test_walk_smooth is green on 62c9a3d8 (961 s): the two gallop rows are the switch's, or the load's: on 580f8a80 other suites ran beside it one after another (05:03 to 05:23), on the base only the end of one. GT11 has it on its list once more alone on 580f8a80; that decides. test_settlement_doors alone, 580f8a80: two rows of seed 1, 2 of 199 doors do not face their street and one has no clear way before its step; these are green on the base. The base's own red (seed 2, 30 of 39 doorways walked) is the known one that HeroWay's cure d487f9c61 mends. GT12 has nothing more to run of this request.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_place_works | 580f8a80 | pass | 143 | 3.2 | 0 | 1 |
| test_quarters | 580f8a80 | **FAIL** rc=1 | 297 | 3.3 | 0 | 2 |
| test_region_sites | 580f8a80 | **FAIL** rc=1 | 337 | 4.1 | 0 | 2 |
| test_road_days | 580f8a80 | pass | 161 | 3.3 | 0 | 2 |
| test_roadside | 580f8a80 | **FAIL** rc=1 | 227 | 3.8 | 0 | 1 |
| test_settlement_actors | 580f8a80 | pass | 173 | 3.2 | 0 | 2 |
| test_settlement_animals | 580f8a80 | **FAIL** rc=1 | 142 | 3.2 | 0 | 2 |
| test_settlement_doors.alone | 580f8a80 | **FAIL** rc=1 | 298 | 10.2 | 0 | 0 |
| test_settlement_doors | 580f8a80 | **killed (memory?)** rc=-9 | 321 | 9.9 | 0 | 1 |
| test_settlement_doors.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 190 | 6.4 | 0 | 0 |
| test_settlement_looks | 580f8a80 | **FAIL** rc=1 | 307 | 3.2 | 0 | 1 |
| test_settlement_looks.on_base_62c9a3d8 | 44d8c16e | pass | 92 | 3.2 | 0 | 2 |
| test_settlement_people | 580f8a80 | pass | 157 | 3.2 | 0 | 2 |
| test_settlement_placement | 580f8a80 | **FAIL** rc=1 | 379 | 3.3 | 0 | 1 |
| test_settlement_placement.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 163 | 3.2 | 0 | 2 |
| test_settlement_places | 580f8a80 | pass | 92 | 3.2 | 0 | 2 |
| test_settlement_planner | 580f8a80 | **FAIL** rc=1 | 2148 | 3.3 | 0 | 2 |
| test_settlement_services | 580f8a80 | **FAIL** rc=1 | 138 | 3.2 | 0 | 1 |
| test_settlement_services.on_base_62c9a3d8 | 44d8c16e | pass | 104 | 3.2 | 0 | 2 |
| test_settlement_start | 580f8a80 | **FAIL** rc=1 | 134 | 3.2 | 0 | 1 |
| test_settlement_start.on_base_62c9a3d8 | 44d8c16e | pass | 102 | 3.2 | 0 | 2 |
| test_settlement_tiers | 580f8a80 | **FAIL** rc=1 | 827 | 3.3 | 0 | 1 |
| test_settlement_tiers.on_base_62c9a3d8 | 44d8c16e | pass | 331 | 3.3 | 0 | 2 |
| test_settlement_voice | 580f8a80 | **FAIL** rc=1 | 165 | 3.2 | 0 | 2 |
| test_settlement_voice.on_base_62c9a3d8 | 44d8c16e | pass | 82 | 3.2 | 0 | 2 |
| test_street_net | 580f8a80 | pass | 142 | 3.2 | 0 | 2 |
| test_town_duties | 580f8a80 | **FAIL** rc=1 | 498 | 3.2 | 0 | 2 |
| test_town_duties.on_base_62c9a3d8 | 44d8c16e | pass | 130 | 3.2 | 0 | 2 |
| test_town_pride | 580f8a80 | **FAIL** rc=1 | 421 | 3.2 | 0 | 2 |
| test_town_pride.on_base_62c9a3d8 | 44d8c16e | pass | 102 | 3.2 | 0 | 2 |
| test_walk_smooth | 580f8a80 | **FAIL** rc=2 | 1195 | 9.2 | 0 | 0 |
| test_walk_smooth.on_base_62c9a3d8 | 44d8c16e | pass | 961 | 9.2 | 0 | 0 |
| test_we_road_ahead | 580f8a80 | pass | 235 | 4.6 | 0 | 2 |
| test_we_roof_every_km | 580f8a80 | **FAIL** rc=1 | 939 | 3.2 | 0 | 2 |
| test_we_roof_every_km.on_base_62c9a3d8 | 44d8c16e | **FAIL** rc=1 | 307 | 3.2 | 0 | 2 |
| test_wide_country | 580f8a80 | **FAIL** rc=1 | 183 | 3.2 | 0 | 1 |
| test_wild_monsters | 580f8a80 | pass | 116 | 3.2 | 0 | 0 |

**test_quarters** @ 580f8a80 (rc=1, 297 s)
```
FAIL seed 1 hamlet_5 is one quarter: []
FAIL seed 1 hamlet_8: no fault ["hamlet_8 quarter: the common ground lies 1.94 m off its land at (472.8492, -646.4995)"]
FAIL seed 3 hamlet_3: no fault ["hamlet_3 quarter q0 pens: its middle is a water_trough, not its great_pens"]
FAIL seed 3 hamlet_5 is one quarter: []
FAIL seed 4 hamlet_5 is one quarter: []
QUARTERS: 5 FAILED
```

**test_region_sites** @ 580f8a80 (rc=1, 337 s)
```
FAIL the same seed and plan give the same sites (digest 394e7047fdbe4d0b; a second design 40761 ms, its site plan 29898.4 ms)
FAIL off a built page the design levels the site's pads: on the yard 0.000 m off at worst, everywhere round it 1.264 m (CALLERS.md's 0.78 m), mean 0.062 m (was 0.226); the yard's material 374 of 374 points
REGION SITES: 2 FAILED
```

**test_roadside** @ 580f8a80 (rc=1, 227 s)
```
FAIL milestones every 200 m along the highroads from the hub, styled by their kingdom (36 of 38 stand) []
ROADSIDE: 1 FAILED
```

**test_settlement_animals** @ 580f8a80 (rc=1, 142 s)
```
FAIL seed 1: the trade and buildings call for their animals (settlement_hamlet_1 inn: horse/mule; settlement_hamlet_2 inn: horse/mule; settlement_hamlet_3 inn: horse/mule; settlement_hamlet_3 grain: oxen; settlement_hamlet_4 inn: horse/mule; settlement_hamlet_5: sheep; settlement_hamlet_5 inn: horse/mule; settlement_hamlet_5 grain: oxen)
FAIL seed 1: settlement_hamlet_4: after 8 s with a viewer circling, every animal is inside its pen (worst 0.00 m past the fence) and out of the walls
FAILED (2)
```

**test_settlement_doors.alone** @ 580f8a80 (rc=1, 298 s)
```
FAIL seed 1: 197 of 199 doors face their street
FAIL seed 1: 198 of 199 have a clear way at knee height from the step before the door to the street
SETTLEMENT DOORS: 2 FAILED
```

**test_settlement_doors** @ 580f8a80 (rc=-9, 321 s)
```
FAIL seed 1: 197 of 199 doors face their street
FAIL seed 1: 198 of 199 have a clear way at knee height from the step before the door to the street
```

**test_settlement_doors.on_base_62c9a3d8** @ 44d8c16e (rc=1, 190 s)
```
FAIL seed 2: the player's body walks in through 30 of 39 doorways and stands on the floor inside, at least 0.90 m in (worst 0.01 m off the floor line, slowest 151 frames)
SETTLEMENT DOORS: 1 FAILED
```

**test_settlement_looks** @ 580f8a80 (rc=1, 307 s)
```
FAIL plots_of: 234 plots, every one sound (33 faults)
```

**test_settlement_placement** @ 580f8a80 (rc=1, 379 s)
```
FAIL nothing loose, nothing askew: 16 faults { "hamlet_3": 12, "hamlet_2": 1, "hamlet_1": 3 }
FAIL a well in the middle of the way is caught
FAIL a missing run is caught
SUMMARY 3 FAILED
```

**test_settlement_placement.on_base_62c9a3d8** @ 44d8c16e (rc=1, 163 s)
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```

**test_settlement_planner** @ 580f8a80 (rc=1, 2148 s)
```
FAIL 40 of 40 dungeon sites have an entrance, 39 facing their trail on allowed pads
FAIL 40 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 40 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 1 settlement_hamlet_1", "seed 1 settlement_hamlet_2", "seed 1 settlement_hamlet_3", "seed 1 settlement_hamlet_4", "seed 1 settlement_hamlet_5", "seed 2 settlement_hamlet_1", "seed 2 settlement_hamlet_2", "seed 2 settlement_hamlet_5", "seed 3 settlement_hamlet_1", "seed 3 settlement_hamlet_2", "seed 3 settlement_hamlet_3", "seed 3 settlement_hamlet_5", "seed 4 settlement_hamlet_2", "seed 4 settlement_hamlet_3", "see
FAIL planted: hamlets that string out along the road are found (0)
FAIL every shape a village may have is met (villages of each: { "": 30 }), and none spills down the road []
FAIL settlement.density 3: 6 settlements (default 5)
FAIL rural_spread 2 spreads the plots over 20 settlements of seeds 1 to 4: mean distance from the centre 26.2 m (default 25.9 m), mean nearest neighbour 16.2 m (default 16.1 m)
FAIL identity_strength 0: valid and repeatable
FAIL the planner costs 547.5 ms a settlement at load (gate 400 ms)
SETTLEMENT PLANNER: 9 FAILED
```

**test_settlement_services** @ 580f8a80 (rc=1, 138 s)
```
FAIL settlement_hamlet_10: stall settlement_hamlet_10_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL settlement_hamlet_6 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_7 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_8 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_9 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_10 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_11 has an inn of its own (plots.inn_roads 1)
FAIL seed 1: no two settlements have the same price table
FAIL settlement_hamlet_12: stall settlement_hamlet_12_s0 sells tools_weapons 48 (Belorgard 48) iron 25 (Belorgard 28) 
FAIL settlement_hamlet_6 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_7 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_8 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_9 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_10 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_11 has an inn of its own (plots.inn_roads 1)
FAIL settlement_hamlet_12 has an inn of its own (plots.inn_roads 1)
FAIL seed 2: no two settlements have the same price table
SETTLEMENT SERVICES: 17 FAILED
```

**test_settlement_start** @ 580f8a80 (rc=1, 134 s)
```
FAIL seed 1: hamlet_5 has an inn bed 121 m from the arrival, and the knob takes "hamlet_5"
FAIL seed 1: hamlet_6 has an inn bed inf m from the arrival, and the knob takes "hamlet_6"
FAIL seed 1: hamlet_7 has an inn bed inf m from the arrival, and the knob takes "hamlet_7"
FAIL seed 1: hamlet_8 has an inn bed inf m from the arrival, and the knob takes "hamlet_8"
FAIL seed 1: hamlet_9 has an inn bed inf m from the arrival, and the knob takes "hamlet_9"
FAIL seed 1: hamlet_10 has an inn bed inf m from the arrival, and the knob takes "hamlet_10"
FAIL seed 1: hamlet_11 has an inn bed inf m from the arrival, and the knob takes "hamlet_11"
FAIL seed 2: hamlet_6 has an inn bed inf m from the arrival, and the knob takes "hamlet_6"
FAIL seed 2: hamlet_7 has an inn bed inf m from the arrival, and the knob takes "hamlet_7"
FAIL seed 2: hamlet_8 has an inn bed inf m from the arrival, and the knob takes "hamlet_8"
FAIL seed 2: hamlet_9 has an inn bed inf m from the arrival, and the knob takes "hamlet_9"
FAIL seed 2: hamlet_10 has an inn bed inf m from the arrival, and the knob takes "hamlet_10"
FAIL seed 2: hamlet_11 has an inn bed inf m from the arrival, and the knob takes "hamlet_11"
FAIL seed 2: hamlet_12 has an inn bed inf m from the arrival, and the knob takes "hamlet_12"
SETTLEMENT START: 14 FAILED
```

**test_settlement_tiers** @ 580f8a80 (rc=1, 827 s)
```
FAIL a hamlet has its homes, no wall and no ward (0 of 5)
FAIL every raised place takes the town layer (20 of 12)
FAIL every town, city and metropolis of seeds 1 to 4 is sound (1 faults)
FAIL they hold their homes: 8 of 20 below three quarters of their tier's least
FAIL walled: 12 of 20, every road leaves by a gate or a gap (0 not)
```

**test_settlement_voice** @ 580f8a80 (rc=1, 165 s)
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
TEST settlement_voice FAIL (10 checks, 1 failed)
```

**test_town_duties** @ 580f8a80 (rc=1, 498 s)
```
FAIL each has all its duties; lacking 10: ["hearthfolk village of seed 1: stable", "fjordfolk village of seed 1: guard_tower", "imperial village of seed 1: stable", "clanfolk village of seed 1: guard_tower", "fenfolk village of seed 1: stable", "wellfolk village of seed 1: guard_tower", "steppe_riders village of seed 1: stable", "canopy_kin village of seed 1: guard_tower", "hedgefolk village of seed 1: stable", "forgefolk village of seed 1: guard_tower"]
FAIL a smithy, a watch and a stable are built in each; not in 10: ["hearthfolk village of seed 1: no stable", "fjordfolk village of seed 1: no watch", "imperial village of seed 1: no stable", "clanfolk village of seed 1: no watch", "fenfolk village of seed 1: no stable", "wellfolk village of seed 1: no watch", "steppe_riders village of seed 1: no stable", "canopy_kin village of seed 1: no watch", "hedgefolk village of seed 1: no stable", "forgefolk village of seed 1: no watch"]
SUMMARY 2 FAILED
```

**test_town_pride** @ 580f8a80 (rc=1, 421 s)
```
FAIL PR2 three places, three sorts, in 0 of 12 countries
FAIL PR7 its people say it, its neighbours say it otherwise, nobody twice  [["Testhamford: first \'With. There\'s nothing to discuss.\', own 1, near 1 of 6"]]
RESULT town_pride 2 FAILED
```

**test_walk_smooth** @ 580f8a80 (rc=2, 1195 s)
```
  [FAIL] crowds@30 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.54 of the body's speed, 0 frames a foot jumps
  [FAIL] load@60 settlement at a gallop 18-33 m feet -- the standing foot moves at 0.56 of the body's speed, 0 frames a foot jumps
```

**test_we_roof_every_km** @ 580f8a80 (rc=1, 939 s)
```
FAIL RK1 seed 1: no kilometre of road without a roof  [12080 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [7122 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [4382 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [8907 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [6613 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [9851 m bare]
FAIL RK1 seed 15: no kilometre of road without a roof  [5274 m bare]
FAIL RK1 seed 23: no kilometre of road without a roof  [10970 m bare]
FAIL RK1 seed 31: no kilometre of road without a roof  [9588 m bare]
FAIL RK1 seed 42: no kilometre of road without a roof  [7859 m bare]
```

**test_we_roof_every_km.on_base_62c9a3d8** @ 44d8c16e (rc=1, 307 s)
```
FAIL RK1 seed 1: no kilometre of road without a roof  [836 m bare]
FAIL RK1 seed 2: no kilometre of road without a roof  [595 m bare]
FAIL RK1 seed 3: no kilometre of road without a roof  [50 m bare]
FAIL RK1 seed 5: no kilometre of road without a roof  [331 m bare]
FAIL RK1 seed 7: no kilometre of road without a roof  [650 m bare]
FAIL RK1 seed 11: no kilometre of road without a roof  [49 m bare]
FAIL RK1 seed 15: no kilometre of road without a roof  [721 m bare]
FAIL RK1 seed 23: no kilometre of road without a roof  [29 m bare]
FAIL RK1 seed 31: no kilometre of road without a roof  [145 m bare]
FAIL RK1 seed 42: no kilometre of road without a roof  [1668 m bare]
```

**test_wide_country** @ 580f8a80 (rc=1, 183 s)
```
  [FAIL] a journey begun before keeps the near country
  [FAIL] planted: a country chosen by nearness alone is caught
```
