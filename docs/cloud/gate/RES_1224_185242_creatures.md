# Result 1224_185242_creatures (complete, by GT6)
- branch: claude/prod-creatures-bodies @ 865b5600; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

Taken by GT6, 24 December 18:56 UTC.

**test_place_bodies_walk, 47 of 51, two places, the branch's own:** in PW4 (he goes round behind the place from the left side to the right) he does not arrive at dragon_skeleton, at (16.0, 0, -21.5), and at mammoth_graveyard, at (15.5, 0, -16.5); the same spot with both seeds, 11 and 112, so it is the body and no chance. Everything else is green: walking up, to each thing and back, and the planted wall is told.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_place_bodies | 865b5600 | pass | 82 | 2.7 | 0 |
| test_place_bodies_walk [--fixed-fps 60] | 865b5600 | **FAIL** rc=1 | 60 | 2.6 | 0 |
| test_beast_places | 865b5600 | pass | 48 | 2.5 | 0 |
| test_beast_lairs | 865b5600 | pass | 42 | 2.7 | 0 |
| test_wild_monsters | 865b5600 | pass | 78 | 2.8 | 0 |
| test_wild_nests | 865b5600 | pass | 40 | 2.5 | 0 |
| test_wild_places_data | 865b5600 | pass | 36 | 2.5 | 0 |

**test_place_bodies_walk [--fixed-fps 60]** @ 865b5600 (rc=1, 60 s)
```
FAIL PW4 dragon_skeleton 11 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 dragon_skeleton 112 round behind it  [(16.0, 0.0, -21.5)]
FAIL PW4 mammoth_graveyard 11 round behind it  [(15.5, 0.0, -16.5)]
FAIL PW4 mammoth_graveyard 112 round behind it  [(15.5, 0.0, -16.5)]
```
