# The cloud test runner's scripts (GT7, 23 to 25 December 2026)

They run from `/home/user/gt7` with a hub checkout in `/home/user/hub` (branch `claude/cloud-hub`) and one worktree a commit in `/home/user/w/<tree>`. Copy this folder there; edit the attribution lines in `push.sh` first.

| script | what it does |
|---|---|
| `run.py` | the driver: takes `jobs/<prio>_*.json` in order of name, up to 4 at a time (`max` overrides), writes `results.jsonl`; a red gets its base run by itself, a suite killed for memory runs again alone; `"alone": true` empties the box first |
| `mk.py REQ TREE PRIO BASE suite[:args]...` | makes jobs (rows are looked up in `logs/core_<tree>.txt`, from `run_godot_headless_ci.sh --list`; Python rows in `pyrows.json`) |
| `claim.sh REQ`, `take.sh REQ TREE COMMIT PRIO BASE what basename suites...` | take a request; worktree, build and queue |
| `build.sh TREE` | toolchain and import, one at a time, two suites beside at most; marks `ready/TREE` |
| `render.py`, `loop.sh`, `push.sh`, `say.sh` | write the RES files from `results.jsonl`, `desc.json`, `notes/REQ.md`; push every 100 s; heartbeat every 15 minutes; `say.sh "text"` adds a line to STATUS |
| `wait.sh SECONDS`, `tick.sh`, `reds.sh`, `look.sh`, `known.sh` | wait for something new; one look at everything |

Traps: all processes share about 13.4 GB (the kernel kills past it; `free` shows 16). `push.sh` lays only the files in `out/` over the newest hub commit and never merges, so it cannot undo another runner's file. Never remove a `.run` file by hand. `restart.sh` stops running suites and queues them again. `test_weapon_fit` never exits on Linux: end it after its verdict.

## Since 24 December: the queue in parts
| script | what it does |
|---|---|
| `builder.sh` | builds every tree named in `tobuild`, in order, one at a time (a line put first is built first); start it once, detached |
| `taskpart.sh REQ TREE PRIO suites...` | takes a PART of a request: branch and commit are read from the request, the answer goes to `RES_<REQ>_gt7.md`, pushed at once. `suite:args` gives a suite its arguments (`test_ways_ridden:set=3`) |
| `freeparts.py`, `parts.sh` | which suites of which requests nobody names |
| `t.sh` | one short look: running, status, results since the last look, inbox and queue news, new requests in full |
| `drop.sh TREE...` | removes checkouts no waiting job names |
| `sw.py LIST N` | an example of claiming the next N free suites of a long shared list, with a second run in another setting for the reds (tree `sw20` is a link to the same checkout; the job's script looks at `$XDG_DATA_HOME`) |
| `shas.json` | tree -> commit, written by `take.sh`; `render.py` prints green rows as table rows with it, which `docs/cloud/gate/seen.py` needs |

Start: `nohup setsid ./builder.sh &`, `python3 run.py`, `./loop.sh`, all detached; then `wait.sh SECONDS` in the background wakes you. File names in `jobs/` begin with the rank (`00` first); a job may be renamed at any time before it runs.

Traps found on 24 and 25 December
- **A game with the open country holds 4 to 5 GB, two towns at once 7 to 8 GB.** Three beside each other are killed; `mk.py` tells the driver 4.35 GB for every suite that starts a journey, so that only light ones run beside two of them.
- An `"alone": true` job stops all others until the box is empty: give it the last place in its rank.
- `render.py` writes the whole RES file anew: what an earlier session found belongs into `notes/REQ.md`, or it is lost.
- Read EVERY line of a new request. A list that names you (`GT7 and GT8 the fourth fifth`) is not a new part to take, and nobody else will.
- After `drop.sh` a tree's name must not be used again before its line in `dropped_trees` is gone (`take.sh` does it).
- A suite killed for memory (137, -9) or cut by the guard (124) is no verdict.
