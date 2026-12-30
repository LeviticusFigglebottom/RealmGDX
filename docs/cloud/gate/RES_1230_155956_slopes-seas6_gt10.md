# Result 1230_155956_slopes-seas6_gt10 (complete, by GT10)
- branch: claude/prod-slopes-seas @ 0eddb4ad; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 suites green, 1 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 16:07 UTC: test_great_water.** What is not named here is free. 

**Three seas red:** frozen medium seed 1 (4 landings of 227 not walkable, 1 shut in above), temperate large seed 2 and hot large seed 2 (1 of 86 each, the same landing at (-1117, 2496)). The FAIL-LIST lines stand below, whole. The repeat says the same.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_great_water | 0eddb4ad | **FAIL** rc=1 | 1131 | 3.4 | 0 |
| test_great_water (once more) | 0eddb4ad | **FAIL** rc=1 | 1298 | 3.4 | 0 |

**test_great_water** @ 0eddb4ad (rc=1, 1131 s)
```
FAIL-LIST landing (-1077.0, 3216.0), (1.0, -0.08) 60 m long, on into the land true, worst rise 1.5 at 0 m, -0.8 aside: [-1.1, -0.9, -0.7, -0.4, -0.1, 1.2, 1.3, 1.4, 1.4]; edge -0.0, { "edge": -0.00000767068305, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 22 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1104.0, 3264.0), (-0.99, -0.13) 60 m long, on into the land true, worst rise 1.1 at 24 m, 0.8 aside: [3.4, 4.3, 5.3, 6.3, 7.4, 8.3, 9.2, 10.0, 10.8]; edge 23.7, { "edge": 23.6958120750936, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 22 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1077.0, 3264.0), (1.0, 0.05) 60 m long, on into the land true, worst rise 1.5 at 0 m, -0.8 aside: [-1.2, -0.9, -0.7, -0.4, 1.0, 1.2, 1.4, 1.4, 1.4]; edge 0.0, { "edge": 0.0000541132905, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 17 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1111.0, 3312.0), (-0.99, -0.12) 60 m long, on into the land false, worst rise 2.1 at 60 m, -0.8 aside: [0.7, 1.1, 2.0, 3.5, 5.3, 7.4, 9.8, 12.3, 14.8]; edge 59.9, { "edge": 59.8725385902065, "form": "fjord", "second": "marsh", "weight": 0.99948768824849, "high": 26.9916091587853 }, river 18 m, mouth (-1276.0, 3422.0)
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
FAIL-LIST landing (-1117.0, 2496.0), (0.15, -0.99) 60 m long, on into the land true, worst rise 1.1 at 11 m, 0.8 aside: [3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7]; edge 11.0, { "edge": 11.0329097612621, "form": "beach", "second": "cliff", "weight": 0.51459716591469, "high": 13.970372185522 }, river 547 m, mouth (-583.0, 2306.0)
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL-LIST landing (-1117.0, 2496.0), (0.15, -0.99) 60 m long, on into the land true, worst rise 1.1 at 11 m, 0.8 aside: [3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7]; edge 11.0, { "edge": 11.0329097612621, "form": "beach", "second": "cliff", "weight": 0.51459716591469, "high": 13.970372185522 }, river 547 m, mouth (-583.0, 2306.0)
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
SUMMARY 3 FAILED
```

**test_great_water (once more)** @ 0eddb4ad (rc=1, 1298 s)
```
FAIL-LIST landing (-1077.0, 3216.0), (1.0, -0.08) 60 m long, on into the land true, worst rise 1.5 at 0 m, -0.8 aside: [-1.1, -0.9, -0.7, -0.4, -0.1, 1.2, 1.3, 1.4, 1.4]; edge -0.0, { "edge": -0.00000767068305, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 22 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1104.0, 3264.0), (-0.99, -0.13) 60 m long, on into the land true, worst rise 1.1 at 24 m, 0.8 aside: [3.4, 4.3, 5.3, 6.3, 7.4, 8.3, 9.2, 10.0, 10.8]; edge 23.7, { "edge": 23.6958120750936, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 22 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1077.0, 3264.0), (1.0, 0.05) 60 m long, on into the land true, worst rise 1.5 at 0 m, -0.8 aside: [-1.2, -0.9, -0.7, -0.4, 1.0, 1.2, 1.4, 1.4, 1.4]; edge 0.0, { "edge": 0.0000541132905, "form": "fjord", "second": "marsh", "weight": 1.0, "high": 27.0 }, river 17 m, mouth (-1276.0, 3422.0)
FAIL-LIST landing (-1111.0, 3312.0), (-0.99, -0.12) 60 m long, on into the land false, worst rise 2.1 at 60 m, -0.8 aside: [0.7, 1.1, 2.0, 3.5, 5.3, 7.4, 9.8, 12.3, 14.8]; edge 59.9, { "edge": 59.8725385902065, "form": "fjord", "second": "marsh", "weight": 0.99948768824849, "high": 26.9916091587853 }, river 18 m, mouth (-1276.0, 3422.0)
FAIL frozen medium seed 1: 227 landings, all of them walkable from the water and on into the land (4 not, 1 of them shut in above)
FAIL-LIST landing (-1117.0, 2496.0), (0.15, -0.99) 60 m long, on into the land true, worst rise 1.1 at 11 m, 0.8 aside: [3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7]; edge 11.0, { "edge": 11.0329097612621, "form": "beach", "second": "cliff", "weight": 0.51459716591469, "high": 13.970372185522 }, river 547 m, mouth (-583.0, 2306.0)
FAIL temperate large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
FAIL-LIST landing (-1117.0, 2496.0), (0.15, -0.99) 60 m long, on into the land true, worst rise 1.1 at 11 m, 0.8 aside: [3.3, 3.6, 4.5, 5.5, 6.2, 6.7, 7.1, 7.4, 7.7]; edge 11.0, { "edge": 11.0329097612621, "form": "beach", "second": "cliff", "weight": 0.51459716591469, "high": 13.970372185522 }, river 547 m, mouth (-583.0, 2306.0)
FAIL hot large seed 2: 86 landings, all of them walkable from the water and on into the land (1 not, 0 of them shut in above)
SUMMARY 3 FAILED
```
