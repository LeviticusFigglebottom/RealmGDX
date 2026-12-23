# GT3's runner (23 December)

The scripts the headless test runner GT3 works with, and its queue as it stood. No game code; nothing here is to be merged.
They expect to lie in `/home/user/w` of a cloud box, the repository in `/home/user/RealmGDX`, and `hub/` as a worktree of `claude/cloud-hub`:

    mkdir -p /home/user/w/{q,res,stage,logs_hub,dead}; cp *.py *.sh *.md /home/user/w/; cd /home/user/w; echo '{}' > reqs.json
    git -C /home/user/RealmGDX worktree add --detach /home/user/w/hub origin/claude/cloud-hub
    nohup setsid python3 runner.py > runner.out 2>&1 &    nohup setsid python3 memguard.py > guard.out 2>&1 &
    nohup setsid ./pushkeep.sh $(date +%s) > /dev/null 2>&1 &

- `take.sh <request> <tree> <prio> [byhand]` claims a request (its RES file first), makes the tree, queues the suites and imports.
- `add.py <prio> <request> <tree path> suite[:args][@GB][#tag] ...` queues single suites; `peaks.py` afterwards sets their memory from measured peaks.
- `runner.py` runs `q/*.json` in the order of the names, at most 4 at once and 12.5 GB; `memguard.py` holds it back at 13 GB; `prep.sh` builds and imports one tree at a time.
- `push.py` (kept alive by `pushkeep.sh`) writes `RES_<request>.md` from the results and `res/<request>/NOTE.md`; `say.sh "title" "status line"` writes to STATUS_GT3.md; `handoff.py` renews the section HANDOFF 23 Dec there.
- `watch.sh` prints new requests, changed inboxes and reds.
- `queue/` holds the open jobs as files for `q/` (a tree with the commit named in STATUS_GT3.md must exist and be imported first); `reqs.json` which request is which commit; `runner.log` every verdict of the day.
