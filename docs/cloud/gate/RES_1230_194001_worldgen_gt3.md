# Result 1230_194001_worldgen_gt3 (final, 19:51 UTC, by GT3)
- branch: claude/prod-worldgen-five-try9 @ ba7d43f30; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**ba7d43f30a loads** (test_every_script_loads green, SCRIPT ERROR lines: 0).

**The crane stands whole:** `docs/cloud/gate/files/forms_1230_194001.jpg` on `claude/cloud-gt3-plans`, a drawn sheet of the voxels, no picture of the game. House, two wheels, jib, rope and load are there in all three seeds, with a lamp post, a capstan and goods that differ. Trimmed as loose: 48 voxels of the crane (49,569 before), none of the net loft (1052 before); nets hang under the loft.

**test_towns_on_river is on RES_1230_190413_worldgen_gt3:** green on 3e76960ece, whole output there; it does not run again.

**test_quarter_things: one row red of the seven before,** by 12 mm:

```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (2.5625, 4.8125)
```

settlement_rules.json says `"harbour_crane": [2.6, 4.8]` and it covers 4.8125 m; the test wants the rule at least as large and less than 0.11 larger, so 4.85 or 4.9 is right.

**zz_plan_dump: 15 plans, SCRIPT ERROR lines: 0.** The archive: branch `claude/cloud-gt3-plans`, `docs/cloud/gate/files/plans_1230_194001.tar.gz`. The lines with "  D ", "  A ", DUMP and TIME, uncut:

```
DUMP old_empire:1:5 settlement_hamlet_1 Draunbrook village of clanfolk, 18 houses, 1 quarters, ruled by -, river 129 m, water 999 m, walls 0, wealth 3
DUMP old_empire:1:5 settlement_hamlet_2 Ithenholt village of clanfolk, 18 houses, 1 quarters, ruled by -, river 311 m, water 999 m, walls 0, wealth 3
DUMP old_empire:1:5 settlement_hamlet_3 Ulogard hamlet of clanfolk, 5 houses, 1 quarters, ruled by -, river 560 m, water 999 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_4 Fenothas city of clanfolk, 125 houses, 11 quarters, ruled by realm, river 102 m, water 999 m, walls 101, wealth 3
  A prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40
DUMP old_empire:1:5 settlement_hamlet_5 Rosiador town of clanfolk, 66 houses, 6 quarters, ruled by -, river 1208 m, water 921 m, walls 0, wealth 3
DUMP old_empire:1:5 settlement_hamlet_6 Varuford village of clanfolk, 18 houses, 1 quarters, ruled by -, river 1636 m, water 999 m, walls 0, wealth 3
DUMP old_empire:1:5 settlement_hamlet_7 Draunbrook Landing hamlet of clanfolk, 5 houses, 1 quarters, ruled by -, river 45 m, water 45 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_8 Draunbrook Pit hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 217 m, water 999 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_9 Draunbrook Forge hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 284 m, water 999 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_10 Ithenholt Mill hamlet of clanfolk, 5 houses, 1 quarters, ruled by -, river 362 m, water 999 m, walls 0, wealth 0
DUMP old_empire:1:5 settlement_hamlet_11 Fenothas Forge hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 28 m, water 28 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_12 Fenothas Wood hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 271 m, water 999 m, walls 0, wealth 1
  A hamlet_13 quarter: the common ground lies 1.19 m off its land at (1103.789, -2781.853) (its land 119.56; pads (1102.6, -2781.1) 1.9/0.0 wide at 119.56, (1104.6, -2781.1) 1.9/0.0 wide at 119.56, (1106.6, -2781.1) 1.9/0.0 wide at 119.56, (1102.6, -2779.1) 1.9/0.0 wide at 119.56, (1104.6, -2779.1) 1.9/0.0 wide at 119.56, (1103.8, -2781.8) 2.2/0.0 wide at 121.02, (1105.8, -2781.2) 2.2/0.0 wide at 120.88, (1101.5, -2781.5) 2.2/0.0 wide at 120.81, (1103.5, -2781.8) 2.2/0.0 wide at 121.01, (1103.5, -2780.0) 2.2/0.0 wide at 120.85, (1104.2, -2781.8) 2.2/0.0 wide at 121.04, (1104.8, -2783.8) 2.2/0.0 wide at 121.24)
DUMP old_empire:1:5 settlement_hamlet_13 Rosiador Pit hamlet of clanfolk, 7 houses, 1 quarters, ruled by -, river 1162 m, water 999 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_14 Rosiador Mill hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 1396 m, water 999 m, walls 0, wealth 1
DUMP old_empire:1:5 settlement_hamlet_15 Varuford Tanyard hamlet of clanfolk, 6 houses, 1 quarters, ruled by -, river 1769 m, water 934 m, walls 0, wealth 0
TIME 100390 ms
```

**test_towns_whole, only=old_empire:1: one row red, one loose washing line;** the whole output:

```
     old_empire:1 city Fenothas: ford, 125 houses, 11 quarters, 2 gates, 0 faults
     old_empire:1 town Rosiador: mine, 66 houses, 6 quarters, 0 gates, 1 faults
PASS TW0 2 towns and cities in 1 journeys
FAIL TW1 nothing askew, open or loose: 1 faults  [old_empire:1 prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40]
PASS TW2 no twin gates: 0 faults
PASS TW3 the wall ends at the water in a tower: 0 faults
PASS TW4 no quarter of a handful: 0 faults
PASS TW5 nobody looks out of the town from the market: 0 faults
PASS TW6 no suburb in a row: 0 faults
PASS TW7 of the clans' homes 80 of 110 inside are tall, 0 of 4 outside
PASS P1 planted: a second gate beside the first is named
PASS P2 planted: a gate turned off its road is named
PASS P3 planted: a wall's end without its tower is named
PASS P4 planted: a way like a ruler is named
test_towns_whole: FAIL (1)
```

3 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| dump_forms | PASS | 53 | 3.0 | 2 |
| test_every_script_loads | PASS | 174 | 3.0 | 2 |
| test_quarter_things | **red** | 108 | 3.1 | 3 |
| test_towns_whole_old_empire_1 | **red** | 133 | 3.2 | 2 |
| zz_plan_dump.part1 | PASS | 149 | 3.2 | 3 |

test_quarter_things:
```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (2.5625, 4.8125)
```

test_towns_whole_old_empire_1:
```
FAIL TW1 nothing askew, open or loose: 1 faults  [old_empire:1 prop hamlet_5: washing_line at (1249.0, -2524.0) stands loose, 8.9 m from settlement_hamlet_5_b40]
test_towns_whole: FAIL (1)
```
