# Result 1229_184128_ui-final_gt8 (9 answered, 1 to come, 29 December 19:14 UTC, by GT8)
- branch: claude/prod-ui-r29@63243a84; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, direct runs, up to 3 jobs on 4 cores

**Taken by GT8.** Running: test_closed_in_the_valley. Waiting: nothing.

Taken by GT8, 18:43 UTC: test_every_script_loads test_keys_owner test_keys_after_the_pack test_keys_photo test_keys_photo_valley test_settled_line_valley. Free for others until a line here says otherwise: test_voice_conductor test_toast_whole test_card_keeps_keys test_awareness_eye test_closed_in_the_valley.
test_keys_photo_valley: on the newer e3ce9742 instead (RES_1229_184444_ui-final2_gt8.md).
test_keys_photo too runs on e3ce9742, which changes only that test file.
The five left (test_voice_conductor test_toast_whole test_card_keeps_keys test_awareness_eye test_closed_in_the_valley) taken by GT8 too, 18:57 UTC, on e3ce9742.

| suite | verdict | rc | s | SCRIPT ERROR | leak/orphan lines |
|---|---|---|---|---|---|
| test_awareness_eye | PASS | 0 | 174 | 0 | 0 |
| test_card_keeps_keys | PASS | 0 | 57 | 0 | 0 |
| test_every_script_loads | PASS | 0 | 132 | 0 | 0 |
| test_keys_after_the_pack | PASS | 0 | 126 | 0 | 0 |
| test_keys_owner | PASS | 0 | 153 | 0 | 0 |
| test_keys_photo | PASS | 0 | 114 | 0 | 0 |
| test_settled_line_valley | PASS | 0 | 117 | 0 | 0 |
| test_toast_whole | PASS | 0 | 44 | 0 | 0 |
| test_voice_conductor | PASS | 0 | 43 | 0 | 1 |

**test_awareness_eye** (rc=0, 174 s)
```
AWARENESS EYE: 17 passed, 0 failed
```

**test_card_keeps_keys** (rc=0, 57 s)
```
```

**test_every_script_loads** (rc=0, 132 s)
```
```

**test_keys_after_the_pack** (rc=0, 126 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 15 passed, 0 failed ===
```

**test_keys_owner** (rc=0, 153 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 14 passed, 0 failed ===
```

**test_keys_photo** (rc=0, 114 s)
```
=== test_keys_come_back, flagon, alone 1 of 2: 13 passed, 0 failed ===
```

**test_settled_line_valley** (rc=0, 117 s)
```
=== test_keys_come_back, valley, alone 1 of 2: 11 passed, 0 failed ===
```

**test_toast_whole** (rc=0, 44 s)
```
SUMMARY: 8/8 PASS, 0 FAIL
```

**test_voice_conductor** (rc=0, 43 s)
```
  [PASS] VC5 :: zero orphan nodes after VoiceConductor suite teardown — orphans=0
SUMMARY: 14/14 PASS, 0 FAIL
```
