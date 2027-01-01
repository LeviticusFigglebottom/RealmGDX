# Result 0101_111444_interface-pg1-p4_gt8 (part, 4 to come, 11:26 UTC, by GT8)
- branch: claude/prod-interface-p4@66f4a3ca; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | **FAIL** | 2 | 146 | 0 | 0 |
| test_awareness_eye_probe | **FAIL** | 2 | 150 | 0 | 0 |

**test_awareness_eye** (rc=2, 146 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (560.5, 656.0), S: (479.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)]"]]
  [FAIL] [AE6] at a kept stall's card it stands, the keeper left out  ['' at someone's]
AWARENESS EYE: 15 passed, 2 failed
```

**test_awareness_eye_probe** (rc=2, 150 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (678.5, 656.0), S: (243.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)]"]]
  [FAIL] [AE6] at a kept stall's card it stands, the keeper left out  ['' at someone's]
AWARENESS EYE: 15 passed, 2 failed
```

**Taken by GT8, 11:16 UTC: test_every_script_loads, test_stall_window, test_awareness_eye, test_ui_strings, test_life_stealth.** What is not named here is free.

**test_awareness_eye: 15 of 17, two red, neither from the newest words ("Torwald and one other").**

- **AE6 "at a kept stall's card it stands": the row is out of date.** Since 881747ffb4 ("the eye is silent under the steal card") `valley_awareness.gd` returns nothing while the open card itself says who sees him (`_told_by_the_card`, `tells_who_sees`). The row still wants the eye up beside that card. It should now ask that the card says it and the eye keeps still. The other two AE6 rows are green.
- **AE8 at text 1.75:** the eye's box begins at y 656.0, its place at 658.0, and the row allows 1.5 px: half a pixel too high. The box (34 high) is not centred in its place, as if it had been set for a taller line; the row looks one frame after the words are set. A copy that looks for six frames follows.

