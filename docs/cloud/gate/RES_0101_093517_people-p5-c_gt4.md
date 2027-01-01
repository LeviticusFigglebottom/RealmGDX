# Result 0101_093517_people-p5-c_gt4 (part, 09:53 UTC, 3 to come)
- branch: claude/prod-people-p5; run on 5c9bd12e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_hamlet_play (trial: whoever it concerns first, then the strangers) | - | RED (exit 1) | 542 | 5.6 | 0 | 2 | 5c9bd12e |

test_hamlet_play (trial: whoever it concerns first, then the strangers), the failing lines:
```
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "hewer": 1, "trace": 1, "quarrier": 6 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 7/9
```

To come: test_hamlet_play, test_story_scene, test_followups
