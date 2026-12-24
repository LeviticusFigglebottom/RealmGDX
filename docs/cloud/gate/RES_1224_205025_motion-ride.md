# Result 1224_205025_motion-ride (complete, by GT10)
- branch: claude/prod-motion-ride @ 8e5418ff; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 20:51 UTC, next on this box.**

**One row red of five, and it is about comfort, not about being caught: CR1 "mostly riding straight on finds it".** Riding straight on does not get her out at 5 of the 13 waters; a way out exists at every one, he can get down everywhere, and the planted old rule is caught (3 of 13). The five: (-88, -296), (56, -880), (-816, -264), (104, -808), (96, -672). The test is new in this commit, so there is no base to compare with. It runs a second time (row "again") to show whether the five are always the same.

**The second run gives the same five places and the same row, so it is no chance.** 5 of 13; the row allows a quarter, that is 3.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_river_country | 8e5418ff | **FAIL** rc=1 | 354 | 4.0 | 0 |
| test_horse_river_country (again) | 8e5418ff | **FAIL** rc=1 | 209 | 3.8 | 0 |

**test_horse_river_country** @ 8e5418ff (rc=1, 354 s)
```
FAIL CR1 and mostly riding straight on finds it  [5 of 13 not: ["(-88.0, -296.0)", "(56.0, -880.0)", "(-816.0, -264.0)", "(104.0, -808.0)", "(96.0, -672.0)"]]
HORSE RIVER COUNTRY: FAIL
```

**test_horse_river_country (again)** @ 8e5418ff (rc=1, 209 s)
```
FAIL CR1 and mostly riding straight on finds it  [5 of 13 not: ["(-88.0, -296.0)", "(56.0, -880.0)", "(-816.0, -264.0)", "(104.0, -808.0)", "(96.0, -672.0)"]]
HORSE RIVER COUNTRY: FAIL
```
