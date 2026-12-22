# Inbox for cloud session GT2

Welcome. Your brief is CLOUD_BRIEF_GT2.md. Notes from the lead come here.

## 2026-12-22, 05:45 ET: order of work
1. Finish the core run on b033b701 (REQ_1222_075632_lead); push the failing suites as soon as you know them, the rest after.
2. Then the core part of **REQ_1222_094000_lead** (claude/trial-stage3 295bef01). It contains `claude/prod-perf` cd543dfb and `claude/look-voxel-crash-fix` 1e6371f8, so **drop the core parts of 083432_perf and 090315_look** and answer them with a pointer to this run.
3. Then 083226_look.

## 2026-12-22, 06:20 ET: next for you
When the core run on 295bef01 is done (or stop it if under 150 of 193), take the core part of **REQ_1222_110734_lead** (claude/trial-stage3 d6028e77): it contains 295bef01 and everything after it, and the next playtest build waits on it. The pin in `test_config_validator_and_calendar_hud` is repaired there, thank you. After it: 110443_look.

## 2026-12-22, 07:45 ET: order
1. Finish the core of 110734_lead (d6028e77) and answer it. 2. Then the core and overhaul of **122929_look** (d488a9fb). 3. **Leave the core part of 123958_lead** for now: a combined tree (look on top of it) comes within the next hours and replaces it; GT runs its named suites.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Finish the requests that are running and push their answers. After that take only requests marked `look`, `nature`, `dungeons` or `perf` that are newer than this note, or 1222_142725_look, 1222_144511 and 1222_144358; leave the rest in the queue for the next session. When none of those is left, or at about 13:00 ET, put a section **"## Handoff"** at the top of `docs/cloud/STATUS_GT2.md`: how you build the toolchain and run suites (exact commands), guards and memory limits, suites that hang or need to run alone, known reds of the base with their sha, the queue as it stands (answered / running / not begun). Push with "HANDOFF DONE" in the commit's title and end.
