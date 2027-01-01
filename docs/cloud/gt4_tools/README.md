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

## 31 December
- **The box allows 13.35 GB, not the 15 it shows** (`dmesg | grep limit`). `run_new.py` now counts what each game really uses and keeps to 12.3; at most three beside each other.
- `borrow.py FROM TO`: gives a new checkout the import of an old one in seconds and mends the list of classes. It refuses where an imported asset or native source differs. `OWNLIB=1` after `cloud_linux_toolchain.sh --no-import`, where only the native library or baked `.res` files differ.
- `follow.py OLD NEW PRIO BASE [more suites]`: a lane has asked anew before you began: what waits moves to the newer request.
- `NOIMP=1 take.py ...` when you borrow: else the import loop takes the tree at the same moment and leaves half an import.
- `restart.sh`: after `hold.py on 0`; the runner cannot be restarted while games run, it loses them. `clean.sh`: finished checkouts go (2 GB each).
- `dueltable.py`: the dungeons lane's table out of duel2's DUEL lines.
- A run stopped with SIGTERM is dropped and never published; one stopped with SIGKILL goes again with 2.5 GB more.
- Prio under 0.01 is not overtaken by smaller jobs. Never put `timeout` before `hub`: cut off, it leaves a lock and a half rebase.
- Never start a second game by hand beside the runner: a hung smoke game cost two long suites.

### 1 January
- `borrow.py`: `.tres` counts as a script (read from source, never imported); `ALSO=TREE` takes differing pictures, imported, from a second tree when the source is the same; untracked `.import` files come along; a folder without a checkout is refused.
- `before.py` (in a loop of 45 s): every red suite of a `t-player` request runs once more with `REALM_TEST_AS_BEFORE=1`.
- `autoclean.sh`: runs `clean.sh` when less than 12 GB are free.
- A probe is a copy of the suite beside it (`<suite>_probe.gd`, `git add -N`, a job with `keep`), removed afterwards; it is no verdict and its row goes out of the page.
