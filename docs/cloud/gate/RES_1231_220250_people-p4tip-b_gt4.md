# Result 1231_220250_people-p4tip-b_gt4 (final)
- branch: claude/prod-people-p4; run on 4904c836; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 2

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_talk_named | - | PASS | 592 | 5.2 | 0 | 2 | 4904c836 |
| test_look_choices (anew) | - | exit 0, but 2 SCRIPT ERROR | 236 | 4.5 | 2 | - | 4904c836 |

test_look_choices (anew), the failing lines:
```
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'centre' on a base object of type 'Dictionary'.
SUMMARY 0/0
```
