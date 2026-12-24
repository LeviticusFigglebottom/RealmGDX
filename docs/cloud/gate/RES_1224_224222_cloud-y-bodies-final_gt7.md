# RES 1224_224222_cloud-y-bodies-final_gt7
- **in work, 2 to go**, GT7, 2026-12-24 23:29 UTC. claude/cloud-y-bodies-country e9cb4dfeb. **Taken by GT7, 22:44 UTC: test_wild_places_reach, test_wild_places_journey, test_n_horse_e2e, test_place_bodies_stand parts 1 and 2.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 3 suites.

- **`test_wild_places_journey` WJ2:** the toast "Found: The wayside shrine" does come, but the test holds the last found, `wp:hillfort`, which came into view on the same walk and has no journal line and no pin in what the test reads. Either the hillfort is found without its line and pin, or the test must ask for the shrine by name. It was green on join8 2d5f2a343 (GT6).
- `test_place_bodies_stand` part 1 was killed for memory after 280 s (three country journeys of 4 GB at once), no verdict; it runs again.
- `test_n_horse_e2e` is green here: HK07, red on join7, is cured.

## Red
- `test_wild_places_journey` rc 1, 373 s, 0 SCRIPT ERROR, peak 4310 MB, 1 beside at start
    - FAIL WJ2 walking out to the shrine finds it: a toast, a journal line and a map pin  [toasts ["Found: The old battlefield", "Found: The wayside shrine", "Found: The hillfort"] found { "id": "wp:hillfort", "journal": "", "pin": "" }]
- `test_place_bodies_stand:part1` rc -9 (killed, memory?), 280 s, 0 SCRIPT ERROR, peak 3886 MB, 2 beside at start
    - no FAIL line; last lines:
    - ValleyWorld arrival: Actor1001 held at (-414.31, 7.94, 276.36) until the ground there is live
    -     HITCH 11034 ms at d1 15:04 ()
    -     HITCH 5755 ms at d1 15:04 ()
    -     HITCH 5238 ms at d1 15:04 ()
    -     HITCH 4148 ms at d1 15:04 ()
    -     HITCH 8124 ms at d1 15:04 ()

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_places_reach | e9cb4dfeb | pass | 269 | 4.0 | yes |
| test_n_horse_e2e | e9cb4dfeb | pass | 411 | 4.4 | yes |
