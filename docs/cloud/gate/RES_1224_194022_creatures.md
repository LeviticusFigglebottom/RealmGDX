# Result 1224_194022_creatures (part, 1 to come, by GT9)
- branch: claude/prod-creatures-bodies @ 99aa609e; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 24 December 19:48 UTC, all of it.**

**test_place_bodies_walk, 135 of 139, the two old rows:** PW4 (round behind it) still does not arrive at dragon_skeleton (16.0, 0, -21.5) and mammoth_graveyard (15.5, 0, -16.5), with both seeds. They are the same places, at the same spots, as on 865b5600 (1224_185242). Everything else in the suite is green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | 99aa609e | pass | 149 | 2.7 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 99aa609e | **FAIL** rc=1 | 109 | 2.6 | 0 |
| test_beast_places | 99aa609e | pass | 56 | 2.6 | 0 |
| test_beast_lairs | 99aa609e | pass | 40 | 2.7 | 0 |
| test_wild_nests | 99aa609e | pass | 46 | 2.5 | 0 |
| test_wild_places_data | 99aa609e | pass | 48 | 2.5 | 0 |

**test_place_bodies_walk [--fixed-fps 60]** @ 99aa609e (rc=1, 109 s)
```
FAIL PW4 dragon_skeleton 11 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 dragon_skeleton 112 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 mammoth_graveyard 11 round behind it  [(15.5, 0.0, -16.5)]
FAIL PW4 mammoth_graveyard 112 round behind it  [(15.5, 0.0, -16.5)]
```
