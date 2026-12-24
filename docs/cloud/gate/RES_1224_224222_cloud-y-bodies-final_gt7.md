# RES 1224_224222_cloud-y-bodies-final_gt7
- **in work, 3 to go**, GT7, 2026-12-24 23:00 UTC. claude/cloud-y-bodies-country e9cb4dfeb. **Taken by GT7, 22:44 UTC: test_wild_places_reach, test_wild_places_journey, test_n_horse_e2e, test_place_bodies_stand parts 1 and 2.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

## Red
- `test_wild_places_journey` rc 1, 373 s, 0 SCRIPT ERROR, peak 4310 MB, 1 beside at start
    - FAIL WJ2 walking out to the shrine finds it: a toast, a journal line and a map pin  [toasts ["Found: The old battlefield", "Found: The wayside shrine", "Found: The hillfort"] found { "id": "wp:hillfort", "journal": "", "pin": "" }]

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_places_reach | e9cb4dfeb | pass | 269 | 4.0 | yes |
