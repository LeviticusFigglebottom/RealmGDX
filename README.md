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

## Added on 25 December

- `openreq.sh` lists requests without any answer, `left.sh <request>` the suites nobody has named; `partreq.sh <request> <tree> <prio> suite[:args]...` claims a part, queues it and starts the import (do not pipe it into `head`).
- `move.sh <tree> <branch> <full sha>` puts a tree on a commit; it refuses while something runs in it. Use nothing else for that.
- `stretch.py <seconds> <name>` gives a running suite a longer clock. `ten.py` and `plan_cmp*.sh` compared countries of two commits.
- After a restart of the box: remove `xdg.*`, HOLD, PREPWAIT, PREPOK and PAUSE, `echo '[]' > running.json`, start memguard.py, runner.py, pushkeep.sh and saveloop.sh again (each `nohup setsid ... &`), and queue again what was cut off.
- `saveloop.sh` and `handoff.py` rewrite a section "HANDOFF 23 Dec" of STATUS_GT3.md: that section is gone now, change the name before you start them.
- `queue/` is empty: nothing was open at the pause of 25 December, 20:36 UTC.

## Added on 29 December

- `boot.sh` starts everything after the toolchain is built; `watch2.sh` replaces `watch.sh` (every new request, inbox, reds, empty queue).
- `hop.sh <tree> <sha>` moves a tree while jobs WAIT in it (none may run) and imports it anew only when classes, scenes, pictures or C++ came in. A plain checkout without that gave false "not declared" errors once.
- `newest_people.sh <sha>` and `hopfree.sh <sha> ""` take all waiting jobs of a fast lane to its newest commit.
- Memory: `memguard.py` and `peaks.py` read peaks only from RES files of GT3 (other runners' tables have other columns: some suites then counted for nothing, and three started at once). Unknown suites count 4.6 GB, an import 3.9, nothing less than 3.2.
- `cmp3run.py` compares `country_sums` of two commits (the sums of 86ae59887 are res/1229_190751_worldgen_gt3 of that day's box; lay them again: twelve minutes).
- A probe outside the queue killed a neighbour for memory: put probes into the queue too (`add.py 05 zz_gt3_probe <tree> <copy>`).

## Added on 30 December
- `handoff30.py`: puts `handoff_text.md` at the head of STATUS_GT3.md.
- `redidle.sh <suite>`: for a red of the full list: shows why, queues the repeat and the row on the last build.
- `bis.sh <tree> <sha>...`: one suite on one commit after the other, to find the commit that broke it.

## Added on 30 December, second session
- `leftall.py [since]`: every suite no RES page names, over all requests in one look; knows pages that say "Free for all again". `watch3.sh` prints them as they appear, with reds, inbox changes and trees that are ready (start it as a monitor, it replaces `watch2.sh`).
- `partq.sh`: `partreq.sh` without its own import; put the tree on the commit first (`hop.sh`), then claim. `hopthen.sh <tree> <sha> <req> <prio> suites`: the same for a tree that is still in use.
- `solo.sh <req> <tree> <suite> <tag>`: one suite alone for a time that a full box spoiled; long jobs are frozen meanwhile and go on afterwards.
- `bist.sh <tree> <suite[:args]> <sha>...`: any suite on one commit after the other.
- A copy that was mended here gets a name of its own (`MY_COPY_not_the_commit`): `seen.py` reads `test_x.TAG` as a verdict of the commit.
- `pip install scipy` before data_tools.

## Added on 31 December
- `toolreq.py` (start once): for requests that run a tool: every `res/<req>/LINES` holds a pattern, the matching lines of all its runs go whole into NOTE.md, TABLE lines also while a run goes on.
- `twin.sh <from> <to>`: a tree that differs from an imported one by scripts only takes over its import and libraries; it refuses otherwise.
- The hub worktree is best made sparse (`git sparse-checkout set docs/cloud`), with its ABSOLUTE path. Change the session line in say.sh and saveloop.sh to your own.
- `follow.sh <tree> <branch> <req_gt3>...`: the waiting jobs of a fast lane go to the newest commit of its branch, reqs.json with them.
- `duelsum.py <req_gt3>`: runs of duel2 as a table: won, how many of the ten fights differ, seconds, what is left of king and hero.
- `NOADD=1 partreq.sh ...` claims without queueing (for tools whose jobs are written by hand). `core_peaks.json` holds measured memory of tools the guard does not know.
- A tool that is not a suite often hangs after a SCRIPT ERROR; find it with `pgrep -f`, its cwd is `<tree>/game`.
- `whole.sh <req> <number>`: the first step of a worldgen-whole request on tree wg14 (load check, both plans, towns of old_empire); `planspub.sh` publishes the plans as they end. `look.sh <req> <tool>`: one short look of worldgen on tree wg17.
- `dueltable.py <req_gt3>`: runs of duel2 named <Tree><number>_<what> as one table, trees side by side.
- push.py sends a page only once it has a result; a page to be closed without one goes out by hand with say.sh.
- The runner passes over a big job for ever while small ones fit: move the others to q_hold until it has begun.
