# The tools of test runner GT4 (24 and 25 December)

Written for one container, where everything lies in `/home/user/w`; change that path and the attribution lines in `hub` to your own. Nothing here belongs to the game.

- `run_new.py`: the runner. Reads `jobs.jsonl` (one job a line: req, tree, suite, label, prio (low goes first), mem, limit, args, env, alone, keep (a regex of log lines to copy)), starts at most four with 12.9 GB reserved, writes `results.jsonl` and `state`, lays `docs/cloud/gate/RES_<req>.md` from `req/<req>.json` and `req/<req>.note`, pushes, and writes the heartbeat. A suite killed for memory runs once more with 2.5 GB more.
- `chain.sh`: imports the trees named in `tc_queue`, one at a time.
- `take.py REQ prio [--suites "a b"] [--res NAME]`: claims a request (skips what others have named) and queues it. `free.py REQ`: what nobody has named. `giveback NAME "why"`.
- `pub NAME "msg"`, `hub "msg" files`: push a result or my status to the hub, with a lock and a retry.
- `hold.py on|off [prio]`: jobs of that prio and lower wait, so that an import gets its memory. `off` wants the same number as `on`. `stopjob PART`. `sizes.py`: memory from earlier peaks.
- `watch.sh`: prints reds, hangs, new requests, inbox changes. It also looks for a helper `auto.py` (claims by itself) that is not kept here: take that line out.

Traps: a suite that starts a second game (test_region_close) needs 10 GB and leaves its child behind when it is killed; rows run by hand beside the runner are not in its sum.

## 29 and 30 December
- `run_new.py`: a heartbeat with a quote in a label no longer breaks; an import beside keeps 4.5 GB. `chain.sh` waits for 8.3 GB before an import (below that it was killed near its end). `watch.sh` finds a suite that stands: a SCRIPT ERROR, then seven minutes without a line, also for labels with spaces.
- `imp.sh TREE PRIO`: holds the jobs of that prio and lower until TREE is imported, then lets them go.
- For a core list shared by many: `core.py` (part 2 of 6: change the numbers and the sha), `helpers.py` (drops rows that another runner names), `redo.py ROW` (once more, and on the old build), `red.py old|new|open "text" ROW` (writes the red at the top of the page and drops its repeats), `olds SUITE` (what the hub knows of a suite's reds: ask it first).
- Only scripts differ between two shas? Copy `game/.godot` and `game/bin/*.so` from an imported tree and touch `.go`: no import.

## 1 January, afternoon
- `hub` stages only GT4's own pages (docs/cloud/STATUS_GT4.md, docs/cloud/gate/RES_*_gt4.md). Before, `git add -u` took whatever had changed: a pull cut short would have put the other lanes' files back. Pull the hub with `hubpull` only (same lock).
- `share.py`: identical large files of finished trees become one file (hard links); 34 trees went from 62 to 46 GB. Tracked scripts are not shared, so an edit in one tree stays there; replace a shared file, never write into it.
- `borrow.py` links the imported pictures instead of copying them; `ALSO=TREE` supplies pictures that differ, `SCENEONLY=1` passes over project.godot.
- `tailnote.py REQ LABEL [N]`: the last lines of a log into the request's note.
- A red gets its cause tried before it is called one: a copy of the suite (`git add -N`), a job with `keep`, its row out of the page afterwards.

## 1 January, night
- `probe.py REQ SUITE LABEL KEEP < [(old, new), ...]`: a printing copy of a suite, run first and by the runner. `unprobe.py REQ`: all its rows and files go again. Never clear them by a pattern: the repository has `*_probe.gd` of its own. `again.py REQ SUITE [PRIO]`: a red suite once more.
- A suite slower than before? Print `Performance.TIME_PROCESS`, then call `_process` of every node once with a stopwatch, by script: that found two nodes of a second each in one run (TalkScenes, RES_0101_idle_sk-after-sweep_gt4).
- `helping.py N`: N more suites from the far end of another runner's common list; `handover.py REQBASE`: gives up what others have named from mine; `red1.py "commit words" < text`: one more red, read, on top of the page's list (the page's name stands in the script).
