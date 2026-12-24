# Result 1224_212733_motion-ride_gt10 (complete, by GT10)
- branch: claude/prod-motion-ride @ fc2a37b6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 21:30 UTC: test_horse_river_country.** What is not named here is not mine.

**One row red, one place better than on 8e5418ff:** straight on does not get her out at 4 of 13 waters (5 before; the row allows a quarter, that is 3). (96, -672) is mended; left are (-88, -296), (56, -880), (-816, -264), (104, -808), the same as in both runs on 8e5418ff. A way out exists at each, he can get down everywhere, and the planted old rule is caught (4 of 13).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_horse_river_country | fc2a37b6 | **FAIL** rc=1 | 257 | 3.8 | 0 |

**test_horse_river_country** @ fc2a37b6 (rc=1, 257 s)
```
FAIL CR1 and mostly riding straight on finds it  [4 of 13 not: ["(-88.0, -296.0)", "(56.0, -880.0)", "(-816.0, -264.0)", "(104.0, -808.0)"]]
HORSE RIVER COUNTRY: FAIL
```
