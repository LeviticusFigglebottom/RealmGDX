# Result 1225_010759_switch-ground_gt10 (part, 1 to come, by GT10)
- branch: claude/cloud-z-batch6 @ f3bd0f7e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 01:09 UTC: test_region_entrances, test_region_ride, test_no_unseen_wall.** Free: test_region_line, test_country_holds (6.7 GB), test_ways_ridden.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_region_entrances | f3bd0f7e | **FAIL** rc=1 | 567 | 4.9 | 0 |
| test_region_ride | f3bd0f7e | pass | 233 | 3.9 | 0 |

**test_region_entrances** @ f3bd0f7e (rc=1, 567 s)
```
FAIL N1 entrance_site_2: the way out names the place, 'the Tangled Bower of Evilmund' (toast 'Your scouting improves: level 5.')
REGION ENTRANCES: FAILED (48 passed, 1 failed)
```
