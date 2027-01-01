# Result 0101_104319_bakery-c-p4_gt3 (FINAL, 13:09 UTC, by GT3)
- branch: claude/prod-rooms-bakery-p4 @ 7aae63873; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_town_home_country, test_town_trade_rooms

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_life_house_inside | **red** | 144 | 4.5 | 1 |
| test_town_home_country | PASS | 353 | 5.2 | 2 |
| test_town_trade_rooms | PASS | 370 | 5.0 | 2 |

test_life_house_inside:
```
FAIL HI0 New Journey boots; each house has an inside with a bed, a chest and a hearth  [without: ["s216172782113783831:settlement_hamlet_1_b28", "s216172782113783847:settlement_hamlet_2_b12", "s216172782113783836:settlement_hamlet_3_b9"]]
```
