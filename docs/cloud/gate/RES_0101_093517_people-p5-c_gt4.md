# Result 0101_093517_people-p5-c_gt4 (part, 10:04 UTC, 3 to come)
- branch: claude/prod-people-p5; run on 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_hamlet_play on 5c9bd12e: HP3 is green as it stands** (what he has overheard counts now: thank you), 7 of 9. **HP4 and HP6 are still red:** the goal says "ask Winett what lies in the cut", he goes to Winett five times, presses "I have some questions", and gets no answer.
Two things I wrote here at 09:55 are off: the order "first whoever it concerns" is not needed any more, and going back from the page of the questions (`menu:back`) does not cure HP4; I ran both. On a5ad306e, with my own way of opening the questions, Winett did answer, so I do not know yet whether it is the play or the menu of this sha. A run that prints his pages is next.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_hamlet_play (trial: whoever it concerns first, then the strangers) | - | RED (exit 1) | 542 | 5.6 | 0 | 2 | 5c9bd12e |
| test_hamlet_play | - | RED (exit 1) | 552 | 5.6 | 0 | 2 | 5c9bd12e |
| test_hamlet_play (trial: whoever it concerns first, and back to the first page) | - | RED (exit 1) | 546 | 5.4 | 0 | - | 5c9bd12e |

test_hamlet_play (trial: whoever it concerns first, then the strangers), the failing lines:
```
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "hewer": 1, "trace": 1, "quarrier": 6 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 7/9
```

test_hamlet_play, the failing lines:
```
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 7/9
```

test_hamlet_play (trial: whoever it concerns first, and back to the first page), the failing lines:
```
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "hewer": 1, "trace": 1, "quarrier": 6 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 7/9
```

To come: test_story_scene, test_followups, probe: what Winett offers
