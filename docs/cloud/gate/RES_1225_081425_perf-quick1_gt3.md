# Result 1225_081425_perf-quick1_gt3 (part, 6 to come, 09:14 UTC, by GT3)
- branch: claude/prod-perf-quicksave @ e233425bc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_failed_quick_load_keeps_band, test_leaving_asks, test_playable_world_wiring, test_quick_save_behind_play, test_valley_save_behind_play, test_ws5b_people_save.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_quick_save_behind_play, first run: no verdict.** The guard of this box stopped it for memory after 533 s, with Q3 already PASS and no FAIL row before it. This suite, test_save_behind_play and test_valley_save_behind_play each start a second game from inside, so one needs about 8 GB, not 4; GT3 had put it beside two others. It runs again with room of its own.

**test_owned_places: red by ONE row of 24 or so, the new one, and only on land 55120011** (land 7 has it green): "his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had". Everything about where his things stand is ok, on both lands and all three ways. The row holds seven conditions in one and does not say which failed; it is not a file read too early, action_quick_save writes before it returns. The lane's ac9583f1d makes the row say it: answered in RES_1225_090533_perf-quick2_gt3: one memory more after the journey ran, nothing lost; the row is too strict.

3 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_owned_places

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 187 | 2.9 | 2 |
| test_owned_places | **red** | 465 | 4.8 | 1 |
| test_save_behind_play | PASS | 1330 | 5.9 | 2 |
| test_save_released_formats | PASS | 71 | 3.0 | 2 |

test_owned_places:
```
FAIL land 55120011, an old save: his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had
SUMMARY 1 FAILED
```
