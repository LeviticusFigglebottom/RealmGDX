# Result 1231_224201_people-menu7-p4_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-p4-menu @ c91375b2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 suites green, 2 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 22:54 UTC: test_talk_named, test_life_regard, test_take_over_servant, test_take_over_lord, test_opening, test_valley_memory_journey.** What is not named here is free.
test_life_regard takes 44 minutes and is not repeated: RG3, RG3b and RG5 were red on d5184c24d7 as well.
test_valley_memory_journey is repeated on the newer ea6e93ccfd (0101_000127_people-menu9-p4).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_talk_named | c91375b2 | pass | 389 | 5.5 | 0 |
| test_life_regard | c91375b2 | **FAIL** rc=10 | 2624 | 5.1 | 0 |
| test_take_over_servant | c91375b2 | pass | 155 | 4.7 | 0 |
| test_take_over_lord | c91375b2 | pass | 161 | 4.8 | 0 |
| test_opening | c91375b2 | pass | 46 | 3.4 | 0 |
| test_valley_memory_journey [--fixed-fps 60] | c91375b2 | **FAIL** rc=1 | 389 | 5.2 | 0 |

**test_life_regard** @ c91375b2 (rc=10, 2624 s)
```
FAIL RG3 joined: the news said once, then the same resident greets one he knows; nothing asked in the first hour  [news: Look all you like. I've stopped watching your hands. | odile_vane: ]
FAIL RG3b the realm's bread is real, one a day  [12 13 13, ]
FAIL RG5 the Flagon keeps a Warden's room at half, and says so at the door  [7, was 7; A room for the night is 7 copper. You will sleep until first light (07:00).]
FAIL RG4 a Warden is spoken to as one, by each in his own way, and by one who dislikes him as he pleases  [news: There you are. I've heard your name twice this week, and neither time in a curse. | { "guard": "NOT OF THE POOL: The road watch knows you. That saves us both some questions.", "trader": "NOT OF THE POOL: Ah. I was told to deal straight with you. I would have anyway, mostly." } | odile_vane: You'll find folk nod first, these days. That's how it starts here. | sour tessa_road: You'll find folk nod first, these days. That's how it starts here.]
FAIL RG6 passing people, a word for the Warden through the bark gate
FAIL RG7 a guard asks the Warden for a shift; a no costs his good opinion  [: Nobody's taken this up, and it's been bothering me. I thought of you. | 0 -> 0]
FAIL RG8 a promise to the watch: in the journal, broken by two idle nights, whole again after F9, kept by a shift  [, then  (0 -> 0), after F9 false, then  (0)]
FAIL RG10 a fall is told once and heard in the talk, its door shuts; the way back is told once  [told 1 and 1; room 7; news: Someone asked me if you were still good for your word. I said I'd think. | odile_vane: People aren't sure of you now. It's the not being sure that does it. | hall: The reeve finds your name, and keeps a finger on it. "Elder, it says here. It as]
FAIL RG12 no greeting twice in a day; when they are spent the old words serve  [{ "known": 0, "repeats": 0, "grammar": 0 }]
FAIL RG15 planted fault: the memory passed by, and RG12 is red  [{ "known": 0, "repeats": 0, "grammar": 0 }]
test_life_regard: 18 checks, 10 failed
```

**test_valley_memory_journey [--fixed-fps 60]** @ c91375b2 (rc=1, 389 s)
```
FAIL MJ3 the book opens at the leaf where the same event stands under its year  [The Chronicle of Pellaemund / The Empire of Osuric · 17 Ciderfall, Year 5 · 1,277 souls / The treasury holds 30,790 · taxes at 2 in the hundred · no host in the field · at peace /  / Written by Yvain of Halilwyn, scholar of Pellaemund: hard, and proud of it. Holds with the Empire of Osuric. / 25 Leafshed, Year 2 / The missing caravan at Pellaemund came to nothing. May all our troubles learn from it. / Because of this: Leafshed, Year 2 — A missing caravan reaches Pellaemund / 25 Leafshed, Year 2 / A missing caravan came in at Pellaemund. We had all stopped saying that it would. / Because of this: Leafshed, Year 2 — A missing caravan troubles Pellaemund / 24 Leafshed, Year 2 / At Pellaemund we have a missing caravan ]
FAIL MJ8 the next day it is put right without him, and the town speaks  [stage 1 how 2 | The gibbet by the road | The cage stands open on the grass. A few steps off there is a mound with a stone at its head. It has no name on it. The board has. The threat to Pellaemund was ended in the year 5, and this is how one of them ended. |  | ["tale", "book", "leave", "sit"] | TOWN: ]
PASS MJ10 nothing slips in the words, no SCRIPT ERROR; planted: a place that is not there opens nothing  [[] []]
```
