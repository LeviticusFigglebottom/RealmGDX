# RES 0101_040223_people-final3-p4_gt7
- **in work, 6 to go**, GT7, 2027-01-01 04:44 UTC. claude/prod-people-p4-join bcfec17e2. **Taken by GT7, 04:06 UTC: test_fallen_ruler_told, test_first_evening_hall, test_followups, test_life_regard, test_orientation_live, test_talk_after_a_farewell, test_talk_face_valley, test_talk_scenes, test_town_pride_journey, test_trade_and_talk_small.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_fallen_ruler_told FR04, red on bcfec17e2 as on c21eafd45, green on plain fab4e31a8: three of four people who have news cannot be asked for it.** The row is [people with news, of them those with the question on a page] = [4, 1]. The test opens "I have some questions.", turns "more" up to four times and passes the row's other first answer, and still `topic:rumours` stands with one of four. `DialogueService.has_news` says yes for all four. So either the page rule (TalkMenu) drops or hides the row for the other three, or has_news counts what the host does not offer. Seen by the player as: the town has news and nobody can be asked.
**test_first_evening_hall stops on the stair: a talk opens by itself while he climbs to bed.** He has the key (EH5), goes up at 18:07, and at the stair (-28.2, 4.6, -22.1) "dialogue,talk" is open; the goal goes empty and the line stands at "crag", so it is Ser Aldric who has spoken to him, unasked, in passing. On the quests branch alone (6c6337701 and before) the suite is green, so it comes with the join. For a player: on his way to bed he is stopped in the middle of the stair.

## Red
- `test_fallen_ruler_told` rc 1, 135 s, 0 SCRIPT ERROR, peak 5112 MB, 1 beside at start
    - CHECK FAIL FR04 while there is news the question stands there [4, 1]
    - TEST fallen_ruler_told FAIL (8 checks, 1 failed)
- `test_first_evening_hall` rc 1, 213 s, 0 SCRIPT ERROR, peak 5373 MB, 1 beside at start
    - FAIL STOP the driver waits for: the stair's head -- ["", "dialogue,talk", "", (-28.24094, 4.588006, -22.12568), "crag"]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_followups | bcfec17e2 | pass | 52 | 5.6 | 0 |
| test_orientation_live | bcfec17e2 | pass | 207 | 5.2 | 0 |
