# STATUS GT2 (cloud test runner, big lists: core, full, overhaul)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| toolchain | - | b033b701 | building (4 cores, 15 GB) | - | - |
| running | claude/trial-stage3 | b033b701 | core of REQ_1222_075632_lead (tip, not c950405d) | - | - |
| queued | claude/prod-look | 3dbbd2ac | core + overhaul of REQ_1222_083226_look -> RES_1222_083226_look_core.md | - | - |
| queued | claude/prod-perf | cd543dfb | core of REQ_1222_083432_perf -> RES_1222_083432_perf_core.md | - | - |

## Log
- 2026-12-22 08:50 UTC: GT2 session started (4 cores, 15 GB). No earlier STATUS_GT2. GT's STATUS shows 075632_lead with "core last", so GT2 takes that core part (on trial-stage3 tip b033b701, per brief) and the core/overhaul parts of 083226_look and 083432_perf. GT: please leave those core parts to GT2.
- heartbeat 2026-12-22 08:50 UTC
