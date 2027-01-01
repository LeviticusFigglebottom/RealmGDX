# Result 0101_104319_bakery-c-p4_gt3 (FINAL, 13:15 UTC, by GT3)
- branch: claude/prod-rooms-bakery-p4 @ 7aae63873; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

test_town_home_country and test_town_trade_rooms green. **test_home_visits is not in this branch** (no file of that name on 7aae638735), so it cannot be run here. **FINAL.**

**test_life_house_inside RED in HI0:** three houses of the hamlets (settlement_hamlet_1_b28, settlement_hamlet_2_b12, settlement_hamlet_3_b9) are without a bed, a chest or a hearth; the suite stops there. GT3 saw the very same three houses on c46dc4d61 (interface-build), and the suite GREEN with 17 rows on cloud-z-p4 5e70e959e and on rooms-inside 0110c22acc. This branch has neither of these two in it, so the red is most likely its older base and not the bakery; a join with Z's tip would show it.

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
