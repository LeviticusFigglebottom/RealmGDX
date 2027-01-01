# Result 0101_002123_quests-vv_gt9 (FINAL, complete, by GT9)
- branch: claude/prod-quests-plant2-p4 @ 4799dcff; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 00:27 UTC: test_first_evening_hall, test_hurt_on_the_way.** What is not named here is free.

**This is the branch of planted faults (4799dcff), so red is what it should be.** test_hurt_on_the_way bites: "nobody is badly hurt" turns HU1 to HU5 red, "she takes no step" turns RR1 red. **test_first_evening_hall does NOT bite: it is green with "the call stays" planted**, so the row that the call goes when the talk opens does not see the fault it is there for.
Its row reads "PASS CALL what marta called out is gone from the air while the talk is open", although both `BarkLabel.hush` lines are taken out of resident_talk.gd. Either the call ends by itself before the row looks, or something else hushes it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_first_evening_hall | 4799dcff | pass | 287 | 5.5 | 0 |
| test_hurt_on_the_way | 4799dcff | **FAIL** rc=1 | 179 | 4.9 | 0 |

**test_hurt_on_the_way** @ 4799dcff (rc=1, 179 s)
```
  [FAIL] HU1 at 17 of 100 the aim is 'Find Wilkin's wagon at the Watchtower Crag.' -- Find Wilkin's wagon at the Watchtower Crag.
  [FAIL] HU2 the compass leads into town -- { "pos": (-42.0, 20.75, 172.0) }
  [FAIL] HU1 at 17 of 100 the aim is 'Find Wilkin in Hollowbone Barrow.' -- Find Wilkin in Hollowbone Barrow.
  [FAIL] HU2 the compass leads into town -- { "pos": (-14.0, 9.75, 136.0) }
  [FAIL] HU3 Maud and Torwald both would say it -- ["wilkin_maud", ""]
  [FAIL] HU3 Captain Torwald: 'Hail and well met! I am Captain Torwald Reed, and you are clearly someone worth meeting. Traveller, you'll be wanting to know what's what. A clerk came from the capital once. He asked us what we were called and wrote it down wrong. Is it true what they say about the next town? What do they say? I'll come straight to it, I need somebody. It's on the board as "An answer has come from the capital", and there's 2 days left. If you want peace, don't mention the guild seat near Orin. Or Marta. Or Lyra.' -- { "npc": 72057594037927947, "player": 72057594037927959, "speak
  [FAIL] HU3 told by one of them he does not hear it from the other -- ["wilkin_maud", "", false]
  [FAIL] HU4 half mended he is not sent on yet -- Find Wilkin in Hollowbone Barrow.
  [FAIL] HU5 the aim's place says once that he is well: 'Find Wilkin in Hollowbone Barrow.' -- 
  [FAIL] RR1 at the 3 places of 273 with no room beside her he gets off all the same -- [[(-63.07716, 14.80945, 144.4228), { "ok": false, "error": "no_room" }, 0.0], [(-21.2, 6.508203, 122.7), { "ok": false, "error": "no_room" }, 0.0], [(-20.2, 6.876172, 122.7), { "ok": false, "error": "no_room" }, 0.0]]
```
