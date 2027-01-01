# Result 0101_104502_quests-after6_gt9 (part, 3 to come, by GT9)
- branch: claude/prod-quests-after @ 133e5794; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 2 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 10:46 UTC: test_every_script_loads, test_kin_greets_2, test_kin_greets_refused, test_kin_greets_ruler, test_kin_greets_servant, test_orientation_live, test_z_one_on_the_way.** What is not named here is free.

**test_kin_greets_2 and _refused are green; test_kin_greets_ruler has one red: KG01, seed 23, "the evening after": nobody comes, and the record stays empty.** It is the only ruler of the three who is wed to somebody here, so the only one for whom the new row is played. By the code (TownKin._begin, line 104) nobody comes when the one he is wed to "stood at his bed already", or while there is no record of the life taken over (line 101). Which of the two it is, a copy of the test for seed 23 alone prints (test_kin_greets_gt9); the answer comes here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 133e5794 | pass | 151 | 3.8 | 0 |
| test_kin_greets_2 | 133e5794 | pass | 317 | 5.7 | 0 |
| test_kin_greets_refused | 133e5794 | pass | 528 | 5.7 | 0 |
| test_kin_greets_ruler | 133e5794 | **FAIL** rc=1 | 841 | 5.9 | 0 |
| test_kin_greets_gt9 (probe_seed_23) | 133e5794 | **FAIL** rc=1 | 397 | 5.8 | 0 |

**test_kin_greets_ruler** @ 133e5794 (rc=1, 841 s)
```
CHECK FAIL KG01 ruler seed 23, the evening after: somebody comes on the first evening [-1.0, 17.85, "", {  }]
TEST kin_greets_ruler FAIL (10 checks, 1 failed)
```

**test_kin_greets_gt9 (probe_seed_23)** @ 133e5794 (rc=1, 397 s)
```
CHECK FAIL KG01 ruler seed 23, the evening after: somebody comes on the first evening [-1.0, 17.85, "", {  }]
TEST kin_greets_ruler FAIL (2 checks, 1 failed)
```

test_kin_greets_gt9 (probe_seed_23) @ 133e5794, lines asked for:
```
GT9 at the start: day 36196 kin 'wed' life { "v": 1, "group": "ruler", "role": "ruler", "pid": "72057594037928239", "caller": "Sigurd of Galemund", "sex": "m", "age": 46, "home": "cottage_back_se", "state": "due", "matter": "", "title": "", "answer": "", "day": 36196 } wed { "kind": "wed_high", "pid": 72057594037928239, "name": "Sigurd of Galemund", "role": "noble" } held false
CHECK ok   KG01 ruler seed 23: a life taken over, and nobody calls on its first evening [-1.0, {  }]
GT9 before: day 36196 kin 'wed' life { "v": 1, "group": "ruler", "role": "ruler", "pid": "72057594037928239", "caller": "Sigurd of Galemund", "sex": "m", "age": 46, "home": "cottage_back_se", "state": "due", "matter": "story:petition", "title": "An answer has come from the capital", "answer": "", "day": 36196 } wed { "kind": "wed_high", "pid": 72057594037928239, "name": "Sigurd of Galemund", "role": "noble" } held false
GT9 after: day 36197 kin '' life { "v": 1, "group": "ruler", "role": "ruler", "pid": "72057594037928239", "caller": "Sigurd of Galemund", "sex": "m", "age": 46, "home": "cottage_back_se", "state": "due", "matter": "story:petition", "title": "An answer has come from the capital", "answer": "", "day": 36196 } wed { "kind": "wed_high", "pid": 72057594037928239, "name": "Sigurd of Galemund", "role": "noble" } held false
CHECK FAIL KG01 ruler seed 23, the evening after: somebody comes on the first evening [-1.0, 17.85, "", {  }]
```
