# Result 1223_185811_key-looks (part, 27 to come, by GT6)
- branch: claude/prod-key-looks @ d35dcb30; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 27 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 1

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_key_by_the_look | d35dcb30 | **FAIL** rc=1 | 165 | 3.2 | 1 |

**test_key_by_the_look** @ d35dcb30 (rc=1, 165 s)
```
CHECK FAIL KL1 the key is for what he looks at (72 things, 1672 places) 35 wrong ["home_chest from 45, 1.1 m: door:flagon, 1.78 m, 84 degrees", "home_chest from 45, 1.4 m: door:flagon, 1.83 m, 75 degrees", "home_chest from 90, 0.8 m: door:flagon, 1.25 m, 151 degrees", "home_chest from 90, 1.1 m: door:flagon, 1.00 m, 143 degrees", "home_chest from 90, 1.4 m: door:flagon, 0.78 m, 130 degrees", "home_chest from 135, 1.4 m: door:flagon, 0.99 m, 112 degrees", "door:flagon from 90, 1.1 m: nothing, 0.00 m, 0 degrees", "door:flagon from 90, 1.4 m: talk:marta_quillfeather, 2.25 m, 66 degrees", "door:fl
SCRIPT ERROR: Invalid access to property or key 'id' on a base object of type 'Dictionary'.
CHECK FAIL KL3 looked at, they have it [{ "id": "talk:garren_pike", "kind": "talk", "key": "garren_pike", "name": "Garren Pike", "pos": (0.0, 2.881944, 30.0), "reach": 2.8, "fixed": false, "distance_m": 1.20000076293945, "angle_deg": 90.0, "score": 89.2000045776367 }, {  }]
TEST key_by_the_look FAIL (6 checks, 2 failed)
```
