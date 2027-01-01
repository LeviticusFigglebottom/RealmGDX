# The cloud test runner GT6 used from 23 to 25 December 2026

Python and bash, nothing to install. It takes suites from a list, runs them side by side as far as memory allows, writes `RES_<request>.md` after every suite and pushes it.

Paths are fixed at the head of each file: `/home/user/RealmGDX` (the clone), `/home/user/hub` (a worktree of `claude/cloud-hub`), `/home/user/gt6` (these files, `logs/`, `notes/`, `state/`), `/home/user/w/<commit>` (one worktree a commit), `/home/user/.cache/realmgdx-cloud` (the toolchain's cache). `push.sh` puts `$GT_ATTRIBUTION` under each commit message: set it to the lines your own session was given.

Begin: `mkdir -p /home/user/gt6/{logs,notes,state} /home/user/w; touch /home/user/gt6/{jobs,results}.jsonl; cp mem.json secs.json /home/user/gt6/state/`; write `/home/user/gt6/env.sh` with `export GT_ATTRIBUTION=...` (the lines your own session was given); build the toolchain once in any worktree (`tools/ci/cloud_linux_toolchain.sh`); then `nohup setsid python3 runner.py >> logs/runner.log 2>&1 &`.

- `add.py REQ BRANCH COMMIT PRIO 'suite -- args ;; key=value'...` puts suites in the list. A low number goes first. Keys: `timeout` (s), `mem` (GB), `tag`, `show` (a pattern without spaces: these lines go into the RES whole). A RES file that is there already is kept above the new part.
- `move.py REQ NEWCOMMIT [suite ...]`: what has not begun goes to a newer commit; the suites named are dropped.
- `python3 runner.py REQ` writes and pushes one RES again, with what you wrote in `notes/REQ.md` on top.
- `prefetch.py COMMIT...` makes worktrees ahead of time; `look.sh` prints one line for each new request, inbox or queue change; `restart.sh` lets new code take over while the old one finishes its suites.
- `mem.json`: the peak memory of each suite as measured, in GB; `secs.json`: how long each took. Together the games may not pass 12.6 of the 13.4 GB there are. **Since the open country is on by default (25 December) a game in the valley takes 4.4 to 6 GB, so two fit, not four; units and Chronicle suites take 3.** An unknown suite counts as 4.6: write 5 for a journey. A wrong small number costs a killed game (rc -9, "OOM" in runner.log, it runs again by itself).

Added on 24 and 25 December:
- `part.sh REQ PRIO suite...` takes some suites of a request into `RES_<REQ>_gt6.md`; `claim.sh REQ && takex.py REQ PRIO` takes a whole one with its `(args: ...)` and `(env K=V)`. The claim is pushed before the first game. Change `_gt6` to your own number. If a suite needs arguments, queue it with a high PRIO number first and put the arguments in at once: a free runner begins within 8 seconds.
- `free.sh` lists what of the newest request of each branch no RES names. It knows only names in a RES: read the "To come" lines of the others too.
- `giveback.py REQ[:suite,suite]` gives back what has not begun and names it in the RES; `drop.sh SHA8...` removes finished worktrees.
- A job with `mem` 12 and prio -15 or lower gets the box alone (test_region_close, test_quit_while_loading, test_closed_in_the_valley, test_region_left_behind: up to 9.3 GB).
- `watch.sh` tells reds, new requests and INBOX changes, one line each; `pull.sh` brings the hub (try again if it meets another fetch).
- `hold1.sh GAMEPID LIMIT` in the background keeps a suite from being cut by the clock at the very end.
- `restart.sh` lets new code take over. If you stopped a game by hand and struck its line from results.jsonl, write "OOM during <id> " into runner.log, or the new runner waits for it for ever.
- `ways.sh`, `ways_sofar.py`, `memguard.sh`: worldgen's comparison of twenty countries in four strands of five (OLD begins and saves, OLD and NEW read), as asked on 25 December. Needs a copy `gt6_ways.gd` of `country_by_setting.gd` beside it whose loop runs over `range(int(OS.get_environment("GT6_FROM")), int(OS.get_environment("GT6_TO")))`, and both trees built.
- `core.py`, `bite.py`: how the core list was split and taken in bites; the shas in them are of that day.

What not to do: start Godot beside the runner (it does not count that memory); `grep pattern $(ls something)` where nothing may match (it waits on stdin for ever); push anywhere on the hub but your STATUS and `gate/RES_*`.

Added on 31 December 2026:
- `silent.sh` (started by `watch.sh`): one line for a game whose log ends in a SCRIPT ERROR and has stood still for four minutes. A test that dies inside an `await` never quits by itself.
- `part.sh` pulls first, refuses a request that is not there and a suite another RES names. `SHA=<commit>` before it takes a newer commit than the one asked.
- `runner.py`: free memory is read from the container's own limit (14.3 GB here; the machine shows 16), an unknown suite counts as 5.6 GB, a finished RES says FINAL in its head line, a job may carry its own `cmd`.
- `plans.sh NUMBER file...`: worldgen's plan files from /tmp/plans to claude/cloud-gt6-plans.
- `free.sh` and the date patterns in `watch.sh` hold the days of this session: change them.
- Look at the lanes' newer requests before a claim gets old: `move.py` takes rows not begun to the newer commit. A suite that was killed for memory counts as begun there; move it by hand.
- `test_walk_smooth`, `test_ride_smooth` and `test_ride_smooth_144` start a second game of their own for each part: count 7.2 GB, not 3.4. Beside them at most one game.
