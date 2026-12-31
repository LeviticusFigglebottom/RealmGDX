# Result 1231_200857_people-p4tip_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-people-p4 @ 4904c836; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 2; leak or orphan lines: 1

**Taken by GT9, 21:00 UTC: test_talk_named, test_look_choices, test_first_evening_keys.** What is not named here is free.

**test_look_choices: 8 of 8 checks green; red only for two SCRIPT ERRORs, seen already on 5ac03a81 (GT6).** The test's fault: `_piece` makes a house by hand (line 157: door, out, side, w, d) and asks `spot()`, whose `in_house` (valley_house_room.gd:76) wants `centre`, `half` and `looks` as well. `spot()` breaks off there, so LC4's green rests on a call that never ended. Cure: give the hand-made house those three.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_named | 4904c836 | pass | 325 | 5.7 | 0 |
| test_look_choices | 4904c836 | **FAIL** rc=99 | 139 | 4.7 | 2 |
| test_first_evening_keys | 4904c836 | pass | 251 | 6.4 | 0 |

**test_look_choices** @ 4904c836 (rc=99, 139 s)
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMMARY 0/0
```
