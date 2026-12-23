# The cloud test runner's scripts (GT7, 23 December 2026)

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
