# Result 1229_175913_ui-plant_gt8 (1 answered, 3 to come, 29 December 18:15 UTC, by GT8)
- branch: claude/prod-ui-r29-plant@d6c87d3c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_keys_photo. Waiting: test_keys_photo_valley, test_vault_hero.

Taken by GT8, 18:02 UTC: test_keys_photo test_keys_photo_valley test_vault_hero test_keys_after_the_pack. Free for others until a line here says otherwise: test_playtest3_wave2 test_voice_conductor test_grammar_fixes.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_keys_after_the_pack | **FAIL** | 1 | 148 | 0 | 0 |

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
