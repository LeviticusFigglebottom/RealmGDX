# Result 1229_175913_ui-plant_gt8 (3 answered, 1 to come, 29 December 18:43 UTC, by GT8)
- branch: claude/prod-ui-r29-plant@d6c87d3c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_vault_hero. Waiting: nothing.

The branch has the lane's cures taken out: red is the right answer, a suite that is all green would be a finding. test_keys_after_the_pack bites: KB0 (the door asked under a card) and KP4 for keys 5, 6 and 7. Taken by GT8: the four suites named here; the other three are GT4's.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_keys_after_the_pack | **FAIL** | 1 | 148 | 0 | 0 |
| test_keys_photo | **FAIL** | 1 | 138 | 0 | 0 |
| test_keys_photo_valley | **FAIL** | 1 | 171 | 0 | 0 |

**test_keys_after_the_pack** (rc=1, 148 s)
```
  [FAIL] KB0 :: the door asked while a card is up is not shut for good -- [{ "ok": true, "deferred": true, "minute_of_day": 900 }, { "ok": false, "reason": "already_entering" }]
  [FAIL] KP4 :: key 5 readies the spell that stands there -- 1
  [FAIL] KP4 :: key 6 readies the spell that stands there -- 2
  [FAIL] KP4 :: key 7 readies the spell that stands there -- 0
=== test_keys_come_back, flagon, alone 1 of 2: 11 passed, 4 failed ===
(tail)
  [FAIL] KP4 :: key 5 readies the spell that stands there -- 1
  [FAIL] KP4 :: key 6 readies the spell that stands there -- 2
  [FAIL] KP4 :: key 7 readies the spell that stands there -- 0
  [PASS] KP3 :: and somebody of the house answers him
  [PASS] KB9 :: the part ran to its end -- 2 rows
=== test_keys_come_back, flagon, alone 1 of 2: 11 passed, 4 failed ===
```

**test_keys_photo** (rc=1, 138 s)
```
  [FAIL] KB0 :: the door asked while a card is up is not shut for good -- [{ "ok": true, "deferred": true, "minute_of_day": 900 }, { "ok": false, "reason": "already_entering" }]
  [FAIL] PH2 :: station: it frees the mouse, and then gives it back -- [], then []
  [FAIL] PH2 :: tales_gear: it frees the mouse, and then gives it back -- [], then []
=== test_keys_come_back, flagon, alone 1 of 2: 10 passed, 3 failed ===
(tail)
  [FAIL] PH2 :: station: it frees the mouse, and then gives it back -- [], then []
  [PASS] PH2 :: and he walks
  [FAIL] PH2 :: tales_gear: it frees the mouse, and then gives it back -- [], then []
  [PASS] PH2 :: and he walks
  [PASS] KB9 :: the part ran to its end -- 1 rows
=== test_keys_come_back, flagon, alone 1 of 2: 10 passed, 3 failed ===
```

**test_keys_photo_valley** (rc=1, 171 s)
```
  [FAIL] PH4 :: a talk is open and has its picture
=== test_keys_come_back, valley, alone 1 of 2: 10 passed, 1 failed ===
(tail)
  [PASS] PH1 :: and he walks
  [PASS] PH3 :: the pause menu goes without a word: he hears the keys again -- deaf before: true
  [PASS] PH4 :: there is somebody to talk to
  [FAIL] PH4 :: a talk is open and has its picture
  [PASS] KB9 :: the part ran to its end -- 1 rows
=== test_keys_come_back, valley, alone 1 of 2: 10 passed, 1 failed ===
```
