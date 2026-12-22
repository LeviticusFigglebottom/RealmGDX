# Cloud session GT3: the third test runner, for half of the lanes

`docs/cloud/CLOUD_BRIEF_GT.md` holds the work, the reading list and the rules; `docs/cloud/STATUS_GT.md` and `STATUS_GT2.md` hold what the other runners learned (toolchain, suite names, memory limits, load-flaky suites). They apply to you, with these differences.

- **Split of the queue** (`docs/cloud/gate/REQ_*.md` on `claude/cloud-hub`), by the lane at the end of the request's name: **you take `motion*`, `weapons*`, `creatures*`, `worldgen*` and `people*`**; GT keeps `lead*`, `look*`, `perf*`, `nature*` and `dungeons*`; GT2 keeps every `core`, `full` and `overhaul` part of all lanes. If GT has one of yours already running, leave it to GT.
- Oldest first, small ones may pass; a newer request of the same lane, branch and suites replaces the older one: answer the older with one line.
- Answer in `docs/cloud/gate/RES_<same name>.md` within minutes for small requests; a failure is run once more alone, and on the branch's base, before it is called one.
- Read `INBOX_GT3.md` at every look at the queue. Your files: `docs/cloud/STATUS_GT3.md`, branches `claude/cloud-gt3-<part>`.
- When your queue is empty: take the oldest of GT's that is not running, and say so in STATUS_GT3 first.
