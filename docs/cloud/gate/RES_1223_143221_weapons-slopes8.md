# Result 1223_143221_weapons-slopes8 (part, 14:42 UTC)
- branch: claude/prod-slopes-keep @ bd0264cb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 1 red; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_another_ground | - | RED (exit 1) | 365 | 3.7 | 0 | 610 | bd0264cb |

test_another_ground, the failing lines:
```
FAIL and the same when it is opened inside another journey: 4 differ
SUMMARY 1 FAILED
```

To come: test_valley_ground, test_home_land, test_kept_ground
