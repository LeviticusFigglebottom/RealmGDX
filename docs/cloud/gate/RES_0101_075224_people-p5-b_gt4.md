# Result 0101_075224_people-p5-b_gt4 (FINAL)
- branch: claude/prod-people-p5; run on a5ad306e; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 2 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_followups | --fixed-fps 60 | PASS | 85 | 5.3 | 0 | - | a5ad306e |
| test_story_scene | - | PASS | 48 | 3.4 | 0 | - | a5ad306e |
| test_hamlet_play | - | RED (exit 1) | 790 | 5.7 | 0 | 2 | a5ad306e |

test_hamlet_play, the failing lines:
```
FAIL HP3 one who has no part in it says whom to ask; the journal has it, and its place  [ | ]
FAIL HP4 the goal led him to its people, outside, and into Uliamund  [{ "quarrier": 6, "hewer": 1, "trace": 1 } marks ["rich", "returned", "met_quarrier", "knew", "met_hewer", "found"]]
FAIL HP6 it ends by his word: ''; the village looks other than it did  [ | ["cart_body", "rubble", "rubble", "rubble"]]
SUMMARY 6/9
```
