# Result 1231_184253_quests-a_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ ea5f3dfb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_orientation_never_sticks, test_orientation_save_and_multislot, test_dead_in_quests, test_onboarding_card_height, test_orientation_card_moves_on, 18:45 UTC. **What is not named here is free.**

18:54 UTC: test_dead_in_quests and test_orientation_card_moves_on had not begun and run on the newer 704c14e9 (the commit of quests-d); the others are on ea5f3dfb.

**test_orientation_card_moves_on on 704c14e9: 3 of 5, OM3 and OM6 red.** One run. The test itself was rewritten with the new line, so older greens (6cde8006) do not compare. Both look like the test's own set-up; read in the code, not tried:
- **OM3** (the old save goes on, but no entry is open): just before it loads the old state the test completes every open `orient_` entry, those of the new line too. `_accept` takes an entry up only when the log has none of that name (`get_entry(...).is_empty()`), so the completed one stays closed. A real old save has no such entry in its journal. **Worth one run with a journal as the old build wrote it before it is called harmless**, since a player with an old save would meet it.
- **OM6** (three things told, one card each): the first card shown is "Marta has been watching the door since I came ...", which is not among the three awaited. It is probably left over from OM3's loading. "yes" and "gorm" follow in the right order, and the loop ends at three cards, before "tally".
test_dead_in_quests moved on once more, to 13edd001 (quests-g), before it began.
test_dead_in_quests had still not begun at 19:44 UTC and goes to a676663a (quests-i).

**20:33 UTC: what is still to come here has waited too long; it runs next. Whoever has room may take any of it that has no row yet: name it in your RES and I leave it.**

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_never_sticks | ea5f3dfb | pass | 52 | 3.5 | 0 |
| test_orientation_save_and_multislot | ea5f3dfb | pass | 60 | 3.5 | 0 |
| test_dead_in_quests | a676663a | pass | 241 | 4.8 | 0 |
| test_onboarding_card_height | ea5f3dfb | pass | 46 | 3.5 | 0 |
| test_orientation_card_moves_on | 704c14e9 | **FAIL** rc=1 | 211 | 4.9 | 0 |

**test_orientation_card_moves_on** @ 704c14e9 (rc=1, 211 s)
```
  FAIL OM3 an old save goes on by itself, with one entry open  ["flagon", []]
  FAIL OM6 each is told once, one after the other, and goes by itself  [3, 2086, ["Marta has been watching the door since I came. She has not said for whom.", "Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.", "Gorm Ironhand is dead. There is a wagon at the back of the camp."]]
ORIENTATION MOVES ON: FAIL (5 checks, 2 failed)
```
