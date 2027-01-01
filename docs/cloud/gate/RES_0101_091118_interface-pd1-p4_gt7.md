# RES 0101_091118_interface-pd1-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 09:42 UTC. claude/prod-interface-p4 b135b75da. **Taken by GT7, 09:15 UTC: test_every_script_loads, test_stall_window, test_trade_window, test_map_country, test_troll_signs, test_mouse_business.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_stall_window SW10:** a stall shows more than 10 lines now, and then there is no search and no order, which the row wants. Every other row green; test_trade_window and every_script_loads too.
**Mended on this tip: test_map_country is green whole (CM13 and the old CM16 with it), and test_mouse_business too (MB5, the wheel).**
**test_troll_signs TS4:** the word "The roof over it comes loose!" stands 0.03 s only, then "Get clear!" takes its place: nobody can read it. Two warnings of one blow follow each other at once.

## Red
- `test_stall_window` rc 1, 113 s, 0 SCRIPT ERROR, peak 4724 MB, 1 beside at start
    - FAIL: SW10 no search and no order over 10 lines
- `test_troll_signs` rc 1, 185 s, 0 SCRIPT ERROR, peak 4082 MB, 1 beside at start
    - [FAIL] TS4 each stands long enough to be read -- ["The roof over it comes loose!: 0.03 s from 50.03 s; then there stood \'Get clear!\'"]
    - SUMMARY: 14/15 PASS, 1 FAIL

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | b135b75da | pass | 111 | 3.6 | 0 |
| test_trade_window | b135b75da | pass | 44 | 3.6 | 0 |
| test_map_country | b135b75da | pass | 257 | 5.5 | 0 |
| test_mouse_business | b135b75da | pass | 155 | 5.0 | 0 |
