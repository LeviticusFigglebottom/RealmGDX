# Result 1231_233941_interface-build5-p4_gt3 (FINAL, 00:09 UTC, by GT3)
- branch: claude/prod-interface-build @ fe4e1cbc9; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_hurt_and_fight: 9 of 11, both reds read in the sources, not tried further:**

- `FAIL: HF1 on the bar: You are badly hurt. [5] uses your roll of bandages.` The words are right for a player. The row looks for the raw marker `[@spell_slot_1]` in what `hurt_words()` returns, but the line comes back with its key already drawn, `[5]` (so does the pack's, `[I]`). The row asks for the wrong text.
- `FAIL: HF2 the journey keeps it`: `OrientationLine.set_first_met` keeps it only `if _slots.has(slot)`, and this test opens the valley without starting the guided road, so most likely it is dropped without a word. That would be the game's too: **a hero who never had the guided road gets the hint again after every load.**

The other nine are green: silent while blades are out, told after, once in a journey, and the fight's notice waits.

2 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_every_script_loads | PASS | 130 | 3.1 | 2 |
| test_hurt_and_fight | **red** | 131 | 4.4 | 1 |
| test_one_event_one_notice | PASS | 154 | 4.5 | 1 |

test_hurt_and_fight:
```
  FAIL: HF1 on the bar: You are badly hurt. [5] uses your roll of bandages.
  FAIL: HF2 the journey keeps it
```
