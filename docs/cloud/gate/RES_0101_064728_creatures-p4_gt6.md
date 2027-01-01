# Result 0101_064728_creatures-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-creatures-crag-p4 @ 288eb6aa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_foe_climbs_camp, test_foe_climbs, 07:08 UTC. **What is not named here is free.**

**test_foe_climbs_camp on 288eb6aa: 7 of 7, the safe spot of the crag camp is gone.** At the camp's own middle, where he stood 0.44 m up and took 2 blows in 7200 frames on 08bfe3f5, the three outlaws now land 13 blows, 7 of them in the second half; on open ground beside it also 13 (8 late). Nobody goes through a wall, nobody is left inside one. The planted row (the tower one block again) shows the old fault: 0 blows. test_foe_climbs follows here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_foe_climbs_camp [--fixed-fps 60] | 288eb6aa | pass | 231 | 5.3 | 0 |
| test_foe_climbs [--fixed-fps 60] | 288eb6aa | pass | 195 | 4.8 | 0 |

