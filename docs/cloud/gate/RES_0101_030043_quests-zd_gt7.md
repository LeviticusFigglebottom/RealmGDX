# RES 0101_030043_quests-zd_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:06 UTC. claude/prod-quests-p4 6c6337701. **Taken by GT7, 03:20 UTC: test_wagon_and_boy, test_pad_first_hour, test_place_shortcuts, test_wild_places_reach.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 3 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

**test_pad_first_hour H09:** the horse is not the player's at the road's start (Bramble); every other row green. Asked for again in 0101_033434_quests-zh.
**test_place_shortcuts PS6 is old:** the same answer on plain fab4e31a8 (184 asked, 12 with a battle, 0 bodies' states).
**test_wild_places_reach WR3** (the standing stones: no prompt at 12 m, d1 15:57) is green on plain fab4e31a8; one run each, a second here follows.
**WR3 is green in the second run on the same commit,** so it comes and goes.

## Red
- `test_pad_first_hour` rc 1, 199 s, 0 SCRIPT ERROR, peak 5181 MB, 1 beside at start
    - FAIL [H09] the horse is the player's (Bramble, from the road's start) --
    - base fab4e31a8: still to run
- `test_place_shortcuts` rc 1, 109 s, 0 SCRIPT ERROR, peak 4594 MB, 1 beside at start
    - [FAIL] [PS6] the years since a battle, asked alone and out of all the lore  [184 asked, 12 with a battle, 0 bodies' states, 0 differ: []]
    - base fab4e31a8: RED too (rc 1): [FAIL] [PS6] the years since a battle, asked alone and out of all the lore  [184 asked, 12 with a battle, 0 bodies' states, 0 differ: []] 90 s
- `test_wild_places_reach` rc 1, 209 s, 0 SCRIPT ERROR, peak 4925 MB, 1 beside at start
    - FAIL WR3 the standing stones: the prompt is up where the explorer stood  [HUD '' at (136,133) 12 m from the place, d1 15:57, hp 100]
- `test_wild_places_reach` rc 0, 201 s, 0 SCRIPT ERROR, peak 4960 MB, 1 beside at start **green this time**
    - base fab4e31a8: green 195 s

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wagon_and_boy | 6c6337701 | pass | 124 | 4.8 | 0 |
