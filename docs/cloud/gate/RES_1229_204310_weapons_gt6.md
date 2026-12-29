# Result 1229_204310_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-r29 @ a95d2953; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **6 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_every_foe_hurts, test_ws8b_ranged_spells, test_db_archer, test_weapon_fit, test_saddle_fight, 20:46 UTC. **What is not named here is free.**

GT6 takes besides, 20:55 UTC: test_orientation_live; test_db_posts_e2e; test_overhaul_p6b_live_combat; .

- **test_orientation_live OQ11** and **test_overhaul_p6b_live_combat P6B-03**: the two old reds, the same on 86ae5988 and fed5ee5c; not from this branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_foe_hurts [--fixed-fps 60] | a95d2953 | pass | 169 | 4.6 | 0 |
| test_ws8b_ranged_spells | a95d2953 | pass | 62 | 3.8 | 0 |
| test_db_archer | a95d2953 | pass | 88 | 3.8 | 0 |
| test_weapon_fit [--fixed-fps 60] | a95d2953 | pass | 56 | 3.3 | 0 |
| test_saddle_fight [--fixed-fps 60] | a95d2953 | pass | 56 | 3.4 | 0 |
| test_orientation_live | a95d2953 | **FAIL** rc=1 | 297 | 5.5 | 0 |
| test_db_posts_e2e | a95d2953 | pass | 279 | 5.3 | 0 |
| test_overhaul_p6b_live_combat | a95d2953 | **FAIL** rc=1 | 136 | 6.8 | 0 |

**test_orientation_live** @ a95d2953 (rc=1, 297 s)
```
  [FAIL] [OQ11] saddled, Bramble to the archway of the Hollowbone Barrow: the line ends; every step closed in the journal and pinned; 75 cp and three gifts -- [true, true, false, 97.9626159667969, "active", 50, ["orient.flagon_token", "orient.yard_whetstone"]]
```

**test_overhaul_p6b_live_combat** @ a95d2953 (rc=1, 136 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```
