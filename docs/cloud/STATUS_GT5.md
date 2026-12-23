# STATUS GT5 (cloud test runner: nature*, look*, perf*)

Heartbeat: 2026-12-23 06:26 UTC; running: test_settlement_tiers test_valley_life 

## Now
| request | branch | commit | state |
|---|---|---|---|
| 1223_045829_perf-prompt | claude/prod-perf-prompt | f721f6dd | done, 14 of 15 green; test_m2_ux_and_knobs red on the base too |
| 1223_051845_nature | claude/prod-nature-bark | ae045345 | done, green |
| 1222_122929_look | claude/prod-look | d488a9fb | superseded, not run |
| 1222_100708_perf-town2 | claude/prod-perf-graphics | 90e379d0 | done: 16 suites green; data_tools red (SAVES.md row for bench_ride, one colour in code), the branch's own |
| 1223_051932_dungeons | claude/prod-bow-probe | 49da8971 | running (bot table, lantern_lit) |
| 1223_055714_perf-u1base | claude/cloud-qa-pt2 | 2d92b4e3 | done, the base has the red |
| 1223_061802_perf-fauna | claude/prod-perf-fauna | 3f7de64d | running; test_herds_unseen red by its own first frame |
| 1223_062918_perf-crowd | claude/prod-perf-fauna | 6b9b2aab | running |
| 1223_062536_nature, 1223_062546_nature | claude/prod-nature-bark | f77e95e9 | running (suites; tools) |

## Learned
- Memory: a run_db_bots process grows to 3 GB and more; four jobs plus an import passed the 13.4 GB limit at 05:52 UTC and the kernel killed two. GT5 now runs at most three godot processes, two of them bots, and counts their memory before each start.

## Log
- 2026-12-23 05:18 UTC: GT5 started; building the Linux toolchain next.
- 2026-12-23 05:58 UTC: toolchain built from nothing in about 10 min; perf-prompt, 051845_nature answered; perf-town2 (old, core was done by GT2) and 051932_dungeons in work.
