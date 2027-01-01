# Result 0101_032503_t-player5-whole-p4_gt4 (FINAL)
- branch: claude/cloud-t-as-player-p4; run on 7250ded8, f20781d5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 2 not green; SCRIPT ERROR 0

On the newer f20781d5 from here: test_z_one_on_the_way, test_z_audit2, test_leaving_asks.

**test_z_one_on_the_way on f20781d5: 7 of 9, both red rows are the suite's.**
- **OW3:** the walk itself is right (`["stray hound", "companion comp_alden"]`, just what is wanted); red is the other half, `story != ""`: no story stands by the way, for since QUESTS' first evening every great line waits until Wilkin's matter is over (`OrientationLine.holds`). Let the line go before OW3 if the story is to be there, or ask that it is NOT there.
- **OW6b** is an old one (the enter verb at the step is missed when the walk waits 4 frames at each spot; a copy with 40 was green, another runner, z lists).

**test_z_audit2 on f20781d5: red in ZA2 ("the first goal is asked for by day"), and mended since: on QUESTS' c474b01f it is green (GT4, 0101_052145_quests-zl, 422 s), and the build's sha a3292b54da has that commit.**

**test_leaving_asks on f20781d5: LA9 red, then it cannot end; stopped by me.** After the fight nothing is told within 900 frames (`told` false), so the suite's Esc finds no card, opens the pause menu, the play clock stands, and `_play(3.0)` waits for ever. The suite should close the menu, or quit, when nothing was told. Whether the card stays away because of the new beginning (he has not greeted Marta) the run as before will say; it is next.
**As before it is the same (LA9 red, then it hangs; stopped): not the hall's. By the code it is meant so, and the suite is out of date:** it sets the facts "heard" and "yes" and waits for the line's card, and since QUESTS' 730889661d (31 December, "No card tells him a second time what somebody has just said to his face") a "yes" is in `SAID_TO_HIM` (valley_orientation.gd:1337) and brings none. What LA9 asks, that a card waits for the end of a fight and Esc puts it away, still wants a row: with a fact that does bring a card, "watch" for one. LA1 to LA8 have not been reached in either run.
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_every_script_loads | - | PASS | 265 | 3.5 | 0 | - | 7250ded8 |
| test_z_one_on_the_way | - | RED (exit 1) | 188 | 5.0 | 0 | - | f20781d5 |
| test_z_audit2 | - | RED (exit 1) | 309 | 5.6 | 0 | - | f20781d5 |

test_z_one_on_the_way, the failing lines:
```
FAIL OW6b after it a bed can be asked for at the step again (this is what OW6 would see) -- { "rest": 10 }
FAIL OW3 then the next, and only the next; the first still answers -- [["stray hound", "companion comp_alden"], { "companions": -10, "companions#comp_alden": -10, "pets": 18 }]
ONE ON THE WAY: 7/9 passed
```

test_z_audit2, the failing lines:
```
FAIL ZA2 the first goal is asked for by day  [Find a bed for the night at the Sunken Flagon. | d36196 15:02 (+0h02)]
FAIL ZA3 at the Flagon's door the goal is met  [flagon @6m '' -> at the door flagon, goal 'Find a bed for the night at the Sunken Flagon.', d36196 15:07 (+0h07)]
FAIL ZA4 a word with Marta in the street does not meet 'Go into the Flagon ...'  [d36197 10:12 (+19h12), talked true ('[@interact] Talk to Marta Quillfeather'), counted 1, step ask, goal 'Ask Marta what is wrong.']
Z AUDIT2: 27/30 passed
```
