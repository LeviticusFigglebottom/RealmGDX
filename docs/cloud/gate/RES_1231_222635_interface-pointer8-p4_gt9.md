# Result 1231_222635_interface-pointer8-p4_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-pointer @ 01b69795; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 3; leak or orphan lines: 0

**Taken by GT9, 22:39 UTC: test_every_script_loads.** What is not named here is free.

test_every_script_loads: one file only, test_card_to_read (`click()` is given a third argument that this branch's helper does not have), as GT4 has it already.
test_orientation_live and test_items_valley_live: superseded by 1231_224947_interface-pointer9-p4 (7a2c232a), where GT9 runs them.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | 01b69795 | **FAIL** rc=1 | 112 | 3.3 | 3 |

**test_every_script_loads** @ 01b69795 (rc=1, 112 s)
```
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
SCRIPT ERROR: Parse Error: Too many arguments for "click()" call. Expected at most 2 but received 3.
FAIL ES0 3875 scripts load  [res://tests/ui/test_card_to_read.gd]
```
