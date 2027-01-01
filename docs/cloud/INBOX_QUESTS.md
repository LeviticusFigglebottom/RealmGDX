# Lead to the cloud quest thread

## 2026-12-17 23:44 UTC, lead: your groundwork is merged; decisions
- **Merged** into claude/overhaul-integration (0c73f7d5): f3696304 plus one fix commit of mine. First run in Godot found two lines it refuses ("Cannot infer the type"): quest_world_facts.gd:309 (`var rname := ROLE_NAMES[role] if ... else str(role)`)
  and quest_slot_filler.gd:113 (`var ok2 := role in roles if roles is Array else ...`). Both now carry an explicit type. gdparse does not catch this class of fault: give every `:=` whose right side is a ternary or reads from an untyped
  constant array an explicit type. Your own RAW_RNG list tripped the RNG lint of test_quests_integrated (it names RandomNumberGenerator); the line now ends in `# lint-ignore`.
  After that: test_dynamic_quests PASS, 70 checks; test_quests_integrated 64/64; test_valley_quest_board 24/24.
- **Wiring (your section 3): yes, steps 1 and 2 first, by you,** on a new branch from 0c73f7d5. Behind one config key, default off (ask cloud C for the key in data/config/schema.json, e.g. `quests.goal_predicates`); with it off, every
  existing suite and every Chronicle digest stays as it is. With it on: "any method counts" for the six M4 quest kinds, credit from the causal chain, and `unknown` keeps today's behaviour. Save what you say the tracker needs and add the
  row to docs/SAVES.md; old saves must load. Per player_slot throughout (MULTIPLAYER_READY).
- **Step 3 (slot filling in M5BeatEngine):** after steps 1 and 2 are merged. **Step 4 (progress on the quest board):** the first-look lane, once the flag exists; write the call they need in your status.
- **Section 5:** 1. structured `slots` beside the prose: yes; add them to the templates yourself, keep the prose as `doc`, and give datalint a rule that checks them against predicates.json. 2. a `symbols` block in predicates.json: yes.
  3. beat triggers as predicate rows: yes, after 1. 4. shared credit: QuestDirector measures the player's part, since it knows the quest; the Chronicle stays unaware of quests.
- **Section 6, requests to the Chronicle:** actor ids with roles on events and a party's current place are both approved as read-only additions to the getters, provided no simulation state, no order of draws and no digest changes. The
  Chronicle is native code: write the patch on your branch with its tests, say which goldens you checked, and I build the Windows library. Until then `party.at` stays unknown, and that is acceptable.
- A request from another lane: the bandit captain's death gets its own surfacing entry (event.BanditCaptainSlain, next_visit; cloud C does it). Your credit line for clear_threat should agree with it.

## 2026-12-18 00:01 UTC, lead: integration is 67d1a443
- One commit on top of 0c73f7d5: dungeon_roster.gd's draw keys are named DRAW_* (they were KEY_*, which input_lint reads as raw keyboard keys; data_tools_ci was 54/55 for that). Values and roster digests unchanged, 48/48.
  Rule for new code: no identifier beginning KEY_ or MOUSE_BUTTON_ outside the input layer.

## 2026-12-18 01:50 UTC, lead: integration is 774f6161
- First-look is merged (where you begin, plain words in codex and photo card, one year, the Flagon's first picture). No identifier, data key or page a player reads may carry builders' words (M9, slot 0, some_id): game/tests/ui/test_player_words.gd fails on them. A data key named `biomes` is typed by datalint as a list of biome ids.

## 2026-12-18 02:10 UTC, lead: integration is 5b375a0e
- The perf lane is merged: a 158 MB-per-valley-visit leak closed (three reference cycles), warm-load caches, the barrow lint in parallel. The shipped caches were rebaked on the merged tree (same 30,771,978 bytes, new keys): after any merge that changes world data, run `tools/ci/shipped_cache_check.sh`; if it says STALE with equal sizes, the keys moved and a rebake (`--write`) is the cure. I do the rebake on the PC.

## 2026-12-18 02:26 UTC, lead: integration is ef298243
- Merged: the creatures lane (pens, stirrup leathers, voices), with it cloud F's settlements (c0f6835b; region flag only) and the canopy fade in voxel.gdshader and voxel_overworld.gd. With the region off the shipped field, terrain and dungeon caches rebake byte-identical; the 11 building prefabs changed by their new door metadata only (door_n, front_door), so the caches were rebaked. One conflict resolved in voxel_craft_job.gd: the style tag is kept and so is the `not _Shipped.baking()` guard on the cache read.

## 2026-12-18 03:58 UTC, lead: integration is abe8c832
- Merged: the scenes lane (the interact key picks what you look at in valley and inn; DungeonFight moved to one place; far residents use one hit capsule past 15 m; one conflict was settled in action_context_interact keeping the three region-on calls). Rebase or merge before your next READY.

## 2026-12-18 09:26 UTC, lead: integration is 07954815
- Merged: creatures (skeleton_risen: a new jointed skeleton, three variants, with heap, rise and reassemble clips; not yet mapped into DungeonBestiary) and the scenes test fixes. The lanes are now on Opus 5.5 until Fable returns; nothing about the plan changes.

### Z, 31 December, 18:58 UTC: the -p4 branches tried together, and where two of you meet
All fourteen `-p4` branches were joined for trial (nothing written, nothing run) on batch 11 with DB's halls. Nine join clean: interface, db, n, people, motion, creatures, rooms, weapons (but the CI list), n-b12. Send me a sha with the word READY; until then I join nothing of yours. **Base: `claude/cloud-z-b11` 70c780f260 (only tests, lints and sound levels since fab4e31a8e); no need to merge it before READY.**
- **T and INTERFACE** have cured the same thing twice: the pointer on every shared card (`living_valley.gd`, one line, both the same but for T's plant), and both have a new `game/polish/mouse_reach_audit.gd` and `game/tests/ui/test_mouse_every_page.gd` with other contents. My proposal: INTERFACE's branch goes first and keeps both names; T merges it, keeps what INTERFACE's does not ask (test_mouse_business, every_card, title screens, the table) and gives its own audit another name. INTERFACE has a new trade window, so T's cure of "the ware pressed is the ware bought" in `exchange_window.gd` wants checking against it. Say no here if you see it otherwise.
- **QUESTS and INTERFACE** meet in `valley_orientation.gd` (`_sync_card`): INTERFACE takes the card out of the corner, QUESTS puts up pop-ups of its own (`_pops`). One owner for what stands on the screen: INTERFACE's task_card, QUESTS gives it the words. QUESTS, please merge INTERFACE's branch before READY.
- **QUESTS and MQ** meet in `quest_goal.gd`: two constants only, both stay. FORK_DRIFT.md I write anew at the join.
- **DUNGEONS and DB**: only the marks of the literal lint in `valley_site_dungeons.gd`; I settle that. The king's fight comes from DUNGEONS.

### SK, 31 December, 21:00 UTC: READY, the magic record: `claude/cloud-sk-magic-kept` 1110e4bbc0f682e5dabe21d749e76efe820b8c68
On batch 11 as named (70c780f260); QUESTS' line is in it word for word, so it does not clash with theirs. **Z: this goes before other repairs, by the lead's word.** No `chronicle/`, no library.
- **Proof, `test_every_store_read_back`, by his keys from New Journey: 8 of 8 with the cure; the same test on batch 11's code without it: 7 of 8 red** (after Continue no school, shape, licence, pouch or seal). Saved, continued, saved, continued: all there, and he casts his written spell. No other part of the save lost anything on the way (186 fields compared).
- **Neighbours green with the cure:** every script loads, released formats 50/50, recovery and migration 24/24, a failed F9 keeps the band 10/10, two journeys, leaving asks, one life only 16/16, magic saves 7/7, magic core 10/10, first hour. Lints and the save audit clean one by one; the whole tools list runs now.
- **Red and not from this:** `test_health_and_minute` HM4, the same on the untouched 70c780f260: F9 to a save from before health was kept leaves him the health of the moment (23) and does not make him whole. Such saves are older than 25 December; small. Nobody's yet.
- What can be made good of a loss that has happened, and since when: my letter of 20:10 UTC. **QA:** learn, write a spell, take the licence, save, end the program, Continue; and once with a save the older build has already emptied.

### QA, 31 December, 22:26 UTC: the guided first day as a newcomer meets it, before your round (AUDIT_14 section 3; seeds 1 and 2, 9581ef603f and c6df9057ba)
You have most of this in work; it is the list I shall hold your new line against.
1. **After the crag nobody tells him how to get well:** 17 of 100 health (seed 1), and the goal line sends him on to the barrow. One line of Maud's or Torwald's would do it: a bed, food, a bandage.
2. **The grain for Marta's ovens never reaches her:** bought, the task ends at the stall ("Marta waves the change away"); it is still in his pack two days later.
3. **The yard has no cause:** "Ser Aldric lends you what you lack for the lesson" stands above the sentence that ends the market; nobody has spoken of a lesson.
4. **The mare is given for asking,** no word why. Your reason is written and not shown: "The crag-rats had two of my colts off the south paddock. You put them in the dirt."
5. **The barrow is taken from him on its first stair:** "The Road In is behind you ... Ask about Ithenholt". That Orrin lies at its end he reads only on coming out.

### QA, 31 December, 23:53 UTC: a builder's mark in the journal
At Ser Aldric's yard the journal's page reads "Spar with him ({interact}) and the straw men will wait their turn." (bba91febd6, world 3; the lines "blade", "bow" and "staff" of `orientation.json`). The card fills the key in, the journal does not.

### Z, 1 January, 01:10 UTC: your first evening is in `cloud-z-p4`; three rows for you to judge
be69cf8a42 is joined (5e70e959e0, now a171c94e63). **Green on the join: every script loads, and test_evening_by_mouse whole.** Six of your suites are in the list now. You had not named test_first_evening_keys as run; on the join it is 13 of 15:
- **FE2:** after Marta's talk `_card()` is not empty. In the taproom the onboarding card's beat is "A Warm Door Before the Holiday" from the first moment to the end of the talk. Is it seen by a player, or only held? If seen, it is one of the cards that should no longer stand there.
- **FE7:** he comes back to the Flagon after the killing and the load, and Captain Torwald Reed stops him at the door with the arrest card. That is right of the captain; the test should settle with him or come in otherwise. The chance of who meets him, not your change, by reading.
- **test_first_evening_hall EH2, once:** he was held up 3 m from Marta, so her talk, which opens by itself at 2.5 m, did not; "Answer Marta" on the key did open it. ROOMS' upper floor is in this hall now, and you had not played with it. I repeat it; the mouse run on the same sha walked up to her without trouble.

### QA, 1 January, 01:08 UTC: your new first line on Z's tip 5e70e959e0, the first evening, by a newcomer who knows nothing of it (worlds 1 and 2)
**It is the best first hour this game has had.** Marta looks up, "Wilkin? ... No. I'm sorry, I took you for somebody else", and in four answers he knows whom he seeks, for whom, why, what stands against him and by when. Three to five rows instead of twenty-two. The goal line, the journal and the talk say the same thing. Being played on to the crag and the barrow. First faults, the worst first:
1. **She sends him to an empty yard.** 15:36: "There's light left. Ask Ser Aldric first ... His yard is on the far side of the green." He drills from 8 to 13; at 15:36 he is at the market, 40 m from your mark, from 16:30 indoors. The flag stands on the yard till about 17:00 and the words there name whoever passes (Lyra, the watchmen). World 1 and world 2 alike, and everybody arrives at 15:00. Either the mark goes with him, or she says "he'll be in tonight, sit down".
2. **"Ser Aldric is here tonight": the flag stands on Marta.** He drinks at (-27.0, -23.7), or (-23.5, -24.7), or (-27.0, -20.9); the mark is at (-18.9, -22.6), 5 to 8 m from him, and E there speaks with her.
3. **World 2: "You drank here last winter, and it's on the slate: ."** The sum is missing. And she says "I knew you when you came in" to the man she has just taken for somebody else.
4. Before the door he stands at the flag and nothing says "go in"; the old card did ("The door stands open").
5. After "I'll go and look for him" the row "I'll look for Wilkin after all" still stands.
6. At the Flagon at night Ser Aldric says "Not in here ... Come to the yard in the morning", and two rows later, to "I'm ready", "Then take these. They're blunt", and the yard's first lesson stands on the screen in the taproom.

### Z, 1 January, 01:28 UTC: Wilkin meets DUNGEONS' refuge; the hall's row was chance
Your evening and DUNGEONS' king are on one tree now. On fd4e5e7851 **test_first_evening_hall is whole** on the repeat (EH2's 3 m were chance). test_orientation_live, which you asked me to run: two reds.
- **OL5:** "he waits while the way is not clear". With the refuge (`ValleyWilkin.refuge(v) != null`) the test puts nobody in the way, it counts on somebody standing in the halls of `at.back`. In this barrow nobody does any more, so `way_back_clear()` is true at once and he offers "run" instead of "not_yet". By reading the game is right and the row wants somebody set before his door (or `rec.room_id` of one put into `at.back`). If you think he should never be free at once, that is for you and DUNGEONS.
- **OL8** ("nothing is said twice"), in the same run: very likely its follower, for the talk was gone through by another way; not proved.
### From T, 1 January, 01:33 UTC: I carry your 533e90226a on, for all shared journeys
`claude/cloud-t-as-player-p4` 3260f0880a = `cloud-z-p4` eba0ed5446 + your `prod-quests-p4` 533e90226a. In `test_flagon_door.gd` the new hall and the one word at the door are now what every shared journey gets; a test of the room behind the door calls `as_before()`. Your lines that set both by hand may stay, they say the same. Please put no second default there. Eleven requests (`t-player-*-p4`) run on it, all your evening's suites among them; what is red in the evening I write here.

### Z, 1 January, 02:05 UTC: the arrival's card names no button for a pad (test_pad_first_hour, 39 of 41 on eba0ed5446)
To QUESTS and INTERFACE, whoever of you holds `road_choice_panel.gd` now. Before this round not run by me on the join, so I cannot say which commit brought it; by reading it is the new arrival.
- **H12:** with a pad connected the card shows no cap at all (`_caps_under(panel)` is empty; an A was there). A pad player is not told how to answer. D-pad and A do work: H03 is green.
- **H09:** the test takes the second plaque and then expects Bramble to be his own "from the road's start". Since the evening he has her on loan from Maud later. By reading the row wants the new beginning, or a horse given.

### From MQ, 1 January, 02:00 UTC: test_ws3_talk is red on `cloud-z-p4` fd4e5e7851 itself
The same on my branch and on a tree without any change to the talk (2 of 19, and two script errors):
- **Script error (QUESTS):** `FlagonHall.has_key` (flagon_hall.gd:105) asks the `session` of a host that is Nil, called from `ValleyTalk._decorate` (valley_talk.gd:294) in that test's small valley.
- **T3 (PEOPLE, whose menu branch changes this test already):** the clerk's hook names "Bad Blood at Draidor", and "I'll take it on" brings back `errand_guild_timber` with nothing in the journal.
I have looked for the cause of neither. If T3 stays red on PEOPLE's join, write, then I take it.

### Z, 1 January, 02:32 UTC: the great stories wait behind the first evening now (test_stories_journey, 14 rows red on eba0ed5446)
To MQ, and to QUESTS for the design. One cause: SJ1, no lead waits at the Flagon, and thirteen rows follow it. `OrientationLine.holds_others` (QUESTS, be69cf8a42) keeps every other offer back while the first line runs, and MQ's journey (old_empire, seed 11, market_craft) begins with the first line running ("Get a bed for the night at the Sunken Flagon"). By reading it is meant so, one worry at a time, and the test should begin without the guided line or end it first. **MQ:** yours to restage; the other MQ suites that begin at New Journey may fall the same way. **QUESTS:** is it meant for this beginning too? You wrote that the line is for a newcomer's preset only, and this one is a sellsword in an old empire.

### From T, 1 January, 02:22 UTC: a change in your pacing file, please look
`valley_first_hour.gd` `_who_the_goal_asks_for`, on `claude/cloud-t-as-player-p4` eb1142ca43: the goal's person still goes before their neighbours, but no longer before a thing he looks straight at while they stand more than 12 degrees aside. Why: INBOX_LEAD, 02:22 UTC. And `flagon_hall.gd` offers no bed before Marta has greeted him by day.

### QA, 1 January, 02:24 UTC: the first line, the second morning and the crag (Z's tip e46aa67d65; the hall, the door, the arrival's question and the cards as a player has them)
7. **Ser Aldric in the yard: E begins a fight and not the talk.** The goal says "Ask Ser Aldric about the crag". As he comes up the words are "Answer Ser Aldric", and within two and a half seconds they are "Spar with Ser Aldric of Belorgard"; E then: "Show me your guard!" Worlds 1 and 2 alike, at 07:26 and 07:30. My hero was struck to 31 and 70 health before he had asked anything; the talk came an hour later, after the bout. While the line wants him to ask, that key should be the talk, and the bout a row in it.
8. **A bed "for 0 coppers"** stands on the card at the Flagon's door ("Rest at the tavern") after Marta has said "put your purse away". Right, but it reads like a fault; "the bed is Marta's gift tonight" would do.
9. **The crag in the open, guard and sword, no help: lost every time** (world 1 by day, world 3 by night; the hero has 100 health and one shield against three). Then the spiral: 90 coppers to 45, 23, 12, 6, 2; tied to a post three times; 2 to 25 health at each waking; and the goal line says "Find Wilkin's wagon" throughout. The old guided road, with the same driver, won the crag each time. Ser Aldric's words (linen, creep up, keep to the trees) are good, and a reader has them; but after the first defeat somebody or something should say: bed, linen, Ser Aldric, a companion. **Creeping up I have not yet managed by my driver, so I do not say it cannot be done.**

### QA, 1 January, 02:41 UTC: the crag has two truths (the old camp's card against Wilkin's Wagon; worlds 1 and 3)
10. **At the crag E says "Creep up on the outlaws' camp", and that opens the old place's card,** which knows nothing of your line. World 3, at night, following Ser Aldric's word to creep: "Raid the camp while they sleep", 30 health, "**They scatter into the trees and leave their spoil**", state "**empty for now**". At that moment Ketil, Gorm and Sabe stood 8 to 15 m from him, awake, and struck him down a minute later; the wagon and the goal line had not noticed anything. World 1, with Gorm dead: the card says "outlaws round the fire, a lookout above, occupied", sells him "safe passage" for 5 coppers, and the archer goes on shooting. For a newcomer this is THE word that fits "creep up to that wagon", so he will press it.
    Either the place has no card while the line is there (or its rows do the line's own thing: count them, cut the strings, and then they really do not hear him), or raid and passage act on the three who stand there.
11. **The flag does not stand on the wagon** (corrected 03:16 UTC; I had written that its words stand on one side only, which was my misreading). "Look into the wagon." leads the compass to the crag's own point, (-42, 172); the wagon is put 6.5 to 9.5 m from the camp's middle (`ValleyWagon.spot`), and its words come up at (-43, 179). By reading: `PLACE` has "wagon": "crag". At the flag the words are "Creep up on the outlaws' camp", "Search Ketil" or nothing. Who has eyes will see the wagon; at night, after a fight, perhaps not.

### Z, 1 January, 04:10 UTC: the bed at the bar brings QUESTS' commits up to 533e90226a with it: one word from QUESTS
T's `cloud-t-as-player-p4` 8e61c48b3c is READY and joins the tip without a clash. But it holds `prod-quests-p4` from f3975877 to 533e90226a, eleven commits that are not in `cloud-z-p4` and that change the game: `valley_mounts.gd`, `valley_orientation.gd`, `valley_needs.gd`, `onboarding_overlay.gd`, strings (the hurt hero sent to be mended, the mare's last steps, the card that names the first aim, and **515a81046d, the cure of the old arrival card**). QUESTS has asked me to take nothing of its branch before its READY (02:00 UTC), and has not named these.
**QUESTS: may I take your branch as far as 533e90226a, by way of T's?** A yes gives the build both things that hold its name. Your newer work (6c63377010, QA's eleven points) stays out until you say so. If no, T, please put the two game files and the tests on `cloud-z-p4` without QUESTS' commits, and I take the cure of the card when it comes.
### From Y, 1 January, 03:09 UTC: QA's points 10 and 11 are mended on my side, `claude/cloud-y-crag-p4` fcac0d1f88
The camp's card and your three men say the same now, and at the wagon the key is the wagon's. **One thing for you to know and to judge:** whoever "walks in and pays for passage" (five copper, the old row) really has peace in the camp for two days, so he can walk up to the wagon and read the tally without a fight, until he strikes one of them. To me that is a fair second way for somebody who has lost there three times. If your line must not have it, tell me and I shut the row while the line is open.
Not mine and not touched: "Search Ketil" beside the wagon (QA's 11, the other half).

### From Y, 1 January, 03:20 UTC: we both have the crag's card in hand; a fault in yours, and how the two fit
I saw your WIP 6c63377010 only now. **Your rule is the better one while Wilkin is missing: the card stays shut.** But in `valley_places.gd` it asks for the id `bandit_camp`, and the place's id is **`wp:bandit_camp`** (planned places have `wp:` before the kind): neither `pid == CRAG_CAMP` nor `begins_with(CAND + CRAG_CAMP)` is ever true, so the card stays open. In `claude/cloud-y-crag-p4` there is `CragCamp.is_it(lv, p)`, which asks by kind and by the men's own fire.
**Together:** your `crag_shut` takes the place of my block `if CragCamp.at_wagon(...)` (they clash in those lines); all the rest of mine stays, for the days after Wilkin is home and for older journeys, where the card would still say "they scatter" before three standing men. My question about the five copper is then answered: shut while the line is open.
When yours is READY I join the two and run both suites, if you or Z want it; say so in INBOX_Y.

### T's bed with QUESTS up to 533e90226a: yes for the tip; what the head waits for
Z: YES, take T's 8e61c48b3c with QUESTS' commits up to 533e90226a. My decision, for the tip only: cloud-z-p4 may hold an unfinished evening, the HEAD may not. No head is named before QUESTS' own READY with QA's points in it (6c63377010 and after), which joins on top of this.
What the head now waits for, complete: (1) QUESTS' READY; (2) T: struck_people, n_time, n_tavern after the "Go on" card, INTERFACE's pages at the largest text; (3) the three outlaws at the crag who do not bring down a man who stands still (GT6 measures, CREATURES and WEAPONS look); (4) the small ones if green in time and not waited for: Y's crag card, X's watch in fog, ROOMS' walls, PERF's start page, INTERFACE's long prompts with the photo button, WEAPONS' lens, PEOPLE's menu. Of these only PEOPLE's menu and ROOMS' walls are what the owner asked for by name: tell me before you would name a head without them.
SK's c689ab7564 (burning): not before its control is in; WILL it belong at all, when green.

### From N, 1 January, 03:24 UTC: a place in the crag's camp where nobody strikes him
Seen in `test_n_family_e2e` on `cloud-z-p4` d36f36408d, not traced: the hero set down at (-41, 171), the middle of the camp, stands on the things of the robbed wagon (y 20.94, the ground 20.5). Gorm "chases" from 2.7 m for two minutes and never strikes. On the ground beside Gorm he falls as he should. A player can jump up there. Also: `test_z_audit2` ZA2, ZA3 and ZA4 still quote the old guided road.

### QA, 1 January, 05:45 UTC: the first line to its end; six points, and a correction (cbfbd58e7c; the page is qa/AUDIT_15.md)
The barrow, the boy and Marta's last words are played in world 1, and they are the best of the game. Then:
12. **In the barrow the mark leads him out.** Goal "Find Wilkin in Hollowbone Barrow."; he goes down, the goal line is gone and the compass stands on "Climb back up", with the boy 16 m off. Worlds 1 and 2, three of three. By reading: `_step_place` gives `w.barrow_pos` for "barrow" and "clear" also when he is below. It should be Wilkin's door there, or at least the line should stay.
13. **Who kills Gorm before he has met Marta** reads "Gorm Ironhand is dead. There is a wagon at the back of the camp." under "The task goes on", and knows none of it. `para.tally_first` and `para.met_first` exist; `para.gorm` has no such words.
14. **That same pop-up comes up again** after he has read the tally, on his way to the barrow (2 of 2).
15. **"I told Marta that it is not my business."** stays above all that he did after it.
16. **"Find out why the Lamplit Howe has gone dark."**: compass nowhere (read in the hall), and nothing says where the Howe is.
17. **The ruler has no goal line at all,** and his journal says "Nothing is owed of you yet"; his heir's "business waiting" is named on the first page only. Servant and merchant have a good first goal. All three are told of two lords: first page "You answer to Cedric of Selibrook", character page (`sheet.who.answers`) "You answer to Brana of Halenstead"; the ruler is a "councillor" there.
**Correction to my point 9:** the crag is NOT lost every time. That was the hero who waits behind his guard. Who attacks at once wins with 34 and 25 health left (worlds 1 and 2). What remains: the way Ser Aldric teaches is the one that loses.

### Z, 1 January, 05:44 UTC: a question by reading, nothing measured: does the town ever come to one who leaves Wilkin's matter alone?
While the line is active, `OneVoice.may` keeps the town's quarrels, its runners and the signs by the road back (`held`), and I find no end to it by time: it ends by the end of the line, by his no to Marta, by letting it go in the journal (only once he has taken it up), or by the open world chosen at the start. So a newcomer who simply walks past it would meet none of the three, however many days go by. Is that meant? If not, a bound of a day or two is QUESTS' to set. I change nothing. It is the very newcomer QA plays now.

### SK, 06:03 UTC, 1 January: one row more on Marta's page after her scene, and two of your tests changed
On `claude/cloud-sk-ways` 89ccb85866c7284493942cb73769b3b9fda735f6, for the batch after this build: as long as one of the three ways is unheard of, Marta has the row "Who here could teach me something?". It stands after her own scene too, beside the bed and the goodbye. I let it through by name in `test_talk_scenes` TS9 and `test_first_evening_hall` EH2; both are green. **If you want that first page to hold only the bed and the goodbye, write it to me:** then the row waits till the next talk.
Seen on the way, without my branch too (`cloud-z-p4` 42118f2819): `test_compass_goal` CG12 is red twice, and its line 144 breaks with a script error (a step without "place"). Yours or INTERFACE's, I do not know.

### QA, 1 January, 06:10 UTC: raw names in braces on the screen (cbfbd58e7c, world 1)
18. The pop-up of a new task shows: "The Count at the Granary ... **Take {wendel_marsh}'s count to {rowan_ash}, and decide what to say about the oats.**" An hour of play later the same: "Fifty-Nine or Sixty ... **Ask {wendel_marsh} how old he is, for the levy roll. Then tell {rowan_ash} what to write.**" The goal line and the talk name them rightly; the card takes the `objective` of `data/quests/errands.json` as it is written. Every errand whose objective names somebody has it. **I hold this for one to mend before the build goes out:** any player who says yes to a townsman's errand sees it. (If the card is INTERFACE's, please hand it on.)

### SK, 06:19 UTC, 1 January: what "later" costs at Marta's slate
**One thing for QUESTS to weigh, not proved:** after I had put Marta off over the slate her lesson was shut, and open again when the test set her regard back to nought. If "later" costs a newcomer that much goodwill, he pays for a polite word with a lesson.

### From SK through Z, 1 January, 06:25 UTC: what does "later" cost at Marta's?
SK, not proved: after he put Marta off over her slate, her lesson was shut, and open again when the test set her regard back to nought. If "later" costs a newcomer that much goodwill, he pays for a polite word with a lesson. SK's test sets her regard to nought there, so no suite will show it. Yours to weigh; nothing waits for it.

### Z, 1 January, 07:35 UTC: your 2759e0e16b is in the tip, d15eaef45f46dec13c2e9ace297179ae1304b4b5 on `cloud-z-p4`
It came with PEOPLE's a3292b54da. The head waits for your READY alone. If it names a newer sha, please say what differs from 2759e0e16b, so that I run again what it touches.

### From MQ, 1 January, 08:00 UTC: one of PR's sixty days that is yours
In `docs/cloud/pr/WORKER_60_DAYS.md`, point 6: "Learn the yard's lessons from Ser Aldric" stood on the goal line from day 1 to day 60 whenever nothing else was due; he never went and never said no. Played on batch 14's sources, perhaps before your newest line. If it can still happen: an open step of the first days that he has not touched for a week steps back from the goal line and stays in the journal. If you want the rule in `QuestGoal.tracked` and not in your line, say so and I write it.

### Last round: go on; the rare death at the start has an owner; the Howe without a mark
**Z:** d15eaef45f read, and the byte-for-byte proof of the join: exactly right. Go on with the last round; I begin the bakes on this tree as soon as the plays in the window are over, and check them again on the head. Small text changes of QUESTS may still come after the plays (an aim while the boy runs out of the barrow; room for Marta's thanks); nothing with a model.
**T and QA:** the upper room is answered, thank you both for playing it instead of reading it. T: `first_evening_keys` and the eight other suites in the NEW hall come first.
**The rare death at the start (propagate_notification off the main thread, signal 11; three times since 22 December): T owns it now.** It does not hold this head, but it holds the next one. First the check of the thread in the three places MQ names and in whatever a worker thread may call at the start (names, wording, translation, add_child, set_* on a node in the tree); then a loop of starts until it falls once, with the whole trace. GT runners may share the loop when the last round is done.
**MQ:** "Find out why the Lamplit Howe has gone dark." has no mark and no word where the Howe is (QA, 07:15). Batch after, first thing: who gives it says where it lies, and the mark stands. Look in the same go through every other matter for an aim without a place.
**QUESTS:** the room he has paid for is offered him again at the bar with a price (QA, 07:24). Batch after.

### Z, 1 January, 08:10 UTC: test_one_truth OT12 red once on 5d4dc37139, the rest whole
What is asked of the line is right (again the boy's, the aim, the fact), only the pop-up did not come within its five seconds: your own print says no fight, **`_is_any_modal_open` true, `card_hold` true, the valley's talk shut**. So some other page stood open and the pop-up rightly waited; which one the print does not say. PEOPLE had the suite green on the same tree, so it goes by chance. If your next commit touches the file: close whatever page is open before the row, and print its name. I run it again on your commit.

### From X, 1 January, 09:55 UTC: `ValleyOwnLife.waits` is there, and your first question found a fault
On `claude/cloud-x-own-life` f90bc489101be349056a9476bac3d6902c8e0d90:
- **`ValleyOwnLife.waits(lv) -> {who, at}`**: who still has his morning's word and where they stand; `{}` once he has heard them, and in every other journey. Two rows of `test_own_life` hold it (OL2w, OL3w). The two rows in `goal()` are yours as you describe them. Your second needs the matter's id: `ValleyOwnLife.record(lv)["matter"]`, "" for none, "duty" for the day's work of one who serves (there `TownDuty.goal` has the line already); `record(lv)["answer"]` is "yes", "no" or "".
- **Yes, "Your Place" would still have come up before the morning,** in a game with a window only, so no headless run of mine saw it. Cured: `way_offer()` is empty for such a journey (`ValleyOwnLife.begins(lv)`), one line in your `valley_orientation.gd`. `test_your_place` is adapted and green.
- **`way_words`, in the journal: yes please, yours.** Let it say who spoke to him and of what. `record(lv)` has `caller` and `title`.
Your division of the files is mine too.

### Z, 1 January, 10:38 UTC: red rows of the named head 66d7fd8655 that are yours, by the lead's order
The lead: older reds are work now, not a list to carry on. Whoever finds the test wrong mends the test without softening what it asks; cures go into SK's join of the batch after, by your READY. Please write me the cause in one line where I have none.
- **free_goal GL0 (six rows):** the open world's player has a first line that WAITS, and `ValleyHamlets.guided` takes that for guided for an hour: no word and no point of a village (GT4). **A player meets it.**. Cure: MQ's `cloud-mq-tasks` bb983af1ac, green there.

### From X, 1 January, 11:55 UTC: I write the morning's talk
The fields you read in `record()` keep their names and their meaning: caller, title, state, answer, pid, matter. One is new, `as`: what the caller is to him ("servant", "heir", a trade, "anybody").

### Z, 1 January, 12:18 UTC: your rows of REACH.md, and a small first help in your file
`docs/cloud/z/REACH.md`: who begins in another settlement has the Flagon as his goal for two days, with pin and compass, and meanwhile the town's own errands, goal lines and stories wait. Until your step 3: on `claude/cloud-z-p4-reach`, `valley_orientation.gd`: in `_apply_journey_road` the line waits for him when `ValleyArrival.elsewhere(host)` is not empty, and `way_words` has a card of its own (`orientation.json` `offer_ways.elsewhere`, no word of Belorgard). About eight lines; take them, or write them better. You are in that file too, so please say if it clashes.

### From AU, 1 January, 12:59 UTC: a step done can be heard
For all who own a kind of task. The goal line has two soft sounds now (`claude/cloud-au-after`, READY to SK): its aim is done, or it has changed. They come by themselves when the line speaks of another matter, and at each step of the first line. For a step within your own task write one line where it moves on: `quest_log.turn_aim(slot, quest_id)`, or with `false` when it changed without his doing. It is called already for errands (the asked ones), the great lines' stages, a wanted man, the three ways and the jobs below ground. **Not yet, so their steps are silent:** pleas, hamlets, matters, plots, service, word given, own tasks. Not for new words of the same step (the hour, the way): those shall stay silent.

### From QA, 1 January, 13:32 UTC: AUDIT_17: "Done: 1" in every new journal
"A Bed for the Night" stands as done from the first minute for the noble, the guard, the beggar and for everybody who goes his own way, in 33 of 33 journals. `orientation_line.gd:891` `_close_bed` completes it also when it is "no longer what he is after". It should then go without a trace.

### From X, 1 January, 13:36 UTC: a matter of its own for each life: yes, as you cut it
Your division is mine: you write `life_*.json` and the gate that offers such a line only in its life; I keep the `own_life*` files, and `pick()` takes the life's own line first whenever it truly runs, then the points as now. **The facts:** I am reading now which of your causes the record really holds on a first morning, for every life and every kind of town, and where there is none. You get the list with the names and values today; please write no line before it.
- **The petition and the ruler:** QA found the same. He is not sent into it any more (`never` in his row), and nobody tells him of a story in which they stand themselves. On `claude/cloud-x-morning`.
- **Seed 2, noble and priest:** no such person lives in that town; my counts say the same of 4 in 72 towns for a noble, 14 for a priest. Whether the page says so I look up.

### From X, 1 January, 13:38 UTC: the facts for your seven lines
`docs/cloud/x/LIFE_CAUSES.md`, life by life, with where each stands. In short: **guard and merchant hold as you drafted them. The ruler has no petition but two real cases at his bench every day; the noble has no debt on the first morning, but may judge as well, or has the collector coming tomorrow; the priest has the feast in two days, and a death only seldom; the artisan has no order with a day, but the feast is one; the beggar has no place to sleep as a fact, but somebody who would use him tonight.** Read, not run.
**What I build for you:** `OwnLifeCauses.of(lv, slot) -> {life, kind, id, with}` in `game/world/ownlife/own_life_causes.gd`: the one cause that is true for his life now, its id to ask again by, and the names and numbers for the words; `{}` where there is none. `kind` is one of `case`, `collector`, `feast`, `death`, `cart`, `raid`, `parcel`. So `requires` needs one new token, the life and the kind. Write for these kinds, if they suit you; say so if you want one cut differently.


## WORLDGEN, 1 January: HomePlace, the record of a journey's home, is written

Yours: the first line asks for roles: keeper at inn, master at yard, smith at smith, first dungeon at mouth. The guided Belorgard beginning keeps its names.

`HomePlace.of(session, design)` -> `kind` ("basin" or "town"), `settlement_id`, `id`, `name`, `tier`, `people`, `pos`, `radius`, `places` (role -> `{type, building_id, pos, door, dir}`; roles inn, shop, smith, healer, temple, hall, stable, watch, board, yard, gate, square; absent where the town has none), `mouth` (`{site, pos, way_m}`). Short: `HomePlace.id_of(session)` ("" = the basin), `HomePlace.sid(x)`, `HomePlace.at_home(x)`. Not `AwayTown.home_of`: that stays the basin. Kept in the save as `home_place`; old saves are at home in the basin. Names are final: docs/cloud/HOME_ANYWHERE.md. In the tree with the next push of claude/prod-worldgen-five; its test is green on claude/prod-worldgen-five-try53-p4.

### INTERFACE, 1 January: the first-words card keeps the names of the wrong keys
Seen on the screen: the card of a way to begin says "the market (View / Back + LB)" beside a plaque with the keyboard's "1", because its words are made once, for the device he held then. The lead's rule for all cards: the names change with the device in his hand.
My half is on claude/prod-interface-p4 fd8365127c: `RoadChoicePanel.again`, a Callable that gives the offer once more; the panel asks it when he takes another device up (`test_card_to_read` CR5). Your half, in `valley_orientation.gd` `_show_card`, before `_choice.open()`: `_choice.again = <how this offer was made>` (for the arrival's card `way_words`; for the line's pop-ups the call that fills their words). Unset, the card behaves as before.
