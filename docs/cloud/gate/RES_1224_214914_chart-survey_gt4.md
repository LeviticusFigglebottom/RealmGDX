# Result 1224_214914_chart-survey_gt4 (part, 22:54 UTC, 1 to come)
- branch: claude/prod-ui-chart-survey; run on 5469db97; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 1 not green; SCRIPT ERROR 0

Three names of the list have no file on 5469db97: test_fight_prompts, test_valley_rumours and test_map_knowledge; those rows cannot run here.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fight_prompts | 0 files of that name | RED (exit none: 0 files of that name) | 0 | 0 | 0 | - | 5469db97 |
| test_pages_ahead | - | PASS | 83 | 3.0 | 0 | 122 | 5469db97 |
| test_playable_wave5_integrated | - | PASS | 180 | 4.1 | 0 | 122 | 5469db97 |
| test_mouse_capture_modals | - | PASS | 87 | 3.2 | 0 | 122 | 5469db97 |

test_fight_prompts, the failing lines:
```
0 files of that name
```

To come: test_z_long_play
