# Result 1225_032000_words-join_gt10 (part, 4 to come, by GT10)
- branch: claude/cloud-t-join @ 01b56312; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 0 red, 4 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 03:19 UTC: test_sk_magic_saves, test_m6_integrated, test_living_clock, test_enlist_field, test_enlist_serve, test_every_card.** What is not named here is free.

**test_sk_magic_saves: MS1 and MS2 are red because the join has the older version of the test, not for the game.** 0e188984 (claude/pc-country-on, "The magic saves' test has its helper again") waits with `await _set_down()` before the key as well as after it, and is green there; 01b56312 lacks that line and its comment. Without it the F9 after the planted load falls under the loading card and is lost: the row shows the planted state to the digit (180.0, 18.0, 5.0). The same two rows and the same cure as in RES_1225_014727_switch-sk2_gt10.md. **Take the file from 0e188984 as it is; that is the whole difference.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_m6_integrated | 01b56312 | pass | 60 | 3.1 | 0 |
| test_living_clock | 01b56312 | pass | 50 | 3.1 | 0 |

