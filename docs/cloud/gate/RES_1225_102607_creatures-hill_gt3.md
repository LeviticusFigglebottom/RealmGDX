# Result 1225_102607_creatures-hill_gt3 (part, 4 to come, 10:32 UTC, by GT3)
- branch: claude/prod-creatures-hill @ 0ce26e182; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_beast_places, test_place_bodies_lane_cr_from_901, test_place_bodies_stand, test_place_bodies_walk_lane_cr.** Whoever takes one of these: name it in your RES file, and it leaves this list.

Answers 1225_102516 too (same commit, same list); 1225_102342 (981892ddb) is an older commit of the branch and is not run.

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_place_bodies_lane_cr | **red** | 118 | 2.9 | 2 |

test_place_bodies_lane_cr:
```
FAIL PB13 fossil_bed: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.90, on average 0.58; house alike 0.51, yard alike 0.41, 5 heights]
```
