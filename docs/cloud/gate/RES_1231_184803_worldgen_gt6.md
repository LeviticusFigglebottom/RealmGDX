# Result 1231_184803_worldgen_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-worldgen-five-try14-p4 @ 6ab138cb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: test_house_trades; test_towns_whole for dark_age (1 to 4); test_towns_whole for shattered_provinces (1 to 4), 18:51 UTC. **All else is free**: the plan dump, zz_dbg7, zz_dbg6, every_script_loads, the other three presets and the four last suites.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_house_trades | 6ab138cb | pass | 165 | 3.4 | 0 |

test_house_trades @ 6ab138cb, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS HT7 70 trades, each with its room  [[]]
PASS HT1 old_empire:1: 152 homes have a trade of their quarter
PASS HT2 old_empire:1: 0 of them have one next door that does the same
PASS HT3 old_empire:1: Fenothas has 25 trades in 64 homes  [[]]
PASS HT4 old_empire:1: none too often  [[]]
PASS HT5 old_empire:1: a keeper in every house, 3 of 152 with nobody at its trade  [[]]
     Fenothas { "scribe": 3, "spice_seller": 2, "cloth_seller": 2, "farrier": 1, "ploughman": 3, "carter": 6, "spinner": 4, "clock_mender": 2, "scales_keeper": 3, "wood_carver": 7, "rope_maker": 3, "book_binder": 1, "shepherd": 8, "thatcher": 3, "dairy": 2, "herb_woman": 2, "lamp_maker": 2, "net_maker": 2, "boatman": 2, "saddler": 1, "stitcher": 1, "wheelwright": 1, "healer": 1, "cook": 1, "fish_smoker": 1 }
PASS HT6 old_empire:1: twice the same
PASS P1 planted: a town of seamstresses is seen
PASS HT6 a country of number 3 has none
test_house_trades: PASS
```
