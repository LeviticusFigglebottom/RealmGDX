# Result 1225_071423_creatures-hill_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-creatures-hill @ 465678e7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:17 UTC: test_beast_places, test_place_bodies, test_beast_lairs, test_place_bodies_walk, test_place_bodies_stand.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 465678e7 | pass | 86 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 465678e7 | **FAIL** rc=1 | 130 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 465678e7 | pass | 78 | 2.8 | 0 |

**test_place_bodies -- lane=cr** @ 465678e7 (rc=1, 130 s)
```
FAIL PB1 fossil_bed: its row  [unknown key in_hill]
FAIL PB13 fossil_bed: twenty seeds are twenty places  [15 of 190 pairs are one plan; most alike 0.95, on average 0.64; house alike 0.57, yard alike 0.38, 8 heights]
```
