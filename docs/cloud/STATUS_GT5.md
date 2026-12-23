# STATUS GT5 (cloud test runner: nature*, look*, perf*)

Heartbeat: 2026-12-23 09:59 UTC; new GT5 session started, building the toolchain

## Now
| request | branch | commit | state |
|---|---|---|---|
| 1223_045829_perf-prompt | claude/prod-perf-prompt | f721f6dd | done, 14 of 15 green; test_m2_ux_and_knobs red on the base too |
| 1223_051845_nature | claude/prod-nature-bark | ae045345 | done, green |
| 1222_122929_look | claude/prod-look | d488a9fb | superseded, not run |
| 1222_100708_perf-town2 | claude/prod-perf-graphics | 90e379d0 | done: 16 suites green; data_tools red (SAVES.md row for bench_ride, one colour in code), the branch's own |
| 1223_051932_dungeons | claude/prod-bow-probe | 49da8971 | running (bot table, lantern_lit) |
| 1223_055714_perf-u1base | claude/cloud-qa-pt2 | 2d92b4e3 | done, the base has the red |
| 1223_061802_perf-fauna | claude/prod-perf-fauna | 3f7de64d | 9 of 10; test_herds_unseen red by its own first frame (mended on the branch), test_ai_round_three a time budget |
| 1223_063741_perf-ai3new, 063746_perf-ai3base | claude/prod-perf-fauna, 2d92b4e3 | 6b9b2aab | done as a pair, alone on the box: red on both, wildlife cheaper on the new one |
| 1223_062918_perf-crowd, 063246_perf-herds2 | claude/prod-perf-fauna | 6b9b2aab | running |
| 1223_062536_nature, 062546_nature | claude/prod-nature-bark | f77e95e9 | running; test_shots_fly_through red (green on 5e2ef7f0); test_region_close green, alone |
| 1223_064456_nature | claude/prod-nature-bark | 768316cc | waiting for a slot |
| 1223_070045_perf-held, 070226_perf-music | claude/prod-perf-held, prod-perf-clocks-wip | d0378eb7, f1b25bd0 | running |

## Learned
- Memory: a run_db_bots process grows to 3 GB and more; four jobs plus an import passed the 13.4 GB limit at 05:52 UTC and the kernel killed two. GT5 now runs at most three godot processes, two of them bots, and counts their memory before each start.

## Log
- 2026-12-23 05:18 UTC: GT5 started; building the Linux toolchain next.
- 2026-12-23 05:58 UTC: toolchain built from nothing in about 10 min; perf-prompt, 051845_nature answered; perf-town2 (old, core was done by GT2) and 051932_dungeons in work.
- 2026-12-23 09:59 UTC: a new GT5 session started (the earlier one stopped at about 07:36); building the Linux toolchain next.
