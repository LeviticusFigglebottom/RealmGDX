# RES 0101_idle_z-2b_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 21:43 UTC. claude/cloud-z-p4-2b c8fdc7b2d. Not asked for: the queue is empty, and GT6 and GT10 go through this tip in the same way; these are suites neither has named. What a lane asks for goes first. **Taken by GT7, 17:22 UTC: test_hud_layout, test_first_descent, test_db_mouths, test_lord_roofs, test_db_lord_halls, test_db_boss_duels, test_db_judge, test_big_foe_camera, test_tight_camera, test_quests_integrated, test_ui_strings, test_ten_screens_host, test_pad_first_hour, test_valley_matters, test_pleas_live, test_pleas_play, test_life_stealth, test_sk_teachers_live, test_near_things, test_gear_through_play, test_falls_rim, test_life_regard; 18:02 UTC: test_errands, test_errands_by_screen, test_quest_where, test_life_law, test_watch_sets_out, test_wild_road_party, test_wild_hunt_journey, test_valley_soak, test_person_foe, test_crag_camp, test_a_fight_won, test_we_shelter_journey, test_we_open_sky_journey, test_siege_own_town, test_story_play_war, test_story_play_crown, test_story_play_faith, test_story_ends_by_keys, test_life_family_home, test_ws3_valley_talk_live, test_inn_town, test_door_parking, test_carters, test_grain_carts, test_monster_forms, test_hurt_on_the_way.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **37 green, 19 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 12 suites.

**48 suites run, 34 green, 14 red** (the count above has my own trial runs in it). New among the red ones is one fault of the game: the hunt (test_wild_hunt_journey; it is on batch 11 too). The others were known before, or are the test's own; each stands below with what is known of it:
- test_pad_first_hour H09, two rows, one thing: RB + A calls no horse (T: lost in a corner by (15, 32); he stands at (15.4, 32.6) here too). The rest of the suite is green.
- test_pleas_live PL11: the test's, mended on claude/cloud-mq-join d99280f3e, which is not in this tip.
- test_sk_teachers_live TL2 and TL6: the known fault of the test (one press of `menu:more`; GT8 in RES_0101_100624 and RES_0101_131355). TL9, red on SK's join, is green on this tip.
- test_wild_hunt_journey: the first run was killed for memory after 360 s by a check of my own beside it; no verdict, it runs again.
- test_wild_road_party RP1, by reading: **the test's.** At the waystone the realm's man has stepped up to him (the card shows "pay", "refuse", "leave", a toll or a tithe), so the suite finds no trip on it and stops. The life suites have `LifeJourney.answer_official` for just this; `test_wild_road_party` does not use it. On batch 11 the suite is green, so this man at the waystone has come since.
- test_wild_road_party: red in RP1 twice in the same words here.
- **test_life_regard, 10 of 19 red: nine of them are the test's, proved.** The realm's hall does not answer in a newcomer's first hour (RG3, RG3b, RG4 to RG7), and the first line holds back the asks (RG7, RG8). With two lines in the test only RG12 is red: RES_idle_0101_warden_gt7.
- **test_wild_hunt_journey HJ6 to HJ9: old, and a fault of the game.** The arrows hit, but a second hunting system (BeastHunt) takes the deer before the one the hunt counts by (ValleyHunt). It happens on batch 11 as well: RES_idle_0101_deer_gt7.
- test_siege_own_town, the two FALL rows: known since 25 December, on Z's list.
- test_story_play_war, P8 alone ("the town says something of it"): in the week after the ending he heard no line of the story from anybody. Other runners have had the same row come and go in another play of this suite, and this play green on bb983af1 and b10f8c60. **Red a second time here, and twice for GT4 on its own join of 2b: on these it looks steady and not like luck.** Not looked into further.
- **test_story_play_crown and test_story_play_faith, P1, P2, P4, P10 in both: the test's, and proved for the crown.** For all 55 days the goal stays "Ask Marta what is wrong."; the suite's player sleeps and waits and never answers her, and until he does no great line comes to him. With `OrientationLine.planted_all_at_once = true` in `_initialize` of story_play_line.gd the crown is green to its end (933 s). Faith stands still in the same way; I have not run it with the line. MQ has mended the like in test_carters (4fdd027f52). To weigh for QUESTS: a player who leaves Marta's question alone hears of no crown in 55 days either.
- test_ws3_valley_talk_live L3: known, came with the talk menu: the choice the suite takes for a topic opens an errand ("Would you carry a word to Matron Edyth for me?"); see RES_1231_200859_people-stakes3-p4_gt7.
- **test_life_family_home FH2: the test's timing; red in three runs, green in two.** The row "Court" waits until familiarity is 30 (valley_family.json `known_from`); a first talk gives 12 and each later one 6 (dialogue_service.gd:298), so six talks should do. But the talks are counted later and not at once: in one printed run Orin stood at 12 after his six talks, and at 102 when he was come to again, just 15 more talks at 6 each, and then the row was there and the whole suite went through. So a player's talks do count. In the red runs no round came late enough, or he got no talk at all after a night that failed ("no word of the bed", the new hall). With REALM_TEST_AS_BEFORE=1 it is green to its end (FH0 to FH10, one run). Mend: let the clock go on a little between the rounds, or begin by `as_before()`.
- test_inn_town IT1: known, on Z's list; the suite waits for the old hall behind the door. With REALM_TEST_AS_BEFORE=1 another runner has it green.
- test_carters CA7: known, mended on claude/cloud-mq-2b 4fdd027f52, which is not in this tip.

## Red
- `test_pad_first_hour` rc 2, 642 s, 0 SCRIPT ERROR, peak 5831 MB, 1 beside at start
    - FAIL [H09] RB + A calls the horse ('') -- [[], false, [], { 0: { "bramble": "bought" } }, "bramble", Horse_bramble_0:<Node3D#2605099016242>, false, false, <Object#null>]
    - FAIL [H09] the left stick rides her out of the yard (0.0 m; 0.7 m short of where he came from; gait halt) -- hero at (15.3898, 3.310335, 32.63091)
    - base fab4e31a8: still to run
- `test_pleas_live` rc 1, 218 s, 0 SCRIPT ERROR, peak 5179 MB, 1 beside at start
    - FAIL PL11 a hound beside him does not take the key from whoever waits (planted: it does); turned to the hound, he has the hound -- ["[@interact] Speak with Aldwin", "[@interact] Speak with Aldwin", "[@interact] Kneel by a stray hound"]
    - base fab4e31a8: still to run
- `test_sk_teachers_live` rc 1, 392 s, 0 SCRIPT ERROR, peak 5568 MB, 1 beside at start
    - FAIL TL2 once a day of one person, in his words; another still teaches; after dawn he does again  [[{ "met": true, "row": "2. Would you show me how you work the iron?", "card": true, "at": 1067 }, true, "\"Your arm\'s done for today, whatever you say. Come back tomorrow.\"", { "met": true, "row": "", "card": false, "at": 1076 }, false, "full", { "met": true, "row": "2. Would you show me how you work the iron?", "card
    - FAIL TL6 every lesson has its person, met on foot and asked by the key; the next one stands in for one the war has called away  [wrong [["charm", { "met": true, "row": "", "card": false, "at": 1000 }, "\"First, stop looking at what you want. They can see you looking. Now, what is this worth? No. What is it worth to me?\""]]; ["smithing: orin_forge 11:09 (-19, 14)", "trade: maelis_coin 16:33 (12, -17)", "charm: marta_
    - base fab4e31a8: still to run
- `test_wild_road_party` rc 1, 133 s, 0 SCRIPT ERROR, peak 4704 MB, 1 beside at start
    - FAIL RP1 a trip from the waystone arrives to a road party standing  [[":no trip on the card: [\"pay\", \"refuse\", \"leave\"] (HUD \'\')"]]
    - base fab4e31a8: green 488 s
- `test_wild_hunt_journey` rc -9 (killed, memory?), 360 s, 0 SCRIPT ERROR, peak 5136 MB, 1 beside at start
    - no FAIL line; last lines:
    -   stalk close: he (151.0, 45.0), herd (135.0, 26.0), nearest 14 m, state 0, wind to (0.67, 0.74), frights { "smelled": 3, "heard": 6 }, clock d2 10:32, wall 310 s
    -   shot 2 with recurve_bow at 14 m: {  }
    -   stalk try: he (151.0, 45.0), herd (134.0, 20.0), nearest 22 m, state 2, wind to (0.67, 0.74), frights { "smelled": 3, "heard": 6 }, clock d2 10:34, wall 312 s
    -   stalk round: he (151.0, 45.0), herd (134.0, 20.0), nearest 22 m, state 2, wind to (0.67, 0.74), frights { "smelled": 3, "heard": 6 }, clock d2 10:34, wall 312 s
    -   stalk downwind: he (153.0, 45.0), herd (136.0, 17.0), nearest 29 m, state 2, wind to (0.67, 0.74), frights { "smelled": 3, "heard": 6 }, clock d2 10:35, wall 313 s
    -   [d2 10:40 +1180m] (151,39) East Terraced Farmlands |  | (ten-minute mark) => doing:  | prompt '' | panel '' |  | slow 52 ms
- `test_wild_hunt_journey` rc 1, 568 s, 0 SCRIPT ERROR, peak 5074 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 7 shots, from 17 m; 10.03 -> 10.03; last hit {  }]
    - FAIL HJ7 a wounded one can be followed: the marks end where it lies  [0 marks, widest gap 0.0 m, -1 m from the shot; ground 10.03]
    - FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[] -> []; n 10.03 10.03; meat 0 -> 0, hides 0; []]
    - FAIL HJ9 one buyer takes the meat and the hides, the same afternoon  [0 for the meat, 0 for the hides; d2 14:22; "Deer by Stag Hollow, some 140 paces east. Look for the prints there." The bow is on quick key 4. Hold to draw, let go to loose.]
    - base fab4e31a8: RED too (rc 1): FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 1 shots, from 14 m; 10.03 -> 9.03; last hit { "id": 1099511628352, "species": "deer", "cost": 59.6, "dead":  464 s
- `test_wild_road_party: a second time` rc 1, 133 s, 0 SCRIPT ERROR, peak 4710 MB, 1 beside at start
    - FAIL RP1 a trip from the waystone arrives to a road party standing  [[":no trip on the card: [\"pay\", \"refuse\", \"leave\"] (HUD \'\')"]]
    - base fab4e31a8: still to run
- `test_life_regard` rc 10, 3371 s, 0 SCRIPT ERROR, peak 5312 MB, 1 beside at start
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: A face I know. I'll skip the speech I give to strangers. | brannoc: There you are. I've heard your name twice this week, and neither time in a curse.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
    - FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: There you are. I've heard your name twice this week, and neither time in a curse. | { "guard": "NOT OF THE POOL: Evening, morning, whatever it is. You\'re one who turns up.", "trader": "NOT OF THE POOL: Someone spoke well of you at this very counter. I didn\'t argue." } | brannoc: You'll find folk nod firs
    - FAIL RG6 passing people, a word for the Warden through the bark gate
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: You could do worse than take the oath. We could do worse too. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: I was going to ask the next honest face. You'll do. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: People have stopped finishing the sentence when you walk in. You'll have noticed. | brannoc: They haven't struck you out of the book. They've stopped opening it at your page. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 2, "repeats": 0, "grammar": 10 }]
    - base fab4e31a8: still to run
- `test_wild_hunt_journey: a second time` rc 1, 609 s, 0 SCRIPT ERROR, peak 5178 MB, 1 beside at start
    - FAIL HJ6 stalked by keys, shot with the bow in hand; the ground is one short  [recurve_bow, 6 shots, from 13 m; 10.03 -> 10.03; last hit {  }]
    - FAIL HJ7 a wounded one can be followed: the marks end where it lies  [0 marks, widest gap 0.0 m, -1 m from the shot; ground 10.03]
    - FAIL HJ8 F9 brings back what lies there and the ground's number; dressed: meat and two hides  [[] -> []; n 10.03 10.03; meat 0 -> 0, hides 0; []]
    - FAIL HJ9 one buyer takes the meat and the hides, the same afternoon  [0 for the meat, 0 for the hides; d2 13:45; "Deer by Stag Hollow, some 140 paces east. Look for the prints there." The bow is on quick key 4. Hold to draw, let go to loose.]
    - base fab4e31a8: still to run
- `test_siege_own_town` rc 1, 418 s, 0 SCRIPT ERROR, peak 5302 MB, 1 beside at start
    - FAIL [FALL] the charge stood when the town was stormed, and the town has fallen  (charges 1, after 576 hours, owner 360287970189639681)
    - FAIL [FALL] a week under its new lord: remembered still, thought the less of, and the standing with the town as lost  (standing town 0 -> -139, realm 0 -> -163; 13 of 16 know, 13 think ill, opinions -140 -> -464, said ''; charges [], bounty 0, warrant {  })
    - base fab4e31a8: still to run
- `test_story_play_war` rc 1, 1256 s, 0 SCRIPT ERROR, peak 5704 MB, 1 beside at start
    - FAIL P8 the town says something of it  [[]]
    - base fab4e31a8: still to run
- `test_story_play_crown` rc 4, 1690 s, 0 SCRIPT ERROR, peak 5384 MB, 0 beside at start
    - FAIL P1 the lead found by its pin and taken up  [asks 8; []]
    - FAIL P2 the line ends as it was played, and the journal settles it  [ending= (of ["crowned"]) journal=]
    - FAIL P4 a quick save and load (F5, F9) in the middle, and the line went on  [{ "ending": "", "iterations": 154, "walks": 0, "sleeps": 90, "asks": 8, "meetings": 0, "days": 55, "saved": false }]
    - FAIL P10 the goal line names the meeting that is due  [[]]
    - base fab4e31a8: still to run
- `test_life_family_home` rc 1, 545 s, 0 SCRIPT ERROR, peak 5071 MB, 1 beside at start
    - FAIL FH2 wed: the spouse moves into the bought house, told once by its name  [home= moved=0 toast=]
    - base fab4e31a8: still to run
- `test_ws3_valley_talk_live` rc 1, 125 s, 0 SCRIPT ERROR, peak 4850 MB, 1 beside at start
    - CHECK FAIL L3 a topic choice answers on the panel ["I said a prayer for whoever came next, and that\'s you.", "Would you carry a word to Matron Edyth for me?"]
    - TEST ws3_valley_talk_live FAIL (11 checks, 1 failed)
    - base fab4e31a8: still to run
- `test_inn_town` rc 1, 228 s, 0 SCRIPT ERROR, peak 5335 MB, 1 beside at start
    - CHECK FAIL IT1 he is in the Flagon valley
    - base fab4e31a8: still to run
- `test_life_family_home: a second time` rc 1, 575 s, 0 SCRIPT ERROR, peak 5057 MB, 1 beside at start
    - FAIL FH2 wed: the spouse moves into the bought house, told once by its name  [home= moved=0 toast=]
    - base fab4e31a8: still to run
- `test_story_play_faith` rc 4, 1721 s, 0 SCRIPT ERROR, peak 5621 MB, 0 beside at start
    - FAIL P1 the lead found by its pin and taken up  [asks 8; []]
    - FAIL P2 the line ends as it was played, and the journal settles it  [ending= (of ["fraud", "absorbed"]) journal=]
    - FAIL P4 a quick save and load (F5, F9) in the middle, and the line went on  [{ "ending": "", "iterations": 154, "walks": 0, "sleeps": 90, "asks": 8, "meetings": 0, "days": 55, "saved": false }]
    - FAIL P10 the goal line names the meeting that is due  [[]]
    - base fab4e31a8: still to run
- `test_life_family_home:More pressed, rows printed` rc 1, 555 s, 0 SCRIPT ERROR, peak 5138 MB, 1 beside at start
    - FAIL FH2 wed: the spouse moves into the bought house, told once by its name  [home= moved=0 toast=]
    - base fab4e31a8: still to run
- `test_carters` rc 1, 165 s, 0 SCRIPT ERROR, peak 5147 MB, 1 beside at start
    - FAIL CA7 somebody of the town brings him the word --
    - base fab4e31a8: still to run
- `test_story_play_war: a second time` rc 1, 1209 s, 0 SCRIPT ERROR, peak 5658 MB, 1 beside at start
    - FAIL P8 the town says something of it  [[]]
    - base fab4e31a8: still to run

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_hud_layout | c8fdc7b2d | pass | 34 | 3.6 | 0 |
| test_first_descent | c8fdc7b2d | pass | 34 | 3.6 | 0 |
| test_db_judge | c8fdc7b2d | pass | 121 | 3.6 | 0 |
| test_big_foe_camera | c8fdc7b2d | pass | 46 | 3.6 | 0 |
| test_db_mouths | c8fdc7b2d | pass | 230 | 3.8 | 0 |
| test_quests_integrated | c8fdc7b2d | pass | 60 | 3.6 | 0 |
| test_ui_strings | c8fdc7b2d | pass | 34 | 3.6 | 0 |
| test_tight_camera | c8fdc7b2d | pass | 97 | 3.6 | 0 |
| test_ten_screens_host | c8fdc7b2d | pass | 44 | 3.6 | 0 |
| test_db_lord_halls | c8fdc7b2d | pass | 459 | 4.4 | 0 |
| test_lord_roofs | c8fdc7b2d | pass | 274 | 6.1 | 0 |
| test_db_boss_duels | c8fdc7b2d | pass | 656 | 5.7 | 0 |
| test_valley_matters | c8fdc7b2d | pass | 173 | 5.1 | 0 |
| test_pleas_play | c8fdc7b2d | pass | 324 | 5.5 | 0 |
| test_life_stealth | c8fdc7b2d | pass | 219 | 5.1 | yes |
| test_near_things | c8fdc7b2d | pass | 97 | 4.1 | 0 |
| test_gear_through_play | c8fdc7b2d | pass | 40 | 3.6 | 0 |
| test_falls_rim | c8fdc7b2d | pass | 89 | 4.8 | 0 |
| test_errands | c8fdc7b2d | pass | 48 | 3.5 | 0 |
| test_person_foe | c8fdc7b2d | pass | 60 | 3.6 | 0 |
| test_errands_by_screen | c8fdc7b2d | pass | 206 | 5.3 | 0 |
| test_quest_where | c8fdc7b2d | pass | 131 | 4.6 | 0 |
| test_life_law | c8fdc7b2d | pass | 480 | 5.3 | yes |
| test_watch_sets_out | c8fdc7b2d | pass | 40 | 3.6 | 0 |
| test_valley_soak | c8fdc7b2d | pass | 169 | 5.3 | yes |
| test_crag_camp | c8fdc7b2d | pass | 196 | 4.8 | 0 |
| test_a_fight_won | c8fdc7b2d | pass | 52 | 3.6 | 0 |
| test_we_shelter_journey | c8fdc7b2d | pass | 301 | 5.3 | 0 |
| test_we_open_sky_journey | c8fdc7b2d | pass | 313 | 5.8 | yes |
| test_story_ends_by_keys | c8fdc7b2d | pass | 62 | 3.6 | 0 |
| test_life_family_home -- why no talk opens | c8fdc7b2d | pass | 345 | 5.3 | yes |
| test_life_family_home -- REALM_TEST_AS_BEFORE=1 | c8fdc7b2d | pass | 343 | 5.2 | yes |
| test_story_play_crown -- the first story's rule off | c8fdc7b2d | pass | 933 | 5.6 | 0 |
| test_grain_carts | c8fdc7b2d | pass | 38 | 3.6 | 0 |
| test_monster_forms | c8fdc7b2d | pass | 42 | 3.6 | 0 |
| test_door_parking | c8fdc7b2d | pass | 367 | 6.5 | yes |
| test_hurt_on_the_way | c8fdc7b2d | pass | 171 | 4.6 | 0 |
