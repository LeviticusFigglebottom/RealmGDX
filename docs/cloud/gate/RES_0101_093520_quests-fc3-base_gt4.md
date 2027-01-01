# Result 0101_093520_quests-fc3-base_gt4 (FINAL)
- branch: claude/prod-quests-p4; run on e871b9b6; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fix_companions | - | RED (exit 1) | 275 | 5.0 | 0 | - | e871b9b6 |

test_fix_companions, the failing lines:
```
FAIL FC3 before any deed, Talk on a companion's card is shut with a reason and nothing is said  [hint: ]
FIX COMPANIONS: 10/11 passed
```
