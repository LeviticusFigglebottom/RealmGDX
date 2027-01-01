# Result 0101_033300_quests-zf_gt3 (part, 3 to come, 05:02 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 103e811d6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_every_script_loads, test_orientation_live, test_talk_named.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**On 103e811d6b, the newest commit of claude/prod-quests-p4, not on 5c5c8a3822:** nobody had begun these four, and five commits of the line have come since.

0 pass, 1 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_first_evening_keys | **red** | 265 | 6.5 | 1 |

test_first_evening_keys:
```
SCRIPT ERROR: Invalid call. Nonexistent function 'read_card' in base 'RefCounted (fun_qa_lib.gd)'.
FAIL FE7 in again: he does not sit at his place -- [false, false, false]
```
