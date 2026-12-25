# RES 1225_093002_unlisted-wide_gt7
- **FINAL**, GT7, 2026-12-25 21:08 UTC. claude/cloud-z-batch9 e6a20152c. **Taken by GT7, 09:27 UTC: test_dress_countries, test_settlement_tiers, test_settlement_planner, test_poi_setpieces, test_first_look, test_z_long_play.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- `test_z_long_play` LP4: of 14 bands over 30 days only S16: static memory grows by 362 KB a day late in the run (128 allowed; 147 on next5 in Z's notes of 23 December).
- `test_dress_countries`: two breaches, both in a frozen country (seed 1: the inn of hamlet_1 has no hitching rail; seed 5: a bare plot in hamlet_2).
- `test_poi_setpieces`: a letter at the roadside_shrine reads "since its desecration at the wayside shrine" (the row wants something else of it, whole line below); the border post at (805, -186) floats at 5 columns by up to 0.49 m.

## Red
- `test_dress_countries` rc 1, 145 s, 0 SCRIPT ERROR, peak 3025 MB, 2 beside at start
    - FAIL seed 1 frozen: 1 breaches in 3 settlements ["settlement_hamlet_1: the inn settlement_hamlet_1_b0 has no hitching rail"]
    - FAIL seed 5 frozen: 1 breaches in 3 settlements ["settlement_hamlet_2: the plot of settlement_hamlet_2_b5 is bare (0 pieces)"]
    - SUMMARY FAILED (2 breaches in 108 settlements of 36 countries)
- `test_poi_setpieces` rc 1, 320 s, 0 SCRIPT ERROR, peak 3780 MB, 2 beside at start
    - FAIL clue: roadside_shrine (letter) reads and points to dungeon:site_6: "A letter, rain-spotted, weighed down under a stone. "... since its desecration at the wayside shrine ..." west of here, some 100 paces, the ground opens on a way down into the dark."
    - FAIL landforms: grown set pieces on the page ground (seeds 1-2): 53254 columns at 0.5 m, 5 floating, 0 buried ["lakeland 2 poi_border_post_805_186: 1 floating (gap 0.47 m), 0 buried (0.00 m)", "redrock_canyon 2 poi_border_post_805_186: 4 floating (gap 0.49 m), 0 buried (0.00 m)"]
    - RESULT: FAIL
- `test_z_long_play` rc 1, 1257 s, 0 SCRIPT ERROR, peak 4710 MB, 1 beside at start
    - FAIL LP4 the P soak's bands hold over 30 days (14 bands)  [["S16"]]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_settlement_planner | e6a20152c | pass | 228 | 3.0 | 0 |
| test_settlement_tiers | e6a20152c | pass | 325 | 3.1 | 0 |
| test_first_look | e6a20152c | pass | 169 | 4.5 | yes |
