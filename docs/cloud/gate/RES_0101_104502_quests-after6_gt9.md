# Result 0101_104502_quests-after6_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-quests-after @ 133e5794; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:46 UTC: test_every_script_loads, test_kin_greets_2, test_kin_greets_refused, test_kin_greets_ruler, test_kin_greets_servant, test_orientation_live, test_z_one_on_the_way.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 133e5794 | pass | 151 | 3.8 | 0 |
| test_kin_greets_2 | 133e5794 | pass | 317 | 5.7 | 0 |
| test_kin_greets_refused | 133e5794 | pass | 528 | 5.7 | 0 |
| test_kin_greets_ruler | 133e5794 | **FAIL** rc=1 | 841 | 5.9 | 0 |

**test_kin_greets_ruler** @ 133e5794 (rc=1, 841 s)
```
CHECK FAIL KG01 ruler seed 23, the evening after: somebody comes on the first evening [-1.0, 17.85, "", {  }]
TEST kin_greets_ruler FAIL (10 checks, 1 failed)
```
