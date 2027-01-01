# Result 0101_013208_t-player-keys-p4_gt4 (part, 08:15 UTC, 1 to come)
- branch: claude/cloud-t-as-player-p4; run on 3260f088, 7250ded8, eb1142ca, f20781d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 5 pass, 2 not green; SCRIPT ERROR 0

taken by GT4 again, 02:26 UTC, on eb1142ca: test_z_one_on_the_way, test_z_audit2, test_z_leftovers, test_input_prompt_words, test_leaving_asks.

From 02:25 UTC on the newer eb1142ca (the bed at the bar's end): test_z_one_teacher. The last column says the commit.

**test_no_template_words on 3260f088: TW2 red, by the hall, and the suite's own start.** It presses interact at the Flagon's door and waits for the scene "inn" (no_template_words.gd:86); a new journey's hall stands in the town and there is no such scene. It is about the room behind the door and its six cards, so it wants `FD.as_before()`. Then no suite reads the new hall's own pages for template words: TW1 scans what is open and closed in the valley at the start, before he goes in. It runs on the newer f5452c6c instead: 0101_023000_t-player2-skills-p4.

test_map_stall on 3260f088 stood at the bed of the bar ("no word of the bed", Marta beside it), the fault eb1142ca cures: stopped by me after 8 minutes, no verdict; it runs on eb1142ca.


test_z_one_on_the_way, test_z_audit2 and test_leaving_asks: at 0101_032503_t-player5-whole-p4 now. The rest here runs on 7250ded8.

On the newer f20781d5 from here: test_z_leftovers, test_input_prompt_words.

**test_z_leftovers on f20781d5: 3 of 4, ZL2's first row red, by the hall and as it should be:** "at the door he has found the house, and the goal is the bed" is the old door's order of things. In the new hall he must greet Marta before a bed is offered, so when he stands at the bar the line stands at "ask" already (`at_flagon` 1, `spoke` 1). The night after it counts (ZL2's second row green). Either `as_before()` for this suite, or the row reads: step "ask" and both facts set. The run as before is in line.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_keys_come_back | - | PASS | 315 | 5.8 | 0 | - | 3260f088 |
| test_z_e_rule | - | PASS | 506 | 5.2 | 0 | - | 3260f088 |
| test_no_template_words | - | RED (exit 1) | 363 | 4.7 | 0 | - | 3260f088 |
| test_map_stall (on eb1142ca) | - | PASS | 403 | 4.8 | 0 | - | eb1142ca |
| test_z_one_teacher | - | PASS | 268 | 5.8 | 0 | - | 7250ded8 |
| test_z_leftovers | - | RED (exit 1) | 185 | 4.5 | 0 | - | f20781d5 |
| test_z_leftovers (as before) | - | PASS | 148 | 4.6 | 0 | - | f20781d5 |

test_no_template_words, the failing lines:
```
FAIL TW2 the door leads into the Flagon  
```

test_z_leftovers, the failing lines:
```
FAIL ZL2 at the door he has found the house, and the goal is the bed  [["ask", { "at_flagon": 1, "spoke": 1 }]]
Z LEFTOVERS: 3/4 passed
```

To come: test_input_prompt_words
