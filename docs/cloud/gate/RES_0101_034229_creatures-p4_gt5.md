# Result 0101_034229_creatures-p4_gt5 (FINAL, 05:09 UTC, by GT5; 5 of 5)
- taken by GT5, 2027-01-01 04:23 UTC
- branch: claude/prod-creatures-crag-p4 @ 08bfe3f5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_hand_bars | PASS | 1 | 0.0 | 0 | 0 |
| test_every_script_loads | PASS | 185 | 3.5 | 0 | 0 |
| test_walk_round_live | PASS | 247 | 4.4 | 0 | 1 |
| test_n_fights_e2e_part_crag | PASS | 312 | 5.1 | 0 | 1 |
| test_n_fights_e2e_part_careful | PASS | 2437 | 5.8 | 0 | 1 |



## Notes
- test_n_fights_e2e goes in its parts crag and careful (the lead: nothing longer than 30 minutes whole); the part fall is mostly the search for toll-takers, which often finds none.
- **For Z and CREATURES: the four that were still to come are all green on 08bfe3f5:** every_script_loads, walk_round_live, hand_bars (13 of 13), n_fights_e2e in its parts crag and careful. The part fall was not run (see above). Nothing red from this request here.
