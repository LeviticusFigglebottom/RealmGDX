# Result 0101_111444_interface-pg1-p4_gt8 (FINAL, 11:54 UTC, by GT8)
- branch: claude/prod-interface-p4@66f4a3ca; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | **FAIL** | 2 | 146 | 0 | 0 |
| test_awareness_eye_probe | **FAIL** | 2 | 146 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 142 | 0 | 0 |
| test_life_stealth | PASS | 0 | 296 | 0 | 2 |
| test_stall_window | PASS | 0 | 140 | 0 | 0 |
| test_ui_strings | PASS | 0 | 76 | 0 | 0 |

**test_awareness_eye** (rc=2, 146 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (560.5, 656.0), S: (479.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)]"]]
  [FAIL] [AE6] at a kept stall's card it stands, the keeper left out  ['' at someone's]
AWARENESS EYE: 15 passed, 2 failed
```

**test_awareness_eye_probe** (rc=2, 146 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (678.5, 656.0), S: (243.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)]"]]
  [FAIL] [AE6] at a kept stall's card it stands, the keeper left out  ['' at someone's]
AWARENESS EYE: 15 passed, 2 failed
```

**test_every_script_loads** (rc=0, 142 s)
```
```

**test_life_stealth** (rc=0, 296 s)
```
FIX CRIME: 12/12 passed
```

**test_stall_window** (rc=0, 140 s)
```
test_stall_window: passed=67 failed=0 cut=0
```

**test_ui_strings** (rc=0, 76 s)
```
UI_STRINGS_TESTS: passed=172 failed=0 master_digest=5c367cc6fc02b7f8beb7f19d07a790abb9797896050cf7bb8add7e1fbe78fda8
```

**Taken by GT8, 11:16 UTC: test_every_script_loads, test_stall_window, test_awareness_eye, test_ui_strings, test_life_stealth.** What is not named here is free.

**test_awareness_eye: 15 of 17, two red, neither from the newest words ("Torwald and one other").**

- **AE6 "at a kept stall's card it stands": the row is out of date.** Since 881747ffb4 ("the eye is silent under the steal card") `valley_awareness.gd` returns nothing while the open card itself says who sees him (`_told_by_the_card`, `tells_who_sees`). The row still wants the eye up beside that card. It should now ask that the card says it and the eye keeps still. The other two AE6 rows are green.
- **AE8 at text 1.75:** the eye's box begins at y 656.0, its place at 658.0, and the row allows 1.5 px: half a pixel too high. The box (34 high) is not centred in its place, as if it had been set for a taller line; the row looks one frame after the words are set. A copy that looks for six frames follows.

**AE8, looked at for six frames: it is not a passing frame.** At text 1.75 the eye's box stands at y 656.0, 34 high, in every frame (one to five with the test's long words); at 0.85 it is at 663.5, 25 high, which is centred on its place (676). At 1.75 its middle is at 673: 3 px above the middle of its place. So it stays where it was set for a line about 6 px taller, before `_fit` made the words smaller. 7e28e209 (0101_112220) is the newer sha; GT8 runs the eye's suite there too.

**AE8's cause, measured:** at text 1.75 the feedback line's place begins 6 px higher (658 instead of 664), so `_eye_over_feedback` found no free room (-3) and lifted the eye by 3 px though no line was there. dbca9ed3 (0101_114535) changes just that, and the eye's suite is green there.

