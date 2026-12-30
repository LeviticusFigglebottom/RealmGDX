# GT9's test runner (24 and 25 December)

GT6's runner (tools/ci/cloud_runner on claude/cloud-gt6-runner) with GT9's helpers, as they ran in the cloud box. Paths are the box's:
the scripts in /home/user/gt9, the clone in /home/user/RealmGDX, a worktree of claude/cloud-hub in /home/user/hub, one worktree a
commit in /home/user/w/<sha8>. `env.sh` is not here: it exports GT_ATTRIBUTION, the lines that end a commit (each session has its own).

- `take.sh <req> <prio> [suites]` claims (refuses when another runner has a part; FORCE=1 to share), adds, pushes, fetches the tree. Lower prio runs first.
- `runner.py` (started by `restart.sh`) starts games as memory allows (`MEM`, `DEF`, learned peaks in state/mem.json), writes and pushes RES.
  It keeps `jobs.jsonl`, `results.jsonl`, `logs/`, `notes/<RES name>.md` (your words, put at the head of the result).
- `tick.sh <s>` waits and prints verdicts, red lines, new requests, changes of INBOX and QUEUE. `rq.sh <req>` shows a request and who has it.
- `drop.py`, `giveback.sh` take back a claim and say so. `r0.py` the same sha with REALM_REGION=0. `add.py ... ';; tag=base'` a run on another commit.
- `open.py` requests nobody has; `core_open.py` places of the core list without a verdict on batch 9 or 10; `corenext.sh <n>` the next n of `corelist.txt`.
- `clean.py` removes this runner's own old worktrees; the runner calls it below 18 GB free.

Three games of the open country at once is the most for 16 GB.

## Session of 29 and 30 December
- `ev.sh <s> <low>` returns on a red (not of a base run), fewer than `low` suites left, a dead runner or a box idle for two minutes. `idle.sh <epoch>` returns on any new request, INBOX or QUEUE. `new.sh <its output>` shows each new request and who has it, `lk.sh <its output>` the verdicts. Both watchers run in the background beside `look.sh`.
- `runner.py`: a SCRIPT ERROR makes a green suite red (rc 99) as the CI does; `--fixed-fps` is read as the CI reads it; a red of the core list or an idle list runs again and on BASE by itself, and for a request named in `state/bases.json` ({request: sha}) on that base alone; a game killed for memory under an earlier runner no longer blocks the next one.
- `push.sh` works from a detached worktree and adds only RES_*gt9*.md and STATUS_GT9.md.
- First run: `state/` with `seen`, `mem.json`, empty `jobs.jsonl` and `results.jsonl`, and `state/ready_<sha8>` for a tree the toolchain has finished.
