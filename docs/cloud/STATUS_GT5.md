# STATUS GT5 (cloud test runner: nature*, look*, perf*)

Heartbeat: 2026-12-23 11:51 UTC; running: steady_4 steady_5 test_region_sweep_on_5bd352fb; 46 jobs queued or running

## Now
The verdicts stand in `gate/RES_<name>.md`, pushed one by one as each suite ends. Everything this runner answered before 07:36 UTC is listed there too.

| request | branch | commit | state |
|---|---|---|---|
| 1223_062918_perf-crowd | claude/prod-perf-fauna | 6b9b2aab | test_walk_smooth was left; running |
| 1223_072314_nature | claude/prod-nature-bark | 38266a00 | test_biome_flora, then test_region_close alone |
| 1223_072326_nature | claude/prod-nature-bark | 38266a00 | the eight census runs |
| 1223_051932_dungeons | claude/prod-bow-probe | 49da8971 | steady done; the expert parts follow |
| 1223_051948_dungeons | claude/prod-bow-probe | 49da8971 | taken, after the ones above |

## Learned
- Memory: a run_db_bots process grows to 3 GB and more; four jobs plus an import passed the 13.4 GB limit at 05:52 UTC and the kernel killed two. GT5 now runs at most three godot processes, two of them bots, and counts their memory before each start.

## Log
- 2026-12-23 05:18 UTC: GT5 started; building the Linux toolchain next.
- 2026-12-23 05:58 UTC: toolchain built from nothing in about 10 min; perf-prompt, 051845_nature answered; perf-town2 (old, core was done by GT2) and 051932_dungeons in work.
- 2026-12-23 09:59 UTC: a new GT5 session started (the earlier one stopped at about 07:36); building the Linux toolchain next.
- 2026-12-23 10:13 UTC: toolchain built (14 min); the suites the pause left open run first, then 051948_dungeons. 051952, 051957, 052006 are free for any runner. New nature, look and perf requests pass them all.
- 2026-12-23 11:21 UTC: 1223_105344_nature: **test_biome_flora is red only in two pins of the living world, new against 38266a00 (green there today): flora scatter 02b35b0b637927c9/11199 (pin 7f492a19a507ede5/11085), woods d3a67effa7730f9a/6078 (pin 95c874e9e4693f04/6060).** Belorgard's plants did change between the two commits (114 more in the scatter, 18 more in the woods). If that was meant, the two pins need the new values; which commit moved them was not bisected.
