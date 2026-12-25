# Result 1225_164547_weapons-slopesG5c_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ a212f51a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 16:48 UTC, whole.** No import is needed.

**The height told in the river is right at all but 1 of 101201 places (36 on 4b859b79; worst 0.119 m).** Still red: test_river_fall F, 27 low faces, unchanged; test_we_water_unit P (5 to 7 half metres at another level, at 1.0 also 28 edges over lower ground) and the planted H, where she slips through at 0. Newer heads are with GT9 and GT8 (G5d, G5e).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | a212f51a | **FAIL** rc=1 | 145 | 4.0 | 0 |
| test_we_water_unit | a212f51a | **FAIL** rc=1 | 151 | 3.8 | 0 |

**test_river_fall** @ a212f51a (rc=1, 145 s)
```
FAIL F 4 pages, 1 falls on them: 27 low faces across 382416 corners of water; at most 0.759 m down over one quad (17987 ms): (-86.25, -249.00) to S 17.50..17.71; ground 17.57, beyond 17.50; edge -1.15, beyond -1.15; (-77.25, -261.50) to S 18.78..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-77.50, -261.75) to W 18.85..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -1.15; (-76.75, -261.50) to S 18.77..19.05; ground 18.00, beyond 18.00; edge -0.15, beyond -0.15; (-83.50, -261.25) to E 18.84..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -4.15; (-84.00, -261.25) to W 18.86..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -3.15; (-87.25, -260.50) to S 18.74..19.05; ground 19.00, beyond 19.00; edge -0.15, beyond -0.15; (-86.75, -260.50) to S 18.74..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-86.25, -260.50) to S 18.73..19.05; ground 18.00, beyond 18.00; edge -1.15, beyond -1.15; (-85.75, -260.50) to S 18.73..19.05; ground 18.00, beyond 18.00; edge -1.65, beyond -1.65; (-85.25, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -2.15, beyond -2.15; (-84.75, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -2.65, beyond -2.65; (-84.25, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-84.25, -261.00) to N 18.86..19.05; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-83.75, -260.50) to S 18.71..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -3.65; (-83.50, -260.75) to E 18.77..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -4.15; (-86.75, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-86.25, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -1.15, beyond -1.15; (-85.75, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -1.65, beyond -1.65; (-85.25, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -2.15, beyond -2.15; (-84.75, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -2.65, beyond -2.65; (-84.25, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-83.75, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -3.65, beyond -3.65; (-83.25, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -4.15, beyond -4.15; (-82.75, -258.50) to S 18.56..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -4.65; (-82.75, -259.00) to N 18.61..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -4.65; (-82.50, -258.75) to E 18.58..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -5.15
FAIL O 101201 places in the river: the pager's height is the sheet's at all but 1 (worst 0.1185 m)
SUMMARY test_river_fall: 16 checks, 2 failed
```

test_river_fall @ a212f51a, lines asked for:
```
PASS J the river leaves Belorgard at [(-82.0, -256.0), (-143.7, 256.0)] and crosses 3 borders farther out
PASS J up the river of (-82, -256): 19 corners of both sheets, at most 0.0000 m apart (0 and 0 on one side only)
PASS J up the river of (-82, -256): 16 corners in midstream, 0 of them a bank to one side; broken water differs by at most 0.00
PASS J down the river of (-144, 256): 21 corners at Belorgard's own level, at most 0.0000 m off
PASS J up the river of (250, -768): 20 corners of both sheets, at most 0.0000 m apart (0 and 0 on one side only)
PASS J up the river of (250, -768): 13 corners in midstream, 0 of them a bank to one side; broken water differs by at most 0.00
PASS J down the river of (-256, 472): 55 corners of both sheets, at most 0.0000 m apart (0 and 2 on one side only)
PASS J down the river of (-256, 472): 39 corners in midstream, 0 of them a bank to one side; broken water differs by at most 0.00
PASS J above the falls: 23 corners at the level of Belorgard's own water there, at most 0.0000 m off
PASS O in Belorgard's upper channel 2507 places, 0 of them told another height: 
PASS B in Belorgard's upper channel 16 edges of the sheet hang over ground a hand lower; with its steps 16
FAIL F 4 pages, 1 falls on them: 27 low faces across 382416 corners of water; at most 0.759 m down over one quad (17987 ms): (-86.25, -249.00) to S 17.50..17.71; ground 17.57, beyond 17.50; edge -1.15, beyond -1.15; (-77.25, -261.50) to S 18.78..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-77.50, -261.75) to W 18.85..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -1.15; (-76.75, -261.50) to S 18.77..19.05; ground 18.00, beyond 18.00; edge -0.15, beyond -0.15; (-83.50, -261.25) to E 18.84..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -4.15; (-84.00, -261.25) to W 18.86..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -3.15; (-87.25, -260.50) to S 18.74..19.05; ground 19.00, beyond 19.00; edge -0.15, beyond -0.15; (-86.75, -260.50) to S 18.74..19.05; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-86.25, -260.50) to S 18.73..19.05; ground 18.00, beyond 18.00; edge -1.15, beyond -1.15; (-85.75, -260.50) to S 18.73..19.05; ground 18.00, beyond 18.00; edge -1.65, beyond -1.65; (-85.25, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -2.15, beyond -2.15; (-84.75, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -2.65, beyond -2.65; (-84.25, -260.50) to S 18.72..19.05; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-84.25, -261.00) to N 18.86..19.05; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-83.75, -260.50) to S 18.71..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -3.65; (-83.50, -260.75) to E 18.77..19.05; ground 18.00, beyond 18.00; edge -3.65, beyond -4.15; (-86.75, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -0.65, beyond -0.65; (-86.25, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -1.15, beyond -1.15; (-85.75, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -1.65, beyond -1.65; (-85.25, -258.50) to S 18.57..18.80; ground 18.00, beyond 18.00; edge -2.15, beyond -2.15; (-84.75, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -2.65, beyond -2.65; (-84.25, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -3.15, beyond -3.15; (-83.75, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -3.65, beyond -3.65; (-83.25, -258.50) to S 18.56..18.80; ground 18.00, beyond 18.00; edge -4.15, beyond -4.15; (-82.75, -258.50) to S 18.56..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -4.65; (-82.75, -259.00) to N 18.61..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -4.65; (-82.50, -258.75) to E 18.58..18.80; ground 17.75, beyond 17.75; edge -4.65, beyond -5.15
FAIL O 101201 places in the river: the pager's height is the sheet's at all but 1 (worst 0.1185 m)
PASS O (fault) told by the cells' own level 77893 would be off
PASS B 3 edges of the sheet hang over ground a hand lower
PASS F (fault) from the cells' own levels: 1592 low faces
SUMMARY test_river_fall: 16 checks, 2 failed
```

**test_we_water_unit** @ a212f51a (rc=1, 151 s)
```
FAIL P river at 0.0: 20808 half metres of water in both; only the rule 0, only the picture 0, at another level 7; edges over lower ground 0
FAIL P river at 0.5: 21644 half metres of water in both; only the rule 0, only the picture 0, at another level 7; edges over lower ground 0
FAIL P river at 1.0: 22101 half metres of water in both; only the rule 0, only the picture 0, at another level 5; edges over lower ground 28
FAIL H (fault) with a cell before her that she never asked about she slipped through at 0
```
