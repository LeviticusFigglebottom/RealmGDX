# RES 1229_154754_ui-a9random_gt7
- **FINAL**, GT7, 2026-12-30 16:28 UTC. claude/prod-ui-a9-before **ca85c75fb** (run in a checkout of 86ae59887d with that commit's six test files laid in, which is all it adds). **Taken by GT7, 16:15 UTC: test_keys_random_walk, test_keys_random_walk_2, test_keys_random_walk_3, test_keys_random_walk_4**, behind the last five rows of gem-e.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- **The search finds nothing on the build the owner played, seeds 1, 2 and 3: 500 steps each, whenever nothing stands open he walks.** He was free to walk after 170, 159 and 158 of the 500 steps. The lane has since found the cause elsewhere (b3097d24e1: something put on from the pack), and asks this search anew with the pack in it (1229_165321_ui-packold, GT8).
- `test_keys_random_walk_4`: while it ran, GT7 laid the test files of 2ef5c793cc over the same checkout by mistake. Its scripts were already loaded, but take its row with that in mind; GT8 runs seed 4 anew.

## Red
- `test_keys_random_walk_4` rc -9 (killed, memory?), 353 s, 0 SCRIPT ERROR, peak 5451 MB, 1 beside at start
    - no FAIL line; last lines:
    - Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
    - InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 125 ms; the rest in the background
    - InnEvening: ready in 9942 ms { &"generate": 472, &"region": 6087, &"world_mesh": 1476, &"set": 669, &"people": 1238, &"total": 9942 }
    -   the people came after 0 ticks
    -   [PASS] KB0 :: he walks to begin with
    -   [PASS] KB0 :: and from his spot again

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_keys_random_walk_2 | ca85c75fb | pass | 426 | 5.4 | yes |
| test_keys_random_walk | ca85c75fb | pass | 442 | 5.4 | yes |
| test_keys_random_walk_3 | ca85c75fb | pass | 387 | 5.4 | yes |
