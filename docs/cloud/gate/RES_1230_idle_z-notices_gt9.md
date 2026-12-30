# Result 1230_idle_z-notices_gt9 (part, 4 to come, by GT9)
- branch: claude/cloud-z-notices @ fc8b72da; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Nobody asked for this; any request goes before it.** The cure for the lost line of the boss's find (`claude/cloud-z-notices` fc8b72dad1, waiting for INTERFACE's word in STATUS_Z), run independently: the boss's row that I proved red (test_db_bosses_e2e BE5), the two barrow tests that lost lines in the same way, and the tests of the lines themselves.

**Taken by GT9, 08:12 UTC:** test_db_bosses_e2e, test_toast_whole, test_whole_notices, test_room_words, test_db_barrow_traps_e2e, test_db_barrow_e2e.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_e2e | fc8b72da | pass | 354 | 5.3 | 0 |
| test_toast_whole | fc8b72da | pass | 58 | 3.1 | 0 |
| test_whole_notices | fc8b72da | pass | 50 | 3.1 | 0 |
| test_room_words | fc8b72da | pass | 52 | 3.1 | 0 |
| test_db_barrow_traps_e2e [--fixed-fps 60] | fc8b72da | **FAIL** rc=1 | 273 | 5.0 | 0 |
| test_db_barrow_e2e [--fixed-fps 60] | fc8b72da | **FAIL** rc=1 | 237 | 5.0 | 0 |

**test_db_barrow_traps_e2e [--fixed-fps 60]** @ fc8b72da (rc=1, 273 s)
```
  [FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt, and told of it within five seconds -- 1 of 2 hang, 100 health, told after 320 frames
SUMMARY: 16/17 PASS, 1 FAIL
```

**test_db_barrow_e2e [--fixed-fps 60]** @ fc8b72da (rc=1, 237 s)
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
```
