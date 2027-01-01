# Result 0101_094651_sk-after-c_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-sk-after @ 64174805; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **20 pass, 13 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 5

taken by GT6: suites test_falls_rim, test_falls_footing, test_cloak_rider, test_roll_cloak, test_gear_on_back, test_told_in_play, test_place_moments_stage, test_every_store_read_back, and since 10:35 UTC test_hall_sounds, test_siege_town, test_siege_task, test_envoy_bearer, test_war_recall, test_work_free, test_stairs_walked, 09:49 UTC. **What is not named here is free.**

**test_told_in_play on 64174805: 15 of 16, one row red: TP5, "he stands under ground: -1".** Everything above ground is heard (TP1 to TP4, the arrows 8 of 8 near and far, TP9 planted). He goes in at the mouth, and 30 frames later he is not below yet, so the bell, the molten floor and the held bow are not asked at all. `SettlementEntrances.enter` goes through `SiteDescent.go`, whose card holds the door until the level is built; whether he comes down a little later, or never, a copy that waits says here next (row "waits_for_the_level").

**The copy that waits is green, all rows: he does come down, 1364 frames after the 30 the test gives him.** Then the bell, the molten floor and the held bow are heard as they should. So the join is right and TP5 is the test's: it goes on by a count of frames, and how long the card holds the door hangs on how fast the level is built beside other work (here two games on four cores). Cure: wait until `site_dungeon_slot_here()` is the slot, with a cap, instead of `_frames(30)`.

**test_siege_town on 64174805: 17 green, 3 red. NEW since the last runs on the hub (green on 9 commits, the last of 29 December); whether it is this join's or Z's tip's is asked next on f6866677, the commit of cloud-z-p4 under this join (row "without_the_23_lanes").**
- MESSENGER (two rows): no runner from the host finds the ruler. Battle, siege and "word_left" all fall on the same tick (@1200), "after 0 nights": their host rings the town in the moment the battle is lost, so nobody gets in and the word comes over the wall. The runner's state is "leaving", his place (inf, inf, inf).
- RING: the besieger's own envoy is not let in and not heard: he sets out 0 m off, from (inf, inf, inf), no state, no prompt, no card, "terms" still pending.

**test_war_recall on 64174805: 7 green, 3 red, new since 29 December as well.** The war is declared, the host musters, the journal has it; but within four hours after it no card of the envoys comes ("before the war is certain a card names each neighbour that will answer": named 0, no card text), and so there is nothing to call the heralds back with: the war stays. Asked on f6866677 too.

**test_war_recall is GREEN on f6866677, the commit under the join (229 s; the card names two neighbours, the heralds are called back): so its three reds are THIS JOIN'S.** Which of the lanes in it is looked for now.

**THE CAUSE of test_war_recall, measured on both commits (11:18 UTC): a ruler wakes at first light now, and the war he declares marches the same morning.** Lane X's `ValleyOwnLife.wake_hour` ("a life taken over wakes at first light") is in this join; the journey of a life taken over begins about 06:30, where it began at 15:00.

| | declared | the hosts march (`war_march_tick`, the next 08:00) | what came |
|---|---|---|---|
| f6866677 | 15:01 | 16 hours 59 minutes later | waited one hour: the envoys' card, two neighbours |
| 64174805 | 06:31 | **1 hour 29 minutes later** | waited to 07:00: too early (45 minutes must go by); to 08:00: too late; no card, ever |

`valley_war_campaign.gd:623` tells of the envoys only from 45 minutes after the declaration until the march: between 07:16 and 08:00 here. Who waits by the hour at the inn steps over those 44 minutes. The two neighbours do stand ready in both (`answer` has 2, after the march 0); nothing else holds the card, no page is open, the queue is empty.
**A player meets it too, not only the test:** whoever takes over a ruler's life and declares war in his first hour is never told who will stand beside the enemy, and loses the one chance to call the heralds back. For X and W to settle: a war declared so shortly before the march marches on the morning after (chronicle, `war_march_tick`), or the envoys are told at the latest when the clock passes them by.
**test_siege_town very likely the same** (declared@391 is 06:31; the battle, the siege and the word over the wall all fall on 20:00 of the same day, so no runner has time to come): its run on f6866677 follows.

**test_siege_town is GREEN on f6866677 (502 s), so its three reds are this join's as well.** There the ruler wakes in the afternoon, a runner comes with the word of the battle, their host rings the town after one night, and their envoy sets out 46 m off and is heard. On 64174805 battle, siege and the word over the wall fall on one tick, and the envoy sets out 0 m off. It fits the early waking (declared 06:31, the same day's march), but that link is read from the times, not tried: to prove it, begin this journey at 15:00 (`start_hour`).
**test_stairs_walked green on 64174805. This list is complete: 12 suites green, three red (told_in_play by the test, war_recall and siege_town by the join).**


**PROVED for test_war_recall, 11:51 UTC: on 64174805 with one line changed (`ValleyOwnLife.wake_hour` gives back `other`, so he wakes at 15:00 as before) the suite is green whole.** Nothing else in the join is at fault there. test_siege_town with the same line follows.

**test_siege_town, 12:50 UTC: the early waking is NOT its whole cause; I had written "very likely the same".** With `wake_hour` put back (he wakes at 15:00) the days fall as on the base again (battle @780 the next day, the siege after one night, their envoy sets out 42 m off), and still the same three rows are red: for 90 seconds no messenger has set out to him (state ''), and the envoy is on his way ("coming") when the test's time is up. Both waits run by the wall clock, and this tree needs about twice the time of its base for the same suite (1063 s against 502 s, a game beside each), so they may only be late. A copy that waits four times as long and counts frames runs on both trees next.

**13:05 UTC, THE SECOND CAUSE of test_siege_town, and it weighs more than the test: on this join the game runs TEN TIMES SLOWER there.** The same copy on both trees, the ruler in the Flagon's hall on the second day of his war, 13:00, nothing open, both with a game beside:

| | 600 frames take | the messenger |
|---|---|---|
| f6866677 (the base) | 9.2 s | sets out at once, stands before him after 940 frames |
| 64174805 (the join) | **89.2 s, and 94.5 s for the next 600** | has not set out after 1200 frames and 184 s |

A frame of 150 ms and more, headless, with nothing drawn. Where it goes is looked for now.

**13:56 UTC, WHERE THE TIME GOES, by Godot's own script profiler (44 frames in the slow hall, 19.9 of some 21 s of script): one path, `TalkFirst.tick`.**
```
ResidentTalk._process > TalkFirst.tick > TalkScenes.first_keys      363 ms each time it is asked
  > first_words > _said > _filled / _holds > _fact
    > ValleyOwnLife.talk_fact > said > OwnLifeFacts.rows            78 ms each, four times a look
      > TownReasons.rows                                            75 ms each: reads the Chronicle's events back and writes the town's reasons anew
```
`TalkFirst` looks round every few tenths of a second for who would speak first. Since X's own life somebody always would, until he has been heard, and to know his first sentence (`first_words`) the whole of what presses in the town is worked out anew, four times for one look, and thrown away. It begins when he has stood quiet for a moment (`QUIET_S`), which is why the first 30 to 45 frames are quick. On the base no scene of that kind exists, so `first_keys` costs nothing there.
**What a player has of it:** whoever takes over such a life and stands still before he has heard the one who comes to him gets a hitch of a third of a second, several times a second. Measured headless on this machine; the events of an older world are more, so there it is dearer.
**Cure, for X (or PEOPLE):** keep `OwnLifeFacts.rows` for the minute of the Chronicle it was asked in (slot, group, town, tick), or ask in `first_keys` only whether the scene is due and not for its words. The first is put into my copy and runs next, the siege suite with it.
(Looked at and innocent: the barrow's traps, the walkers of `realm_arrivals_view.gd`, every node by itself.)

**14:04 UTC, the first cure tried: `OwnLifeFacts.rows` kept for the Chronicle's minute brings the frame in that hall from 150 to 300 ms down to 40 to 60; the base has 13. Right, but not enough.** The siege's messenger sets out now and still comes too late. What is left in one look of `first_keys` is the life's own matter (`ValleyOwnLife._matter` > `ValleyQuestBoard.notices`, 43 ms) and `TalkScenes._rows` (24 ms). So the look itself wants to be cheaper: `first_keys` kept for the minute and until a scene changes. That is tried next. On SK's new 070e4a28 `own_life_facts.gd` and `talk_first.gd` are the same and `talk_scenes.gd` has changed in how a page is said (`_enter`, `_said`, `_page`, `_lines`), not in `first_keys` or `first_words`, so it should be as slow there (read, not measured).

**14:07 UTC, PROVED: with both kept the hall is as quick as on the base.** The same 240 frames on 64174805, headless, a game beside:

| | ms a frame |
|---|---|
| as it is | 84 to 260 |
| `OwnLifeFacts.rows` kept for the Chronicle's minute | 38 to 88 |
| and `TalkScenes.first_keys` kept for the minute and until a scene of his changes | **12 to 25** |
| the base f6866677 | 13 |

What stands in my copy for the second (key: slot, `chronicle.get_tick()`, `hash(_of(slot))`; asked anew when it differs):
```
func first_keys(slot: int) -> Dictionary:
	var at := "%d|%d|%d" % [slot, tick, hash(_of(slot))]
	if at != _keys_at:
		_keys_at = at
		_keys = _first_keys_now(slot)
	return _keys
```
It is a trial, not a finished cure: whose word is due by something that changes within the minute, apart from the scenes, would be called a minute of the Chronicle later. test_siege_town with both runs now.

**14:14 UTC, PROVED for test_siege_town: with the two kept and `wake_hour` put back its three rows are green on 64174805** (the messenger found him and is heard, the envoy sets out 46 m off and is heard). So the join's two war suites hung on exactly two things: a ruler who wakes at 06:30 (war_recall, and the first of siege_town) and the slow look for who would speak first (the rest of siege_town). The suite is still running to its end.


**The siege suite with both cures ran to its end: rc 0 626 s, 20 green, 0 red.** And on your new 070e4a28 test_war_recall is green as it stands (0101_135755_sk-after-i).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_falls_rim | 64174805 | pass | 120 | 4.9 | 0 |
| test_falls_footing [--fixed-fps 60] | 64174805 | pass | 694 | 5.6 | 0 |
| test_cloak_rider [--fixed-fps 60] | 64174805 | pass | 38 | 3.7 | 0 |
| test_roll_cloak | 64174805 | pass | 58 | 3.9 | 0 |
| test_gear_on_back [--fixed-fps 60] | 64174805 | pass | 54 | 3.9 | 0 |
| test_told_in_play | 64174805 | **FAIL** rc=1 | 165 | 5.6 | 0 |
| test_place_moments_stage | 64174805 | pass | 676 | 4.0 | 0 |
| test_every_store_read_back | 64174805 | pass | 458 | 5.6 | 0 |
| test_told_in_play_gt6copy (waits_for_the_level) | 64174805 | pass | 221 | 5.9 | 0 |
| test_hall_sounds | 64174805 | pass | 177 | 5.2 | 0 |
| test_siege_town | 64174805 | **FAIL** rc=1 | 1063 | 5.7 | 0 |
| test_siege_task | 64174805 | pass | 40 | 3.7 | 0 |
| test_envoy_bearer | 64174805 | pass | 52 | 3.7 | 0 |
| test_war_recall | 64174805 | **FAIL** rc=1 | 307 | 5.0 | 0 |
| test_work_free [--fixed-fps 60] | 64174805 | pass | 646 | 5.5 | 0 |
| test_stairs_walked [--fixed-fps 60] | 64174805 | pass | 347 | 7.2 | 0 |
| test_siege_town (without_the_23_lanes) | f6866677 | pass | 502 | 5.6 | 0 |
| test_war_recall (without_the_23_lanes) | f6866677 | pass | 229 | 4.5 | 0 |
| test_gt6_recall (what_holds_the_card) | 64174805 | **FAIL** rc=1 | 375 | 5.1 | 0 |
| test_gt6_recall (what_holds_the_card) | f6866677 | pass | 223 | 4.5 | 0 |
| test_siege_town (he_wakes_at_15_again) | 64174805 | **FAIL** rc=1 | 1202 | 5.7 | 0 |
| test_war_recall (he_wakes_at_15_again) | 64174805 | pass | 313 | 4.8 | 0 |
| test_gt6_siege (waits_longer_15h) | 64174805 | **FAIL** rc=-15 | 1655 | 5.6 | 0 |
| test_gt6_siege (waits_longer_15h) | f6866677 | pass | 540 | 5.5 | 0 |
| test_gt6_cost (where_the_time_goes) | 64174805 | **FAIL** rc=-6 | 710 | 5.6 | 1 |
| test_gt6_cost (where_the_time_goes) | f6866677 | pass | 257 | 4.9 | 0 |
| test_gt6_cost2 (by_kinds_of_node) | 64174805 | **FAIL** rc=-9 | 664 | 5.7 | 0 |
| test_gt6_cost3 (inside_the_traps) | 64174805 | **FAIL** rc=-9 | 496 | 5.4 | 0 |
| test_gt6_cost4 (godots_own_profiler) | 64174805 | **FAIL** rc=137 | 760 | 5.7 | 0 |
| test_siege_town (15h_and_the_facts_kept) | 64174805 | **FAIL** rc=-15 | 492 | 5.6 | 0 |
| test_gt6_cost4 (with_the_facts_kept) | 64174805 | **FAIL** rc=-9 | 313 | 5.1 | 0 |
| test_gt6_cost4 (and_the_keys_kept) | 64174805 | **FAIL** rc=-9 | 277 | 4.9 | 0 |
| test_siege_town (15h_facts_and_keys_kept) | 64174805 | pass | 626 | 5.7 | 0 |

**test_told_in_play** @ 64174805 (rc=1, 165 s)
```
  [FAIL] TP5 he stands under ground: -1
SUMMARY: 15/16 PASS, 1 FAIL
```

test_told_in_play_gt6copy (waits_for_the_level) @ 64174805, lines asked for:
```
GT6COPY under ground after 30 + 1364 frames: slot 1
```

**test_siege_town** @ 64174805 (rc=1, 1063 s)
```
FAIL [TOWN] MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle  (prompt '', from (inf, inf, inf), state 'leaving',  | told ["declared@391", "battle@1200", "siege@1200", "word_left@1200"], word {  })
FAIL [TOWN] MESSENGER: heard once; then the board has it  ([])
FAIL [RING] the besieger's own envoy is let in, and is heard  (prompt '', set out 0 m off, alone true, opened by itself false, card '', state '', pending ["terms"]; from (inf, inf, inf), their camp (76.5, 1.985026, -22.5))
```

**test_war_recall** @ 64174805 (rc=1, 307 s)
```
FAIL [RECALL] ENVOYS: before the war is certain a card names each neighbour that will answer, with its men  (named 0; )
FAIL [RECALL] the heralds are called back: no war, and the crown's standing pays  (wars 1, legitimacy 0.304 -> 0.304)
FAIL [RECALL] and it is closed there when there is peace
```

**test_gt6_recall (what_holds_the_card)** @ 64174805 (rc=1, 375 s)
```
FAIL [RECALL] ENVOYS: before the war is certain a card names each neighbour that will answer, with its men  (named 0; )
FAIL [RECALL] the heralds are called back: no war, and the crown's standing pays  (wars 1, legitimacy 0.304 -> 0.304)
FAIL [RECALL] and it is closed there when there is peace
```

test_gt6_recall (what_holds_the_card) @ 64174805, lines asked for:
```
GT6 before hour 0 | tick 391 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived true | prompt '[@interact] Study the map table: the band, decrees and plots' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 0 (true) frame 0 | tick 420 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 0 (true) frame 30 | tick 420 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 0 (true) frame 89 | tick 420 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 before hour 1 | tick 420 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 1 (true) frame 0 | tick 480 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 1 (true) frame 30 | tick 480 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 1 (true) frame 89 | tick 480 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 before hour 2 | tick 480 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 2 (true) frame 0 | tick 540 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 2 (true) frame 30 | tick 540 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 2 (true) frame 89 | tick 540 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 before hour 3 | tick 540 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 3 (true) frame 0 | tick 600 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 3 (true) frame 30 | tick 600 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 3 (true) frame 89 | tick 600 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [0] told ["told", "cost0", "march", "cards", "word", "reign"]
```

test_gt6_recall (what_holds_the_card) @ f6866677, lines asked for:
```
GT6 before hour 0 | tick 901 | busy false modal false [pause false overlay false station false road false wild false orch false exch false asking false on_road false anvil false] | queue [] | brings [] | arrived true | prompt '[@interact] Study the map table: the band, decrees and plots' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 hour 0 (true) frame 0 | tick 960 | busy true modal true [pause false overlay false station false road false wild false orch true exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
GT6 before hour 1 | tick 960 | busy true modal true [pause false overlay false station false road false wild false orch true exch false asking false on_road false anvil false] | queue [] | brings [] | arrived false | prompt '[@interact] Ask for a bed for the night' | answer [2] told ["told", "cost0", "march", "cards", "word", "reign"]
```

**test_siege_town (he_wakes_at_15_again)** @ 64174805 (rc=1, 1202 s)
```
FAIL [TOWN] MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle  (prompt '', from (inf, inf, inf), state '', The Sunken Flagon /  / Leave /  / The rooms are made up for the night and let from 18:00. It is 13:34. You can sit in the common room, or wait anywhere with the rest key. / Time / 13:34 / Your purse / 3997 /  /  / 1. Sit an hour in the common room / 2. Sit in  | told ["declared@901", "marched@480", "warning@540", "battle@780"], word { "text": "News of the battle: the host of the Principality of Fenothas was beaten by the Empire of Bramaemere. Ours now 0
FAIL [TOWN] MESSENGER: heard once; then the board has it  ([])
FAIL [RING] the besieger's own envoy is let in, and is heard  (prompt '', set out 42 m off, alone true, opened by itself false, card '', state 'coming', pending ["terms"]; from (-16.11003, 2.004804, -63.30039), their camp (76.5, 1.985026, -22.5))
```

**test_gt6_siege (waits_longer_15h)** @ 64174805 (rc=-15, 1655 s)
```
FAIL [TOWN] MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle  (prompt '', from (-53.03956, 1.448027, 10.81168), state 'coming', The Sunken Flagon /  / Leave /  / The rooms are made up for the night and let from 18:00. It is 14:17. You can sit in the common room, or wait anywhere with the rest key. / Time / 14:17 / Your purse / 3997 /  /  / 1. Sit an hour in the common room / 2. Sit in  | told ["declared@901", "marched@480", "warning@540", "battle@780"], word { "text": "News of the battle: the host of the Principality of Fenothas was beaten by the Empire of 
FAIL [TOWN] MESSENGER: heard once; then the board has it  ([])
```

test_gt6_siege (waits_longer_15h) @ 64174805, lines asked for:
```
GT6 TOWN after 0.1 s, 2 frames: state '' at (0.0, 0.0, 0.0), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 TOWN after 89.2 s, 600 frames: state '' at (0.0, 0.0, 0.0), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 TOWN after 183.7 s, 1200 frames: state '' at (0.0, 0.0, 0.0), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 TOWN after 281.4 s, 1800 frames: state '' at (0.0, 0.0, 0.0), he at (-20.6, 3.1, -21.6), game minute 840, pending ["terms"], open nothing
GT6 TOWN after 306.4 s, 1964 frames: state 'coming' at (-53.03956, 1.448027, 10.81168), he at (-20.6, 3.1, -21.6), game minute 840, pending ["terms"], open nothing
GT6 terms heard true after 212.4 s, 1218 frames (the test allows 120 s)
```

test_gt6_siege (waits_longer_15h) @ f6866677, lines asked for:
```
GT6 TOWN after 0.0 s, 2 frames: state 'coming' at (-52.62516, 1.588268, 10.30237), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 TOWN after 9.2 s, 600 frames: state 'coming' at (-32.60263, 2.5, -10.82433), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 TOWN after 15.9 s, 940 frames: state 'here' at (-21.99842, 3.0, -20.38871), he at (-20.6, 3.1, -21.6), game minute 780, pending ["terms"], open nothing
GT6 terms heard true after 40.4 s, 2068 frames (the test allows 120 s)
```

**test_gt6_cost (where_the_time_goes)** @ 64174805 (rc=-6, 710 s)
```
SCRIPT ERROR: Cannot call method 'is_ancestor_of' on a previously freed instance.
```

test_gt6_cost (where_the_time_goes) @ 64174805, lines asked for:
```
GT6 plain 20.4 ms a frame; engine says process 68.4 ms, physics 3.3 ms, nodes 10304, objects 39578, orphans 1
GT6 lap 178.83 ms a frame :: outside _process
GT6 lap 5.77 ms a frame :: P:if not _in_dungeon
GT6 lap 3.67 ms a frame :: P:if ai_director  null and is_instance_valid(ai_
GT6 lap 1.78 ms a frame :: P:_tick_live_combat(dt
GT6 lap 1.43 ms a frame ::   L:road_life.gd
GT6 lap 0.71 ms a frame :: P:ValleyWarBand.of(self.frame(dt   P5 war band t
GT6 lap 0.70 ms a frame ::   L:valley_companion_life.gd
GT6 lap 0.45 ms a frame :: P:if player_actor  null and is_instance_valid(pl
GT6 lap 0.41 ms a frame ::   L:valley_places.gd
GT6 lap 0.41 ms a frame ::   L:town_life.gd
GT6 lap 0.26 ms a frame ::   L:valley_front.gd
GT6 lap 0.22 ms a frame ::   L:valley_magic_life.gd
GT6 lap 0.21 ms a frame ::   L:valley_matters.gd
GT6 lap 0.15 ms a frame ::   L:valley_open_sky.gd
GT6 lap 0.13 ms a frame ::   L:home_visits.gd
GT6 lap 0.12 ms a frame ::   L:wild_encounters.gd
GT6 lap 0.11 ms a frame ::   L:wayside_life.gd
GT6 lap 0.11 ms a frame :: P:if _hud_accum  0.25
GT6 lap 0.11 ms a frame :: P:ValleyOrientation.of(self.tick(dt   prodquest 
GT6 lap 0.09 ms a frame ::   L:plot_life.gd
GT6 lap 0.09 ms a frame ::   L:valley_skill_book_life.gd
GT6 lap 0.08 ms a frame :: P:if ThemeTown.runs(siege
```

test_gt6_cost (where_the_time_goes) @ f6866677, lines asked for:
```
GT6 plain 12.6 ms a frame; engine says process 48.8 ms, physics 2.3 ms, nodes 9673, objects 35959, orphans 0
GT6 lap 5.76 ms a frame :: outside _process
GT6 lap 2.78 ms a frame :: P:if ai_director  null and is_instance_valid(ai_
GT6 lap 2.70 ms a frame :: P:if not _in_dungeon
GT6 lap 1.41 ms a frame :: P:_tick_live_combat(dt
GT6 lap 0.59 ms a frame ::   L:valley_companion_life.gd
GT6 lap 0.52 ms a frame :: P:ValleyWarBand.of(self.frame(dt   P5 war band t
GT6 lap 0.41 ms a frame ::   L:town_life.gd
GT6 lap 0.24 ms a frame :: P:if player_actor  null and is_instance_valid(pl
GT6 lap 0.20 ms a frame ::   L:road_life.gd
GT6 lap 0.16 ms a frame ::   L:valley_magic_life.gd
GT6 lap 0.11 ms a frame ::   L:valley_open_sky.gd
GT6 lap 0.10 ms a frame ::   L:wild_encounters.gd
GT6 lap 0.09 ms a frame :: P:ValleyOrientation.of(self.tick(dt   prodquest 
GT6 lap 0.09 ms a frame ::   L:plot_life.gd
GT6 lap 0.08 ms a frame :: P:ValleyFirstHour.of(self.tick(dt   cloud Z firs
GT6 lap 0.07 ms a frame ::   L:valley_places.gd
GT6 lap 0.05 ms a frame ::   L:valley_faction_hall.gd
GT6 lap 0.05 ms a frame ::   L:home_visits.gd
GT6 lap 0.04 ms a frame ::   L:valley_wilkin.gd
GT6 lap 0.04 ms a frame :: P:if ThemeTown.runs(siege
GT6 lap 0.04 ms a frame :: P:if _hud_accum  0.25
GT6 lap 0.03 ms a frame ::   L:valley_skills_life.gd
GT6 without ValleyGear (valley_gear.gd) 11.5 ms in place of 12.4
GT6 without PlayerProjectiles (Node3D) 10.9 ms in place of 12.4
GT6 without AimHudAdapter0 (aim_hud_adapter.gd) 10.1 ms in place of 12.4
GT6 without CombatFeedbackVfx (combat_feedback_vfx.gd) 9.9 ms in place of 12.4
GT6 without ValleyEarth (valley_earth.gd) 8.5 ms in place of 12.4
GT6 without ValleyHUD (valley_hud.gd) 11.5 ms in place of 12.4
GT6 without ValleyWeRoads (valley_we_roads.gd) 11.3 ms in place of 12.4
GT6 without ValleyHomestead (valley_homestead.gd) 10.9 ms in place of 12.4
GT6 without ValleyHouseInside (valley_house_inside.gd) 10.0 ms in place of 12.4
GT6 without ValleyRest (valley_rest.gd) 10.8 ms in place of 12.4
```

**test_gt6_cost2 (by_kinds_of_node)** @ 64174805 (rc=-9, 664 s)
```
... last lines:
GT6 without valley_opening.gd (1 of them): 171.4 ms in place of 266.5
GT6 without howe_light.gd (1 of them): 154.2 ms in place of 265.5
GT6 without  (5 of them): 339.9 ms in place of 346.3
GT6 without poi_body_stand.gd (1 of them): 262.6 ms in place of 339.0
GT6 without valley_siege_look.gd (1 of them): 326.5 ms in place of 349.0
GT6 without sk_acts.gd (1 of them): 248.0 ms in place of 337.4
GT6 without settlement_talk.gd (1 of them): 191.7 ms in place of 333.9
GT6 without journey_forecast.gd (1 of them): 224.0 ms in place of 264.4
GT6 without hero_preview.gd (1 of them): 330.5 ms in place of 337.6
GT6 without mouse_capture_owner.gd (1 of them): 227.4 ms in place of 248.5
GT6 without pad_layer_router.gd (1 of them): 259.8 ms in place of 334.8
GT6 at the end: engine says process 404.6 ms, physics 3.0 ms; 6085 physics steps in 2635 frames
```

test_gt6_cost2 (by_kinds_of_node) @ 64174805, lines asked for:
```
GT6 frames 0 to 14: 21.1 ms each
GT6 frames 15 to 29: 20.4 ms each
GT6 frames 30 to 44: 111.2 ms each
GT6 frames 45 to 59: 157.1 ms each
GT6 frames 60 to 74: 126.4 ms each
GT6 frames 75 to 89: 86.9 ms each
GT6 frames 90 to 104: 155.2 ms each
GT6 frames 105 to 119: 84.1 ms each
GT6 slow now: engine says process 523.8 ms, physics 1.9 ms; 3144 physics steps in 1573 frames
GT6 tweens 0; who waits for process_frame: 0, physics_frame: 0
GT6 with one physics step a frame (4 before): 78.6 ms
GT6 kinds that work each frame: 95
GT6 without living_valley.gd (1 of them): 132.8 ms in place of 163.1
GT6 without db_barrow_traps.gd (1 of them): 13.3 ms in place of 125.9
GT6 without rig_actor.gd (1 of them): 147.4 ms in place of 166.3
GT6 without voxel_rig.gd (14 of them): 147.0 ms in place of 153.9
GT6 without hero_voice.gd (1 of them): 150.1 ms in place of 161.7
GT6 without weapon_trail_vfx.gd (1 of them): 13.0 ms in place of 144.0
GT6 without encounter_actor.gd (12 of them): 14.6 ms in place of 120.3
GT6 without hung_lantern.gd (1 of them): 153.2 ms in place of 432.2
GT6 without realm_arrivals_view.gd (1 of them): 16.3 ms in place of 159.0
GT6 without world_audio_bridge.gd (1 of them): 124.9 ms in place of 143.1
GT6 without valley_play_log.gd (1 of them): 137.5 ms in place of 145.1
GT6 without valley_spell_hud.gd (1 of them): 162.7 ms in place of 215.7
GT6 without adaptive_music.gd (1 of them): 292.1 ms in place of 307.0
GT6 without spatial_acoustics_director.gd (1 of them): 302.3 ms in place of 326.6
GT6 without photo_mode.gd (1 of them): 164.8 ms in place of 192.4
GT6 without perf_telemetry_hud.gd (1 of them): 167.0 ms in place of 271.5
GT6 without valley_we_roads.gd (1 of them): 172.3 ms in place of 187.5
GT6 without valley_mounts.gd (1 of them): 150.0 ms in place of 278.6
GT6 without hoof_dust.gd (1 of them): 146.3 ms in place of 275.8
GT6 without horse_body.gd (4 of them): 139.6 ms in place of 260.2
GT6 without valley_homestead.gd (1 of them): 176.6 ms in place of 198.4
GT6 without valley_house_inside.gd (1 of them): 335.5 ms in place of 356.0
GT6 without valley_hamlet_people.gd (1 of them): 187.1 ms in place of 332.0
GT6 without valley_waking.gd (1 of them): 345.6 ms in place of 353.9
GT6 without valley_band_view.gd (1 of them): 300.0 ms in place of 398.9
GT6 without loading_veil.gd (1 of them): 149.3 ms in place of 325.0
GT6 without valley_lord_works.gd (1 of them): 149.8 ms in place of 190.8
GT6 without valley_opening.gd (1 of them): 171.4 ms in place of 266.5
GT6 without howe_light.gd (1 of them): 154.2 ms in place of 265.5
GT6 without  (5 of them): 339.9 ms in place of 346.3
GT6 without poi_body_stand.gd (1 of them): 262.6 ms in place of 339.0
GT6 without valley_siege_look.gd (1 of them): 326.5 ms in place of 349.0
GT6 without sk_acts.gd (1 of them): 248.0 ms in place of 337.4
GT6 without settlement_talk.gd (1 of them): 191.7 ms in place of 333.9
GT6 without journey_forecast.gd (1 of them): 224.0 ms in place of 264.4
GT6 without hero_preview.gd (1 of them): 330.5 ms in place of 337.6
GT6 without mouse_capture_owner.gd (1 of them): 227.4 ms in place of 248.5
GT6 without pad_layer_router.gd (1 of them): 259.8 ms in place of 334.8
GT6 at the end: engine says process 404.6 ms, physics 3.0 ms; 6085 physics steps in 2635 frames
```

**test_gt6_cost3 (inside_the_traps)** @ 64174805 (rc=-9, 496 s)
```
... last lines:
GT6 turn 1, db_barrow_traps.gd: working 140.3 ms, standing 69.2 ms
GT6 turn 2, db_barrow_traps.gd: working 124.9 ms, standing 199.5 ms
GT6 turn 3, db_barrow_traps.gd: working 259.5 ms, standing 140.3 ms
GT6 turn 4, db_barrow_traps.gd: working 221.7 ms, standing 213.0 ms
GT6 turn 5, db_barrow_traps.gd: working 138.1 ms, standing 182.3 ms
GT6 turn 0, realm_arrivals_view.gd: working 126.3 ms, standing 192.7 ms
GT6 turn 1, realm_arrivals_view.gd: working 177.9 ms, standing 128.2 ms
GT6 turn 2, realm_arrivals_view.gd: working 160.9 ms, standing 104.0 ms
GT6 turn 3, realm_arrivals_view.gd: working 107.5 ms, standing 126.4 ms
GT6 turn 4, realm_arrivals_view.gd: working 201.5 ms, standing 142.8 ms
GT6 turn 5, realm_arrivals_view.gd: working 190.2 ms, standing 190.5 ms
GT6 at the end: engine says process 696.0 ms, physics 2.1 ms; 3979 physics steps in 1969 frames
```

test_gt6_cost3 (inside_the_traps) @ 64174805, lines asked for:
```
GT6 frames 0 to 14: 20.6 ms each
GT6 frames 15 to 29: 18.1 ms each
GT6 frames 30 to 44: 18.4 ms each
GT6 frames 45 to 59: 258.0 ms each
GT6 frames 60 to 74: 252.6 ms each
GT6 frames 75 to 89: 174.4 ms each
GT6 frames 90 to 104: 133.7 ms each
GT6 frames 105 to 119: 101.1 ms each
GT6 slow now: engine says process 707.2 ms, physics 2.0 ms; 3288 physics steps in 1617 frames
GT6 tweens 0; who waits for process_frame: 0, physics_frame: 0
GT6 web web:0: spent false, burning false, burn_t <null>, left <null> of <null>, lit by <null>
GT6 web web:1: spent false, burning false, burn_t <null>, left <null> of <null>, lit by <null>
GT6 web web:2: spent false, burning false, burn_t <null>, left <null> of <null>, lit by <null>
GT6 sprung []; drops 1; rows 0; he is down below: false
GT6 lap 163.58 ms a frame :: outside _process
GT6 lap 0.81 ms a frame :: T:before
GT6 lap 0.23 ms a frame :: T:outside the arrivals
GT6 lap 0.03 ms a frame :: T:arrivals _seek_player
GT6 lap 0.01 ms a frame :: T:arrivals _move toll_keeper toll_keeper
GT6 lap 0.02 ms a frame :: T:arrivals _draw and _solidify
GT6 lap 0.05 ms a frame :: T:arrivals _move collector:36197 collector
GT6 lap 0.01 ms a frame :: T:_as_saved
GT6 lap 0.00 ms a frame :: T:_show_drop
GT6 lap 0.04 ms a frame :: T:arrivals _sync
GT6 turn 0, db_barrow_traps.gd: working 143.5 ms, standing 217.2 ms
GT6 turn 1, db_barrow_traps.gd: working 140.3 ms, standing 69.2 ms
GT6 turn 2, db_barrow_traps.gd: working 124.9 ms, standing 199.5 ms
GT6 turn 3, db_barrow_traps.gd: working 259.5 ms, standing 140.3 ms
GT6 turn 4, db_barrow_traps.gd: working 221.7 ms, standing 213.0 ms
GT6 turn 5, db_barrow_traps.gd: working 138.1 ms, standing 182.3 ms
GT6 turn 0, realm_arrivals_view.gd: working 126.3 ms, standing 192.7 ms
GT6 turn 1, realm_arrivals_view.gd: working 177.9 ms, standing 128.2 ms
GT6 turn 2, realm_arrivals_view.gd: working 160.9 ms, standing 104.0 ms
GT6 turn 3, realm_arrivals_view.gd: working 107.5 ms, standing 126.4 ms
GT6 turn 4, realm_arrivals_view.gd: working 201.5 ms, standing 142.8 ms
GT6 turn 5, realm_arrivals_view.gd: working 190.2 ms, standing 190.5 ms
GT6 at the end: engine says process 696.0 ms, physics 2.1 ms; 3979 physics steps in 1969 frames
```

**test_gt6_cost4 (godots_own_profiler)** @ 64174805 (rc=137, 760 s)
```
... last lines:
2126:res://combat/warband/valley_war_band.gd::1325::ValleyWarBand._flat
	total: 0.0/0 % 	self: 0.0/0 % tcalls: 1
2127:res://combat/vfx/weapon_trail_vfx.gd::347::WeaponTrailVfx.get_sparks_multimesh
	total: 0.0/0 % 	self: 0.0/0 % tcalls: 1
2128:res://combat/warband/valley_battle.gd::891::ValleyBattle._flat
	total: 0.0/0 % 	self: 0.0/0 % tcalls: 1
2129:res://scenes/valley/valley_world.gd::2308::ValleyWorld.pump_streamer
	total: 0.0/0 % 	self: 0.0/0 % tcalls: 1
GT6 MARK frames 225: 244.6 ms each
GT6 MARK end
bash: line 1: 15012 Broken pipe             yes c
     15013 Killed                  | ~/.cache/realmgdx-cloud/godot/godot --headless -d --profiling --path game --script res://tests/war/test_gt6_cost4.gd
```

test_gt6_cost4 (godots_own_profiler) @ 64174805, lines asked for:
```
GT6 MARK begin
GT6 MARK frames 0: 44.0 ms each
GT6 MARK frames 15: 253.6 ms each
GT6 MARK frames 30: 237.7 ms each
GT6 MARK frames 45: 311.0 ms each
GT6 MARK frames 60: 307.3 ms each
GT6 MARK frames 75: 292.6 ms each
GT6 MARK frames 90: 251.9 ms each
GT6 MARK frames 105: 304.7 ms each
GT6 MARK frames 120: 286.8 ms each
GT6 MARK frames 135: 249.0 ms each
GT6 MARK frames 150: 238.1 ms each
GT6 MARK frames 165: 231.6 ms each
GT6 MARK frames 180: 301.3 ms each
GT6 MARK frames 195: 310.6 ms each
GT6 MARK frames 210: 302.1 ms each
GT6 MARK frames 225: 244.6 ms each
GT6 MARK end
```

**test_siege_town (15h_and_the_facts_kept)** @ 64174805 (rc=-15, 492 s)
```
FAIL [TOWN] MESSENGER: a runner from the host finds the ruler, and his own mouth tells the battle  (prompt '', from (-52.96804, 1.46472, 10.75827), state 'here', The Sunken Flagon /  / Leave /  / The rooms are made up for the night and let from 18:00. It is 14:22. You can sit in the common room, or wait anywhere with the rest key. / Time / 14:22 / Your purse / 3997 /  /  / 1. Sit an hour in the common room / 2. Sit in  | told ["declared@901", "marched@480", "warning@540", "battle@780"], word { "text": "News of the battle: the host of the Principality of Fenothas was beaten by the Empire of Bra
FAIL [TOWN] MESSENGER: heard once; then the board has it  ([])
```

**test_gt6_cost4 (with_the_facts_kept)** @ 64174805 (rc=-9, 313 s)
```
... last lines:
GT6 MARK frames 75: 38.4 ms each
GT6 MARK frames 90: 45.2 ms each
GT6 MARK frames 105: 46.0 ms each
GT6 MARK frames 120: 60.5 ms each
GT6 MARK frames 135: 51.3 ms each
GT6 MARK frames 150: 41.2 ms each
GT6 MARK frames 165: 88.0 ms each
GT6 MARK frames 180: 39.2 ms each
GT6 MARK frames 195: 44.7 ms each
GT6 MARK frames 210: 41.5 ms each
GT6 MARK frames 225: 57.0 ms each
GT6 MARK end
```

test_gt6_cost4 (with_the_facts_kept) @ 64174805, lines asked for:
```
GT6 MARK begin
GT6 MARK frames 0: 19.0 ms each
GT6 MARK frames 15: 15.9 ms each
GT6 MARK frames 30: 21.9 ms each
GT6 MARK frames 45: 68.4 ms each
GT6 MARK frames 60: 49.1 ms each
GT6 MARK frames 75: 38.4 ms each
GT6 MARK frames 90: 45.2 ms each
GT6 MARK frames 105: 46.0 ms each
GT6 MARK frames 120: 60.5 ms each
GT6 MARK frames 135: 51.3 ms each
GT6 MARK frames 150: 41.2 ms each
GT6 MARK frames 165: 88.0 ms each
GT6 MARK frames 180: 39.2 ms each
GT6 MARK frames 195: 44.7 ms each
GT6 MARK frames 210: 41.5 ms each
GT6 MARK frames 225: 57.0 ms each
GT6 MARK end
```

**test_gt6_cost4 (and_the_keys_kept)** @ 64174805 (rc=-9, 277 s)
```
... last lines:
GT6 MARK frames 75: 13.5 ms each
GT6 MARK frames 90: 13.3 ms each
GT6 MARK frames 105: 14.9 ms each
GT6 MARK frames 120: 12.3 ms each
GT6 MARK frames 135: 13.5 ms each
GT6 MARK frames 150: 20.6 ms each
GT6 MARK frames 165: 15.7 ms each
GT6 MARK frames 180: 19.0 ms each
GT6 MARK frames 195: 22.5 ms each
GT6 MARK frames 210: 18.1 ms each
GT6 MARK frames 225: 20.6 ms each
GT6 MARK end
```

test_gt6_cost4 (and_the_keys_kept) @ 64174805, lines asked for:
```
GT6 MARK begin
GT6 MARK frames 0: 19.3 ms each
GT6 MARK frames 15: 19.5 ms each
GT6 MARK frames 30: 24.5 ms each
GT6 MARK frames 45: 16.7 ms each
GT6 MARK frames 60: 12.9 ms each
GT6 MARK frames 75: 13.5 ms each
GT6 MARK frames 90: 13.3 ms each
GT6 MARK frames 105: 14.9 ms each
GT6 MARK frames 120: 12.3 ms each
GT6 MARK frames 135: 13.5 ms each
GT6 MARK frames 150: 20.6 ms each
GT6 MARK frames 165: 15.7 ms each
GT6 MARK frames 180: 19.0 ms each
GT6 MARK frames 195: 22.5 ms each
GT6 MARK frames 210: 18.1 ms each
GT6 MARK frames 225: 20.6 ms each
GT6 MARK end
```
