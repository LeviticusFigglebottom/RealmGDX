# Result 1229_204721_dungeons_r29_gt8 (final, 29 December 22:46 UTC, by GT8)
- branch: claude/prod-dungeons-r29@6079cd95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

Taken whole by GT8, 20:48 UTC. The long two go in parts, as in 1229_190308.

test_db_barrow_e2e BE1: the words are right ("Go down into Hollowbone Barrow"); the row also asks for `lv.world.region == null`, and the open country is on by default since 25 December. So the test is behind the switch, the barrow is not broken: a copy that turns the country off (row PROBE) has BE1 green, and 86ae59887d is red in it with the same words (row BASE86AE). Mend: drop `lv.world.region == null` from the row, or set REALM_REGION to "0" in `_run`, where it sets "" today. (The row REGION0 says nothing: that same line undid my setting.)

**The 22 SCRIPT ERRORs of test_db_bosses_unit (42 of 42 rows green) are the "train" puzzle again:** SitePuzzleModels.goal reads `P.n`, as on f4f250df (1229_190308).

**test_site_puzzles is as on f4f250df:** P1 and S1 red, 43 SCRIPT ERRORs, the same five haunted_manor plans (tiers 4 and 6) with NO_LOGIC_WAY.

test_db_boss_duels is green (1210 s). test_site_puzzles_by_hand, all but PH6: 25 of 26, the red one again PH1 `s3_site_12 plate4`, which 9c8ba4b5 mends.

Build parts 5, 6 and 7 are not run: 1229_214629 brings a newer commit, which GT6 and GT7 have.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| BASE86AE_test_db_barrow_e2e | **FAIL** | 1 | 206 | 0 | 1 |
| PROBE_test_db_barrow_e2e | PASS | 0 | 183 | 0 | 0 |
| REGION0_test_db_barrow_e2e | **FAIL** | 1 | 240 | 0 | 0 |
| build_part1 | PASS | 0 | 413 | 0 | 0 |
| build_part2 | PASS | 0 | 347 | 0 | 0 |
| build_part3 | PASS | 0 | 368 | 0 | 0 |
| build_part4 | **FAIL** | 127 | 369 | 0 | 0 |
| byhand_PH6_borrowed_supper | PASS | 0 | 66 | 0 | 0 |
| byhand_PH6_drowned_choir | PASS | 0 | 172 | 0 | 0 |
| byhand_PH6_house_that_counts | PASS | 0 | 70 | 0 | 0 |
| byhand_PH6_last_shift | PASS | 0 | 107 | 0 | 0 |
| byhand_PH6_seed1 | PASS | 0 | 1044 | 0 | 0 |
| byhand_PH6_seed10 | PASS | 0 | 943 | 0 | 0 |
| byhand_PH6_seed11 | PASS | 0 | 767 | 0 | 0 |
| byhand_PH6_seed12 | PASS | 0 | 906 | 0 | 0 |
| byhand_PH6_seed2 | PASS | 0 | 734 | 0 | 0 |
| byhand_PH6_seed3 | PASS | 0 | 836 | 0 | 0 |
| byhand_PH6_seed4 | PASS | 0 | 704 | 0 | 0 |
| byhand_PH6_seed5 | PASS | 0 | 643 | 0 | 0 |
| byhand_PH6_seed6 | PASS | 0 | 741 | 0 | 0 |
| byhand_PH6_seed7 | PASS | 0 | 920 | 0 | 0 |
| byhand_PH6_seed8 | PASS | 0 | 700 | 0 | 0 |
| byhand_PH6_seed9 | **FAIL** | 127 | 916 | 0 | 0 |
| byhand_PH6_tower_downward | PASS | 0 | 118 | 0 | 0 |
| byhand_PH6_widows_light | PASS | 0 | 102 | 0 | 0 |
| byhand_all_but_PH6 | **FAIL** | 1 | 633 | 0 | 0 |
| test_db_barrow_e2e | **FAIL** | 1 | 173 | 0 | 0 |
| test_db_boss_duels | PASS | 0 | 1210 | 0 | 0 |
| test_db_bosses_e2e | PASS | 0 | 184 | 0 | 1 |
| test_db_bosses_unit | **FAIL** | 0 | 55 | 22 | 0 |
| test_last_procession | PASS | 0 | 66 | 0 | 0 |
| test_site_presets | PASS | 0 | 286 | 0 | 0 |
| test_site_puzzles | **FAIL** | 1 | 229 | 43 | 0 |

**BASE86AE_test_db_barrow_e2e** (rc=1, 206 s)
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
(tail)
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 10/11 PASS, 1 FAIL
WARNING: 2828 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**PROBE_test_db_barrow_e2e** (rc=0, 183 s)
```
SUMMARY: 11/11 PASS, 0 FAIL
```

**REGION0_test_db_barrow_e2e** (rc=1, 240 s)
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 10/11 PASS, 1 FAIL
```

**build_part1** (rc=0, 413 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part2** (rc=0, 347 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part3** (rc=0, 368 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
```

**build_part4** (rc=127, 369 s)
```
SUMMARY: 16/16 PASS, 0 FAIL
(tail)
  [PASS] [D:warren] same plan same voxel_hash, next seed differs -- e0de09945f32 / 8bb56ca2f260
  [PASS] [X:warren] fast flood agrees with DungeonWalkability._WalkGrid on reached rooms (level 0) -- whole-volume 16261 ms (207524 cells) vs fast 2007 ms (207512 stands)
levels built and walked: 40
time 330.8 s
SUMMARY: 16/16 PASS, 0 FAIL
/home/user/gt8/g.sh: line 9: he/realmgdx-cloud/godot/godot: No such file or directory
```

**byhand_PH6_borrowed_supper** (rc=0, 66 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_PH6_drowned_choir** (rc=0, 172 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_PH6_house_that_counts** (rc=0, 70 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_PH6_last_shift** (rc=0, 107 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_PH6_seed1** (rc=0, 1044 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed10** (rc=0, 943 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed11** (rc=0, 767 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed12** (rc=0, 906 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed2** (rc=0, 734 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed3** (rc=0, 836 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed4** (rc=0, 704 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed5** (rc=0, 643 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed6** (rc=0, 741 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed7** (rc=0, 920 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed8** (rc=0, 700 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
```

**byhand_PH6_seed9** (rc=127, 916 s)
```
SUMMARY: 13/13 PASS, 0 FAIL
(tail)
  [PASS] PH6 s9_site_9 fey_hollow: 2 puzzles, 7 rooms, 3 min -- []  (18519 ms)
  [PASS] PH6 s9_site_10 cult_shrine: 2 puzzles, 10 rooms, 4 min -- []  (27952 ms)
  [PASS] PH6 s9_site_11 crypt: 2 puzzles, 14 rooms, 5 min -- []  (39640 ms)
  [PASS] PH6 s9_site_12 barrow: 2 puzzles, 10 rooms, 4 min -- []  (40030 ms)
SUMMARY: 13/13 PASS, 0 FAIL
/home/user/gt8/g.sh: line 9: he/realmgdx-cloud/godot/godot: No such file or directory
```

**byhand_PH6_tower_downward** (rc=0, 118 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_PH6_widows_light** (rc=0, 102 s)
```
SUMMARY: 2/2 PASS, 0 FAIL
```

**byhand_all_but_PH6** (rc=1, 633 s)
```
  [FAIL] PH1 9801 tangles, every one has a way on -- ["s3_site_12 pz1 pressure_plates: [\"plate4\", (0.0, 0.0)] refused in "]
SUMMARY: 25/26 PASS, 1 FAIL
(tail)
  [PASS] PH5 planted: the torch put out, the words are the old ones -- [@interact] Strike a light to it
  [PASS] PH5 with a torch in his hand he lights it from the torch -- [@interact] Strike a light to it / [@interact] Light it from your torch
  [PASS] PH5 a thing let fall sinks the next plate; a foe on a sunken one gets the darts and all come up -- s1_site_8 3,12;0;0
  [PASS] PH5 the key is for what he looks at (levers of s2_site_2, 112 places, 8 more are inside the next thing) -- 0 wrong []
  [PASS] PH5 the needle stays where the last try left it, for whoever comes later -- s2_site_2 4 of 5, at -0.66
SUMMARY: 25/26 PASS, 1 FAIL
```

**test_db_barrow_e2e** (rc=1, 173 s)
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
(tail)
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
  [PASS] BE6 Continue: the hall is without him and his ring is gone from it -- []
  [PASS] BE6 Continue: the hero has what he took, once -- ["Steel Arming Sword (Slew Eadwulf Under-Lord at the Hollowbone Barrow, yr 5)", "heater shield", "iron dagger", "Padded gambeson", "Mail collar and sleeves", "Wool hose", "leather boots", "leather glo
SUMMARY: 10/11 PASS, 1 FAIL
```

**test_db_boss_duels** (rc=0, 1210 s)
```
SUMMARY: 10/10 PASS, 0 FAIL
```

**test_db_bosses_e2e** (rc=0, 184 s)
```
SUMMARY: 12/12 PASS, 0 FAIL
WARNING: 1 ObjectDB instance was leaked at exit (run with `--verbose` for details).
```

**test_db_bosses_unit** (rc=0, 55 s)
```
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SUMMARY: 42/42 PASS, 0 FAIL
```

**test_last_procession** (rc=0, 66 s)
```
```

**test_site_presets** (rc=0, 286 s)
```
SUMMARY: 91/91 PASS, 0 FAIL, 248.7 s
```

**test_site_puzzles** (rc=1, 229 s)
```
  [FAIL] [P1] families use >= 12 distinct models, all known to the core rules -- ["pools", "train", "flip_ring", "balance", "beam", "tones", "lineage", "seal", "lock", "plates", "rings", "levers", "pipes", "push"]
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'n' on a base object of type 'Dictionary'.
  [FAIL] [S1] 1008 plans, 3984 puzzles: every one proved (solvable, shortest, skip, main-way alternative, clues before) -- ["haunted_manor/21362/t4 NO_LOGIC_WAY:pz3", "haunted_manor/37200/t4 NO_LOGIC_WAY:pz3", "haunted_manor/45119/t4 NO_LOGIC_WAY:pz4", "haunted_manor/5786/t6 NO_LOGIC_WAY:pz4", "haunted_manor/45381/t6 NO_LOGIC_WAY:pz4"]
=== 25 passed, 2 failed ===
(tail)
  [PASS] [F4] planted: a puzzle whose only skips need an item is rejected -- ["NO_SKIP:t_beam"]
  [PASS] [S12] 3320 throws of 12 models: each starts unsolved and has a way -- []
  [PASS] [F12] planted: two linked rings, one of them moved alone, are rejected (167 of the throws would be so) -- ["NO_LOGIC_WAY:t_dials"]
  sample: The ancestors' niches | grade 2 | room L1R01 | clue in L1R00: An inscription: 'Seorric, child of Eachann, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Ciaread, child of Somhairle, laid beside the one who bore them.' | clue in L1R00: An inscription: 'Eachann, child 
  [PASS] [T1] the riddles' own runtime under 90 s -- 56428 ms, beside 113488 ms for the plans
=== 25 passed, 2 failed ===
```
