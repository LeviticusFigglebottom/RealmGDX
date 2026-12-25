# Result 1225_060304_people-walk_gt9 (complete, by GT9)
- branch: claude/prod-people-walk @ 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **7 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 06:05 UTC: test_elbows, test_worn_tools, test_headgear, test_cover, test_body_rules, test_prop_solids, test_w_bodies, test_sk_bodies.** What is not named here is free.

**test_elbows, 4 of 6, EL2 by both ways of drawing:** 0.110 m of air at the elbow of the hearthfolk girl (child), walking, right upper arm. The very row 89209f1f has (1225_055343, GT6 and GT10); this commit has not mended it. The joint itself is right (EL1, 0.011 m at most) and the plant is caught.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 9e03991f | **FAIL** rc=2 | 70 | 3.2 | 0 |
| test_worn_tools | 9e03991f | pass | 48 | 3.1 | 0 |
| test_headgear | 9e03991f | pass | 135 | 3.1 | 0 |
| test_cover | 9e03991f | pass | 131 | 3.1 | 0 |
| test_body_rules | 9e03991f | pass | 56 | 3.1 | 0 |
| test_prop_solids | 9e03991f | pass | 46 | 3.1 | 0 |
| test_w_bodies | 9e03991f | pass | 72 | 3.1 | 0 |
| test_sk_bodies | 9e03991f | pass | 131 | 3.1 | 0 |

**test_elbows** @ 9e03991f (rc=2, 70 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```
