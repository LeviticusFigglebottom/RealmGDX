# STATUS GT (cloud test runner)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| toolchain | per request | - | ready, .so cached by source hash | - | - |
| REQ_1222_072325_lead | claude/cloud-u-all | 0a3c534d | answered: all PASS | test_rig, test_m6_integrated, data_tools | - |
| REQ_1222_073101_perf | claude/prod-perf | 9ede25f6 | running (core last) | - | - |
| REQ_1222_073111_perf-town | claude/prod-perf-graphics | 2bc05e3d | running base check for 1 failure | - | - |
| REQ_1222_074251_motion | claude/prod-motion-ticks | 4893ca2d | running | - | - |
| REQ_1222_075749_worldgen-rooms | claude/prod-worldgen-rooms | 39e0530c | running | - | - |
| REQ_1222_075331_creatures, REQ_1222_075756_worldgen, REQ_1222_075632_lead | - | - | queued (3 jobs at once on 4 cores) | - | - |

## Log
- 2026-12-22 07:40 UTC: GT session started (4 cores, 15 GB). No earlier STATUS_GT. Toolchain build started from 0a3c534d; picked REQ_1222_072325_lead.
- heartbeat 2026-12-22 07:40 UTC
- 2026-12-22 07:47 UTC: RES_1222_072325_lead pushed (test_rig PASS 123 s, test_m6_integrated PASS 25 s, data_tools 70/70 237 s, 0 SCRIPT ERROR, 0 orphans). Note for requesters: full-profile suites (e.g. test_m6_integrated) need --profile full in the runner; GT handles that.
- 2026-12-22 08:05 UTC: many requested suite names are not rows in run_godot_headless_ci.ps1; GT runs those directly (`godot --headless --path game --script res://<found path>`, isolated XDG_DATA_HOME, 900 s guard) and marks them `direct` in RES.
- heartbeat 2026-12-22 08:05 UTC
