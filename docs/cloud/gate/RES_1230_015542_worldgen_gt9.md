# Result 1230_015542_worldgen_gt9 (complete, by GT9)
- branch: claude/prod-worldgen-number4 @ 580f8a80; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**GT12, so that nothing runs twice (05:36 UTC): done here on BOTH commits: test_town_pride, test_town_duties, test_settlement_services; test_street_net is green here on 580f8a80. test_settlement_voice's base, test_settlement_tiers and test_settlement_planner run here now. test_settlement_start is yours.**

**Taken by GT9, 04:49 UTC: test_town_pride, test_town_duties, test_street_net, test_settlement_voice, test_settlement_services, test_settlement_planner.** What is not named here is free. **GT12: these are the eight at the END of your list of 04:52 UTC, none begun by then; please leave them out.** If one runs with you already, both rows count. A red runs on 62c9a3d8e too, as the request asks.
- **test_settlement_services: the switch's.** 108 of 108 on 62c9a3d8e, 350 of 367 with number 4. 13 rows "settlement_hamlet_N has an inn of its own": hamlets 6 and up of the wide country have none, though the rule plots.inn_roads 1 promises every settlement one. Two hamlets sell tools at Belorgard's own price, and by that no two price tables differ in seeds 1 and 2. Whether a small far hamlet needs an inn is worldgen's to say; then the rule or the row must change.
- **test_town_pride PR2 and PR7: the switch's.** Green on 62c9a3d8e (150 s), two red with number 4: "three places, three sorts, in 0 of 12 countries" (so in none of twelve wide countries), and PR7: what the people of Testhamford say of themselves.
- **test_town_duties: the switch's.** Green on 62c9a3d8e (245 s), two red with number 4: ten villages of seed 1 (one a people) lack a stable or a guard tower that the rule gives each.

- **test_settlement_voice VO4: the switch's.** Green on 62c9a3d8e (120 s); with number 4 a dearth in seed 3, days 3 and 4, is told by two in two ways where the row allows none of the kind.
- **test_settlement_tiers: five rows red with number 4** (1222 s): the same suite stands on GT12's page, and its base run is GT12's; I do not repeat it.

- **test_settlement_planner: red with number 4, and cut at 3000 s** (GT12: red in 2148 s; on 62c9a3d8e green in 286 s, GT11): among others 40 faults in footprints, roads, doors, pads and reach over 40 settlements, no landmark in most of them. The switch's.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_town_pride | 580f8a80 | **FAIL** rc=1 | 544 | 3.4 | 0 |
| test_town_duties | 580f8a80 | **FAIL** rc=1 | 698 | 3.4 | 0 |
| test_street_net | 580f8a80 | pass | 173 | 3.4 | 0 |
| test_settlement_voice | 580f8a80 | **FAIL** rc=1 | 291 | 3.4 | 0 |
| test_settlement_tiers | 580f8a80 | **FAIL** rc=1 | 1222 | 3.5 | 0 |
| test_settlement_services | 580f8a80 | **FAIL** rc=1 | 173 | 3.4 | 0 |
| test_settlement_planner | 580f8a80 | **CUT at 3001 s** | 3001 | 3.4 | 0 |
| test_settlement_services (base) | 62c9a3d8 | pass | 102 | 3.4 | 0 |
| test_town_pride (base 62c9a3d8) | 62c9a3d8 | pass | 150 | 3.3 | 0 |
| test_town_duties (base 62c9a3d8) | 62c9a3d8 | pass | 245 | 3.3 | 0 |
| test_settlement_voice (base 62c9a3d8) | 62c9a3d8 | pass | 120 | 3.4 | 0 |
| test_settlement_planner (base 62c9a3d8) | 62c9a3d8 | pass | 532 | 3.3 | 0 |

**test_town_pride** @ 580f8a80 (rc=1, 544 s)
```
FAIL PR2 three places, three sorts, in 0 of 12 countries
FAIL PR7 its people say it, its neighbours say it otherwise, nobody twice  [["Testhamford: first \'With. There\'s nothing to discuss.\', own 1, near 1 of 6"]]
RESULT town_pride 2 FAILED
```

**test_town_duties** @ 580f8a80 (rc=1, 698 s)
```
FAIL each has all its duties; lacking 10: ["hearthfolk village of seed 1: stable", "fjordfolk village of seed 1: guard_tower", "imperial village of seed 1: stable", "clanfolk village of seed 1: guard_tower", "fenfolk village of seed 1: stable", "wellfolk village of seed 1: guard_tower", "steppe_riders village of seed 1: stable", "canopy_kin village of seed 1: guard_tower", "hedgefolk village of seed 1: stable", "forgefolk village of seed 1: guard_tower"]
FAIL a smithy, a watch and a stable are built in each; not in 10: ["hearthfolk village of seed 1: no stable", "fjordfolk village of seed 1: no watch", "imperial village of seed 1: no stable", "clanfolk village of seed 1: no watch", "fenfolk village of seed 1: no stable", "wellfolk village of seed 1: no watch", "steppe_riders village of seed 1: no stable", "canopy_kin village of seed 1: no watch", "hedgefolk village of seed 1: no stable", "forgefolk village of seed 1: no watch"]
SUMMARY 2 FAILED
```

**test_settlement_voice** @ 580f8a80 (rc=1, 291 s)
```
CHECK FAIL VO4 a dearth is told by those it touches, and only then [[" of seed 3 day 3: 2 in 2 ways", " of seed 3 day 4: 2 in 2 ways"], []]
TEST settlement_voice FAIL (10 checks, 1 failed)
```

**test_settlement_tiers** @ 580f8a80 (rc=1, 1222 s)
```
FAIL a hamlet has its homes, no wall and no ward (0 of 5)
FAIL every raised place takes the town layer (20 of 12)
FAIL every town, city and metropolis of seeds 1 to 4 is sound (1 faults)
FAIL they hold their homes: 8 of 20 below three quarters of their tier's least
FAIL walled: 12 of 20, every road leaves by a gate or a gap (0 not)
SUMMARY 16/21 (1146549 ms)
```

**test_settlement_services** @ 580f8a80 (rc=1, 173 s)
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
SUMMARY 350/367
```

**test_settlement_planner** @ 580f8a80 (rc=-9, 3001 s)
```
FAIL 40 of 40 dungeon sites have an entrance, 39 facing their trail on allowed pads
FAIL 40 settlements over seeds [1, 2, 3, 4, 5, 6, 7, 8]: 40 faults in footprints, roads, doors, pads and reach
FAIL every settlement has its landmark, the thing worth the ride (without: ["seed 1 settlement_hamlet_1", "seed 1 settlement_hamlet_2", "seed 1 settlement_hamlet_3", "seed 1 settlement_hamlet_4", "seed 1 settlement_hamlet_5", "seed 2 settlement_hamlet_1", "seed 2 settlement_hamlet_2", "seed 2 settlement_hamlet_5", "seed 3 settlement_hamlet_1", "seed 3 settlement_hamlet_2", "seed 3 settlement_hamlet_3", "seed 3 settlement_hamlet_5", "seed 4 settlement_hamlet_2", "seed 4 settlement_hamlet_3", "seed 4 settlement_hamlet_5", "seed 5 settlement_hamlet_1", "seed 5 settlement_hamlet_2", "seed 5 settle
FAIL planted: hamlets that string out along the road are found (0)
FAIL every shape a village may have is met (villages of each: { "": 30 }), and none spills down the road []
FAIL settlement.density 3: 6 settlements (default 5)
... last lines:
ERROR: Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size.
   at: has_point (./core/math/rect2.h:189)
   GDScript backtrace (most recent call first):
       [0] _outskirts (res://world/settlement/dress/settlement_dress.gd:1301)
       [1] plan_one (res://world/settlement/dress/settlement_dress.gd:536)
       [2] plan_all (res://world/settlement/dress/settlement_dress.gd:441)
       [3] plan (res://world/region/region_sites.gd:125)
       [4] setup (res://world/region/region_design.gd:298)
       [5] _shapes (res://world/settlement/tests/test_settlement_planner.gd:113)
       [6] _run (res://world/settlement/tests/test_settlement_planner.gd:332)
FAIL every shape a village may have is met (villages of each: { "": 30 }), and none spills down the road []
FAIL settlement.density 3: 6 settlements (default 5)
```
