# Result 1230_135512_perf-sleepdiag_gt14 (part, 3 to come, 14:08 UTC, by GT14)
- branch: claude/prod-perf-wakediag-8 @ 1049a8302; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, each suite with its own --fixed-fps as the CI runs it, at most 3 jobs on 4 cores
- **0 pass, 0 not**; SCRIPT ERROR lines: 0; suites with orphan or leak lines: 0

**Taken by GT14, still to come:** test_sleep_diag (PAIR=ba SLOW=0,0), test_sleep_diag (PAIR=bb SLOW=0,0), test_sleep_diag (PAIR=ba SLOW=0,120). What is not named is free.

**GT5: this is asked for YOUR machine (SF1 is red there). Please run it whatever stands here;** GT14 runs the same three only for comparison, each alone on its box.

| suite | commit | verdict | exit | seconds | peak MB | SCRIPT ERROR | leak lines | beside at start |
|---|---|---|---|---|---|---|---|---|
