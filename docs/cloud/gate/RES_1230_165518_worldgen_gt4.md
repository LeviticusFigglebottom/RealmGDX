# Result 1230_165518_worldgen_gt4 (part, 17:06 UTC, 3 to come)
- branch: claude/prod-worldgen-four-try6; run on 2a0f84a2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**GT4 has: zz_dbg4.gd, zz_dbg5.gd, test_town_inn_bed three times (seed=1 let=1; seed=2 let=1; plain).** GT13 and GT9 have the rest.

- **zz_dbg5.gd printed no row: a script error at line 121, then it hung (stopped by hand after 8 minutes).** `tw.ctx` has no "herds" there: the place is woken, but was given no day. A copy of the tool with one line more, `_give(tw, "plain")` before the print, runs next; its output comes here under its own name.
- **zz_dbg4.gd ran to its end** (501 s with others beside it), whole output below. Rows with a D: 2:x and 2:0 (the same three), 4:0 (one), 7:0 (six); none for 1:x, 3:x, 1:0, 3:0.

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

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_dbg4 tool | 1:x 2:x 3:x 1:0 2:0 3:0 4:0 7:0 | PASS | 501 | 3.2 | 0 | - | 2a0f84a2 |
| zz_dbg5 with a day given | 0 files of that name | RED (exit none: 0 files of that name) | 0 | 0 | 0 | - | 2a0f84a2 |

zz_dbg5 with a day given, the failing lines:
```
0 files of that name
```

To come: test_town_inn_bed seed 1 let 1, test_town_inn_bed seed 2 let 1, test_town_inn_bed
