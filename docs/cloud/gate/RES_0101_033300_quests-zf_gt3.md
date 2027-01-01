# Result 0101_033300_quests-zf_gt3 (part, 1 to come, 05:13 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 103e811d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On 103e811d6b, the newest commit of claude/prod-quests-p4, not on 5c5c8a3822:** nobody had begun these four, and five commits of the line have come since.

**test_first_evening_keys is red in FE7 by its own script error:** `test_first_evening_keys.gd:189` calls `read_card()` on fun_qa_lib.gd, which has none; the function stands in tests/qa/qa_play_common.gd:354. What follows it in the run ("in again: he does not sit at his place") comes after that error.
```
SCRIPT ERROR: Invalid call. Nonexistent function 'read_card' in base 'RefCounted (fun_qa_lib.gd)'.
          at: _enter (res://tests/playtest3/test_first_evening_keys.gd:189)
          [1] go (res://tests/gauges/fun_qa_lib.gd:680)
          [2] walk_keys (res://tests/gauges/fun_qa_lib.gd:668)
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```

2 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: test_talk_named

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_first_evening_keys | **red** | 265 | 6.5 | 1 |
| test_orientation_live | PASS | 279 | 5.1 | 1 |
| test_talk_named | PASS | 347 | 5.7 | 0 |

test_first_evening_keys:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'read_card' in base 'RefCounted (fun_qa_lib.gd)'.
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```
