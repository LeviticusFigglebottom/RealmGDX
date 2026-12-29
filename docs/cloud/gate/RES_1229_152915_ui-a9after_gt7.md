# RES 1229_152915_ui-a9after_gt7
- **in work, 3 to go**, GT7, 2026-12-29 15:54 UTC. claude/prod-ui-r29 **0318afc0a** (run in a checkout of fed5ee5cde with that commit's files laid in, which is all it adds). **Taken by GT7, 15:34 UTC: test_keys_come_back, test_keys_come_back_valley.**
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

- **A fault of the test, for ui: KB1 ends early, and the last line still says "0 failed", exit 0.** `test_keys_come_back.gd:180` does `String(act.get("context", ""))`; for `dev_console` the context in `data/input/actions.json` is a list (`["world", "debug"]`), so `_alone` dies there with a SCRIPT ERROR. No key after `menu_scroll_down` in that file is pressed alone: weapon slots 1 to 4, quick item, lock switch, P O U ; ' F7 F8 F11 \, map keys, dig and build. `str(...)` in place of `String(...)` mends it. The line is still the same on d8f7a8e79c.
- `zz_fix_keys_come_back` and `zz_fix_keys_come_back_valley` are scratch copies with only that word changed (REPAIRED_COPY); their rows are the full answer.

## Red
- `test_keys_come_back_valley` rc 0, 341 s, 1 SCRIPT ERROR, peak 4772 MB, 1 beside at start
    - SCRIPT ERROR: Invalid call. Nonexistent 'String' constructor.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
