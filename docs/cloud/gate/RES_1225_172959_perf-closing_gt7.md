# RES 1225_172959_perf-closing_gt7
- **FINAL**, GT7, 2026-12-25 20:25 UTC. claude/prod-perf-orphans 9a202aef1. **Taken by GT7, 17:35 UTC: test_every_script_loads, test_closed_in_the_valley, test_closed_in_the_valley:--planted.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **Alone on the box the suite is green: closed after 1, 3 and 8 seconds the game ends with 0 and leaves nothing in the pool.** The planted run finds its fault, as it must (two of its rows red: "Pages in use exist at exit in PagedAllocator"). The first runs, beside two games, were killed for memory (7.0 GB with the second game).

## Red
- `test_closed_in_the_valley:--planted` rc 3, 366 s, 0 SCRIPT ERROR, peak 7036 MB, 1 beside at start
    - FAIL CV1 closed 1 s after the valley stands: ends with 137, left in the pool []
    - FAIL CV2
    - FAIL CV1 closed 3 s after the valley stands: ends with 0, left in the pool ["ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"]
    - CLOSED IN THE VALLEY: FAIL (3)
- `test_closed_in_the_valley:--planted` rc 2, 294 s, 0 SCRIPT ERROR, peak 7012 MB, alone
    - FAIL CV1 closed 1 s after the valley stands: ends with 0, left in the pool ["ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"]
    - FAIL CV1 closed 3 s after the valley stands: ends with 0, left in the pool ["ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE"]
    - CLOSED IN THE VALLEY: FAIL (2)
- `test_closed_in_the_valley` rc 2, 491 s, 0 SCRIPT ERROR, peak 6956 MB, 2 beside at start
    - FAIL CV1 closed 8 s after the valley stands: ends with 137, left in the pool []
    - FAIL CV2
    - CLOSED IN THE VALLEY: FAIL (2)
- `test_closed_in_the_valley` rc 0, 425 s, 0 SCRIPT ERROR, peak 7014 MB, alone **green this time**

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | 9a202aef1 | pass | 199 | 3.1 | 0 |
