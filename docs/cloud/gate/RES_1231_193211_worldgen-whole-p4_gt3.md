# Result 1231_193211_worldgen-whole-p4_gt3 (final, 20:02 UTC, by GT3)
- branch: claude/prod-worldgen-five-try16-p4 @ f1dd6030b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Plans on `claude/cloud-gt3-plans`, docs/cloud/gate/files/: plans_1231_193211_a.tar.gz (old_empire:1:5), _b (free_cities:3:5).**

**test_every_script_loads is green: the parts under THEN may run.** Free: test_towns_whole for free_cities, frontier_colonies, dark_age, shattered_provinces; test_settlement_placement, test_hamlets_whole, test_house_trades, test_settlement_people. (test_quarter_things and old_empire 1 to 4 are mine.)

What zz_plan_dump prints of the towns:
```
  misses { "taken": 2130, "street": 250, "door": 9, "outline": 71, "row": 67 }
DUMP free_cities:3:5 settlement_hamlet_4 Varunmar town of clanfolk, 73 houses, 6 quarters, ruled by -, river 273 m, water 999 m, walls 0, wealth 3
  misses { "taken": 3836, "door": 27, "street": 387, "row": 272, "outline": 71, "wall_house": 2 }
DUMP free_cities:3:5 settlement_hamlet_5 Fenedor city of imperial, 287 houses, 15 quarters, ruled by realm, river 226 m, water 999 m, walls 365, wealth 3
  misses { "taken": 3492, "street": 448, "outline": 208, "door": 14, "wet": 24, "row": 107, "wall_wet": 3 }
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 112 houses, 9 quarters, ruled by realm, river 102 m, water 999 m, walls 93, wealth 3
  misses { "taken": 2562, "street": 235, "door": 19, "outline": 153, "row": 80 }
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 61 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
```

**test_quarter_things 185 of 185. test_towns_whole, old_empire 1 to 4: two reds,** TW5 (Caelawyn, old_empire:4: the way to the gate at (1436.5, 104.1) is straight) and TW10 (Ulormund, old_empire:3: four spots of one hole, 0.25 m deep, in the garrison yard); the lines stand uncut below. The other parts of this request are not run: 1231_200036_worldgen-whole2-p4 takes its place.

4 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 135 | 3.0 | 1 |
| test_quarter_things | PASS | 80 | 3.1 | 2 |
| test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4 | **red** | 321 | 3.4 | 2 |
| zz_plan_dump.free_cities_3_5 | PASS | 123 | 3.2 | 2 |
| zz_plan_dump.old_empire_1_5 | PASS | 107 | 3.2 | 2 |

test_towns_whole_only_old_empire_1_old_empire_2_old_empire_3_old_empire_4:
```
FAIL TW5 nobody looks out of the town from the market: 1 faults  [old_empire:4 Caelawyn: the way to the gate at (1436.5, 104.1) is straight (2.9 m aside at most, 89 m long)]
FAIL TW10 no hole in a yard: 4 faults  [old_empire:3 Ulormund: a hole 0.25 m deep in garrison at (-2870.1, -1695.6); old_empire:3 Ulormund: a hole 0.25 m deep in garrison at (-2869.4, -1695.6); old_empire:3 Ulormund: a hole 0.25 m deep in garrison at (-2867.9, -1694.9); old_empire:3 Ulormund: a hole 0.25 m deep in garrison at (-2867.1, -1694.9)]
test_towns_whole: FAIL (2)
```
