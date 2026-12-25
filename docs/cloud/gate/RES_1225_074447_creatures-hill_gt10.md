# Result 1225_074447_creatures-hill_gt10 (complete, by GT10)
- branch: claude/prod-creatures-hill @ 2cc7ec40; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 07:46 UTC: test_place_bodies, test_beast_places, test_place_bodies_walk, test_place_bodies_stand.** What is not named here is free.

**test_place_bodies_stand is superseded by e1d84a31 (request 1225_083231_creatures-hill), taken there. The other three are green here: the fossil bed's twenty seeds are twenty places again (PB13), and in_hill is known (PB1).**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies -- lane=cr | 2cc7ec40 | pass | 139 | 3.0 | 0 |
| test_beast_places | 2cc7ec40 | pass | 70 | 2.9 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 2cc7ec40 | pass | 60 | 2.8 | 0 |

