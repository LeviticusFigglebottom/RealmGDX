# Result 1224_233500_switch-config_gt3 (part, 7 to come, 02:13 UTC, by GT3)
- branch: claude/pc-country-on @ 4d04747b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

Rows on 4d04747b0 begun after 00:43 UTC use T's mended test files of claude/cloud-t-switch 080afce9 (tests only, among them qa_play_lib.gd); the game itself is 4d04747b0.

The whole list is GT3's (22 suites), claimed 00:29 UTC; on 4d04747b0 (claude/pc-country-on).
- test_config_chronicle_reach and test_config_live_look_knobs not run (T: the switch does not reach them)

6 pass, 1 not; SCRIPT ERROR lines 13; leaks at exit: test_config_live_camera

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_config_live_camera | PASS | 159 | 3.9 | 1 |
| test_config_live_combat | PASS | 7 | 2.5 | 3 |
| test_config_live_magic | PASS | 98 | 2.8 | 2 |
| test_config_live_people | **red** | 42 | 2.6 | 2 |
| test_config_live_world | PASS | 74 | 2.7 | 3 |
| test_config_region_reach | PASS | 134 | 4.3 | 2 |
| test_preset_rules_reach | PASS | 87 | 2.5 | 3 |

test_config_live_people:
```
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
CHECK FAIL dialogue.quirk_tics: 0.0 against 1.0 changes the talk [[{ "who": 72057594037927937, "text": "Blast it, another wan vs [[{ "who": 72057594037927937, "text": "Blast it, another wan
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
SCRIPT ERROR: Invalid call. Nonexistent 'int' constructor.
TEST config_live_people FAIL (27 checks, 1 failed)
```
