# GT8's runner scripts (work of 23 December; paths as on the cloud box)

Copy them to /home/user/gt8, `mkdir -p jobs running done logs keep`, `echo 4 > SLOTS`; a worktree of claude/cloud-hub at /home/user/w/hub, one worktree a commit at /home/user/w/<wt>.

- `disp.sh` (start once: `(setsid nohup ./disp.sh >/dev/null 2>&1 &)`): takes the files of jobs/ in name order, at most SLOTS at a time and only while 5 GB are free; log in logs/, `rc= secs= se= leak=` in done/. A job file is one shell command, named `<order>_<prefix>.<part>`.
- `g.sh <wt> <guard s> <suite or path> [-- args]`: runs one suite, waits for `<wt>.ready`. `--fixed-fps 60` when the test's head says so; `ASCI=1` runs as the CI script does, without it; `EXTRA=` gives engine flags.
- Toolchain job of a new worktree, first in the order: `cd /home/user/w/<wt>; REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh && touch /home/user/gt8/<wt>.ready`. It must sort BEFORE the jobs that wait for it, or they fill every slot and nothing moves (name it 00000_).
- `claim.sh <request>`: takes a request only if nobody has; says CLAIMED or NOT CLAIMED. Never write a RES by hand over somebody's.
- `map`: a line `<prefix> <request> <branch@sha>`; `pub.sh` then writes RES_<request>.md from done/, logs/, `notes_<request>.md` (what you have to say) and `keep/<request>.md` (older text to be kept below) and pushes it. It writes the whole file: put a RES that stands already into keep/ first.
- `watch.sh 2400`: looks at the queue every three minutes, pushes ended parts, a heartbeat every 15 min, and ends when something needs a look; `look.sh <its output>` shows it.
- `push.sh "message" files...`: commit, rebase, push, with retries; gives way on a conflict.

A suite that needs much memory (test_walk_smooth hamlet, test_kept_ground, test_overhaul_p6b_live_combat, test_draw_call_count): a job that sets SLOTS to 1, waits until at most one other runs, and sets it back.
