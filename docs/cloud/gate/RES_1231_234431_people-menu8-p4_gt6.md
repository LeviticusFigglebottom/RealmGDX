# Result 1231_234431_people-menu8-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/prod-people-p4-menu2 @ 7aeca291; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 4 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

taken by GT6: suites test_valley_memory_journey, 23:45 UTC. **What is not named here is free.**

Besides, not asked for: test_n_known_e2e, test_fallen_ruler_told and test_town_voices_live, the three that showed the silent towns on 6b2a4c5a and c91375b2 (RES_1231_192004_people-menu2-p4_gt6). This commit gives what people remember of the day a rank of its own (`memory`, 9).

**test_valley_memory_journey on 7aeca291: 10 of 11, MJ3 red alone**: "Find the year in the Chronicle" does not open the book at the leaf where the same event stands under its year. MJ7 and MJ8, where the townspeople speak of the place, are green with the new menu.
**MJ3 is old and no branch's of tonight:** the same row on 9ea60e94 (25 December), 6cde8006 and e7710a3f; from the carved stone the book opens at another year than the stone's event. A player sees it.
**MJ8 ("the next day it is put right without him, and the town speaks") was red on c91375b2 (GT10, 1231_224201) and is green here:** the rank of `memory` works for this case.

**test_n_known_e2e on 7aeca291: 3 of 7, the same four red as on 6b2a4c5a (KN1, KN2, KN3, KN4).** The new rank `memory` (9) is not reached by these lines: who speaks of the fire is still sent as `place` ("I was on the roof with a wet sack", "I lay them on the counter ..."), rank 70 and among the `everyday` kinds that are not kept, and of his near-drowning none of five says a word. The SAYS lines stand whole below. Sending what befell him or a house that day as `memory` too, as the carved stone's case does (MJ8, green), should bring both back.
KN1 and KN2 ask for a second greeting on the same day, which the menu does not want: the test's.
Where: `game/world/settlement/settlement_talk.gd:319` appends the line of the voices (voices.json, the fire is line 976) with `"kind": "place"` whatever it is about; valley_hamlets.gd:588 and 620 do the same for the hamlets. A line that tells of something of that day would take `memory` there.

**test_fallen_ruler_told on 7aeca291: FR02, FR03 and FR05 red, as on 6b2a4c5a.** Nobody of those greeted brings up the ruler who died a month ago, and asked for news nobody tells it. `_tell_fate` in dialogue_service.gd still marks it told while the line is being made (the likely cause written in RES_1231_192004_people-menu2-p4_gt6; read, not tried).

test_town_voices_live had not begun here and runs on ea6e93cc (0101_000127_people-menu9-p4).

**CORRECTION, 1 January 00:06 UTC: `mark_told` in `_tell_fate` is NOT the cause.** Tried in a copy of this tree with line 758 taken out (row "TRIAL_not_marked_told"): FR02, FR03 and FR05 are red just the same, nobody of ten tells it. Please do not change that line on my word. What is left and not tried: whether the row `topic:rumours` stands on the page the test looks at, and whether the line is made at all or dropped by rank.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_memory_journey [--fixed-fps 60] | 7aeca291 | **FAIL** rc=1 | 409 | 5.3 | 0 |
| test_n_known_e2e | 7aeca291 | **FAIL** rc=1 | 440 | 5.5 | 0 |
| test_fallen_ruler_told | 7aeca291 | **FAIL** rc=1 | 189 | 5.1 | 0 |
| test_fallen_ruler_told (TRIAL_not_marked_told) | 7aeca291 | **FAIL** rc=1 | 156 | 5.2 | 0 |

**test_valley_memory_journey [--fixed-fps 60]** @ 7aeca291 (rc=1, 409 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```

**test_n_known_e2e** @ 7aeca291 (rc=1, 440 s)
```
  [FAIL] KN4 :: of 5 neighbours asked the same day 0 have heard, no two in the same words -- []
  [FAIL] KN1 :: nor after F5 and F9 -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN2 :: after F5 and F9 the same one knows him -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
  [FAIL] KN3 :: a house of Beloias burns, and the same day most of the 4 asked who have no trouble of their own speak of it, each in other words -- ["I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask."]
```

test_n_known_e2e @ 7aeca291, lines asked for:
```
  [PASS] KN4 :: the pond has beaten him and Osric Wade had him out -- at (-54.2, 0.0, 25.8), { "outcome": &"rescued", "victor": &"water", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Osric Wade saw you go under and had you out with a boathook. He would 
SAYS ser_aldric | You walk like somebody who slept in a ditch. I've done it. It was a good ditch. / I mean to surprise the watch. Somebody has to warn them.
SAYS children_0 | I'm hiding. Don't look at me. / *Whistles a jig*
SAYS marta_quillfeather | Hold on, I know your face. You owe Sigurd money, and you owe me too. A hundred and twenty coppers.
SAYS children_1 | Have you got a dog? You could have a dog. / Is it getting dark? It's getting dark.
SAYS wendel_marsh | Don't mind me, I'm only thinking. / You can walk faster than I can. Would you carry something for me?
  [FAIL] KN4 :: of 5 neighbours asked the same day 0 have heard, no two in the same words -- []
SAYS Dagna of Selostead | [remember] You again, and welcome. I'd get up, but I drank your health and it went to my knees.
  [PASS] KN1 :: the same evening, one he stood a drink does not greet a stranger -- [["remember", "You again, and welcome. I\'d get up, but I drank your health and it went to my knees."]]
SAYS Dagna of Selostead | [news] They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds.
  [FAIL] KN1 :: nor after F5 and F9 -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
SAYS Mila Applewhite | [news] You can hear it on still nights near Belabrook: one hammer, very slow. My grandfather heard it too, and it was one hammer then.
  [PASS] KN2 :: one he has never met speaks to him as to a stranger -- settlement_hamlet_1_p57
SAYS Mila Applewhite | [news] They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds.
  [FAIL] KN2 :: after F5 and F9 the same one knows him -- [["news", "They say the Unhallowed Gall of Belabrook is a blight heart, a hold, and a fair fight for one who knows a blade. Old hands take a mace or a hammer there: what walks below breaks sooner than it bleeds."]]
SAYS Thrandkel Einung | [greet] You're standing where I was going to stand. / [news] They say Collier Earth, by Beloias, is a beast's nest, a hold, and a fair fight for one who knows a blade.
SAYS Vigmund Steinung | [news] By order of Ivo of Osuias, for the fire: nobody is to be out of doors in Beloias from 21:00 until 06:00. The curfew stands for 4 nights and ends at 06:00 on day 24 of Ciderfall. Whoever has work or rank to show may pass; anybody else pays the watch.
SAYS Toki Sigling | [deed] "My youngest ate the heel of a new loaf and talked to the wall until morning. The wall answered, too, if you ask the child. Emeric took the bread out of my hand and barred the door, and not a word since. But I don't sleep now. Two nights running there was a handcart, going out by the school of stumps."
SAYS Emeric of Ithoven | [deed] "It's shut because I shut it. The rye's resting. Rye does that." Emeric doesn't look at the sacks by the door. "The harvest was good, stranger. You may tell that to anybody who asks."
SAYS Leofric of Galarmund | [greet] I thought you'd come about the roof. / [news] Thanks to all who came to the feast.
SAYS Gudrid Ormling | [greet] Are you lost, or do you always stand like that? / [news] Fire in town. All hands to the well.
SAYS Katla of Rosiawyn | [greet] We don't bite. Well, the geese do. / [news] Nobody asks the hedge-witch for her paper any more. She says she never had one.
SAYS Ragnkel Einung | [greet] Mind the step. There isn't one, but everybody trips there. / [place] I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask.
SAYS Aldric of Elaestead | [place] I lay them on the counter and say nothing. That is all. They were sealed in Evebrook, and every shopkeeper from here to there knows the seal.
  [FAIL] KN3 :: a house of Beloias burns, and the same day most of the 4 asked who have no trouble of their own speak of it, each in other words -- ["I was on the roof with a wet sack. Me! Thrandkel saw it, you can ask."]
```

**test_fallen_ruler_told** @ 7aeca291 (rc=1, 189 s)
```
CHECK FAIL FR02 somebody brings it up unasked [0, 10, ""]
CHECK FAIL FR03 asked for news, a person tells it by name 10
CHECK FAIL FR05 F5, F9: the same memory [[{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "what": "fallen", "line": "fallen", "days": 318, "ago": "last year", "event": 648518346341390880, "realm": "the Principality of Uliador", "ruler": "", "old_ruler": "Delia of Yrenfell", "conqueror": "the Empire of Osuric", "home": false }], [{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648
TEST fallen_ruler_told FAIL (6 checks, 3 failed)
```

**test_fallen_ruler_told (TRIAL_not_marked_told)** @ 7aeca291 (rc=1, 156 s)
```
CHECK FAIL FR02 somebody brings it up unasked [0, 10, ""]
CHECK FAIL FR03 asked for news, a person tells it by name 10
CHECK FAIL FR05 F5, F9: the same memory [[{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "what": "fallen", "line": "fallen", "days": 318, "ago": "last year", "event": 648518346341390880, "realm": "the Principality of Uliador", "ruler": "", "old_ruler": "Delia of Yrenfell", "conqueror": "the Empire of Osuric", "home": false }], [{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648
TEST fallen_ruler_told FAIL (6 checks, 3 failed)
```

test_fallen_ruler_told (TRIAL_not_marked_told) @ 7aeca291, lines asked for:
```
CHECK ok   FR06 which are told, the town's own first [9, 4, 6]
CHECK ok   FR06 every line has its names and its time []
CHECK ok   FR01 notables of the realm remember it a month later [{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "event": 648518346341391856, "tick": 59667361, "days": 40, "what": "heir", "how": "died", "place": 216172782113783817, "here": true, "realm": 360287970189639681, "realm_name": "the Empire of Osuric", "ruler": 72057594037928264, "ruler_name": "Petra of Ashomere", "ruler_is_player": false, "old_ruler": 119637593540173625, "old_ruler_name": "Odo of Selothas", "conqueror": 0, "conqueror_name": "", "holders": 14, "holders_here": 14 }]
CHECK FAIL FR02 somebody brings it up unasked [0, 10, ""]
CHECK FAIL FR03 asked for news, a person tells it by name 10
CHECK FAIL FR05 F5, F9: the same memory [[{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "what": "fallen", "line": "fallen", "days": 318, "ago": "last year", "event": 648518346341390880, "realm": "the Principality of Uliador", "ruler": "", "old_ruler": "Delia of Yrenfell", "conqueror": "the Empire of Osuric", "home": false }], [{ "what": "heir", "line": "heir.died", "days": 40, "ago": "a month ago", "event": 648518346341391856, "realm": "the Empire of Osuric", "ruler": "Petra of Ashomere", "old_ruler": "Odo of Selothas", "conqueror": "", "home": true }, { "what": "fallen", "line": "fallen", "days": 318, "ago": "last year", "event": 648518346341390880, "realm": "the Principality of Uliador", "ruler": "", "old_ruler": "Delia of Yrenfell", "conqueror": "the Empire of Osuric", "home": false }], 0]
```
