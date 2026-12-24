# Result 1224_214914_chart-survey_gt4 (final)
- branch: claude/prod-ui-chart-survey; run on 5469db97; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 3 pass, 2 not green; SCRIPT ERROR 0

Three names of the list have no file on 5469db97: test_fight_prompts, test_valley_rumours and test_map_knowledge; those rows cannot run here.

**test_z_long_play, 10 of 11: S16 is the known open band of lane Z, not this branch's** (static memory 1451.0 -> 1454.3 MB, 781 KB a day late in the run; 777 in another lane's run of the same day, open since 22 December: the night's autosave keeps some 3 MB). Every other row of thirty days is green.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_fight_prompts | 0 files of that name | RED (exit none: 0 files of that name) | 0 | 0 | 0 | - | 5469db97 |
| test_pages_ahead | - | PASS | 83 | 3.0 | 0 | 122 | 5469db97 |
| test_playable_wave5_integrated | - | PASS | 180 | 4.1 | 0 | 122 | 5469db97 |
| test_mouse_capture_modals | - | PASS | 87 | 3.2 | 0 | 122 | 5469db97 |
| test_z_long_play | - | RED (exit 1) | 1044 | 3.5 | 0 | 122 | 5469db97 |

test_fight_prompts, the failing lines:
```
0 files of that name
```

test_z_long_play, the failing lines:
```
FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]]
Z LONG PLAY: 10/11 passed
```
