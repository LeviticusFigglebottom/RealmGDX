# Result 0101_110058_people-p5-sk2_gt4 (FINAL)
- branch: claude/prod-people-p5-sk; run on 7b067c0c; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**GT4 has test_errands_walked on 7b067c0c too.**

**test_errands_walked, test_followups, test_hamlet_book, test_hamlet_play, test_own_past, test_talk_menu, test_talk_scenes: not run here; superseded: asked again on the newer b42a4fa4 (0101_114029_people-p5-sk3), GT9 and GT6 have them.**
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_teachers_live | - | RED (exit 1) | 442 | 5.8 | 0 | - | 7b067c0c |

test_sk_teachers_live, the failing lines:
```
FAIL TL8 a book is bought at a stall  [waited 0 days, boards true, '']
FAIL TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a Well-Run Estate\"", {  }, true, 15, "[@interact] Look at the books"]]
FAIL TL10 F5 and F9 keep the lessons, the day's teachers, what was read and the book  [[["orin_forge"], ["estate_rolls"], 5, 15, 5, 0, 500] -> [["orin_forge"], ["estate_rolls"], 5, 15, 5, 0, 500]]
```
