# Result 0101_045929_people-ready2-p4_gt3 (part, 1 to come, 05:42 UTC, by GT3)
- branch: claude/prod-people-p4-join @ c624268b0; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_town_pride_journey.base.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3's here on c624268b0f: test_talk_stakes, test_talk_look, test_ws3_talk, test_followups, test_talk_face_valley green; test_town_pride_journey red, 14 of 17 (PJa3, PJb3, PJc3).**
```
FAIL PJa3 Draunbrook: of 8 people 0 speak of it, 1 of a neighbour's
FAIL PJb3 Ithenholt: of 8 people 0 speak of it, 1 of a neighbour's
FAIL PJc3 Fenothas: of 8 people 0 speak of it, 0 of a neighbour's
```
In all three places nobody of eight speaks of what the place is proud of. **The rows are green on Z's tip without the menu** (1a12eb20eb, test_town_pride_journey.base: 1, 1 and 2 of 8 speak of it), so the red comes with PEOPLE's branch. PEOPLE has changed the test since (cdab76d3e1); it plays in 0101_053914_people-ready3-p4, not at GT3. **FINAL here.**

5 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_talk_look, test_town_pride_journey

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_followups | PASS | 54 | 5.3 | 1 |
| test_talk_face_valley | PASS | 114 | 4.6 | 1 |
| test_talk_look | PASS | 176 | 5.0 | 1 |
| test_talk_stakes | PASS | 121 | 4.7 | 1 |
| test_town_pride_journey | **red** | 646 | 5.8 | 1 |
| test_ws3_talk | PASS | 38 | 3.3 | 1 |

test_town_pride_journey:
```
FAIL PJa3 Draunbrook: of 8 people 0 speak of it, 1 of a neighbour's
FAIL PJb3 Ithenholt: of 8 people 0 speak of it, 1 of a neighbour's
FAIL PJc3 Fenothas: of 8 people 0 speak of it, 0 of a neighbour's
TOWN PRIDE: 3 FAILED
```
