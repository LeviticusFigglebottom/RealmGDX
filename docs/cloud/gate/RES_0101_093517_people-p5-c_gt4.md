# Result 0101_093517_people-p5-c_gt4 (FINAL)
- branch: claude/prod-people-p5; run on 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_hamlet_play on 5c9bd12e: 7 of 9. HP3 is green as it stands** (what he has overheard counts now). **HP4 and HP6 were red by a fault of the game, and MQ has mended it (67aab64f46):** he has asked Winett this morning, is sent back to Winett with something new to ask, and the menu hides the question as one already asked today. With the questions opened he gets no answer, five times. It goes on with 451cd799 (0101_100624_people-p5-d), where that cure is in.
What I wrote here at 09:55 (the order of the play, the way back from the page) was not the cause; I ran both, neither cured HP4.

test_followups: superseded by 0101_100624_people-p5-d, see there (451cd799).

test_story_scene: GT8 plays it on the newer f03ba09a (0101_103911); not run here.
FINAL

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
