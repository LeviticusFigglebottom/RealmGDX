# Result 0101_135953_creatures-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-creatures-arrows-p4 @ bba58764; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 5

**Taken by GT10, 14:04 UTC: test_arrow_comes_to_rest, test_overhaul_p6a_weapons, test_overhaul_p6b_live_combat, test_every_foe_hurts, test_first_evening_hall, test_every_script_loads.** What is not named here is free.
**test_arrow_comes_to_rest AR1 and test_overhaul_p6b_live_combat P6B-03 are red twice, the same row each time.** The latter runs once on the named head 66d7fd8655 to say whose it is.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_arrow_comes_to_rest [--fixed-fps 60] | bba58764 | **FAIL** rc=1 | 102 | 4.8 | 0 |
| test_overhaul_p6a_weapons [--fixed-fps 60] | bba58764 | pass | 44 | 3.7 | 0 |
| test_overhaul_p6b_live_combat [--fixed-fps 60] | bba58764 | **FAIL** rc=1 | 132 | 6.8 | 0 |
| test_every_foe_hurts [--fixed-fps 60] | bba58764 | pass | 106 | 4.8 | 0 |
| test_first_evening_hall | bba58764 | pass | 287 | 5.7 | 0 |
| test_every_script_loads | bba58764 | pass | 142 | 3.7 | 0 |
| test_arrow_comes_to_rest (once more) [--fixed-fps 60] | bba58764 | **FAIL** rc=1 | 110 | 4.8 | 0 |
| test_overhaul_p6b_live_combat (once more) [--fixed-fps 60] | bba58764 | **FAIL** rc=1 | 144 | 6.9 | 0 |
| test_overhaul_p6b_live_combat (base) [--fixed-fps 60] | 66d7fd86 | **FAIL** rc=1 | 136 | 6.8 | 0 |

**test_arrow_comes_to_rest [--fixed-fps 60]** @ bba58764 (rc=1, 102 s)
```
  [FAIL] AR1 he is struck: it stands in { "torso of him": 1, "lower_arm_l of him": 5 }, goes with him 0 of 6, has fallen off and lies 0 of 6
SUMMARY: 7/8 PASS, 1 FAIL
```

test_arrow_comes_to_rest [--fixed-fps 60] @ bba58764, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] AR0 open ground at (-12.94095, 2.75, 48.29629)
    it took [12.0, 12.0, 12.0, 12.0, 12.0, 12.0]
  [FAIL] AR1 he is struck: it stands in { "torso of him": 1, "lower_arm_l of him": 5 }, goes with him 0 of 6, has fallen off and lies 0 of 6
    it took [0.6, 0.6, 0.6, 0.6, 0.6, 0.6]
  [PASS] AR2 the shield takes it: { "shield of him": 6 }, 3 at most in the board
  [PASS] AR3 he rolls through 3 of 6 unhurt: { "ground": 3 }, 3 of them behind him
  [PASS] AR4 it goes past him: { "ground": 6 }
  [PASS] AR5 one of his company is struck: { "torso of another": 4 }
  [PASS] AR6 planted: stopped in the air, it is held by nothing ('')
  [PASS] AR7 3 fallen, what they held lies by them:
      bandit_skirmisher (falchion) up to 0.00 m over the ground, 0 of 21 points in him
      bandit_cleaver (great_dane_axe) up to 0.00 m over the ground, 0 of 21 points in him
      bandit_marksman (recurve_bow) up to 0.07 m over the ground, 0 of 21 points in him
SUMMARY: 7/8 PASS, 1 FAIL
```

**test_overhaul_p6b_live_combat [--fixed-fps 60]** @ bba58764 (rc=1, 132 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```

**test_arrow_comes_to_rest (once more) [--fixed-fps 60]** @ bba58764 (rc=1, 110 s)
```
  [FAIL] AR1 he is struck: it stands in { "torso of him": 1, "lower_arm_l of him": 5 }, goes with him 0 of 6, has fallen off and lies 0 of 6
SUMMARY: 7/8 PASS, 1 FAIL
```

test_arrow_comes_to_rest (once more) [--fixed-fps 60] @ bba58764, lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
  [PASS] AR0 open ground at (-12.94095, 2.75, 48.29629)
    it took [12.0, 12.0, 12.0, 12.0, 12.0, 12.0]
  [FAIL] AR1 he is struck: it stands in { "torso of him": 1, "lower_arm_l of him": 5 }, goes with him 0 of 6, has fallen off and lies 0 of 6
    it took [0.6, 0.6, 0.6, 0.6, 0.6, 0.6]
  [PASS] AR2 the shield takes it: { "shield of him": 6 }, 3 at most in the board
  [PASS] AR3 he rolls through 3 of 6 unhurt: { "ground": 3 }, 3 of them behind him
  [PASS] AR4 it goes past him: { "ground": 6 }
  [PASS] AR5 one of his company is struck: { "torso of another": 4 }
  [PASS] AR6 planted: stopped in the air, it is held by nothing ('')
  [PASS] AR7 3 fallen, what they held lies by them:
      bandit_skirmisher (falchion) up to 0.00 m over the ground, 0 of 21 points in him
      bandit_cleaver (great_dane_axe) up to 0.00 m over the ground, 0 of 21 points in him
      bandit_marksman (recurve_bow) up to 0.07 m over the ground, 0 of 21 points in him
SUMMARY: 7/8 PASS, 1 FAIL
```

**test_overhaul_p6b_live_combat (once more) [--fixed-fps 60]** @ bba58764 (rc=1, 144 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```

**test_overhaul_p6b_live_combat (base) [--fixed-fps 60]** @ 66d7fd86 (rc=1, 136 s)
```
  [FAIL] [P6B-03] Live 4-slot weapon switching updates RigActor stances & single-pass ViewModel with 0 SubViewports -- archs=["arming_sword", "great_dane_axe", "recurve_bow", "spell_staff"] stances=["shield_guard", "heavy_2h", "bow_draw", "staff_channel"] subviewports=1
```
