# RES 1229_152416_ui-a9before_gt7
- **in work, 3 to go**, GT7, 2026-12-29 15:59 UTC. claude/prod-ui-a9-before **8c52803e7** (run in a checkout of 86ae59887d with that commit's two test files laid in, which is all it adds). **Taken by GT7, 15:34 UTC: test_keys_come_back, test_keys_come_back_valley.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

- **A fault of the test, for ui: KB1 ends early, and the last line still says "0 failed", exit 0.** `test_keys_come_back.gd:180` does `String(act.get("context", ""))`; for `dev_console` the context in `data/input/actions.json` is a list (`["world", "debug"]`), so `_alone` dies there with a SCRIPT ERROR. No key after `menu_scroll_down` in that file is pressed alone: weapon slots 1 to 4, quick item, lock switch, P O U ; ' F7 F8 F11 \, map keys, dig and build. `str(...)` in place of `String(...)` mends it. The line is still the same on d8f7a8e79c.
- `zz_fix_keys_come_back` and `zz_fix_keys_come_back_valley` are scratch copies with only that word changed (REPAIRED_COPY); their rows are the full answer.

## Red
- `test_keys_come_back` rc -15, 832 s, 1 SCRIPT ERROR, peak 5601 MB, 1 beside at start
    - [FAIL] KB1 :: rest_wait (KEY_N) -- went 0.00 m; { "input": false, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": true }
    - [FAIL] KB1 :: menu_confirm (KEY_SPACE) -- went 0.28 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: menu_tab_next (KEY_E) -- went 0.10 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: menu_scroll_up (KEY_PAGEUP) -- went 0.11 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - SCRIPT ERROR: Invalid call. Nonexistent 'String' constructor.
    - [FAIL] KB2 :: I then J -- went 0.07 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB2 :: I then ' -- went 0.28 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB2 :: I then \ -- went 0.17 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB2 :: J then I -- went 0.08 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
