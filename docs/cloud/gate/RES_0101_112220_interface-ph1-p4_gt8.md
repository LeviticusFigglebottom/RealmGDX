# Result 0101_112220_interface-ph1-p4_gt8 (FINAL, 11:37 UTC, by GT8)
- branch: claude/prod-interface-p4@7e28e209; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_awareness_eye | **FAIL** | 1 | 199 | 0 | 0 |

**test_awareness_eye** (rc=1, 199 s)
```
  [FAIL] [AE8] in its own place at the smallest and largest text  [["1.75: [P: (560.5, 656.0), S: (479.0, 34.0)] in [P: (504.0, 658.0), S: (592.0, 36.0)], a notice stands: false \'The eye shows whether you are seen. Shut: by nobody.\'"]]
AWARENESS EYE: 16 passed, 1 failed
(tail)
    TOAST [d1 15:11] Odile and 1 other saw you, and the watch is coming. In your book: Realm, Crime.
  [PASS] [AE6] after it, the deed's own witnesses, by name in the one notice  [eye '' level 4, notice 'Odile and 1 other saw you, and the watch is coming. In your book: Realm, Crime.', ["Odile", "Aldric", "Dain"]]
  [PASS] [AE6] and then it goes
    HITCH 6221 ms at d1 15:16 ()
  [PASS] [AE7] near the outlaws, unseen: it says so  [Gorm Ironhand has not noticed you]
  [PASS] [AE7] the moment they notice him it says so, not before  [Ketil has noticed you]
  [PASS] [ERR] no script error  [[]]
AWARENESS EYE: 16 passed, 1 failed
```

**Taken by GT8, 11:28 UTC: test_awareness_eye.** What is not named here is free.

**test_awareness_eye on 7e28e209: 16 of 17. AE6 is green with the new row; AE8 is red with the same numbers as on 66f4a3ca** (text 1.75: the box at y 656.0, 34 high, its place from 658.0, 1.5 px allowed), and the row's new print says no notice stands. So a notice is not the cause. I looked at the older sha for six frames: the box stays there, its middle 3 px above the middle of its place, while at 0.85 it is centred.

