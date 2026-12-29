# RES 1229_152915_ui-a9after_gt7
- **in work, 2 to go**, GT7, 2026-12-29 15:59 UTC. claude/prod-ui-r29 **0318afc0a** (run in a checkout of fed5ee5cde with that commit's files laid in, which is all it adds). **Taken by GT7, 15:34 UTC: test_keys_come_back, test_keys_come_back_valley.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 2. Orphan or leak lines: 0 suites.

- **A fault of the test, for ui: KB1 ends early, and the last line still says "0 failed", exit 0.** `test_keys_come_back.gd:180` does `String(act.get("context", ""))`; for `dev_console` the context in `data/input/actions.json` is a list (`["world", "debug"]`), so `_alone` dies there with a SCRIPT ERROR. No key after `menu_scroll_down` in that file is pressed alone: weapon slots 1 to 4, quick item, lock switch, P O U ; ' F7 F8 F11 \, map keys, dig and build. `str(...)` in place of `String(...)` mends it. The line is still the same on d8f7a8e79c.
- `zz_fix_keys_come_back` and `zz_fix_keys_come_back_valley` are scratch copies with only that word changed (REPAIRED_COPY); their rows are the full answer.

## Red
- `test_keys_come_back_valley` rc 0, 341 s, 1 SCRIPT ERROR, peak 4772 MB, 1 beside at start
    - SCRIPT ERROR: Invalid call. Nonexistent 'String' constructor.
- `test_keys_come_back` rc -15, 1185 s, 1 SCRIPT ERROR, peak 5696 MB, 0 beside at start
    - [FAIL] KB1 :: rest_wait (KEY_N) -- went 0.00 m; { "input": false, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": true }
    - [FAIL] KB1 :: open_character (KEY_K) -- went 0.04 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 8, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: open_chronicle (KEY_L) -- went 0.26 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: menu_down (KEY_S) -- went 0.08 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 8, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: menu_tab_prev (KEY_BRACKETLEFT) -- went 0.15 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB1 :: menu_secondary (KEY_R) -- went 0.08 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - SCRIPT ERROR: Invalid call. Nonexistent 'String' constructor.
    - [FAIL] KB2 :: I then I -- went 0.14 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB2 :: J then I -- went 0.19 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": false, "bench": false, "fsm": 0, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }
    - [FAIL] KB2 :: J then O -- went 0.21 m; { "input": true, "paused": false, "muted": [], "sit": &"", "yielded": false, "down": true, "bench": false, "fsm": 10, "override": false, "cursor": [], "focus": "<Object#null>", "resting": false }

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
