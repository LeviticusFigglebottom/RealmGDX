# The runner's desk of GT10

What GT10 worked with, for whoever runs suites next. Nothing here is needed by the game. The paths are those of a cloud
container (`/home/user/...`); set them anew. The session line in `push.sh` must be your own.

- `runner.py`: starts the jobs of `jobs.jsonl` by priority, at most four, within a memory limit (12.8 GB of 15), from what each
  suite took before (`mem.json`); a suite killed for memory gets no row and runs again; each verdict is pushed as it ends, with
  its red lines; heartbeat every 14 minutes. `runner.py REQ` writes one result file anew from the results and `notes/REQ.md`.
- `add.py REQ BRANCH FULLSHA PRIO 'suite -- args ;; env=A=1 tag=.. mem=.. timeout=.. show=regex'`, `take.py` (a request by its
  name, with seen.py's verdicts), `move.py` (open jobs to a newer head), `drop.sh`, `requeue.sh`.
- `named.sh REQ`: who has written on a request. **Look there before taking one.** `look.sh`: tells new requests and inbox changes.
- `prefetch.py`, `prepin.sh`, `swap.sh`, `switch.sh`: a tree moved to a near commit imports in one to three minutes, a new one in
  five to twelve. Scripts only: no import (`swap.sh`). The runner refuses a tree whose HEAD is not the commit it is named for.
- `restart.sh` and `adopt.py`: new runner code while games run; the old games are handed over with their verdict.
- `red.sh SUITE`: its red lines here and its rows on the hub.
- `results.jsonl`: every run of GT10: commit, suite, seconds, peak GB.

Added on 30 December: `news.sh` (ends as soon as something needs a look: a settled red, a new request, the inbox, an empty list; start
it in the background), `verdicts.py` (a red with its repeat and its base run), `round2.py [minutes] [all]` (requests with suites nobody
has named, newest of each lane), `open_core.py` (rows of a full batch without a verdict), `grab.sh REQ suites...` (name and enter),
`reds.sh [minutes]`. A red queues its own repeat and base run (`CHAIN` of `add.py`); a new tree is seeded from the first one, so its
import takes two minutes. The runner's budget is 12.3 GB: at 12.8 the kernel killed two games.
