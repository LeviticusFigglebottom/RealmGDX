# RES 1229_215250_perf-places_gt7
- **in work, 1 to go**, GT7, 2026-12-29 22:02 UTC. claude/prod-perf-r29 464a31de6. **Taken by GT7, 21:55 UTC: test_place_shortcuts.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 1 red.** SCRIPT ERROR lines: 1. Orphan or leak lines: 0 suites.

- **`test_place_shortcuts` does not compile: line 152, `var same := ...` on values without a type.** `var same: bool = ...` mends it. A copy with that one word runs now (`zz_fix_place_shortcuts`, REPAIRED_COPY).

## Red
- `test_place_shortcuts` rc 1, 2 s, 1 SCRIPT ERROR, peak 0 MB, 0 beside at start
    - SCRIPT ERROR: Parse Error: Cannot infer the type of "same" variable because the value doesn't have a set type.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
