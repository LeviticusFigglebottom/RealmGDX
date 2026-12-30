# Result 1230_165518_worldgen_gt4 (final)
- branch: claude/prod-worldgen-four-try6; run on 2a0f84a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 2

**GT4 has: zz_dbg4.gd, zz_dbg5.gd, test_town_inn_bed three times (seed=1 let=1; seed=2 let=1; plain).** GT13 and GT9 have the rest.

- **zz_dbg5.gd printed no row: a script error at line 121, then it hung (stopped by hand after 8 minutes).** `tw.ctx` has no "herds" there: the place is woken, but was given no day. A copy of the tool with one line more, `_give(tw, "plain")` before the print (its default, day 3), ran to its end: whole output at the bottom. (The table row "0 files of that name" is my own slip in starting it, nothing of yours.)
- **What it shows of Osemar (HH5 in test_hamlet_hours, "0 with them in the morning, 1 in the evening"):** both who tend its beasts are between places that whole day. p4 wakes in a lodging at Halarven (-564, 196), walks home from about 07:10 and is in by 16:30; p9 leaves about 06:30 and is on the road until about 18:50. So nobody is there in the morning, and p4 alone is with the beasts at 18:50. It looks like the choice of who walks abroad (`walkers_of`) not leaving one tender at home, rather than the beasts' hours; that last step is a reading of the table, I tried no cure.
- **zz_dbg4.gd ran to its end** (501 s with others beside it), whole output below. Rows with a D: 2:x and 2:0 (the same three), 4:0 (one), 7:0 (six); none for 1:x, 3:x, 1:0, 3:0.
- **test_town_inn_bed seed=1 let=1: 9 of 10; IL3 red ("0 beds: [] of []"), and 2 SCRIPT ERROR.** The house is The Drowned Rat in Ulogard; the guest's night (IL4, IL5, IL6 and the planted one) is green. Both faults look like the test's own, from reading the code (nothing tried):
  - IL3: he is in (0.7 m) and on the floor (0.00 m); only the bed is not found, and the list it is looked for in is empty altogether. `looks` is written for the named homes only (voxel_craft.gd 683, `if not home.is_empty()`); a settlement's house with a wealth has its beds in the meta's `uses` instead, and there only those of the ground floor.
  - The errors: line 177 reads `a.activity`, which SettlementCrowd.Agent has not. It is only in the row's words; IL2 itself (the host is at home) is truly met.
- **test_town_inn_bed plain: green, 9 of 9.**
- **test_town_inn_bed seed=2 let=1: IL3 red as on seed 1, and IL6 red;** the other rows it reached are green (IB0, IL1, IL2, IL4, IL5, IL5p). Stopped by hand while he ran some kilometres to a shop for IB5, which is green in both seed 1 runs; so it has no closing count.
  - IL6 here, beside seed 1 where it is green: day 36197 to 36198, 7.0 h, 8 coppers paid, the same words. Of the row's conditions that leaves one: `not v._is_any_modal_open()`. So on seed 2 a card (or another window) stands open when he wakes. Read out of the row, not seen; to have the row print which one would settle it.

zz_dbg5, whole:
```
SCRIPT ERROR: Invalid access to property or key 'herds' on a base object of type 'Dictionary'.
          at: _run (res://world/settlement/tools/zz_dbg5.gd:121)
          GDScript backtrace (most recent call first):
              [0] _run (res://world/settlement/tools/zz_dbg5.gd:121)
```

zz_dbg4 -- 1:x 2:x 3:x 1:0 2:0 3:0 4:0 7:0, whole:
```
REV 4
== 1:x: 5 places, 32296 ms
  settlement_hamlet_1 hamlet  (160.0, -760.0) q ["posting_yard/fields/hitching_rail"] misses { "street": 17, "taken": 772 }
  settlement_hamlet_2 hamlet  (-480.0, 80.0) q ["forge_yard/fields/forge_yard"] misses { "street": 3, "taken": 456, "relief": 2 }
  settlement_hamlet_3 hamlet  (-240.0, 520.0) q ["mill_yard/stream/mill_stones"] misses { "acre": 66, "acre_road": 4, "taken": 889, "street": 39, "wet": 31 }
  settlement_hamlet_4 hamlet  (-1040.0, 1400.0) q ["saw_yard/clearing/log_pile"] misses { "street": 60, "taken": 505 }
  settlement_hamlet_5 hamlet  (-540.0, 3120.0) q ["orchard_yard/fields/tree_ring"] misses { "taken": 303, "street": 1 }
== 2:x: 5 places, 20618 ms
  settlement_hamlet_1 hamlet  (-460.0, -340.0) q ["saw_yard/clearing/log_pile"] misses { "street": 37, "taken": 404 }
  settlement_hamlet_2 hamlet  (-500.0, 440.0) q ["mill_yard/knoll/mill_stones"] misses { "street": 44, "taken": 941, "acre": 22 }
  settlement_hamlet_3 hamlet  (-600.0, -780.0) q ["fold/goose/shepherd_fold"] misses { "street": 11, "taken": 1346 }
  settlement_hamlet_4 hamlet  (-640.0, -1620.0) q ["farmyard/fields/shepherd_fold"] misses { "acre": 36, "street": 8, "taken": 994 }
  settlement_hamlet_5 hamlet  (-2860.0, -1780.0) q ["pit_head/clearing/spoil_heap"] misses { "street": 61, "taken": 760, "door": 7 }
  D q0: open at (-500.7, 440.2)
  D settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
  D q0: open at (-627.7, -766.7)
== 3:x: 5 places, 19858 ms
  settlement_hamlet_1 hamlet  (-40.0, 600.0) q ["mill_yard/stream/mill_stones"] misses { "acre": 119, "street": 187, "wet": 97, "taken": 419 }
  settlement_hamlet_2 hamlet  (-520.0, -340.0) q ["posting_yard/fields/hitching_rail"] misses { "street": 3, "taken": 180 }
  settlement_hamlet_3 hamlet  (480.0, -340.0) q ["saw_yard/clearing/log_pile"] misses { "street": 6, "taken": 432 }
  settlement_hamlet_4 hamlet  (320.0, 1680.0) q ["fold/fields/shepherd_fold"] misses { "taken": 911, "street": 94 }
  settlement_hamlet_5 hamlet  (2660.0, -2120.0) q ["pit_head/clearing/spoil_heap"] misses { "street": 45, "taken": 773 }
== 1:0: 5 places, 12777 ms
  settlement_hamlet_1 hamlet  (160.0, -760.0) q ["posting_yard/fields/hitching_rail"] misses { "street": 17, "taken": 772 }
  settlement_hamlet_2 hamlet  (-480.0, 80.0) q ["forge_yard/fields/forge_yard"] misses { "street": 3, "taken": 456, "relief": 2 }
  settlement_hamlet_3 hamlet  (-240.0, 520.0) q ["mill_yard/stream/mill_stones"] misses { "acre": 66, "acre_road": 4, "taken": 889, "street": 39, "wet": 31 }
  settlement_hamlet_4 hamlet  (-1040.0, 1400.0) q ["saw_yard/clearing/log_pile"] misses { "street": 60, "taken": 505 }
  settlement_hamlet_5 hamlet  (-540.0, 3120.0) q ["orchard_yard/fields/tree_ring"] misses { "taken": 303, "street": 1 }
== 2:0: 5 places, 11939 ms
  settlement_hamlet_1 hamlet  (-460.0, -340.0) q ["saw_yard/clearing/log_pile"] misses { "street": 37, "taken": 404 }
  settlement_hamlet_2 hamlet  (-500.0, 440.0) q ["mill_yard/knoll/mill_stones"] misses { "street": 44, "taken": 941, "acre": 22 }
  settlement_hamlet_3 hamlet  (-600.0, -780.0) q ["fold/goose/shepherd_fold"] misses { "street": 11, "taken": 1346 }
  settlement_hamlet_4 hamlet  (-640.0, -1620.0) q ["farmyard/fields/shepherd_fold"] misses { "acre": 36, "street": 8, "taken": 994 }
  settlement_hamlet_5 hamlet  (-2860.0, -1780.0) q ["pit_head/clearing/spoil_heap"] misses { "street": 61, "taken": 760, "door": 7 }
  D q0: open at (-500.7, 440.2)
  D settlement_hamlet_3: q0: street 1 crosses its edge at (-626.6, -769.3) and is no way in
  D q0: open at (-627.7, -766.7)
== 3:0: 5 places, 11433 ms
  settlement_hamlet_1 hamlet  (-40.0, 600.0) q ["mill_yard/stream/mill_stones"] misses { "acre": 119, "street": 187, "wet": 97, "taken": 419 }
  settlement_hamlet_2 hamlet  (-520.0, -340.0) q ["posting_yard/fields/hitching_rail"] misses { "street": 3, "taken": 180 }
  settlement_hamlet_3 hamlet  (480.0, -340.0) q ["saw_yard/clearing/log_pile"] misses { "street": 6, "taken": 432 }
  settlement_hamlet_4 hamlet  (320.0, 1680.0) q ["fold/fields/shepherd_fold"] misses { "taken": 911, "street": 94 }
  settlement_hamlet_5 hamlet  (2660.0, -2120.0) q ["pit_head/clearing/spoil_heap"] misses { "street": 45, "taken": 773 }
== 4:0: 5 places, 29507 ms
  settlement_hamlet_1 hamlet  (-60.0, -600.0) q ["farmyard/fields/shepherd_fold"] misses { "acre": 64, "taken": 438 }
  settlement_hamlet_2 hamlet  (540.0, 60.0) q ["saw_yard/clearing/log_pile"] misses { "street": 20, "taken": 608 }
  settlement_hamlet_3 hamlet  (-160.0, 620.0) q ["posting_yard/fields/hitching_rail"] misses { "taken": 516, "street": 20 }
  settlement_hamlet_4 hamlet  (920.0, 1480.0) q ["fold/fields/shepherd_fold"] misses { "street": 31, "taken": 868 }
  settlement_hamlet_5 hamlet  (-3160.0, -1340.0) q ["farmyard/fields/shepherd_fold"] misses { "acre": 34, "taken": 819, "street": 13 }
  D q0: nobody comes from its middle to the way in at (532.0, 60.1)
== 7:0: 5 places, 29857 ms
  settlement_hamlet_1 hamlet  (-320.0, -540.0) q ["landing/bank/smokehouse"] misses { "taken": 330, "wet": 39, "street": 98 }
  settlement_hamlet_2 hamlet  (640.0, -200.0) q ["saw_yard/clearing/log_pile"] misses { "street": 8, "taken": 426 }
  settlement_hamlet_3 hamlet  (-780.0, -160.0) q ["pens/goose/great_pens"] misses { "street": 100, "taken": 990, "relief": 3 }
  settlement_hamlet_4 hamlet  (-700.0, 1540.0) q ["pilgrims_close/goose/wayside_shrine"] misses { "street": 196, "taken": 342 }
  settlement_hamlet_5 hamlet  (2120.0, 2520.0) q ["farmyard/fields/shepherd_fold"] misses { "acre": 73, "street": 25, "taken": 733 }
  D settlement_hamlet_2: q0: street 1 crosses its edge at (646.3, -195.9) and is no way in
  D settlement_hamlet_2: q0: street 1 crosses its edge at (640.8, -202.5) and is no way in
  D settlement_hamlet_2: q0: street 1 crosses its edge at (639.3, -196.6) and is no way in
  D q0: nobody comes from its middle to the way in at (650.0, -193.6)
  D q0: nobody comes from its middle to the way in at (642.5, -199.3)
  D q0: nobody comes from its middle to the way in at (641.1, -201.4)
```

zz_dbg5 with a day given, whole:
```
settlement_hamlet_1 Bramunstead herds [{ "species": "horse", "at": (538.9875, -100.2458), "radius": 3.2 }, { "species": "mule", "at": (549.7323, -122.2504), "radius": 3.5 }, { "species": "goat", "at": (483.6046, -158.4986), "radius": 3.2 }, { "species": "pig", "at": (531.5904, -80.54671), "radius": 2.8 }, { "species": "hen", "at": (490.7365, -98.92228), "radius": 3.0 }, { "species": "hen", "at": (493.925, -107.9843), "radius": 3.0 }] tends { "settlement_hamlet_1_p53": 0, "settlement_hamlet_1_p43": 1, "settlement_hamlet_1_p39": 2, "settlement_hamlet_1_p47": 3 }
settlement_hamlet_2 Halarven herds [{ "species": "horse", "at": (-594.6663, 203.7362), "radius": 3.0 }, { "species": "horse", "at": (-566.9656, 183.8339), "radius": 3.2 }, { "species": "mule", "at": (-585.8071, 193.0962), "radius": 3.5 }, { "species": "goat", "at": (-604.3471, 265.0766), "radius": 3.2 }, { "species": "hen", "at": (-580.508, 297.2671), "radius": 3.0 }, { "species": "hen", "at": (-532.2983, 200.5328), "radius": 3.0 }] tends { "settlement_hamlet_2_p33": 0, "settlement_hamlet_2_p30": 1, "settlement_hamlet_2_p24": 2, "settlement_hamlet_2_p20": 3 }
settlement_hamlet_3 Osemar herds [{ "species": "horse", "at": (-268.1341, -566.0486), "radius": 3.2 }, { "species": "sheep", "at": (-273.8069, -588.9628), "radius": 2.9 }, { "species": "pig", "at": (-245.8873, -600.1108), "radius": 2.8 }, { "species": "hen", "at": (-301.002, -595.8759), "radius": 3.0 }, { "species": "hen", "at": (-257.883, -605.4451), "radius": 2.25 }] tends { "settlement_hamlet_3_p9": 0, "settlement_hamlet_3_p4": 1 }
  05:30 settlement_hamlet_3_p4 indoors lodging (-564.6832, 195.696)
  05:30 settlement_hamlet_3_p9 indoors home (-276.5656, -572.9045)
  05:50 settlement_hamlet_3_p4 indoors lodging (-564.6832, 195.696)
  05:50 settlement_hamlet_3_p9 indoors home (-276.5656, -572.9045)
  06:10 settlement_hamlet_3_p4 indoors lodging (-564.6832, 195.696)
  06:10 settlement_hamlet_3_p9 indoors home (-276.5656, -572.9045)
  06:30 settlement_hamlet_3_p4 indoors lodging (-564.6832, 195.696)
  06:30 settlement_hamlet_3_p9 walk abroad (-283.869, -573.4059)
  06:50 settlement_hamlet_3_p4 indoors lodging (-564.6832, 195.696)
  06:50 settlement_hamlet_3_p9 walk abroad (-302.0226, -542.3207)
  07:10 settlement_hamlet_3_p4 walk home (-561.4481, 199.4178)
  07:10 settlement_hamlet_3_p9 walk abroad (-315.4221, -509.0503)
  07:30 settlement_hamlet_3_p4 walk home (-540.8965, 171.3448)
  07:30 settlement_hamlet_3_p9 walk abroad (-320.1393, -473.3788)
  07:50 settlement_hamlet_3_p4 walk home (-520.9274, 141.391)
  07:50 settlement_hamlet_3_p9 walk abroad (-329.7212, -438.7434)
  08:10 settlement_hamlet_3_p4 walk home (-511.6742, 106.6968)
  08:10 settlement_hamlet_3_p9 walk abroad (-343.8069, -405.6363)
  08:30 settlement_hamlet_3_p4 walk home (-502.9429, 71.77164)
  08:30 settlement_hamlet_3_p9 walk abroad (-362.4297, -374.876)
  08:50 settlement_hamlet_3_p4 walk home (-516.8759, 43.12414)
  08:50 settlement_hamlet_3_p9 walk abroad (-382.5222, -345.0149)
  09:10 settlement_hamlet_3_p4 walk home (-542.3317, 17.6683)
  09:10 settlement_hamlet_3_p9 walk abroad (-398.4834, -312.7922)
  09:30 settlement_hamlet_3_p4 walk home (-567.7875, -7.787543)
  09:30 settlement_hamlet_3_p9 walk abroad (-414.3803, -280.5342)
  09:50 settlement_hamlet_3_p4 walk home (-593.2434, -33.24339)
  09:50 settlement_hamlet_3_p9 walk abroad (-435.1321, -251.1382)
  10:10 settlement_hamlet_3_p4 walk home (-618.6992, -58.69923)
  10:10 settlement_hamlet_3_p9 walk abroad (-458.0694, -223.3978)
  10:30 settlement_hamlet_3_p4 walk home (-595.8449, -84.15508)
  10:30 settlement_hamlet_3_p9 walk abroad (-482.6143, -197.0732)
  10:50 settlement_hamlet_3_p4 walk home (-570.3578, -109.5796)
  10:50 settlement_hamlet_3_p9 walk abroad (-508.2094, -171.7577)
  11:10 settlement_hamlet_3_p4 walk home (-544.902, -135.0355)
  11:10 settlement_hamlet_3_p9 walk abroad (-533.6503, -146.2871)
  11:30 settlement_hamlet_3_p4 walk home (-519.4775, -160.5225)
  11:30 settlement_hamlet_3_p9 walk abroad (-559.1062, -120.8313)
  11:50 settlement_hamlet_3_p4 walk home (-493.8919, -185.8475)
  11:50 settlement_hamlet_3_p9 walk abroad (-584.5933, -95.40675)
  12:10 settlement_hamlet_3_p4 walk home (-468.7012, -211.5603)
  12:10 settlement_hamlet_3_p9 walk abroad (-610.0491, -69.95089)
  12:30 settlement_hamlet_3_p4 walk home (-445.0753, -238.716)
  12:30 settlement_hamlet_3_p9 walk abroad (-604.4951, -44.49503)
  12:50 settlement_hamlet_3_p4 walk home (-423.1853, -267.2838)
  12:50 settlement_hamlet_3_p9 walk abroad (-579.0391, -19.03915)
  13:10 settlement_hamlet_3_p4 walk home (-404.9198, -298.2414)
  13:10 settlement_hamlet_3_p9 walk abroad (-553.5833, 6.416712)
  13:30 settlement_hamlet_3_p4 walk home (-390.2331, -331.1036)
  13:30 settlement_hamlet_3_p9 walk abroad (-528.1274, 31.87256)
  13:50 settlement_hamlet_3_p4 walk home (-371.4999, -361.8019)
  13:50 settlement_hamlet_3_p9 walk abroad (-502.6715, 57.32845)
  14:10 settlement_hamlet_3_p4 walk home (-351.4157, -391.6683)
  14:10 settlement_hamlet_3_p9 walk abroad (-467.7781, 60.0)
  14:30 settlement_hamlet_3_p4 walk home (-335.507, -423.9224)
  14:30 settlement_hamlet_3_p9 walk abroad (-431.7781, 60.0)
  14:50 settlement_hamlet_3_p4 walk home (-323.5212, -457.8459)
  14:50 settlement_hamlet_3_p9 walk abroad (-395.7784, 60.0343)
  15:10 settlement_hamlet_3_p4 walk home (-317.8132, -493.3274)
  15:10 settlement_hamlet_3_p9 walk abroad (-359.7812, 59.63531)
  15:30 settlement_hamlet_3_p4 walk home (-309.0481, -528.0499)
  15:30 settlement_hamlet_3_p9 walk abroad (-323.7906, 58.81448)
  15:50 settlement_hamlet_3_p4 walk home (-292.0235, -559.7418)
  15:50 settlement_hamlet_3_p9 walk abroad (-287.8028, 59.32189)
  16:10 settlement_hamlet_3_p4 walk home (-267.6957, -581.8472)
  16:10 settlement_hamlet_3_p9 walk abroad (-252.1259, 55.70363)
  16:30 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  16:30 settlement_hamlet_3_p9 walk abroad (-216.5682, 50.07909)
  16:50 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  16:50 settlement_hamlet_3_p9 walk abroad (-181.0408, 44.26482)
  17:10 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  17:10 settlement_hamlet_3_p9 walk abroad (-145.7058, 37.43181)
  17:30 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  17:30 settlement_hamlet_3_p9 walk abroad (-111.2523, 27.07458)
  17:50 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  17:50 settlement_hamlet_3_p9 walk abroad (-82.3662, 7.276604)
  18:10 settlement_hamlet_3_p4 indoors home (-259.0397, -586.527)
  18:10 settlement_hamlet_3_p9 walk abroad (-46.45557, 5.036528)
  18:30 settlement_hamlet_3_p4 walk beasts (-279.9695, -581.3094)
  18:30 settlement_hamlet_3_p9 walk abroad (-10.7159, 0.819746)
  18:50 settlement_hamlet_3_p4 at beasts (-274.5432, -585.5411)
  18:50 settlement_hamlet_3_p9 at abroad (-6.8, -7.0)
```

test_town_inn_bed seed=1 let=1, whole:
```
region settlement hamlet_1 "Draunbrook" at (320, -580): timber, street round green, 18 buildings, clanfolk, pine_upland
region settlement hamlet_2 "Ithenholt" at (0, 700): grain, green round green, 18 buildings, clanfolk, blossom_vale
region settlement hamlet_3 "Ulogard" at (400, 460): trade, green round shrine_close, 5 buildings, clanfolk, blossom_vale
region settlement hamlet_4 "Fenothas" at (-1720, 120): iron, street round forge_yard, 122 buildings, clanfolk, pine_upland
region settlement hamlet_5 "Rosiador" at (2480, -2220): trade, green round well_square, 60 buildings, clanfolk, temperate_meadow
region settlement hamlet_6 "Varuford" at (-2200, -2540): cloth, street round green, 18 buildings, clanfolk, pine_upland
region settlement hamlet_7 "Draunbrook Landing" at (180, -700): fish, strand round well_square, 5 buildings, clanfolk, pine_upland
region settlement hamlet_8 "Draunbrook Cross" at (460, -660): trade, street round market, 5 buildings, clanfolk, pine_upland
region settlement hamlet_9 "Draunbrook Forge" at (420, -460): iron, strand round forge_yard, 6 buildings, clanfolk, pine_upland
region settlement hamlet_10 "Ithenholt Mill" at (120, 600): grain, cross round well_square, 5 buildings, clanfolk, blossom_vale
region settlement hamlet_11 "Fenothas Hearths" at (-1940, 200): timber, strand round timber_yard, 7 buildings, clanfolk, pine_upland
region settlement hamlet_12 "Rosiador Grange" at (2540, -2020): grain, street round fold, 7 buildings, clanfolk, temperate_meadow
region settlement hamlet_13 "Rosiador Pit" at (2680, -2280): stone, green round well_square, 7 buildings, clanfolk, blossom_vale
region settlement hamlet_14 "Varuford Hearths" at (-2300, -2380): timber, scatter round timber_yard, 5 buildings, clanfolk, taiga
PASS IB0 New Journey, seed 1: The Drowned Rat in Ulogard
ValleyWorld arrival: a plant stands at (218.17, 17.66, 258.65); set down beside it at (217.79, 17.58, 259.30)
ValleyWorld arrival: a plant stands at (218.25, 17.67, 258.74); set down beside it at (218.25, 17.59, 259.49)
ValleyWorld arrival: a plant stands at (218.32, 17.67, 258.83); set down beside it at (218.32, 17.60, 259.58)
ValleyWorld arrival: a plant stands at (218.40, 17.67, 258.91); set down beside it at (218.40, 17.60, 259.66)
ValleyWorld arrival: a plant stands at (218.48, 17.68, 259.00); set down beside it at (218.48, 17.60, 259.75)
ValleyWorld arrival: a plant stands at (218.55, 17.68, 259.09); set down beside it at (218.55, 17.61, 259.84)
ValleyWorld arrival: a plant stands at (218.63, 17.68, 259.18); set down beside it at (218.63, 17.61, 259.93)
ValleyWorld arrival: a plant stands at (218.71, 17.69, 259.26); set down beside it at (218.71, 17.61, 260.01)
ValleyWorld arrival: a plant stands at (218.79, 17.69, 259.35); set down beside it at (218.79, 17.61, 260.10)
ValleyWorld arrival: a plant stands at (218.86, 17.69, 259.44); set down beside it at (219.24, 17.65, 260.09)
ValleyWorld arrival: a plant stands at (218.94, 17.69, 259.53); set down beside it at (219.59, 17.68, 259.90)
ValleyWorld arrival: a plant stands at (219.02, 17.70, 259.61); set down beside it at (219.77, 17.70, 259.61)
ValleyWorld arrival: a plant stands at (219.09, 17.70, 259.70); set down beside it at (219.84, 17.70, 259.70)
ValleyWorld arrival: a plant stands at (219.17, 17.70, 259.79); set down beside it at (219.92, 17.71, 259.79)
ValleyWorld arrival: a plant stands at (219.25, 17.70, 259.88); set down beside it at (220.00, 17.71, 259.88)
ValleyWorld arrival: a plant stands at (341.88, 22.10, 399.64); set down beside it at (342.63, 22.05, 399.64)
ValleyWorld arrival: a plant stands at (341.96, 22.10, 399.73); set down beside it at (342.71, 22.05, 399.73)
ValleyWorld arrival: a plant stands at (342.04, 22.10, 399.82); set down beside it at (342.79, 22.05, 399.82)
ValleyWorld arrival: a plant stands at (342.12, 22.10, 399.90); set down beside it at (342.87, 22.06, 399.90)
ValleyWorld arrival: a plant stands at (342.19, 22.10, 399.99); set down beside it at (342.94, 22.06, 399.99)
ValleyWorld arrival: a plant stands at (342.27, 22.10, 400.08); set down beside it at (343.02, 22.06, 400.08)
ValleyWorld arrival: a plant stands at (342.35, 22.10, 400.17); set down beside it at (343.10, 22.06, 400.17)
ValleyWorld arrival: a plant stands at (342.42, 22.11, 400.25); set down beside it at (343.17, 22.06, 400.25)
ValleyWorld arrival: a plant stands at (342.50, 22.11, 400.34); set down beside it at (343.25, 22.07, 400.34)
ValleyWorld arrival: a plant stands at (342.58, 22.11, 400.43); set down beside it at (343.33, 22.07, 400.43)
PASS IL1 its door is the house's, and the host's card has a bed  [[@interact] Drink at The Drowned Rat | ["talk", "evening:sit", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:pride_post_paint", "act:pride_post_scrape", "act:skim_till", "about:town", "matter:tell:s216172782113783847", "service:kitchen", "service:watch", "service:ferry", "service:bed", "service:table", "service:barrel", "leave"]]
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
          at: <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
              [1] _house (res://tests/townlife/test_town_inn_bed.gd:177)
              [2] _shut (res://tests/townlife/test_town_inn_bed.gd:69)
              [3] click (res://tests/townlife/town_drive.gd:188)
              [4] frames (res://tests/townlife/town_drive.gd:35)
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
          at: <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
              [1] _house (res://tests/townlife/test_town_inn_bed.gd:177)
              [2] _shut (res://tests/townlife/test_town_inn_bed.gd:69)
              [3] click (res://tests/townlife/town_drive.gd:188)
              [4] frames (res://tests/townlife/town_drive.gd:35)
PASS IL2 its host is in  [["", ""]; Dughal Inverbane keeps it by its card]
FAIL IL3 inside, on its floor, and a bed is there  [0.7 m in, 0.00 m over the sill, 0 beds: [] of []]
PASS IL4 by day the bed is shown, and why not yet  [{ "id": "service:bed:sleep", "text": "Sleep here until 07:00 (8 copper)", "enabled": false, "hint": "Beds are let from dusk (18:00)." }]
PASS IL5 by either card the same bed at the same price  [Sleep here until 07:00 (8 copper) | Sleep here until 07:00 (8 copper)]
PASS IL6 he sleeps there for 8 coppers and wakes in the morning  [day 36197 to 36198, 7.0 h, paid 8, 'Sleep here until 07:00 (8 copper)']
PASS IL5p planted: a second way to a bed is seen
PASS IB5 shut at noon, and why  [[@interact] Sianie's Goods (shut: it is the day of rest) | The door is barred: it is the day of rest, and Sianie Ardgowan keeps it. Sianie's Goods opens again tomorrow at 07:00. | Sianie Ardgowan, again tomorrow, for today is a day of rest. Shut now.]
PASS IB5p planted: shut without a why is caught  [[@interact] Sianie's Goods (shut: opens at 07:00) | The door is barred. Sianie's Goods opens at 07:00. | Sianie Ardgowan, again tomorrow, for today is a day of rest. Shut now.]
TOWN INN BED: 9/10 passed
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

test_town_inn_bed seed=2 let=1, as far as it ran (the "set down beside it" lines left out):
```
region settlement hamlet_1 "Keluthas" at (320, -500): stone, scatter round well_square, 17 buildings, imperial, highland_moor
region settlement hamlet_2 "Yrorwick" at (-400, 460): grain, street round market, 18 buildings, imperial, fen
region settlement hamlet_3 "Draarwyn" at (-380, -560): fish, green round green, 18 buildings, imperial, deepwood
region settlement hamlet_4 "Eviric" at (700, 1620): cloth, scatter round fold, 71 buildings, clanfolk, highland_moor
region settlement hamlet_5 "Pelluric" at (3360, 260): trade, green round market, 115 buildings, hearthfolk, birch_hills
region settlement hamlet_6 "Draenven" at (1460, -880): iron, street round green, 21 buildings, imperial, pine_upland
region settlement hamlet_7 "Ashothas" at (1700, 1060): timber, street round green, 24 buildings, clanfolk, pine_upland
region settlement hamlet_8 "Lorabrook" at (2020, 180): timber, green round well_square, 17 buildings, fjordfolk, birch_hills
region settlement hamlet_9 "Caelarmar" at (-300, 2360): timber, scatter round green, 16 buildings, clanfolk, deepwood
region settlement hamlet_10 "Alunmar" at (2360, -1060): iron, strand round green, 14 buildings, fjordfolk, pine_upland
region settlement hamlet_11 "Pellunbrook" at (1320, -2320): cloth, street round well_square, 6 buildings, fjordfolk, pine_upland
region settlement hamlet_12 "Selendor" at (-1460, -2520): iron, green round well_square, 18 buildings, imperial, alpine
region settlement hamlet_13 "Alaias" at (2460, 1680): grain, green round green, 16 buildings, clanfolk, birch_hills
region settlement hamlet_14 "Toraeven" at (1840, 2380): iron, scatter round green, 14 buildings, clanfolk, crystal_barrens
region settlement hamlet_15 "Keluthas Fold" at (480, -540): cloth, ring round fold, 7 buildings, imperial, highland_moor
region settlement hamlet_16 "Keluthas Cross" at (140, -560): trade, scatter round market, 5 buildings, imperial, highland_moor
region settlement hamlet_17 "Keluthas Forge" at (320, -660): iron, ring round forge_yard, 6 buildings, imperial, highland_moor
region settlement hamlet_18 "Yrorwick Wood" at (-520, 560): timber, cross round timber_yard, 5 buildings, imperial, deepwood
region settlement hamlet_19 "Yrorwick Pit" at (-480, 320): iron, cross round well_square, 6 buildings, imperial, fen
region settlement hamlet_20 "Yrorwick Grange" at (-340, 600): grain, street round fold, 7 buildings, imperial, fen
region settlement hamlet_21 "Draarwyn Cross" at (-260, -680): trade, street round market, 5 buildings, imperial, deepwood
region settlement hamlet_22 "Draarwyn Wood" at (-540, -560): timber, ring round timber_yard, 5 buildings, imperial, deepwood
region settlement hamlet_23 "Eviric Hearths" at (500, 1560): timber, strand round timber_yard, 7 buildings, clanfolk, deepwood
region settlement hamlet_24 "Eviric Cross" at (720, 1360): trade, ring round market, 7 buildings, clanfolk, highland_moor
region settlement hamlet_25 "Pelluric Forge" at (3480, 60): iron,  round forge_yard, 7 buildings, hearthfolk, birch_hills
region settlement hamlet_26 "Pelluric Wood" at (3620, 340): timber,  round timber_yard, 7 buildings, hearthfolk, birch_hills
region settlement hamlet_27 "Draenven Wood" at (1480, -1120): timber,  round timber_yard, 5 buildings, imperial, pine_upland
region settlement hamlet_28 "Ashothas Mill" at (1500, 1060): grain, scatter round well_square, 5 buildings, clanfolk, birch_hills
region settlement hamlet_29 "Lorabrook Grange" at (1840, 120): grain, strand round fold, 7 buildings, fjordfolk, birch_hills
region settlement hamlet_30 "Caelarmar Landing" at (-520, 2380): fish, scatter round well_square, 5 buildings, clanfolk, deepwood
region settlement hamlet_31 "Caelarmar Tanyard" at (-140, 2480): cloth, green round well_square, 6 buildings, clanfolk, deepwood
region settlement hamlet_32 "Caelarmar Forge" at (-220, 2180): iron,  round forge_yard, 6 buildings, clanfolk, deepwood
region settlement hamlet_33 "Alunmar Tanyard" at (2180, -980): cloth, strand round well_square, 6 buildings, fjordfolk, pine_upland
region settlement hamlet_34 "Alunmar Wood" at (2460, -1240): timber,  round timber_yard, 5 buildings, fjordfolk, pine_upland
region settlement hamlet_35 "Selendor Pens" at (-1520, -2340): cloth, cross round well_square, 7 buildings, imperial, alpine
region settlement hamlet_36 "Alaias Mill" at (2320, 1460): grain, cross round well_square, 5 buildings, clanfolk, birch_hills
region settlement hamlet_37 "Alaias Hearths" at (2300, 1780): timber,  round timber_yard, 5 buildings, clanfolk, birch_hills
region settlement hamlet_38 "Toraeven Fold" at (1740, 2540): cloth,  round fold, 7 buildings, clanfolk, crystal_barrens
PASS IB0 New Journey, seed 2: The Hog in Armour in Pellunbrook
PASS IL1 its door is the house's, and the host's card has a bed  [[@interact] Drink at The Hog in Armour | ["talk", "evening:sit", "buy", "sell", "act:knucklebones", "act:arm_wrestle", "act:sing_for_supper", "act:pride_post_paint", "act:pride_post_scrape", "act:skim_till", "about:town", "own:buy:s216172782113783842:tavern", "own:lease:s216172782113783842:tavern", "service:kitchen", "service:watch", "service:healer", "service:bed", "service:table", "service:barrel", "leave"]]
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
          at: <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
              [1] _house (res://tests/townlife/test_town_inn_bed.gd:177)
              [2] _shut (res://tests/townlife/test_town_inn_bed.gd:69)
              [3] click (res://tests/townlife/town_drive.gd:188)
              [4] frames (res://tests/townlife/town_drive.gd:35)
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
          at: <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
          GDScript backtrace (most recent call first):
              [0] <anonymous lambda> (res://tests/townlife/test_town_inn_bed.gd:177)
              [1] _house (res://tests/townlife/test_town_inn_bed.gd:177)
              [2] _shut (res://tests/townlife/test_town_inn_bed.gd:69)
              [3] click (res://tests/townlife/town_drive.gd:188)
              [4] frames (res://tests/townlife/town_drive.gd:35)
PASS IL2 its host is in  [["", ""]; Ragnkel Elgung keeps it by its card]
FAIL IL3 inside, on its floor, and a bed is there  [0.8 m in, 0.00 m over the sill, 0 beds: [] of []]
PASS IL4 by day the bed is shown, and why not yet  [{ "id": "service:bed:sleep", "text": "Sleep here until 07:00 (8 copper)", "enabled": false, "hint": "Beds are let from dusk (18:00)." }]
PASS IL5 by either card the same bed at the same price  [Sleep here until 07:00 (8 copper) | Sleep here until 07:00 (8 copper)]
FAIL IL6 he sleeps there for 8 coppers and wakes in the morning  [day 36197 to 36198, 7.0 h, paid 8, 'Sleep here until 07:00 (8 copper)']
PASS IL5p planted: a second way to a bed is seen
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_dbg4 tool | 1:x 2:x 3:x 1:0 2:0 3:0 4:0 7:0 | PASS | 501 | 3.2 | 0 | - | 2a0f84a2 |
| zz_dbg5 with a day given | - | PASS | 145 | 3.2 | 0 | - | 2a0f84a2 |
| test_town_inn_bed seed 1 let 1 | seed=1 let=1 | RED (exit 1) | 530 | 4.7 | 2 | 2 | 2a0f84a2 |
| test_town_inn_bed | - | PASS | 532 | 4.8 | 0 | 2 | 2a0f84a2 |

test_town_inn_bed seed 1 let 1, the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
SCRIPT ERROR: Invalid access to property or key 'activity' on a base object of type 'RefCounted (Agent)'.
FAIL IL3 inside, on its floor, and a bed is there  [0.7 m in, 0.00 m over the sill, 0 beds: [] of []]
TOWN INN BED: 9/10 passed
```
