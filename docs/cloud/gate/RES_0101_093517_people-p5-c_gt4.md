# Result 0101_093517_people-p5-c_gt4 (part, 10:02 UTC, 2 to come)
- branch: claude/prod-people-p5; run on 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 3 not green; SCRIPT ERROR 0

**test_hamlet_play here needs two things more than the questions you now press (my trials, each shown by a run):**
1. In the play, first whoever it concerns, then the strangers: `await _with(run, String(HamletBook.goal(run)["who"]))` before `await _ask_anybody(run, rec)`. Nobody may be asked about a matter he has not heard of (MQ 35c76373c9). With it HP3 is green.
2. In the library, `say` stays on the page of the questions when its row is not there; what he can do for Winett ("shut", "dig", "rebuild") stands on the first page, so HP4 and HP6 stay red. After the questions are leafed through without finding it: `if not rs.has(id) and rs.has(TalkMenu.BACK): await say(TalkMenu.BACK); rs = rows()`. This is being run now.
Neither is a fault of the game.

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

To come: test_story_scene, test_followups
