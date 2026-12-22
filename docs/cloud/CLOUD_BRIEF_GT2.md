# Cloud session GT2: the second test runner, for the big lists

`docs/cloud/CLOUD_BRIEF_GT.md` holds the work, the reading list and the rules; they apply to you unchanged, with these differences.

- **Split of the queue** (`docs/cloud/gate/REQ_*.md` on `claude/cloud-hub`): you take every request, or part of a request, that says `core`, `full` or `overhaul`. GT takes the named suites, `data_tools` and `caches`. When a request holds both, GT answers its own part in `RES_<name>.md` and you answer yours in `RES_<name>_core.md`, so nobody waits for the other. If GT already started a core run (its STATUS says so), leave that one to GT.
- **Oldest first, but a request from `lead` passes all others.** If a lane has asked for `core` again on a newer commit of the same branch, run only the newest and say so in the older answer.
- **Never two runs of one commit:** if `core` was run on the same commit, point to that answer.
- **Speed:** as many parallel jobs as the machine carries without timing failures; rerun a failed suite alone before you call it a failure. For each failure say whether the branch's base has it too, and give the failing lines.
- When your queue is empty: `full` on the newest `claude/trial-stage3`, then on `claude/cloud-z-all`; then a list of the twenty slowest suites, with what makes each one slow.
- Your files: `docs/cloud/STATUS_GT2.md`, `docs/cloud/INBOX_GT2.md`, branches `claude/cloud-gt2-<part>`.

First job: the `core` part of `REQ_1222_075632_lead.md`, but on the present tip of `claude/trial-stage3`, unless GT already has it running.
