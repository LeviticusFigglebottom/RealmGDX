# Result 1231_211206_interface-pointer3-p4_gt4 (part, 21:19 UTC, 4 to come)
- branch: claude/prod-pointer; run on bc8473f1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_controls_remap_page | - | RED (exit 1) | 145 | 3.2 | 0 | - | bc8473f1 |

test_controls_remap_page, the failing lines:
```
  FAIL: R9 a modifier waits for a chord, then alone binds itself: Alt clashes with Dodge ('Alt is already used by Roll. Swap gives Roll the binding Sit / Stand had; Replace leaves Roll without it.')
CONTROLS_REMAP_PAGE_SUMMARY: passed=90 failed=1
```

To come: test_pointer_rule, test_mouse_title_screens, test_pad_layout_routes, test_mouse_every_card
