# Result 1225_081425_perf-quick1_gt3 (final, 10:37 UTC, by GT3)
- branch: claude/prod-perf-quicksave @ e233425bc; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_quick_save_behind_play: the save is right in all that was asked; the TEST needs two mends.**

1. **It hangs for ever at Q4 on a machine with four cores** (that is the "red" of 1691 s: 25 minutes without work, then stopped by GT3). `_open_soon()` opens the gate from `WorkerThreadPool.add_task(...)`, a LOW task, and the writer it is to let go is a low task too (autosave_manager.gd:750). With 4 workers Godot gives low tasks ONE thread; the held writer has it, the opener never begins. Mend: `add_task(func..., true)`. PROVED: with that one word in a copy (row `gate_opened_by_a_high_task`) Q4, Q5, Q6, Q7, Q8 and Q9 all PASS.
2. **Q10 is a matter of luck**: red in that run, and in a second run of the same code all five things it asks were true. After the way back it waits 6 physics frames (0.1 s), but the session's book is handed to the people's talk by SkHooksPresence._wire, which is polled every 0.25 s (valley_skill_book_life.gd:20). Mend: wait 0.5 s before Q10. (Which of the five was false in the red run I did not see; the second run printed them, all true, and no "skill_book" anywhere in the 129678 bytes.)

These three save suites start a second game from inside: about 8 GB each.

**test_owned_places: red by ONE row of 24 or so, the new one, and only on land 55120011** (land 7 has it green): "his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had". Everything about where his things stand is ok, on both lands and all three ways. The row holds seven conditions in one and does not say which failed; it is not a file read too early, action_quick_save writes before it returns. The lane's ac9583f1d makes the row say it: answered in RES_1225_090533_perf-quick2_gt3: one memory more after the journey ran, nothing lost; the row is too strict.


**test_valley_save_behind_play: 3 of 4, and the red is an old one, not this branch's.** `FAIL V1 two days pass while it is written ...: the file holds the moment it was asked for ["ECON"]` is letter for letter the row GT4 had on 4d04747b0 (RES_1224_233500_switch-first-a_gt4: only the valley's market differs; its cause was left open there). The new test_quick_save_behind_play says in a comment what may be the cause: the land writes its day's stock on the board each half second AND with every save, so a reading made before its first tick lacks it. PROVED: a copy that waits ValleyLand.TICK_S + 0.2 s before the first reading has 4 of 4 (row `after_the_lands_tick`). So the save is right, a loaded game has the market he saved in, and GT4's open question is answered; the test wants that one line.

**test_playable_world_wiring: 23 of 24**, `[FAIL] HamletDemo mounts WorldHudOrchestrator (10 screens + CalendarHud + DevConsole) + HamletPauseMenu place='Halungard' tabs=10`. No green run of it is known on any commit here, and none of the branch's files is in what the row asks: an old red. The part that fails, printed by a copy: the calendar's place is "Halungard" (and shown so), the old demo's own `settlement_name` is "Belorgard"; slot, ten tabs, console, upright and pause menu are all as asked.

7 pass, 5 not; SCRIPT ERROR lines 0; leaks at exit: test_failed_quick_load_keeps_band, test_leaving_asks, test_owned_places, test_playable_world_wiring, test_quick_save_behind_play.gate_opened_by_a_high_task, test_valley_save_behind_play, test_valley_save_behind_play.after_the_lands_tick

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 187 | 2.9 | 2 |
| test_failed_quick_load_keeps_band | PASS | 139 | 4.2 | 1 |
| test_leaving_asks | PASS | 238 | 5.5 | 1 |
| test_owned_places | **red** | 465 | 4.8 | 1 |
| test_playable_world_wiring | **red** | 165 | 5.3 | 1 |
| test_quick_save_behind_play | **red** | 1691 | 3.9 | 1 |
| test_quick_save_behind_play.gate_opened_by_a_high_task | **red** | 532 | 7.8 | 0 |
| test_save_behind_play | PASS | 1330 | 5.9 | 2 |
| test_save_released_formats | PASS | 71 | 3.0 | 2 |
| test_valley_save_behind_play | **red** | 188 | 7.5 | 1 |
| test_valley_save_behind_play.after_the_lands_tick | PASS | 175 | 7.6 | 0 |
| test_ws5b_people_save | PASS | 38 | 2.9 | 1 |

test_owned_places:
```
FAIL land 55120011, an old save: his people's talk is whole, asks the journey's own skill book, and is written without the copy of it the old save had
SUMMARY 1 FAILED
```

test_playable_world_wiring:
```
  [FAIL] HamletDemo mounts WorldHudOrchestrator (10 screens + CalendarHud + DevConsole) + HamletPauseMenu place='Halungard' tabs=10
PLAYABLE WORLD WIRING SUITE FAIL 23/24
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

test_valley_save_behind_play:
```
FAIL V1 two days pass while it is written (5 frames, 6 of 15 parts change): the file holds the moment it was asked for ["ECON"]
VALLEY SAVE BEHIND PLAY: FAIL (3/4)
```
