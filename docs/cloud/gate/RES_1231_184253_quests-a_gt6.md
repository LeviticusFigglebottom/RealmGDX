# Result 1231_184253_quests-a_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-quests-p4 @ ea5f3dfb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_orientation_never_sticks, test_orientation_save_and_multislot, test_dead_in_quests, test_onboarding_card_height, test_orientation_card_moves_on, 18:45 UTC. **What is not named here is free.**

18:54 UTC: test_dead_in_quests and test_orientation_card_moves_on had not begun and run on the newer 704c14e9 (the commit of quests-d); the others are on ea5f3dfb.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_never_sticks | ea5f3dfb | pass | 52 | 3.5 | 0 |
| test_orientation_save_and_multislot | ea5f3dfb | pass | 60 | 3.5 | 0 |
| test_onboarding_card_height | ea5f3dfb | pass | 46 | 3.5 | 0 |
| test_orientation_card_moves_on | 704c14e9 | **FAIL** rc=1 | 211 | 4.9 | 0 |

**test_orientation_card_moves_on** @ 704c14e9 (rc=1, 211 s)
```
  FAIL OM3 an old save goes on by itself, with one entry open  ["flagon", []]
  FAIL OM6 each is told once, one after the other, and goes by itself  [3, 2086, ["Marta has been watching the door since I came. She has not said for whom.", "Marta\'s nephew Wilkin is two days late with a wagon of oil and salt. She fears that the men on the crag have him. Ser Aldric has seen their camp.", "Gorm Ironhand is dead. There is a wagon at the back of the camp."]]
ORIENTATION MOVES ON: FAIL (5 checks, 2 failed)
```
