# The cloud test runner GT6 used on 23 December 2026

Python and bash, nothing to install. It takes suites from a list, runs them side by side as far as memory allows, writes `RES_<request>.md` after every suite and pushes it.

Paths are fixed at the head of each file: `/home/user/RealmGDX` (the clone), `/home/user/hub` (a worktree of `claude/cloud-hub`), `/home/user/gt6` (these files, `logs/`, `notes/`, `state/`), `/home/user/w/<commit>` (one worktree a commit), `/home/user/.cache/realmgdx-cloud` (the toolchain's cache). `push.sh` puts `$GT_ATTRIBUTION` under each commit message: set it to the lines your own session was given.

Begin: `mkdir -p /home/user/gt6/{logs,notes,state} /home/user/w; touch /home/user/gt6/{jobs,results}.jsonl; cp mem.json /home/user/gt6/state/`; build the toolchain once in any worktree (`tools/ci/cloud_linux_toolchain.sh`); then `nohup setsid python3 runner.py >> logs/runner.log 2>&1 &`.

- `add.py REQ BRANCH COMMIT PRIO 'suite -- args ;; key=value'...` puts suites in the list. A low number goes first. Keys: `timeout` (s), `mem` (GB), `tag`, `show` (a pattern without spaces: these lines go into the RES whole). A RES file that is there already is kept above the new part.
- `move.py REQ NEWCOMMIT [suite ...]`: what has not begun goes to a newer commit; the suites named are dropped.
- `python3 runner.py REQ` writes and pushes one RES again, with what you wrote in `notes/REQ.md` on top.
- `prefetch.py COMMIT...` makes worktrees ahead of time; `look.sh` prints one line for each new request, inbox or queue change; `restart.sh` lets new code take over while the old one finishes its suites.
- `mem.json`: the peak memory of each suite as measured, in GB. Together they may not pass 12.4 of the 13.4 GB there are.
