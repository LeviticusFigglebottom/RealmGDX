# Result 1229_225427_ui-second_gt6 (complete, by GT6)
- branch: claude/prod-ui-r29-second @ fa65f3d6; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

1 name(s) not on the branch, not run.

taken by GT6: suites test_key_by_the_look, test_interact_pick, test_hall_pages_by_keys, test_every_script_loads, test_valley_interact_pick, test_fight_prompts, 23:38 UTC. **What is not named here is free.**

GT6 takes besides, 23:38 UTC: test_orientation_live; test_valley_mounts; test_ride_to_barrow; test_plot_join; test_z_belorgard_fit; .

**Free for all again, 23:47 UTC (not begun here):** test_orientation_live; test_ride_to_barrow; test_plot_join; test_z_belorgard_fit

What is given back is GT3s.
- **test_key_by_the_look KL1:** 35 of 3093 places wrong, all named ones at the door of cottage_flagon (home_look asked, home_keeper answered). KL1 at that door was red with 35 places on 23 December too (prod-key-looks).
- **KL5:** the key is hers, as wished, but the plant "by nearness" gives her as well (the horse stands at 1.4 m, the other at 2.6 m), so the plant proves nothing in this setup.
- test_fight_prompts is not on fa65f3d6.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_key_by_the_look | fa65f3d6 | **FAIL** rc=1 | 311 | 4.6 | 0 |
| test_interact_pick | fa65f3d6 | pass | 36 | 3.3 | 0 |
| test_hall_pages_by_keys | fa65f3d6 | pass | 68 | 5.1 | 0 |
| test_every_script_loads | fa65f3d6 | pass | 122 | 3.2 | 0 |
| test_valley_interact_pick | fa65f3d6 | pass | 124 | 4.5 | 0 |
| test_fight_prompts | fa65f3d6 | **NOT RUN** | 0 |  | 0 |
| test_valley_mounts | fa65f3d6 | pass | 247 | 4.7 | 0 |

**test_key_by_the_look** @ fa65f3d6 (rc=1, 311 s)
```
CHECK FAIL KL1 the key is for what he looks at (166 things, 3093 places) 35 wrong ["home_look:cottage_flagon:2 from 0, 0.8 m: home_keeper:cottage_flagon, 0.86 m, 21 degrees", "home_look:cottage_flagon:2 from 45, 0.8 m: home_keeper:cottage_flagon, 0.62 m, 21 degrees", "home_look:cottage_flagon:2 from 135, 0.8 m: home_keeper:cottage_flagon, 0.62 m, 21 degrees", "home_look:cottage_flagon:2 from 180, 0.8 m: home_keeper:cottage_flagon, 0.86 m, 21 degrees", "home_look:cottage_flagon:2 from 270, 0.8 m: home_keeper:cottage_flagon, 1.11 m, 0 degrees", "home_look:cottage_flagon:2 from 270, 1.1 m: home_k
CHECK FAIL KL5 his eyes on his horse, somebody nearer at his back: the key is hers; planted, by nearness, it is not [{ "kind": "mount", "horse": "bramble", "distance_m": 1.39999997615814 }, "combat:loot_arming_sword_1", 2.59422469139099, { "kind": "mount", "horse": "bramble", "distance_m": 1.39999997615814 }]
TEST key_by_the_look FAIL (10 checks, 2 failed)
```

**test_fight_prompts** @ fa65f3d6 (rc=-2, 0 s)
```
no such suite on this commit
```
