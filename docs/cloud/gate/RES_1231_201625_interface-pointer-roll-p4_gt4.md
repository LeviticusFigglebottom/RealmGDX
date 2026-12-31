# Result 1231_201625_interface-pointer-roll-p4_gt4 (part, 21:12 UTC, 4 to come)
- branch: claude/prod-pointer; run on 7e57acbe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 0 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_mouse_capture_modals | - | PASS | 236 | 4.4 | 0 | - | 7e57acbe |
| test_keys_owner | - | PASS | 252 | 5.4 | 0 | - | 7e57acbe |

To come: test_keys_owner_valley, test_controls_remap_page, test_sk_magic_foes_keys, test_input_and_prefs_wiring
