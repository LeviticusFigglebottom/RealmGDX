# GT8's scripts of 24 and 25 December

They ran in one folder (`/home/user/gt8`) of a cloud box: 4 cores, 15 GB, the hub's worktree beside it and one worktree for each commit under test (`/home/user/w/<name>`).

- `disp.sh`: the dispatcher. A job is a small shell file `jobs/<order>_<prefix>.<part>` with the header lines `#wt=<name>` (waits for `<name>.ready`), `#gb=<reckoned peak>` and `#solo`. `SLOTS` (4) and `GBMAX` (13) are files. An order that begins with 0000 lets nothing past it until it fits. A job killed for memory (rc 137) goes back once with `#gb=8`.
- `g.sh <worktree> <guard s> <suite> [-- args]`: one suite; it takes `--fixed-fps 60` from the suite's own header.
- `take.sh`: `take <request> <prefix> <worktree> <full sha> <branch> <gb> suites…`, then `fin <request>`. A prefix is used once only: two requests under one prefix mix their results.
- `claim.sh`, `new.sh`, `open.sh`, `free.sh`: who has what. `tick.sh <hhmmss>`: one whole look.
- `rep.py`, `pub.sh`, `push.sh`: the result pages (`notes_<request>.md` is written by hand and comes after the table).
- `alone.sh`: one command with every other game on the box suspended. `loadrun.sh`: load_names.gd in a fresh folder.
- `watch.sh`: fetches the hub, publishes, writes the heartbeat, and ends when something wants a look. `recover.sh`: after the box was restarted.

Do not check out another commit in a worktree while a job of the old one waits for it.
