# RES 1224_205607_cloud-y-join8_gt7
- **in work, 1 to go**, GT7, 2026-12-24 21:22 UTC. claude/cloud-y-join8 2d5f2a343. **Taken by GT7, 20:57 UTC: test_wild_country_places, test_wild_country_nests, test_wild_scenic_reach, test_wild_places_reach.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

## Red
- `test_wild_places_reach` rc 1, 284 s, 0 SCRIPT ERROR, peak 3776 MB, 2 beside at start
    - FAIL WR4 the wolf den: the prompt is up where the explorer stood, and the act changes something  [[@interact] Creep up to the wolf den | ids [] |  | pins 7 -> 7 | warned false | at (120,137) 13 m from the place, d1 16:03, hp 100]
    - FAIL WR7 every prompt E answered opened its card or said its words (no act without words)  [["[@interact] Creep up to the wolf den ->  ()"]]

## Green (seconds)
test_wild_country_nests 321 (orphans/leak lines), test_wild_scenic_reach 304 (orphans/leak lines)
