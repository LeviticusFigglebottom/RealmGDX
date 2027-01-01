# GT5's test runner (cloud, Linux headless)

What GT5 ran with on 23 December, as it stood. Paths are the cloud box's: `/home/user/gt` (these files, `q/ hold/ done/ logs/ data/`),
`/home/user/hub` (a worktree of `claude/cloud-hub`, sparse on `docs/cloud`), `/home/user/w/<sha8>` (one worktree a commit; `<sha8>.ready` when built).

1. `runner.py`: takes the jobs of `q/` in name order (first letters are the priority), three at a time within 12 GB, each with its own user folder;
   writes a row into the request's `RES_` file and pushes it as each suite ends; heartbeat in STATUS every 14 minutes. Start it detached.
2. `take.sh REQ suite... --prio=N [--mem=suite:GB,...] [--timeout=S]`: claims a request (pushes its RES), builds the worktree (`prep.sh`), then queues it.
   A second push by another runner means the claim is lost: it is taken back.
3. `add.py REQ suite --commit=SHA --suffix=_on_base --extra`: a cross-check on another commit, into the same RES. `newer.py`: move open rows to a newer commit.
4. `look.sh SECONDS`: looks every three minutes and returns when something needs a person: a new open request, an inbox change, a red, a failed build, an empty queue.
5. `note.sh REQ "text"`: a line under Notes and one in STATUS. `red.sh`: a red playtest row once more alone and on the trunk.
6. `push.sh`: put your own session's attribution lines into it first.
7. `t.sh REQ PLACE`: takes a request as its REQ names it, with the usual memory a suite, at a place in the queue. `what.sh OUT`: what woke the watcher, and the failing lines of new reds. `go.sh`: the first start of a fresh box.
8. A suite above 5 GB never fits beside two others and is passed over again and again: give test_country_holds `alone` with `drain`.

## Added by 25 December (second and third GT5 session)
- `part.sh REQ suite... [--prio=N] [--env="A=1"] [--suffix=_x]`: claims a PART into `RES_<REQ>_gt5.md`; runs the hub's `seen.py` first (SAME is not run, `FORCE=1` runs it all the same) and `clash.py` after (what another runner named earlier is given back; it cannot read "free again" sentences, look yourself).
- `solo.py '<json>'`: claims jobs with commands of their own (rides, comparisons); `alone:true, drain:1` means nothing beside it. `rides.sh who.sh laps.sh laps2.sh marks.sh hbench.sh four.sh`: the perf lane's recipes. They skip `long_ride.gd`'s save_png when headless, in the checkout only, and put the file back.
- `free.py [maxrank]`: requests and suites nobody has claimed, by the queue's order. `woke.sh OUT`: what woke the watcher. `clean.sh`: removes built worktrees no job names. `drop.py`, `move.py`: give rows back, move them to another commit.
- `hangguard.sh`: ends a suite that printed its last word ("TEST x PASS (..)") and then was silent for six minutes (the deadlock at quit, see test_map_country).
- `core.sh HAND suite...`: a hand of the core list nobody has answered. `logs_25dec/core_open_26718368.txt`: the 90 such suites as of 20:30 UTC, 25 December.
- `logs_25dec/*.log.gz`: the whole logs of the perf rides (rides, who, laps, laps2, marks2) and of perf-four A and B.
- `runner.py`: SLOTS 3, BUDGET 13.2 GB. The machine is about 1.5 to 2.5 times slower than the other runners': a red that only measures time is a number here, no verdict.

## 29 and 30 December (fourth GT5 session)
- `runner.py`: a run killed for memory (exit -9, 137) is no verdict: it runs again by itself with more room, twice at most. A build counts with 3.2 GB and starts only when that fits. Exit 0 with a SCRIPT ERROR is red, as in the CI.
- `add.py`: takes `--fixed-fps N` from the suite's own usage line, as the CI does. Before 18:50 UTC on 29 December it did not.
- `part.sh`: memory of the small suites put right (3.3 GB, not 2.3). `--commit=SHA` runs a request on a newer commit.
- `audit.py [--fix]`: finished runs whose row is missing on the hub. Looked at while a push is under way it can cry wolf: look twice.
- `backlog.py [HHMM]`: what other runners hold without a row. `top.sh REQ "- **RED ...**"`: a red's line at the top of a RES page.
- `core3.py FROM TO [--dry]`: my rows of a full core list cut in six (`core.txt` is `run_godot_headless_ci.sh --list --profile core`), with the memory from the hub's old rows; `tally.py` counts them from the runs themselves.
- `sums.sh`: worldgen's comparison of two commits by `country_sums.gd`. `swap.sh PID`: changes the runner when the running suites have ended.
- `free.py` reads requests of 29 December on, and leaves out what its lane has withdrawn. A request that says `core` instead of suite names is not seen by it: read the inbox.
- `clean.sh` keeps the comparison builds named in it.
- Run `look.sh` as `bash look.sh SECONDS`.

## State of 1 January 2027
What is new since 30 December:
- `seen_ny.py` in place of the hub's `seen.py`, which sorts pages named 0101_ as the oldest. `part.sh` uses it; `FORCE=1` runs a suite it calls SAME.
- `clash.py REQ --dry` after every claim: who claimed a suite first keeps it. Do this at once; three times on 1 January another runner had been seconds faster.
- `free.py 5`: what nobody has claimed. `look.sh SECONDS`: waits for a verdict or a new request, `woke.sh FILE` prints what it saw.
- `hangguard2.sh`: ends a suite that is silent for eight minutes after a SCRIPT ERROR.
- Memory: valley suites 5.4 GB, take_over, talk_menu, talk_scenes and n_family 6.5, the launcher 7; never a probe by hand beside two of them.
- A probe is a copy `zz_*.gd` of the suite in the worktree with print lines, queued as a JSON with `lines` as the pattern to quote; remove it after.
Traps:
- Never wrap `part.sh` in `timeout`: claims stay half done in `hold/`.
- The hub's clone collects thousands of packs: `git multi-pack-index write` under `hub.lock` when pushes get slow.
- Read the WHOLE log of a red before writing a cause.
