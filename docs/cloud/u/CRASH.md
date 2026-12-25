# Cloud U: the signal 11 in WALLS (INBOX_U 2026-12-22 17:00 ET, 1)

The campaign journey (`test_war_campaign_journey.gd`, all five journeys in one process, 67 checks) on `claude/cloud-u-warloss` 113a55fb,
unchanged, each run under `gdb -batch` set to print registers, the stack of every thread and the maps on the first fatal signal. Two at a
time on four cores, about 20 minutes each, usually with one or two other engines beside them.

| Runs | Result |
| --- | --- |
| 1 | void: killed for memory (rc 137; five engines on a 15 GB box) |
| 2 | whole, no signal, 57/66: its STAY journey stood still (below) |
| **3 to 13** | **eleven in a row whole, 67/67, no signal** |

**The crash did not come again, so there is no stack of it.** The lead's mark (ten whole runs in a row) is met. The cause is not proved.

**The likeliest cause:** the engine race the PC lane found (`tools/op_lint` on `trial-s4b`): two workers running the same untyped operator for the
first time jump to address 0, and the crash handler then prints the `propagate_notification` line seen in ours. Run on this tree,
that lint finds 3,355 such operators in 724 functions that workers reach; the PC's line has none. U has no code on a worker. The cure is
to bring the PC's typed worker code and its lint into the cloud tree (Z's merge of `trial`), not a change in U's files.

**The stall:** twice (run 2, and one siege run), both while five engines were fighting for memory, a journey went on with no card opening and no
hour passing after the declaration. It did not come back in ten whole runs and six STAY runs. The test now logs what holds
the screen when four cancels do not clear it, and why the inn did not ask.
