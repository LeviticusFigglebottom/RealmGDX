# STATUS GT5 (cloud test runner: nature*, look*, perf*)

Heartbeat: 2026-12-23 06:26 UTC; running: test_settlement_tiers test_valley_life 

## Now
| request | branch | commit | state |
|---|---|---|---|
| 1223_045829_perf-prompt | claude/prod-perf-prompt | f721f6dd | done, 14 of 15 green; test_m2_ux_and_knobs red on the base too |
| 1223_051845_nature | claude/prod-nature-bark | ae045345 | done, green |
| 1222_122929_look | claude/prod-look | d488a9fb | superseded, not run |
| 1222_100708_perf-town2 | claude/prod-perf-graphics | 90e379d0 | running (named suites, data_tools) |
| 1223_051932_dungeons | claude/prod-bow-probe | 49da8971 | running (bot table, lantern_lit) |

## Learned
- Memory: a run_db_bots process grows to 3 GB and more; four jobs plus an import passed the 13.4 GB limit at 05:52 UTC and the kernel killed two. GT5 now runs at most three godot processes, two of them bots, and counts their memory before each start.

## Log
- 2026-12-23 05:18 UTC: GT5 started; building the Linux toolchain next.
- 2026-12-23 05:58 UTC: toolchain built from nothing in about 10 min; perf-prompt, 051845_nature answered; perf-town2 (old, core was done by GT2) and 051932_dungeons in work.
