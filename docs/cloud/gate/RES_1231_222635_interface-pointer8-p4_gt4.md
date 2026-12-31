# Result 1231_222635_interface-pointer8-p4_gt4 (FINAL)
- branch: claude/prod-pointer; run on 01b69795; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 3

**test_card_to_read does not load on 01b69795:** it calls `Mouse.click(sv, button, false)` with three arguments (lines 52, 55, 67), but `click` in tests/ui/mouse_reach_audit.gd:284 takes two here. So no row of it has run, and test_every_script_loads will be red on this commit for the same reason.
The third argument exists on claude/prod-interface-p4 (and the quests trials joined with it), not on claude/prod-pointer: that one helper file wants to come over with the test.

test_your_place: superseded by 1231_224947_interface-pointer9-p4, run there on 7a2c232a.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_card_to_read | - | RED (exit 1) | 3 | 0 | 3 | - | 01b69795 |
| test_pointer_rule | - | PASS | 212 | 4.5 | 0 | - | 01b69795 |

test_card_to_read, the failing lines:
```
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
```
