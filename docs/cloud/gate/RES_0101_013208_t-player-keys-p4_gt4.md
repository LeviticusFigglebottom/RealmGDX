# Result 0101_013208_t-player-keys-p4_gt4 (FINAL)
- branch: claude/cloud-t-as-player-p4; run on 3260f088, 7250ded8, eb1142ca, f20781d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 6 pass, 3 not green; SCRIPT ERROR 0

taken by GT4 again, 02:26 UTC, on eb1142ca: test_z_one_on_the_way, test_z_audit2, test_z_leftovers, test_input_prompt_words, test_leaving_asks.

From 02:25 UTC on the newer eb1142ca (the bed at the bar's end): test_z_one_teacher. The last column says the commit.

**test_no_template_words on 3260f088: TW2 red, by the hall, and the suite's own start.** It presses interact at the Flagon's door and waits for the scene "inn" (no_template_words.gd:86); a new journey's hall stands in the town and there is no such scene. It is about the room behind the door and its six cards, so it wants `FD.as_before()`. Then no suite reads the new hall's own pages for template words: TW1 scans what is open and closed in the valley at the start, before he goes in. It runs on the newer f5452c6c instead: 0101_023000_t-player2-skills-p4.

test_map_stall on 3260f088 stood at the bed of the bar ("no word of the bed", Marta beside it), the fault eb1142ca cures: stopped by me after 8 minutes, no verdict; it runs on eb1142ca.


test_z_one_on_the_way, test_z_audit2 and test_leaving_asks: at 0101_032503_t-player5-whole-p4 now. The rest here runs on 7250ded8.

On the newer f20781d5 from here: test_z_leftovers, test_input_prompt_words.

**test_z_leftovers on f20781d5: 3 of 4, ZL2's first row red, by the hall and as it should be:** "at the door he has found the house, and the goal is the bed" is the old door's order of things. In the new hall he must greet Marta before a bed is offered, so when he stands at the bar the line stands at "ask" already (`at_flagon` 1, `spoke` 1). The night after it counts (ZL2's second row green). Either `as_before()` for this suite, or the row reads: step "ask" and both facts set. The run as before is in line.

**test_input_prompt_words on f20781d5: 5 of 9; the four red (IW1, IW3, IW4, IW5) are one: no prompt stands at the Flagon's door** (`text=''`, `cap=''`), for the new hall's doorway is open and he walks in. What the rows are about is right in the same run: the sign reads G after the rebind and [X] on the pad, the toast and the codex too. Another thing with a prompt would do (the notice board, a stall), or `as_before()`. The run as before is next. test_z_leftovers as before: PASS, so that one is the suite's.
test_input_prompt_words as before: PASS (127 s), so its four red rows are the old door's.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_keys_come_back | - | PASS | 315 | 5.8 | 0 | - | 3260f088 |
| test_z_e_rule | - | PASS | 506 | 5.2 | 0 | - | 3260f088 |
| test_no_template_words | - | RED (exit 1) | 363 | 4.7 | 0 | - | 3260f088 |
| test_map_stall (on eb1142ca) | - | PASS | 403 | 4.8 | 0 | - | eb1142ca |
| test_z_one_teacher | - | PASS | 268 | 5.8 | 0 | - | 7250ded8 |
| test_z_leftovers | - | RED (exit 1) | 185 | 4.5 | 0 | - | f20781d5 |
| test_z_leftovers (as before) | - | PASS | 148 | 4.6 | 0 | - | f20781d5 |
| test_input_prompt_words | - | RED (exit 4) | 139 | 4.7 | 0 | - | f20781d5 |
| test_input_prompt_words (as before) | - | PASS | 127 | 4.7 | 0 | - | f20781d5 |

test_no_template_words, the failing lines:
```
FAIL TW2 the door leads into the Flagon  
```

test_z_leftovers, the failing lines:
```
FAIL ZL2 at the door he has found the house, and the goal is the bed  [["ask", { "at_flagon": 1, "spoke": 1 }]]
Z LEFTOVERS: 3/4 passed
```

test_input_prompt_words, the failing lines:
```
FAIL IW1 the door's prompt is written as the action; its cap reads the bound key  [text='' cap='' words='']
FAIL IW3 after a rebind the prompt already up, the live sign and the next toast read G  [cap='' sign='Archery Butts | [G] Shoot' toast='[G] to knock again | [E] to knock at the Flagon']
FAIL IW4 after a pad press the prompt's cap, the live sign and the codex read the pad's buttons  [cap='' sign='Archery Butts | [X] Shoot' codex='Press [Back + L-Stick] or approach the lantern-lit']
FAIL IW5 a key press turns every prompt back to keys  [cap='' sign='Archery Butts | [G] Shoot']
INPUT_PROMPT_WORDS_SUMMARY: checks=9 fails=4
```
