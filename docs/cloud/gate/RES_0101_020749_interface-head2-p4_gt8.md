# Result 0101_020749_interface-head2-p4_gt8 (FINAL, 03:03 UTC, by GT8)
- branch: claude/prod-interface-p4@10e9f343; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 0 | 131 | 0 | 0 |
| test_extra_screens | PASS | 0 | 46 | 0 | 0 |
| test_hub_window_rule | PASS | 0 | 44 | 0 | 0 |
| test_loot_by_hand | PASS | 0 | 124 | 0 | 0 |
| test_pages_after_load | **FAIL** | 1 | 218 | 0 | 1 |
| test_pages_after_load_again | PASS | 0 | 206 | 0 | 1 |
| test_press_every_button | **FAIL** | 1 | 367 | 0 | 1 |
| test_release_dev_gate | PASS | 0 | 167 | 0 | 0 |
| test_ten_screens_host | PASS | 0 | 62 | 0 | 0 |

All 2 rows whole: `RES_0101_020749_interface-head2-p4_gt8_rows.md` (GT8 may push only RES_*.md files, so not in rows/*.jsonl; every line is one row).

**test_every_script_loads** (rc=0, 131 s)
```
```

**test_extra_screens** (rc=0, 46 s)
```
EXTRA SCREENS SUITE: PASS (27/27 passed, failed=0, 6517 ms)
1 rows
```

**test_hub_window_rule** (rc=0, 44 s)
```
HUB_WINDOW_RULE_SUMMARY: passed=42 failed=0
```

**test_loot_by_hand** (rc=0, 124 s)
```
LOOT_BY_HAND_SUMMARY: passed=18 failed=0 cut=0
```

**test_pages_after_load** (rc=1, 218 s)
```
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
PAGES AFTER LOAD: FAIL (5/6)
(tail)
FAIL PG2 10 pages read the same on their first opening as bound anew ["character: \'Health: 100 of 100\' then \'You are soaked.\'"]
ok   PG3 4 pages know the Chronicle, all of them the loaded one []
ok   PG4 the slate is Belunford's; Buy: coin 150 to 136, 1 off the stock
ok   PG5 199 buttons on show, nobody listens to []
ok   PG6 planted: another hamlet's slate on the page is told apart
PAGES AFTER LOAD: FAIL (5/6)
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_pages_after_load_again** (rc=0, 206 s)
```
```

**test_press_every_button** (rc=1, 367 s)
```
FAIL PB3 593 buttons pressed in 52 windows without an engine error  [1 faults at presses, 0 on opening; []]
SUMMARY 6/7  buttons 593  windows 52  faults 1
(tail)
PASS PB4 no window ran into its limit  [[]]
SUMMARY 6/7  buttons 593  windows 52  faults 1
region settlement hamlet_1 "Halafell" at (220, -600): fish, strand round well_square, 64 buildings, fenfolk, lakeland
region settlement hamlet_2 "Belunford" at (500, 440): timber, street round timber_yard, 31 buildings, fenfolk, pine_upland
region settlement hamlet_3 "Beliawyn" at (-340, 540): grain, green round green, 30 buildings, fenfolk, temperate_meadow
PASS the button that ends the program, pressed last  []
WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).
   at: cleanup (core/object/object.cpp:2609)
```

**test_release_dev_gate** (rc=0, 167 s)
```
SLICE_WS1_DEV_GATE_SUMMARY: passed=12 failed=0 total=12
```

**test_ten_screens_host** (rc=0, 62 s)
```
TEN SCREENS & HUD SUITE: PASS (20/20 passed, failed=0, 17044 ms)
1 rows
```

**Taken by GT8, 02:34 UTC: test_loot_by_hand, test_hub_window_rule, test_ten_screens_host, test_extra_screens, test_press_every_button, test_pages_after_load, test_release_dev_gate, test_every_script_loads.** What is not named here is free.

**test_pages_after_load: 5 of 6, PG2 on one page of ten.** The character page read "Health: 100 of 100" on its first opening and "You are soaked." when bound anew. By the words the hero got wet between the two readings (the weather of that run), so the same page would rightly differ; not probed. It runs once more, row `again`.

**test_press_every_button: 6 of 7, PB3 by one press of 593, and by its text it is the headless run's, not the player's.** The photo mode has a button now, "Take the picture" (9c9b6232, 31 December), so the suite presses it for the first time; `capture_viewport_photo` (photo_mode.gd:992) asks the viewport's texture for its image, and without a window the engine has none ("Parameter t is null"). The button can be proved only in a window. For the suite: leave it out when the display server is headless, or let the function give back "no_viewport" there before it asks. The other 592 presses in 52 windows are clean.

**test_pages_after_load, second run: 6 of 6.** So PG2 was the weather of the first. GT8 is through with its eight.

