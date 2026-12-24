# Result 1224_213831_country-pt3_gt9 (part, 1 to come, by GT9)
- branch: claude/pc-country-pt3 @ bff5aa4f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 4 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 7

**Taken by GT9, 21:40 UTC: test_shot_as_drawn, test_compass_goal, test_enlist_journey, test_war_is_named.** (test_projectile_aim, test_cloak_falls, test_throwing, test_hand_grip are GT10's.) What is not named here is free.

**test_shot_as_drawn, AS1 "standing, as low as the lens goes", goes red by chance: 2 of 3 runs, and not only with the country.** Red here at 6.4 degrees at the most during the draw, red on 8e62a8a1, the playtest tree merged in, at 6.5 (row "base"), and green on a second run here (row "again"). It was 0.0 at the loose in both red runs. So it is no verdict against the merge; the weapons lane should see what moves in the draw at that angle.

**test_compass_goal, one row red, CG11, and it is the country's:** the test wipes his map, then uncovers 20 m about Belorgard's smithy, and wants the forge's sign on the compass; the list stays empty. Green on 8e62a8a1, the playtest (row "base"); red with the same row on f78f5492, the country (row "base2"). On prod-ui-country-map 1a506f24 GT8 has CG11 red as well, there with a "wild" place in the list.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_shot_as_drawn | bff5aa4f | **FAIL** rc=1 | 382 | 4.1 | 0 |
| test_compass_goal | bff5aa4f | **FAIL** rc=1 | 179 | 4.1 | 0 |
| test_war_is_named | bff5aa4f | pass | 259 | 3.9 | 0 |
| test_shot_as_drawn (base) | 8e62a8a1 | **FAIL** rc=1 | 309 | 3.6 | 0 |
| test_shot_as_drawn (again) | bff5aa4f | pass | 307 | 4.2 | 0 |
| test_compass_goal (base) | 8e62a8a1 | pass | 86 | 3.4 | 0 |
| test_compass_goal (base2) | f78f5492 | **FAIL** rc=1 | 157 | 4.0 | 0 |

**test_shot_as_drawn** @ bff5aa4f (rc=1, 382 s)
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.4 degrees off its way in 61 ticks of the draw (10 after a leap of the mark let off), 0.0 at the loose
```

**test_compass_goal** @ bff5aa4f (rc=1, 179 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has []
TEST compass_goal FAIL (36 checks, 1 failed)
```

**test_shot_as_drawn (base)** @ 8e62a8a1 (rc=1, 309 s)
```
  [FAIL] AS1 standing, as low as the lens goes: the arrow is at most 6.5 degrees off its way in 61 ticks of the draw (9 after a leap of the mark let off), 0.0 at the loose
```

**test_compass_goal (base2)** @ f78f5492 (rc=1, 157 s)
```
CHECK FAIL CG11: no sign of a place he has not found; the forge once he has []
TEST compass_goal FAIL (36 checks, 1 failed)
```
