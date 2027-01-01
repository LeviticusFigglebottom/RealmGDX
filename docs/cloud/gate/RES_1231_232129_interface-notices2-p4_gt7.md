# RES 1231_232129_interface-notices2-p4_gt7
- **in work, 2 to go**, GT7, 2027-01-01 00:15 UTC. claude/prod-interface-p4 cce2f2115. **Taken by GT7, 23:24 UTC: test_n_rv_words_e2e, test_killing_in_the_hall, test_we_sight_journey, test_life_law_country, test_sk_teachers_live.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

**test_n_rv_words_e2e: 22 of 23; the red row is ERRORS alone,** 338 times the engine's "Rect2 size is negative" out of `valley_hud.gd:1043` (_update_said, has_point).
The line is new since batch 11 (56c21c6b9). It asks a page of `_root.size` drawn in by 20 px; headless that page is 2 by 2, so the rectangle turns negative. **Only without a window, not in the player's game;** but every headless suite in which somebody calls out will count it. Mend: `seen = room.x > 40.0 and room.y > 40.0 and Rect2(...)`.

## Red
- `test_n_rv_words_e2e` rc 1, 197 s, 0 SCRIPT ERROR, peak 4864 MB, 0 beside at start
    - [FAIL] ERRORS :: 0 SCRIPT ERROR in the run -- ["rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "rect2.h:189 has_point Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size
- `test_we_sight_journey` rc 1, 151 s, 0 SCRIPT ERROR, peak 4793 MB, 1 beside at start
    - FAIL J7 no script errors, no orphans  [["./core/math/rect2.h:189 has_point: Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "./core/math/rect2.h:189 has_point: Rect2 size is negative, this is not supported. Use Rect2.abs() to get a Rect2 with a positive size. ", "./core/math/rect2.h: orphans 0 of 0]
- `test_killing_in_the_hall` rc 1, 849 s, 0 SCRIPT ERROR, peak 5123 MB, 1 beside at start
    - FAIL KH11 what somebody cries while they live is heard, at once  [[[], []]]
    - FAIL KH9 who is dead calls nobody: orin_forge  [[true, false, [], [], false, []]]
    - FAIL KH9 PLANTED: the dead call: orin_forge  [[true, false, [], [], false, []]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
