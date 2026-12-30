# RES 1230_181535_creatures_gt7
- **FINAL**, GT7, 2026-12-30 18:35 UTC. claude/prod-creatures-measure 4f56ca5f2. **Taken by GT7, 18:21 UTC: test_wild_arts, test_measure_fight_d, test_db_bosses_unit.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **2 green, 1 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **`test_wild_arts`: 36 lines, two red, both "planted" rows of WA8. The measuring is at fault, and behind it one of its green rows is really red.** No SCRIPT ERROR any more: `fled_s` is mended.
  - **The test.** All four rows say `forgot 0.0`. After the three seconds the snatcher is still only warning him (mood `held`, `awake false`), and `_minds_him` takes the first tick with `awake false` for "forgot". So the two green rows prove nothing either.
  - **With that mended** (a copy that counts only after she has been awake once: `woke = woke or rec.awake`, and `forgot` only if `woke`):

    | row | mended measure | |
    |---|---|---|
    | let be, ground 60 m | forgot after 9.3 s, 22.6 m off | ok |
    | planted, ground 60 m | never forgets, 56.4 m off | ok |
    | **cannot get away, ground 12 m** | **never forgets, 0 blows in 60 s** | **red** |
    | planted, ground 12 m | never forgets, 0 blows | ok |

  - **The game: the cornered one does not turn on him.** `_let_go` does set `cornered_steps` (80) after two seconds at the edge, at 9.2 m from him, but then she stands in state `idle` at the same 9.2 m for the 8 s, flees 2 s against the edge, stands idle again, and so on to the end of the minute. She never comes nearer and never strikes. Why `idle` and not an attack (reach, sight, or the leash of 12 m) I have not looked into.

## Red
- `test_wild_arts` rc 1, 44 s, 0 SCRIPT ERROR, peak 3169 MB, 1 beside at start
    - FAIL WA8 planted: as it was she minds him for good from the edge of her ground { &"forgot": 0.0, &"far": 56.4235877990723, &"blows": 0 }
    - FAIL WA8 planted: as it was she hung there { &"forgot": 0.0, &"far": 9.25019073486328, &"blows": 0 }
    - WILD ARTS: FAILED (35 passed, 2 failed)

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_measure_fight_d | 4f56ca5f2 | pass | 325 | 4.6 | 0 |
| test_db_bosses_unit | 4f56ca5f2 | pass | 56 | 3.2 | 0 |
