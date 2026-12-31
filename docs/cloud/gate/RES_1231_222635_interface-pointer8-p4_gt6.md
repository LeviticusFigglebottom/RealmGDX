# Result 1231_222635_interface-pointer8-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-pointer @ 01b69795; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

taken by GT6: suites test_mouse_business, 22:28 UTC. **What is not named here is free.**
test_card_to_read is GT4s (named four seconds earlier); it had already begun here and is let run to its end, so there will be two verdicts.

**test_card_to_read does not compile on 01b69795:** lines 52, 55 and 67 call `click()` with three arguments, the helper of this branch takes two at most (mouse_reach_audit.gd:284). The one with a third, `shift := false`, stands on `claude/prod-interface-p4`; since the test passes `false`, leaving the argument out would do the same here.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_card_to_read | 01b69795 | **FAIL** rc=1 | 2 | 0.0 | 3 |
| test_mouse_business | 01b69795 | pass | 181 | 4.8 | 0 |

**test_card_to_read** @ 01b69795 (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
```
