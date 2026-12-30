# Result 1230_122604_slopes-another-planted_gt4 (final)
- branch: claude/prod-slopes-falls; run on d6b4a7c3; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_another_ground | - | RED (exit 1) | 344 | 4.7 | 0 | - | d6b4a7c3 |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 20 differ
SUMMARY 1 FAILED
```
