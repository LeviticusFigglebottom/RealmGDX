# Result 1231_224201_people-menu7-p4_gt10 (part, 2 to come, by GT10)
- branch: claude/prod-people-p4-menu @ c91375b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 1 red at the first run, 2 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 1

**Taken by GT10, 22:54 UTC: test_talk_named, test_life_regard, test_take_over_servant, test_take_over_lord, test_opening, test_valley_memory_journey.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_named | c91375b2 | pass | 389 | 5.5 | 0 |
| test_take_over_servant | c91375b2 | pass | 155 | 4.7 | 0 |
| test_take_over_lord | c91375b2 | pass | 161 | 4.8 | 0 |
| test_opening | c91375b2 | pass | 46 | 3.4 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | c91375b2 | **FAIL** rc=1 | 389 | 5.2 | 0 |

**test_valley_memory_journey [--fixed-fps 60]** @ c91375b2 (rc=1, 389 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan came in at Pellaemund. We had all stopped saying that it would. / Because of this: Leafshed, Year 2 — A missing caravan troubles Pellaemund / 24 Leafshed, Year 2 / At Pellaemund we have a missing caravan ]
FAIL MJ8 the next day it is put right without him, and the town speaks  [stage 1 how 2 | The gibbet by the road | The cage stands open on the grass. A few steps off there is a mound with a stone at its head. It has no name on it. The board has. The threat to Pellaemund was ended in the year 5, and this is how one of them ended. |  | ["tale", "book", "leave", "sit"] | TOWN: ]
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```
