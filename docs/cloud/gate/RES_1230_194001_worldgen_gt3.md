# Result 1230_194001_worldgen_gt3 (part, 2 to come, 19:49 UTC, by GT3)
- branch: claude/prod-worldgen-five-try9 @ ba7d43f30; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_towns_whole_old_empire_1, zz_plan_dump.part1.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**ba7d43f30a loads** (test_every_script_loads green, SCRIPT ERROR lines: 0).

**The crane stands whole:** `docs/cloud/gate/files/forms_1230_194001.jpg` on `claude/cloud-gt3-plans`, a drawn sheet of the voxels, no picture of the game. House, two wheels, jib, rope and load are there in all three seeds, with a lamp post, a capstan and goods that differ. Trimmed as loose: 48 voxels of the crane (49,569 before), none of the net loft (1052 before); nets hang under the loft.

**test_towns_on_river is on RES_1230_190413_worldgen_gt3:** green on 3e76960ece, whole output there; it does not run again.

**test_quarter_things: one row red of the seven before,** by 12 mm:

```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (2.5625, 4.8125)
```

settlement_rules.json says `"harbour_crane": [2.6, 4.8]` and it covers 4.8125 m; the test wants the rule at least as large and less than 0.11 larger, so 4.85 or 4.9 is right.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| dump_forms | PASS | 53 | 3.0 | 2 |
| test_every_script_loads | PASS | 174 | 3.0 | 2 |
| test_quarter_things | **red** | 108 | 3.1 | 3 |

test_quarter_things:
```
  [FAIL] harbour_crane: the rules know the ground it covers (holds false, with the fault false) (2.5625, 4.8125)
```
