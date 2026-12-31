# Result 1231_211206_interface-pointer3-p4_gt4 (FINAL)
- branch: claude/prod-pointer; run on bc8473f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 4 pass, 1 not green; SCRIPT ERROR 0

**test_controls_remap_page, one red of 91, the test's, not the page's:** R9 looks for the word "Dodge" in the prompt (tests/ui/test_controls_remap_page.gd:247); the action is called "Roll" now (data/input/actions.json:241, en_ui.json controls.action.dodge), and the prompt says so rightly: "Alt is already used by Roll ...". The row wants "Roll", or the name out of the string table.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_controls_remap_page | - | RED (exit 1) | 145 | 3.2 | 0 | - | bc8473f1 |
| test_pointer_rule | - | PASS | 264 | 4.5 | 0 | - | bc8473f1 |
| test_mouse_title_screens | - | PASS | 112 | 3.2 | 0 | 2 | bc8473f1 |
| test_pad_layout_routes | - | PASS | 79 | 3.1 | 0 | - | bc8473f1 |
| test_mouse_every_card | - | PASS | 694 | 4.9 | 0 | - | bc8473f1 |

test_controls_remap_page, the failing lines:
```
  FAIL: R9 a modifier waits for a chord, then alone binds itself: Alt clashes with Dodge ('Alt is already used by Roll. Swap gives Roll the binding Sit / Stand had; Replace leaves Roll without it.')
CONTROLS_REMAP_PAGE_SUMMARY: passed=90 failed=1
```
