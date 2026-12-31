# Result 1231_201625_interface-pointer-roll-p4_gt4 (FINAL)
- branch: claude/prod-pointer; run on 7e57acbe; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 5 pass, 0 not green; SCRIPT ERROR 0

test_controls_remap_page: superseded by 1231_211206_interface-pointer3-p4, runs there on bc8473f1.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_mouse_capture_modals | - | PASS | 236 | 4.4 | 0 | - | 7e57acbe |
| test_keys_owner | - | PASS | 252 | 5.4 | 0 | - | 7e57acbe |
| test_keys_owner_valley | - | PASS | 209 | 4.5 | 0 | - | 7e57acbe |
| test_sk_magic_foes_keys | - | PASS | 85 | 3.8 | 0 | - | 7e57acbe |
| test_input_and_prefs_wiring | --fixed-fps 60 | PASS | 64 | 3.2 | 0 | - | 7e57acbe |
