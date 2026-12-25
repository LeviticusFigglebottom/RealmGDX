# Result 1225_060304_people-walk_gt6 (part, 2 to come, by GT6)
- branch: claude/prod-people-walk @ 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_elbows, test_worn_tools, test_headgear, test_body_rules, test_prop_solids, and test_place_bodies_stand parts 1 (lighthouse to wayshrine) and 2 (shepherd_hut to peat_cuttings), 06:05 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_elbows | 9e03991f | **FAIL** rc=2 | 50 | 3.2 | 0 |
| test_worn_tools | 9e03991f | pass | 38 | 3.1 | 0 |
| test_headgear | 9e03991f | pass | 94 | 3.1 | 0 |
| test_body_rules | 9e03991f | pass | 46 | 3.1 | 0 |
| test_prop_solids | 9e03991f | pass | 32 | 3.1 | 0 |
| test_elbows (traced) | 9e03991f | **FAIL** rc=2 | 48 | 3.2 | 0 |

**test_elbows** @ 9e03991f (rc=2, 50 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

**test_elbows (traced)** @ 9e03991f (rc=2, 48 s)
```
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```

test_elbows (traced) @ 9e03991f, lines asked for:
```
  GT6 hearthfolk f child, standing, r bone 3: as tested 0.106 | any share 0.106 | half share 0.106 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 121, "1": 197, "3": 31, "4": 252 }
  GT6 hearthfolk f child, standing, r bone 4: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 121, "1": 197, "3": 31, "4": 252 }
  GT6 hearthfolk f child, standing, l bone 6: as tested 0.106 | any share 0.106 | half share 0.106 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 133, "1": 197, "6": 31, "7": 252 }
  GT6 hearthfolk f child, standing, l bone 7: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 133, "1": 197, "6": 31, "7": 252 }
  GT6 hearthfolk f child, walking, r bone 3: as tested 0.110 | any share 0.110 | half share 0.110 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 55, "1": 106, "3": 25, "4": 252 }
  GT6 hearthfolk f child, walking, r bone 4: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 55, "1": 106, "3": 25, "4": 252 }
  GT6 hearthfolk f child, walking, l bone 6: as tested 0.105 | any share 0.105 | half share 0.105 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 91, "1": 137, "6": 31, "7": 252 }
  GT6 hearthfolk f child, walking, l bone 7: as tested 0.013 | any share 0.013 | half share 0.013 | any bone's corner 0.013 | any bone's face 0.004 | corners within 12 cm by first bone { "0": 91, "1": 137, "6": 31, "7": 252 }
FAIL EL2 native bones: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
FAIL EL2 script: no air at the elbow  [0.110 m to the skin: hearthfolk f child, walking, r upper]
```
