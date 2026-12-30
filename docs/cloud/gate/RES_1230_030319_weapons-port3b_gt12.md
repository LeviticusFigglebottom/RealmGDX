# Result 1230_030319_weapons-port3b_gt12 (complete, by GT12, 04:48 UTC)
- branch: claude/prod-weapons-port-1229 @ 9bdfbfcab7; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly, with their own --fixed-fps
- **13 pass, 9 not, 0 to come**; SCRIPT ERROR lines: 32; leak or orphan lines: 3

**test_db_boss_answers: the test's fault, and its green rows say nothing.** Line 340 writes a job into `site_dungeons._pending` by hand without `plan`; `prefetch` (valley_site_dungeons.gd:306) now asks `is_same(jobs[lv].plan, site.plan)` and breaks off. No boss is ever set up (BA0: 0 bosses, 0 kinds of blow), so the other six rows pass over nothing. Cure: give that job `plan` = the very same dictionary as the site's. Not repeated.

**test_shut_door: breaks off in SD1.** `sd.state(slot)` has no `built` (test line 94, called from 178) and the keeper of that slot's beasts is freed (179): the place was unmounted between `_place` and the count. Then it hangs; ended by the clock of the runner. Once more alone, waiting. Why the slot is let go I have not looked into.

**test_site_break** on the older commit with the cures: SB9 "the lock says that it is the key it wants" red twice, "nine blows of a great axe do nothing" red once and green once.

**Not repeated, as the numbers are already known:** test_site_break SB9 (red in both runs on 3800ebd51c with the cures, and here) and test_valley_under_fire VF1, VF2 (three runs, the same figures each time).

**test_db_boss_duels DD4:** one fight of the list is over too soon, cult_hierophant/parry in 13 s where 15 is the least. A narrow miss; runs once more alone.

Alone: test_shut_door breaks off at the same place; test_tree_felling TF4 (walls on every side) red again; test_db_boss_duels DD4 red again, the same 13 s. None of them is load.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR | beside at start |
|---|---|---|---|---|---|---|
| test_arrow_stock | 9bdfbfca | pass | 163 | 4.5 | 0 | 2 |
| test_db_boss_answers | 9bdfbfca | **FAIL** rc=1 | 403 | 3.5 | 28 | 2 |
| test_db_boss_duels.again | 9bdfbfca | **FAIL** rc=1 | 729 | 5.2 | 0 | 0 |
| test_db_boss_duels | 9bdfbfca | **FAIL** rc=1 | 731 | 5.2 | 0 | 1 |
| test_door_way_round | 9bdfbfca | pass | 200 | 3.7 | 0 | 1 |
| test_drop_words | 9bdfbfca | pass | 122 | 4.3 | 0 | 2 |
| test_item_loop | 9bdfbfca | pass | 40 | 3.2 | 0 | 2 |
| test_person_foe | 9bdfbfca | pass | 64 | 3.3 | 0 | 1 |
| test_shut_door.again | 9bdfbfca | **FAIL (script error, then hung)** rc=-9 | 349 | 4.9 | 2 | 0 |
| test_shut_door | 9bdfbfca | **FAIL (script error, then hung)** rc=-9 | 355 | 4.8 | 2 | 2 |
| test_site_break | 9bdfbfca | **FAIL** rc=1 | 621 | 7.4 | 0 | 0 |
| test_tree_felling.again | 9bdfbfca | **FAIL** rc=1 | 128 | 6.0 | 0 | 0 |
| test_tree_felling | 9bdfbfca | **FAIL** rc=1 | 152 | 5.9 | 0 | 0 |
| test_under_fire | 9bdfbfca | pass | 52 | 3.6 | 0 | 0 |
| test_valley_under_fire | 9bdfbfca | **FAIL** rc=1 | 40 | 3.2 | 0 | 1 |
| test_vault_fight | 9bdfbfca | pass | 64 | 5.0 | 0 | 1 |
| test_vault_journey | 9bdfbfca | pass | 305 | 6.1 | 0 | 1 |
| test_vault_warden | 9bdfbfca | pass | 88 | 5.0 | 0 | 2 |
| test_vault_warden_answers | 9bdfbfca | pass | 74 | 5.0 | 0 | 2 |
| test_vault_warden_body | 9bdfbfca | pass | 64 | 3.2 | 0 | 2 |
| test_ws8b_species_hooks | 9bdfbfca | pass | 92 | 3.7 | 0 | 1 |
| test_ws8c_lurk_lock | 9bdfbfca | pass | 58 | 3.7 | 0 | 1 |

**test_db_boss_answers** @ 9bdfbfca (rc=1, 403 s)
```
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'plan' on a base object of type 'Dictionary'.
```

**test_db_boss_duels.again** @ 9bdfbfca (rc=1, 729 s)
```
  [FAIL] DD4 a won fight lasts 15 to 240 s -- ["cult_hierophant/parry:13"]
SUMMARY: 14/15 PASS, 1 FAIL
```

**test_db_boss_duels** @ 9bdfbfca (rc=1, 731 s)
```
  [FAIL] DD4 a won fight lasts 15 to 240 s -- ["cult_hierophant/parry:13"]
SUMMARY: 14/15 PASS, 1 FAIL
```

**test_shut_door.again** @ 9bdfbfca (rc=-9, 349 s)
```
SCRIPT ERROR: Invalid access to property or key 'built' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'occupants' on a base object of type 'previously freed'.
```

**test_shut_door** @ 9bdfbfca (rc=-9, 355 s)
```
SCRIPT ERROR: Invalid access to property or key 'built' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'occupants' on a base object of type 'previously freed'.
```

**test_site_break** @ 9bdfbfca (rc=1, 621 s)
```
  [FAIL] [SB9] the lock says that it is the key it wants
SUMMARY: 31/32 PASS, 1 FAIL
```

**test_tree_felling.again** @ 9bdfbfca (rc=1, 128 s)
```
  [FAIL] [TF4] walls on every side: "The last length of it. Only the stump is left."
SUMMARY: 20/21 PASS, 1 FAIL
```

**test_tree_felling** @ 9bdfbfca (rc=1, 152 s)
```
  [FAIL] [TF4] walls on every side: "The last length of it. Only the stump is left."
SUMMARY: 20/21 PASS, 1 FAIL
```

**test_valley_under_fire** @ 9bdfbfca (rc=1, 40 s)
```
  [FAIL] VF1 the cleaver goes 1.2 m to the one side and 1.1 to the other, is near after 7.9 s, not told after 8.2 (chase, chase)
  [FAIL] VF2 the shield comes on in 9.2 s, raised 77 % of the way, 0.00 m off the line
```
