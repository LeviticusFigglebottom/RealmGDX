# Result 0101_115430_PEOPLE-cast2_gt5 (partial, 11:59 UTC, by GT5; 1 of 4)
- taken by GT5, 2027-01-01 11:57 UTC
- branch: claude/prod-people-cast @ bbb87d71; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_home_cast | **red** (exit 1) | 1 | 0.0 | 1 | 0 |

Still to come: test_talk_menu, test_followups, test_every_script_loads

### test_home_cast: failing lines
```
SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.
```

## Notes
- test_home_cast does not load, so it says nothing of the game: test_home_cast.gd:90, a one-line `func ... return ...` goes on with `and` on the next line, and the parser ends it at the line break. Put lines 90 and 91 on one line (or a backslash at the end of 90).
