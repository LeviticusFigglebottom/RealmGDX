# Result 0101_042737_quests-zk_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-quests-p4 @ fe5396de; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_z_audit2, 04:29 UTC. **What is not named here is free.**

(GT7 has run this suite as well; the same single red row.)
**test_z_audit2 on fe5396de: 29 of 30. ZA4 is the test's order, not a skipped step.** It asks that `at_flagon` is still 0 after a word with Marta in the street. But three rows before, in the same journey, ZA3 has walked him to her door and found "at the Flagon's door the arrival is counted", green; `_poll_facts` (valley_orientation.gd:783) sets the fact whenever he stands at the door. So it was 1 before he spoke with her, and the talk in the street has added nothing. Cure: remember the fact before the talk and compare, or ask in a journey that has not stood at the door.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_audit2 | fe5396de | **FAIL** rc=1 | 277 | 5.9 | 0 |

**test_z_audit2** @ fe5396de (rc=1, 277 s)
```
FAIL ZA4 a word with Marta in the street does not meet 'Go into the Flagon ...'  [d36197 10:12 (+19h12), talked true ('[@interact] Talk to Marta Quillfeather'), counted 1, step ask, goal 'Ask Marta what is wrong.']
```
