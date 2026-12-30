# Result 1230_200445_worldgen_gt13 (finished, 20:35 UTC, by GT13)
- branch: claude/prod-worldgen-four-try11 @ 582d4f1996; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 20:11 UTC: test_settlement_placement, test_quarters, test_hamlets_whole, test_town_inn_bed, test_every_script_loads, test_town_inn_bed_alone.** What is not named here is free.
- **2 pass, 4 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 2


- **test_settlement_placement: 1 fault left of the 4 on 4ea6b4d342.** The three towns of seed 2 that lacked market stalls are cured. What is left is the common ground of seed 1 hamlet_2, as before; its lines uncut:

```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 119, "taken": 6017, "relief": 185, "door": 1, "acre": 79 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122) (its land 18.71; pads (-522.9, 63.8) 0.0/1.4 wide at 18.75, (-524.0, 62.4) 0.0/1.4 wide at 18.75, (-519.8, 57.8) 2.2/0.0 wide at 16.56, (-519.0, 62.5) 2.2/0.0 wide at 16.19, (-520.0, 59.8) 2.2/0.0 wide at 16.64, (-520.5, 61.2) 2.2/0.0 wide at 16.58, (-520.0, 59.8) 2.2/0.0 wide at 16.64)
```

Where it lies three-and-more pads meet: two at 18.75 with 1.4 m skirts and five of the common ground's own at 16.19 to 16.64 with none (0.0).
- **test_quarters: the one red that 4ea6b4d342 had stands, word for word:** seed 3 hamlet_5, quarter q0 market_green, whose middle is a bench and not its market_cross.
- **test_hamlets_whole: green,** the field of seed 4 hamlet_2 is cured (75 places, no fault).
- **test_town_inn_bed seed=1 let=1: 9 of 10, no SCRIPT ERROR; IL3 red in the words GT4 had on try6 and on 4ea6b4d342,** he is in and on the floor, and the list of beds is empty altogether ("[] of []"). GT4 read the cause out of the code: the row asks a prefab that carries neither uses nor meta (RES_1230_175815_worldgen_gt4). So it is the test's until that is mended, and says nothing about the inn: he sleeps there, IL6. A second run by itself is under way only because the box is free.
- **So on 582d4f1996:** green every_script_loads and hamlets_whole; one fault each left in settlement_placement (hamlet_2's common ground) and quarters (hamlet_5's market_green); IL3 the test's.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_every_script_loads | 582d4f1996 | PASS | 159 | 3.0 | 2 | 0 |
| test_settlement_placement | 582d4f1996 | **red** | 287 | 3.2 | 2 | 0 |
| test_quarters | 582d4f1996 | **red** | 291 | 3.3 | 2 | 0 |
| test_hamlets_whole | 582d4f1996 | PASS | 373 | 3.2 | 2 | 0 |
| test_town_inn_bed | 582d4f1996 | **red** | 348 | 4.7 | 2 | 0 |
| test_town_inn_bed_alone | 582d4f1996 | **red** | 355 | 4.6 | 0 | 0 |

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 1 faults { "hamlet_2": 1 }
SUMMARY 1 FAILED
```

### test_quarters
```
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 1 FAILED
```

### test_town_inn_bed
```
FAIL IL3 inside, on its floor, and a bed or the stair to it is there  [0.7 m in, 0.00 m over the sill, [] of []]
```

### test_town_inn_bed_alone
```
FAIL IL3 inside, on its floor, and a bed or the stair to it is there  [0.7 m in, 0.00 m over the sill, [] of []]
```
