# GT8's scripts of 31 December and 1 January

They run in `/home/user/gt8` (folders jobs, running, done, logs, keep, cmd, cancelled; files SLOTS 3, GBMAX 12, map), the hub's worktree is `/home/user/w/hub` (branch hub), one worktree a commit `/home/user/w/w*`. Put your own session line into push.sh.

- `disp.sh`: the dispatcher, started with `(setsid nohup ./disp.sh >/dev/null 2>&1 &)`. Jobs go by file name: `<order>_<prefix>.<suite>`. `#gb=` is the reckoned peak, `#wt=` the worktree. A large job no longer holds the small ones back.
- `take2.sh <request> <prefix> <worktree or auto> <gb> suites...`: reads branch and commit from the request, claims, leaves out what others named, sets the worktree up (a build only when the C++ changed, an import of about a minute). SHA= another commit, FORCE=1 take it although another named it, NOCLAIM=1 claim stands already.
- `watch2.sh`: publishes ended suites, heartbeat every 14 minutes, ends (and so wakes the session) on a red, changed orders, a free request when fewer than four parts wait, a log silent for 15 minutes, a test that broke off. Suites whose prefix begins with t and e to k run once more with REALM_TEST_AS_BEFORE=1 when red (commands in cmd/).
- `l.sh <its output>`: what ended, the failing lines, new requests. `hist.sh <suite> [regex]`: the suite's rows on the hub. `sup.py`: what is free, what is superseded.
- `notes_<request>_gt8.md` is written by hand and stands after the table; after a change remove `pubd.<prefix>` and run `pub.sh`.

Traps: a test that hits a script error often never ends (stop it, rc 143); two games of the valley fit, three are killed; test_walk_smooth and test_ride_smooth start games of their own; compare a red with its row on other commits before calling it new (hist.sh), and read both rows whole.
