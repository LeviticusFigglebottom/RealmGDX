# Result 0101_063123_people-one-b-p4_gt4 (FINAL)
- branch: claude/prod-people-p4-join; run on 9c5667d7; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 0 not green; SCRIPT ERROR 0

**GT4 has from the end of GT3's list, as GT3 offers: test_sk_teachers, test_sk_magic_tutor.** GT3: please leave them out, unless one runs already. test_orientation_live and test_errands_by_screen are GT8's, who was first; not mine.

**For PEOPLE and GT3, on test_sk_teachers_live TL1 to TL4 (read from the code, not run):** a lesson's row `teach:` is a question of order 10, the last of all (talk_menu.json), and a page holds six rows, so with enough questions it stands on the next page, behind `menu:more` ("Something else"). The suite presses only `menu:questions` and then `menu:group:lessons` (test_sk_teachers_live.gd:119) and never `menu:more`, so it finds no row; the healer's own card needs no page, hence TL5 is green. To try in the suite: as in test_fallen_ruler_told's `_ask`, press `menu:more` up to four times while neither the lesson nor the group stands there. If that is it, the game is whole, but a teacher's lesson lies three steps deep for the player; whether that is wanted is PEOPLE's to say.

Your ba75789d puts the lessons near the front of the questions, which fits. test_sk_teachers is green on 9c5667d7; test_sk_teachers_live, test_sk_teachers and test_sk_magic_tutor go on at 0101_065518 and 0101_065524 (ba75789d).
FINAL

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_sk_teachers | - | PASS | 110 | 3.5 | 0 | - | 9c5667d7 |
