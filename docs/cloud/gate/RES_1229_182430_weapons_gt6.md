# Result 1229_182430_weapons_gt6 (complete, by GT6)
- branch: claude/prod-weapons-r29 @ f1a8040f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 30; leak or orphan lines: 0

taken by GT6: suites test_bow_in_play, 18:24 UTC. **What is not named here is free.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_bow_in_play [--fixed-fps 60] | f1a8040f | **FAIL** rc=1 | 191 | 4.6 | 30 |

**test_bow_in_play [--fixed-fps 60]** @ f1a8040f (rc=1, 191 s)
```
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  FAIL BP1: tapping is worth 0, drawing 0
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  FAIL BP3: 30 m, full draws, the crosshair on his chest: 0 of 10 on him
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'state' on a base object of type 'Dictionary'.
  FAIL BP6: tapping for ten seconds he throws the 1 he has, inf s between two at the least, breath down to 0
  FAIL BP2: below, tapping is worth 8968, drawing 119
BOW IN PLAY: 13 checks, 4 failed
```
