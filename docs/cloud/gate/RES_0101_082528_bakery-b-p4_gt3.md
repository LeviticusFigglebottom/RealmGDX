# Result 0101_082528_bakery-b-p4_gt3 (FINAL, 10:46 UTC, by GT3)
- branch: claude/prod-rooms-bakery-p4 @ 9ba3c1025; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**ROOMS' bakery on 9ba3c1025d: test_homes_enter green; test_town_trade_rooms red in VR4 alone, at cottage_sw:** eight pieces tell of the trade, and four more have words without standing there: receipts, larder, cat, bed. Once more follows. test_home_visits is not in this tree as a suite to run here, nor test_life_house_outside: not found.
```
FAIL VR4 cottage_sw 8 pieces tell of the trade  [["hearth", "counter", "oven", "bread", "trough", "flour", "barrel", "chest"]; words for what is not there ["receipts", "larder", "cat", "bed"]]
```

**superseded by 0101_104319_bakery-c-p4 (7aae638735): test_town_trade_rooms, test_town_home_country, test_life_house_inside, test_home_visits play there, GT3. FINAL here.**

1 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_homes_enter | PASS | 125 | 4.6 | 1 |
| test_town_trade_rooms | **red** | 217 | 5.0 | 1 |

test_town_trade_rooms:
```
FAIL VR4 cottage_sw 8 pieces tell of the trade  [["hearth", "counter", "oven", "bread", "trough", "flour", "barrel", "chest"]; words for what is not there ["receipts", "larder", "cat", "bed"]]
```
