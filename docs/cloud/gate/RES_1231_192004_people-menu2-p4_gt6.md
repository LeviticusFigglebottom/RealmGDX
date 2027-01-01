# Result 1231_192004_people-menu2-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-menu @ 2acc5f7c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 4

1 name(s) not on the branch, not run.

taken by GT6: suites test_talk_menu, test_talk_scenes, test_talk_named, test_martas_room, 19:21 UTC. **What is not named here is free.**

test_talk_named and test_talk_scenes run on the newer 5ac03a81 (1231_192558_people-named2-p4); test_martas_room goes there too.

**test_talk_menu on 2acc5f7c: all 23 checks green** (443 s; 116 talks, 1043 pages).
The "18 rows at most" in its summary is the planted page with the rule switched off; no real page passed six (MU1). The count leaves the planted page in, which reads worse than it is.

**taken by GT6 besides, 21:11 UTC, on 601c9d04, the last commit the lane asked for (the branch is at d5184c24, WIP; the first rows are on 2acc5f7c):** test_save_roundtrip, test_ws3_dialogue_s09, test_z_e_rule, test_inn_town, test_n_known_e2e, test_n_rv_words_e2e. test_ws3_dialogue_s09 and test_z_e_rule ran there; the four others had not begun and run on the newer 6b2a4c5a (1231_212019). **taken by GT6 besides, 22:16 UTC, on 6b2a4c5a:** test_fallen_ruler_told, test_town_voices_live, test_sk_teachers_live, test_sk_schools_live, test_w_saved_for_live. **Still free of this request:** n_family_e2e, n_country_family_e2e, n_weave_e2e, camp_days_e2e, we_house_e2e, errands_walked, pack_errands_e2e, we_poaching_e2e, we_horse_e2e (written without test_, so that free lists still show them).

**There is no test_save_roundtrip on 6b2a4c5a**, so nothing was run for that name. The suites about saves that are there: test_save_behind_play.gd test_save_long_war.gd test_save_memory.gd test_save_released_formats.gd test_save_scale_recovery_and_migration.gd test_saved_for.gd.

**test_inn_town on 6b2a4c5a: 7 of 8, the old red and no other.** IT2 has the same three values ([[], false, true]) as on 86ae5988 and fed5ee5c (RES of 29 December): no foreign name is said; what misses is the middle one, a word none of the regulars says. Not this branch's.

**test_n_known_e2e on 6b2a4c5a: 3 of 7, four red; it passed whole on e7710a3f (30 December).** All four come from TalkMenu's rule "a greeting and one thing more" (`_first_words`, `said_first.rank` in data/dialogue/talk_menu.json). Two of them are a loss, two are the test's:
- **KN4, a loss: he nearly drowned, Osric Wade had him out, and of five neighbours asked the same day nobody has a word about it.** They speak of a ditch, the watch, the slate, a cousin, an errand.
- **KN3, mostly a loss: a house of the village burns, and one of the three counted speaks of it.** (Two more do say something of it, a curfew "for the fire" and "Fire in town", but as `news`, which the row does not count.) Others the same hour offer the feast's thanks or the witch's paper.
  What the neighbours say of the day comes as `place` ("I was on the roof with a wet sack"), rank 70, behind `news` (32), `deed` (9) and all else; and `place` is among the `everyday` kinds, which are not kept for the next talk, so it is lost and not only later. A rank of its own for what befell him or a house today, before `news`, would bring both back.
- KN1, KN2 after F5 and F9: whoever has greeted him that day does not greet him again but tells news. That is the new rule's intent, and nobody takes him for a stranger; the rows ask for a second greeting and should ask only that.
The kinds and ranks are read in the code; what everybody said stands whole below (the SAYS lines).

**test_n_rv_words_e2e on 6b2a4c5a: only GOSSIP is red (two rows), theft, night and court are green; it was green on 30 December.** The test presses "Tell me about someone" (`topic:people`) and wants a line about a real person of the town and others to ask about. The new menu has taken that row off the page on purpose (test_talk_menu MU3 calls it an error if it shows), and asks by name instead, for people he has heard of. So the test is behind the rule; its two rows want to go by a `people:` row now. What is gone with it: a newcomer who has heard of nobody can no longer be told about somebody by asking. Whether that is meant is yours to say.

**test_fallen_ruler_told on 6b2a4c5a: 3 of 6, three red; green on 160fd36d and 6cde8006.** A month after the realm's ruler died nobody of ten greeted brings it up (FR02), the same loss as KN3 and KN4 above: one thing only is said, and this is never the one. FR03: asked for news, nobody tells it either. **(Tried on 1 January and WRONG, see RES_1231_234431_people-menu8-p4_gt6: with the mark taken out it is red all the same.)** What I had thought the cause: `DialogueService._tell_fate` calls `mark_told` when it makes the line, and TalkMenu's `_first_words` drops lines after that. So a fate that was made for the greeting but not spoken counts as told, and `_fate_untold` has nothing left when he asks. If so, it is not only later but lost, for every news with such a mark; marking when the line is really shown would cure it. (Another reason may add to it: the test presses `topic:rumours` on the first page, where the new menu need not have it.) FR05 hangs on FR03: the town's memory is the same before and after F9.

What had not begun runs on the newer c91375b2 (1231_224201_people-menu7-p4).

**test_town_voices_live on c91375b2: 7 of 10, TV1, TV2 and TV4 red; green on 6cde8006.** He speaks with twenty people in each of three places on two days: **73 of the 120 talks bring nothing of the person's own** (the printed sentence is empty: scholars, priests, merchants and nearly all children), and only 19 of 120 name something one can go and see, where 40 are asked for. TV4: after F5 and F9 nobody of those asked has anything to say.
**It is the fourth suite with the same finding on this branch** (n_known KN3 and KN4, fallen_ruler FR02 and FR03, this one): the page is short now, and what makes a place sound lived in has gone with it. How much is the ranking, how much is marked told without being said (`_tell_fate`, above) and how much is kept for a next talk that never comes, I have not separated.
TV7 passes with nine empty strings ("9 told", ["", "", ...]); look whether it still tests anything.

**test_sk_teachers_live on c91375b2: 6 of 11, TL1 to TL4 and TL6 red; green on four shas of 30 December. One cause, and most likely the test's:** every teacher is met, but the row to ask for a lesson is not on the first page (`"met": true, "row": ""`). In the new menu `teach:` stands in the group "lessons", order 10 of the questions, so it is reached by a further row; test_talk_menu MU5 checks that a lesson can still be reached and is green. The test looks on the first page alone and has to go by the new way. Until it does, nobody checks price, hours, once a day and the friend's half on this branch.

test_sk_schools_live and test_w_saved_for_live had not begun and run on 7aeca291 (claude/prod-people-p4-menu2, 1231_234431_people-menu8-p4).
sk_schools_live and w_saved_for_live had not begun and go to ea6e93cc too.
Moved on to 85bc8f0f (0101_002002_people-menu12-p4), not begun before.

test_w_saved_for_live: superseded by 0101_003809_people-menu14-p4 (5686cd1d), run there by GT6.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_menu | 2acc5f7c | pass | 443 | 5.7 | 0 |
| test_martas_room | 5ac03a81 | pass | 167 | 6.2 | 0 |
| test_save_roundtrip | 6b2a4c5a | **NOT RUN** | 0 |  | 0 |
| test_ws3_dialogue_s09 | 601c9d04 | pass | 46 | 3.3 | 0 |
| test_z_e_rule | 601c9d04 | pass | 345 | 5.2 | 0 |
| test_inn_town | 6b2a4c5a | **FAIL** rc=1 | 175 | 6.0 | 0 |
| test_n_known_e2e | 6b2a4c5a | **FAIL** rc=1 | 437 | 5.6 | 0 |
| test_n_rv_words_e2e | 6b2a4c5a | **FAIL** rc=2 | 367 | 5.0 | 0 |
| test_fallen_ruler_told | 6b2a4c5a | **FAIL** rc=1 | 213 | 5.1 | 0 |
| test_town_voices_live | c91375b2 | **FAIL** rc=1 | 716 | 5.7 | 0 |
| test_sk_teachers_live | c91375b2 | **FAIL** rc=1 | 440 | 5.4 | 0 |
| test_sk_schools_live | 85bc8f0f | pass | 247 | 5.3 | 0 |

**test_save_roundtrip** @ 6b2a4c5a (rc=-2, 0 s)
```
no such suite on this commit
```

**test_inn_town** @ 6b2a4c5a (rc=1, 175 s)
```
CHECK FAIL IT2 no other town and no other lord [[], false, true, "New in town? Then you\'ve not been told what anything costs. Come here first. / Bloody hell, I\'ll save you asking. A chief who loses a fight isn\'t chief. It keeps them honest. / ...Seven. Always seven. / I\'m an innkeeper. / I\'m just ordinary. Painfully ordinary. / I get up earlier than I need to. That\'s how badly I want a cellar that stays dry. / We follow Yvain of Rosemar. There\'s no paper about it. / Long live Yvain of Rosemar! Free ale on their name day. Gods, I love them. / They look twice at anyone who mutters. Don\'t
CHECK ok   IT7 0 SCRIPT ERROR []
TEST inn_town FAIL (8 checks, 1 failed)
```

**test_n_known_e2e** @ 6b2a4c5a (rc=1, 437 s)
```
  [FAIL] KN4 :: of 5 neighbours asked the same day 0 have heard, no two in the same words -- []
  [FAIL] KN1 :: nor after F5 and F9 -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN2 :: after F5 and F9 the same one knows him -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN3 :: a house of Beloias burns, and the same day most of the 3 asked who have no trouble of their own speak of it, each in other words -- ["I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask."]
```

test_n_known_e2e @ 6b2a4c5a, lines asked for:
```
  [PASS] KN4 :: the pond has beaten him and Osric Wade had him out -- at (-54.2, 0.0, 25.8), { "outcome": &"rescued", "victor": &"water", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Osric Wade saw you go under and had you out with a boathook. He would 
SAYS ser_aldric | You walk like somebody who slept in a ditch. I've done it. It was a good ditch. / I mean to surprise the watch. Somebody has to warn them.
SAYS children_0 | I'm hiding. Don't look at me. / You came by the road, then. I'd fear the ditch before the wolf. The ditch has had four of us.
SAYS marta_quillfeather | Hold on — I know your face well enough. You still owe me a hundred and twenty coppers from last we met, and I mean to collect.
SAYS children_1 | Have you got a dog? You could have a dog. / Before you hear it wrong. My cousin went to see the capital. He writes that he's nearly there. That was in spring, friend.
SAYS wendel_marsh | Don't mind me, I'm only thinking. / You can walk faster than I can. Would you carry something for me?
  [FAIL] KN4 :: of 5 neighbours asked the same day 0 have heard, no two in the same words -- []
SAYS Dagna of Selostead | [remember] You again, and welcome. I'd get up, but I drank your health and it went to my knees.
  [PASS] KN1 :: the same evening, one he stood a drink does not greet a stranger -- [["remember", "You again, and welcome. I\'d get up, but I drank your health and it went to my knees."]]
SAYS Dagna of Selostead | [news] They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds.
  [FAIL] KN1 :: nor after F5 and F9 -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
SAYS Mila Applewhite | [news] There were ten left below at Karrow Deep when they shut the gate. The tally says so. Nobody in Belabrook likes to be asked about the tally.
  [PASS] KN2 :: one he has never met speaks to him as to a stranger -- settlement_hamlet_1_p57
SAYS Mila Applewhite | [news] They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds.
  [FAIL] KN2 :: after F5 and F9 the same one knows him -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
SAYS Gudrid Ormling | [greet] You're new here, or I'm going blind. / [news] They say Collier Earth, by Beloias, is a beast's nest, a hold, and a fair fight for one who knows a blade.
SAYS Vigmund Steinung | [news] By order of Ivo of Osuias, for the fire: nobody is to be out of doors in Beloias from 21:00 until 06:00. The curfew stands for 4 nights and ends at 06:00 on day 24 of Ciderfall. Whoever has work or rank to show may pass; anybody else pays the watch.
SAYS Toki Sigling | [deed] "My youngest ate the heel of a new loaf and talked to the wall until morning. The wall answered, too, if you ask the child. Emeric took the bread out of my hand and barred the door, and not a word since. But I don't sleep now. Two nights running there was a handcart, going out by the school of stumps."
SAYS Emeric of Ithoven | [deed] "It's shut because I shut it. The rye's resting. Rye does that." Emeric doesn't look at the sacks by the door. "The harvest was good, stranger. You may tell that to anybody who asks."
SAYS Leofric of Galarmund | [greet] I thought you'd come about the roof. / [news] Thanks to all who came to the feast.
SAYS Gudrid Ormling | [news] Fire in town. All hands to the well.
SAYS Katla of Rosiawyn | [greet] We don't bite. Well, the geese do. / [news] Nobody asks the hedge-witch for her paper any more. She says she never had one.
SAYS Ragnkel Einung | [greet] You're standing where I was going to stand. / [place] I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask.
SAYS Aldric of Elaestead | [place] I lay them on the counter and say nothing. That is all. They were sealed in Evebrook, and every shopkeeper from here to there knows the seal.
  [FAIL] KN3 :: a house of Beloias burns, and the same day most of the 3 asked who have no trouble of their own speak of it, each in other words -- ["I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask."]
```

**test_n_rv_words_e2e** @ 6b2a4c5a (rc=2, 367 s)
```
  [FAIL] GOSSIP :: after the intro the gossip comes: a line about a real person of the town (bounded) -- 1 lines, names ''
  [FAIL] GOSSIP :: the menu goes on: others to ask about, a way back to the topics, Farewell (not only Court and Farewell) -- ["topic:rumours", "matters:claim", "topic:people", "topic:self", "topic:smalltalk", "weather:ask", "topic:ruler", "topic:town", "raised:ask", "attitude:charm", "attitude:bribe", "attitude:threaten", "farewell"]
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_fallen_ruler_told** @ 6b2a4c5a (rc=1, 213 s)
```
CHECK FAIL FR02 somebody brings it up unasked [0, 10, ""]
CHECK FAIL FR03 asked for news, a person tells it by name 10
CHECK FAIL FR05 F5, F9: the same memory [[{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "what": "fallen", "line": "fallen", "days": 318, "ago": "last year", "event": 648518346341390880, "realm": "the Principality of Uliador", "ruler": "", "old_ruler": "Delia of Yrenfell", "conqueror": "the Empire of Osuric", "home": false }], [{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648
TEST fallen_ruler_told FAIL (6 checks, 3 failed)
```

**test_town_voices_live** @ c91375b2 (rc=1, 716 s)
```
FAIL TV1 in 3 places each says a thing of their own, once a day  [["Draunbrook day 0: Sigurd of Morormund: ", "Draunbrook day 0: Ceita Balross: ", "Draunbrook day 0: Fingal Achdhu: ", "Draunbrook day 0: Petra of Kelaemund: ", "Draunbrook day 0: Torquil Kinmore: "]]
FAIL TV2 one in three names something one can go and see  [["Draunbrook day 0: 2 of 20", "Draunbrook day 1: 1 of 20", "Ithenholt day 0: 3 of 20", "Ithenholt day 1: 4 of 20", "Fenothas day 0: 3 of 20", "Fenothas day 1: 6 of 20"]]
FAIL TV4 after F5 and F9 they still have something to say  [0]
TOWN VOICES: 3 FAILED
SUMMARY 7/10
```

**test_sk_teachers_live** @ c91375b2 (rc=1, 440 s)
```
FAIL TL1 the smith is met on foot, asked by a row in his talk, and teaches for coin and two hours  [[{ "met": true, "row": "", "card": false, "at": 947 }, {  }, "[]", 500, 10, 0, ""]]
FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "", "card": false, "at": 947 }, true, "", { "met": true, "row": "", "card": false, "at": 952 }, false, "full", { "met": true, "row": "", "card": false, "at": 488 }, false]]
FAIL TL3 one he dislikes is sent away in words, a friend pays half  [{ "hated": { "body": "", "learn": {  }, "facts": "[]", "clicked": false }, "friend": { "body": "", "learn": {  }, "facts": "[]", "clicked": false } }]
FAIL TL4 nor one the watch is asking after
FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["smithing", { "met": true, "row": "", "card": false, "at": 672 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["trade", { "met": true, "row": "", "card": false, "at": 965 }, "\"Clean hands, then clean cloth, then the clever part. Most who die of a cut die of skipping to the clever part.\""], ["charm", { "met": true, "row": "", "card": false, "at": 972 }, "\"Clean hands, then clean clot
```
