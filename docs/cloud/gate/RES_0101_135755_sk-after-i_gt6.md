# Result 0101_135755_sk-after-i_gt6 (part, 1 to come, by GT6)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 1 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_war_recall, test_gear_on_back, test_cloak_rider, test_siege_own_town, test_war_march, 14:00 UTC. **What is not named here is free.**

**test_siege_own_town on 070e4a28: 16 green, two red, OLDER: the two FALL rows, known since 25 December** (86ae5988, 6cde8006, e7710a3f; on Z's list): the town does not fall, so there is no new lord. One thing differs: the test waits 960 hours now where it was 576, and still it does not fall. The cure of 13e40f2dde ("the siege's town falls only to a realm with room for it", marked "not run") does not bring the fall about here.
**test_war_recall green, as it was before the early waking; test_cloak_rider and test_gear_on_back green.** test_war_march follows.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_war_recall | 070e4a28 | pass | 498 | 5.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 070e4a28 | pass | 62 | 3.9 | 0 |
| test_cloak_rider [--fixed-fps 60] | 070e4a28 | pass | 44 | 3.7 | 0 |
| test_siege_own_town | 070e4a28 | **FAIL** rc=1 | 464 | 5.8 | 0 |

**test_siege_own_town** @ 070e4a28 (rc=1, 464 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 960 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 13 of 16 know, 13 think ill, opinions -140 -> -437, said ''; charges [], bounty 0, warrant {  })
```
