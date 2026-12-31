# Result 1231_180017_worldgen_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-worldgen-five-try13 @ b7847016; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_house_trades; test_towns_whole only=dark_age:1..4; test_towns_whole only=shattered_provinces:1..4, 18:03 UTC. **All else is free**, the other three town parts and every_script_loads too.

**test_house_trades: HT4 and HT5 red, the rest green** (old_empire:1, whole output below; the suite is new, there is no older run to compare).
- **HT4**: the wood carver is too frequent in five towns, in Fenothas the scribe as well. There: 11 wood carvers where the test lets 8 be (`most` 10, 69 homes), 7 scribes where it lets 6 be (`most` 14). The wood carver stands in the list `any`, so every quarter can draw it; that may be why it is the same trade in all five (read in the table, not tried).
- **HT5**: every lived-in house has its keeper (the list of empty ones is empty). Red is the second half of the row: in 29 of 158 homes (18 %) nobody works at the house's own trade, 10 % is allowed.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_house_trades | b7847016 | **FAIL** rc=1 | 146 | 3.4 | 0 |

**test_house_trades** @ b7847016 (rc=1, 146 s)
```
FAIL HT4 old_empire:1: none too often  [["Draunbrook wood_carver", "Ithenholt wood_carver", "Fenothas scribe", "Fenothas wood_carver", "Rosiador wood_carver", "Varuford wood_carver"]]
FAIL HT5 old_empire:1: a keeper in every house, 29 of 158 with nobody at its trade  [[]]
test_house_trades: FAIL (2)
```

test_house_trades @ b7847016, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 158 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 24 trades in 69 homes  [[]]
FAIL HT4 old_empire:1: none too often  [["Draunbrook wood_carver", "Ithenholt wood_carver", "Fenothas scribe", "Fenothas wood_carver", "Rosiador wood_carver", "Varuford wood_carver"]]
FAIL HT5 old_empire:1: a keeper in every house, 29 of 158 with nobody at its trade  [[]]
     Fenothas { "scribe": 7, "spice_seller": 4, "cloth_seller": 2, "scales_keeper": 4, "saddler": 2, "wood_carver": 11, "clock_mender": 1, "spinner": 4, "rope_maker": 2, "carter": 7, "book_binder": 1, "shepherd": 7, "healer": 3, "ploughman": 2, "rug_weaver": 1, "herb_woman": 1, "joiner": 1, "lamp_maker": 1, "painter": 2, "widow_of_means": 1, "farrier": 2, "cook": 1, "boatman": 1, "stitcher": 1 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: FAIL (2)
```
