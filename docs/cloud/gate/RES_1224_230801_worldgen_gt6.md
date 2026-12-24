# Result 1224_230801_worldgen_gt6 (complete, by GT6)
- branch: claude/prod-worldgen-country @ 85cb80fd; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_save_released_formats, test_kept_ground, test_home_plants, test_n_home_unit, test_n_land_unit, test_settlement_dress, 23:08 UTC. **What is not named here is free.**

Besides, unasked: test_every_place_stands on the three lands where it was red (7, 55120011, 7001; 1224_192911_look), since this commit says that no finder stands a thing down on unclear ground.

**All six rows are green, and so are the three lands** (row "lands_7_55120011_7001"): the stable of land 7 and plot 2 of the homestead find clear ground now. The mend holds; plot 2 had been red on the trunk b7919ac0 as well.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_save_released_formats | 85cb80fd | pass | 54 | 2.6 | 0 |
| test_kept_ground | 85cb80fd | pass | 289 | 4.2 | 0 |
| test_home_plants | 85cb80fd | pass | 403 | 4.3 | 0 |
| test_n_home_unit | 85cb80fd | pass | 38 | 2.7 | 0 |
| test_n_land_unit | 85cb80fd | pass | 38 | 2.5 | 0 |
| test_settlement_dress | 85cb80fd | pass | 127 | 2.8 | 0 |
| test_every_place_stands (lands_7_55120011_7001) | 85cb80fd | pass | 229 | 4.2 | 0 |

