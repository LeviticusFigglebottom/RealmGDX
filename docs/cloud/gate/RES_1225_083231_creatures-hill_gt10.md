# Result 1225_083231_creatures-hill_gt10 (complete, by GT10)
- branch: claude/prod-creatures-hill @ fc6ef47b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 08:35 UTC: test_place_bodies, test_beast_places, test_place_bodies_walk, test_place_bodies_stand.** What is not named here is free.

**Run on fc6ef47b, the branch's newest commit, not on e1d84a31: test_place_bodies and test_place_bodies_walk (lane=cr).** test_beast_places and test_place_bodies_stand are asked for anew there (1225_091608_creatures-hill), taken there.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies -- lane=cr | fc6ef47b | pass | 110 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | fc6ef47b | pass | 54 | 2.8 | 0 |

