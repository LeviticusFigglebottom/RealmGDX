# Result 1224_193057_country_gt4 (final)
- branch: claude/pc-country-ground; run on 8945d9a0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_border_walk_1 | - | PASS | 352 | 3.7 | 0 | 300 | 8945d9a0 |
| data_tools | - | RED (exit 1) | 1041 | 2.1 | 0 | - | 8945d9a0 |

data_tools, the failing lines:
```
== summary (93/104 passed, 1039 s, reports in xdg/1224_193057_country_gt4__data_tools/out)
FAILED: fork_drift doc check (--no-git)
FAILED: save_audit tests
FAILED: save_audit mapping (--check docs/SAVES.md)
FAILED: audio_audit tests
FAILED: land_lint tests
FAILED: land_lint check (one voice for the land)
FAILED: audio_synth kit tests
FAILED: level_audit (made sounds held to data/audio/mix.json)
FAILED: music_synth tests (instruments, composition, files)
FAILED: mod_lint tests
FAILED: mod_lint parity fixture --check
```
