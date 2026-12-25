# Result 1225_010759_switch-ground_gt9 (complete, by GT9)
- branch: claude/pc-country-on @ 0e188984; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **9 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 03:13 UTC, what was left: test_region_line, test_country_holds, test_ways_ridden (sets 0 to 6).** They run on the tip of claude/pc-country-on, 0e188984, which has the f3bd0f7e asked for and 5ab585d8 in it: nearer to what is turned on (seen.py: RUN, all three).

**All nine rows are green.** The list is done.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_line | 0e188984 | pass | 941 | 7.1 | 0 |
| test_country_holds | 0e188984 | pass | 558 | 7.3 | 0 |
| test_ways_ridden -- set=0 | 0e188984 | pass | 359 | 4.4 | 0 |
| test_ways_ridden -- set=1 | 0e188984 | pass | 275 | 4.4 | 0 |
| test_ways_ridden -- set=2 | 0e188984 | pass | 297 | 4.3 | 0 |
| test_ways_ridden -- set=3 | 0e188984 | pass | 307 | 4.3 | 0 |
| test_ways_ridden -- set=4 | 0e188984 | pass | 237 | 4.1 | 0 |
| test_ways_ridden -- set=5 | 0e188984 | pass | 390 | 4.4 | 0 |
| test_ways_ridden -- set=6 | 0e188984 | pass | 235 | 4.2 | 0 |

