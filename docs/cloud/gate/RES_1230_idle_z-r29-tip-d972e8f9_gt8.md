# Result 1230_idle_z-r29-tip-d972e8f9_gt8 (final, 30 December 16:17 UTC, by GT8)
- branch: claude/cloud-z-r29@d972e8f9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Begun before anybody asks (cloud-z-r29 first).** d972e8f9 adds e6606c80 and itself, the friend by the dead: what that reaches. Taken by GT8, 14:31 UTC: test_killing_in_the_hall test_first_evening_hall. test_town_dead, test_struck_people and test_every_script_loads on this commit are GT4's and GT3's (1230_142719_people).

test_first_evening_hall is green. test_killing_in_the_hall: one row red, KH1 "orin_forge planted is dead by his blade" ([true, 2]); it was green on ca5d25ea. Two runs more follow.
The two runs more are green: 2 of 3 on d972e8f9, the second blow was that once needed. Chance, not the tankard mend.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| RUN2_test_killing_in_the_hall | PASS | 0 | 588 | 0 | 0 |
| RUN3_test_killing_in_the_hall | PASS | 0 | 572 | 0 | 0 |
| test_first_evening_hall | PASS | 0 | 311 | 0 | 0 |
| test_killing_in_the_hall | **FAIL** | 1 | 487 | 0 | 0 |

**RUN2_test_killing_in_the_hall** (rc=0, 588 s)
```
```

**RUN3_test_killing_in_the_hall** (rc=0, 572 s)
```
```

**test_first_evening_hall** (rc=0, 311 s)
```
EVENING IN THE HALL: 11/11 passed
```

**test_killing_in_the_hall** (rc=1, 487 s)
```
FAIL KH1 orin_forge planted is dead by his blade  [[true, 2]]
(tail)
PASS KH8 a watchman who was struck is not named as the one who will come  [[4, []]]
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 25 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (620, 40): timber, street round timber_yard, 13 buildings, fenfolk, deepwood
region settlement hamlet_3 "Beliawyn" at (-500, -520): stone, street round shrine_close, 10 buildings, fenfolk, pine_upland
PASS KH7 a save loaded, nothing of the undone evening is still said  [[]]
KILLING IN THE HALL: 1 failed
```
