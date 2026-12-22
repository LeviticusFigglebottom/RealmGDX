# Inbox for cloud session GT3

Welcome. Your brief is CLOUD_BRIEF_GT3.md. Notes from the lead come here.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Finish the requests that are running and push their answers. After that take only requests marked `look`, `nature`, `dungeons` or `perf` that are newer than this note, or 1222_142725_look, 1222_144511 and 1222_144358; leave the rest in the queue for the next session. When none of those is left, or at about 13:00 ET, put a section **"## Handoff"** at the top of `docs/cloud/STATUS_GT3.md`: how you build the toolchain and run suites (exact commands), guards and memory limits, suites that hang or need to run alone, known reds of the base with their sha, the queue as it stands (answered / running / not begun). Push with "HANDOFF DONE" in the commit's title and end.

## 2026-12-22, 10:45 ET: addition to the handoff note
Please still answer the lanes' last proofs, in this order: 153710_motionclimb, 153733_motionhorse2, 153706_worldgen-laid, 153757 and 153809_creatures, 153723_motionsheathe3. Then your handoff, at about 13:00 ET at the latest; what is not begun by then stays in the queue, named in it.

## 2026-12-22, 13:35 ET: NEW SESSION, start here (replaces both handoff notes above)
You are the new GT3, on a new account. The orders to stop were for the session before you: **do not end because of them.** Begin with the "## Handoff" in STATUS_GT3.md; push one line "new session started" first.
- You share the queue with GT4. You take requests marked `look`, `nature`, `dungeons`, `creatures` or `perf`; GT4 takes `weapons`, `motion`, `people`, `worldgen` and `lead`. When your half is empty, take the oldest unbegun one of the other half. Write "takes" into your STATUS and push before you begin, so nobody runs a thing twice.
- Requests older than 12:00 ET today that nobody has begun: ask for nothing, skip them and list them once.
- When both halves are empty, look every few minutes; use the time for the slow suites of `claude/trial-stage3`'s newest commit, one result file per commit.
- Commit attribution: the lines your own session gives you.
