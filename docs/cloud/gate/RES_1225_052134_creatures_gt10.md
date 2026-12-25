# Result 1225_052134_creatures_gt10 (complete, by GT10)
- branch: claude/prod-creatures-bodies @ 76adddf5; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 05:21 UTC: test_beast_places, test_place_bodies, test_place_bodies_walk, test_place_bodies_stand.** What is not named here is free.

**All 4 are green.** test_place_bodies_stand was walked with the seven kinds asked for (Y_BODIES as in the request); the kinds outside that list are not looked at here. Its first run was killed for memory (a second game of this box, not the suite's), so the row is from the second.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 76adddf5 | pass | 66 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 76adddf5 | pass | 128 | 3.0 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 76adddf5 | pass | 60 | 2.8 | 0 |
| test_place_bodies_stand | 76adddf5 | pass | 676 | 4.9 | 0 |

