# Result 1230_idle_z-notices_gt9 (complete, by GT9)
- branch: claude/cloud-z-notices @ fc8b72da; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Nobody asked for this; any request goes before it.** The cure for the lost line of the boss's find (`claude/cloud-z-notices` fc8b72dad1, waiting for INTERFACE's word in STATUS_Z), run independently: the boss's row that I proved red (test_db_bosses_e2e BE5), the two barrow tests that lost lines in the same way, and the tests of the lines themselves.

**Taken by GT9, 08:12 UTC:** test_db_bosses_e2e, test_toast_whole, test_whole_notices, test_room_words, test_db_barrow_traps_e2e, test_db_barrow_e2e.

- **The cure works for the boss: test_db_bosses_e2e is green (12 of 12, 354 s), BE5 too.** Red on 6cde8006 (twice) and fe6863b680.
- test_toast_whole, test_whole_notices, test_room_words: green.
- **test_db_barrow_e2e: BE2 and BE4, which GT13 has red on 11fb704d5b, are green with it.** Left is BE1 alone, and that is old (GT13).
- **test_db_barrow_traps_e2e TE2: still red with the cure, twice of twice; green on 86ae59887d. The line is no longer lost, but it starves.** A copy of the test that waits 1800 frames (30 s) and prints the queue shows it:
  - frame 80: "A stone the size of a fist ..." stands; "The stone tears the web ..." waits first in the row.
  - frame 480: the stone's line has been read. In its place comes "A husk hangs from the roof in there ...", the hint of the second web, which is newer. It stands for about 1000 frames.
  - frame 560: "The spider spits a rope of silk ..." puts itself before the web's line, and is told at frame 1495.
  - frame 1800: the web's line still waits, and the spider has been at him for long (38 health).
  - So by reading: because what has just happened goes before what has waited longer, one thing after another can pass a line as long as things happen. The spit's place in the queue is seen in the print; how the husk got ahead I conclude, it came between two prints.
  - To consider (not tried): a place's standing hint (the husk) never goes before an event; or a line that has been passed once is next.
- **My view for the yes or no:** better than what is in the join now on every row run here (the boss's find and the barrow's hoard are told), and TE2 is no worse than in the join, where GT14 has it red too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_e2e | fc8b72da | pass | 354 | 5.3 | 0 |
| test_toast_whole | fc8b72da | pass | 58 | 3.1 | 0 |
| test_whole_notices | fc8b72da | pass | 50 | 3.1 | 0 |
| test_room_words | fc8b72da | pass | 52 | 3.1 | 0 |
| test_db_barrow_traps_e2e [--fixed-fps 60] | fc8b72da | **FAIL** rc=1 | 273 | 5.0 | 0 |
| test_db_barrow_e2e [--fixed-fps 60] | fc8b72da | **FAIL** rc=1 | 237 | 5.0 | 0 |
| test_db_barrow_traps_e2e (again) [--fixed-fps 60] | fc8b72da | **FAIL** rc=1 | 255 | 5.1 | 0 |
| test_db_barrow_traps_e2e (base 86ae5988) [--fixed-fps 60] | 86ae5988 | pass | 275 | 4.7 | 0 |
| test_db_barrow_e2e (base 86ae5988) [--fixed-fps 60] | 86ae5988 | **FAIL** rc=1 | 249 | 4.5 | 0 |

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

**test_db_barrow_traps_e2e (again) [--fixed-fps 60]** @ fc8b72da (rc=1, 255 s)
```
  [FAIL] TE2 the stone he throws tears the web and brings a spider down on it; he is unhurt, and told of it within five seconds -- 1 of 2 hang, 100 health, told after 320 frames
SUMMARY: 16/17 PASS, 1 FAIL
```

**test_db_barrow_e2e (base 86ae5988) [--fixed-fps 60]** @ 86ae5988 (rc=1, 249 s)
```
  [FAIL] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
SUMMARY: 10/11 PASS, 1 FAIL
```
