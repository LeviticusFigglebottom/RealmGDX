# Result 1231_191349_quests-g_gt6 (part, 1 to come, by GT6)
- branch: claude/prod-quests-p4 @ a676663a; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_orientation_card_moves_on, test_own_past, 19:15 UTC. **What is not named here is free.**

**test_own_past on 13edd001: two rows red, both with `drive.debt`, where the creditor is Marta herself.** The four other pasts (kin, vow, rival, heirloom) are green throughout.
- OP3 "the row is on the page, and they do not begin with it": when he has heard of the boy and said yes and speaks to her again, she opens with a page of her own ("You're back. Sit down." with the rows who, bed, farewell). The debt's row is not on it.
- OP3 "and their own page is there again": he walked off from the debt and speaks to her once more; she begins with the debt's page at once (pay, later, refuse, how) instead of her own.
- After that all goes as it should: he pays, 120 coppers, the row is gone, it counts as owed and not as a gift. So the debt can be paid; what is wrong is which page she opens with, first none of it and then nothing else.
- Seen with Marta only: she is the one creditor who has scenes of her own (TalkScenes); that is where I would look (not traced). One run. The branch is at 91017bd3 by now, which changes this test; not run there.

test_orientation_card_moves_on had not begun and runs on the newer a676663a (it counts for 1231_194048_quests-i too).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_own_past | 13edd001 | **FAIL** rc=2 | 702 | 5.1 | 0 |

**test_own_past** @ 13edd001 (rc=2, 702 s)
```
  [FAIL] OP3 the row is on the page, and they do not begin with it -- [["scene:row:who", "scene:row:bed", "farewell"], "You\'re back. Sit down."]
  [FAIL] OP3 and their own page is there again -- ["scene:row:pay", "scene:row:later", "scene:row:refuse", "scene:row:how", "farewell"]
== own past: 2 FAILED ==
```
