# Result 1224_224149_weapons_gt4 (part, 22:52 UTC, 3 to come)
- branch: claude/prod-weapons-throw; run on ae00c249; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 1

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_at_ease | --fixed-fps 60 | PASS | 212 | 2.5 | 0 | - | ae00c249 |
| test_throw_clear | --fixed-fps 60 | PASS | 87 | 2.4 | 0 | - | ae00c249 |
| test_throwing | --fixed-fps 60 | RED (exit 1) | 146 | 3.7 | 1 | 371 | ae00c249 |

test_throwing, the failing lines:
```
CHECK FAIL REST he can take it up life
SCRIPT ERROR: Invalid call. Nonexistent function 't' in base 'RefCounted (UiStrings)'.
CHECK FAIL FAR wpn.thrown.knife: and there it comes down (31.33679, 2.49435, 47.83881), the feather (31.35238, 2.25, 40.27805)
CHECK FAIL FAR wpn.thrown.javelin: and there it comes down (31.36006, 2.204081, 70.56931), the feather (31.40588, 2.5, 50.30219)
```

To come: test_yard_lessons_near, test_overhaul_p6b_live_combat, test_every_script_loads
