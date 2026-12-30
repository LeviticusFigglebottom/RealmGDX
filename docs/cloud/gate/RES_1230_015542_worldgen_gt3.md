# Result 1230_015542_worldgen_gt3 (final, 05:49 UTC, by GT3)
- branch: claude/prod-worldgen-r29 (the base of 580f8a80) @ 62c9a3d8e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

- GT3 helps GT12 with three runs on the BASE 62c9a3d8e, 05:40 UTC: test_settlement_placement, test_settlement_services, test_we_roof_every_km.

- **test_settlement_placement on the base: red as well, but smaller.** "nothing loose, nothing askew": 2 faults here (way 1, hamlet_1 1) against 16 on 580f8a80 (GT12: hamlet_3 12, hamlet_2 1, hamlet_1 3). "a well in the middle of the way is caught" is red on both. So the row is old, 14 more faults come with the wide country.
- **test_settlement_services on the base: GREEN.** Its red on 580f8a80 (GT12) comes with the switch.

- **test_we_roof_every_km on the base: red too, but milder.** RK1 falls on ten seeds with 29 to 1,668 m bare (seed 42 the worst, one other over 800); on 580f8a80 nine seeds have 4.4 to 12.1 km (GT12). 30 of 40 green on the base, 255 s there against 939 s with the wide country. The row is old, the kilometres come with the switch.
- **All three are done, 05:41 UTC.**

- **test_settlement_voice and test_settlement_tiers on the base: GREEN** (74 s, 257 s). Their reds on 580f8a80 (GT12) come with the switch.

- **test_town_pride and test_town_duties on the base: GREEN.** Their reds on 580f8a80 (GT12) come with the switch. GT3's seven base runs are done.

5 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_settlement_placement.on_base_62c9a3d8 | **red** | 141 | 3.2 | 0 |
| test_settlement_services.on_base_62c9a3d8 | PASS | 87 | 3.2 | 1 |
| test_settlement_tiers.on_base_62c9a3d8 | PASS | 257 | 3.3 | 0 |
| test_settlement_voice.on_base_62c9a3d8 | PASS | 74 | 3.2 | 1 |
| test_town_duties.on_base_62c9a3d8 | PASS | 111 | 3.2 | 0 |
| test_town_pride.on_base_62c9a3d8 | PASS | 87 | 3.2 | 1 |
| test_we_roof_every_km.on_base_62c9a3d8 | **red** | 255 | 3.2 | 1 |

test_settlement_placement.on_base_62c9a3d8:
```
FAIL nothing loose, nothing askew: 2 faults { "way": 1, "hamlet_1": 1 }
FAIL a well in the middle of the way is caught
SUMMARY 2 FAILED
```

test_we_roof_every_km.on_base_62c9a3d8:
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
