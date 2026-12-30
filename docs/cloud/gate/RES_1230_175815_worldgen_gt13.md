# Result 1230_175815_worldgen_gt13 (finished, 18:37 UTC, by GT13)
- branch: claude/prod-worldgen-four-try7 @ 4ea6b4d342; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, run directly with the suite's own --fixed-fps, up to 3 other jobs beside
- **Taken by GT13, 18:08 UTC: test_quarters, test_settlement_placement, test_quarter_edge_places, test_settlement_dress, test_hamlets_whole, test_every_script_loads.** What is not named here is free.
- **1 pass, 5 not, 0 to come**; SCRIPT ERROR lines: 0; runs with leaks or orphans at exit: 0


- **test_settlement_placement: still four faults, the same four settlements as on 2a0f84a22a.** The three squares have 5 stalls now (4 before), 6 are the least for a town, so the last cure reached them but not all the way. The common ground of hamlet_2 is unchanged, 2.21 m off its land. The lines whole:
```
       seed 1 hamlet_2 hearthfolk village: 23 buildings, misses { "street": 98, "taken": 6014, "relief": 177, "door": 1, "acre": 72 }, 1 faults
         hamlet_2 quarter: the common ground lies 2.21 m off its land at (-520.5065, 60.54122) (its land 18.71; pads (-523.5, 63.5) 0.0/1.5 wide at 18.00, (-519.8, 57.8) 2.2/0.0 wide at 16.56, (-519.5, 63.8) 2.2/0.0 wide at 16.08, (-520.0, 59.8) 2.2/0.0 wide at 16.64, (-520.2, 62.0) 2.2/0.0 wide at 16.45, (-520.2, 60.0) 2.2/0.0 wide at 16.69)
       seed 2 hamlet_1 clanfolk town: 92 buildings, misses { "taken": 2714, "street": 261, "outline": 116 }, 1 faults
         hamlet_1 square: 5 stalls, 6 are the least for a town
       seed 2 hamlet_1 forgefolk town: 80 buildings, misses { "taken": 2171, "street": 214, "row": 11, "outline": 34 }, 1 faults
         hamlet_1 square: 4 stalls, 6 are the least for a town
       seed 2 hamlet_3 imperial town: 92 buildings, misses { "compound_castle": 1, "street": 595, "taken": 3247, "relief": 26, "outline": 151, "wall_road": 2 }, 1 faults
         hamlet_3 square: 5 stalls, 6 are the least for a town
```
- **test_quarters: still the one fault:** seed 3, hamlet_5, quarter q0 market_green: its middle is a bench, not its market_cross. No indented line stands before it.
- **test_quarter_edge_places, uncut:**
```
     seed 2 q0: open at (-500.7, 440.2)
     seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     seed 2 q0: open at (-627.7, -766.7)
     seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1)
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
     seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
     seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6)
     seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3)
     seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
FAIL QP1 50 quarters, 33 with a line, 4796 m of it, 76 ways in, 25 open on a side; 10 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in; seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in; seed 7 q0: nobody comes from its middle to the way in at (650.0, -193.6); seed 7 q0: nobody comes from its middle to the way in at (642.5, -199.3); seed 7 q0: nobody comes from its middle to the way in at (641.1, -201.4)
```
- **test_settlement_dress, uncut:**
```
     settlement_hamlet_1  (trade, scatter): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 12 props, 13 trees, 15 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_2  (iron, street): 6 buildings, 3 homes, 2 ringed yards, 0 paddocks, 2 rings built, 15 props, 13 trees, 13 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_3  (grain, green): 6 buildings, 3 homes, 0 ringed yards, 0 paddocks, 0 rings built, 14 props, 22 trees, 17 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_4  (timber, green): 5 buildings, 3 homes, 0 ringed yards, 1 paddocks, 1 rings built, 10 props, 42 trees, 23 pads, rails 1, stalls 0, model repeats 0; rings {  }
     settlement_hamlet_5  (grain, cross): 5 buildings, 2 homes, 0 ringed yards, 0 paddocks, 0 rings built, 10 props, 44 trees, 31 pads, rails 1, stalls 0, model repeats 0; rings {  }
     q0: open at (-500.7, 440.2)
     settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
     q0: open at (-627.7, -766.7)
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
```
- **test_settlement_dress's three breaches are the first three of test_quarter_edge_places' ten faults** (seed 2: open at (-500.7, 440.2); street 1 across the edge at (-626.6, -769.3); open at (-627.7, -766.7)), and the same as on the commit of 1230_162503 (GT11). One cure turns both suites.
- **test_hamlets_whole: one fault left of two.** Cured since 93897a24: seed 4 hamlet_4, whose pens had a water trough for a middle. Untouched, to the digit: seed 4 on hot ground, hamlet_2, a field 1.06 m off its land at (431.19, 60.93), its land 23.94. The new words of the row show why: nine pads lie round that place, the nearest at 24.19 to 25.05 (up to 26.06), all higher than its land, with widths of 1.3 to 2.9 m and no skirt (0.0). The line stands uncut above. The other four suites are GT4's; every_script_loads was free and I run it now.
- test_every_script_loads: green, 162 s.

| suite | commit | verdict | seconds | peak GB | jobs beside | SCRIPT ERROR |
|---|---|---|---|---|---|---|
| test_settlement_placement | 4ea6b4d342 | **red** | 346 | 3.2 | 2 | 0 |
| test_quarters | 4ea6b4d342 | **red** | 351 | 3.3 | 1 | 0 |
| test_quarter_edge_places | 4ea6b4d342 | **red** | 697 | 3.2 | 2 | 0 |
| test_settlement_dress | 4ea6b4d342 | **red** | 302 | 3.2 | 1 | 0 |
| test_hamlets_whole | 4ea6b4d342 | **red** | 432 | 3.2 | 1 | 0 |
| test_every_script_loads | 4ea6b4d342 | PASS | 162 | 3.0 | 1 | 0 |

### test_settlement_placement
```
FAIL nothing loose, nothing askew: 4 faults { "hamlet_2": 1, "hamlet_1": 2, "hamlet_3": 1 }
SUMMARY 1 FAILED
```

### test_quarters
```
FAIL seed 3 hamlet_5: no fault ["hamlet_5 quarter q0 market_green: its middle is a bench, not its market_cross"]
QUARTERS: 1 FAILED
```

### test_quarter_edge_places
```
FAIL QP1 50 quarters, 33 with a line, 4796 m of it, 76 ways in, 25 open on a side; 10 faults: seed 2 q0: open at (-500.7, 440.2); seed 2 settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in; seed 2 q0: open at (-627.7, -766.7); seed 4 q0: nobody comes from its middle to the way in at (532.0, 60.1); seed 7 settlement_hamlet_2: q0: street 1 crosses its edge at (646
```

### test_settlement_dress
```
FAIL seed 2: the rule holds on 5 settlements (3 breaches)
SETTLEMENT DRESS: 1 FAILED
```

### test_hamlets_whole
```
FAIL the audit finds no fault in any of them ["4 hot hamlet_2: hamlet_2 quarter: a field lies 1.06 m off its land at (431.1891, 60.93359) (its land 23.94; pads (431.3, 64.4) 2.9/0.0 wide at 24.34, (431.2, 61.9) 2.9/0.0 wide at 24.21, (434.2, 61.8) 2.9/0.0 wide at 24.84, (431.2, 62.4) 2.1/0.0 wide at 24.19, (431.2, 60.4) 2.1/0.0 wide at 25.05, (431.0, 62.5) 1.3/0.0 wide at 24.40, (431.3, 61.0) 1.5/
SUMMARY 1 FAILED
```
