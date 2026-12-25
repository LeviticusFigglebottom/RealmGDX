# Result 1225_030007_weapons-slopesR2_gt10 (complete, by GT10)
- branch: claude/prod-living-waters @ f19aa4c9; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 03:04 UTC: test_river_fall.** What is not named here is free.

**12 of 13; the one red row, F, is as GT4 found it on f3a3ff8a: 13 low faces. This version says where: all thirteen are in Belorgard's upper channel, x -88 to -76, z -246 to -176, none in the country farther out.** Two spots:
- at z -246 and -242 the drawn water is 17.11 and 16.11 while the cells there say 18.95 (the first station's level), 0.21 to 0.22 m a step;
- at z -176.5, by the lip, 0.20 to 0.45 m; the cells there say -1.60, the level below.
It is the same stretch in which test_region_callers finds the drawn surface and `query_water_y` apart (1225_024650, GT10; its parent is green): the cells keep the old levels there. One mend is likely to answer both. Word for word:
```
a low face at (-87.25, 17.11, -246.0), 0.21 m: -0.2 m from the river's edge, its cells there 18.95, the nearest fall 760 m off
a low face at (-86.75, 17.11, -246.0), 0.21 m: -0.7 m from the river's edge, its cells there 18.95, the nearest fall 760 m off
a low face at (-86.25, 17.11, -246.0), 0.21 m: -1.2 m from the river's edge, its cells there 18.95, the nearest fall 760 m off
a low face at (-76.75, 17.11, -246.0), 0.21 m: -0.2 m from the river's edge, its cells there 18.95, the nearest fall 756 m off
a low face at (-87.25, 16.11, -242.0), 0.22 m: -0.2 m from the river's edge, its cells there 18.95, the nearest fall 764 m off
a low face at (-86.75, 16.11, -242.0), 0.22 m: -0.7 m from the river's edge, its cells there 18.95, the nearest fall 764 m off
a low face at (-76.75, 16.11, -242.0), 0.22 m: -0.2 m from the river's edge, its cells there 18.95, the nearest fall 760 m off
a low face at (-87.25, 11.73, -176.5), 0.45 m: -3.3 m from the river's edge, its cells there -1.60, the nearest fall 825 m off
a low face at (-86.75, 11.73, -176.5), 0.45 m: -3.7 m from the river's edge, its cells there -1.60, the nearest fall 825 m off
a low face at (-86.25, 11.73, -176.5), 0.45 m: -4.1 m from the river's edge, its cells there -1.60, the nearest fall 825 m off
a low face at (-77.75, 11.73, -176.5), 0.45 m: -4.0 m from the river's edge, its cells there -1.60, the nearest fall 822 m off
a low face at (-77.25, 11.85, -176.5), 0.20 m: -3.6 m from the river's edge, its cells there -1.60, the nearest fall 821 m off
a low face at (-76.75, 11.85, -176.5), 0.20 m: -3.2 m from the river's edge, its cells there -1.60, the nearest fall 821 m off
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_river_fall | f19aa4c9 | **FAIL** rc=1 | 121 | 3.6 | 0 |

**test_river_fall** @ f19aa4c9 (rc=1, 121 s)
```
FAIL F 4 pages, 1 falls on them: 13 low faces across 381836 corners of water; at most 0.163 m down over one quad (27361 ms)
SUMMARY test_river_fall: 13 checks, 1 failed
```
