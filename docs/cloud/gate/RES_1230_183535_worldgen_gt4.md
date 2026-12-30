# Result 1230_183535_worldgen_gt4 (part, 18:59 UTC, 1 to come)
- branch: claude/prod-worldgen-five-try6; run on 3791fd3b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

**GT4 has zz_survey.gd (the four journeys), test_towns_on_river and test_seat_in_reach.** To come: the last two (running). The data is there this time: no SCRIPT ERROR, and the reasons differ.

**zz_survey of four: 0 SCRIPT ERROR, whole below.**

- **The wet road is gone:** dark_age:3 has no road in the water any more (108 roads, 7 bridges).
- **Elorthas (frontier_colonies:2) is founded on a ford that has no bridge:** "why ford", river 82 m off, the nearest bridge 2696 m ("false"). The other ford, Elorthas in shattered_provinces:2, has its bridge at 165 m.
- Reasons given: pass and ford, pass and ford, harbour and mill; number 4 (dark_age:3:4) gives none, as it should.
- The realm is ruled from a hamlet in frontier_colonies:2 (Eviric) and shattered_provinces:2 (Belufell), as before.

```
SURVEY frontier_colonies:2 Halilmere town pop 469 why pass edge 1401 radius 78 bridge 1451 - ruled -
SURVEY frontier_colonies:2 Elorthas city pop 526 why ford edge 82 radius 57 bridge 2696 false ruled -
SURVEY frontier_colonies:2 RULED hamlet_6 Eviric tier 1 at (380.0, -1660.0) by realm
SURVEY frontier_colonies:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 12, "scraps": 38, "lands_grown": 4, "lands_at_odds": 0, "wild_sites": 11, "hamlets": 26, "roads": 128, "bridges": 3, "sites": 35, "biomes": 11 }
SURVEY   V hamlets: 11 outlying hamlets, wants 3 or 4
SURVEY frontier_colonies:2 done 12 facts
SURVEY shattered_provinces:2 Torilwick town pop 525 why pass edge 1079 radius 79 bridge 1226 - ruled -
SURVEY shattered_provinces:2 Elorthas city pop 1287 why ford edge 96 radius 62 bridge 165 true ruled -
SURVEY shattered_provinces:2 RULED hamlet_6 Belufell tier 1 at (1940.0, 240.0) by realm
SURVEY shattered_provinces:2 stats { "far_stands_in": { "city": 216172782113783818 }, "lands_fit": 11, "scraps": 27, "lands_at_odds": 28, "outlying_unplaced": 5, "wild_sites": 16, "hamlets": 34, "roads": 161, "bridges": 5, "sites": 40, "biomes": 10 }
SURVEY   V hamlets: 14 outlying hamlets, wants 3 or 4
SURVEY shattered_provinces:2 done 15 facts
SURVEY dark_age:3 Zanodor city pop 1492 why harbour edge 97 radius 71 bridge 152 - ruled realm
SURVEY dark_age:3 Yrestead town pop 441 why mill edge 128 radius 78 bridge 219 - ruled -
SURVEY dark_age:3 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 108, "bridges": 7, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3 done 6 facts
SURVEY dark_age:3:4 Zanodor city pop 1492 why - edge 877 radius 99 bridge 1034 - ruled -
SURVEY dark_age:3:4 Yrestead town pop 441 why - edge 2582 radius 78 bridge 3293 - ruled -
SURVEY dark_age:3:4 stats { "lands_fit": 7, "overlays": 2, "scraps": 31, "lands_grown": 1, "lands_at_odds": 0, "outlying_unplaced": 1, "wild_sites": 16, "hamlets": 17, "roads": 106, "bridges": 5, "sites": 40, "biomes": 8 }
SURVEY   V hamlets: 5 outlying hamlets, wants 3 or 4
SURVEY dark_age:3:4 done 6 facts
```

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| zz_survey of four | frontier_colonies:2 shattered_provinces:2 dark_age:3 dark_age:3:4 | PASS | 260 | 3.2 | 0 | - | 3791fd3b |
| test_seat_in_reach | - | PASS | 777 | 3.3 | 0 | - | 3791fd3b |

To come: test_towns_on_river
