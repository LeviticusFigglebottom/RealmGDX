# The tools of test runner GT4 (24 and 25 December)

Written for one container, where everything lies in `/home/user/w`; change that path and the attribution lines in `hub` to your own. Nothing here belongs to the game.

- `run_new.py`: the runner. Reads `jobs.jsonl` (one job a line: req, tree, suite, label, prio (low goes first), mem, limit, args, env, alone, keep (a regex of log lines to copy)), starts at most four with 12.9 GB reserved, writes `results.jsonl` and `state`, lays `docs/cloud/gate/RES_<req>.md` from `req/<req>.json` and `req/<req>.note`, pushes, and writes the heartbeat. A suite killed for memory runs once more with 2.5 GB more.
- `chain.sh`: imports the trees named in `tc_queue`, one at a time.
- `take.py REQ prio [--suites "a b"] [--res NAME]`: claims a request (skips what others have named) and queues it. `free.py REQ`: what nobody has named. `giveback NAME "why"`.
- `pub NAME "msg"`, `hub "msg" files`: push a result or my status to the hub, with a lock and a retry.
- `hold.py on|off [prio]`: jobs of that prio and lower wait, so that an import gets its memory. `off` wants the same number as `on`. `stopjob PART`. `sizes.py`: memory from earlier peaks.
- `watch.sh`: prints reds, hangs, new requests, inbox changes. It also looks for a helper `auto.py` (claims by itself) that is not kept here: take that line out.

Traps: a suite that starts a second game (test_region_close) needs 10 GB and leaves its child behind when it is killed; rows run by hand beside the runner are not in its sum.
