# Result 0101_045657_interface-ontip2-p4_gt4 (part, 05:01 UTC, 1 to come)
- branch: claude/prod-interface-on-tip; run on 0f889f95; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 1

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_goal_plate | - | RED (exit 1) | 3 | 0 | 1 | - | 0f889f95 |

test_goal_plate, the failing lines:
```
SCRIPT ERROR: Parse Error: Cannot get return value of call to "ok()" because it returns "void".
```

To come: test_every_script_loads
