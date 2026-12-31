# Result 1231_234431_people-menu8-p4_gt6 (part, 3 to come, by GT6)
- branch: claude/prod-people-p4-menu2 @ 7aeca291; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 3 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

taken by GT6: suites test_valley_memory_journey, 23:45 UTC. **What is not named here is free.**

Besides, not asked for: test_n_known_e2e, test_fallen_ruler_told and test_town_voices_live, the three that showed the silent towns on 6b2a4c5a and c91375b2 (RES_1231_192004_people-menu2-p4_gt6). This commit gives what people remember of the day a rank of its own (`memory`, 9).

**test_valley_memory_journey on 7aeca291: 10 of 11, MJ3 red alone**: "Find the year in the Chronicle" does not open the book at the leaf where the same event stands under its year. MJ7 and MJ8, where the townspeople speak of the place, are green with the new menu.
**MJ3 is old and no branch's of tonight:** the same row on 9ea60e94 (25 December), 6cde8006 and e7710a3f; from the carved stone the book opens at another year than the stone's event. A player sees it.
**MJ8 ("the next day it is put right without him, and the town speaks") was red on c91375b2 (GT10, 1231_224201) and is green here:** the rank of `memory` works for this case.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_memory_journey [--fixed-fps 60] | 7aeca291 | **FAIL** rc=1 | 409 | 5.3 | 0 |

**test_valley_memory_journey [--fixed-fps 60]** @ 7aeca291 (rc=1, 409 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```
