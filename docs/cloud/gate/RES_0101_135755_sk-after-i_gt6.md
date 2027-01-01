# Result 0101_135755_sk-after-i_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-sk-after @ 070e4a28; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_war_recall, test_gear_on_back, test_cloak_rider, test_siege_own_town, test_war_march, 14:00 UTC. **What is not named here is free.**

**test_siege_own_town on 070e4a28: 16 green, two red, OLDER: the two FALL rows, known since 25 December** (86ae5988, 6cde8006, e7710a3f; on Z's list): the town does not fall, so there is no new lord. One thing differs: the test waits 960 hours now where it was 576, and still it does not fall. The cure of 13e40f2dde ("the siege's town falls only to a realm with room for it", marked "not run") does not bring the fall about here.
**test_war_recall green, as it was before the early waking; test_cloak_rider and test_gear_on_back green.** test_war_march follows.

**test_war_march on 070e4a28: 19 green, 8 red, all after one: the battle does not end within the 240 seconds (wall clock) the test gives it;** the envoy, the terms and the peace have nothing to come from. All before it is green: the night, the muster, the march, the clocks. The suite took 1208 s, where it took 327 to 490 before. **Whether that is the slow look for who speaks first (RES_0101_094651_sk-after-c_gt6) is being asked:** once on f6866677, the commit under the first join, and once on a tree with the two cures (a local commit 89d74a0f on 070e4a28, not pushed).
**Of the d list on 070e4a28: test_n_week_e2e green whole** (WK01, WK04 and WK07 were red on batch 11).

**15:04 UTC, PROVED: test_war_march is green whole, no red row, with the two cures on 070e4a28 (476 s against 1208).** So its eight reds are the slow look for who speaks first and nothing of the war's: in frames of a quarter of a second the battle cannot end within its four minutes. **The slowness is on 070e4a28 as well, then,** and it is not only a test's trouble: a ruler fights his battle in it. The cures are two short pieces, `OwnLifeFacts.rows` and `TalkScenes.first_keys` kept for the Chronicle's minute; lines and caveat in RES_0101_094651_sk-after-c_gt6. (The run on the base is dropped, it is not needed any more.)


(The base run was under way already and ended green: test_war_march on f6866677, 419 s. So the eight reds are the joins', as the cured tree showed.)

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_war_recall | 070e4a28 | pass | 498 | 5.6 | 0 |
| test_gear_on_back [--fixed-fps 60] | 070e4a28 | pass | 62 | 3.9 | 0 |
| test_cloak_rider [--fixed-fps 60] | 070e4a28 | pass | 44 | 3.7 | 0 |
| test_siege_own_town | 070e4a28 | **FAIL** rc=1 | 464 | 5.8 | 0 |
| test_war_march | 070e4a28 | **FAIL** rc=1 | 1208 | 5.7 | 0 |
| test_war_march (with_my_two_cures) | 89d74a0f | pass | 476 | 5.7 | 0 |

**test_siege_own_town** @ 070e4a28 (rc=1, 464 s)
```
FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 960 hours, owner 360287970189639681)
FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 13 of 16 know, 13 think ill, opinions -140 -> -437, said ''; charges [], bounty 0, warrant {  })
```

**test_war_march** @ 070e4a28 (rc=1, 1208 s)
```
FAIL [BATTLE] the battle is fought to its end and the Chronicle takes it  ({  })
FAIL [BATTLE] the player's part is counted within his standing (WarTip)  ({  })
FAIL [TERMS] ENVOY: their envoy walks up to the ruler, and the interact key opens the terms  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending ["terms"])
FAIL [TERMS] after the battle won, their envoy sues for peace on a card  (card '' pending ["terms"])
FAIL [TERMS] the card offers a tribute in coin and to fight on  (["march:0", "leave"])
FAIL [PEACE] peace: no war, and the tribute is in the treasury  (treasury 79647 -> 79647, tribute 0)
FAIL [PEACE] the town is told what the war cost, the levy's hire included, from the declaration to the peace  (before the decree 81600: [])
FAIL [PEACE] the notice board carries the war's news
```
