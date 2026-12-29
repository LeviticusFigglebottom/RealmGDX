# Result 1229_172413_ui-before_gt4 (part, 17:33 UTC, 4 to come)
- branch: claude/prod-ui-r29-before; run on 6f16614b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 29 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_commands | - | RED (exit 2) | 3 | 0 | 0 | - | 6f16614b |

test_commands, the failing lines:
```
FAIL and he still walks
FAIL one counter for one slot
SUMMARY 22/24
```

To come: test_keys_after_the_pack, test_settled_line, test_audit11_fixes, test_closed_in_the_valley
