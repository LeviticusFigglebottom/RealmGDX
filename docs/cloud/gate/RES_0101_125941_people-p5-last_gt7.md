# RES 0101_125941_people-p5-last_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 13:36 UTC. claude/prod-people-p5-ready 1a87d2ffe. **Taken by GT7, 13:01 UTC: test_sk_teachers_live, test_grammar_fixes, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_sk_teachers_live, TL9: red twice here in the same words, so it is steady, and not new with this commit:** red too on c3bf45a37 (RES_0101_131352) and on b2011ff80 (GT8, RES_0101_131355, who looks into it). One part of it fails: with Lore 2 he presses E at the shelf and the row "read" (too hard, with its hint) is not found 4 frames later. With Lore 3 he reads the rolls where they stand, once. Everything else in the suite is green.

## Red
- `test_sk_teachers_live` rc 1, 409 s, 0 SCRIPT ERROR, peak 5691 MB, 1 beside at start
    - FAIL TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a Well-Run Estate\"", {  }, true, 15, "[@interact] Look at the books"]]
- `test_sk_teachers_live: a second time` rc 1, 423 s, 0 SCRIPT ERROR, peak 5624 MB, 1 beside at start
    - FAIL TL9 the rolls on the shelf of the Hartley house are read where they stand, once  [[true, "[@interact] Look at the books", "Rowan Ash\'s ledgers, brought home from the granary. In the margin of one he has worked out how long until he may retire. He is nineteen.", "[@interact] Read \"Rolls of a Well-Run Estate\"", {  }, true, 15, "[@interact] Look at the books"]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_grammar_fixes | 1a87d2ffe | pass | 50 | 3.7 | 0 |
| test_every_script_loads | 1a87d2ffe | pass | 135 | 3.7 | 0 |
