# RES 0101_040223_people-final3-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 10:58 UTC. claude/prod-people-p4-join bcfec17e2. **Taken by GT7, 04:06 UTC: test_fallen_ruler_told, test_first_evening_hall, test_followups, test_life_regard, test_orientation_live, test_talk_after_a_farewell, test_talk_face_valley, test_talk_scenes, test_town_pride_journey, test_trade_and_talk_small.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

**test_fallen_ruler_told FR04, red on bcfec17e2 as on c21eafd45, green on plain fab4e31a8: three of four people who have news cannot be asked for it.** The row is [people with news, of them those with the question on a page] = [4, 1]. The test opens "I have some questions.", turns "more" up to four times and passes the row's other first answer, and still `topic:rumours` stands with one of four. `DialogueService.has_news` says yes for all four. So either the page rule (TalkMenu) drops or hides the row for the other three, or has_news counts what the host does not offer. Seen by the player as: the town has news and nobody can be asked.
**test_first_evening_hall stops on the stair: a talk opens by itself while he climbs to bed.** He has the key (EH5), goes up at 18:07, and at the stair (-28.2, 4.6, -22.1) "dialogue,talk" is open; the goal goes empty and the line stands at "crag", so it is Ser Aldric who has spoken to him, unasked, in passing. On the quests branch alone (6c6337701 and before) the suite is green, so it comes with the join. For a player: on his way to bed he is stopped in the middle of the stair.
**test_life_regard on bcfec17e2: nine rows red** (RG1, 3, 3b, 7, 8, 9, 10, 11, 15). On plain fab4e31a8 only RG3b and RG4 are. What they share: nothing that rests on who he is gets said or asked when he is greeted (RG7's guard asks for no shift, RG9's townsman for no motion, RG1 and RG11 hear nothing from Brannoc). The run on Z's tip without the menu (c035ed059, 0101_044907) comes next here and says whose it is.
**test_town_pride_journey PJa3, PJb3, PJc3 (bcfec17e2):** in all three hamlets of eight people spoken to nobody speaks of what their place is proud of (0 of 8, 0 of 8, 0 of 8). It looks like test_life_regard's: a greeting no longer carries what it used to. A run on plain fab4e31a8 and one on PEOPLE's READY c624268b0 follow.
**05:50 UTC, town_pride on plain fab4e31a8: green, but by a hair** (1, 1 and 2 of eight people speak of it; the row wants one). With the menu 0, 0 and 0, twice the same. Three hamlets at nought in two runs is more than chance would easily give, and still each row hangs on one person; twenty people asked instead of eight would settle it.

## Red
- `test_fallen_ruler_told` rc 1, 135 s, 0 SCRIPT ERROR, peak 5112 MB, 1 beside at start
    - CHECK FAIL FR04 while there is news the question stands there [4, 1]
    - TEST fallen_ruler_told FAIL (8 checks, 1 failed)
    - base fab4e31a8: still to run
- `test_first_evening_hall` rc 1, 213 s, 0 SCRIPT ERROR, peak 5373 MB, 1 beside at start
    - FAIL STOP the driver waits for: the stair's head -- ["", "dialogue,talk", "", (-28.24094, 4.588006, -22.12568), "crag"]
    - base fab4e31a8: still to run
- `test_life_regard` rc 9, 1637 s, 0 SCRIPT ERROR, peak 5296 MB, 1 beside at start
    - FAIL RG1 a stranger is greeted as strangers are, and asked nothing  [brannoc: ]
    - FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Look all you like. I've stopped watching your hands. | brannoc: Twice in one day.]
    - FAIL RG3b the realm's bread is real, one a day  [12 12 12, ]
    - FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Straight answer, then: all quiet, two men short, no one hurt. | 0 -> 0]
    - FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
    - FAIL RG9 a townsman asks the Elder for a motion; his yes puts it before the council; two asks a day at most  [: Have you a pair of hands and an hour? I'm short of both. | motions 0 -> 0 | asks 0]
    - FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 2; room 7; news: You'll notice I'm watching your hands again. Habit. | brannoc:  | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
    - FAIL RG11 an Elder with a warrant out is spoken to as a wanted man, and asked nothing  [brannoc: ]
    - FAIL RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 12, "repeats": 0, "grammar": 0 }]
    - base fab4e31a8: still to run
- `test_town_pride_journey` rc 1, 616 s, 0 SCRIPT ERROR, peak 5917 MB, 1 beside at start
    - FAIL PJa3 Draunbrook: of 8 people 0 speak of it, 1 of a neighbour's
    - FAIL PJb3 Ithenholt: of 8 people 0 speak of it, 1 of a neighbour's
    - FAIL PJc3 Fenothas: of 8 people 0 speak of it, 0 of a neighbour's
    - TOWN PRIDE: 3 FAILED
    - base fab4e31a8: green 624 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_followups | bcfec17e2 | pass | 52 | 5.6 | 0 |
| test_orientation_live | bcfec17e2 | pass | 207 | 5.2 | 0 |
| test_talk_after_a_farewell | bcfec17e2 | pass | 36 | 3.5 | 0 |
| test_talk_face_valley | bcfec17e2 | pass | 97 | 4.7 | yes |
| test_talk_scenes | bcfec17e2 | pass | 141 | 5.9 | 0 |
| test_trade_and_talk_small | bcfec17e2 | pass | 167 | 4.7 | 0 |
