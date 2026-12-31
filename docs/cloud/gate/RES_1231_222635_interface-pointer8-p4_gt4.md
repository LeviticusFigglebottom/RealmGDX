# Result 1231_222635_interface-pointer8-p4_gt4 (part, 22:33 UTC, 2 to come)
- branch: claude/prod-pointer; run on 01b69795; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 3

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_card_to_read | - | RED (exit 1) | 3 | 0 | 3 | - | 01b69795 |

test_card_to_read, the failing lines:
```
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
```

To come: test_pointer_rule, test_your_place
