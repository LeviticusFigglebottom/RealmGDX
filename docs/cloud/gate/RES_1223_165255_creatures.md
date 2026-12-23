# Result 1223_165255_creatures (final, 17:48 UTC, by GT3)
- branch: claude/prod-roost-beast @ 2a274c785; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_lord_fights: no verdict.** The file is not in the tree at 2a274c78, it lives on claude/prod-lord-probe only. I ran that branch's file (642e7f5a) here as an uncommitted scratch copy (row .borrowed): it fights **0 bodies** ("every finished body was fought -- 0"), because this tree's dungeon bosses do not wear the lords' bodies yet. Its red says nothing about your lords. To have the new basilisk and wyrm fought, join 2a274c78 into claude/prod-lord-probe and send that commit. The nine others run as asked, and test_big_foe_camera besides.

**test_big_foe_camera (not asked, but this commit changes it) is red in six BC1 rows, 33 of 39 green: boss_den_mother x1.00 and x1.35 and boss_ember_wyrm x1.35, each in the open and in the hall, always in `rear2`, chest to chest (0.75 m), mostly from side -1 (some 0 and 1) and mostly with the free view.** None of the limbs named in `tells` (fore_l2, fore_r2, head; arm2_l, arm2_r, head) is both unhidden and in the picture at t 0.6 to 1.0. The full lines are below. It is a measure in fixed ticks, so load has no part in it; a second run gives the same six rows.
Your tree has the weapons lane's lens as of 2a836f96 (57a9f41a). Two later commits of that lane are not in it: 0f566588 (the lens stands closer behind him) and 07e01744 (breast to breast it slides out while the foe winds up). The rows fail at 0.75 m, which is what 07e01744 is about. Whether they turn green with it is not tested; the old test was green on 07e01744 with the old bodies and without `tells`.

test_lord_bodies, test_creatures, test_fauna_life, test_beast_hunt, test_dungeon_roost, test_roost_beast, test_beast_warns, test_wide_bodies and test_biome_fauna PASS: all nine suites of your list that this tree has are green.

9 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_biome_fauna

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_beast_hunt | PASS | 110 | 2.6 | 3 |
| test_beast_warns | PASS | 27 | 1.9 | 3 |
| test_big_foe_camera | **red** | 66 | 1.9 | 2 |
| test_big_foe_camera.run2 | **red** | 61 | 1.9 | 3 |
| test_biome_fauna | PASS | 155 | 2.7 | 3 |
| test_creatures | PASS | 185 | 0.6 | 3 |
| test_dungeon_roost | PASS | 65 | 2.6 | 3 |
| test_fauna_life | PASS | 168 | 2.6 | 3 |
| test_lord_bodies | PASS | 48 | 1.9 | 3 |
| test_lord_fights.borrowed | **red** | 32 | 2.0 | 3 |
| test_roost_beast | PASS | 78 | 2.6 | 3 |
| test_wide_bodies | PASS | 434 | 2.3 | 3 |

test_big_foe_camera:
```
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 5 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 5), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, hall: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, hall: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 2), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.6 side 1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.8 side 1 at 0.8 m;
```

test_big_foe_camera.run2:
```
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, open: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, open: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 0), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_den_mother x1.00 (den_mother), 2.65 m, hall: hidden 5 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 5), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; looks up rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8
  [FAIL] BC1 :: boss_den_mother x1.35 (den_mother), 3.58 m, hall: hidden 6 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 3), the head of the one he is locked on 0, of 99 free rear2 none of ["fore_l2", "fore_r2", "head"] 0.6 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 0.8 side -1 at 0.8 m; free rear2 none of ["fore_l2", "fore_r2", "head"] 1.0 side -1 at 0.8 m; 
  [FAIL] BC1 :: boss_ember_wyrm x1.35 (ember_wyrm), 3.16 m, hall: hidden 1 (chest to chest 0 of 0 winds-up), outside 0 (chest to chest 2), the head of the one he is locked on 0, of 108 looks up rear2 none of ["arm2_l", "arm2_r", "head"] 1.0 side -1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.6 side 1 at 0.8 m; locked rear2 none of ["arm2_l", "arm2_r", "head"] 0.8 side 1 at 0.8 m;
```

test_lord_fights.borrowed:
```
  [FAIL] every finished body was fought -- 0
SUMMARY: 3/4 PASS, 1 FAIL
```
