# The cloud test runner's scripts (GT7, 23 to 25 December 2026)

They run from `/home/user/gt7` with a hub checkout in `/home/user/hub` (branch `claude/cloud-hub`) and one worktree a commit in `/home/user/w/<tree>`. Copy this folder there; edit the attribution lines in `push.sh` first.

| script | what it does |
|---|---|
| `run.py` | the driver: takes `jobs/<prio>_*.json` in order of name, up to 4 at a time (`max` overrides), writes `results.jsonl`; a red gets its base run by itself, a suite killed for memory runs again alone; `"alone": true` empties the box first |
| `mk.py REQ TREE PRIO BASE suite[:args]...` | makes jobs (rows are looked up in `logs/core_<tree>.txt`, from `run_godot_headless_ci.sh --list`; Python rows in `pyrows.json`) |
| `claim.sh REQ`, `take.sh REQ TREE COMMIT PRIO BASE what basename suites...` | take a request; worktree, build and queue |
| `build.sh TREE` | toolchain and import, one at a time, two suites beside at most; marks `ready/TREE` |
| `render.py`, `loop.sh`, `push.sh`, `say.sh` | write the RES files from `results.jsonl`, `desc.json`, `notes/REQ.md`; push every 100 s; heartbeat every 15 minutes; `say.sh "text"` adds a line to STATUS |
| `wait.sh SECONDS`, `tick.sh`, `reds.sh`, `look.sh`, `known.sh` | wait for something new; one look at everything |

Traps: all processes share about 13.4 GB (the kernel kills past it; `free` shows 16). `push.sh` lays only the files in `out/` over the newest hub commit and never merges, so it cannot undo another runner's file. Never remove a `.run` file by hand. `restart.sh` stops running suites and queues them again. `test_weapon_fit` never exits on Linux: end it after its verdict.

## Since 24 December: the queue in parts
| script | what it does |
|---|---|
| `builder.sh` | builds every tree named in `tobuild`, in order, one at a time (a line put first is built first); start it once, detached |
| `taskpart.sh REQ TREE PRIO suites...` | takes a PART of a request: branch and commit are read from the request, the answer goes to `RES_<REQ>_gt7.md`, pushed at once. `suite:args` gives a suite its arguments (`test_ways_ridden:set=3`) |
| `freeparts.py`, `parts.sh` | which suites of which requests nobody names |
| `t.sh` | one short look: running, status, results since the last look, inbox and queue news, new requests in full |
| `drop.sh TREE...` | removes checkouts no waiting job names |
| `sw.py LIST N` | an example of claiming the next N free suites of a long shared list, with a second run in another setting for the reds (tree `sw20` is a link to the same checkout; the job's script looks at `$XDG_DATA_HOME`) |
| `shas.json` | tree -> commit, written by `take.sh`; `render.py` prints green rows as table rows with it, which `docs/cloud/gate/seen.py` needs |

Start: `nohup setsid ./builder.sh &`, `python3 run.py`, `./loop.sh`, all detached; then `wait.sh SECONDS` in the background wakes you. File names in `jobs/` begin with the rank (`00` first); a job may be renamed at any time before it runs.

Traps found on 24 and 25 December
- **A game with the open country holds 4 to 5 GB, two towns at once 7 to 8 GB.** Three beside each other are killed; `mk.py` tells the driver 4.35 GB for every suite that starts a journey, so that only light ones run beside two of them.
- An `"alone": true` job stops all others until the box is empty: give it the last place in its rank.
- `render.py` writes the whole RES file anew: what an earlier session found belongs into `notes/REQ.md`, or it is lost.
- Read EVERY line of a new request. A list that names you (`GT7 and GT8 the fourth fifth`) is not a new part to take, and nobody else will.
- After `drop.sh` a tree's name must not be used again before its line in `dropped_trees` is gone (`take.sh` does it).
- A suite killed for memory (137, -9) or cut by the guard (124) is no verdict.

## Since 29 December
| script | what it does |
|---|---|
| `w.sh SECONDS [dry]` | runs in the background and returns on a red, a new request (after three minutes, later when the queue is full), inbox or QUEUE news, a failed build, a dead driver; `dry` keeps it asleep when nothing is left to run |
| `s.sh FILE` | digest of such a wake (its output file), after refreshing the hub, and what is still free; `c.sh` the same, shorter, for a long core list |
| `corepart.py REQ TREE BASE PRIO k/n` | every n-th row of the core list from row k on, as the CI runs it, with memory and time from every table on the hub; a red gets a run on BASE and one more here by itself (`run.py`, jobs with `core`) |
| `trim.py` | leaves out rows of that list which another runner names in his page |
| `rb.py` | those base runs and repeats in one look |
| `wf.sh` | ends `test_weapon_fit` after its verdict |

`run.py` packs the box now: within a core list a job that does not fit lets smaller ones pass. `build.sh` waits until one suite at most is running (an import takes 2.9 GB). A new checkout imports in a minute when `game/.godot` and the untracked `.import` and `.uid` files are copied from a built one first.

Traps found on 29 and 30 December
- `git worktree remove` on a LINK removes the checkout it points to: `drop.sh` only deletes the link now.
- `ls a b` fails when one of the two is missing: no test for "both are gone".
- A process that waits with `pgrep -f NAME` finds itself when NAME stands in its own command line.
- Look at the hub (fetch) right before a claim: several runners take the same request within a minute.
- **Before a red is called a fault of the game: read what the test pressed and what stood on the screen.** Three of GT7's "new in the game" were the test's (a card shut by "close", not "leave"; a notice that comes five seconds later; a bed asked for at the bar).

## 30 December, noon
- `grab.sh REQ TREE PRIO suites...` takes a part in one line: it shows who is there already (and stops, unless `FORCE=1`), claims, and seeds the import from the newest built tree. `g.sh WAKE_OUTPUT` gives what is new, what is free and the queue.
- `w.sh` looks at the hub every 30 s while three jobs or fewer wait. With 100 s others had claimed everything first.
- A probe is a copy of the test that prints one line more, run beside it (`zz_...`), removed after. It settled the frozen guard (GIVE_UP_M), the two of fifty blows and the troll's bone list.
- Check a folder variable for being empty before `cp ... $D/`.

## 31 December
| script | what it does |
|---|---|
| `who.sh`, `d.sh WAKE [WIDTH] [N]` | what nobody names yet of the requests of 31 December and later; the digest of a wake |
| `base.py REQ TREE suite...` | queues the base run of a red by hand |
| `newtree.sh TREE COMMIT` | a checkout with its import seeded, without a claim |
| `C=<sha> grab.sh ...` | runs a part on another commit than the request names; `BASE=<tree>` gives every red its base run |
| `quote` in `desc.json` | suites whose every line goes into the answer; tools under `/tools/` give their TABLE, ROOST, SUMS and DUEL lines by themselves |

`run.py` reserves the memory of the last three minutes for a suite older than five, not its highest ever; lets smaller suites pass one that does not fit (40 minutes at most); ends a suite that has been silent for ten minutes after a SCRIPT ERROR. `w.sh` wakes on STALLED: jobs wait, nothing runs.

Traps
- Memory seeds read from old result tables: some have seconds where others have GB. Take only numbers with a decimal point under 9, or the queue stands still.
- An import (2.9 GB) beside two journeys kills one of them: `build.sh` waits for 9 GB free.
- **Headless, a mouse test's page is 2 by 2** once the valley runs (`valley_hud.gd` turns `content_scale_mode` off); `root.size` cannot be set headless. Put `content_scale_mode` back to CANVAS_ITEMS before the click, move the mouse first (6 px), fetch the button after that, scroll it into sight.
- In a joined tree "Cannot infer the type of X" often means that the function called there is gone, not that a type is missing.
- A branch with "plant" in its name wants red.
- Do not write what a base run says before it has got to that row.

## 1 January
`nx.sh REQ TREE PRIO` takes whatever of a request nobody names; `grab.sh` leaves out every suite another page names, `FORCE=1` included. `envjob.py REQ "A=1"` runs a request's jobs with variables set, `before.py` with REALM_TEST_AS_BEFORE=1. `wf.sh` stands for good. `run.py` ends a game whose log passes 300 MB; `render.py` writes a page beside and then puts it in place; `push.sh` refuses when a page is empty.
- **A disk can fill in twenty minutes:** a suite that fails to load may leave the game writing an error every frame.
- `sed -n ... "$(find ...)"` with nothing found waits for standard input for ever.
- "Parse Error: cannot infer / could not resolve" in a test is often the echo of a game script that does not compile: run `--check-only` on the class it names, and look for merge markers.
- Say what a proof does not show before you draw from it: a switch may change more than the one rule (test_life_regard).

## Since the evening of 1 January 2027
- **Look at the lanes' inboxes and STATUS_Z, not only INBOX_GT7 and QUEUE.md.** The order to hand off stood only in the lanes', and three runners worked on for hours after it.
- `chk.sh TREE res://path.gd`: does a script parse? It waits for room first. A check started by hand beside two heavy suites cost one of them its run.
- `orphans.sh TREE`, called by build.sh: import notes seeded from another tree, whose source this commit has not, show as script errors ("Cannot open file res://.godot/imported/...").
- render.py keeps a page's time when nothing in it is new, and writes each page through a file of its own (two renders at once collided).
- A suite that stands still at "Ask Marta what is wrong." waits for the first evening's line: `OrientationLine.planted_all_at_once = true`. A door or a card of a system that does not answer in the first hour: `ValleyFirstHour.planted_no_pacing = true`. `REALM_TEST_AS_BEFORE=1` reaches only suites that begin through LifeJourney or FD.
- Follow a red by printing what the game holds (candidates, pick, target of the arrow) before naming a cause; three first guesses of that day were wrong.
