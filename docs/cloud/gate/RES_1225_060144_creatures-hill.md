# Result 1225_060144_creatures-hill (part, 1 to come, by GT6)
- branch: claude/prod-creatures-hill @ 084911f3; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6 whole, 25 December 06:03 UTC.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 084911f3 | pass | 54 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 084911f3 | **FAIL** rc=1 | 104 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 084911f3 | pass | 46 | 2.8 | 0 |

**test_place_bodies -- lane=cr** @ 084911f3 (rc=1, 104 s)
```
FAIL PB1 fossil_bed: its row  [unknown key in_hill]
FAIL PB13 fossil_bed: twenty seeds are twenty places  [11 of 190 pairs are one plan; most alike 0.94, on average 0.60; house alike 0.54, yard alike 0.37, 8 heights]
```
