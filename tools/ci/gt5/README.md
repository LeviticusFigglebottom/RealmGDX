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
