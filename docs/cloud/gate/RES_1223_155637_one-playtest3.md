# RES 1223_155637_one-playtest3
- **in work, 227 to go**, GT7, 2026-12-23 16:03 UTC. claude/pc-playtest3 b39e1a4d5, the core profile, **rows 1 to 228** (GT3 has 229 to 457 in its own file).
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- GT3's share, rows 229 to 457 (test_sk_might to the end), is in its own answer; `test_fix_companions` runs there first of all.

## Red
- `input_lint` rc 2, 2 s, 0 SCRIPT ERROR, peak 0 MB, 2 beside at start
    - no FAIL line; last lines:
    - unknown option --strict-raw
    - usage: python3 [option] ... [-c cmd | -m mod | file | -] [arg] ...
    - Try `python -h' for more information.
    - claude/one 818bd4e47: RED too (rc 2): no FAIL line 2 s
- `raw_rng_lint` rc 2, 2 s, 0 SCRIPT ERROR, peak 0 MB, 1 beside at start
    - no FAIL line; last lines:
    - python3: can't open file 'pl3/check': [Errno 2] No such file or directory
    - claude/one 818bd4e47: still to run

## Green (seconds)
none yet
