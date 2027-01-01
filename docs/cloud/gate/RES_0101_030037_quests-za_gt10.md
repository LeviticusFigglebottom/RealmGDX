# Result 0101_030037_quests-za_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-quests-p4 @ 6c633770; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 1; leak or orphan lines: 0

**Taken by GT10, 03:18 UTC: test_first_evening_hall, test_to_the_crag, test_orientation_live, test_one_truth, test_every_script_loads.** What is not named here is free.
test_orientation_live: every row passes, the red is one SCRIPT ERROR: valley_fireside.gd:80 (_person) asks the script of a guest who has none (called by test_orientation_live.gd:129, _one_face).
Red once, not repeated, because the branch has moved on since: test_one_truth, test_orientation_live.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | 6c633770 | pass | 337 | 5.4 | 0 |
| test_to_the_crag | 6c633770 | pass | 275 | 5.7 | 0 |
| test_orientation_live | 6c633770 | **FAIL** rc=99 | 285 | 5.1 | 1 |
| test_one_truth | 6c633770 | **FAIL** rc=1 | 161 | 4.6 | 0 |
| test_every_script_loads | 6c633770 | pass | 128 | 3.5 | 0 |

**test_orientation_live** @ 6c633770 (rc=99, 285 s)
```
SCRIPT ERROR: Cannot call method 'get_script_constant_map' on a null value.
```

**test_one_truth** @ 6c633770 (rc=1, 161 s)
```
  [FAIL] OT3 while the boy is missing the camp's own card stays shut -- [(-37.5, 20.75, 166.0), ["places:wp:bandit_camp"]]
  [FAIL] OT3 from every side the wagon has its words (16 sides) -- [[0, "", (0.3, 0.0, 2.4)], [1, "", (0.9, 0.0, 2.2)], [2, "", (1.7, 0.0, 1.7)], [3, "", (2.2, 0.0, 0.9)], [4, "", (2.4, 0.0, 0.0)], [5, "", (2.2, 0.0, -0.9)], [6, "", (1.7, 0.0, -1.7)], [7, "", (0.9, 0.0, -2.2)], [8, "", (0.0, 0.0, -2.4)], [9, "", (-0.9, 0.0, -2.2)], [10, "", (-1.7, 0.0, -1.7)], [11, "", (-2.2, 0.0, -0.9)], [12, "", (-2.4, 0.0, 0.0)], [13, "", (-2.2, 0.0, 0.9)], [14, "", (-1.7, 0.0, 1.7)], [15, "", (-0.9, 0.0, 2.2)]]
  [FAIL] OT4 the mark is at Ser Aldric, of whom the aim speaks -- ["wagon", { "key": "orient_wilkin", "title": "Wilkin\'s Wagon", "pos": (-35.5, 20.75, 172.0), "person": false, "tall": 0.0, "way": "" }, (-23.00543, 3.0, -23.2663), "Look into the wagon."]
  [FAIL] OT4 at the table he offers neither lesson nor bout -- ["Will you cross swords with me?"]
TEST one_truth FAIL (4)
```
