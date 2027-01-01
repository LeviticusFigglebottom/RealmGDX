# RES 0101_020116_people-final-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 07:13 UTC. claude/prod-people-p4-join c21eafd45. **Taken by GT7, 02:11 UTC: test_talk_menu, test_fallen_ruler_told, test_kin_greets, test_talk_face_hamlet, test_followups, test_n_evening, test_every_script_loads.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

test_followups and test_every_script_loads: superseded by 0101_032323_people-last-p4; what began after 03:30 UTC ran on its commit 19d5eee48, as the table says.
**test_fallen_ruler_told FR04 on c21eafd45 is new:** green on plain fab4e31a8 (181 s). "While there is news the question stands there" answers [4, 1]: four pieces of news, the question seen once.
**test_kin_greets KG01 (19d5eee48), seed 11, seen in a run that was killed for memory and repeated below:** nobody comes on the first evening; Odile Vane's call is there ("state": "due", quiet to 2875170) and is not made.
**KG01 is out of date, not a fault (04:00 UTC, read in the code):** QUESTS has changed the rule on purpose. A past made in the creator is with one of the walked town's own, and "nobody calls him in the street, for his past is no first errand" (town_kin.gd, 6bb5f6e35 and after); the three calls stand "due" with "own": true and wait for him to speak of them. test_own_past covers the new way. KG01 to KG03 want a past that is not the town's own, or the new rule in their words.
What was not begun at 04:07 UTC and is asked for in 0101_040223_people-final3-p4 (bcfec17e2) runs there; the rest runs on that commit too, as the table says.
**test_n_evening ER4 (bcfec17e2):** one line has no words, for the quarter `burners`; every other row green.

## Red
- `test_fallen_ruler_told` rc 1, 155 s, 0 SCRIPT ERROR, peak 5100 MB, 1 beside at start
    - CHECK FAIL FR04 while there is news the question stands there [4, 1]
    - TEST fallen_ruler_told FAIL (8 checks, 1 failed)
    - base fab4e31a8: green 181 s
- `test_kin_greets` rc -9 (killed, memory?), 295 s, 0 SCRIPT ERROR, peak 5077 MB, 2 beside at start
    - CHECK FAIL KG01 seed 11 history_forged: somebody comes on the first evening [-1.0, 18.1333333333333, "", { "v": 1, "sid": "216172782113783817", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "vast", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
- `test_kin_greets` rc 1, 481 s, 0 SCRIPT ERROR, peak 5276 MB, 1 beside at start
    - CHECK FAIL KG01 seed 11 history_forged: somebody comes on the first evening [-1.0, 18.3333333333333, "", { "v": 1, "sid": "216172782113783817", "kind": "mentor", "pid": "0", "key": "odile_vane", "caller": "Odile Vane", "role": "", "world": "vast", "op": 35, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
    - CHECK FAIL KG01 seed 11 market_craft: somebody comes on the first evening [-1.0, 18.5, "", { "v": 1, "sid": "216172782113783817", "kind": "debt_owed", "pid": "0", "key": "marta_quillfeather", "caller": "Marta Quillfeather", "role": "", "world": "", "op": -15, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 120 }]
    - CHECK FAIL KG01 seed 11 culture_kin: somebody comes on the first evening [-1.0, 18.5166666666667, "", { "v": 1, "sid": "216172782113783817", "kind": "kin", "pid": "0", "key": "wendel_marsh", "caller": "Wendel Marsh", "role": "", "world": "", "op": 45, "state": "due", "step": 0, "start": 1996, "day": 1996, "quiet": 2875170, "own": true, "sum": 0 }]
    - TEST kin_greets_1 FAIL (6 checks, 3 failed)
    - base fab4e31a8: still to run
- `test_n_evening` rc 1, 141 s, 0 SCRIPT ERROR, peak 4062 MB, 1 beside at start
    - [FAIL] ER4 every line fills its names -- no words for the quarter burners
    - base fab4e31a8: still to run

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_talk_menu | c21eafd45 | pass | 436 | 6.3 | 0 |
| test_talk_face_hamlet | 19d5eee48 | pass | 139 | 4.9 | yes |
