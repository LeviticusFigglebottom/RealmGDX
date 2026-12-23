# STATUS GT5 (cloud test runner: nature*, look*, perf*)

Heartbeat: 2026-12-23 13:15 UTC; running: op_lint test_cave_plants test_out_of_the_water_guard_80_min; 50 jobs queued or running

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
- 2026-12-23 11:52 UTC: 1223_110142_perf-farwoods: **test_region_sweep's red is not the far woods': batch 1 alone (5bd352fbf) has it too: 1232 MB before, 1758 at the peak, 1293 after (+61, the limit is 48).** f00b14e8 twice: 1232 / 1766 / 1293 and 1232 / 1763 / 1293. The perf parent 62a8cd73 is green: 1088 / 1559 / 1131 (+43). All blocks and nodes are let go in every run. Batch 2, batch 3 and claude/one follow in 1223_114906_perf-sweep-batch3.
- 2026-12-23 12:02 UTC: 1223_114906_perf-sweep-batch3: Batch 3 (f4168316), first run: static memory 2130 MB before, 2637 at the peak, 2168 after: +38, so that row is green, **but the start is about 900 MB higher than on batch 1 (1232)**. The two reds are the ground coming late (47 and 159 looks missed; slowest block job 7.1 s, 0.75 s on f00b14e8). An import and two other jobs ran beside it, so the misses may be load: it runs once more alone on the box.
- 2026-12-23 12:05 UTC: 1223_114906_perf-sweep-batch3: **So far, before / peak / after in MB: claude/one (022f0390) 1151 / 1622 / 1194 (+43, green); batch 1 (5bd352fb) 1232 / 1758 / 1293 (+61, red); batch 2 (9f1d60db) 2130 / 2675 / 2169 (+39); batch 3 (f4168316) 2130 / 2637 / 2168 (+38). Two things, then: batch 1 brings the 18 MB more that are left; batch 2 brings about 900 MB more at the start and late ground (31 and 159 looks missed, slowest block 4.4 s). claude/one ran beside the batch 2 run and missed none, so it is not only load.** GT5 looks for the merge of batch 2 that brings it.
- 2026-12-23 12:15 UTC: 1223_111843_creatures: test_valley_combat_encounters does not exist at e7513099 (GT3's finding): not run.
- 2026-12-23 12:18 UTC: 1223_114906_perf-sweep-batch3: **Batch 3 ALONE on the box: the same reds, so it is not load.** 2130 / 2679 / 2170 MB (+40, green); east to west 38 looks without ground under the focus and 151 without it 250 m ahead, slowest block job 3.6 s. 10e2deb5c (batch 2 with the natural slopes and their caches, without fauna and music) runs now.
- 2026-12-23 12:24 UTC: 1223_114906_perf-sweep-batch3: **Found: the merge of the natural slopes (9037f89c, claude/look-slopes-wip eebbc761) brings the late ground and the 900 MB.** 10e2deb5c, which has batch 1, that merge, its DLLs and its caches and nothing else, reads 2129 / 2657 / 2170 MB, 17 looks without ground under the focus, 163 without it 250 m ahead, slowest block job 3.7 s; batch 1 without it 1232 MB, 0 and 0 misses. Fauna and music are not it. Still to come: which merge of batch 1 brings its +18 MB (ce0dafb82 and dffc4183a, before and after the ways a cart can go).
- 2026-12-23 12:33 UTC: 1223_113531_motion: test_n_water_e2e: the six SADDLE rows are red on the branch's base too (9f1d60db, RES_1223_114855_motionbase, same numbers). **New on this branch is one row: DROWN :: on dry land -- (-86.54815, -2.337818, 25.07258).**
- 2026-12-23 12:33 UTC: 1223_113531_motion: To the DROWN row: the whole DROWN block is new with this branch (the base's suite has no such rows), so the red is the branch's own check, not something the base did better.
- 2026-12-23 12:36 UTC: 1223_113531_motion: **test_swim_pose SP5: 0.141 m in one tick, right hand, on the shore (not swimming); green on 382f325d and c0ec3497 of this branch (RES 064306, 053616). The suite is not on the base, so it is the branch's own; the limit is MOST_M.** Everything else in the suite is green.
- 2026-12-23 12:36 UTC: 1223_113531_motion: SP5's limit is 0.14 m: it is over by 1 mm.
- 2026-12-23 12:39 UTC: 1223_115642_creatures: test_db_boss_duels: DD1 is a known red of the trees: barrow_king, house_founder and grey_lady are in the lists of claude/pc-one-trial and its base (RES 053618_one-trial, _base), gaoler/dodge in this branch's own at 6cc5e994 and 09573912. Nothing new is red here. test_lord_fights, the suite you asked for, is green.
- 2026-12-23 12:46 UTC: 1223_113531_motion: **test_climb_out: CO5 and CO6 red, both with 45 kg on him: he does not get out from 5 m down, and the bottom no longer drowns him. The suite is not on 9f1d60db; it was green on this branch at 382f325d and c0ec3497 where it ran (RES 064306, 053616), so it came with 56b4e975 (the drowned hang in the water) or the merge.**
- 2026-12-23 12:46 UTC: 1223_113531_motion: To CO6, read more closely: what fails there is certainly the depth: he hangs at -1.45 where the check wants him below -1.9. Whether he also failed to drown the line does not say.
- 2026-12-23 12:55 UTC: 1223_113531_motion: test_out_of_the_water was cut by the runner's guard at 1500 s in the 45 kg round, not a hang: until then OW1 green (54 places in cloth, none holds him), OW5 and OW7 green, **OW6 red (in cloth he stands dry on a low ledge and goes no further at 1 place, 0 allowed)**, and four places HELD him with 45 kg. It is red on older trees too (OW1, OW2, OW4). It runs again with a guard of 80 minutes; OW6 is printed in the log lines above.
- 2026-12-23 13:01 UTC: 1223_111843_creatures: test_ws8_dungeon_occupants W3 (no live web cells) is not this branch's: red on a62d002e too (GT3, RES 024748_lead-one).
- 2026-12-23 13:16 UTC: 1223_124437_perf-keep: **test_region_sweep: the natural slopes' two faults are mended here: 1220 / 1809 / 1282 MB (batch 2: 2130 at the start) and no look without ground, neither under the focus nor 250 m ahead.** Slowest block job 2.2 s (batch 1: under 0.8). What is still red is batch 1's own row, +62 MB left where 48 are allowed; two commits of batch 1 are being measured for it (RES 114906).
- 2026-12-23 13:19 UTC: 1223_115515_nature: **op_lint: two open operators in worker code (baseline 0, green on a0eb0fb3): world/foliage/voxel_flora_bank.gd:190 in _chooser (an `in` on an untyped value) and world/nature/ground_carpet.gd:723 in cell_plants (`look == null`). These are the ones that crash loads on two threads; write is_instance_valid(look), and type the left side or the container of the `in`.**
