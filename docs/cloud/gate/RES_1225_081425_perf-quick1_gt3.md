# Result 1225_081425_perf-quick1_gt3 (part, 5 to come, 09:41 UTC, by GT3)
- branch: claude/prod-perf-quicksave @ e233425bc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_failed_quick_load_keeps_band, test_leaving_asks, test_playable_world_wiring, test_valley_save_behind_play, test_ws5b_people_save.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_quick_save_behind_play: no verdict, it HANGS after Q3 on a machine with four cores.** Q1, Q2, Q3 PASS, then 25 minutes without a line and without work, all threads waiting; GT3 stopped it (that is the "red" below; the earlier "killed for memory" had stood at the same place). Cause as read from the code: `_open_soon()` (Q4 and Q7) opens the gate from `WorkerThreadPool.add_task(...)`, a LOW task, and the writer it is to let go is a low task too (autosave_manager.gd:750). With 4 worker threads Godot gives low tasks ONE thread (30 of 100, at least one), the held writer has it, the opener never begins and the main thread waits for ever. The test's fault, not the save's. Mend: a high task, `add_task(func..., true)`. GT3 runs a copy with that one word now, to prove it: row `gate_opened_by_a_high_task`.

**test_owned_places: red by ONE row of 24 or so, the new one, and only on land 55120011** (land 7 has it green): "his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had". Everything about where his things stand is ok, on both lands and all three ways. The row holds seven conditions in one and does not say which failed; it is not a file read too early, action_quick_save writes before it returns. The lane's ac9583f1d makes the row say it: answered in RES_1225_090533_perf-quick2_gt3: one memory more after the journey ran, nothing lost; the row is too strict.

3 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_owned_places, test_quick_save_behind_play.gate_opened_by_a_high_task

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 187 | 2.9 | 2 |
| test_owned_places | **red** | 465 | 4.8 | 1 |
| test_quick_save_behind_play | **red** | 1691 | 3.9 | 1 |
| test_quick_save_behind_play.gate_opened_by_a_high_task | **red** | 532 | 7.8 | 0 |
| test_save_behind_play | PASS | 1330 | 5.9 | 2 |
| test_save_released_formats | PASS | 71 | 3.0 | 2 |

test_owned_places:
```
FAIL land 55120011, an old save: his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had
SUMMARY 1 FAILED
```

test_quick_save_behind_play:
```
         [0] _respawn (res://actors/player/fall_net.gd:132)
         [1] check (res://actors/player/fall_net.gd:106)
         [2] _physics_process (res://scenes/valley/valley_world.gd:1887)
ValleyWorld: FALL-THROUGH caught #1: actor 1001 at (148.03, 2.71, 44.03) 4.96 m under ground; respawned at (0.03, 3.27, 0.03)
WARNING: ValleySession.load_valley: no ValleyDeeds
     at: push_warning (core/variant/variant_utility.cpp:1034)
     GDScript backtrace (most recent call first):
         [0] load_valley (res://scenes/valley/valley_session.gd:3586)
         [1] _state_in (res://scenes/valley/tests/test_quick_save_behind_play.gd:311)
         [2] _run (res://scenes/valley/tests/test_quick_save_behind_play.gd:206)
         [3] _written (res://scenes/valley/tests/test_quick_save_behind_play.gd:87)
PASS Q3 three presses, each told [[0, true], [1, true], [2, true]], and the file is the last: 2451 of 2451
```

test_quick_save_behind_play.gate_opened_by_a_high_task:
```
FAIL Q10 the people's part (128925 bytes) goes without the skill book their talk asks, which is the session's own again after the way back; planted, the book in it is 48092 bytes more
QUICK SAVE BEHIND PLAY: FAIL (9/10)
RESULT quick_save_behind_play 1 FAILED
```
